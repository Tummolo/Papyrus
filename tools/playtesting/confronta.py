#!/usr/bin/env python3
"""Confronto prima/dopo tra due cartelle di prove osserva_*: immagini affiancate e tabella delle misure.
  confronta.py CARTELLA_PRIMA CARTELLA_DOPO CARTELLA_USCITA"""
import glob, json, os, sys
import numpy as np
from PIL import Image, ImageDraw

pr, do, us = sys.argv[1:4]
os.makedirs(us, exist_ok=True)
cond = lambda d: open(os.path.join(d, "condizioni.txt")).read().strip().replace("\n", " · ") if os.path.exists(os.path.join(d, "condizioni.txt")) else "non registrate"
righe = ["# Confronto visivo e prestazionale", "", f"- Prima: `{pr}` — {cond(pr)}", f"- Dopo: `{do}` — {cond(do)}", "",
         "| Punto | FPS prima | FPS dopo | p99 ms prima | p99 ms dopo | Triangoli prima | Triangoli dopo | Draw call prima | Draw call dopo | Differenza immagine |", "|---|---|---|---|---|---|---|---|---|---|"]
for f in sorted(glob.glob(os.path.join(do, "osserva_*.json"))):
    n = os.path.basename(f)
    if not os.path.exists(os.path.join(pr, n)):
        continue
    A, B = json.load(open(os.path.join(pr, n))), json.load(open(f))
    z = B["zona"]
    prima = {x["id"]: x for x in A["punti"]}
    strip = []
    for b in B["punti"]:
        a = prima.get(b["id"])
        if not a:
            continue
        diff = "—"
        fa, fb = (os.path.join(d, f"osserva_{z}_{b['id']}.png") for d in (pr, do))
        if os.path.exists(fa) and os.path.exists(fb):
            ia, ib = Image.open(fa).convert("RGB").resize((640, 360)), Image.open(fb).convert("RGB").resize((640, 360))
            # media dei valori assoluti su immagini ridotte: la grana non conta
            s = lambda i: np.asarray(i.resize((80, 45), Image.BOX), dtype=float)
            diff = f"{np.abs(s(ia) - s(ib)).mean():.1f}/255"
            c = Image.new("RGB", (1280, 360)); c.paste(ia, (0, 0)); c.paste(ib, (640, 0))
            d = ImageDraw.Draw(c); d.text((8, 8), f"{z} {b['id']} PRIMA", fill=(255, 220, 0)); d.text((648, 8), "DOPO", fill=(255, 220, 0))
            strip.append(c)
        righe.append(f"| {z} {b['id']} | {a['fps']} | {b['fps']} | {a['ms_p99']} | {b['ms_p99']} | {a['triangoli']} | {b['triangoli']} | {a['draw_call']} | {b['draw_call']} | {diff} |")
    if strip:
        W = Image.new("RGB", (1280, 360 * len(strip)))
        for k, c in enumerate(strip):
            W.paste(c, (0, 360 * k))
        W.save(os.path.join(us, f"confronto_{z}.jpg"), quality=88)
    righe.append(f"| **{z}: caricamento** | {A['carica_ms']} ms | {B['carica_ms']} ms | | | | | | | |")
open(os.path.join(us, "confronto.md"), "w").write("\n".join(righe) + "\n")
print("\n".join(righe))
