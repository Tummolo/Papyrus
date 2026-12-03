# Ciclo 1 — Game Programmer (3/12/2026): M5-01, morso attraverso i muri

Worktree `ciclo1-programma`, commit `6d04d79` (unito in `studio/m0-m2`).
- `_morso_libero(body)` in main.gd: raggio dal petto del nemico al petto del giocatore a 1 m da terra, maschera `L_WORLD | 16` (sotto il colmo dei muretti, 1,3 m). Solo nel fotogramma del colpo.
- Morso in mischia dell'IA normale (zombie, bestie, boss quando mordono) e carica di Maze: bloccati da muri, porte chiuse e muretti. Danni, gittate e tempi invariati.
- Prova `t_morso` (nuova, in TUTTE). Prima della correzione: `ok senza ostacoli (vita 84)`, `NO muro in mezzo`, `NO muretto dei lotti`. Dopo: tre `ok`, ESITO OK (24 s).
- Altre prove nel suo worktree: regressioni, lotti, mischia, boss_bella_farnia OK (una esecuzione ciascuna).
- Lasciati senza controllo perché ad area per progetto: onda del colpo a terra di Maze (7 m), rintocco e risucchio di Lino (9 e 16 m), esplosione del gonfio (3,2 m), fuoco.
- Non verificato dall'agente: porte chiuse provate solo per livello; carica di Maze contro un muro senza prova dedicata; boss di Colle Piuccio e Sabaudia; gioco a mano; ripetizioni.
