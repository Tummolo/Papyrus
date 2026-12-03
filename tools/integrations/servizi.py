#!/usr/bin/env python3
"""Client dei servizi esterni di Papyrus, con il budget come cancello.
  meshy prova                  smoke test senza chiave: l'API risponde 401 senza consumare (Meshy non ha una chiave di prova pubblica)
  meshy testo "PROMPT"         anteprima text-to-3D (crediti veri: serve MESHY_API_KEY e budget in COST_TRACKER)
  meshy anteprima_prompt "SOGGETTO" [tipo]   mostra il prompt con la direzione artistica (stile.json), senza chiamare nulla
  meshy stato ID               stato di un lavoro; con --scarica DEST scarica il GLB quando è pronto
  elevenlabs prova             smoke test senza chiave: l'API risponde e rifiuta (401) senza consumare nulla
  elevenlabs effetto "TESTO" SECONDI DEST.mp3   effetto sonoro (crediti veri: serve ELEVENLABS_API_KEY e budget)
  comfyui prova                il server locale (127.0.0.1:8188) risponde? quali modelli ha?
  comfyui immagine "PROMPT" DEST.png            concept art con il flusso tools/integrations/comfyui_concept.json
  stato                        tabella di cosa è pronto, cosa manca e perché
Le chiavi si leggono SOLO dalle variabili d'ambiente; non si scrivono mai su disco né nei registri.
Il budget si legge dalla tabella di docs/studio/COST_TRACKER.md (colonna Limite): con limite 0 le chiamate a pagamento
sono rifiutate prima di partire, anche se la chiave c'è. Solo libreria standard."""
import json, os, re, ssl, sys, time, urllib.error, urllib.request

RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CTX = ssl.create_default_context(cafile="/etc/ssl/cert.pem" if os.path.exists("/etc/ssl/cert.pem") else None)
UA = "papyrus-studio/1.0"
MESHY = "https://api.meshy.ai/openapi/v2/text-to-3d"      # docs.meshy.ai/en/api/v2/text-to-3d, letto il 3/12/2026
MESHY_TASK = "https://api.meshy.ai/openapi/v2/tasks"
ELEVEN = "https://api.elevenlabs.io/v1"
COMFY = os.environ.get("COMFYUI_URL", "http://127.0.0.1:8188")


def http(metodo, url, corpo=None, intest=None, binario=False, timeout=60):
    h = {"User-Agent": UA, **(intest or {})}
    dati = json.dumps(corpo).encode() if corpo is not None else None
    if dati:
        h["Content-Type"] = "application/json"
    req = urllib.request.Request(url, data=dati, headers=h, method=metodo)
    try:
        with urllib.request.urlopen(req, timeout=timeout, context=CTX if url.startswith("https") else None) as r:
            b = r.read()
            return r.status, (b if binario else json.loads(b or b"{}"))
    except urllib.error.HTTPError as e:
        t = e.read()[:300].decode("utf-8", "replace")
        return e.code, {"errore": t}


def budget(servizio):
    """(limite, usato) dalla tabella di docs/studio/COST_TRACKER.md; 0 se mancano o non sono numeri."""
    for riga in open(os.path.join(RADICE, "docs", "studio", "COST_TRACKER.md")):
        c = [x.strip() for x in riga.strip().strip("|").split("|")]
        if c and c[0].lower() == servizio:
            num = lambda t: float((re.findall(r"[\d.,]+", t) or ["0"])[0].replace(",", "."))
            return (num(c[1]) if len(c) > 1 else 0.0), (num(c[2]) if len(c) > 2 else 0.0)
    return 0.0, 0.0


def limite(servizio):
    return budget(servizio)[0]


def cancello(servizio, var):
    chiave = os.environ.get(var)
    if not chiave:
        sys.exit(f"{servizio}: manca {var} nell'ambiente (non va mai scritta nel repository)")
    lim, usato = budget(servizio)
    if lim <= 0:
        sys.exit(f"{servizio}: budget 0 in docs/studio/COST_TRACKER.md. Serve l'autorizzazione dell'autore (DEC-05).")
    if usato >= lim:
        sys.exit(f"{servizio}: budget esaurito ({usato:g} usati su {lim:g}). Aggiornare COST_TRACKER solo con l'autorizzazione dell'autore.")
    # nota: il file è modificabile da chiunque abbia accesso al repository; le modifiche al limite si vedono in git (revisione)
    return chiave


# ---------------------------------------------------------------- Meshy
def meshy_prova():
    """Raggiungibilità e gestione degli errori, senza chiave: nessun lavoro viene creato, nessun credito speso."""
    st, r = http("POST", MESHY, {"prompt": "prova di raggiungibilità"})
    print("senza chiave:", st, str(r)[:160])
    return 0 if st == 401 else 1


STILE = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "stile.json")))


def prompt_meshy(soggetto, tipo="attrezzo"):
    """Prompt con la direzione artistica davanti (stile.json): lo stesso per ogni asset, così restano coerenti."""
    t = STILE["tipi"].get(tipo, STILE["tipi"]["attrezzo"])
    return f"{soggetto}. {t['meshy']}. {STILE['comune']}. Palette: {STILE['palette']}.", STILE["negativo"], t["budget_triangoli"]


