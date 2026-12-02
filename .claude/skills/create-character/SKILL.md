---
name: create-character
description: Crea o rifà una creatura con MPFB e boss.py. Quando: Un personaggio ha una scheda approvata.
---

# create-character

## Prerequisiti
Un personaggio ha una scheda approvata.

## Istruzioni
1. Scheda in `docs/studio/personaggi/`.
2. `SHAPE/COLOR/PARTS` in `godot/tools/blender/boss.py`.
3. `blender -b --python godot/tools/blender/mostri.py -- <tipo>` (2-3 min).
4. `--import` di Godot, prova `galleria`.

## Output atteso
GLB, texture, foto prima/dopo.

## Errori
Facce invisibili = normali girate; pezzi bianchi = UV mancanti.
