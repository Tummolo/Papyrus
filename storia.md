---
title: "PAPYRUS — Bibbia di storia, design e produzione"
version: "1.4"
updated: "2026-11-23"
engine: "Godot 4.7 (renderer Compatibility)"
language: "it"
genre: "Survival horror indie in prima persona"
scope: "Prologo sul litorale del Circeo + 3 capitoli (Bella Farnia, Colle Piuccio, Sabaudia) + 2 interludi al Conad Superstore di Sabaudia"
status: "Documento unico. Parte I per lo sceneggiatore, Parte II per il game design, Parte III per chi sviluppa (persone e agenti)."
---

# PAPYRUS — La maledizione di Uekenbahr

> **In una riga:** un pescatore del Circeo legge un papiro maledetto e si risveglia in un Agro Pontino da incubo, con una chela al posto della mano destra, per spezzare i tre sigilli che tengono prigionieri lui e i suoi antenati.
>
> **Regola d'oro:** l'ambientazione è assurda, ma i personaggi la vivono con assoluta serietà. Anche la tiella da portare in tempo, anche il diadema nel vaso.
>
> **È un gioco indie:** pochi luoghi veri resi bene, una chela memorabile, segreti che fanno rigiocare e correre (speedrun), umorismo asciutto che non rompe mai la paura.

## Come usare questo documento

| Se sei… | Leggi | Cosa trovi |
|---|---|---|
| **Sceneggiatore / direzione artistica** | Parte I (cap. 1–9) | Mito, personaggi, capitoli, boss, finale, domande aperte. Tutto ciò che va scritto o messo in scena. |
| **Game designer** | Parte II (cap. 10–19) | Comandi, chela e armi, magia, sfide a tempo, crafting, nemici, segreti, bilanciamento. |
| **Sviluppatore o agente AI** | Parte III (cap. 20–26) | Regole di lavoro, avvio su Mac e Windows, mappa del codice, stato reale, cosa manca, backlog con criteri di verifica, registro dei playtest. |

**Etichette:**
- **[CANONE]**: deciso dall'autore, non si cambia senza chiedere.
- **[NUOVO DESIGN]**: proposta da sviluppare.
- **[APERTO]**: da decidere.
- **[FATTO]**: presente nel gioco e verificato.
- **[PROTOTIPO]**: esiste nel gioco ma va adattato alla storia attuale.

Gli ID (`NAR-`, `LVL-`, `INT-`, `BOSS-`, `SYS-`, `ITM-`, `ENM-`, `EGG-`, `TASK-`) collegano storia, design e codice: chi scrive codice li cita nei commenti e nei messaggi.

---

# PARTE I — LA STORIA (per lo sceneggiatore)

## 1. Il gioco in una pagina

**Genere:** survival horror in prima persona, tra *Resident Evil* e *Silent Hill* (atmosfera, non copia). Il loot e il crafting sono leggeri; si esplorano veri interni. [CANONE]

**Tono:** cupo, fisico, grottesco, locale. Il comico nasce dalla serietà con cui si vivono cose assurde: un tic della mano sinistra, una commissione al supermercato in mezzo all'apocalisse, una doppietta "ammazza-lupi-mannari" in un mondo senza lupi mannari. Mai battute continue, mai interfaccia arcade.

**Luoghi veri (dalle mappe OpenStreetMap e dalla vista satellitare):**
- il litorale del **Parco Nazionale del Circeo**;
- **Bella Farnia**;
- il comprensorio di **Colle Piuccio**;
- la **Piazza del Comune di Sabaudia** con la Torre Civica;
- il **Conad Superstore** di Via del Parco Nazionale.

**Il protagonista e le sue armi:** Aniele, detto Papyrus. La destra è una **chela viva** con quattro modalità: bolle di cavitazione, doppietta ammazza-lupi-mannari e lanciafiamme (sbloccate battendo i boss), e il cecchino (il fucile del guardiaparco nel Bosco del Circeo). La sinistra resta umana: dà pugni, impugna una bottiglia di Peroni rotta, lancia molotov e, più avanti, fa **giochi di magia con le carte** che danno una forza telecinetica.

**Obiettivo:** non uccidere ogni zombie, ma sopravvivere dentro il sogno-prigione, ricostruire il passato di Uekenbahr, spezzare i tre sigilli custoditi da **Maze**, **Mattew** e **Lino** e liberare gli antenati.

### Pilastri

| ID | Pilastro | Cosa significa nel gioco |
|---|---|---|
| CORE-01 | Horror dell'Agro Pontino | Nebbia, alba grigia, poderi, bonifica, eucalipti, canali, architetture riconoscibili. |
| CORE-02 | Survival dinamico | Risorse limitate, percorsi alternativi, pericoli che reagiscono a luce e rumore. |
| CORE-03 | Interni veri | Case, ville e il supermercato hanno stanze, porte e oggetti da esaminare. |
| CORE-04 | La chela protagonista | Sempre visibile; cambia forma, ma resta **sempre una chela**. |
| CORE-05 | Tre capitoli compiuti | Bella Farnia → Colle Piuccio → Sabaudia, con due interludi al Conad Superstore. |
| CORE-06 | Solo zombie come nemici ordinari | Varianti umane, niente fauna mutante ricorrente. La "doppietta ammazza-lupi-mannari" è un nome, non un indizio di lupi mannari. |
| CORE-07 | Incubo con regole | Un solo ingresso nel sogno; il passato si ricostruisce per indizi; causa ed effetto sempre chiari. |
| CORE-08 | Circeo come origine | Spiaggia, dune, lago di Paola e promontorio sono le àncore visive del sogno. |
| CORE-09 | Indie da rigiocare | Easter egg, collezionabili inutili ma leggendari, sfide a tempo, modalità speedrun. |
| CORE-10 | Serietà assurda | Il gioco non strizza mai l'occhio: l'assurdo è trattato come una questione di vita o di morte. |

## 2. Il mito: Uekenbahr e il papiro [CANONE]

### NAR-00 — Prima della maledizione

Molto prima della Sabaudia moderna, una **civiltà fittizia e scomparsa**, legata al culto delle acque e della memoria, raggiunse le coste del Circeo. Non è archeologia: è il mito originale di *Papyrus*.
- **Uekenbahr**, faraone-stregone di quella civiltà, tentò di sottrarre alla morte le coscienze dei suoi sudditi e fallì.
- Imprigionò le anime dei custodi che lo avevano contrastato e condannò i loro discendenti a rivivere lo stesso incubo. Gli antenati di Aniele erano tra quei custodi.

### NAR-ART-01 — Il papiro è la prigione (regola non negoziabile)

- **Il papiro è l'artefatto maledetto:** cattura chi ne attiva le iscrizioni. Non è una mappa, una profezia o un semplice documento.
- **Il cilindro è solo la custodia** e non ha poteri.
- **La lettura attiva il papiro anche senza capirlo:** basta seguire con lo sguardo i geroglifici, che si accendono.
- Lo svenimento è l'istante della cattura. Il corpo resta sulla spiaggia vera; la chela esiste solo nel sogno.
- **Tre sigilli onirici** tengono chiusa la prigione. Si proiettano nella geografia familiare di Aniele e sono difesi da tre boss: Maze, Mattew e Lino.
  - Ogni sigillo spezzato libera una parte degli antenati.
  - Dopo il terzo il papiro si spegne per sempre. Non serve recuperare il rotolo nel sogno.
- La bonifica, i canali e Sabaudia **non hanno causato** la maledizione: le danno solo luoghi in cui manifestarsi.
- Uekenbahr non viaggia nel tempo: è il sogno a mescolare immagini di epoche diverse. Per questo una **badessa di Uruk** (vedi EGG-01) può stare in un vaso di Colle Piuccio.

**Coerenza dei piani:**

| Elemento | Che cos'è |
|---|---|
| Cilindro | Custodia |
| Papiro | Artefatto e prigione |
| Geroglifici luminosi | Attivazione |
| Svenimento | Cattura |
| Agro Pontino | Scenografia del sogno |
| Tre sigilli | Serrature della prigione |
| Antenati liberati | Rottura del vincolo |
| Risveglio sulla spiaggia | Uscita reale |

## 3. Personaggi

### CHAR-01 — Aniele, detto Papyrus [CANONE]
- **Chi è:** pescatore del litorale di Sabaudia. Pratico, taciturno, ironico senza volerlo.
- **Il corpo:**
  - nel mondo reale ha due mani umane;
  - nel sogno ha la sinistra umana e la destra trasformata in una **chela gigante viva**: rosso scuro sopra, arancio sotto, punte nere, setole, tubercoli, vene verdi luminose e un bagliore azzurro tra le pinze;
  - l'innesto al polso è rozzo, con un anello di carne cucito; la chela respira e a volte schiocca da sola.
- **Tic [CANONE]:** ogni tanto la mano sinistra gli scappa nel dito medio e lui biascica qualcosa. Non è una battuta rivolta al giocatore: è un nervo del sogno. Serve anche come animazione d'attesa.
- **Soprannome:** "Papyrus" nasce dai papiri del litorale e, più avanti, dai canneti del lago.
- **Arco:** dal "che cosa mi è successo?" al "sono qui per liberare i miei".

### CHAR-02 — Uekenbahr [CANONE]
È la presenza dietro il sogno, **non un quarto boss**. Parla poco, attraverso radio, geroglifici e la voce distorta della visione del lago ("Ti ho dato una storia per la tua ferita").

### CHAR-03 — Gli antenati custodi [CANONE]
Sono le coscienze imprigionate. Si liberano a gruppi, uno per sigillo. Dopo ogni liberazione alcuni compaiono come **figure gentili e consumate** al Conad Superstore (vedi gli interludi).

### CHAR-04 — I Ricordi del Superstore [NUOVO DESIGN]
Sono figure della memoria di Aniele: gente vista ogni settimana al supermercato. Gli zombie le ignorano, come se non esistessero.
- Propongono **sfide a tempo** con un tono serissimo: andare a prendere la tiella o le birre "prima che chiudano".
- Ricompensano con potenziamenti della chela o con più salute (stamina).
- Nomi provvisori, tutti inventati [APERTO, da scrivere]:
  - la **Sora Ida**, anziana con il carrello vuoto;
  - **Rocco**, bagnino fuori stagione;
  - il **Prestigiatore**, ex animatore dei villaggi turistici, che insegna la magia delle carte.

### CHAR-05 — Mauro, la voce [CANONE]
La voce di `Mauro.m4a` apre il gioco e accompagna ogni morte con la scritta **«SEI MORTO»**. [APERTO] Si può decidere se Mauro sia anche un personaggio, per esempio la voce alla radio degli interludi.

### CHAR-06 — La Badessa di Uruk [NUOVO DESIGN, segreto]
Una figura che non si vede quasi mai, legata al collezionabile segreto e alla scena dopo i titoli di coda (vedi EGG-01).

## 4. Struttura: prologo, tre capitoli, due interludi, il bosco, epilogo

| # | Parte | Luogo | Cuore drammatico | Boss / sfida | Sblocchi |
|---|---|---|---|---|---|
| 0 | **Prologo** | Litorale del Circeo (vero, poi sogno) | Ritrovamento, cattura, falso risveglio con la chela | — | Chela a bolle (modalità 1) |
| 1 | **Capitolo 1 — «Il fango si muove»** | Bella Farnia | Il lago e la falsa origine della chela; i morti si alzano | **Maze, il Soverchiatore** (1° sigillo) | Chela-doppietta (modalità 2) |
| I | **Interludio I — «La spesa»** | Conad Superstore, Sabaudia | Le prime sfide a tempo dei Ricordi | Sfide: tiella, birre | +salute massima, potenziamento chela |
| 2 | **Capitolo 2 — «Le case chiuse»** | Colle Piuccio | La rivelazione: è un sogno, e lui è un discendente dei custodi | **Mattew, l'Immondo** (2° sigillo) | Chela lanciafiamme (modalità 3) |
| II | **Interludio II — «Il mazzo»** | Conad Superstore, di notte | Il Prestigiatore insegna la magia delle carte | Sfida del carrello + prova di magia | **Magia delle carte** |
| B | **Il Bosco del Circeo** «La notte di Circe» [FATTO 24/11] | Bosco del Parco Nazionale del Circeo | La notte di Circe: le bestie mannare (lupi mannari, daini demoniaci, sasquatch) e i fuochi dei custodi | Capanno del guardiaparco, tre fuochi da riaccendere, l'alba | **Chela-cecchino** (modalità 4), dal fucile del guardiaparco |
| 3 | **Capitolo 3 — «La piazza dei morti»** | Sabaudia, Piazza del Comune | L'orda sotto la Torre Civica | **Lino, il Divoratore di Mondi** (3° sigillo) | Fine del sogno |
| E | **Epilogo** | Litorale del Circeo (vero) | Il vero risveglio | — | Titoli di coda; scena segreta se hai il diadema |

### NAR-01 — Prologo: il ritrovamento (mondo reale) [CANONE]
- **Quando e dove:** presente, all'alba, sull'arenile del Parco del Circeo dal lato delle dune di Sabaudia. Si vedono il promontorio e il lago di Paola alle spalle.
- Aniele controlla la riva dopo una mareggiata e trova un **cilindro** incrostato di sale. Dentro c'è un **papiro** intatto in modo impossibile.
- Lo apre e i segni gli sembrano geroglifici. Mentre li segue con gli occhi si accendono uno dopo l'altro: il papiro riconosce il discendente dei custodi e lo cattura.
- Una luce bianca, e Aniele sviene sulla sabbia.

### NAR-00b — Splash d'avvio, stile trailer [FATTO 23/11]
- **Quando:** all'avvio, prima del menu, dura circa 32 s e si salta con un tasto qualsiasi o un clic. La voce di Mauro parte insieme.
- **Immagine:** disegnata in shader. Alba sul litorale, la sagoma del Circeo, il mare che si muove, la schiuma, il papiro sulla sabbia accanto al cilindro. In più bande nere da cinema, grana e una lenta carrellata in avanti.
- **Didascalie, una alla volta:**
  1. «LITORALE DEL CIRCEO · ALBA»
  2. «Dopo la mareggiata, Aniele controlla la riva.»
  3. «Tra le alghe, un cilindro incrostato di sale.»
  4. «Dentro, un papiro. Intatto. Impossibile.»
  5. «Non sa leggerlo.»
  6. «Non serve.»
- **Finale:** i geroglifici si accendono di azzurro-verde uno dopo l'altro, poi un lampo bianco e il titolo **PAPYRUS — La maledizione di Uekenbahr**.
- **Da fare:** lo sceneggiatore può riscrivere le didascalie (sono in `scripts/splash.gd`, costante `CARDS`). Il prologo giocabile 1.2 (TASK-NAR) riprenderà da qui.

### NAR-02 — Il falso risveglio [CANONE, FATTO 23/11]

**Nel gioco (23/11):**
- **Nuova partita:** dopo lo splash si riapre gli occhi sulla spiaggia, con sabbia, mare, il promontorio del Circeo all'orizzonte, il cilindro e il papiro ai piedi, un relitto di legno davanti. La chela c'è già.
- **Obiettivi:** «Che cosa mi è successo?», poi «Prova la chela: colpisci il relitto».
- **La frattura:** la prima bolla distrugge il relitto. La sabbia si copre di papiri («Il rumore del mare diventa il fruscio di un campo»), una luce bianca, e si è nel campo di cocomeri con il titolo «Papyrus · La maledizione di Uekenbahr».
- **Il resto:** da lì il prologo prosegue come prima (spaventi, lago). La spiaggia non si salva: chi esce lì riprende dal campo.
- Aniele **crede** di riaprire gli occhi sullo stesso arenile, ma le onde hanno un ritmo sbagliato e il sole non sorge.
- Al posto del braccio destro pulsa una chela. Nel panico la stringe: fra le pinze nasce una bolla rovente che esplode in uno schiocco di cavitazione e distrugge un relitto. Le bolle sono un fenomeno fantastico.
- La sabbia si copre di papiri e il mare diventa il fruscio di un campo: Aniele si ritrova nel **campo di cocomeri tra Bella Farnia e Colle Piuccio**. È la prima frattura del sogno, non un teletrasporto.
- **Titolo:** PAPYRUS — La maledizione di Uekenbahr.
- **Obiettivi:** «Che cosa mi è successo?» → «Prova la chela» → «Segui il bagliore verde».

