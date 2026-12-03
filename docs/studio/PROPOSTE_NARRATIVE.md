# Proposte per l'autore (3/12/2026)

Niente di questo è entrato nel canone o nel gioco. `storia.md` non è stato modificato in queste parti.

## DEC-02 — Mattew: la proposta «altissimo e scarno»
**Contraddizione.**
- `storia.md` BOSS-02 descrive Mattew come «una figura altissima e scarna» con le braccia allungate.
- Il modello rifatto il 25/11 (ART-BOSS-02) è invece gonfio, con la pancia che trabocca.
- Hai indicato come riferimento la storia originale.

**Proposta visiva:** `art/concepts/mattew_scarno/confronto.jpg`. A sinistra il modello attuale (fronte e tre quarti), a destra la proposta.
- **Cosa cambia:**
  - corpo MPFB magro (macro *weight 0*, *muscle 0,05*);
  - ventre incavato;
  - braccia e avambracci stirati, con mani che arrivano alle ginocchia;
  - collo lungo e testa in avanti;
  - la melma è rappresa in bitorzoli sottili invece del gonfiore.
- **Cosa resta:** vestaglia bordeaux, pelle grigioverde, pustole e mosche.
- **Codice:**
  - `shape_mattew_scarno` in `godot/tools/blender/boss.py`;
  - variante attivata con `PAPYRUS_VARIANTE=scarno PAPYRUS_MOSTRI_OUT=<cartella> blender -b --python godot/tools/blender/mostri.py -- signora`.
- **Il modello del gioco (`godot/assets/mostri/signora.glb`) non è stato toccato.**

**Difetti noti della proposta:**
- le colature di melma della pancia (`parts_mattew`) erano pensate per il ventre gonfio e ora pendono davanti al ventre: con la forma vanno spostate;
- l'altezza è la stessa del modello attuale (testa a 2,21 m in entrambi), perché la statura la decide il gioco: «altissimo» si ottiene con la scala del boss in `creatures.gd`.

Le due anteprime sono inquadrate ciascuna sulla propria figura: le loro dimensioni non sono confrontabili.

**Se approvi:**
1. sposto le colature;
2. alzo la scala a circa 2,6 m;
3. rigenero `signora.glb`;
4. ripasso la galleria (`t_galleria`), di fronte, di tre quarti e da dietro;
5. lancio `boss_colle_piuccio`.

## DEC-03 — Il pilastro CORE-06 «solo zombie» e le bestie del Circeo
**La contraddizione.**
- CORE-06 dice: «Varianti umane, niente fauna mutante ricorrente. La doppietta ammazza-lupi-mannari è un nome, non un indizio di lupi mannari».
- Il Bosco del Circeo, LVL-B, già nel gioco dal 24/11, usa invece come nemici ordinari lupi mannari, daini demoniaci e il sasquatch.

**Cosa dice già il canone (sezione 2, [CANONE]).**
- «Uekenbahr non viaggia nel tempo: è il sogno a mescolare immagini di epoche diverse.» È la regola che giustifica la badessa di Uruk in un vaso di Colle Piuccio.
- LVL-B lega le bestie al mito di Circe, che «trasformava gli uomini in bestie».
- Il bosco è un luogo solo, una notte sola, e finisce con l'alba.

**Proposta A (consigliata): correggere il testo del pilastro, non il gioco.**
- Nuovo testo di CORE-06: «Solo zombie come nemici ordinari. **Unica eccezione la notte di Circe**: le bestie del Bosco sono uomini trasformati, un'immagine che il sogno prende dal mito del Circeo. Restano nel bosco e spariscono con l'alba. Nessuna fauna mutante altrove.»
- Così le bestie restano «varianti umane», perché sono uomini trasformati, e non sono «ricorrenti», perché sono confinate in un livello.
- Bisogna togliere la frase sulla doppietta. Oggi è smentita dal gioco: nel bosco i lupi mannari ci sono e la doppietta funziona contro di loro.
- **Costo:** solo testo. Nessuna modifica al gioco.
- **Da notare:** il sasquatch non viene dal mito di Circe.
  - Si può tenere come assurdo serio (CORE-10).
  - Si può legare alla storia: il guardiaparco che «è andato a cercare l'alba nel bosco e non è tornato» (cabina del parcheggio) potrebbe essere proprio lui, trasformato. Il suo fucile diventa la chela-cecchino. È un'aggiunta di storia: la decidi tu.

**Proposta B: le bestie diventano zombie travestiti.**
- Le bestie diventano custodi morti con pelli e maschere di bestia, e il pilastro resta com'è.
- **Costo:** si rifanno tre modelli, le animazioni e i suoni. Si perde la «notte di Circe» come mito a sé.

**Proposta C: si tolgono le bestie dal Bosco.**
- Il Bosco si popola di zombie.
- **Costo:** si perde il livello più diverso del gioco. Lo sconsiglio.

**Cosa serve da te:** A, B o C. Con A aggiorno CORE-06 e la riga della doppietta in `storia.md` (sono testi del canone, li cambio solo col tuo sì).
