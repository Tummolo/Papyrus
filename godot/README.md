# Papyrus (Godot 4)

Survival horror in prima persona ambientato nei luoghi veri dell'Agro Pontino: **Bella Farnia**, **Colle Piuccio** e **Sabaudia, Piazza del Comune**. Aniele si sveglia nella nebbia in un campo di cocomeri, cade nel lago, perde la mano per colpa di un gambero pistola e si innesta la sua chela. I morti si sono alzati.

## Aprire e giocare

**Il modo più semplice:** doppio clic su `Avvia Papyrus (Mac).command` (Mac) o `Avvia Papyrus (Windows).bat` (Windows), nella cartella principale. Se Godot 4.7 non c'è, lo scaricano una volta sola dentro `.godot-motore/`.


1. Apri **Godot 4.7** (è in `/Applicazioni/Godot.app`).
2. Nel Project Manager scegli **Importa** e seleziona `godot/project.godot`.
3. Premi **F5** (o il pulsante ▶ in alto a destra) per giocare.

Dal Terminale, senza aprire l'editor:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path ~/Desktop/papyrus/godot
```

### Comandi

| Tasto | Azione |
|---|---|
| W A S D | Muoviti |
| Mouse | Guarda intorno |
| Clic sinistro | Spara con la chela (bolle di cavitazione) |
| Clic destro | Pugno con la mano sinistra |
| E | Apri porte, cerca nei mobili, leggi gli appunti |
| Shift | Corri |
| F | Guarda la chela da vicino |
| T | Accendi o spegni la torcia |
| C | Crea una molotov (bottiglia + benzina) |
| G | Lancia la molotov |
| Esc | Pausa con mappa della zona, salvataggio, qualità |

Colpire la testa fa molto più danno. La radio gracchia quando un morto è vicino.

In ogni zona ci sono una **villa** e alcune **case** visitabili (in arancione sulla mappa): mobili da perquisire, appunti con i misteri, musica di suspense e zombie. La stanza sul retro della villa si apre con una chiave nascosta in un'altra casa.

**Boss** (nomi definitivi in `storia.md`, cap. 5: Maze, Mattew, Lino; in gioco ancora provvisori): il Bufalaro sbarra la strada a Bella Farnia, la Signora della Villa è chiusa nella villa di Colle Piuccio, il Campanaro esce dalla Torre Civica dopo l'orda di Sabaudia. Finché il boss della zona è vivo, l'uscita resta bloccata.

All'avvio e quando muori parte la voce di Mauro (`audio/mauro.wav`, convertito da `Mauro.m4a`).

## Prestazioni

Il gioco usa il renderer **Compatibility** (OpenGL): sul Mac di sviluppo (Intel Iris Plus) il renderer avanzato di Godot non parte, e Compatibility è anche il più leggero. Su questa macchina gira tra 45 e 70 FPS a qualità Media.

Dal menu o dalla pausa puoi cambiare la **Qualità**:

- **Bassa**: risoluzione 3D al 70%, niente ombre del sole, meno erba.
- **Media**: risoluzione 85%, ombre, anti-aliasing 2x.
- **Alta**: risoluzione piena, ombre più lontane, ombre della torcia, anti-aliasing 4x, più erba.

La nebbia fitta non è solo atmosfera: nasconde il paesaggio lontano, quindi la scheda video disegna meno.

## Salvataggi

- Il gioco salva da solo ogni minuto, a ogni cambio di zona, in pausa e alla chiusura.
- Dalla pausa puoi anche salvare a mano.
- Il file è in `~/Library/Application Support/Godot/app_userdata/Papyrus/papyrus_salvataggio.json`.

## Esportare l'app per macOS

1. In Godot: **Editor → Gestisci modelli di esportazione → Scarica e installa** (una volta sola).
2. **Progetto → Esporta… → macOS → Esporta progetto**. Il preset è già pronto e produce `export/Papyrus.dmg`.

C'è anche un preset per Windows.

## Mappe reali

Le tre zone vengono da **OpenStreetMap**: edifici con la loro pianta e altezza, strade, canali, alberi e la Torre Civica di Sabaudia. Per rigenerarle (per esempio dopo aver cambiato i confini delle zone in `tools/osm_import.mjs`):

```bash
cd ~/Desktop/papyrus/godot && node tools/osm_import.mjs
```

Per rigenerare una sola zona, aggiungi il suo nome: `node tools/osm_import.mjs sabaudia`.

Lo script crea `data/<zona>.json` (geometrie) e `data/<zona>_ground.png` (tipo di terreno: rosso prato, verde terra, blu asfalto, nero pietra/brecciolino).

Il laghetto del prologo a Bella Farnia è inventato: su OpenStreetMap lì non c'è acqua.

Dati cartografici © OpenStreetMap contributors, licenza ODbL (vedi `data/ATTRIBUTION.txt`).

## Struttura

| File | Cosa fa |
|---|---|
| `scripts/main.gd` | Stati del gioco, giocatore, zombie, colpi, oggetti, zone, filmato, salvataggi, qualità |
| `scripts/interiors.gd` | Case e ville visitabili: porte, stanze, mobili, appunti, chiavi |
| `scripts/world.gd` | Costruisce una zona dai dati: terreno, edifici con facciate e tetti, acqua, alberi, erba, auto abbandonate |
| `scripts/viewmodel.gd` | Mani in prima persona e chela articolata e animata |
| `scripts/creatures.gd` | Zombie (contadino, annegato, corridore) e gambero pistola |
| `scripts/sfx.gd` | Suoni sintetizzati all'avvio (colpi, gemiti, radio, battito) |
| `scripts/ui.gd` | HUD, menu, didascalie, post-produzione |
| `scripts/shaders.gd` | Shader di terreno, erba, foglie, acqua, facciate |
| `scripts/atmosphere.gd` | Cielo coperto, nebbia, sole debole |
| `tools/osm_import.mjs` | Scarica e converte le mappe da OpenStreetMap |

## Avvii di prova

Per provare una parte senza passare dal menu:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path . -- --auto=play --zone=sabaudia
```

Valori di `--auto`: `intro` (prologo), `cut` (filmato), `play` (zona già con la chela), `zombie` (tre zombie davanti), `inside` (dentro la prima casa), `map` (pausa con mappa), `boss` (davanti al boss), `dead` (schermata di morte). Con `--shot=/percorso/foto.png` salva una foto dopo qualche secondo ed esce.
