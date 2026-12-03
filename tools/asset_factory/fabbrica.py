#!/usr/bin/env python3
"""Papyrus Asset Factory: specifica -> Blender -> validazione -> registro -> anteprima -> gioco.
  genera ID...      costruisce gli asset da art/specifiche/ID.json (Blender senza finestra), valida e registra
  lotto             genera tutte le specifiche il cui GLB manca o è più vecchio della ricetta
  valida [ID...]    controlli tecnici (senza ID: tutti i GLB in godot/assets)
  censisci          crea le schede mancanti per gli asset già nel gioco (non tocca quelle esistenti)
  duplicati         file identici per contenuto
  report            riscrive docs/studio/ASSET_REGISTRY.md
  annulla ID        ripristina la versione precedente salvata da genera
Solo libreria standard + numpy. Nessun servizio a pagamento: il budget è in docs/studio/COST_TRACKER.md."""
import datetime, glob, hashlib, json, os, shutil, struct, subprocess, sys

import numpy as np

RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
P = lambda *a: os.path.join(RADICE, *a)
SPEC, REG, PROPS, PREV, BACK = P("art", "specifiche"), P("art", "registro"), P("godot", "assets", "props"), P("art", "previews"), P("art", ".backup")
RICETTE = P("tools", "blender", "props.py")
PIPELINE = P("tools", "blender", "pipeline.py")


def leggi_glb(f):
    """Misure di un GLB lette dal file: triangoli, ingombro, materiali, attributi, triangoli degeneri."""
    b = open(f, "rb").read()
    if b[:4] != b"glTF":
        raise ValueError("non è un GLB")
    n, off, js, bin_ = len(b), 12, None, b""
    while off < n:
        l, t = struct.unpack_from("<II", b, off)
        c = b[off + 8: off + 8 + l]
        if t == 0x4E4F534A:
            js = json.loads(c)
        elif t == 0x004E4942:
            bin_ = c
        off += 8 + l
    TIPI = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
    COMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}

    def acc(i):
        a = js["accessors"][i]
        v = js["bufferViews"][a["bufferView"]]
        dt, k = np.dtype(TIPI[a["componentType"]]), COMP[a["type"]]
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        passo = v.get("byteStride", 0)
        if passo and passo != dt.itemsize * k:
            return np.stack([np.frombuffer(bin_, dt, k, o + r * passo) for r in range(a["count"])])
        return np.frombuffer(bin_, dt, a["count"] * k, o).reshape(-1, k)
    tri = deg = 0
    lo, hi = np.full(3, 1e9), np.full(3, -1e9)
    senza_uv, senza_norm, colori, vert = [], [], False, 0
    # le mesh di collisione ("-colonly", "-convcolonly": Godot ne fa solo forme fisiche) non contano come geometria visibile
    coll = {x["mesh"] for x in js.get("nodes", []) if "mesh" in x and "colonly" in x.get("name", "")}
    for mi, me in enumerate(js.get("meshes", [])):
        if mi in coll:
            continue
        for p in me["primitives"]:
            at = p["attributes"]
            pos = acc(at["POSITION"]).astype(np.float64)
            vert += len(pos)
            lo, hi = np.minimum(lo, pos.min(0)), np.maximum(hi, pos.max(0))
            ix = (acc(p["indices"]).ravel() if "indices" in p else np.arange(len(pos))).astype(np.int64).reshape(-1, 3)
            tri += len(ix)
            a, c, d = pos[ix[:, 0]], pos[ix[:, 1]], pos[ix[:, 2]]
            deg += int((np.linalg.norm(np.cross(c - a, d - a), axis=1) < 1e-12).sum())
            if "NORMAL" not in at:
                senza_norm.append(me.get("name", "?"))
            if "TEXCOORD_0" not in at:
                senza_uv.append(me.get("name", "?"))
            colori |= any(k.startswith("COLOR") for k in at)
    return {"triangoli": tri, "vertici": vert, "degeneri": deg, "min": [round(float(x), 3) for x in lo], "max": [round(float(x), 3) for x in hi],
            "dimensioni_m": [round(float(x), 3) for x in hi - lo], "materiali": [m.get("name", "?") for m in js.get("materials", [])],
            "mesh": [m.get("name", "?") for m in js.get("meshes", [])], "colori_vertici": colori, "senza_uv": senza_uv, "senza_normali": senza_norm,
            "immagini": len(js.get("images", [])), "collisioni": len(coll), "nodi": [x.get("name", "") for x in js.get("nodes", [])], "kb": round(n / 1024, 1)}


def spec_di(i):
    f = os.path.join(SPEC, i + ".json")
    return json.load(open(f)) if os.path.exists(f) else {}


def scheda_di(i):
    f = os.path.join(REG, i + ".json")
    return json.load(open(f)) if os.path.exists(f) else {}


def salva_scheda(d):
    os.makedirs(REG, exist_ok=True)
    json.dump(d, open(os.path.join(REG, d["id"] + ".json"), "w"), indent=1, ensure_ascii=False, sort_keys=True)


