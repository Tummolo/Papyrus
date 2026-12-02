---
name: generate-asset
description: Genera un asset 3D da una specifica strutturata con la Papyrus Asset Factory. Quando: Serve un oggetto nuovo nel gioco.
---

# generate-asset

## Prerequisiti
Serve un oggetto nuovo nel gioco.

## Istruzioni
1. Copia una specifica in `art/specifiche/<id>.json` (campi: id, nome, categoria, descrizione, generatore, dimensioni_m, max_triangoli, scene).
2. Aggiungi la ricetta in `tools/blender/props.py`.
3. `python3 tools/asset_factory/fabbrica.py genera <id>`
4. Guarda l'anteprima in `art/previews/<id>.png` prima di proseguire.

## Output atteso
GLB validato in `godot/assets/props/`, scheda in `art/registro/`, anteprima.

## Errori
Se la ricetta fallisce leggi l'ultima riga di Blender stampata; servizi a pagamento vietati con budget 0 (COST_TRACKER.md).
