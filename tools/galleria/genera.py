#!/usr/bin/env python3
"""Galleria del direttore creativo: una pagina HTML locale con SOLO risultati reali del progetto.
  python3 tools/galleria/genera.py            scrive galleria/index.html (+ galleria/media/), poi: open galleria/index.html
Fonti (nessuna immagine inventata, ogni voce dice da dove viene):
  - prove_risultati/*/osserva_<zona>_<vista>.png   inquadrature fisse: «dopo» = la più recente; «prima» = la più recente in
                                                    una cartella con ETICHETTA.txt che contiene "prima" (serie del codice vecchio)
  - prove_risultati/*/galleria_*.png                creature e boss (t_galleria)
  - prove_risultati/*/vetrina_*.png                 asset importati nel gioco (t_vetrina); art/previews/*.png (Blender)
  - art/concepts/**                                 proposte (es. Mattew scarno)
  - media/anteprime_suoni/*.wav, godot/audio/*      ascolto
  - media/video/*.mp4                               registrazioni di gioco (Godot --write-movie)
  - log delle prove (FPS, draw call, triangoli) e condizioni.txt
  - docs/studio/INTEGRATIONS.md, TASK_QUEUE.md      stato delle integrazioni e decisioni aperte
Le immagini sono ridotte a JPEG in galleria/media (la cartella galleria/ non va nel repository: si rigenera)."""
import datetime, glob, html, json, os, re, shutil, subprocess

R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(R, "galleria")
MED = os.path.join(OUT, "media")
PR = os.path.join(R, "prove_risultati")
E = html.escape


def cartelle():
    return sorted((d for d in glob.glob(os.path.join(PR, "2*")) if os.path.isdir(d)), reverse=True)


def etichetta(d):
    f = os.path.join(d, "ETICHETTA.txt")
    return open(f).read().strip() if os.path.exists(f) else ""


def media(src, larg=960):
    """Copia ridotta in galleria/media; il nome tiene la cartella d'origine per non confondere le serie."""
    rel = os.path.relpath(src, R)
    nome = re.sub(r"[^A-Za-z0-9_.-]", "_", rel)
    est = os.path.splitext(src)[1].lower()
    if est in (".png", ".jpg", ".jpeg"):
        nome = os.path.splitext(nome)[0] + ".jpg"
        dst = os.path.join(MED, nome)
        if not os.path.exists(dst) or os.path.getmtime(dst) < os.path.getmtime(src):
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-vf", f"scale='min({larg},iw)':-2", "-q:v", "4", dst], check=True)
    elif est == ".wav":
        nome = os.path.splitext(nome)[0] + ".m4a"
        dst = os.path.join(MED, nome)
        if not os.path.exists(dst):
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-c:a", "aac", "-b:a", "128k", dst], check=True)
    else:
        dst = os.path.join(MED, nome)
        if not os.path.exists(dst):
            shutil.copy2(src, dst)
    return "media/" + nome, rel


def metriche(d):
    """Righe '-- vista: X FPS, p99 Y ms, Z draw call, W triangoli' dai log di una cartella."""
    m = {}
    for f in glob.glob(os.path.join(d, "*.log")):
        for riga in open(f, errors="replace"):
            x = re.search(r"PROVA (osserva_\w+): -- (\w+): ([\d.]+) FPS, p99 ([\d.]+) ms, (\d+) draw call, (\d+) triangoli", riga)
            if x:
                m[f"{x.group(1)}_{x.group(2)}"] = {"fps": float(x.group(3)), "p99": float(x.group(4)), "dc": int(x.group(5)), "tri": int(x.group(6))}
    return m


def condizioni(d):
    f = os.path.join(d, "condizioni.txt")
    return open(f).read().strip() if os.path.exists(f) else "condizioni non registrate"


def osservazioni():
    """{chiave osserva_zona_vista: {'dopo': (file, cartella), 'prima': ...}}"""
    o = {}
    for d in cartelle():
        lab = "prima" if "prima" in etichetta(d) else "dopo"
        for f in glob.glob(os.path.join(d, "osserva_*.png")):
            k = os.path.basename(f)[:-4]
            o.setdefault(k, {})
            o[k].setdefault(lab, (f, d))
    return o


def tabella_md(testo, titolo):
    """La prima tabella markdown dopo la riga del titolo, come lista di righe."""
    righe, dentro = [], False
    for r in testo.splitlines():
        if titolo in r:
            dentro = True
            continue
        if dentro and r.startswith("|"):
            if not re.match(r"^\|[-| :]+\|$", r):
                righe.append([c.strip() for c in r.strip().strip("|").split("|")])
        elif dentro and righe:
            break
    return righe