def controlla(f, sp):
    err, avv = [], []
    try:
        m = leggi_glb(f)
    except Exception as e:
        return None, [f"illeggibile: {e}"], []
    if m["triangoli"] == 0:
        err.append("nessun triangolo")
    if m["degeneri"]:
        avv.append(f"{m['degeneri']} triangoli degeneri")
    if m["senza_normali"]:
        err.append("normali mancanti: " + ", ".join(m["senza_normali"]))
    if m["senza_uv"] and not m["colori_vertici"]:
        err.append("niente UV e niente colori nei vertici")
    mt = sp.get("max_triangoli")
    if mt and sp.get("varianti"):   # il budget è per variante
        mt *= max(1, len(m["mesh"]))
    if mt and m["triangoli"] > mt:
        err.append(f"{m['triangoli']} triangoli su {mt} ammessi")
    att = sp.get("dimensioni_m")
    if att:
        for k, (a, b) in enumerate(zip(m["dimensioni_m"], att)):
            if b and abs(a - b) / b > 0.25:
                err.append(f"dimensione {'xyz'[k]} {a} m, attesa {b} m (±25%)")
        if abs(m["min"][1]) > 0.06:
            err.append(f"la base non è a terra (y minima {m['min'][1]})")
    if sp and not m["collisioni"] and sp.get("collisione", "nel codice") == "nel modello":
        err.append("manca la collisione nel modello")
    return m, err, avv


def percorso(i):
    c = [os.path.join(PROPS, i + ".glb")] + glob.glob(P("godot", "assets", "*", i + ".glb"))
    return next((x for x in c if os.path.exists(x)), None)


def blender(*a, script=RICETTE, env=None):
    r = subprocess.run(["blender", "-b", "--factory-startup", "--python", script, "--", *a], capture_output=True, text=True, timeout=900,
                       env={**os.environ, **(env or {})})
    out = r.stdout + r.stderr
    if "FATTO" not in r.stdout or "Traceback" in out:
        coda = [x for x in out.splitlines() if x.strip()][-12:]
        raise RuntimeError("Blender ha fallito:\n" + "\n".join(coda))
    return [x for x in r.stdout.splitlines() if x.startswith("FATTO")]


def genera(ids):
    os.makedirs(PROPS, exist_ok=True), os.makedirs(PREV, exist_ok=True), os.makedirs(BACK, exist_ok=True)
    ko = 0
    for i in ids:
        sp = spec_di(i)
        if not sp:
            print("MANCA la specifica", i); ko += 1; continue
        dst = os.path.join(PROPS, i + ".glb")
        vecchio = os.path.exists(dst)
        if vecchio:
            shutil.copy2(dst, os.path.join(BACK, i + ".glb"))
        pv = os.path.join(PREV, i + ".png")
        try:
            if sp.get("pipeline") == "costruisci":      # Asset Factory 2.0: PBR CC0, collisioni, LOD (tools/blender/pipeline.py)
                fatto = blender("costruisci", sp["generatore"], dst, pv, i, str(sp["max_triangoli"]), script=PIPELINE,
                               env={"PAPYRUS_VARIANTI": "1"} if sp.get("varianti") else None)
            elif sp.get("pipeline") == "importa":       # modello esterno (CC0 o, con budget, Meshy) da art/source/
                fatto = blender("importa", P(sp["sorgente"]), dst, pv, i, str(sp["max_triangoli"]), *([str(sp["altezza_m"])] if sp.get("altezza_m") else []), script=PIPELINE,
                               env={**({"PAPYRUS_SENZA_COLLISIONE": "1"} if sp.get("collisione") == "nessuna" else {}), **({"PAPYRUS_VARIANTI": "1"} if sp.get("varianti") else {}),
                                    **({"PAPYRUS_TEXTURE_PX": str(sp["texture_px"])} if sp.get("texture_px") else {})})
            else:
                fatto = blender(sp["generatore"], dst, pv)
            print(*fatto)
        except Exception as e:
            print("ERRORE", i, e); ko += 1; continue
        m, err, avv = controlla(dst, sp)
        old = scheda_di(i)
        salva_scheda({"id": i, "nome": sp["nome"], "categoria": sp["categoria"], "descrizione": sp["descrizione"], "origine": sp.get("origine", "procedurale, Blender"),
                      "licenza": sp.get("licenza", "opera originale del progetto"), "autore": sp.get("autore", "Papyrus (ricetta in tools/blender/props.py)"), "prompt": None, "seed": sp.get("seed", 1),
                      "modello_generativo": None, "versione": old.get("versione", 0) + 1, "data": datetime.date.today().isoformat(), "file": os.path.relpath(dst, RADICE),
                      "poligoni": m["triangoli"] if m else None, "texture": sp.get("texture", "colori nei vertici con occlusione cotta"), "materiali": m["materiali"] if m else [],
                      "dimensioni_m": m["dimensioni_m"] if m else None, "collisioni": sp.get("collisione", "nel codice"), "lod": sp.get("lod", "nessuno") + (f" (stima {fatto[0].split('lod ')[1].split(' coll')[0]} triangoli)" if sp.get("pipeline") and "lod " in fatto[0] else ""),
                      "scene": sp.get("scene", []), "stato": "VALIDATO" if not err else "ERRORE", "errori": err, "avvisi": avv, "costo_eur": 0})
        print(f"{'OK ' if not err else 'KO '} {i}: {m['triangoli'] if m else '?'} triangoli, {m['dimensioni_m'] if m else '?'} m", *err, *avv)
        ko += bool(err)
    return ko


