# Papyrus

Survival horror indie in prima persona nei luoghi veri dell'Agro Pontino: Bella Farnia, Colle Piuccio, Sabaudia e il Bosco del Circeo. È fatto con Godot 4.7. **Versione di prova: il gioco è in sviluppo.**

---

## Per giocare

### Requisiti
| | Minimo provato | Note |
|---|---|---|
| Sistema | **macOS** (provato: macOS 26 su MacBook Pro Intel 2020) · **Windows 10/11 a 64 bit** (non ancora provato su un PC vero) | Linux non è supportato dagli script |
| Grafica | OpenGL 3.3; provato su **Intel Iris Plus** | Il gioco usa il renderer *Compatibility*, pensato per le schede integrate |
| Memoria | 8 GB (provato con 16) | |
| Spazio | circa 1 GB (gioco più Godot, scaricato da solo) | |
| Programmi | **git** | Godot 4.7.2 lo scaricano gli script; Blender, Python e gli strumenti di sviluppo **non servono** per giocare |

### Prima installazione (una volta sola)
1. **Installa git.**
   - **Mac:** apri il Terminale e scrivi `git --version`. Se non c'è, macOS propone di installare gli «strumenti per sviluppatori»: accetta.
   - **Windows:** installa [Git for Windows](https://git-scm.com/download/win) con le opzioni proposte.
2. **Scarica il gioco.**
   - Mac: apri il Terminale.
   - Windows: apri *Git Bash* o il *Prompt dei comandi*.

   Poi scrivi:
   ```bash
   git clone https://github.com/Tummolo/Papyrus.git
   ```
   Se il repository è privato devi essere stato invitato. In quel caso git chiede di accedere a GitHub:
   - su Windows si apre il browser;
   - su Mac serve un *token*: GitHub → Settings → Developer settings → Personal access tokens. Al posto della password incolla il token.

### Avvio
- **Mac:** nel Finder apri la cartella `Papyrus` e fai doppio clic su **`Avvia Papyrus (Mac).command`**.
  - Se macOS dice che lo sviluppatore non è verificato: tasto destro → *Apri* → *Apri*. Serve solo la prima volta.
- **Windows:** doppio clic su **`Avvia Papyrus (Windows).bat`**.
  - Se compare «Windows ha protetto il PC»: *Ulteriori informazioni* → *Esegui comunque*.

**Al primo avvio** lo script:
- scarica Godot 4.7.2 (circa 170 MB su Mac, 86 MB su Windows);
- prepara le risorse: può richiedere qualche minuto, con la finestra nera e le scritte nel terminale;
- infine apre il gioco a schermo intero.

Gli avvii successivi sono veloci.

### Aggiornare il gioco
Basta avviarlo: lo script controlla da solo gli aggiornamenti su GitHub (`git pull`) prima di aprire il gioco.

Per aggiornare a mano, dalla cartella `Papyrus`:
```bash
git pull
```

### Comandi
| Tasto | Azione |
|---|---|
| W A S D · Mouse | Muoversi · guardarsi intorno |
| Shift · Spazio | Correre · saltare |
| Clic sinistro | Sparare con la chela |
| Rotella · 1 2 3 4 | Forma della chela: bolle, doppietta, lanciafiamme, cecchino (quelle sbloccate) |
| Clic destro | Pugno; col cecchino, tenuto premuto, mirino |
| R | Supercarica, quando la barra azzurra è piena |
| V | Bottiglia rotta (corpo a corpo) |
| C · G | Creare · lanciare una molotov |
| Z | Carte da prestigiatore, quando le hai |
| U | Urlo del diavolo |
| E | Aprire porte, cercare, leggere |
| T · F | Torcia · guardare la chela |
| Esc | Pausa: mappa, comandi, salvataggio, qualità grafica |

### Grafica consigliata
Dal menu (Esc → *Qualità*) si sceglie **Bassa**, **Media** o **Alta**.
- Scheda integrata (Intel Iris, UHD): **Media**. Se scatta, **Bassa**.
- Scheda dedicata: **Alta**.

Valori misurati su Intel Iris Plus, a corrente, all'aperto: circa 45-60 FPS a Media in 1600×900. A batteria il Mac va a circa metà velocità: per giocare, tienilo in carica.

### Problemi comuni
| Problema | Cosa fare |
|---|---|
| Lo script si chiude subito o «Godot non parte» | Controlla la connessione e riprova: Godot viene scaricato solo al primo avvio. Su Mac puoi anche lanciarlo dal Terminale: `bash "Avvia Papyrus (Mac).command"` |
| Finestra nera per minuti al primo avvio | È la preparazione delle risorse: aspetta. Le volte dopo è veloce |
| Scatti | Esc → Qualità → Bassa; chiudi gli altri programmi; tieni il portatile in carica |
| «aggiornamento saltato» all'avvio | Nessun problema: manca la rete o hai modificato dei file. Il gioco parte lo stesso |
| Il gioco si blocca o va male | Doppio clic su **`Esporta diagnostica (Mac).command`** o **`Esporta diagnostica (Windows).bat`** e manda lo zip creato sulla Scrivania (vedi [`PLAYTEST.md`](PLAYTEST.md)) |

**Feedback:** [`PLAYTEST.md`](PLAYTEST.md) spiega come segnalare bug e impressioni.

I salvataggi stanno nella cartella utente di Godot:
- Mac: `~/Library/Application Support/Godot/app_userdata/Papyrus/`
- Windows: `%APPDATA%\Godot\app_userdata\Papyrus\`

---

## Per sviluppare
- **Storia, design e stato del lavoro:** [`storia.md`](storia.md). **Studio e regole:** [`CLAUDE.md`](CLAUDE.md), [`docs/studio/`](docs/studio/).
- **Progetto Godot:** [`godot/README.md`](godot/README.md). Prove: `MODO=finestra godot/tools/prova_tutto.sh`.
- **Strumenti di produzione** (servono solo a chi sviluppa, non per giocare):
  - Blender 4.5;
  - Python 3;
  - la Asset Factory in `tools/`;
  - la galleria in `tools/galleria/genera.py`.
- **Branch:**
  - `main` è sempre giocabile ed è quello che usano i giocatori;
  - il lavoro in corso sta in altri branch, per esempio `studio/m0-m2` e `m21/*`, e arriva in `main` solo dopo le prove.
- **Prima di pubblicare:** `tools/distribuzione/verifica_installazione.sh` clona da GitHub in una cartella temporanea e prova il gioco come lo vedrebbe un giocatore nuovo.

### Lavorare su due PC
- Prima di lavorare `git pull`; lo script di avvio lo fa già.
- Alla fine:
  ```bash
  git add -A
  ```
  ```bash
  git commit -m "cosa hai cambiato"
  ```
  ```bash
  git push
  ```
- Se il push viene rifiutato perché l'altro PC ha inviato qualcosa nel frattempo: prima `git pull --rebase`, poi di nuovo `git push`.
- Se c'è un conflitto (segni `<<<<<<<`, `=======` e `>>>>>>>` in un file):
  1. tieni la versione giusta e cancella i segni;
  2. `git add -A`;
  3. `git rebase --continue`.

  Per annullare: `git rebase --abort`.

## Licenze
- Mappe © contributori OpenStreetMap (`godot/data/ATTRIBUTION.txt`).
- Asset di terzi, tutti CC0 o compatibili: `godot/assets/ATTRIBUTION.txt`.
