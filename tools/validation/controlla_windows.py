#!/usr/bin/env python3
"""Controlli statici di portabilità verso Windows (non sostituiscono una prova su un PC vero: DEC-08).
  python3 tools/validation/controlla_windows.py
1. Ogni percorso res:// citato nel codice esiste con le maiuscole ESATTE (macOS non le distingue, il PCK esportato sì).
2. Niente percorsi assoluti macOS/Unix nel codice del gioco (/Users, /Applications, /tmp, ~).
3. Chiamate dipendenti dal sistema (OS.execute, OS.shell_open, OS.get_name) elencate per una revisione a mano.
4. Nomi di file che su Windows sono vietati o collidono (stesso nome a parte le maiuscole, caratteri <>:"|?*, nomi riservati).
5. Preset di esportazione Windows presente in export_presets.cfg.
Esce con 1 se trova errori (2 e 4 sono errori; 3 è un elenco)."""
import os, re, sys

R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
G = os.path.join(R, "godot")
err, avv = [], []

tutti = []
for d, ds, fs in os.walk(G):
    ds[:] = [x for x in ds if x not in (".godot", ".import")]
    for f in fs:
        tutti.append(os.path.relpath(os.path.join(d, f), G).replace(os.sep, "/"))
esatti = set(tutti)
per_minuscolo = {}
for f in tutti:
    per_minuscolo.setdefault(f.lower(), []).append(f)

codice = [f for f in tutti if f.endswith((".gd", ".tscn", ".tres", ".godot", ".cfg"))]
for f in codice:
    testo = open(os.path.join(G, f), errors="replace").read()
    for m in re.finditer(r'res://([^"\'\s%)]+)', testo):
        p = m.group(1).rstrip(".,;")
        if "*" in p or "{" in p or p.endswith("/"):
            continue
        if p not in esatti and not any(x.startswith(p + "/") for x in esatti):
            simili = per_minuscolo.get(p.lower())
            if simili:
                err.append(f"{f}: res://{p} esiste solo come {simili[0]} (maiuscole diverse: si rompe nel PCK)")
            elif not re.search(r"\.(import|uid)$", p):
                avv.append(f"{f}: res://{p} non trovato (forse generato a runtime)")
    if f.endswith(".gd"):
        for n, riga in enumerate(testo.splitlines(), 1):
            if re.search(r'"(/Users/|/Applications/|/tmp/|~/)', riga):
                err.append(f"{f}:{n}: percorso assoluto di macOS: {riga.strip()[:90]}")
            if re.search(r"OS\.(execute|shell_open|get_name|create_process)", riga):
                avv.append(f"{f}:{n}: dipende dal sistema, da rivedere: {riga.strip()[:90]}")

VIETATI = set('<>:"|?*')
RISERVATI = {"con", "prn", "aux", "nul"} | {f"com{i}" for i in range(1, 10)} | {f"lpt{i}" for i in range(1, 10)}
for low, fs in per_minuscolo.items():
    if len(fs) > 1:
        err.append("file che su Windows collidono: " + ", ".join(fs))
for f in tutti:
    base = f.rsplit("/", 1)[-1]
    if VIETATI & set(base) or base.split(".")[0].lower() in RISERVATI or base.endswith((" ", ".")):
        err.append(f"nome di file non valido su Windows: {f}")

preset = os.path.join(G, "export_presets.cfg")
if not os.path.exists(preset) or "Windows Desktop" not in open(preset).read():
    avv.append("export_presets.cfg senza preset «Windows Desktop» (le build si fanno solo su richiesta: release-build)")

print(f"{len(codice)} file di codice, {len(tutti)} file nel progetto")
for x in err:
    print("ERRORE  ", x)
for x in avv:
    print("AVVISO  ", x)
print(f"ESITO: {len(err)} errori, {len(avv)} avvisi")
sys.exit(1 if err else 0)