def md_inline(s):
    s = E(s)
    s = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", s)
    return re.sub(r"`(.+?)`", r"<code>\1</code>", s)


def tab_html(righe):
    if not righe:
        return "<p class=nota>nessun dato</p>"
    h = "".join(f"<th>{md_inline(c)}</th>" for c in righe[0])
    b = "".join("<tr>" + "".join(f"<td>{md_inline(c)}</td>" for c in r) + "</tr>" for r in righe[1:])
    return f"<table><thead><tr>{h}</tr></thead><tbody>{b}</tbody></table>"


def fig(src, didascalia, fonte):
    u, rel = media(src)
    return f'<figure><a href="{u}" target="_blank"><img loading="lazy" src="{u}" alt="{E(didascalia)}"></a><figcaption>{E(didascalia)}<span>{E(fonte)}</span></figcaption></figure>'


NOTTE = ("conad_notte", "circeo")
SUONI = {   # nome del suono in sfx.gd -> (categoria, dove si sente)
    "shotgun": ("Armi e chela", "doppietta (chela, modalità 2): sparo"), "pump": ("Armi e chela", "doppietta: ricarica"),
    "sniper": ("Armi e chela", "chela-cecchino: sparo"), "bolt": ("Armi e chela", "cecchino: otturatore a leva"),
    "casing": ("Armi e chela", "bossolo che cade"), "flame_start": ("Armi e chela", "lanciafiamme: accensione"),
    "flame": ("Armi e chela", "lanciafiamme: getto continuo"), "bolla": ("Armi e chela", "chela a bolle: colpo"),
    "shot": ("Armi e chela", "colpo base"), "superblast": ("Armi e chela", "supercarica"), "claw_switch": ("Armi e chela", "cambio di modalità della chela"),
    "snap": ("Armi e chela", "chela che scatta"), "big_snap": ("Armi e chela", "chela, colpo forte"), "molotov": ("Armi e chela", "molotov lanciata"),
    "explode": ("Armi e chela", "esplosione"), "fire": ("Armi e chela", "fuoco che brucia"), "punch": ("Armi e chela", "pugno della sinistra"),
    "crack": ("Armi e chela", "bottiglia che si rompe"), "cards": ("Armi e chela", "magia delle carte"), "syringe": ("Armi e chela", "iniezione"),
    "urlo": ("Armi e chela", "urlo del diavolo (U)"),
    "groan": ("Nemici", "lamento degli zombie"), "growl": ("Nemici", "ringhio di un nemico che si avvicina"), "roar": ("Nemici", "ruggito di un boss"),
    "howl": ("Nemici", "ululato delle bestie del Circeo"), "bite": ("Nemici", "morso che colpisce"), "boss": ("Nemici", "comparsa del boss"),
    "scream": ("Nemici", "urlo"), "headshot": ("Nemici", "colpo in testa o nel punto debole"), "hit": ("Nemici", "colpo a segno"),
    "hurt": ("Giocatore", "Aniele ferito"), "heart": ("Giocatore", "battito a poca vita"), "fall": ("Giocatore", "caduta"),
    "step": ("Giocatore", "passi sull'erba e sulla terra"), "step_hard": ("Giocatore", "passi su pavimento duro"), "step_wood": ("Giocatore", "passi sul legno (nuovo)"),
    "splash": ("Giocatore", "acqua"), "grilli": ("Ambiente", "grilli di Bella Farnia: tacciono quando c'è un nemico (nuovo)"),
    "wind": ("Ambiente", "vento"), "radio": ("Ambiente", "radio a valvole accesa senza corrente"), "suspense": ("Ambiente", "tensione"),
    "door": ("Ambiente", "porta"), "locked": ("Ambiente", "porta chiusa a chiave"), "search": ("Interfaccia", "frugare"),
    "pick": ("Interfaccia", "raccogliere un oggetto"), "attach": ("Interfaccia", "montare un pezzo"), "saved": ("Interfaccia", "salvataggio"),
    "click": ("Interfaccia", "clic di menu"),
}
ZONE = ["bella_farnia", "colle_piuccio", "conad", "conad_notte", "circeo", "sabaudia"]


