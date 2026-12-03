#!/usr/bin/env python3
"""Server MCP dello studio Papyrus (stdio, JSON-RPC 2.0, solo libreria standard).
Espone agli agenti Godot, Blender, la Asset Factory, le texture CC0 e i servizi a budget come STRUMENTI CHIUSI:
ogni strumento lancia un comando fisso del progetto con argomenti controllati (nomi [a-z0-9_]), senza shell e
senza esecuzione di codice arbitrario. È la differenza voluta con i server MCP di Blender esistenti, che eseguono
Python generato dal modello (docs/studio/INTEGRATIONS.md).
Registrazione: .mcp.json alla radice del progetto (Claude Code chiede all'autore di approvarlo al primo avvio).
Prova da sola: python3 tools/integrations/prova_mcp.py"""
import json, os, re, subprocess, sys

RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GODOT = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
NOME = re.compile(r"^[a-z0-9_]{1,60}$")
VERSIONE_PROTOCOLLO = "2025-06-18"


def esegui(cmd, timeout=900, env=None):
    r = subprocess.run(cmd, cwd=RADICE, capture_output=True, text=True, timeout=timeout, env={**os.environ, **(env or {})})
    out = (r.stdout + ("\n" + r.stderr if r.stderr.strip() else "")).strip()
    return r.returncode, out[-6000:]


def nomi(v, campo):
    v = v if isinstance(v, list) else ([v] if v else [])
    for x in v:
        if not isinstance(x, str) or not NOME.fullmatch(x):
            raise ValueError(f"{campo}: nome non valido {x!r} (ammessi a-z, 0-9, _)")
    return v


def ultimo_riepilogo():
    d = os.path.join(RADICE, "prove_risultati")
    ultime = sorted(x for x in os.listdir(d) if os.path.isdir(os.path.join(d, x))) if os.path.isdir(d) else []
    for x in reversed(ultime):
        f = os.path.join(d, x, "riepilogo.txt")
        if os.path.exists(f):
            return os.path.join(d, x), open(f).read()
    return None, "nessun riepilogo"


def t_godot_controlla(a):
    fs = a.get("script", [])
    fs = fs if isinstance(fs, list) else [fs]
    out = []
    for f in fs:
        if not isinstance(f, str) or not re.fullmatch(r"scripts/[a-z0-9_]+\.gd", f):
            raise ValueError("script: percorso ammesso scripts/<nome>.gd")
        c, o = esegui([GODOT, "--headless", "--path", "godot", "--check-only", "--script", f], 120)
        err = [x for x in o.splitlines() if "ERROR" in x]
        out.append(f"{f}: {'OK' if not err else 'ERRORI'}" + ("\n" + "\n".join(err[:8]) if err else ""))
    return "\n".join(out)


def t_godot_prova(a):
    p = nomi(a.get("prove", []), "prove")
    if not p:
        raise ValueError("indicare almeno una prova (la serie completa dura circa 40 minuti: usare la skill regression-test)")
    c, o = esegui(["godot/tools/prova_tutto.sh", *p], 600 * len(p), {"MODO": "finestra"})
    d, rie = ultimo_riepilogo()
    return f"cartella: {d}\n{rie}"


def t_fabbrica(a):
    cmd = a.get("comando", "")
    if cmd not in ("valida", "genera", "lotto", "report", "duplicati", "censisci"):
        raise ValueError("comando: valida | genera | lotto | report | duplicati | censisci")
    c, o = esegui(["python3", "tools/asset_factory/fabbrica.py", cmd, *nomi(a.get("id", []), "id")], 1800)
    return o


def t_cc0(a):
    az = a.get("azione", "")
    if az == "cerca":
        args = ["cerca", *nomi(a.get("parola", ""), "parola")] + (["--modelli"] if a.get("modelli") else [])
    elif az == "scarica":
        ids = a.get("id", [])
        ids = ids if isinstance(ids, list) else [ids]
        for x in ids:
            if not isinstance(x, str) or not re.fullmatch(r"[A-Za-z0-9_]{1,60}", x):
                raise ValueError("id Poly Haven non valido")
        args = ["scarica", *ids]
    elif az == "elenco":
        args = ["elenco"]
    else:
        raise ValueError("azione: cerca | scarica | elenco")
    return esegui(["python3", "tools/asset_factory/cc0.py", *args], 600)[1]


def t_confronta(a):
    pr, do = a.get("prima", ""), a.get("dopo", "")
    for x in (pr, do):
        if not re.fullmatch(r"[0-9]{8}-[0-9]{6}", x):
            raise ValueError("prima/dopo: nomi di cartelle di prove_risultati (AAAAMMGG-hhmmss)")
    out = os.path.join("prove_risultati", f"confronto_{pr}_{do}")
    return esegui(["python3", "tools/playtesting/confronta.py", f"prove_risultati/{pr}", f"prove_risultati/{do}", out], 300)[1]