def valida(ids):
    files = [percorso(i) for i in ids] if ids else sorted(glob.glob(P("godot", "assets", "**", "*.glb"), recursive=True))
    ko = 0
    for f in files:
        i = os.path.basename(f)[:-4]
        m, err, avv = controlla(f, spec_di(i) if "props" in f else {})
        ko += bool(err)
        print(f"{'ERRORE' if err else 'AVVISO' if avv else 'OK':7} {os.path.relpath(f, RADICE):46} {m['triangoli'] if m else 0:6} tri", "; ".join(err + avv))
    return ko


def censisci():
    n = 0
    for f in sorted(glob.glob(P("godot", "assets", "**", "*.glb"), recursive=True)):
        i = os.path.basename(f)[:-4]
        if scheda_di(i):
            continue
        cat = os.path.basename(os.path.dirname(f))
        m, err, avv = controlla(f, {})
        lic = {"mostri": "CC0 (MPFB/MakeHuman) + opera originale", "mano": "CC0 (MPFB/MakeHuman)"}.get(cat, "opera originale del progetto")
        salva_scheda({"id": i, "nome": i, "categoria": cat, "descrizione": "asset già nel gioco, censito", "origine": "procedurale, Blender", "licenza": lic,
                      "autore": "Papyrus", "prompt": None, "seed": None, "modello_generativo": None, "versione": 1, "file": os.path.relpath(f, RADICE),
                      "poligoni": m["triangoli"], "texture": "1024 px cotte" if glob.glob(f[:-4] + "_albedo.png") else "colori nei vertici o materiale nel codice", "materiali": m["materiali"],
                      "dimensioni_m": m["dimensioni_m"], "collisioni": "nel codice", "lod": "nessuno", "scene": [], "stato": "VALIDATO" if not err else "ERRORE", "errori": err, "avvisi": avv, "costo_eur": 0})
        n += 1
    print("censiti", n)
    return 0


def duplicati():
    per = {}
    for f in glob.glob(P("godot", "assets", "**", "*"), recursive=True) + glob.glob(P("godot", "audio", "**", "*"), recursive=True):
        if os.path.isfile(f) and not f.endswith(".import"):
            per.setdefault(hashlib.sha256(open(f, "rb").read()).hexdigest(), []).append(os.path.relpath(f, RADICE))
    d = [v for v in per.values() if len(v) > 1]
    for v in d:
        print("UGUALI:", *v)
    print("gruppi di duplicati:", len(d))
    return 0


def report():
    r = [json.load(open(f)) for f in sorted(glob.glob(os.path.join(REG, "*.json")))]
    righe = ["# Registro degli asset", "", f"Generato da `tools/asset_factory/fabbrica.py report` il {datetime.date.today()}. Le schede complete sono in `art/registro/`.", "",
             "| ID | Categoria | Triangoli | Dimensioni (m) | Licenza | Versione | Stato | Costo |", "|---|---|---|---|---|---|---|---|"]
    for a in r:
        righe.append(f"| {a['id']} | {a['categoria']} | {a.get('poligoni') or '—'} | {' × '.join(str(x) for x in a.get('dimensioni_m') or [])} | {a['licenza']} | {a.get('versione', 1)} | {a['stato']}{' (' + '; '.join(a['avvisi']) + ')' if a.get('avvisi') else ''} | {a.get('costo_eur', 0)} € |")
    open(P("docs", "studio", "ASSET_REGISTRY.md"), "w").write("\n".join(righe) + "\n")
    print("asset nel registro:", len(r))
    return 0


def lotto():
    m = [os.path.basename(f)[:-5] for f in sorted(glob.glob(os.path.join(SPEC, "*.json")))]
    da = [i for i in m if not os.path.exists(os.path.join(PROPS, i + ".glb")) or os.path.getmtime(os.path.join(PROPS, i + ".glb")) < max(os.path.getmtime(PIPELINE if spec_di(i).get("pipeline") else RICETTE), os.path.getmtime(os.path.join(SPEC, i + ".json")))]
    print("da generare:", da or "niente (cache valida)")
    return genera(da)


def annulla(ids):
    for i in ids:
        b = os.path.join(BACK, i + ".glb")
        if not os.path.exists(b):
            print("nessuna versione precedente di", i); return 1
        shutil.copy2(b, os.path.join(PROPS, i + ".glb")); print("ripristinato", i)
    return 0


if __name__ == "__main__":
    a = sys.argv[1:]
    F = {"genera": lambda: genera(a[1:]), "lotto": lotto, "valida": lambda: valida(a[1:]), "censisci": censisci, "duplicati": duplicati, "report": report, "annulla": lambda: annulla(a[1:])}
    if not a or a[0] not in F:
        print(__doc__); sys.exit(2)
    sys.exit(1 if F[a[0]]() else 0)