def genera():
    os.makedirs(MED, exist_ok=True)
    sez = []
    obs = osservazioni()
    metr = {}
    for d in cartelle():
        for k, v in metriche(d).items():
            metr.setdefault(k, {"cartella": d, **v})

    # 1. Prima e dopo
    righe = []
    for k in sorted(obs):
        if "prima" in obs[k] and "dopo" in obs[k]:
            p, pd = obs[k]["prima"]
            a, ad = obs[k]["dopo"]
            righe.append(f'<div class=coppia><h4>{E(k.replace("osserva_", "").replace("_", " "))}</h4><div class=due>'
                         f'{fig(p, "prima", os.path.relpath(pd, R))}{fig(a, "dopo", os.path.relpath(ad, R))}</div></div>')
    sez.append(("prima-dopo", "Prima e dopo", "Stessa inquadratura fissa (<code>osserva_*</code>), codice vecchio contro codice attuale. "
                "«Prima» viene dalle cartelle marcate <code>ETICHETTA.txt</code> = prima."
                + ("".join(righe) or "<p class=nota>Nessuna serie «prima» marcata: lanciare le osservazioni sul codice vecchio e scrivere «prima» in ETICHETTA.txt.</p>")))

    # 2. Luoghi: giorno, notte, interni, per zona
    blocchi = []
    for z in ZONE:
        fs = [(k, v["dopo"]) for k, v in sorted(obs.items()) if k.startswith(f"osserva_{z}_") and "dopo" in v]
        if not fs:
            continue
        tag = "notte" if z in NOTTE else "giorno"
        figs = "".join(fig(f, k.replace(f"osserva_{z}_", "").replace("_", " ") + (" · interno" if "interno" in k or "dentro" in k else ""), os.path.relpath(d, R)) for k, (f, d) in fs)
        blocchi.append(f'<h3>{E(z.replace("_", " ").title())} <small class="tag {tag}">{tag}</small></h3><div class=griglia>{figs}</div>')
    sez.append(("luoghi", "Luoghi", "La foto più recente di ogni inquadratura fissa, per zona. Giorno e notte come li vede il giocatore, qualità Media."
                + "".join(blocchi)))

    # 3. Personaggi e boss
    gal = None
    for d in cartelle():
        if glob.glob(os.path.join(d, "galleria_*.png")):
            gal = d
            break
    if gal:
        fs = sorted(glob.glob(os.path.join(gal, "galleria_*.png")))
        figs = "".join(fig(f, os.path.basename(f)[9:-4].lstrip("0123456789_").replace("_", " "), os.path.relpath(gal, R)) for f in fs)
        sez.append(("creature", "Personaggi e boss", f"Dal gioco (<code>t_galleria</code>): fronte, tre quarti, volto; i boss anche da dietro.<div class=griglia>{figs}</div>"))

    # 4. Asset
    figs = "".join(fig(f, os.path.basename(f)[:-4], "Blender, art/previews") for f in sorted(glob.glob(os.path.join(R, "art", "previews", "*.png"))))
    vet = next((d for d in cartelle() if glob.glob(os.path.join(d, "vetrina_*.png"))), None)
    vfigs = "".join(fig(f, os.path.basename(f)[8:-4].replace("vetrina_", "").replace("_", " "), os.path.relpath(vet, R))
                    for f in sorted(glob.glob(os.path.join(vet, "vetrina_*.png")))) if vet else ""
    reg = []
    for f in sorted(glob.glob(os.path.join(R, "art", "registro", "*.json"))):
        d = json.load(open(f))
        reg.append([d.get("id", ""), d.get("categoria", ""), str(d.get("poligoni", "") or ""), d.get("licenza", ""), d.get("stato", ""), str(d.get("costo_eur", 0))])
    sez.append(("asset", "Asset", "Anteprime della Asset Factory (Blender) e gli stessi asset importati nel motore (<code>t_vetrina</code>)."
                f"<h3>Nel motore</h3><div class=griglia>{vfigs or '<p class=nota>nessuna vetrina</p>'}</div>"
                f"<h3>Anteprime Blender</h3><div class=griglia>{figs}</div>"
                f"<h3>Registro</h3>{tab_html([['id', 'categoria', 'triangoli', 'licenza', 'stato', 'costo €']] + reg)}"))

    # 5. Proposte
    pf = sorted(glob.glob(os.path.join(R, "art", "concepts", "**", "*.jpg"), recursive=True) + glob.glob(os.path.join(R, "art", "concepts", "**", "*.png"), recursive=True))
    sez.append(("proposte", "Proposte da decidere", "Immagini di proposte che NON sono nel gioco (vedi docs/studio/PROPOSTE_NARRATIVE.md)."
                f"<div class=griglia>{''.join(fig(f, os.path.relpath(f, os.path.join(R, 'art', 'concepts')), 'art/concepts') for f in pf)}</div>"))

    # 6. Audio: per categoria, con dove si sente
    gruppi = {}
    for f in sorted(glob.glob(os.path.join(R, "media", "anteprime_suoni", "*.wav"))):
        k = os.path.basename(f)[6:-4]
        cat, uso = SUONI.get(re.sub(r"\d+$", "", k), ("Altro", "uso non annotato"))
        u, rel = media(f)
        gruppi.setdefault(cat, []).append(f'<div class=suono><b>{E(k.replace("_", " "))}</b><small class=uso>{E(uso)}</small>'
                                          f'<audio controls preload=none src="{u}"></audio><small>{E(rel)} · sintetizzato dal gioco</small></div>')
    for f in sorted(glob.glob(os.path.join(R, "godot", "audio", "**", "*.*"), recursive=True)):
        if f.endswith(".import") or os.path.isdir(f):
            continue
        u, rel = media(f)
        gruppi.setdefault("File dell'autore", []).append(f'<div class=suono><b>{E(os.path.basename(f))}</b><audio controls preload=none src="{u}"></audio><small>{E(rel)}</small></div>')
    ordine = ["Armi e chela", "Nemici", "Giocatore", "Ambiente", "Interfaccia", "File dell'autore", "Altro"]
    corpo_a = "".join(f"<h3>{E(c)} <small class=nota>({len(gruppi[c])})</small></h3><div class=suoni>{''.join(gruppi[c])}</div>" for c in ordine if c in gruppi)
    sez.append(("audio", "Ascolto", "Ogni suono è il file reale che il gioco usa: i sintetizzati sono esportati dal motore con "
                "<code>MODO=finestra godot/tools/prova_tutto.sh suoni</code>. Nessuno è ancora stato giudicato dall'autore (DEC-07): "
                "per ognuno basta dire tieni / rifai / togli." + corpo_a))

    # 7. Video
    vids = sorted(glob.glob(os.path.join(R, "media", "video", "*.mp4")))
    vh = "".join(f'<figure><video controls preload=metadata src="{media(f)[0]}"></video><figcaption>{E(os.path.basename(f))}<span>Godot --write-movie</span></figcaption></figure>' for f in vids)
    nota_v = ("Registrate con il Movie Maker di Godot (<code>--write-movie --fixed-fps 30</code>) durante le prove del bot: "
              "il contatore FPS in alto misura la registrazione, non il gioco. Le prestazioni vere sono nella sezione Prestazioni.")
    sez.append(("video", "Registrazioni", nota_v + (vh and f"<div class=griglia>{vh}</div>" or "<p class=nota>Nessuna registrazione.</p>")))

    # 8. Prestazioni
    rows = [["inquadratura", "FPS", "p99 ms", "draw call", "triangoli", "cartella"]]
    for k in sorted(metr):
        v = metr[k]
        rows.append([k.replace("osserva_", ""), f"{v['fps']:.1f}", f"{v['p99']:.1f}", str(v["dc"]), f"{v['tri']:,}".replace(",", "."), os.path.basename(v["cartella"])])
    cond = condizioni(next(iter(cartelle()), R))
    base = open(os.path.join(R, "docs", "studio", "PERFORMANCE_BASELINE.md")).read()
    sez.append(("prestazioni", "Prestazioni", "Ultima misura di ogni inquadratura. Gli FPS si confrontano solo a parità di condizioni (stessa ora, alimentazione, risoluzione)."
                f"<pre>{E(cond)}</pre>{tab_html(rows)}<h3>Misure di riferimento</h3>{tab_html(tabella_md(base, 'Bella Farnia, qualità Media'))}"))

    # 9. Integrazioni e decisioni
    integ = open(os.path.join(R, "docs", "studio", "INTEGRATIONS.md")).read() if os.path.exists(os.path.join(R, "docs", "studio", "INTEGRATIONS.md")) else ""
    tq = open(os.path.join(R, "docs", "studio", "TASK_QUEUE.md")).read()
    sez.append(("integrazioni", "Integrazioni", tab_html(tabella_md(integ, "## Stato"))))
    sez.append(("decisioni", "Decisioni aperte", tab_html(tabella_md(tq, "## Aspettano l'autore")) + "<h3>Lavori pronti</h3>" + tab_html(tabella_md(tq, "## Pronti"))))

    nav = "".join(f'<a href="#{i}">{E(t)}</a>' for i, t, _ in sez)
    corpo = "".join(f'<section id="{i}"><h2>{E(t)}</h2>{c}</section>' for i, t, c in sez)
    ora = datetime.datetime.now().strftime("%d/%m/%Y %H:%M")
    ramo = subprocess.run(["git", "-C", R, "log", "-1", "--format=%h %s"], capture_output=True, text=True).stdout.strip()
    pagina = PAGINA.replace("{NAV}", nav).replace("{CORPO}", corpo).replace("{ORA}", E(ora)).replace("{COMMIT}", E(ramo[:110]))
    open(os.path.join(OUT, "index.html"), "w").write(pagina)
    print("scritta", os.path.relpath(os.path.join(OUT, "index.html"), R), "con", len(os.listdir(MED)), "file in media/")


