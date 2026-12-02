# Passaggio di consegne — 24/11/2026

> **Aggiornamento 3/12:** sul branch `studio/m0-m2` (non inviato) c'è lo studio agentico e la slice di Bella Farnia. Leggi prima [`docs/studio/SESSION_HANDOFF.md`](docs/studio/SESSION_HANDOFF.md).

Cosa c'è, dove sta e cosa resta da fare. Per la storia completa vedi [`storia.md`](storia.md); per l'elenco delle novità vedi [`CHANGELOG.md`](CHANGELOG.md).

## Stato
- Ramo `main` su `github.com/Tummolo/Papyrus`, tutto inviato. Godot 4.7 con il renderer Compatibility, pensato per Intel Iris.
- **Giocabile dall'inizio alla fine:**
  - prologo;
  - Bella Farnia;
  - Conad Superstore;
  - Colle Piuccio;
  - Conad di notte;
  - Bosco del Circeo;
  - Sabaudia, con i tre boss Maze, Mattew e Lino.
- **Ultime aggiunte (24/11):**
  - Bosco del Circeo «La notte di Circe»: capanno del guardiaparco, tre fuochi dei custodi, alba (`scripts/esplora.gd`);
  - 9 luoghi da scoprire nelle mappe, ognuno con un appunto che aggiunge un pezzo di storia;
  - epilogo sulla spiaggia, con il vero risveglio;
  - catena degli eventi verificata (storia.md, NAR-CONT);
  - indizi dei tre sigilli, guardiani e antenati liberati (storia.md, SYS-SEAL-01);
  - chela **cecchino**, tasto 4: si prende nel Bosco del Circeo. Il destro tenuto apre il mirino; la leva dell'otturatore è a sinistra della chela e la mano sinistra la riarma;
  - **bottigliata (V)** come fendente diagonale;
  - **urlo del diavolo (U)** con l'audio `urlo.opus`, le braccia che spingono, i nemici scaraventati e i boss indeboliti;
  - logo d'avvio centrato.

## Dove mettere le mani
| Cosa | File |
|---|---|
| Logica di gioco: armi, zombie, livelli, salvataggi | `godot/scripts/main.gd` |
| Mani, chela e animazioni in prima persona | `godot/scripts/viewmodel.gd` |
| Interfaccia, mirino, logo, comandi | `godot/scripts/ui.gd` |
| Luoghi da scoprire, missione del bosco | `godot/scripts/esplora.gd` |
| Suoni sintetizzati e caricati | `godot/scripts/sfx.gd` |
| Prove automatiche | `godot/scripts/suite.gd`, avviate da `godot/tools/prova_tutto.sh` |
| Modelli Blender (chela, armi, mostri) | `godot/tools/blender/*.py`; i `.glb` vanno in `godot/assets/` |
| Audio dell'autore | `media/originali/` (originali); `godot/audio/` (versioni WAV per il gioco) |

## Prove
```bash
MODO=finestra godot/tools/prova_tutto.sh
```
Sono 33 prove; i risultati vanno in `prove_risultati/` e non sono inviati su GitHub. Per lanciarne solo alcune: `godot/tools/prova_tutto.sh cecchino urlo`.

Attenzione: la prova `cecchino` misura gli FPS nel mirino e fallisce se il Mac è carico (per esempio con un simulatore iPhone acceso).

## Revisione grafica
- `MODO=finestra godot/tools/prova_tutto.sh galleria`: foto di tutte le creature (di fronte, di tre quarti, il volto).
- `blender -b --python godot/tools/blender/anteprima_mostro.py -- bufalaro /percorso/uscita`: render di un mostro esportato.
- Boss: `blender -b --python godot/tools/blender/mostri.py -- bufalaro signora campanaro` (deformazioni e parti in `boss.py`).

## Da fare (backlog in `storia.md`)
- Zampe digitigrade per il lupo mannaro (serve uno scheletro diverso).
- Ascoltare e giudicare i suoni satanici delle armi.
- Zombie intermedi (élite) che lasciano frammenti di sigillo: 3 frammenti sbloccano la forma successiva della chela.
- Bella Farnia: lotti con siepi, diario, diadema.
- Inventario e più slot di salvataggio.
- Effetti visivi extra: sagoma luminosa dell'onda dell'urlo, aspetto dei boss indeboliti.
- Diadema della badessa e scena dopo i titoli (EGG-01).
- Più luoghi per zona (3–4), con piccoli eventi.
