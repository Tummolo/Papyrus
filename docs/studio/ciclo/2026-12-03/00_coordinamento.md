# Ciclo produttivo 1 — coordinamento e inefficienze (3/12/2026)

Catena: Art Director → (Environment Artist ∥ Technical Artist ∥ Game Programmer) → QA Engineer → Independent Reviewer. Orchestratore: la sessione principale (direttore tecnico).

## Inefficienze trovate, con la correzione
1. **Gli agenti di `.claude/agents/` non erano caricati** («Agent type 'art-director' not found»): la sessione era partita prima che i file esistessero. Ripiego: agente generico vincolato al file di ruolo. Una sessione nuova li carica: verificare all'avvio con un agente di sola lettura.
2. **Il ruolo non vincola gli strumenti** nel ripiego: l'art-director poteva scrivere. Si è tenuto alle regole perché il brief lo diceva; con gli agenti veri il campo `tools:` lo impone.
3. **Un hook riscrive le chiamate agli agenti** (aggiunge un blocco sul contesto) e toglie `isolation: worktree`: ogni lancio va ripetuto una volta, e l'isolamento si fa a mano con `git worktree add` (tre worktree in `.claude/worktrees/ciclo1-*`).
4. **Prove Godot in parallelo**: con tre agenti in tre worktree le prove funzionano ma gli FPS non sono confrontabili; le misure di tempo si fanno dopo, a macchina ferma (scritto nei brief).
5. **File condivisi**: main.gd è toccato da technical-artist (luce) e game-programmer (morso); i brief hanno diviso le funzioni. world.gd è condiviso: l'uniform dell'erba è stata lasciata al technical-artist con l'obbligo di segnalarla.
6. **Le texture CC0 non sono nel repository** (scelta voluta): ogni worktree ha avuto bisogno di una copia di `art/source/cc0` (l'agente l'ha vista come cartella estranea).
7. **Brief basato su foto vecchie**: l'Art Director ha giudicato le finestre bianche dell'idrovora, difetto già corretto dopo le foto. Regola: rifare le foto subito prima di lanciare l'Art Director.