def t_servizi(a):
    s, az = a.get("servizio", ""), a.get("azione", "")
    if (s, az) not in {("meshy", "prova"), ("elevenlabs", "prova"), ("comfyui", "prova"), ("stato", "")}:
        raise ValueError("ammessi: meshy/elevenlabs/comfyui con azione 'prova', oppure servizio 'stato'. "
                         "Le chiamate che consumano crediti si lanciano solo da servizi.py e solo con budget autorizzato.")
    return esegui(["python3", "tools/integrations/servizi.py", s, *([az] if az else [])], 120)[1]


def t_stato_progetto(a):
    parti = []
    for f in ("docs/studio/SESSION_HANDOFF.md", "docs/studio/TASK_QUEUE.md"):
        parti.append(f"=== {f}\n" + open(os.path.join(RADICE, f)).read())
    d, rie = ultimo_riepilogo()
    parti.append(f"=== ultime prove ({d})\n{rie}")
    return "\n".join(parti)[-9000:]


def S(props, req=()):
    return {"type": "object", "properties": props, "required": list(req), "additionalProperties": False}


LISTA = {"type": "array", "items": {"type": "string"}}
STRUMENTI = {
    "stato_progetto": (t_stato_progetto, "Passaggio di sessione, coda dei lavori e ultimo riepilogo delle prove.", S({})),
    "godot_controlla": (t_godot_controlla, "Controllo sintattico (--check-only) di script GDScript in godot/scripts.", S({"script": LISTA}, ["script"])),
    "godot_prova": (t_godot_prova, "Lancia prove della suite (es. regressioni, lotti, vetrina, osserva_bella_farnia) in una finestra e restituisce il riepilogo. "
                    "Non modificare godot/ mentre gira.", S({"prove": LISTA}, ["prove"])),
    "fabbrica": (t_fabbrica, "Asset Factory: genera/valida/lotto/report/duplicati/censisci asset da art/specifiche (Blender senza finestra).",
                 S({"comando": {"type": "string"}, "id": LISTA}, ["comando"])),
    "cc0": (t_cc0, "Texture e modelli CC0 da Poly Haven: cerca, scarica (controllo md5, licenza registrata), elenco.",
            S({"azione": {"type": "string"}, "parola": {"type": "string"}, "modelli": {"type": "boolean"}, "id": LISTA}, ["azione"])),
    "confronta": (t_confronta, "Confronto prima/dopo di due serie di foto osserva_* (cartelle di prove_risultati).",
                  S({"prima": {"type": "string"}, "dopo": {"type": "string"}}, ["prima", "dopo"])),
    "servizi": (t_servizi, "Meshy, ElevenLabs, ComfyUI: solo smoke test e stato. Nessun credito consumato da qui.",
                S({"servizio": {"type": "string"}, "azione": {"type": "string"}}, ["servizio"])),
}


def risposta(i, risultato=None, errore=None):
    m = {"jsonrpc": "2.0", "id": i}
    if errore:
        m["error"] = errore
    else:
        m["result"] = risultato
    sys.stdout.write(json.dumps(m, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def gestisci(msg):
    met, i, p = msg.get("method"), msg.get("id"), msg.get("params") or {}
    if i is None:                                   # notifiche: niente risposta
        return
    if met == "initialize":
        risposta(i, {"protocolVersion": p.get("protocolVersion", VERSIONE_PROTOCOLLO), "capabilities": {"tools": {}},
                     "serverInfo": {"name": "papyrus", "version": "1.0"},
                     "instructions": "Strumenti chiusi dello studio Papyrus. Leggere CLAUDE.md. Niente push, niente crediti senza budget."})
    elif met == "ping":
        risposta(i, {})
    elif met == "tools/list":
        risposta(i, {"tools": [{"name": n, "description": d, "inputSchema": s} for n, (_, d, s) in STRUMENTI.items()]})
    elif met == "tools/call":
        n = p.get("name")
        if n not in STRUMENTI:
            return risposta(i, errore={"code": -32602, "message": f"strumento sconosciuto: {n}"})
        try:
            testo, err = STRUMENTI[n][0](p.get("arguments") or {}), False
        except Exception as e:
            testo, err = f"{type(e).__name__}: {e}", True
        risposta(i, {"content": [{"type": "text", "text": testo}], "isError": err})
    else:
        risposta(i, errore={"code": -32601, "message": f"metodo non gestito: {met}"})


if __name__ == "__main__":
    for riga in sys.stdin:
        if riga.strip():
            try:
                gestisci(json.loads(riga))
            except json.JSONDecodeError:
                risposta(None, errore={"code": -32700, "message": "JSON non valido"})
