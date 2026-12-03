# Coda dei lavori

Stati: TODO, IN_PROGRESS, TESTING, REVIEW, DONE, BLOCKED. DONE solo se verificato.

## Aspettano l'autore
| ID | Lavoro | Stato | Cosa serve |
|---|---|---|---|
| DEC-01 | Estendere lo stile della slice alle altre zone (M4) | BLOCKED | L'autore ha chiesto prima ritocchi (3/12): slice 2.0 in corso |
| DEC-02 | Mattew: gonfio (com'è nel gioco) o altissimo e scarno (storia.md BOSS-02) | REVIEW | Proposta visiva in `art/concepts/mattew_scarno/confronto.jpg`, testo in `PROPOSTE_NARRATIVE.md` |
| DEC-03 | storia.md CORE-06 «solo zombie» contro le bestie di Circe già nel gioco | REVIEW | Scelta A/B/C in `PROPOSTE_NARRATIVE.md` (consigliata A: solo testo) |
| DEC-04 | Texture CC0 (Poly Haven, ambientCG) | DONE | Autorizzato il 3/12; `cc0.py`, md5 e licenze registrate |
| DEC-05 | Meshy, ElevenLabs | BLOCKED | Budget (oggi 0 €); client pronti col cancello del budget (`INTEGRATIONS.md`) |
| DEC-06 | Push del branch `studio/m0-m2` | BLOCKED | Per ora solo commit locali (3/12) |
| DEC-07 | Ascolto dei suoni (59 in galleria, per categoria) | REVIEW | Tieni / rifai / togli per ciascuno: `galleria/index.html#audio` |
| DEC-08 | Prova su un PC Windows vero | BLOCKED | Un PC |
| DEC-09 | Installare ComfyUI (circa 3 GB, solo CPU) e approvare il server MCP `papyrus` | BLOCKED | Sì dell'autore (`INTEGRATIONS.md`, richieste raggruppate) |

## Pronti
| ID | Lavoro | Stato | Fatto quando |
|---|---|---|---|
| BUG-01 | `boss_sabaudia` intermittente | IN_PROGRESS | Causa separata tra bot e gioco con la diagnosi dei danni e la variante `boss_sabaudia_solo` |
| M3-01 | Punti deboli: pustola di Maze e cuore di Lino come la testa (storia.md BOSS-01/03) | DONE | `_weak_hit` in main.gd; prova `punti_deboli` OK, e fallisce con la mutazione |
| M3-02 | Anse della campana e catena di Lino | DONE | Anelli veri nel GLB (boss.py), pezza di 12 tori tolta; foto in galleria (3/12) |
| M5-01 | Morso attraverso muri, porte e muretti | DONE | `_morso_libero` (game-programmer, ciclo 1); prova `morso` fallisce prima e passa dopo |
| M7-01 | Primo disegno di una zona: circa 10 s su Iris (compilazione degli shader); Bella Farnia +1,5 s con la slice | IN_PROGRESS | Tempi divisi per passo, poi sotto i 4 s o schermata di caricamento che avanza |
| M7-02 | Costi misurati a strada_25 (Media): ombre del sole 8,5 ms, SSAO 2,7, lampade 2,7, erba 4 | TODO | Soglie decise per Bassa/Media/Alta |
| M7-03 | `t_qualita` ha soglie troppo basse (8 FPS): non fallisce mai | TODO | Soglie relative a una misura di riferimento |
| M2-01 | Erba oliva e paglia, lame più sottili | IN_PROGRESS | technical-artist, ciclo 1 |
| M2-02 | Prova di ascolto: grilli, passi sul legno, riverbero | REVIEW | Ascolto dell'autore (DEC-07) |
| M2-03 | Idrovora di Bella Farnia | REVIEW | Rifatta con la Asset Factory 2.0 (texture CC0, collisioni); ritocchi dell'environment-artist nel ciclo 1 |
| M2-04 | Slice 2.0: interno arredato, lago verde leggibile, papiri, fogli, ombre morbide, orizzonte | IN_PROGRESS | Ciclo 1 (`docs/studio/ciclo/2026-12-03/`) |
| ART-01 | «cassette» è il nuovo sostegno dei fogli in tutte le zone, l'edicola ovunque compaia | REVIEW | L'autore approva con la slice |
| TD-08 | Gli agenti di `.claude/agents/` vanno verificati in una sessione nuova (oggi girano come agenti generici vincolati al ruolo) | TODO | Un agente di sola lettura parte col suo nome |
| ART-02 | Bosco del Circeo: i menhir dei fuochi sono scatole nude illuminate di arancio (ART_BIBLE 6), visto nel video `bosco_circeo_notte.mp4` | TODO | Dopo l'approvazione dello stile (DEC-01): fuori dalla slice |