PAGINA = """<!doctype html><html lang=it><head><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1">
<title>Papyrus · Galleria</title><style>
:root{--bg:#121211;--fg:#e8e4da;--mut:#9a958a;--lin:#2b2a27;--acc:#d9893a;--ver:#7fae8a;--card:#1a1a18}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--fg);font:15px/1.5 -apple-system,system-ui,sans-serif}
header{padding:28px 20px 8px;max-width:1400px;margin:auto}h1{font:700 30px/1 Impact,'Arial Narrow',sans-serif;letter-spacing:.04em;margin:0}
header p{color:var(--mut);margin:6px 0 0;font-size:13px}nav{position:sticky;top:0;z-index:5;background:rgba(18,18,17,.94);backdrop-filter:blur(6px);
border-bottom:1px solid var(--lin);display:flex;gap:4px;overflow-x:auto;padding:8px 16px}nav a{color:var(--mut);text-decoration:none;padding:6px 10px;border-radius:6px;white-space:nowrap;font-size:14px}
nav a:hover{color:var(--fg);background:var(--card)}main{max-width:1400px;margin:auto;padding:0 16px 80px}section{padding-top:28px}
h2{font:700 22px/1.2 Impact,'Arial Narrow',sans-serif;letter-spacing:.03em;border-bottom:1px solid var(--lin);padding-bottom:6px}h3{margin:22px 0 8px;font-size:16px}
h4{margin:14px 0 6px;color:var(--mut);font-weight:600;text-transform:capitalize}.griglia{display:grid;grid-template-columns:repeat(auto-fill,minmax(280px,1fr));gap:12px}
.due{display:grid;grid-template-columns:1fr 1fr;gap:8px}figure{margin:0;background:var(--card);border:1px solid var(--lin);border-radius:8px;overflow:hidden}
figure img,figure video{display:block;width:100%;height:auto;background:#000}figcaption{padding:6px 10px;font-size:13px;display:flex;justify-content:space-between;gap:8px}
figcaption span{color:var(--mut);font:11px ui-monospace,monospace;text-align:right;overflow-wrap:anywhere}table{border-collapse:collapse;width:100%;font-size:13px;margin:8px 0;display:block;overflow-x:auto}
th,td{border-bottom:1px solid var(--lin);padding:6px 8px;text-align:left;vertical-align:top}th{color:var(--mut);font-weight:600}code,pre{font:12px ui-monospace,monospace}
pre{background:var(--card);padding:10px;border-radius:6px;white-space:pre-wrap;color:var(--mut)}.nota{color:var(--mut)}.tag{font:600 11px system-ui;padding:2px 7px;border-radius:10px;margin-left:6px;vertical-align:middle}
.tag.giorno{background:#3a3424;color:#e6cf8f}.tag.notte{background:#1f2a35;color:#9cc0e0}.suoni{display:grid;grid-template-columns:repeat(auto-fill,minmax(300px,1fr));gap:10px}
.suono{background:var(--card);border:1px solid var(--lin);border-radius:8px;padding:10px;display:flex;flex-direction:column;gap:6px}.suono audio{width:100%}.suono small{color:var(--mut);font:11px ui-monospace,monospace}.suono small.uso{font:13px system-ui;color:var(--fg);opacity:.8}
@media(max-width:640px){.due{grid-template-columns:1fr}h1{font-size:24px}}
</style></head><body><header><h1>PAPYRUS · GALLERIA</h1><p>Generata il {ORA} da <code>tools/galleria/genera.py</code> · ultimo commit {COMMIT} · solo risultati reali: ogni immagine dice da quale cartella viene.</p></header>
<nav>{NAV}</nav><main>{CORPO}</main></body></html>"""

if __name__ == "__main__":
    genera()