def meshy_testo(prompt, tipo="attrezzo"):
    chiave = cancello("meshy", "MESHY_API_KEY")
    testo, neg, budget = prompt_meshy(prompt, tipo)
    st, r = http("POST", MESHY, {"prompt": testo[:600], "negative_prompt": neg, "should_texture": False, "target_polycount": budget},
                 {"Authorization": f"Bearer {chiave}"})
    print(st, r)


def meshy_stato(tid, dest=None):
    chiave = cancello("meshy", "MESHY_API_KEY")
    st, r = http("GET", f"{MESHY_TASK}/{tid}", None, {"Authorization": f"Bearer {chiave}"})
    print(st, r.get("status"), r.get("progress"))
    url = r.get("model_urls", {}).get("glb")
    if dest and url:
        st, b = http("GET", url, binario=True, timeout=300)
        os.makedirs(os.path.dirname(os.path.abspath(dest)), exist_ok=True)
        open(dest, "wb").write(b)
        print("scaricato", dest, len(b) // 1024, "KB — ora: fabbrica con \"pipeline\": \"importa\"")


# ---------------------------------------------------------------- ElevenLabs
def eleven_prova():
    st, r = http("GET", f"{ELEVEN}/models")
    print("senza chiave:", st, str(r)[:160])
    return 0 if st in (401, 403, 404) and "errore" in r else 1   # oggi: 404 workspace_not_found senza chiave


def eleven_effetto(testo, secondi, dest):
    chiave = cancello("elevenlabs", "ELEVENLABS_API_KEY")
    st, b = http("POST", f"{ELEVEN}/sound-generation", {"text": testo, "duration_seconds": float(secondi), "prompt_influence": 0.5},
                 {"xi-api-key": chiave, "Accept": "audio/mpeg"}, binario=True, timeout=120)
    if st != 200:
        sys.exit(f"errore {st}: {b}")
    open(dest, "wb").write(b)
    print("scritto", dest, "— registrare in COST_TRACKER e nella scheda del suono")


# ---------------------------------------------------------------- ComfyUI (locale)
def comfy_prova():
    try:
        st, r = http("GET", f"{COMFY}/system_stats", timeout=5)
    except Exception as e:
        print(f"ComfyUI non risponde su {COMFY} ({type(e).__name__}). Installazione preparata: tools/integrations/comfyui_installa.sh (non eseguita: serve il sì dell'autore).")
        return 1
    print(st, json.dumps(r)[:400])
    st, r = http("GET", f"{COMFY}/object_info/CheckpointLoaderSimple", timeout=10)
    print("modelli:", r.get("CheckpointLoaderSimple", {}).get("input", {}).get("required", {}).get("ckpt_name", [[]])[0])
    return 0


def comfy_immagine(prompt, dest):
    flusso = json.load(open(os.path.join(os.path.dirname(__file__), "comfyui_concept.json")))
    flusso["6"]["inputs"]["text"] = f"{prompt}. {STILE['comune']}. {STILE['comfyui']['concept']}. Palette: {STILE['palette']}"
    flusso["7"]["inputs"]["text"] = STILE["negativo"]
    st, r = http("POST", f"{COMFY}/prompt", {"prompt": flusso}, timeout=30)
    pid = r.get("prompt_id")
    if not pid:
        sys.exit(f"rifiutato: {st} {r}")
    for _ in range(600):           # su CPU un'immagine può chiedere minuti
        st, h = http("GET", f"{COMFY}/history/{pid}", timeout=10)
        if pid in h:
            for nodo in h[pid]["outputs"].values():
                for im in nodo.get("images", []):
                    st, b = http("GET", f"{COMFY}/view?filename={im['filename']}&type=output", binario=True)
                    open(dest, "wb").write(b)
                    print("scritto", dest)
                    return
        time.sleep(2)
    sys.exit("tempo scaduto")


def stato():
    righe = [("meshy", "MESHY_API_KEY"), ("elevenlabs", "ELEVENLABS_API_KEY")]
    for s, v in righe:
        print(f"{s:11} chiave {'presente' if os.environ.get(v) else 'assente '}  budget {limite(s):g}  ->",
              "PRONTO" if os.environ.get(v) and limite(s) > 0 else "solo prova (budget 0)")
    try:
        http("GET", f"{COMFY}/system_stats", timeout=3)
        print("comfyui     server locale attivo")
    except Exception:
        print("comfyui     non installato / spento")


if __name__ == "__main__":
    a = sys.argv[1:]
    if not a:
        sys.exit(__doc__)
    s, c, r = a[0], (a[1] if len(a) > 1 else ""), a[2:]
    f = {("meshy", "prova"): lambda: meshy_prova(), ("meshy", "testo"): lambda: meshy_testo(r[0], r[1] if len(r) > 1 else "attrezzo"),
         ("meshy", "anteprima_prompt"): lambda: print(*prompt_meshy(r[0], r[1] if len(r) > 1 else "attrezzo"), sep="\n"),
         ("meshy", "stato"): lambda: meshy_stato(r[0], r[2] if len(r) > 2 and r[1] == "--scarica" else None),
         ("elevenlabs", "prova"): lambda: eleven_prova(), ("elevenlabs", "effetto"): lambda: eleven_effetto(*r[:3]),
         ("comfyui", "prova"): lambda: comfy_prova(), ("comfyui", "immagine"): lambda: comfy_immagine(*r[:2]),
         ("stato", ""): lambda: stato()}.get((s, c))
    if not f:
        sys.exit(__doc__)
    sys.exit(f() or 0)
