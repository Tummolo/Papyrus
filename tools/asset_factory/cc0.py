#!/usr/bin/env python3
"""Asset CC0 da Poly Haven (polyhaven.com, licenza CC0 1.0: nessuna attribuzione obbligatoria, uso commerciale libero).
  cerca PAROLA [--modelli]      elenca gli asset il cui nome o le cui categorie contengono PAROLA
  scarica ID [--ris 1k]         texture: colore, normale (OpenGL), rugosità, occlusione in art/source/cc0/texture/ID/
                                modello: glTF con le sue texture in art/source/cc0/ID/ (poi `pipeline.py importa`)
  elenco                        ciò che è già scaricato, con licenza e controllo md5
Ogni file scaricato viene confrontato con l'md5 dichiarato dall'API. Autorizzazione dell'autore: 3/12/2026 (DEC-04).
Solo libreria standard. Lo user-agent è generico: nessun dato personale lascia la macchina."""
import argparse, datetime, hashlib, json, os, re, ssl, sys, urllib.request

RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
API = "https://api.polyhaven.com"
UA = {"User-Agent": "papyrus-asset-factory/2.0"}
TEX = os.path.join(RADICE, "art", "source", "cc0", "texture")   # sorgenti per Blender: Godot non le importa
MOD = os.path.join(RADICE, "art", "source", "cc0")
REG = os.path.join(RADICE, "art", "registro")
ATTR = os.path.join(RADICE, "godot", "assets", "ATTRIBUTION.txt")
# python.org su macOS non vede i certificati di sistema: si usa il loro file, la verifica resta accesa.
CTX = ssl.create_default_context(cafile="/etc/ssl/cert.pem" if os.path.exists("/etc/ssl/cert.pem") else None)
MAPPE = {"Diffuse": "colore", "nor_gl": "normale", "Rough": "rugosita", "AO": "occlusione"}
LICENZA = "CC0 1.0 (Poly Haven, https://polyhaven.com/license)"


def get(url, binario=False):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60, context=CTX) as r:
        b = r.read()
    return b if binario else json.loads(b)


def salva(url, dst, md5):
    b = get(url, True)
    h = hashlib.md5(b).hexdigest()
    if md5 and h != md5:
        raise RuntimeError(f"md5 diverso per {url}: {h} invece di {md5}")
    if not md5:
        print(f"AVVISO: l'API non dichiara l'md5 di {url}: file non verificato", file=sys.stderr)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    open(dst, "wb").write(b)
    return len(b)


def cerca(parola, modelli):
    d = get(f"{API}/assets?t={'models' if modelli else 'textures'}")
    for k, v in sorted(d.items()):
        if parola in k or any(parola in c for c in v.get("categories", [])):
            print(f"{k:34} {', '.join(v.get('categories', [])[:5])}")


def scheda(i, tipo, file, peso, info):
    os.makedirs(REG, exist_ok=True)
    d = {"id": "cc0_" + i, "nome": info.get("name", i), "categoria": tipo, "descrizione": "Asset CC0 scaricato da Poly Haven",
         "origine": f"https://polyhaven.com/a/{i}", "licenza": LICENZA, "autore": ", ".join(info.get("authors", {}).keys()) or "Poly Haven",
         "prompt": None, "seed": None, "modello_generativo": None, "versione": 1, "data": datetime.date.today().isoformat(),
         "file": [os.path.relpath(f, RADICE) for f in file], "kb": round(peso / 1024, 1), "stato": "SCARICATO", "costo_eur": 0}
    json.dump(d, open(os.path.join(REG, f"cc0_{i}.json"), "w"), indent=1, ensure_ascii=False, sort_keys=True)
    riga = f"- {i} ({tipo}): {LICENZA}, autori {d['autore']}, {d['origine']}\n"
    testo = open(ATTR).read() if os.path.exists(ATTR) else ""
    if riga not in testo:
        if "## CC0 da Poly Haven" not in testo:
            testo += "\n## CC0 da Poly Haven (cc0.py)\n"
        open(ATTR, "w").write(testo + riga)


def scarica(i, ris):
    if not re.fullmatch(r"[A-Za-z0-9_]{1,60}", i):
        sys.exit(f"id Poly Haven non valido: {i!r}")
    info = get(f"{API}/info/{i}")
    files = get(f"{API}/files/{i}")
    presi, peso = [], 0
    if info.get("type") == 1:   # texture
        for k, nome in MAPPE.items():
            v = files.get(k, {}).get(ris, {}).get("jpg") or files.get(k, {}).get(ris, {}).get("png")
            if not v:
                continue
            dst = os.path.join(TEX, i, f"{nome}.{v['url'].rsplit('.', 1)[1]}")
            peso += salva(v["url"], dst, v.get("md5"))
            presi.append(dst)
        tipo = "texture"
    elif info.get("type") == 2:  # modello
        g = files["gltf"][ris]["gltf"]
        dst = os.path.join(MOD, i, os.path.basename(g["url"]))
        peso += salva(g["url"], dst, g.get("md5"))
        presi.append(dst)
        for rel, v in g.get("include", {}).items():
            d2 = os.path.normpath(os.path.join(MOD, i, rel))
            if os.path.commonpath([d2, os.path.join(MOD, i)]) != os.path.join(MOD, i):
                raise RuntimeError("percorso fuori cartella: " + rel)
            peso += salva(v["url"], d2, v.get("md5"))
            presi.append(d2)
        tipo = "modello"
    else:
        sys.exit("tipo non gestito (gli HDRI non servono al gioco)")
    scheda(i, tipo, presi, peso, info)
    print(f"OK {i}: {len(presi)} file, {peso / 1024:.0f} KB, {LICENZA}")


def elenco():
    for f in sorted(os.listdir(REG)):
        if f.startswith("cc0_"):
            d = json.load(open(os.path.join(REG, f)))
            mancano = [x for x in d["file"] if not os.path.exists(os.path.join(RADICE, x))]
            print(f"{d['id']:30} {d['categoria']:8} {d['kb']:>7} KB  {'MANCANO ' + str(len(mancano)) if mancano else 'completo'}")


if __name__ == "__main__":
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    s = a.add_subparsers(dest="cmd", required=True)
    c = s.add_parser("cerca"); c.add_argument("parola"); c.add_argument("--modelli", action="store_true")
    c = s.add_parser("scarica"); c.add_argument("id", nargs="+"); c.add_argument("--ris", default="1k")
    s.add_parser("elenco")
    x = a.parse_args()
    if x.cmd == "cerca":
        cerca(x.parola, x.modelli)
    elif x.cmd == "scarica":
        for i in x.id:
            scarica(i, x.ris)
    else:
        elenco()
