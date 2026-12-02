---
name: validate-asset
description: Controlla tecnicamente gli asset. Quando: Prima di ogni commit che tocca `godot/assets`.
---

# validate-asset

## Prerequisiti
Prima di ogni commit che tocca `godot/assets`.

## Istruzioni
`python3 tools/asset_factory/fabbrica.py valida` (tutti) oppure `valida <id>`; poi `duplicati` e `report`.

## Output atteso
Nessun ERRORE; gli AVVISI sono spiegati.

## Errori
Un GLB illeggibile è un errore bloccante.
