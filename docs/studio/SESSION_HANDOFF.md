# Passaggio di sessione — 3/12/2026, pomeriggio

**Distribuzione:** `main` su GitHub è il branch dei giocatori ed è sempre giocabile. Il lavoro in corso sta in `studio/m0-m2` e nei worktree `m21/*`. Push ordinari autorizzati dall'autore il 3/12; vietati force push, reset distruttivi e cancellazioni di branch. Verifica prima di ogni pubblicazione: `tools/distribuzione/verifica_installazione.sh [URL] [BRANCH]`.

## Dove siamo
- Ciclo 1 chiuso con 6 ruoli (`docs/studio/ciclo/2026-12-03/`). BUG-01 chiuso: è la strategia del bot. Punti deboli corretti.
- **M2.1 (scena campione):**
  - Fatti: il brief (`docs/studio/ciclo/M2.1/00_brief.md`), 31 asset CC0 nella fabbrica e la serie «prima» a 1920×1080 in `prove_risultati/20261203-144014`, che resta solo su questo disco.
  - Pronti ma non lanciati: i worktree `m21-vegetazione`, `m21-architettura` e `m21-materiali`.
- **Playtest esterno:** README per giocatori, `PLAYTEST.md`, modulo nelle issue, script `Esporta diagnostica`.

## Regole dopo il crash del 3/12 (`docs/studio/INCIDENTI.md`)
- Un solo Godot alla volta, un solo agente pesante alla volta, mai Blender e Godot insieme.
- ANGLE, Forward+ e Mobile mai nelle prove automatiche.
- Niente misure con carico medio sopra 4 (`uptime`).
- Commit dopo ogni passo verificato.

## Regole scoperte
- Le funzioni anonime di GDScript copiano le variabili locali: lo stato condiviso va in un Dictionary.
- Il tetto a 30 FPS va e viene secondo lo stato della macchina: confronta gli FPS solo in coppie alternate e ravvicinate.
- Il repository GitHub `Tummolo/Papyrus` è **privato**: un giocatore esterno deve essere invitato, oppure l'autore deve renderlo pubblico.
- Il hook rtk riscrive grep e ls: usa `rtk proxy grep`.
