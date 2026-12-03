# Ciclo 1 — Art Director (3/12/2026)

Agente: art-director (eseguito come agente generico vincolato a `.claude/agents/art-director.md`: gli agenti di progetto non erano caricati nella sessione, vedi `00_coordinamento.md`).
Ingresso: 15 foto `osserva_bella_farnia_*` e 4 della vetrina in `prove_risultati/20261203-090823` (non nel repository). Nessun file modificato.

## Giudizio per inquadratura (C = difetto certo, P = preferenza)
- campo: cocomeri identici a griglia, foglie piatte, niente paglia (C); eucalipti in fondo pali bianchi senza chioma (C).
- riva: il lago verde non si legge, manca l'unico accento della zona (C); papiri come calici rovesciati (C).
- strada_25 / strada_60: ombre nette e scure sotto nebbia fitta (C, regola 2); tronchi bianco gesso, texture stirata (C); primo piano non scuro (C).
- rimessa: tappeto d'erba uniforme che ingoia la base, nessun punto luminoso (C). rimessa_dentro: la migliore; carboncino su pannello bianco pulito (C), lanterna spenta (P).
- radio: arancio giusto, tronco bianco più chiaro di tutto (C). radio_vicino: foglio quadrato bianco pieno (C).
- edicola: rotoballa liscia, edicola che galleggia sull'erba (C). edicola_vicino: foglio bianco valore più chiaro (C).
- interno: stanza vuota con muri a macchie verdastre: il difetto più grave della slice (C).
- lotto / lotto_4: case a scatola, tetti grigi senza gronda, intonaco a grana di granito (C).
- idrovora: finestre bianche piene (C, causa poi trovata: materiale "vetro" senza colori nei vertici, corretto in props.gd); niente canale visibile (C). idrovora_retro: spigoli luminosi (C).
- Tutte le esterne: fascia orizzontale netta all'orizzonte (C); erba a coni verde abete invece di oliva e paglia (C, regola 3).

## Lavori assegnati
1. technical-artist — ombre morbide e chiare sotto la nebbia (`_ombra_fuori`, `_zone_light`): strada in ombra ≥ 75% della luminanza al sole, FPS invariati.
2. environment-artist — interno del casale arredato (tavolo, sedie, credenza, camino, piatti), calce sporca, una sorgente calda: ≥ 5 arredi riconoscibili, ≤ 15 draw call in più.
3. technical-artist — erba oliva e paglia, lame sottili (uniform solo per Bella Farnia).
4. environment-artist — idrovora: inferriate leggibili, spigoli saldati, acqua e piazzale: niente bianco puro > 20 px.
5. environment-artist — lago verde leggibile dalla riva (≥ 10% del fotogramma), papiri a ventaglio, fogli color carta vecchia, carboncino su legno.
6. technical-artist — niente fascia all'orizzonte, nebbia più densa a terra (verificare in Compatibility).
Prossimo ciclo: coppi rossi e gronde dei lotti, cocomeri variati, chiome degli eucalipti.

## Non verificato dall'agente
Movimento, qualità Bassa/Alta, Windows, cause tecniche (ipotesi), nebbia in altezza in Compatibility, 7 coppie della vetrina, audio.