### LVL-01 — Capitolo 1, Bella Farnia: «Il fango si muove»
- **Ambiente:** il campo di cocomeri e le villette fitte a tetti rossi, ognuna chiusa nel suo lotto con recinzione, siepe e cancello. Poi:
  - le strade: Via Litoranea con i suoi eucalipti, la Strada Diversivo Nocchia lungo il canale, Via Migliara 47;
  - la campagna: serre e campi a strisce, rotoballe, il Podere O.N.C. 1 e i casali ocra;
  - il laghetto verde inventato, con il Circeo all'orizzonte.
- **Verso il lago, tre momenti di tensione [FATTO]:** una figura attraversa la nebbia; una radiolina nel fango dice di non bere l'acqua; qualcosa respira alle spalle di Aniele.
- **NAR-03, il falso ricordo del lago [RISCRITTA 25/11, circa 58 s]:**
  - **Il problema che risolve:** Aniele ha la chela dal falso risveglio sulla spiaggia. Il vecchio filmato gliene faceva innestare un'altra al lago: la chela arrivava due volte.
  - **La soluzione:** il lago non dà la chela, dà alla chela **un'origine inventata**. È il «ricordo imposto da Uekenbahr per dargli una causa materiale» del canone, ora messo in scena come ricordo.
  - **Il filmato:**
    1. Aniele scivola nel lago. «Sott'acqua, il lago gli mostra un ricordo che non ha mai vissuto.»
    2. **Nel ricordo ha due mani:** in prima persona si vedono la sinistra e la destra umane. Sul fondo un trattore, una bicicletta, ossa.
    3. Il ticchettio nel buio, gli occhi rossi, il gambero pistola mutante.
    4. **Il dialogo:**
       - GAMBERO: «Tic-tic-TAC! Il pescatore! Sei tornato!»
       - ANIELE: «Io qui non ci sono mai stato.»
       - GAMBERO: «Ma certo che ci sei stato! È qui che ti ho preso la mano. Non te lo ricordi? Te lo faccio ricordare IO!»
       - ANIELE: «Che cosa sei?»
       - GAMBERO: «Il cane da guardia del lago! Quello che sta SOTTO! E tu sei quello che ha toccato il papiro. Ih-ih-ih!»
       - GAMBERO: «Una mano per un papiro, Aniele. È il prezzo. Lo paghi adesso, o lo paghi PRIMA!»
       - ANIELE: «Vieni a prendertela.» GAMBERO: «CON PIACEEEERE!»
    5. **La ferita:** la bolla di cavitazione porta via la mano destra (sparisce, il sangue sale verso la luce).
    6. **La chela:** «Ma Aniele non ci sta»: con la sinistra strappa la chela al gambero, che si spezza e affonda ridendo. La chela cerca il moncherino, ci si innesta e diventa sua.
    7. La voce: «Ti ho dato una storia per la tua ferita.» Poi: «Il lago lo risputa sulla riva. La chela c'è, come c'era già prima. Ma adesso ha un'origine.»
  - **Perché funziona:** il gambero dice «lo paghi adesso, o lo paghi PRIMA»: il sogno riscrive il passato. Il giocatore capisce che la chela non viene dal lago: è il lago che si inventa da dove viene. Il ricordo con due mani prepara la mano vera dell'epilogo.
  - Il gambero è un'apparizione unica. Un tasto salta al titolo.
  - **Nel codice:** `main.gd` (`CUT_LINES`, `_update_cut`, `_build_under_detail`) e `creatures.gd` (`build_shrimp`, `animate_shrimp`). Prove: `t_lago` (fotogrammi a tempo fermo) e `t_prologo` (nel ricordo due mani, all'uscita la chela).
- **Missione:** raccogliere gli indizi del primo sigillo (un disegno del cilindro nella rimessa, la radio che pronuncia un nome in una lingua sconosciuta), abbattere **Maze**, liberare il primo gruppo di antenati, raggiungere il cartello «Colle Piuccio».
- **Nel gioco [FATTO 24/11]:** dopo il lago l'obiettivo è «Indizi del primo sigillo (0/2)». Gli indizi si trovano passandoci accanto (didascalia e avviso) e si leggono per intero con E.
  - **La rimessa agricola**, aperta sul davanti: sul muro di fondo il cilindro disegnato a carboncino, con la data 1932 (l'inizio della bonifica) e la frase «Il primo sigillo è dove il fango si muove. Lo custodisce chi ha le corna.»
  - **La radio del casale**, a valvole, accesa senza corrente: la voce dice «Uekenbahr», poi «Aniele», poi «Il guardiano del primo sigillo ha le corna e la pelle dura. Quando cade, i primi tornano a casa.»
  - **Poi:** «Il guardiano del primo sigillo ha le corna: trova Maze».
  - **Quando Maze cade:** cinque ombre di contadini della bonifica salgono dal fango e svaniscono, con la didascalia «i primi antenati sono liberi». Solo dopo compare «Strada per Conad Superstore».
  - Gli indizi non sono obbligatori: l'uscita resta aperta come prima, quindi chi corre non resta bloccato.
  - **Nel codice:** `scripts/esplora.gd` (costante `INDIZI`). Prova: `t_indizi`.
- **Interni:**
  - un casale (cucina, dispensa, camera);
  - una rimessa agricola (primo banco di lavoro);
  - una serra con magazzino (risorse rare e zombie tra i filari);
  - la villa del capitolo.
- **Sblocco:** alla morte di Maze il primo sigillo brucia e la chela impara la **forma a doppietta** (vedi SYS-CLAW-03).

### INT-01 — Interludio I, «La spesa» (Conad Superstore) [NUOVO DESIGN]
- **Come ci si arriva:** uscendo da Bella Farnia la nebbia si chiude e Aniele si ritrova nel **parcheggio del Conad Superstore** di Sabaudia, tra carrelli rovesciati. Il sogno ha pescato un luogo della sua settimana.
- **Il luogo vero:** Via del Parco Nazionale, a circa 1,25 km a est della Piazza del Comune (41.30005 N, 13.04022 E).
  - È un grande capannone a tetto piano coperto di pannelli solari, tra Via del Parco Nazionale (a ovest) e Via Claudio Villa (a est).
  - Ha il parcheggio con la colonnina di ricarica sul lato di Via Fortunato Cortese, Via Enea a nord e terreni sterrati intorno.
  - Il sogno lo rende un rifugio ambiguo: luci al neon che ronzano, musica di sottofondo rallentata, scaffali in parte svuotati.
- **Chi c'è:** la Sora Ida e Rocco, i primi Ricordi, e gli antenati appena liberati, silenziosi vicino alle casse.
- **Sfide a tempo** (le regole sono in SYS-CHAL-01):
  - **«La tiella»:** la Sora Ida vuole la tiella di Gaeta dal banco gastronomia "prima che si freddi", in 3 minuti. Il percorso passa tra i reparti, con zombie tra gli scaffali e la cella frigorifera buia. Premio: **+10 salute massima**.
  - **«Le birre»:** Rocco vuole le Peroni gelate dal frigo bevande in fondo al magazzino, in 2 minuti e 30 secondi, ma le porte del magazzino sono bloccate dai carrelli. Premio: **ricarica rapida della chela**.
- **Fuori dalle sfide:** si possono comprare (raccogliere) risorse di base. Il supermercato è anche il primo **punto di salvataggio sicuro**.
- **Uscita:** dalle porte scorrevoli dell'ingresso merci si entra nella nebbia di Colle Piuccio.

### LVL-02 — Capitolo 2, Colle Piuccio: «Le case chiuse»
- **Ambiente:** il comprensorio chiuso di villette con le vie dello zodiaco ad anello (Via dell'Ariete, Via dello Scorpione e le altre).
  - I giardini sono così pieni di alberi da sembrare un bosco con i tetti; a nord c'è una fascia boscosa lungo un canale.
  - Intorno serre grandi, vigneti e campi a righe, e un circolo di padel.
- **NAR-04, la rivelazione [CANONE]:** tre testimonianze indipendenti riconducono il cognome di Aniele ai custodi:
  - un registro di famiglia;
  - una trasmissione radio temporalmente impossibile;
  - una stele con il simbolo del papiro.

  Aniele capisce di essere prigioniero di un sogno e che il suo compito è spezzare i sigilli, non fuggire.
- **Missione:** i tre indizi, poi la villa di **Mattew** (la chiave del retro è in un'altra casa), il secondo sigillo e un varco verso Sabaudia.
- **Interni:**
  - la villetta dello Zodiaco;
  - un deposito di quartiere;
  - un garage-officina con un banco chela;
  - la casa con la radio accesa;
  - la villa di Mattew.
- **Sblocco:** alla morte di Mattew la chela impara la **forma lanciafiamme**.

### INT-02 — Interludio II, «Il mazzo» (Conad Superstore, di notte) [NUOVO DESIGN]
- Il supermercato torna, ma è notte: metà dei neon sono spenti e le casse suonano da sole.
- Il **Prestigiatore** aspetta al banco del pesce con un mazzo di carte. Dice di essere lì "da prima che costruissero il supermercato".
- **Sfida «Il carrello»:** prima della lezione, Aniele deve riportargli un carrello intero dal parcheggio prima che i lampioni si spengano, in 2 minuti. Il carrello va spinto e fa rumore: attira gli zombie e si può usare come ariete.
- **Lezione di magia:** tre trucchi insegnati in uno spazio sicuro, il magazzino tra i bancali, come tutorial. Sbloccano la **magia delle carte** (SYS-MAGIC-01).
- Gli antenati del secondo gruppo indicano a gesti la Torre Civica.

### LVL-B — Il Bosco del Circeo: «La notte di Circe» [FATTO 24/11]
- **Perché si passa di qui:** il Prestigiatore, al Conad di notte, lo dice ad Aniele: «Per Sabaudia si passa dal bosco del Circeo. Di notte. Porta il fuoco con te.» Il cartello sulla cabina del parcheggio aggiunge che il custode è andato a cercare l'alba nel bosco e non è tornato.
- **Il mito:** nel bosco del Circeo la maga Circe trasformava gli uomini in bestie. Le bestie mannare del livello sono questo: lupi che camminano dritti come uomini, daini demoniaci con gli occhi rossi, il sasquatch che spezza i pini. I custodi, gli antenati di Aniele, accesero tre fuochi sulle pietre antiche per tenere Circe chiusa nella notte.
- **Si arriva di notte**, quasi al buio: si usa la torcia (T).
- **1. Il capanno del guardiaparco**, vicino al sentiero. Dentro:
  - il fucile, che insegna alla chela la forma **cecchino**;
  - la lanterna rimasta accesa;
  - il **diario del guardiaparco**, che spiega i tre fuochi: «Li ho lasciati spegnere io. Chi trova il mio fucile: riaccendili.»
- **2. I tre fuochi dei custodi**, fuori dal sentiero tra i menhir: la Pietra della Maga, la Pietra del Lago e la Pietra del Promontorio.
  - Si accendono con E.
  - Ogni fuoco richiama le bestie dal buio: due lupi; poi due daini e un lupo; infine il sasquatch con un lupo.
  - Ogni fuoco riporta un po' di luce.
- **3. L'alba:** al terzo fuoco compare il titolo «Alba sul Circeo. La notte di Circe si è spezzata».
  - Premio: supercarica +50% e 5 proiettili.
  - Solo ora il sentiero per Sabaudia si apre; prima, all'uscita, «la nebbia verde chiude il sentiero».
- **Perché funziona nella storia:** il bosco fa da ponte temporale. Il Conad di notte, il bosco al buio, l'alba, Sabaudia di mattina: il giocatore vive la notte che separa l'interludio dal capitolo finale.
- **Nel codice:** `scripts/esplora.gd` (costanti `FUOCHI` e `DIARIO`). Prova: `t_bosco`.

### SYS-EXPLORE-01 — Luoghi da scoprire [FATTO 24/11]
In ogni mappa ci sono luoghi fuori dal percorso principale. Ognuno ha una struttura riconoscibile, un appunto che aggiunge un tassello alla storia e una scorta. Avvicinarsi lo **scopre** («Luogo scoperto: … (1/2 in questa zona)»), e le scoperte si salvano.

| Zona | Luogo | Appunto: che cosa aggiunge alla storia | Scorta |
|---|---|---|---|
| Bella Farnia | Edicola della Bonifica | Ex voto del 1934: «La palude non se n'è andata. Dorme sotto i campi. E sogna.» | kit |
| Bella Farnia | Idrovora abbandonata | Le pompe girano al contrario; il lago verde cresce quando qualcuno si addormenta | cartucce |
| Conad, di giorno | Furgone delle consegne | «Data di consegna: oggi», cento volte: qui il giorno non finisce mai | kit |
| Colle Piuccio | Meridiana dello Zodiaco | L'ombra gira al contrario e segna «l'ora di Uekenbahr» | cella |
| Colle Piuccio | Piscina vuota | Una cartolina mai spedita: qualcuno nuotava sul fondo, ed era vuota | benzina |
| Conad, di notte | Cabina del parcheggio | Il custode è andato a cercare l'alba nel bosco del Circeo (ponte verso LVL-B) | bottiglia |
| Bosco del Circeo | Recinto dei daini | «Non sono più daini. Circe è tornata.» | proiettili |
| Sabaudia | Pontile sul lago di Paola | La città costruita in 253 giorni: «Sotto la Torre c'è il terzo sigillo» | kit |
| Sabaudia | Edicola del Pescatore | Un pescatore trovò un cilindro sulla riva, tanto tempo fa: la firma è di Aniele | cartucce |

- **Da fare:** più luoghi per zona (3–4), luoghi con un piccolo evento (un'imboscata, un Ricordo), un conteggio dei luoghi nella mappa della pausa.
- **Nel codice:** `scripts/esplora.gd` (costante `LUOGHI`). Prova: `t_luoghi`.

### SYS-MELEE-02 — Bottiglia, urlo, munizioni [FATTO 24/11]
- **Bottiglia (V):** fendente ad arco. Colpisce tutti i nemici davanti entro 2,4 m dal bordo del corpo, così arriva anche ai grossi (prima il gonfio, a 2,4 m, non veniva toccato).
  - Danno: 48 ai nemici comuni, 30 ai boss (che con la pelle dura diventa 18).
  - Spinge i nemici via e fa tremare un po' la camera.
- **Urlo (U):** ai nemici comuni toglie da 35 a 85 di vita (prima da 20 a 65). Ai boss nessun danno: solo l'indebolimento.
- **Segno di colpo:** il mirino diventa una ✕ bianca quando un colpo ferisce, rossa quando abbatte o prende la testa. Vale per tutte le armi.
- **Munizioni:**
  - restano poche, ma in ogni mappa ce ne sono 16 scorte sparse lungo tutte le strade, non solo sul percorso: celle, cartucce, benzina e, nel bosco e a Sabaudia, proiettili;
  - i morti lasciano qualcosa nel 45% dei casi (prima nel 30%): soprattutto celle, a volte cartucce o proiettili se hai quelle forme.
- Prova: `t_mischia` (bottiglia e urlo contro morti e bestie che attaccano davvero).

### SYS-CLAW-04 — Le armi sparano dalle canne, con suoni satanici [FATTO 24/11]
- **Dove nasce il colpo:** solo le bolle escono dalla chela (la pinza scatta e il nucleo si accende). Doppietta e cecchino fanno la vampata alla bocca delle canne: una stella di fiamma e una luce calda (due vampate per la doppietta, una per il cecchino). Il lanciafiamme getta dall'ugello, con la fiammella pilota.
- **Suoni**, con il tritono come firma, l'intervallo che nel Medioevo si chiamava «diabolus in musica»:
  - **doppietta:** il boato, poi un accordo di tritono che scende, un ringhio cupo e un rantolo;
  - **lanciafiamme:** all'accensione una risata d'inferno «ah-ah-ah»; nel getto un bordone di tritono e un sussurro sotto il ruggito;
  - **cecchino:** lo schiocco supersonico e l'eco, poi una campana stonata in tritono e un ringhio lontano.
- **Nel codice:** `viewmodel.gd` (`_make_flash`, `_muzzle`), `sfx.gd` (`shotgun`, `flame_start`, `flame`, `sniper`). Prova: `t_armi` (vampata a tempo fermo).

### ART-CAST-03 — Bestie, zombie, andature, armi, Ricordi [FATTO 25/11]
- **Correzioni:**
  - via le ferite a disco che galleggiavano davanti al petto;
  - occhi ridotti a brace (piccoli e fiochi, non più fari);
  - la galleria inquadra lo strisciante a terra.
- **Bestie di Circe rifatte in Blender** (`boss.py`, come i boss), a budget da mostro comune (5.000–6.000 facce):
  - **lupo mannaro:** braccia lunghe con artigli; testa vera con muso lungo, mandibola aperta, zanne sopra e sotto, occhi gialli, orecchie; pelo grigio-bruno e criniera;
  - **daino demoniaco:** corpo scarno; cranio scarnificato con il muso che scende, occhi rossi incassati, palchi ramificati, zoccoli neri;
  - **sasquatch:** spalle enormi e braccia lunghissime; testa da primate con cresta, arcata, volto di cuoio, occhietti ambra, denti; pelliccia folta.
  - Le zampe digitigrade del lupo non ci sono ancora: serve uno scheletro diverso.
- **Zombie:**
  - capelli veri dai pacchetti CC0 (contadino grigi corti, corridore a caschetto, annegato lunghi e bagnati);
  - costole modellate in uno squarcio sul petto (annegato e gonfio);
  - il 18% ha perso un avambraccio, con moncherino e osso.
- **Andature proprie** (`creatures.gd`, `animate_zombie`):
  - **Maze:** curvo, braccia larghe e basse, passi pesanti, attacco dall'alto;
  - **Mattew:** ciondola e trascina, braccia molli;
  - **Lino:** dritto e lento, un braccio fa roteare catena e mazza (più veloce quando attacca);
  - **lupo:** chino con gli artigli avanti;
  - **sasquatch:** braccia che oscillano quasi a terra;
  - **daino:** rigido, con scatti della testa;
  - cadute un po' di lato, tutte diverse.
- **Armi:**
  - la doppietta si spezza in ricarica (chela giù, canne aperte) e sputa due bossoli fumanti;
  - il getto del lanciafiamme ha un nucleo azzurro-bianco, fumo nero e una luce che tremola;
  - riflesso sulla lente del cannocchiale;
  - schegge di vetro ambrato quando la bottiglia colpisce.
- **Ricordi riconoscibili** (`superstore.gd`): Sora Ida col fazzoletto, il grembiule e la tiella; Rocco col cappellino e la Peroni; il Prestigiatore col cilindro, il mantello e sette carte che gli girano intorno.
- **Aniele:** il corpo proietta un'ombra (solo ombra, in prima persona non si vede).

### ART-BOSS-02 — I tre boss rifatti in Blender [FATTO 25/11]
**Perché:** la revisione con la galleria (`t_galleria`) ha mostrato che i boss erano persone ingrandite con accessori fatti di capsule e coni. Due stili che stridono, sagome da uomo grosso e non da mostro.

**Come:** `godot/tools/blender/boss.py` lavora sul corpo MPFB già in posa, in tre passaggi chiamati da `mostri.py`:
1. **deforma** il corpo e i vestiti: stazza, gobba, gonfiore, magrezza;
2. **ridipinge** pelle e vestiti;
3. **modella le parti** e le lega alle ossa, così si animano con il resto.

Poi tutto viene cotto in texture come prima. Nel file JSON il segno `boss_v2` dice al gioco di non aggiungere più gli accessori a capsule.

- **Maze, il Soverchiatore:**
  - colosso gobbo: torace largo il 38% in più, braccia e mani enormi con artigli neri, testa bassa in avanti;
  - maschera di cranio di bufalo, con muso lungo, arcata, orbite scavate, narici e crepe;
  - corna vere a 16 sezioni con anelli di crescita e punte nere, e la corona ossea che le unisce;
  - criniera di 260 ciuffi su spalle e gobba;
  - pelle di cuoio grigio-bruno con cicatrici, finimenti incrociati dipinti con borchie, brache di cuoio, stivali di fango, palo ferrato con punte.
- **Mattew, l'Immondo:**
  - gonfio e bitorzoluto, con la pancia che trabocca e la bocca che cede;
  - pelle grigioverde con vene livide e chiazze gialle, 90 pustole gialle;
  - colature di melma dal mento e dalla pancia, con la goccia in fondo;
  - vestaglia bordeaux lurida, chiazzata di melma e sangue;
  - mosche (sferette nere) intorno a testa e pancia.
- **Lino, il Divoratore di Mondi:**
  - alto e scarno, con dita lunghe;
  - **campana tornita vera** al posto della testa: orlo spesso, vita, spalla, corona con le anse, bronzo scuro con verderame, iscrizione consumata, sangue sull'orlo, battacchio dentro;
  - tonaca nera fino a terra con pieghe, orlo stracciato e polvere, aperta con uno squarcio ovale sul petto: dentro il cuore acceso, con una luce vera nel gioco;
  - catena dal polso con un battacchio chiodato come mazza, moccoli sulle spalle.
- **Strumenti:**
  - `anteprima_mostro.py` rimonta un mostro esportato e lo renderizza di fronte, di tre quarti e il volto;
  - `t_galleria` fotografa tutte le creature nel gioco (non è nella serie delle prove: si lancia a mano).
- **Prestazioni:** circa 16.000 triangoli per Maze e Mattew (la prima stima di 12.000 era sbagliata). Sono un solo mostro alla volta.
- **Accessori ripristinati [FATTO 2/12]:** il rifacimento del 25/11 aveva perso dettagli di BOSS-01 e BOSS-03. Sono tornati: pustole verdi e forcone sulla schiena di Maze; occhi di brace sotto l'orlo, fiammelle dei moccoli e campanello di Lino. Il cuore pulsa, la catena si vede (nel modello erano cerchi senza facce e la mazza sembrava volare) e le armi sono nella mano che colpisce. I punti deboli del corpo valgono come la testa [FATTO 3/12]: la pustola sulla schiena di Maze e il cuore di brace di Lino (zona stretta attorno al cuore, non tutto il petto); abbattere un boss lì non gli stacca la testa. Prova `punti_deboli`.
- **Da fare:** stesso trattamento per le bestie del parco (lupo mannaro e sasquatch soprattutto) e varietà di pose.

### ART-DET-01 — Più dettagli a nemici e luoghi [FATTO 24/11]
- **Nemici:** pupille che brillano (verde malato; rosse per i boss), ferite aperte, a volte costole scoperte.
- **Maze:** corna di bufalo a tre segmenti con le punte nere, anello al naso, finimenti di cuoio. Ora gli indizi («ha le corna») tornano con quello che si vede.
- **Mattew:** colature di melma da braccia e petto.
- **Luoghi** (in MultiMesh, senza ombre: gli FPS restano 60/53/41 nelle tre qualità):
  - campagna: pali della luce con i fili, sangue sull'asfalto, rifiuti;
  - Bella Farnia: recinzioni di pali storti lungo gli sterrati;
  - Colle Piuccio: siepi dei lotti;
  - Sabaudia: lampioni accesi;
  - bosco: tronchi caduti, rocce, felci.
- **Avvio:** gli script `Avvia Papyrus` aprono il gioco sempre a schermo intero.

### SYS-SEAL-01 — Gli indizi dei tre sigilli [FATTO 24/11]
Ogni capitolo segue la stessa forma:
1. **due indizi** fuori dal percorso, che si trovano passandoci accanto (didascalia e avviso) e si leggono per intero con E;
2. **il guardiano:** gli indizi dicono chi è e come batterlo, così la storia insegna anche come si gioca;
3. **gli antenati liberati:** quando il guardiano cade, cinque ombre salgono e svaniscono, con una didascalia.

Gli indizi non sono obbligatori: le uscite restano aperte come prima.

| Sigillo | Zona | Indizio 1 | Indizio 2 | Guardiano e consiglio | Liberazione |
|---|---|---|---|---|---|
| 1° | Bella Farnia | **Rimessa agricola:** il cilindro a carboncino, 1932, «lo custodisce chi ha le corna» | **Radio del casale:** «Uekenbahr», «Aniele», «quando cade, i primi tornano a casa» | Maze: corna e pelle dura | i contadini della bonifica salgono dal fango |
| 2° | Colle Piuccio | **Cassetta delle lettere:** lettera dei custodi ad Aniele, 1934: «Teme una cosa sola: il fuoco» | **Specchio nel giardino:** nel riflesso Aniele ha due mani; «il secondo gruppo dorme sotto la melma» | Mattew, l'Immondo: melma e mosche, vulnerabile al fuoco | i villeggianti spariti si chiamano per nome |
| 3° | Sabaudia | **Spartito del campanaro:** le note sono nomi; «il quarto rintocco chiama lui; mangia i caduti per guarire» | **Basamento senza nome:** i nomi di Sabaudia sono stati mangiati; «quando cade, i nomi sono liberi» | Lino, il Divoratore di Mondi: non lasciargli cadaveri | dalla Torre escono i nomi «come rintocchi al contrario», poi l'epilogo |

- **Il filo dei nomi:** i sigilli tengono prigionieri i nomi degli antenati. Lino se li è mangiati, e l'epilogo chiude con «I nomi sono liberi». Lo specchio di Colle Piuccio, dove Aniele ha due mani, prepara la mano umana dell'epilogo.
- **Nel codice:** `scripts/esplora.gd` (costanti `INDIZI` e `GUARDIANI`). Prove: `t_indizi` e `t_sigilli`.

### LVL-03 — Capitolo 3, Sabaudia: «La piazza dei morti»
- **Ambiente:** il centro razionalista anni '30, con il Palazzo Comunale e la **Torre Civica** (circa 46 m).
  - Gli edifici sono chiari, in travertino e intonaco bianco, con tetti piani e **portici**; la piazza è **lastricata** in pietra.
  - Ci sono il Palazzo delle Poste, la Chiesa della Santissima Annunziata e il Corso Vittorio Emanuele III con i pini domestici.
  - Il parco ha pini enormi e il Campo di Marte è sterrato.
- **Missione:** entrare nel centro e reperire risorse. Un documento nel Palazzo delle Poste collega il rintocco al terzo sigillo. Poi raggiungere la Torre, reggere l'**orda**, abbattere **Lino** e spezzare il terzo sigillo.
- **Climax:** si esplora la piazza e si preparano le difese (portici, molotov, magia), poi arrivano le ondate. La battaglia è vincibile con la chela base; esplorazione e potenziamenti danno vantaggi, non obblighi.

### NAR-05 — Epilogo: il vero risveglio [CANONE]
- Il cielo si apre e Aniele si risveglia **davvero** sul litorale, nel punto in cui era svenuto.
- Ha di nuovo il braccio umano. Il papiro è sulla sabbia con i geroglifici spenti e il cilindro è spaccato.
- Una sola riga, per la prima volta leggibile: «I nomi sono liberi».
- La campana di Sabaudia risuona debolmente, troppo lontana per essere sentita. È un'eco inquietante, ma **la liberazione è vera** e il finale non la annulla.
- **Dopo i titoli:** solo con il diadema della badessa (EGG-01) parte una scena in più.
- **Nel gioco [FATTO 24/11]:** quando Lino cade parte un lampo bianco, e si è sulla spiaggia del prologo all'alba, senza HUD e con le bande da cinema.
  - Aniele ha due mani umane; il papiro è sulla sabbia, spento.
  - Cinque didascalie seguono il canone: le onde giuste, il cilindro spaccato, la mano «È sua», «I nomi sono liberi», la campana troppo lontana.
  - Poi la schermata «Fine» (tempo, morti abbattuti, «I nomi sono liberi»). Un tasto salta l'epilogo.
  - **Manca ancora:** la scena del diadema (EGG-01).

### NAR-CONT — La catena degli eventi, verificata nel gioco (24/11)
Ricostruita dal codice (`world.gd`, `ZONES[...]["next"]`; `main.gd`), non solo dal design. Ogni passaggio ha una causa e un'ora del giorno coerente.

| # | Momento | Dove | Ora | Aniele | Che cosa lo porta avanti |
|---|---|---|---|---|---|
| 0 | Cinematica e splash | sorvolo delle mappe, poi la spiaggia | alba | — | Trova il cilindro, il papiro lo cattura |
| 1 | Falso risveglio (giocabile) | spiaggia del Circeo, nel sogno | alba ferma («il sole non sorge») | **ha già la chela** | Distrugge il relitto: la sabbia diventa papiri |
| 2 | Prologo nel campo | campo di cocomeri, Bella Farnia | alba nella nebbia | chela | «Segui il bagliore verde» verso il lago |
| 3 | Falso ricordo del lago | sott'acqua | — | **nel ricordo** due mani; il gambero gli prende la destra, la chela si innesta | Esce dal lago con la chela che aveva già, ma ora ha un'origine |
| 4 | Capitolo 1 | Bella Farnia | giorno nebbioso | chela a bolle | Maze sbarra la strada → doppietta |
| 5 | Interludio I | Conad Superstore | giorno | | Sora Ida e Rocco (sfide a tempo) |
| 6 | Capitolo 2 | Colle Piuccio | giorno nebbioso | | Mattew nella villa → lanciafiamme |
| 7 | Interludio II | Conad di notte | notte | | Il Prestigiatore: magia delle carte, e «per Sabaudia si passa dal bosco, di notte» |
| 8 | Il bosco | Bosco del Circeo | notte → **alba** | | Capanno, diario, tre fuochi → cecchino; l'alba apre il sentiero |
| 9 | Capitolo 3 | Sabaudia | mattina | | Torre Civica, orda, Lino |
| 10 | Epilogo | spiaggia del Circeo, reale | alba vera | **mano umana** | «I nomi sono liberi» |

**Incongruenze trovate e corrette il 24/11:**
- **Menu principale:** diceva «All'alba Aniele si sveglia in un campo di cocomeri», ma la partita comincia sulla spiaggia. Ora racconta il cilindro, il papiro e la chela al risveglio.
- **Bosco del Circeo:** non era nella struttura e non aveva una causa né un'ora. Ora lo annunciano il Prestigiatore e la cabina del parcheggio, e fa da notte tra il Conad notturno e la mattina di Sabaudia.
- **Epilogo:** mancava del tutto (dopo Lino c'era solo «Fine»). Ora chiude il cerchio sulla spiaggia del prologo, con la mano umana.

**Domande aperte per lo sceneggiatore:**
- **Chela persa? Deciso il 24/11, precisato il 25/11:** nel sogno Aniele ha sempre la chela, dal falso risveglio fino a Lino. Al lago la perde solo **dentro un falso ricordo**, che inventa da dove viene: due mani, la mano strappata, la chela del gambero innestata. La mano vera torna solo al risveglio (NAR-05): la chela è il sogno, la mano è la liberazione.
- **Diadema della badessa (EGG-01):** non è nel gioco; senza, la scena dopo i titoli non c'è.
- **Missione di Bella Farnia:** ~~mancavano gli indizi del primo sigillo~~ fatti il 24/11 (rimessa, radio, antenati liberati). Fatti anche i sigilli 2 e 3 (SYS-SEAL-01): lettera e specchio a Colle Piuccio, spartito e basamento a Sabaudia.

## 5. I tre boss [CANONE: nomi e titoli; NUOVO DESIGN: dettagli]

Ogni boss custodisce un sigillo, sbarra l'uscita della sua zona e ha una barra della vita a schermo con il suo **nome e titolo** e un punto debole luminoso. Ispirazione di atmosfera: *Resident Evil 4*, *The Evil Within*.

**Nota per la produzione [FATTO 23/11]:** in gioco i boss si chiamano Maze, Mattew e Lino. La barra mostra nome e titolo; i testi usano il nome breve. Le chiavi interne del codice restano `bufalaro`, `signora`, `campanaro`, così i vecchi salvataggi continuano a funzionare. **[APERTO]** Lo sceneggiatore decide se i vecchi nomi sopravvivono come soprannomi in gioco ("lo chiamavano il Bufalaro").

### BOSS-01 — Maze, il Soverchiatore (Bella Farnia, 1° sigillo)
- **Aspetto:** un bracciante colossale e gonfio, alto il doppio di un uomo, con un forcone piantato nella schiena come una pinna. Il prototipo ha questo modello.
- **Idea:** "soverchiare" vuol dire sopraffare con la massa. Maze non insegue: **travolge**.
- **Mosse [FATTO 23/11, danni piccoli ma regolari, sempre annunciati]:**
  - **carica:** scalpita e ruggisce per 0,5 s, poi carica a 10 m/s correggendo un po' la direzione all'inizio; 22 danni se ti prende;
  - **colpo a terra** (entro 8 m): si ferma e alza la polvere per 0,7 s, poi un'onda d'urto fa 12 danni e spinge via entro 7 m;
  - **sotto metà vita** attacca più spesso (ogni 2,8–4 s invece di 3,8–5,2);
  - il colpo ravvicinato normale resta (28);
  - fase 2 [da fare]: strappa le rotoballe e le scaglia; schiaccia le recinzioni dei lotti, aprendo nuovi percorsi.
- **Punto debole:** la pustola verde sulla schiena e la testa. Si colpisce la schiena schivando la carica.
- **Arena:** lo spiazzo vicino al lago, con le rotoballe come coperture che lui distrugge.
- **Ricompensa:** primo sigillo, primo gruppo di antenati, **chela-doppietta**, kit e celle.

### BOSS-02 — Mattew, l'Immondo (Colle Piuccio, 2° sigillo)
- **Aspetto [FATTO 23/11]:** una figura altissima e scarna, coperta della melma delle piscine abbandonate del comprensorio, con una vestaglia bordeaux da villa a brandelli. Mosche intorno alla testa e unghie lunghissime. La pelle è grigioverde e le braccia allungate.
- **Idea:** "immondo" vuol dire sporco e contaminante. Mattew sporca tutto ciò che tocca.
- **Mosse [FATTO 23/11]:**
  - sparisce nel buio della villa e riappare alle tue spalle;
  - dove spariva lascia una **pozza di melma** (2,6 m, per 10 s) che dimezza la velocità e da cui esce uno strisciante (massimo 2 alla volta);
  - una volta su due, quando riappare, lo sciame di mosche **spegne la torcia** per 3 s.
- **Punto debole [FATTO 23/11]:** il volto, quando si avvicina. Mentre brucia (molotov o lanciafiamme) prende il danno pieno invece del 60%.
- **Arena:** la villa (due stanze più il retro chiuso a chiave) e il giardino con la piscina verde.
- **Ricompensa:** secondo sigillo, secondo gruppo di antenati, **chela lanciafiamme**. Il fuoco che purifica l'immondo è il motivo narrativo dello sblocco.

### BOSS-03 — Lino, il Divoratore di Mondi (Sabaudia, 3° sigillo)
- **Aspetto:** un gigante uscito dalla Torre Civica. Il prototipo ha questo modello [FATTO]:
  - la tonaca nera a brandelli e la gobba con tre moccoli accesi;
  - una campana di bronzo al posto della testa, con l'orlo verderame e due occhi di brace sotto l'orlo;
  - il petto squarciato con costole e brace al posto del cuore;
  - il battacchio di ferro chiodato come mazza e una catena con campanello.
- **Idea:** "divoratore di mondi" vuol dire che il suo rintocco **mangia la realtà**. A ogni colpo la piazza perde pezzi: un portico svanisce, la nebbia inghiotte una strada.
- **Mosse [FATTO 23/11]:**
  - rintocco ad area che ferisce e respinge (14 danni entro 9 m);
  - richiama zombie;
  - **sotto metà vita** il rintocco **aspira** Aniele verso di sé (entro 16 m; 10 danni entro 9 m) e Lino **divora** un morto entro 7 m, recuperando 60 punti vita. Bisogna tenerlo lontano dai suoi morti;
  - da fare: il rintocco che "mangia" pezzi della piazza (portici che svaniscono).
- **Punto debole:** il cuore di brace nel petto.
- **Arena:** la Piazza del Comune ai piedi della Torre, dopo l'orda.
- **Ricompensa:** terzo sigillo, fine della prigione, epilogo.

### ENM-ELITE — Zombie di difficoltà intermedia [NUOVO DESIGN]
Tra i comuni e i boss: uno per capitolo, 3–4 esemplari per zona, più resistenti, con un attacco proprio e un segno visivo (occhi accesi, un oggetto in mano).

| Capitolo | Élite | Comportamento |
|---|---|---|
| Bella Farnia | **Il Mietitore**, bracciante con il falcetto | Fendente ad arco, para i colpi al corpo. |
| Colle Piuccio | **Il Custode del cancello**, guardiano del comprensorio con la torcia | Acceca con la luce e chiama gli altri. |
| Sabaudia | **Il Vigile**, con la paletta e il fischietto | Fischia e fa correre l'orda verso di te. |

Abbattere le élite lascia **frammenti di sigillo**: tre frammenti sbloccano la modalità successiva della chela **prima** del boss (vedi SYS-CLAW-03). È un premio per chi esplora e una scorciatoia per gli speedrunner.

## 6. Cronologia e regole di scrittura [CANONE]

| Ordine | Quando | Piano | Evento |
|---|---|---|---|
| 1 | Antichità mitica | Passato fittizio | Uekenbahr crea il papiro-prigione e vi incatena i custodi, antenati di Aniele. |
| 2 | Secoli dopo | Mondo reale | Il cilindro resta nascosto; arrivano la bonifica e la Sabaudia moderna. |
| 3 | Presente, alba | Mondo reale | Aniele trova il cilindro, legge, viene catturato; il corpo sviene sulla spiaggia. |
| 4 | Subito dopo | Sogno | Falso risveglio, la chela. |
| 5 | Poi | Sogno, capitolo 1 | Bella Farnia, la visione del lago, Maze, il primo sigillo. |
| 6 | Poi | Sogno, interludio I | Il Conad Superstore e le prime sfide. |
| 7 | Poi | Sogno, capitolo 2 | Colle Piuccio, la rivelazione, Mattew, il secondo sigillo. |
| 8 | Poi | Sogno, interludio II | Il Conad di notte e la magia delle carte. |
| 9 | Infine | Sogno, capitolo 3 | Sabaudia, l'orda, Lino, il terzo sigillo. |
| 10 | Un attimo dopo | Mondo reale | Il vero risveglio. |

**Regole:**
1. I fatti antichi si raccontano al passato, come eventi precedenti al ritrovamento.
2. L'azione giocata segue sempre l'ordine 3→10, senza salti temporali reali.
3. Visioni e interludi non cambiano il calendario.
4. Ogni rivelazione è preceduta da un indizio.
5. Solo l'epilogo mostra senza ambiguità il risveglio vero.
6. Nessuno sostiene come fatto che la radioattività abbia creato la chela o Uekenbahr: la "radioattività" è un falso indizio del sogno.
7. Gli interludi al supermercato sono **dentro** il sogno: nessun personaggio vi fa la spesa davvero.

**Da evitare:**
- il papiro come semplice mappa;
- il cilindro come fonte della maledizione;
- il lago come vera causa della chela;
- distruggere il cilindro per uscire;
- un finale che annulli la liberazione;
- umorismo che ammicca al giocatore.

## 7. Indizi minimi per capitolo [CANONE]
- **Bella Farnia:**
  - un disegno del cilindro nella rimessa;
  - la radio pronuncia un nome in una lingua sconosciuta;
  - il primo sigillo brucia quando muore Maze.

  Aniele sospetta soltanto.
- **Interludio I:** un Ricordo parla di Aniele "da piccolo, con il nonno"; il nonno non è mai stato al Conad.
- **Colle Piuccio:** il registro di famiglia, la radio impossibile, la stele con il simbolo del papiro. È la rivelazione.
- **Interludio II:** le carte del Prestigiatore hanno sul dorso lo stesso simbolo del papiro.
- **Sabaudia:** il documento nel Palazzo delle Poste lega il rintocco della Torre al terzo sigillo.

## 8. Linee guida di scrittura
- **Lingua:** italiano asciutto. **[APERTO]** Quanto dialetto pontino e quanto romanesco mettere nei Ricordi e nelle radio.
- **Appunti negli interni:** creano domande, non spiegano. Massimo 4–5 righe ciascuno.
- **Ricordi del supermercato:** frasi brevi, quotidiane, dette come se fosse un normale martedì ("La tiella fredda non la voglio, eh").
- **Boss:** non parlano. Il loro nome compare solo nella barra della vita e nel titolo d'ingresso.
- **Aniele:** parla pochissimo. Il tic della sinistra sostituisce le battute.

## 9. Questioni aperte per lo sceneggiatore [APERTO]
1. Quanta memoria familiare recupera Aniele nella rivelazione.
2. Come rendere leggibile che gli zombie siano custodi imprigionati e paure di Aniele.
3. Il gambero del lago è davvero unico?
4. Chi sono davvero i Ricordi del Superstore (nomi, volti, battute) e se Mauro ne fa parte.
5. Il dialetto: pontino, romanesco, italiano standard o un misto.
6. Quanto fedeli devono essere gli interni dei luoghi veri, Superstore compreso.
7. La scena dopo i titoli della Badessa di Uruk (proposta in EGG-01).
8. I vecchi nomi dei boss (Bufalaro, Signora, Campanaro): spariscono o restano come soprannomi?
9. Il bilanciamento tra tensione survival e azione, ora che ci sono doppietta, lanciafiamme e magia.

---

# PARTE II — GAME DESIGN

## 10. Comandi

| Tasto | Azione | Stato |
|---|---|---|
| W A S D | Muoversi | [FATTO] |
| Mouse | Guardare | [FATTO] |
| Shift | Correre | [FATTO] |
| Clic sinistro | Sparare con la modalità attiva della chela | [FATTO] solo bolle |
| Clic destro | Pugno sinistro (o colpo di bottiglia rotta) | [FATTO] pugno |
| **Rotella del mouse** | Cambiare modalità della chela tra quelle sbloccate | [FATTO] |
| **1 / 2 / 3 / 4** | Bolle / doppietta / lanciafiamme / cecchino | [FATTO 24/11] |
| **Clic destro tenuto, col cecchino** | Mirino a cannocchiale | [FATTO 24/11] |
| **Z** | Prendere o mettere via le carte. Con le carte in mano il **clic sinistro** fa il trucco invece di sparare | [FATTO 23/11] |
| **R** | Supercarica: bomba di cavitazione (barra azzurra piena) | [FATTO 23/11] |
| **Rotella con le carte in mano** | Cambiare trucco | [FATTO] |
| **V** | Colpo con la bottiglia di birra rotta (solo senza carte in mano) | [FATTO 23/11] |
| **C** | Creare una molotov | [FATTO] |
| **G** | Lanciare una molotov | [FATTO] |
| E | Interagire: porte, mobili, appunti, oggetti delle sfide | [FATTO] |
| F | Guardare la chela da vicino | [FATTO] |
| T | Torcia | [FATTO] |
| Spazio | Saltare (SYS-MOVE-01); nei filmati, saltarli | [FATTO] |
| Esc | Pausa, mappa, salvataggio, qualità | [FATTO] |

## 11. Chela, armi e combattimento

### SYS-COMBAT-01 — Basi
- Pugno sinistro sempre disponibile. Colpi alla testa molto più forti. [FATTO]
- **Bottiglia di Peroni rotta** [NUOVO DESIGN]: si trova nei casali e nei bar e sostituisce il pugno per 10 colpi (più danno, sanguinamento). Si può rompere apposta (E su una bottiglia piena).
- Spinta ravvicinata e schivata breve con la resistenza [NUOVO DESIGN].

### SYS-CLAW-03 — Le quattro modalità della chela [NUOVO DESIGN, MVP]

La chela cambia forma ma **resta sempre una chela**. Il cambio dura 0,4 s: la chela si contorce, scricchiola e si riforma, e in quel momento non si spara. Ogni modalità ha una silhouette e una luce diverse, riconoscibili anche nella nebbia.

| Tasto | Modalità | Aspetto | Funzionamento | Munizioni | Sblocco |
|---|---|---|---|---|---|
| 1 | **Chela a bolle di cavitazione** [FATTO] | Quella di sempre: rosso e arancio, vene verdi, bagliore azzurro tra le pinze | Colpo singolo a distanza, preciso; testa = 62, corpo = 25 [FATTO] | Celle radioattive (bolle) | Prologo |
| 2 | **Chela-doppietta "ammazza-lupi-mannari"** [FATTO 23/11] | Il guscio si scurisce fino al bruno-nero; le due pinze si allungano in **due canne di guscio** affiancate, borchie d'argento sulle giunture, vene rosse | Due colpi a rosa larga, devastanti da vicino, che sbalzano indietro; poi ricarica lunga (la chela "mastica" due cartucce) | Cartucce d'argento, nei poderi e negli armadi dei casali. Sulla scatola c'è scritto "per i lupi mannari": i vecchi ci credevano | Maze **oppure** 3 frammenti di sigillo a Bella Farnia |
| 3 | **Chela lanciafiamme** [FATTO 23/11] | Il guscio è annerito e crepato, le punte incandescenti, le vene arancio; sotto il polso si gonfia una sacca, la pinza si apre a becco | Getto continuo di 6–8 m che incendia: lo stesso fuoco delle molotov, si propaga tra zombie vicini e brucia la melma di Mattew | Benzina: è la stessa risorsa delle molotov, quindi bisogna scegliere | Mattew **oppure** 3 frammenti di sigillo a Colle Piuccio |
| 4 | **Chela-cecchino** [FATTO 24/11] | Guscio grigio-verde; lungo la pinza una canna lunga col freno di bocca, un cannocchiale sopra il castello, bipiede ripiegato e **otturatore a leva a sinistra della chela** | Colpo singolo a lunga gittata (160 m), poi la leva si alza, va indietro, sputa il bossolo, torna avanti e giù (0,9 s). Col destro tenuto si entra nel mirino | Proiettili, nel Bosco del Circeo e a Sabaudia | Il fucile del guardiaparco, nel Bosco del Circeo (a Sabaudia se nel bosco non lo si è preso) |

**Come funziona oggi nel gioco (23/11):**
- **Doppietta:** 9 pallettoni in un cono, 13 danni al corpo e 30 alla testa ciascuno, la metà oltre i 10 m. Sbalza indietro gli zombie comuni. Due colpi, poi ricarica di 1,6 s. Al massimo 24 cartucce; una scatola ne dà 4. Le scatole si trovano a terra, lungo i percorsi e nei mobili; battendo Maze se ne ricevono 8.
- **Lanciafiamme:** getto fino a 8 m in un cono stretto. Incendia (come la molotov) e fa danno continuo. Una tanica di benzina dura 4 s di getto; battendo Mattew se ne ricevono 2.
- **Cambio di forma:** dura 0,4 s; la rotella cicla tra le forme sbloccate, i tasti 1, 2 e 3 le scelgono direttamente. Una forma bloccata fa uno schiocco a vuoto.
- **Aspetto:** la doppietta ha il guscio scuro, due canne di guscio e borchie d'argento, vene e bagliore rossi. Il lanciafiamme ha il guscio annerito con un riflesso di brace, una sacca sotto il polso, la fiammella pilota e il bagliore arancio.
- **Cecchino [FATTO 24/11]:** colpo istantaneo fino a 160 m. 400 danni alla testa e 150 al corpo; sui boss 150 e 70 (poi la pelle dura li riduce al 60%). Dal fianco ha un po' di dispersione, nel mirino è esatto. Il mirino (destro tenuto) stringe la visuale da 72° a 18°, rallenta il mouse al 30%, nasconde le mani e mostra il cannocchiale: cerchio nero, reticolo e punto rosso. Colpo singolo: tenere premuto non fa raffica. La leva sporge a sinistra della chela da una guida d'acciaio (manicotto su una piastra stretta al guscio da due fascette) e la **mano sinistra** la afferra per riarmare. Ciclo dell'otturatore: 0,15 s ferma, 0,15 s su, 0,18 s indietro (bossolo), 0,18 s avanti, 0,14 s giù, con due clac metallici e il tintinnio del bossolo; la chela si inclina per mostrare la leva. Il fucile dà 10 proiettili, ogni scatola 5, massimo 30. Modello in `godot/tools/blender/chela_extra.py` (`cecchino.glb`); l'otturatore è costruito nel gioco (`viewmodel.gd`, `_build_sniper` e `bolt_anim`) perché si anima. Prova: `t_cecchino`.
- **HUD:** il nome della forma sopra il numero (bolle; colpi in canna · cartucce; taniche).
- Le forme sbloccate, le cartucce e i proiettili si salvano.
- **Da fare:** frammenti di sigillo delle élite per sbloccare prima del boss (ENM-ELITE).

**Regole:**
- Le modalità sbloccate restano per tutta la partita e nel New Game+.
- La rotella cicla solo tra le modalità sbloccate; i tasti 1/2/3 di una modalità bloccata fanno un piccolo schiocco a vuoto.
- L'HUD mostra la modalità attiva e le sue munizioni (bolle, cartucce, benzina).
- Ogni modalità ha un suono proprio (schiocco, doppio boato, ruggito del gas) e un'animazione d'inattività (le canne che sbuffano, la fiammella pilota).

### SYS-CLAW-02 — Potenziamenti [NUOVO DESIGN]

Si installano ai banchi di lavoro con **frammenti di guscio** e **moduli di risonanza**, e si vincono anche nelle sfide a tempo.

| Nodo | Effetto | Dove |
|---|---|---|
| C-01 Carica rapida | Meno attesa tra i colpi (tutte le modalità) | Bella Farnia / sfida «Le birre» |
| C-02 Guscio capiente | Più munizioni trasportabili | Bella Farnia |
| C-03 Colpo caricato | Le bolle caricate rompono barriere segnalate | Colle Piuccio |
| C-04 Onda d'urto | Schiocco ad area che respinge | Colle Piuccio |
| C-05 Canne lunghe | La doppietta ha una rosa più stretta e una portata maggiore | Interludio II |
| C-06 Fiamma azzurra | Il lanciafiamme consuma meno e brucia più a lungo | Sabaudia |

**Regola artistica:** ogni potenziamento cambia un dettaglio visibile della chela (guscio, vene, luce).

**Bilanciamento iniziale [FATTO, da tarare]:**
- salute 100 e 15 bolle all'inizio;
- una cella vale +5 bolle (+3 se lasciata da uno zombie), fino a 60;
- il kit vale +40, il finocchietto +20.

## 12. Magia delle carte [NUOVO DESIGN]

### SYS-MAGIC-01 — La forza del mazzo [FATTO 23/11]

**Nel gioco (23/11):**
- **Sblocco provvisorio:** entrando a Sabaudia («Nella tasca della giacca, un mazzo di carte»), finché non c'è il Prestigiatore dell'Interludio II.
- **Comandi:** Q lancia il trucco al rilascio, R cambia trucco.
- **HUD:** in basso a sinistra il nome del trucco e la barra blu della concentrazione. Nella mano sinistra un ventaglio di carte.
- **Concentrazione:** si ricarica di 6 al secondo, 12 stando fermi.
- **Costi:** carta scelta 20, spinta 35, presa 55, mazzo che vola 80.
- **Cosa fanno:**
  - **La carta scelta:** una carta fluttua sopra il nemico per 8 s; quel nemico prende +50% di danno e va al 60% della velocità.
  - **Spinta:** cono di 10 m, 18 m/s di spinta più 10 danni, solo sui comuni.
  - **Presa:** 40 danni e lo zombie scagliato travolge chi gli sta vicino all'atterraggio (20).
  - **Il mazzo che vola:** stordisce per 3 s chi sta entro 7 m.
- **Asso di Picche:** nascosto lungo la strada di Sabaudia, sblocca il quarto trucco.
- La magia sbloccata e l'Asso si salvano.
- **Sblocco:** nell'Interludio II, dal Prestigiatore.
- **Chi la usa:** la mano sinistra, quella umana; la destra resta la chela. Questa divisione è la regola visiva.
- **Come funziona:** Aniele fa un vero gioco di prestigio (mescola, fa scegliere una carta all'aria, la fa sparire) e il trucco diventa una **forza telecinetica**, alla maniera di un cavaliere Jedi (è un riferimento di tono, il nome non compare nel gioco).
- **Risorsa:** la **concentrazione**, una barra che si ricarica lentamente e più in fretta stando fermi. Le carte rare trovate nel mondo sbloccano trucchi nuovi.

| Trucco | Effetto | Costo | Note |
|---|---|---|---|
| **La carta scelta** | Segna un nemico, che per 8 s prende +50% di danno ed è più lento | Basso | Funziona anche sui boss: è l'unico trucco che li tocca |
| **Spinta** | Respinge gli zombie in un cono davanti a te (contro muri, nel fuoco, giù dai portici) | Medio | Il primo trucco insegnato |
| **Presa** | Solleva uno zombie o un oggetto (carrello, bidone, auto piccola) e lo scaglia | Alto | Non funziona sui boss |
| **Il mazzo che vola** | Le carte girano intorno ad Aniele e stordiscono il gruppo vicino per 3 s | Molto alto | Sbloccato con l'Asso di Picche nascosto a Sabaudia |

**Bilanciamento:** la magia non sostituisce la chela; serve a **controllare** la folla e a indebolire, non a uccidere da sola. In vista di Lino il trucco "La carta scelta" è la chiave per chi ha poche munizioni.

## 13. Sfide a tempo

### SYS-CHAL-01 — Regole [NUOVO DESIGN, MVP]
- **Come partono:** un Ricordo propone una sfida e tu accetti o rifiuti. Le sfide sono facoltative e la storia va avanti comunque.
- **Durante la sfida:**
  - un timer grande in alto e la freccia dell'obiettivo verso l'oggetto, poi verso il ritorno (la freccia segue le strade e i corridoi, vedi TASK-NAV);
  - l'oggetto da portare (la tiella, le birre, il carrello) occupa la mano sinistra: niente pugni né magia finché non lo consegni;
  - se ti colpiscono non lo perdi, ma una birra può rompersi.
- **Esito:**
  - **in tempo:** premio pieno (potenziamento della chela o +salute massima, la "stamina");
  - **con un margine sopra il 30%:** anche una medaglia d'oro per lo speedrun;
  - **in ritardo:** la consegna vale comunque, con una battuta ("È fredda.") ma senza premio. Si può ritentare al prossimo passaggio nel Superstore, o dal menu **Sfide** dopo aver finito il gioco.
- **Il luogo:** il Superstore va ricostruito da OSM e dalla vista satellitare (capannone, parcheggio, ingresso merci). Gli interni sono procedurali ma credibili:
  - corsie e reparti: ortofrutta, gastronomia con la tiella, frigo bevande, surgelati, casse;
  - dietro: il magazzino con i bancali e la cella frigorifera buia.

| ID | Sfida | Chi | Tempo | Premio |
|---|---|---|---|---|
| CHAL-01 | La tiella | Sora Ida | 3:00 | +10 salute massima |
| CHAL-02 | Le birre | Rocco | 2:30 | C-01 Carica rapida |
| CHAL-03 | Il carrello | Prestigiatore | 2:00 | Si accede alla lezione di magia; con l'oro, +1 carta rara |
| CHAL-04 | La spesa di Lino [proposta] | Un antenato | 1:30 | Prima del capitolo 3, il supermercato svanisce mentre corri: è un'idea di regia, da decidere |

## 14. Crafting e ordigni (solo per finta)

### SYS-CRAFT-01 — Regole [CANONE]
Le ricette sono **astratte**: nessuna dose, miscela o procedura riproducibile nella realtà. Gli oggetti comuni si creano dall'inventario, quelli avanzati ai banchi di lavoro.

| ID | Oggetto | Costo di gioco | Effetto | Limite | Stato |
|---|---|---|---|---|---|
| CR-01 | Benda da campo | 2 scorte mediche | Poca salute | Meno di un kit | Da fare |
| CR-02 | Richiamo sonoro | Componente sonoro + involucro | Attira gli zombie in un punto | Attira anche quelli fuori vista | Da fare |
| CR-03 | Bomba a impulsi | Carica instabile + involucro | Esplosione fantastica ad area | Rara e rumorosa | Da fare |
| CR-04 | Ordigno di risonanza | Nucleo di risonanza + modulo di recupero | Respinge e stordisce | Schema da trovare a Colle Piuccio | Da fare |
| CR-05 | Trappola sonora | Componente sonoro + supporto | Distrae quando gli zombie si avvicinano | Massimo 2 attive | Da fare |
| **CR-06** | **Molotov** | Bottiglia + benzina | Pozza di fuoco per 8 s; chi la attraversa brucia e incendia i vicini | Massimo 3; scotta anche Papyrus | **[FATTO]** |
| CR-07 | Carica da cantiere | Carica instabile + involucro + miccia | Si piazza a terra e dopo 4 s apre le **barricate** | 1–2 per zona, rumorosissima | Da fare |
| CR-08 | Bomba a chiodi | Carica instabile + chiodi | Esplode all'impatto e ferma i corridori | Dopo lo schema del garage | Da fare |

**Farsi strada:** ogni zona ha 2–3 **barricate** (auto incastrate, cancelli di villette, macerie della piazza, carrelli ammassati al Superstore) che chiudono la via più corta. Con una carica da cantiere si apre la scorciatoia; senza, si fa il giro lungo e la freccia lo segue. Molotov e lanciafiamme servono per vicoli, portici e corsie del supermercato.

## 15. Inventario, oggetti, edifici

### SYS-INV-01 — Inventario [NUOVO DESIGN]
- 18 slot e 4 rapidi; la chela non occupa slot.
- Categorie: cura, munizioni (celle, cartucce, benzina), crafting, carte, oggetti delle sfide, chiavi e appunti, collezionabili.
- Gli oggetti di missione e i collezionabili non si possono buttare.

### SYS-EXPLORE-01 / SYS-LOOT-01 — Edifici e bottino
- **Interazione [FATTO]:** E apre porte, perquisisce mobili e legge appunti; una porta chiusa si apre con una chiave trovata in un'altra casa della stessa zona.
- **Persistenza [FATTO]:** un mobile perquisito resta vuoto e un oggetto raccolto non torna.
- **Bottino:** in posti logici (medicine negli armadietti, cartucce nei poderi, benzina nei garage e vicino alle auto). Il bottino principale è garantito; quello facoltativo in parte varia.
- **Oggetti distruggibili [NUOVO DESIGN]:** vasi, bottiglie, vetrine. Servono per l'easter egg e per il rumore.

### Oggetti

| ID | Nome | Uso | Stato |
|---|---|---|---|
| ITM-01 | Cella radioattiva | Munizioni della chela a bolle | [FATTO] |
| ITM-02 | Kit di pronto soccorso | +40 salute | [FATTO] |
| ITM-03 | Finocchietto selvatico | +20 salute | [FATTO] |
| ITM-04 | Frammento di guscio | Potenziamenti | Da fare |
| ITM-05 | Modulo di risonanza | Potenziamenti rari | Da fare |
| ITM-06…09 | Involucro, carica instabile, componente sonoro, scorte mediche | Crafting | Da fare |
| ITM-10 | Chiavi, appunti, schemi | Percorsi e storia | [FATTO] chiavi e appunti |
| ITM-11 | Bottiglia vuota | Molotov | [FATTO] |
| ITM-12 | Benzina | Molotov e lanciafiamme | [FATTO] |
| ITM-13 | Cartucce d'argento | Doppietta | [FATTO] |
| ITM-14 | Bottiglia di Peroni | Arma della sinistra (rotta) | Da fare |
| ITM-15 | Carte rare (Asso di Picche…) | Trucchi di magia nuovi | [FATTO] Asso di Picche |
| ITM-16 | Frammento di sigillo | 3 frammenti sbloccano la modalità successiva | Da fare |
| ITM-17 | Tiella, birre Peroni, carrello | Oggetti delle sfide | Da fare |
| ITM-18 | Diadema della badessa di Uruk | Collezionabile segreto | Da fare |

## 16. Nemici e intelligenza artificiale

### ENM-01/02 — Zombie comuni [FATTO]
- **Contadino:** lento, con scatti improvvisi.
- **Annegato:** lento e resistente.
- **Corridore:** veloce e fragile.
- **Strisciante:** basso, sbuca da sotto i tavoli.
- **Gonfio:** scoppia e ferisce chi è vicino, zombie compresi.

Tutti mordono a distanza ravvicinata e la radio gracchia quando sono vicini. In più ci sono le élite (vedi ENM-ELITE) e i boss (cap. 5).

### SYS-AI-01 — Comportamento
- **Oggi [FATTO]:** gli zombie sono fermi, inseguono quando ti vedono, attaccano e scivolano lungo gli ostacoli. Quelli lontani e fermi "dormono".
- **Da fare:**
  - un ciclo vaga → sospetta → indaga → insegue → perde traccia;
  - il rumore conta: schiocchi, doppietta, vetri, carrello, molotov;
  - una navmesh per inseguire anche dentro le case;
  - un budget per l'orda;
  - nessuno spawn in faccia senza avviso.

## 17. Atmosfera e luoghi veri

### SYS-ATM-01 — Direzione artistica [CANONE]
- Alba grigia, nebbia, torcia, strade bianche, eucalipti.
- Il lago verde irreale; il Circeo all'orizzonte anche da punti dove non si vedrebbe (è un errore voluto del sogno).
- Grilli, schiocchi organici, passi nel brecciolino, gemiti, radio.
- **Superstore:** neon che ronzano, musica di sottofondo rallentata, annunci all'altoparlante distorti, il bip delle casse vuote.

### SYS-ATM-03 — Fedeltà dei luoghi: confronto con il satellite (23/11) [NUOVO DESIGN]

**Verdetto:** strade e piante delle case sono giuste (vengono da OSM); tutto il resto oggi è generico, cioè case a scatola su un prato uniforme di erba alta.

| Luogo | Com'è davvero | Nel gioco oggi |
|---|---|---|
| Bella Farnia | Villette fitte a tetti rossi in lotti chiusi da recinzione, siepe e cancello; piscine; il residence a schiera "Isola di Circe"; Via Litoranea con gli eucalipti; il canale Diversivo Nocchia; serre e campi a strisce a est; il lago di Paola a sud-ovest | Case marroni sparse nel prato, senza lotti né recinzioni |
| Colle Piuccio | Vie dello zodiaco ad anello; giardini pieni di alberi; una fascia boscosa lungo il canale a nord; serre, vigneti, padel | Vie giuste, ma niente alberi nei giardini e bordi vuoti |
| Sabaudia, piazza | Città razionalista; travertino e intonaco bianco, tetti piani, portici, piazza lastricata, Torre di circa 46 m, pini domestici | La piazza è **erba alta** (sbagliato), edifici grigi tutti uguali, torre a blocco |
| Conad Superstore | Capannone a tetto piano con pannelli solari; parcheggio a sud; strade e terreni sterrati intorno | Assente: è una zona nuova, fuori dalla mappa attuale di Sabaudia (che copre 420 m intorno alla piazza) |

**Interventi, in ordine di resa:**
1. **Suolo giusto:** pietra e asfalto in piazza e nei parcheggi; erba alta solo nei campi incolti; prato rasato nei giardini.
2. **Lotti delle villette:** recinzioni, siepi e cancelli. Creano il labirinto di giardini e le coperture.
3. **Dettagli dei lotti:** piscine, gazebo, auto nel vialetto, alberi da giardino.
4. **Sabaudia razionalista:** travertino, portici, una Torre vera con la loggia campanaria, i pini sul Corso.
5. **Campagna:** serre in fila, vigne, canneti lungo i canali (che con il fuoco bruciano).
6. **Import OSM più ricco:** recinzioni e siepi (`barrier`), piscine, numero di piani, forma dei tetti; dove OSM tace, regole procedurali tarate sul satellite.

**Stato al 2/12 (Bella Farnia, vertical slice):** fatto il passo 2. Dieci case lungo il tragitto del giocatore hanno muretto con ringhiera, due pilastri con la cassetta della posta, un'anta di cancello aperta e siepi sugli altri lati. Aniele passa dal varco o dalle siepi; gli zombie scavalcano i muretti e i colpi passano fra le sbarre; posizione e forma sono inventate, perché OSM non ha le recinzioni. Strada bianca con ghiaia e pozzanghere, persiane, davanzali e colature sulle facciate. Rimessa, radio, edicola e cassette sono modelli Blender (Asset Factory). Le altre zone aspettano l'approvazione dell'autore.

Recinzioni e siepi vanno disegnate come le erbe e gli alberi, con una sola mesh ripetuta (MultiMesh), senza ombre; i dettagli compaiono solo entro 60 m. Dopo ogni passo si ricontrollano gli FPS con il bot.

## 18. Segreti, collezionabili, speedrun

> "Easter egg fondamentali: i nerd ci vanno pazzi, soprattutto sugli indie. Spingono a rigiocarlo e a speedrunnarlo." (richiesta dell'autore, 23/11)

### EGG-01 — Il diadema della badessa di Uruk [NUOVO DESIGN]
- **Dove:** dentro **un certo vaso**. Proposta: il vaso cinerario sul camino della villa di Mattew, l'unico con un geroglifico graffiato. Si rompe con un pugno o una bolla; tutti gli altri vasi si rompono a vuoto.
- **A che serve:** a niente. Non dà potere né cura e lo si può solo guardare nell'inventario, che lo descrive come "Diadema della badessa di Uruk. Non dovrebbe essere qui."
- **Cosa sblocca:** se lo possiedi alla fine, **dopo i titoli di coda** parte una scena in più.
- **Proposta per la scena [APERTO]:** spiaggia vera, sera. Una figura incappucciata raccoglie il papiro spento accanto ad Aniele che dorme. Gli sfiora la fronte con il diadema e il papiro si riaccende per un attimo. Lei sorride: «Uno».
- **Regola:** il diadema non si trova per caso. Gli indizi sono un appunto ("la badessa nascose la corona dove si tengono i morti di casa") e la radio che pronuncia "Uruk" una sola volta.

### EGG-02 — Altri segreti (proposte) [NUOVO DESIGN]
- **Le dodici tessere dello zodiaco:** una per via a Colle Piuccio. Completate, il cancello del comprensorio si apre su una scorciatoia.
- **I tappi delle Peroni:** dieci, nascosti nelle tre zone. Raccolti tutti, Rocco ti chiama "campione" e la bottiglia rotta diventa dorata, solo estetica.
- **Il dito medio:** se fai il tic davanti a Lino durante il suo ingresso, lui si ferma un secondo e gli cade un moccolo.
- **Mauro:** in un punto preciso della mappa la radio, invece dei disturbi, trasmette la voce di Mauro.
- **Il Circeo impossibile:** in tre punti il promontorio appare dove non dovrebbe; guardarlo con F (la chela da vicino) fa brillare le vene.

### SYS-SPEED-01 — Speedrun e rigiocabilità [NUOVO DESIGN]
- **Timer di gioco:** sempre registrato, già calcolato nel salvataggio come tempo di gioco. Una modalità speedrun lo mostra a schermo con i **tempi parziali** per sigillo e per sfida.
- **Categorie:**
  - **Any%:** finire il gioco;
  - **100%:** tutti i sigilli, tutte le sfide d'oro, tutti i collezionabili, il diadema;
  - **Senza magia;**
  - **Solo bolle.**
- **Scorciatoie volute:** i frammenti di sigillo delle élite sbloccano le modalità prima; le cariche da cantiere aprono le barricate; i filmati si saltano con Spazio.
- **Sfide dal menu:** dopo i titoli le sfide del Superstore si rigiocano con il record personale.
- **New Game+:** si ricomincia con chela e magia sbloccate, più élite e boss più duri.
- **Seme fisso:** il mondo è già generato con un seme fisso per zona, quindi i percorsi sono uguali tra una partita e l'altra (e si possono imparare).

## 19. Interfaccia, salvataggio, accessibilità

- **HUD [FATTO]:**
  - in basso a sinistra **solo la barra della vita**, che si accorcia e diventa verde, gialla o rossa, senza scritte (tolte "STATO", "Bene/Attenzione/Pericolo" e "100/100" il 23/11);
  - in basso a destra le bolle e la riga arancione delle molotov;
  - in alto l'obiettivo con la distanza e la freccia, e la barra del boss con il suo nome.
- **Da aggiungere all'HUD:** l'icona della modalità della chela, la concentrazione della magia, il timer delle sfide.
- **Salvataggio [FATTO]:**
  - automatico ogni 60 s e dopo i boss, più quello manuale dalla pausa;
  - conserva zona, posizione, salute, bolle, molotov e materiali, oggetti presi, mobili perquisiti, chiavi e fase del finale;
  - i Superstore saranno punti di salvataggio sicuri.
- **Salto (SYS-MOVE-01) [FATTO 23/11]:** Spazio fa saltare solo da terra, niente doppio salto, niente salto nei menu; superi ostacoli bassi, non muri.
- **Accessibilità [da fare]:** sottotitoli, tasti rimappabili, dimensione del testo, indicatori visivi della radio, intensità della nebbia.

---

# PARTE III — PRODUZIONE (per sviluppatori e agenti)

## 20. Regole di lavoro

1. **Questo file è la fonte unica.** Prima di cambiare qualcosa nel gioco si legge la sezione interessata; dopo si aggiornano lo stato (cap. 22) e il registro (cap. 25). Le etichette [CANONE] non si cambiano senza l'autore.
2. **Motore e macchina:** Godot 4.7.2, renderer *Compatibility* (gl_compatibility), su un MacBook con Intel Iris Plus. Tutto è **procedurale in GDScript** (mesh, materiali, suoni): non ci sono asset importati tranne `audio/mauro.wav` e i dati OSM. Le dipendenze tra script usano `preload`.
3. **Stile del codice:** modifiche minime, codice semplice; commenti in italiano solo dove serve spiegare il perché.
4. **Prestazioni:** l'obiettivo è circa 30 FPS a qualità Bassa nei combattimenti.
   - niente ombre tranne quelle dei boss;
   - MultiMesh per le cose ripetute;
   - mesh e materiali riusati;
   - gli zombie lontani dormono.
5. **Il Mac va protetto.** Il gioco ha già bloccato due volte il WindowServer con lo schermo spento. Quindi:
   - si prova sempre con `caffeinate -d -i`;
   - partite brevi e pause tra una prova e l'altra;
   - tetto di 60 FPS, e 10 FPS a finestra in secondo piano (30 se gira il bot).
6. **Prove automatiche:** con `--auto=…` il gioco **non scrive mai il salvataggio vero**, che sta in `~/Library/Application Support/Godot/app_userdata/Papyrus/papyrus_salvataggio.json`. I file da buttare vanno nel Cestino, non si cancellano.
7. **Foto mentre il Mac è in uso:** macOS non disegna una finestra coperta, quindi si usa `--ontop` (una finestrella in un angolo, sempre sopra, che non prende la tastiera).
8. **Dati personali:** non mettere nomi o dati dell'autore nelle richieste a servizi esterni (OSM, mappe).

### Avviare il gioco su Mac e Windows [FATTO 23/11]
- **Mac:** doppio clic su `Avvia Papyrus (Mac).command`, nella cartella principale.
- **Windows:** doppio clic su `Avvia Papyrus (Windows).bat`, che lancia `godot/tools/avvia_windows.ps1`.
- **Cosa fanno:** cercano Godot 4.7 o più recente: prima in `.godot-motore/`, poi in `/Applications` (Mac) o nel PATH. Se non lo trovano, scaricano Godot 4.7.2 ufficiale da GitHub una volta sola (circa 170 MB per Mac, 86 MB per Windows) dentro `.godot-motore/` e avviano il gioco.
- **Variabili per le prove:**
  - `PAPYRUS_SCARICA=1` forza il download;
  - `PAPYRUS_MOTORE=cartella` sceglie dove mettere Godot;
  - `PAPYRUS_SOLO_PROVA=1` trova o scarica Godot senza aprire il gioco.
- **Provato:** lo script Mac in tutti e due i casi (Godot già installato e download forzato).
- **Non provato:** lo script Windows, perché su questo Mac non c'è PowerShell. Va provato su un PC Windows copiando tutta la cartella `papyrus`.
- **Più avanti:** per chi non deve vedere il codice servono gli eseguibili esportati (TASK-EXPORT).

### Repository e due PC [FATTO 23/11]
- **Repository:** `github.com/Tummolo/Papyrus`, branch `main`. Le istruzioni passo passo per lavorare su due PC sono nel `README.md` principale.
- **Ciclo di lavoro:**
  1. `Avvia Papyrus …` scarica da solo gli aggiornamenti dell'altro PC (pull) e apre il gioco;
  2. alla fine, a mano: `git add -A`, `git commit -m "…"`, `git push` (gli script `Invia modifiche` sono stati tolti il 24/11).
- **Non viaggiano tra i PC:** `.godot/` (cache di Godot), `.godot-motore/` (Godot scaricato), `prove_risultati/`, salvataggi e impostazioni (nella cartella utente di Godot).
- **Provato:** clone pulito, avvio con lo script (import automatico delle risorse, senza il quale il gioco non parte su un PC nuovo), modifica inviata da una copia e scaricata nell'altra.
- **Regola per gli agenti:** fare commit e push solo quando l'autore lo chiede. Messaggi di commit in italiano.

### Prove automatiche con esito [FATTO 23/11]
- **Schermo intero:** è il modo predefinito, così si prova il gioco come lo vede il giocatore. `MODO=finestra` usa invece la finestrella 960×540 sempre in primo piano.
- **Come si lanciano:** `godot/tools/prova_tutto.sh` le lancia tutte, una per processo, con caffeinate, una pausa tra una prova e l'altra e un tempo massimo; `godot/tools/prova_tutto.sh morte pausa` lancia solo quelle indicate.
- **Risultati:** in `prove_risultati/<data-ora>/`, con un log per prova, le foto e `riepilogo.txt`. Una prova con errori di script nel log è FALLITA anche se i controlli passano.
- **Il codice:** le prove sono in `godot/scripts/suite.gd` (`--auto=suite --test=NOME`). Usano gli input veri del giocatore (tasti, clic) e controllano lo stato del gioco.

| Prova | Cosa controlla |
|---|---|
| `avvio` | Splash, voce di Mauro caricata, un tasto salta lo splash, si arriva al menu |
| `prologo` | Spiaggia con la chela, colpo al relitto, frattura verso il campo, camminata fino al lago, spaventi, filmato (la chela torna mano, la voce), si gioca a Bella Farnia |
| `magia` | Niente magia a Colle Piuccio; a Sabaudia il mazzo; carta scelta (+50%, anche sul boss), spinta, presa, concentrazione che cala e si ricarica, Asso di Picche e mazzo che vola, salvataggio |
| `zona_<zona>` (3) | Zombie, oggetti, interni, obiettivo, freccia sulle strade; E su porta, mobile e appunto; porta della villa chiusa, chiave nel mobile, porta aperta |
| `boss_<zona>` (3) | Il bot (senza tasti a caso) combatte il boss: barra e nome, vittoria, sopravvivenza, uscita verso la zona dopo o fine del gioco |
| `molotov` | Raccolta di bottiglia e benzina, C crea, G lancia, fuoco, lo zombie brucia |
| `salvataggio` | Salva, menu, Continua: zona, salute, bolle, molotov, posizione, porta aperta; il salvataggio vero non viene toccato |
| `morte` | SEI MORTO, voce di Mauro, Ricomincia la zona |
| `pausa` | Esc con mappa, riprendi, T torcia, sparo, pugno |
| `chela` | Forme bloccate all'inizio; battuto Maze la doppietta (cartucce, danno, ricarica); poi il lanciafiamme (benzina, fuoco); rotella e tasti; le forme restano dopo il caricamento |
| `salto` | Spazio fa saltare, niente doppio salto, si ricade |
| `uscita` | Uscita chiusa con il boss vivo, aperta dopo: Bella Farnia → Colle Piuccio → Sabaudia |
| `finale` | Orda alla Torre, boss della Torre, schermata finale |
| `qualita` | FPS medi e minimi a Sabaudia in Bassa, Media e Alta |
| `libero_<zona>` (3) | 90 s di gioco libero col bot "scimmia" (tasti a caso compresi): nessun errore |

- **Salvataggio nelle prove:** con `--auto` il gioco usa `user://prova_salvataggio.json`, che viene cancellato all'inizio di ogni prova. Il salvataggio vero non si tocca mai.

### Comandi utili
```bash
cd ~/Desktop/papyrus/godot
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --check-only --script res://scripts/main.gd
caffeinate -d -i /Applications/Godot.app/Contents/MacOS/Godot --path . --resolution 1280x720 -- --auto=monkey --zone=colle_piuccio --q=0 --time=180 --dir=/percorso/foto
```
- **Opzioni del bot** (`--auto=monkey`):
  - `--zone=bella_farnia|colle_piuccio|sabaudia`: zona di partenza;
  - `--boss` (con `--far` parte a 15 m dal boss);
  - `--molo`: parte con 3 molotov e accende un fuoco di prova;
  - `--q=0..2`: qualità grafica;
  - `--time=S` e `--dir=CARTELLA`: durata e cartella delle foto;
  - `--ontop`: la finestrella sempre sopra;
  - con `--auto=splash`, `--shot=FILE.png` e `--wait=S` fotografa lo splash dopo S secondi;
  - `--nopath`: senza incontri sul percorso.
- **Altre modalità** `--auto=`: intro, cut, play, zombie, inside, map, boss, dead. Con `--shot=FILE.png` scattano una foto singola.

## 21. Mappa del codice (`godot/`)

| File | Righe | Cosa contiene |
|---|---|---|
| `scripts/main.gd` | ~2300 | Ciclo di gioco e fasi (menu, prologo, filmato, gioco, pausa, lettura, morte, vittoria); zone e spawn; zombie e boss (IA, `_boss_special`); combattimento (`fire`, `punch`, `_damage`, `_kill`, `_hurt`); oggetti (`_make_pickup`); interazione (`_interact`); obiettivo e freccia sulle strade (`_objective`); molotov e fuoco (`craft_molotov`, `throw_molotov`, `_ignite`, `_update_molotov`); salvataggi (`_snapshot`, `save_game`); argomenti di prova (`_handle_args`, `_test_boss`) |
| `scripts/world.gd` | ~1000 | Mondo da OSM: suolo, edifici e tetti, Torre Civica, acqua, alberi, erba, auto, cartelli; grafo delle strade e `route()` (A*); `near_building`, `road_dist` |
| `scripts/interiors.gd` | ~390 | Case e ville visitabili: stanze, porte, mobili con il bottino, appunti, chiave della villa |
| `scripts/creatures.gd` | ~450 | Modelli e animazioni di zombie e boss (`TYPES`: hp, velocità, nomi dei boss) |
| `scripts/viewmodel.gd` | ~420 | Le mani in prima persona: chela, sinistra, animazioni (sparo, pugno, ispezione, tic) |
| `scripts/ui.gd` | ~415 | HUD (barra della vita, bolle, molotov, obiettivo, boss), menu, appunti, mappa, comandi |
| `scripts/sfx.gd` | ~310 | Tutti i suoni sintetizzati (spari, colpi, zombie, fuoco, musica di suspense, vento) |
| `scripts/splash.gd` | ~200 | Lo splash d'avvio stile trailer (shader dell'alba sul Circeo, didascalie `CARDS`) |
| `scripts/suite.gd` | ~480 | Le prove automatiche con esito (una funzione `t_…` per prova) |
| `tools/prova_tutto.sh` | | Lancia le prove e scrive il riepilogo |
| `tools/blender/*.py` | | Modelli generati con Blender senza interfaccia: `chela.py`, `chela_extra.py`, `mano.py` e `mostri.py` (questi due con l'estensione MPFB). Risultati in `assets/`; `anteprima.py` fa un render di prova. Licenze (MPFB e vestiti, tutto CC0) in `assets/ATTRIBUTION.txt` |
| `scripts/bot.gd` | ~440 | Il bot di prova: gioca, fotografa, registra FPS ed eventi |
| `scripts/gen.gd`, `shaders.gd`, `atmosphere.gd` | | Materiali e texture procedurali, shader (acqua, post-effetti), nebbia e luce |
| `tools/osm_import.mjs` | ~230 | Scarica e converte i dati OSM in `data/<zona>.json` e nell'immagine del suolo |
| `data/*.json` | | Edifici, strade, acque, alberi, punti d'interesse per zona (centro e mezzo lato in metri) |

**Convenzioni sugli indici degli oggetti:**

| Indici | Che cosa sono | Salvati come presi? |
|---|---|---|
| sotto 100 | Oggetti del mondo (`ITEM_KINDS`) | Sì |
| 100–999 | Lasciati da zombie o boss | No |
| 1000+ | Oggetti lungo i percorsi | Sì |
| 1100–1103 | Scorta prima del boss | Sì |

## 22. Stato di sviluppo (23/11/2026)

Legenda: ✅ fatto e provato · 🟡 parziale o da adattare · ❌ da fare.

| Area | Stato | Note |
|---|---|---|
| Prologo 1.2: spiaggia del falso risveglio con la chela, relitto, frattura verso il campo, spaventi, lago come falsa origine con la voce | ✅ | 23/11; manca la scena del ritrovamento *reale* (NAR-01): oggi la racconta lo splash |
| Tre zone da OSM, nebbia, torcia, radio | ✅ | Fedeltà dei luoghi da migliorare (SYS-ATM-03) |
| Zombie comuni (5 tipi), colpi alla testa | ✅ | IA semplice, senza navmesh |
| Boss Maze, Mattew, Lino: nomi, barra, mosse nuove, modello di Mattew | ✅ | 23/11; da fare la fase 2 di Maze (rotoballe) e i portici che svaniscono con Lino |
| Interazione E, porte, mobili, appunti, chiavi, case e ville | ✅ | |
| Audio di Mauro all'avvio e alla morte, SEI MORTO | ✅ | |
| Mappa nella pausa | ✅ | |
| Freccia dell'obiettivo lungo le strade | ✅ | 23/11; va dritta solo se l'obiettivo è entro 60 m e in vista; dentro le case la distanza può saltare |
| Incontri sul percorso, scorta prima del boss | ✅ | |
| Molotov (C crea, G lancia), fuoco, zombie che bruciano | ✅ | 23/11; l'erba non prende fuoco |
| HUD: solo la barra della vita | ✅ | 23/11 |
| Splash d'avvio stile trailer | ✅ | 23/11, NAR-00b |
| Script di avvio Mac e Windows (scaricano Godot se manca) | 🟡 | 23/11: Mac provato, Windows da provare su un PC |
| Bagliore più forte a qualità Alta | ✅ | 23/11: intensità 0,45 / 0,55 / 0,85 per Bassa / Media / Alta |
| Salvataggi, qualità grafica, tetto FPS | ✅ | |
| Bot di prova | ✅ | Senza tasti a caso (`monkey = false`) nelle prove dei boss |
| Prove automatiche con esito (18 prove) | ✅ | 23/11, `tools/prova_tutto.sh` |
| Repository GitHub e script per due PC | ✅ | 23/11; script Windows da provare |
| Tre modalità della chela (rotella, 1/2/3) | ✅ | 23/11, SYS-CLAW-03 |
| Élite e frammenti di sigillo | ❌ | ENM-ELITE |
| Magia delle carte: 4 trucchi, concentrazione, Asso di Picche | ✅ | 23/11; sblocco provvisorio a Sabaudia finché non c'è il Superstore |
| Conad Superstore e sfide a tempo | ❌ | INT-01, INT-02, SYS-CHAL-01 |
| Easter egg, vasi distruggibili, modalità speedrun | ❌ | EGG-01, SYS-SPEED-01 |
| Salto con Spazio | ✅ | 23/11 |
| Risoluzione 3D limitata a schermo intero | ✅ | 23/11: 1280 / 1600 / 1920 px a Bassa / Media / Alta, l'HUD resta nitido |
| Inventario a slot, banchi di lavoro, altri ordigni | ❌ | SYS-INV-01, SYS-CRAFT-01 |
| IA a rumore e navmesh | ❌ | SYS-AI-01 |
| Sottotitoli e tasti rimappabili | ❌ | |

## 23. Cosa manca al gioco (analisi del 23/11)

> È una fotografia onesta: il prototipo è giocabile dall'inizio alla fine, ma molti sistemi della Parte II esistono solo sulla carta.

### Logiche di gioco
- **Missioni:** l'obiettivo è una frase calcolata dalla fase di gioco. Mancano un sistema di missioni con passi, condizioni e ricompense, i sigilli e la liberazione degli antenati, e il diario (TASK-DIARY).
- **Personaggi e dialoghi:** non c'è nessuno con cui parlare. Per i Ricordi del Superstore e il Prestigiatore servono dialoghi brevi con sottotitoli e accetta/rifiuta.
- **Filmati:** c'è un solo filmato scritto a mano (il lago). Serve un piccolo sistema di sequenze (camera, testo, suono, attese) per il prologo 1.2, i sigilli, l'epilogo e la scena dopo i titoli.
- **Progressione:** nulla si sblocca oggi (modalità della chela, magia, potenziamenti). Serve un registro degli sblocchi salvato con la partita.
- **Morte:** si riprende dall'ultimo salvataggio automatico. Mancano i checkpoint prima del boss e prima dell'orda, e una scelta di difficoltà.

### Combattimento e dinamiche
- **Armi:** ci sono solo bolle, pugno e molotov. Mancano doppietta, lanciafiamme, bottiglia rotta, spinta e schivata, salto, e una resistenza per la corsa (oggi si corre all'infinito).
- **Zombie:** non sentono i rumori, non usano le porte per inseguirti dentro casa (manca la navmesh), non c'è un regista che dosi orde ed eventi. Non reagiscono ai colpi sulle gambe e non si possono smembrare.
- **Ambiente:** niente oggetti distruggibili (vasi, vetri, barricate); il fuoco non si propaga su erba e canneti.

### Inventario ed economia
- **Niente inventario:** le risorse sono solo contatori (bolle, molotov, bottiglie, benzina, chiavi). Mancano zaino a slot, slot rapidi, esame degli oggetti e documenti.
- **Crafting:** solo la molotov, con C. Mancano banchi di lavoro, ricette da scoprire e gli altri ordigni.
- **Munizioni:** non bilanciate. Il bot finisce le bolle in un minuto; da tarare con un giocatore vero.

### Mondo e contenuti
- **Luoghi:** la fedeltà al satellite è bassa (SYS-ATM-03). Gli interni sono ripetitivi: case a un piano con due stanze, niente scale né piani superiori. Il Conad Superstore e la spiaggia del prologo ci sono (23/11). Il Bosco del Circeo ha la sua missione (LVL-B), e ogni mappa ha luoghi secondari da scoprire (SYS-EXPLORE-01). Le mappe restano zone chiuse in sequenza, non un open world.
- **Testi:** pochi appunti, e scritti sulla storia vecchia.
- **Audio:** niente doppiaggio, poca musica (suspense e boss), niente suoni d'ambiente diversi per luogo.

### Interfaccia e opzioni
- **Impostazioni:** c'è solo la qualità. Mancano volume (musica, effetti, voce), sensibilità del mouse, asse Y invertito, campo visivo, schermo intero, tasti rimappabili, sottotitoli.
- **Comandi:** niente gamepad.
- **HUD:** ci sono il nome della forma della chela con le sue munizioni, la barra della magia e il timer delle sfide (23–24/11). Manca un'icona disegnata per ogni forma.
- **Salvataggi:** un solo slot.

### Strumenti per lo sviluppo
- **Controllo di versione:** ~~non c'era~~ fatto il 23/11 (repository GitHub). Dal 24/11 si invia a mano con `git push`; resta solo lo script di avvio, che fa `git pull`.
- **Menu di debug in gioco** (oggi ci sono solo le opzioni da riga di comando): teletrasporto tra zone, dare oggetti, invulnerabilità, far comparire i boss, mostrare gli FPS per zona.
- **Prove automatiche con esito:** ~~mancavano~~ fatte il 23/11, oggi 26 prove (`tools/prova_tutto.sh`). Vanno estese man mano che arrivano sistemi nuovi (chela, magia, sfide).
- **Piazzamento dei contenuti:** oggi tutto (oggetti, eventi, élite) è nel codice. Un file di dati per zona permetterebbe allo sceneggiatore di spostare appunti e oggetti senza programmare.
- **Import OSM:** lo script va reso parametrico per le zone nuove (Superstore, spiaggia del Circeo).
- **Esportazione:** per la beta si usano i due script di avvio, non gli eseguibili (decisione dell'autore, 24/11).

## 24. Backlog con criteri di verifica

| Priorità | ID | Lavoro | Fatto quando… |
|---|---|---|---|
| ✅ | TASK-GIT | Fatto il 23/11: repository, `.gitignore`, `.gitattributes`, Avvia (con pull) e Invia | Clone, avvio, invio e scaricamento provati |
| P0 | TASK-WIN | Provare `Avvia Papyrus (Windows).bat` su un PC Windows | Su un PC senza Godot scarica, avvia e mostra lo splash |
| ✅ | TASK-BOSS (fatto 23/11, restano le fasi 2) | Rinominare i boss: Maze il Soverchiatore, Mattew l'Immondo, Lino il Divoratore di Mondi (nomi in `creatures.gd`, testi in `main.gd`); rifare il modello di Mattew; aggiungere le fasi 2 | La barra e il titolo d'ingresso mostrano i nomi nuovi; nessun testo cita più i vecchi nomi, salvo scelta contraria dello sceneggiatore |
| ✅ | TASK-CLAW (fatto 23/11) | Tre modalità della chela: rotella e 1/2/3, sblocco dopo Maze e Mattew, munizioni (cartucce, benzina), aspetto diverso in `viewmodel.gd`, suoni | Il bot cambia modalità e uccide con tutte e tre; le modalità sbloccate restano dopo il caricamento |
| ✅ | TASK-NAR | Fatto il 23/11: falso risveglio, frattura, filmato rimontato. Resta da fare il ritrovamento reale giocabile (pescatore, cilindro, svenimento) | Prova `prologo` |
| ✅ | TASK-MOVE | Salto con Spazio (fatto 23/11) | Prova `salto` |
| P1 | TASK-CONAD | Zona "conad_superstore" da OSM (centro 41.30005, 13.04022, mezzo lato di circa 250 m), interno procedurale del supermercato, Ricordi, sfide CHAL-01…03 con timer e premi | Le tre sfide si completano in tempo e fuori tempo; i premi si salvano |
| ✅ | TASK-MAGIC | Fatto il 23/11 | Prova `magia` |
| P1 | TASK-ELITE | Tre élite e frammenti di sigillo | Tre frammenti sbloccano la modalità prima del boss |
| 🟡 | TASK-PLACE (piazza e torre fatte il 23/11; lotti di Bella Farnia fatti il 2/12; restano le altre zone) | Fedeltà dei luoghi, passi 1–2 (suolo, lotti con recinzioni) | Foto di confronto con il satellite; FPS medi al massimo -3 |
| P1 | TASK-EGG | Vasi distruggibili, diadema, scena dopo i titoli, modalità speedrun con i tempi parziali | Con il diadema la scena parte dopo i titoli; senza, no |
| P1 | TASK-DIARY | Diario nella pausa diviso in «Fatti», «Visioni», «Antenati», con gli obiettivi dei sigilli; ogni sigillo spezzato aggiorna il diario | La cronologia del cap. 6 si ricostruisce leggendo il diario |
| P2 | TASK-CIRCEO | Profilo del Circeo, dune e acqua costiera come motivi ricorrenti nei tre capitoli; finale sul vero arenile, diverso a vista dal falso risveglio | Il promontorio si vede da tutte e tre le zone; i due risvegli non si confondono |
| P1 | TASK-OPTIONS | Menu impostazioni: volumi, sensibilità, asse Y, campo visivo, schermo intero | I valori restano dopo il riavvio |
| P1 | TASK-DEBUG | Menu di debug (tasto F1, solo nelle prove): zone, oggetti, invulnerabilità, boss | Da F1 si arriva da Lino in meno di 10 s |
| P2 | TASK-EXPORT | Eseguibili per Mac e Windows (modelli di esportazione, icona) | Si avviano senza Godot installato |
| P2 | TASK-NAV | Navmesh per gli zombie e distanza della freccia stabile dentro le case | Uno zombie entra in casa dalla porta; la distanza non salta |
| P2 | TASK-FIRE | Il fuoco incendia erba secca e canneti | Una molotov sull'erba si allarga in modo controllato, senza crolli di FPS |
| P2 | TASK-INV | Inventario a slot, banchi di lavoro, CR-01…05, 07, 08 | Il crafting non duplica materiali tra salvataggio e caricamento |

## 25. Registro dei playtest (bot `--auto=monkey`)

- **22/11, prestazioni:** circa 57 FPS a qualità Bassa e 52 a Media; cali brevi al caricamento. Due blocchi del WindowServer a schermo spento, risolti con il tetto agli FPS e il rallentamento in secondo piano.
- **22/11, prologo:** era lungo e vuoto, poi sono stati aggiunti i tre momenti di tensione. Gli appunti hanno titoli più piccoli e non si ripropongono.
- **22/11, mappa di Sabaudia:** un edificio OSM non valido mandava in errore il disegno; ora viene saltato.
- **22/11, boss:** prima morivano in 15–18 s senza colpire. Ora prendono il 60% del danno:
  - Bufalaro (futuro Maze): più veloce, carica ogni 4–6 s a 10 m/s; battuto in circa 24 s con il giocatore a 40/100;
  - Signora (futuro Mattew): battuta in circa 27 s, giocatore a 28/100;
  - Campanaro (futuro Lino): 800 HP, rintocco da 14 danni entro 9 m; battuto in circa 27 s, giocatore a 44/100.
- **22/11, Campanaro rifatto:** campana al posto della testa, tonaca, gobba con moccoli, cuore di brace, battacchio, catena.
- **22/11, percorsi:** troppo lunghi e vuoti; aggiunti gruppetti di 2–3 zombie ogni circa 55 m e la scorta prima del boss. Gli zombie lontani dormono e solo i boss fanno ombra.
- **22/11, partita intera:** il bot arriva al Bufalaro dopo circa 7,5 min con 5 bolle e muore; la morte e la ripresa funzionano.
  - Corretti: la raccolta degli oggetti (contava l'altezza); le celle del percorso che tornavano dopo un caricamento; le prove automatiche che scrivevano il salvataggio.
- **23/11, freccia sulle strade:** il bot attraversa Colle Piuccio fino alla villa in circa 200 s (prima restava bloccato per minuti).
  - Corretti anche: gli alberi in mezzo agli incroci; il bot senza bolle che non tirava mai pugni.
- **23/11, molotov:** 3 molotov sul Bufalaro lo portano da 650 a circa 460 HP in 12 s. Il primo fuoco causa un piccolo scatto.
- **23/11, HUD:** resta solo la barra della vita.
- **23/11, splash e script di avvio:** splash fotografato a 10, 23 e 28 s (didascalia, geroglifici accesi, titolo), 60 FPS. Lo script Mac funziona con Godot installato e con il download forzato; quello Windows non è provato.
- **23/11, repository GitHub:** clone pulito, avvio con lo script (import automatico delle risorse), modifica, invio e scaricamento sull'altra copia provati con gli script Mac.
- **23/11, prove con esito (18 prove), tutte OK dopo le correzioni:**
  - **Avvio, zone, salvataggio, morte, pausa, uscite, finale, molotov:** tutto funziona con gli input veri. Le chiavi delle ville aprono le porte chiuse in tutte e tre le zone.
  - **Boss giocati dal bot** (60 bolle, partenza a 9 m):
    - Bufalaro/Maze in 43–45 s; il giocatore finisce a 40 in un giro e a 100 nell'altro, quindi la difficoltà varia troppo;
    - Signora/Mattew in circa 34 s, giocatore a 52;
    - Campanaro/Lino in 44–48 s, giocatore a 44.
  - **Qualità a Sabaudia** (Mac in uso, finestrella in primo piano): Bassa 60 FPS, Media 55, Alta 43.
  - **Gioco libero:** 90 s per zona senza errori.
  - **Prologo:** il bot correndo arriva al lago in circa 39 s e gli spaventi scattano tutti.
  - **Corretti nel gioco:** la freccia andava in linea d'aria quando la strada più vicina era "dietro"; ora va dritta solo con l'obiettivo entro 60 m e in vista.
  - **Corretti nelle prove:** la seconda pressione di T troppo ravvicinata; le lambda di GDScript che non aggiornano le variabili locali.
- **23/11, Bufalaro/Maze reso costante:** prima la carica da 30 o colpiva o no, e il giocatore finiva a 40 o a 100. Ora ci sono la carica annunciata da 22 e il colpo a terra da 12. In 5 combattimenti su 5 il bot finisce a 52 di salute, in 39–41 s.
- **23/11, schermo intero e chela:**
  - **Prestazioni:** a schermo intero (2880×1800) il gioco scendeva a 1–7 FPS col fuoco, e i tasti premuti brevemente si perdevano. Ora la risoluzione 3D è limitata: a Sabaudia 30 FPS a Bassa, 21 a Media e 16 ad Alta (Mac in uso).
  - **Fiamme:** comparivano nere nei primi istanti, quelle attaccate al corpo dello zombie sempre. Le cause erano la texture generata in differita e le particelle figlie del corpo. Ora le fiamme stanno nel mondo, hanno la texture pronta e una pre-simulazione di 0,8 s.
  - **Rotella:** la gestisce `_input`, così l'interfaccia non può intercettarla.
  - **Bot a FPS bassi:** correggeva la mira a ogni passo di fisica e oscillava, morendo contro tutti i boss. Ora corregge una volta per fotogramma.
  - **Boss a schermo intero:** Maze in 46 s con il giocatore a 52; Mattew in 48 s a 28 (più duro, per la melma e le mosche); Lino in 55 s a 52.
  - **Serie completa a schermo intero:** 20 prove su 20 OK (i tre boss dopo la correzione del bot).
- **23/11, prologo 1.2 e magia:**
  - **Prove:** `prologo` (spiaggia, relitto, frattura, lago, mano, voce) e `magia` OK.
  - **Serie completa a schermo intero:** 21 prove su 21 OK. Una prova è stata rifatta: si era bloccata su una foto perché macOS non disegna una finestra che non si vede; ora le foto hanno un tempo massimo.
  - **Corretti:**
    - la telecamera disegnava solo fino a 160 m e nascondeva il Circeo sulla spiaggia;
    - lo slancio degli zombie colpiti si esauriva in pochi fotogrammi (la spinta li spostava di 1 m);
    - il danno annullava lo stordimento dei trucchi;
    - la pausa automatica fermava le prove quando la finestra perdeva il fuoco.
  - **Attenzione:** a schermo intero il gioco prende la tastiera. Se usi il Mac mentre girano le prove, un Esc mette il gioco in pausa; per lavorare intanto, usa `MODO=finestra`.
- **23/11, grafica realistica con Blender e MPFB (nessun calo di FPS nelle prove):**
  - **Chela** (`tools/blender/chela.py`): guscio unico con spine curve, denti, punte nere. Le curvature delle dita (0,16 e 0,10) sono calcolate perché le punte non si incrocino mai, con i perni e gli angoli dell'animazione.
  - **Doppietta e lanciafiamme** (`tools/blender/chela_extra.py`): canne arrugginite, fascette, pompa, cartucce; bombola, manometro, tubi, filo avvolto.
  - **Mano sinistra** (`tools/blender/mano.py`, MPFB): mano umana vera con le ossa delle dita; pugno, gesti e tic piegano lo scheletro.
  - **Zombie e boss** (`tools/blender/mostri.py`, MPFB): corpi umani veri divisi in pezzi per giuntura, così l'animazione da codice resta. Pelle livida, vestiti strappati, sangue e sporco dipinti. Maze massiccio, Mattew alto e scarno, Lino con la campana sopra un corpo vero. Gli accessori di prima (forcone, tonaca, campana, melma) restano.
  - **Prove:** qualità, i tre boss, zona e gioco libero tutte OK. Boss battuti dal bot a 64, 52 e 52 di salute.
  - **Texture cotte in Blender (baking), 23/11:**
    - **Chela:** colore con crepe tra le placche e ombre nelle pieghe, più una mappa delle normali, 1024 px per pezzo.
    - **Zombie e boss:** un atlante da 1024 per tipo, con rughe e pori nelle normali e ombre nelle pieghe di corpo e vestiti.
    - **Prestazioni (finestra):** 54 / 52 / 42 FPS a Bassa / Media / Alta, prove OK.
    - **Mano:** non ha ancora texture cotte (è piccola sullo schermo).
  - **Da fare:** vestiti veri (MPFB ha pacchetti CC0 di abiti); volti più mostruosi; inquadratura delle forme 2 e 3 della chela, che oggi mostra poco cartucce e bombola.
- **23/11, carte e bottiglia:**
  - **Z:** il mazzo esce in mano, tenuto tra pollice e polpastrelli. Da fermo la mano giocherella: taglio a una mano ogni 3 secondi, una carta che fa la capriola.
  - **Trucco:** al clic otto carte si staccano, orbitano intorno alla mano sinistra girando su se stesse e rientrano.
  - **V, senza carte:** fendente con la bottiglia di Peroni rotta (vetro ambrato, etichetta, schegge): 32 danni entro 2,3 m, spinta e sangue. Dal 24/11 il movimento è un taglio, non un affondo: carica alta a sinistra col vetro in su, colpo diagonale verso destra in 0,12 s, ritorno.
  - **Prove:** `magia` e `bottiglia` OK.
- **23/11, vestiti veri e volti:**
  - **Vestiti:** pacchetti CC0 di MakeHuman (sistema, camicie, pantaloni, scarpe), installati nella cartella utente di MPFB e non nel repository; vanno riscaricati su un altro PC per rigenerare i modelli.
    - contadino e Maze: tuta da lavoro e stivali;
    - annegato: maglione da pescatore e pantaloni di lana;
    - corridore: maglietta, pantaloni cargo e scarpe;
    - Mattew: maglione bordeaux;
    - ovunque: colore preso dalle texture dei capi, poi sporco e sangue.
  - **Volti:** orbite scure e insanguinate, occhi lattiginosi, bocca aperta e nera, sangue colato dal mento.
  - **Mattew:** tolti tonaca e sfere di melma vecchie; la melma è dipinta sul corpo; restano unghie e mosche.
  - **Altezza:** i corpi MPFB vengono riportati ad altezza umana prima della scala del boss. Prima Mattew era alto 3,7 m e la testa usciva dall'inquadratura.
  - **Prove:** serie completa 22 su 22 OK; 57 / 45 / 43 FPS a Bassa / Media / Alta (finestra).
  - **Ancora da fare:** texture cotte per la mano (oggi ha colori nei vertici e rilievo procedurale).
  - **Licenze, 23/11:** annotate in `godot/assets/ATTRIBUTION.txt`: MPFB 2.0.18 (codice GPL-3, solo in Blender, non nel gioco) produce corpi CC0; i sette capi usati (tuta, stivali, maglione, pantaloni di lana, maglietta, cargo, scarpe) sono CC0. Nei pacchetti c'è un solo capo CC-BY, non usato.
- **23/11, supercarica e suoni:**
  - **Come si carica:** barra azzurra sotto le munizioni, +12% per ogni nemico abbattuto (non quelli uccisi dalla bomba stessa), +34% per ogni conchiglia (sui percorsi, con luce azzurra).
  - **R a barra piena:**
    - parte `audio/scharger.wav`, dal file dell'autore `scharger.m4a`;
    - la sinistra pianta una siringa di liquido azzurro nel polso della chela e spinge lo stantuffo, mentre la chela si accende;
    - a 1,6 s la bomba di cavitazione: onda azzurra, lampo, boato;
    - effetti: tutti i nemici comuni entro 16 m abbattuti, ai boss un terzo della vita.
  - **Suoni propri per forma:** bolle (schiocco liquido), doppietta (boato con coda ed eco, pompa alla ricarica), lanciafiamme (accensione e ruggito continuo finché spari), cambio di forma (scricchiolio di guscio), siringa.
  - **Comandi:** in pausa c'è il pulsante «Comandi», con una spiegazione e l'elenco completo dei tasti. Il cambio trucco passa alla rotella (con le carte in mano).
  - **Prove:** `supercarica` e `comandi` aggiunte, OK.
- **23/11, texture della mano ed effetti:**
  - **Mano:** texture cotte (pieghe delle nocche, pori, unghie, sporco) sulle UV di MPFB.
  - **Effetti nuovi:** vampata, scintille e fumo dalle canne della doppietta; spruzzo d'acqua dove la bolla colpisce; anello di terreno segnato dopo la bomba di cavitazione (svanisce in 20 s).
  - **Mattew reso costante:** la melma rallenta al 70% invece che al 50% e esce un solo strisciante alla volta. Prima il bot moriva una volta su due, ora 4 su 4 a 52 di salute.
  - **Serie completa:** 24 prove, tutte OK dopo la correzione. FPS in finestra 43 / 41 / 35 a Bassa / Media / Alta, misurati mentre sul Mac giravano altri programmi.
- **23/11, Conad Superstore e Bosco del Circeo (prima versione, da rifinire):**
  - **Ordine del viaggio [APERTO, da confermare con lo sceneggiatore]:** Bella Farnia → Conad (Interludio I) → Colle Piuccio → Conad di notte (Interludio II) → **Bosco del Circeo** (livello nuovo) → Sabaudia.
  - **Conad** (`scripts/market.gd`, `scripts/superstore.gd`, dati OSM `conad`):
    - l'edificio più grande della mappa diventa il supermercato: corsie, gastronomia, casse, pesce, magazzino con frigo, neon (di notte metà spenti);
    - i Ricordi sono figure pallide e luminose: Sora Ida (tiella, +10 salute massima), Rocco (birre, la chela spara più in fretta), il Prestigiatore di notte (carrello dal parcheggio, insegna la magia; con l'oro dà l'Asso);
    - cronometro grande a schermo; i risultati si salvano.
  - **Bosco del Circeo** (dati OSM `circeo`, sentieri veri, bosco generato):
    - 1100 tra lecci e pini e 1600 cespugli, luce scura e nebbia verdastra;
    - ululati, rami spezzati e ringhi casuali;
    - bestie con corpi MPFB coperti di pelo: lupo mannaro (veloce, muso e zanne, occhi gialli), daino demoniaco (eretto, cranio con palchi, occhi rossi), sasquatch (enorme, braccia lunghe).
  - **U, urlo del diavolo [rifatto 24/11]:** parte l'urlo registrato dall'autore (`media/originali/urlo.opus`, nel gioco `godot/audio/urlo_demoniaco.wav`). Le braccia si raccolgono al petto e a 0,3 s spingono in avanti, mano sinistra aperta e chela tesa: in quel momento parte l'onda. Bestie e morti entro 14 m perdono 20–65 di vita (di più da vicino) e volano via in parabola (7–16 m/s, si fermano contro i muri), poi restano a terra intontiti 1,2 s. I boss non volano e non perdono vita, ma per 8 s sono **indeboliti**: più lenti (55%), colpiscono più piano (60%) e prendono il 40% di danni in più. Ricarica di 12 s. Prova: `t_urlo`.
  - **Provato:** le tre zone si caricano e il passaggio tra le zone funziona. **Non provato:** le sfide giocate dal bot, il bilanciamento delle bestie, la serie completa.
- **Da fare (richiesta del 23/11):** zombie intermedi e frammenti di sigillo; piazza lastricata e lotti con siepi; diario e diadema; inventario e salvataggi su più slot.
- **23/11, media, filmato del lago, cinematica d'apertura:**
  - **Cartelle dei media:**
    - `media/originali/`: i file dell'autore (Mauro, scharger, forest1, forest2);
    - `godot/audio/voci/` e `godot/audio/ambiente/`: le versioni WAV usate dal gioco.
  - **Bosco del Circeo:** `forest1` parte 5 s dopo l'arrivo, poi `forest1` e `forest2` si alternano a caso ogni 12–28 s, sopra i rumori sintetici.
  - **Filmato del lago:** su richiesta dell'autore Aniele non perde mai la chela (prima per un istante tornava mano). Il gambero lo colpisce, lui gli stacca la testa con la chela, e la chela del gambero si scioglie nella luce verde rafforzando la sua. **[CANONE aggiornato]**
  - **Cinematica d'apertura** (`scripts/cinematic.gd`): trailer di circa 30 s sulle mappe vere.
    - Scene: Sabaudia dall'alto intorno alla Torre, volo su Bella Farnia verso il lago, tetti di Colle Piuccio, sentiero nel Bosco del Circeo, Conad di notte.
    - Ogni scena ha titolo, didascalia, musica di suspense, gemiti, urla, ululati, radio e campana; dissolvenze in nero tra una scena e l'altra.
    - Poi la spiaggia col papiro e il titolo; un tasto salta tutto e porta al menu.
- **23/11, suoni d'ambiente dell'autore:** i 5 audio WhatsApp sono diventati `animal1`–`animal5` (in `media/originali/` e `godot/audio/ambiente/`). Il gioco carica da solo ogni `.wav` della cartella `audio/ambiente`, quindi basta aggiungerne. Partono a caso in tutti i livelli: ogni 25–55 s e più lontani fuori dal bosco, ogni 12–28 s al Circeo, dove `forest1` resta il primo dopo 5 s.
- **Fonti dei luoghi:** la geometria (piante degli edifici, strade, Torre Civica di 46 m, Municipio, Palazzo delle Poste, piazze pedonali) viene da OpenStreetMap. Google Maps (vista satellitare) è servito solo come riferimento visivo (cap. 17), perché i suoi termini non permettono di estrarne i dati. La torre oggi ha la pianta e l'altezza giuste ma la forma è semplice, e la piazza è ancora a prato: vedi i lavori in coda.
- **23/11, Piazza del Comune e Torre Civica fedeli al satellite:**
  - **Piazza:** lastricata in lastre di travertino da 1,4 m con le fughe, senza erba, nel raggio della Piazza del Comune intorno alla Torre. È un tipo di suolo nuovo nello shader del terreno.
  - **Torre Civica:**
    - pianta e altezza (46 m) da OSM;
    - in cima la loggia campanaria aperta: cornice, quattro pilastri, architrave, copertura, parapetto, la campana di bronzo su una trave;
    - un orologio su ogni lato, con le lancette ferme all'ora del bagliore.
  - **Edifici entro 120 m:** in travertino chiaro. Quelli entro 130 m hanno portici a colonne (128 colonne, con collisione) sui lati rivolti verso la piazza.
  - **Regressione trovata e corretta:** con le colonne il bot perdeva contro Lino 3 volte su 4.
    - Causa principale: le 128 colonne proiettavano ombre e davanti alla Torre gli FPS scendevano a 5–14. Ora non hanno ombre.
    - Le colonne stanno su un livello di collisione a parte (16): fermano chi cammina, ma non le bolle né la mira.
    - La seconda fase di Lino è più regolare: si cura solo a un rintocco su due, di 40 invece che di 60, e il risucchio fa 6 di danno invece di 10.
  - **Prove:** boss di Sabaudia 3 su 3, con il bot a 40–46 di salute; finale e zona OK.
- **23/11, logo:** il logo dell'autore (`media/originali/logo_papyrus.png`, nel gioco `assets/ui/logo.png`) compare all'avvio (schermata di Godot), alla morte (con «SEI MORTO» per circa 2,5 s prima del menu) e durante i caricamenti (cambio di livello, Continua, Nuova partita, Ricomincia). Prove morte, uscita, salvataggio e avvio OK. Changelog in `CHANGELOG.md`.
- **Non ancora provato dal bot:** una partita intera dall'inizio alla fine; la strada con la chiave fino al boss di Colle Piuccio.

## 26. Archivio del primo prototipo [PROTOTIPO]

> Questi sono i testi di una versione precedente, ancora in parte nel gioco. **Non sono la storia attuale** e vanno sostituiti secondo NAR-01–NAR-05.

1. «Aniele si sveglia in un campo di cocomeri tra Bella Farnia e Colle Piuccio. Ha mal di testa e intorno c'è solo nebbia.»
2. «Aniele scivola nel lago. L'acqua brilla di un verde che non è normale.»
3. «Il gambero pistola schiocca la chela e gli mozza la mano!» — «Ma Aniele non ci sta.» — «Gli mozza la testa.»
4. «Poi stacca la chela gigante e se la innesta al posto della mano.»
5. Titolo: «Dal fango del lago, tra i papiri, Aniele è diventato Papyrus.»

La prima versione web (`chela-mutante.html`, poi `papyrus.html`, rimossa il 23/11) aveva nutrie e zanzaroni mutanti: non è più canone.

**Fonti per i modelli:** MPFB / MakeHuman e vestiti della comunità MakeHuman, tutti CC0 (in `godot/assets/ATTRIBUTION.txt`).

**Fonti per i luoghi:**
- OpenStreetMap (© contributori OSM, in `godot/data/ATTRIBUTION.txt`);
- Google Maps, vista satellitare (solo come riferimento visivo);
- https://www.parcocirceo.it/ ;
- https://comune.sabaudia.lt.it/vivere-il-comune/luoghi/parco-nazionale-del-circeo/ .
