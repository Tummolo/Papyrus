# Ciclo 1 — Environment Artist (3/12/2026): lavori 2, 4, 5

Commit `304bd65`, `51b9256`, `5b92ab2` (branch `ciclo1/ambiente`, unito). Serie finale nel suo worktree: zona_bella_farnia, lotti, regressioni, vetrina, luoghi, indizi, lago, libero_bella_farnia, prologo → 9/9 OK.
- **Interno (2), fatto:** `interiors.gd`, solo Bella Farnia. In `interno` 6 arredi riconoscibili (branda di ferro, quadro, tavola apparecchiata con piatti e fiasco, sedie, camino con cappa e brace, lampada); credenza con piattaia, frigorifero, acquaio fuori quadro. Le macchie verdi erano la luce ambiente del cielo: spenta in casa. Draw call 126 → 94, triangoli 271.721 → 275.591.
- **Idrovora (4), in parte:** ricetta nuova, 2.020 triangoli (piazzale, vasca bassa con l'acqua verde, canale con paratoia, inferriate leggibili, vertici saldati); erba tolta sotto l'impronta; foglio e scorta spostati sul piazzale (stavano nei muri). Bianco puro 0 px. Draw call 161 → 125. **Non risolto:** riga chiara sotto il cornicione e sotto il tetto della cabina (luminanza 109 → 103).
- **Lago, papiri, fogli, carboncino (5), fatto:** lago in `riva` 0,7% → 11,7% del fotogramma (allargato solo verso la strada, materiale con nebbia più rada); papiri a ventaglio; fogli 16×22 cm color carta vecchia; carboncino su tavole.
- **Non verificato:** movimento, audio, Bassa/Alta, Windows, altre zone, riflesso sul campo.
- **Coordinamento:** il materiale del lago riusa `Shaders.WATER` per sostituzione di testo (fragile: se cambia, avviso nel log); `fabbrica.py report` andava in errore (corretto dall'orchestratore).
