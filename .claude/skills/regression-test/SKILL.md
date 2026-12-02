---
name: regression-test
description: Lancia la serie completa. Quando: Prima di chiudere una milestone.
---

# regression-test

## Prerequisiti
Prima di chiudere una milestone.

## Istruzioni
`MODO=finestra godot/tools/prova_tutto.sh` in sottofondo (~25 min), senza toccare `godot/`. Un fallimento si rilancia 3 volte e si riporta la frequenza.

## Output atteso
riepilogo.txt letto e riportato.

## Errori
Uscita 1 = almeno un fallimento: leggi il riepilogo prima di fare qualsiasi cosa.
