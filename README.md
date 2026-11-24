# Papyrus

Survival horror indie in prima persona nei luoghi veri dell'Agro Pontino (Bella Farnia, Colle Piuccio, Sabaudia), fatto con Godot 4.7.

- **Storia, design e stato del lavoro:** [`storia.md`](storia.md) (documento unico per sceneggiatore, design e sviluppo).
- **Dettagli tecnici del progetto Godot:** [`godot/README.md`](godot/README.md).

## Giocare

| | Mac | Windows |
|---|---|---|
| **Avvia il gioco** | doppio clic su `Avvia Papyrus (Mac).command` | doppio clic su `Avvia Papyrus (Windows).bat` |

Gli script cercano Godot 4.7; se non c'è lo **scaricano da soli una volta** in `.godot-motore/` (circa 170 MB su Mac, 86 MB su Windows). A ogni avvio preparano le risorse nuove (serve dopo un clone o un aggiornamento) e aprono il gioco.

## Lavorare su due PC

### Una volta sola, su ogni PC
1. **Installa git.** Mac: è già presente (al primo uso propone gli strumenti per sviluppatori). Windows: [Git for Windows](https://git-scm.com/download/win), con le opzioni proposte.
2. **Collega il PC a GitHub** (serve per inviare le modifiche):
   - **Con SSH**, come su questo Mac:
     - crea una chiave con `ssh-keygen -t ed25519`;
     - copia il contenuto di `~/.ssh/id_ed25519.pub`;
     - incollalo su GitHub in *Settings → SSH and GPG keys → New SSH key*.
   - **Oppure con HTTPS:** al primo invio Git for Windows apre il login di GitHub nel browser.
3. **Scarica il progetto:**
   ```bash
   git clone git@github.com:Tummolo/Papyrus.git
   ```
   oppure, con HTTPS: `git clone https://github.com/Tummolo/Papyrus.git`
4. **Primo commit da quel PC:** se git chiede chi sei:
   ```bash
   git config --global user.name "Il tuo nome"
   ```
   ```bash
   git config --global user.email "la-tua-email"
   ```

### Ogni volta

- **Prima di lavorare:** `git pull`. Il comando di avvio lo fa già da solo: doppio clic su `Avvia Papyrus (Mac).command` o su `Avvia Papyrus (Windows).bat`, che scarica le modifiche fatte sull'altro PC e apre il gioco.
- **Quando hai finito:**
  ```bash
  git add -A
  ```
  ```bash
  git commit -m "cosa hai cambiato"
  ```
  ```bash
  git push
  ```
  Se `git push` viene rifiutato perché l'altro PC ha inviato qualcosa nel frattempo, prima `git pull --rebase`, poi di nuovo `git push`.

**Regola d'oro:** invia **appena hai finito**, così l'altro PC trova tutto al prossimo avvio.

**Se esce "conflitto"** (lo stesso punto di un file, spesso `storia.md`, è cambiato su tutti e due i PC):
1. Apri il file e cerca i segni `<<<<<<<`, `=======` e `>>>>>>>`.
2. Tieni la versione giusta e cancella i segni.
3. Lancia `git add -A`, poi `git rebase --continue`.
4. Per tornare indietro invece: `git rebase --abort`.

### Cosa NON viaggia tra i PC
- **Salvataggi e impostazioni del gioco:** stanno nella cartella utente di Godot, non nel progetto.
  - Mac: `~/Library/Application Support/Godot/app_userdata/Papyrus/`
  - Windows: `%APPDATA%\Godot\app_userdata\Papyrus\`
- **`.godot-motore/`** (Godot scaricato) e **`godot/.godot/`** (cache di Godot): ogni PC li ricrea da sé.

## Struttura

```text
Avvia Papyrus (Mac .command, Windows .bat): scarica gli aggiornamenti e apre il gioco
storia.md        storia, design, stato, backlog, registro dei test
Mauro.m4a        voce originale (nel gioco: godot/audio/mauro.wav)
godot/           progetto Godot: scripts/, data/ (mappe OSM), audio/, tools/
```

Mappe © contributori OpenStreetMap (vedi `godot/data/ATTRIBUTION.txt`).
