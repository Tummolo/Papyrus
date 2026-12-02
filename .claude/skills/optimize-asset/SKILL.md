---
name: optimize-asset
description: Riduce triangoli o peso di un asset. Quando: `fabbrica.py valida` segnala un superamento di budget.
---

# optimize-asset

## Prerequisiti
`fabbrica.py valida` segnala un superamento di budget.

## Istruzioni
1. Riduci segmenti e smussi nella ricetta (meglio della decimazione).
2. `fabbrica.py genera <id>` e confronta l'anteprima.
3. `fabbrica.py annulla <id>` se peggiora.

## Output atteso
Asset entro il budget con aspetto equivalente.

## Errori
Se serve decimare, usa `lod` nella specifica.
