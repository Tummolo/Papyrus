# Changelog di Papyrus

Le voci più recenti sono in alto. Il dettaglio tecnico e il registro delle prove sono in `storia.md` (Parte III).

## 2/12/2026 (branch `studio/m0-m2`, non ancora su `main`)
- **Salvataggi e finale:**
  - il salvataggio in memoria non cambia più mentre si gioca: prima, dopo una morte, il Bosco del Circeo poteva restare bloccato con tre fuochi accesi e nessuna alba;
  - battuto Lino, l'epilogo arriva anche se si mette in pausa, si esce o si ricarica; un clic nei primi 2 secondi non lo salta; non si può più morire dopo averlo battuto;
  - una partita nuova non eredita carte, supercarica, sfide o luce di quella prima; gli oggetti presi restano presi dopo un caricamento dal disco;
  - l'uscita carica la zona una volta sola (prima fino a tre).
- **Combattimento:** l'orda e Lino non nascono più dentro gli edifici (prima succedeva a Lino da 16 angoli su 72); niente fiamme orfane nel menu; il lanciafiamme si spegne in pausa e alla morte; le mosche di Mattew non lasciano la torcia spenta.
- **Boss:** Maze ha di nuovo pustole e forcone; Lino occhi di brace, fiammelle, campanello, cuore che pulsa e catena visibile; le armi sono nella mano giusta.
- **Bella Farnia (vertical slice):**
  - lotti di dieci case lungo il tragitto, con muretti, ringhiere, pilastri, cancelli aperti e siepi (gli zombie scavalcano i muretti);
  - rimessa, radio a valvole, edicola votiva, seminatrice e cassette rifatte in Blender; il disegno a carboncino del 1932 si legge;
  - strada bianca con ghiaia e pozzanghere; facciate con persiane, davanzali, crociere e colature; via le scintille bianche sui vetri;
  - passi sul legno al chiuso, riverbero negli interni, grilli che tacciono quando c'è un nemico.
- **Meno lavoro per la scheda video:** a Bella Farnia circa un terzo di triangoli in meno in quasi tutti i punti (al campo da 1,50 a 0,85 milioni). Gli FPS restano uguali entro ±1,5, con tutti gli oggetti nuovi.
- **Strumenti:** studio agentico (`CLAUDE.md`, `.claude/`), Asset Factory, punti di osservazione riproducibili con confronto visivo, prova `regressioni`.

## 25/11/2026
- **Trama: il lago è un falso ricordo.**
  - Aniele ha la chela dal risveglio sulla spiaggia: il filmato non gliene dà più una seconda.
  - Sott'acqua vede un ricordo che non ha mai vissuto: ha due mani, il gambero («Una mano per un papiro») gli porta via la destra, la chela del gambero si innesta sul moncherino.
  - Poi il lago lo risputa sulla riva con la chela che aveva già, «ma adesso ha un'origine».
- **Bestie di Circe rifatte in Blender:** lupo mannaro con muso, zanne e pelo; daino con cranio, palchi e zoccoli; sasquatch con testa da primate e pelliccia folta.
- **Zombie:** capelli veri, costole in uno squarcio, a qualcuno manca un avambraccio. Via le ferite che galleggiavano e gli occhi a faro.
- **Andature proprie** per i boss e le bestie (Maze curvo e pesante, Mattew che ciondola, Lino che fa roteare la catena) e cadute diverse.
- **Armi:** la doppietta si spezza in ricarica e sputa i bossoli; getto del lanciafiamme con nucleo caldo, fumo e luce; riflesso del cannocchiale; schegge della bottiglia.
- **Ricordi riconoscibili:** Sora Ida, Rocco e il Prestigiatore. **Aniele** proietta l'ombra del corpo.
- **I tre boss rifatti in Blender:**
  - Maze: colosso gobbo con maschera di cranio di bufalo, corna vere, criniera, artigli, palo ferrato;
  - Mattew: gonfio, pustole, colature di melma, vestaglia lurida, mosche;
  - Lino: campana di bronzo tornita con verderame, tonaca stracciata aperta sul cuore acceso, catena con la mazza.
- **Nuovi strumenti:** galleria di tutte le creature (`t_galleria`) e anteprima dei mostri in Blender (`anteprima_mostro.py`).

## 24/11/2026
- **Le armi sparano dalle canne:**
  - con doppietta e cecchino la chela non scatta più; la vampata esce dalla bocca delle canne;
  - **suoni satanici:** doppietta con tritono e ringhio, lanciafiamme con risata e sussurro, cecchino con campana stonata.
- **Bottiglia e urlo feriscono davvero:**
  - la bottiglia colpisce ad arco anche i nemici grossi e fa più danno (48);
  - l'urlo toglie 35–85 ai nemici comuni;
  - nuovo segno di colpo sul mirino (✕ bianca, rossa se abbatte).
- **Munizioni da cercare:** 16 scorte sparse per ogni mappa; i morti lasciano munizioni più spesso.
- **Filmato del lago rifatto, circa 55 s invece di 15:**
  - caduta e discesa nel lago verde: raggi di luce, alghe, bolle del respiro, trattore, bicicletta, ossa sul fondo;
  - occhi rossi nel buio e ticchettio;
  - **gambero pistola mutante e demoniaco**, rifatto da capo: placche, spine, pustole, occhi sui peduncoli più tre occhi mutanti, mandibole, antenne che frustano, zampe, coda; animato da pazzo;
  - **dialogo tra gambero e Aniele**, poi la bolla di cavitazione, la decapitazione, la chela assorbita, la voce.
  - Nuova prova `lago`.
- **Più dettagli:**
  - nemici: occhi che brillano, ferite e costole scoperte;
  - Maze: corna di bufalo e anello al naso; Mattew: colature di melma;
  - pali della luce con i fili, siepi a Colle Piuccio, lampioni a Sabaudia, recinzioni, sangue e rifiuti sulle strade, tronchi, rocce e felci nel bosco.
- **Avvio sempre a schermo intero** da `Avvia Papyrus` (Mac e Windows).
- **Indizi del secondo e del terzo sigillo:**
  - **Colle Piuccio:** la lettera dei custodi del 1934 («teme una cosa sola: il fuoco») e lo specchio in cui Aniele ha due mani; quando Mattew cade, i villeggianti spariti tornano come ombre.
  - **Sabaudia:** lo spartito del campanaro («mangia i caduti per guarire») e il basamento senza nome; quando Lino cade, «dalla Torre escono i nomi».
  - Nuova prova `sigilli`.
- **Bella Farnia, gli indizi del primo sigillo:**
  - la rimessa con il cilindro disegnato a carboncino nel 1932;
  - la radio del casale che pronuncia «Uekenbahr» e il nome di Aniele;
  - poi «trova Maze, il guardiano con le corna»; quando cade, le ombre dei primi antenati salgono dal fango e svaniscono.
  - Nuova prova `indizi`.
- **Decisione di sceneggiatura:** Aniele non perde mai la chela nel sogno; la mano torna solo nell'epilogo.
- **Bosco del Circeo, «La notte di Circe»:**
  - si arriva di notte; il fucile del cecchino è nel capanno del guardiaparco, con il suo diario;
  - tre fuochi dei custodi da riaccendere tra i menhir; ogni fuoco richiama le bestie mannare;
  - al terzo sorge l'alba e si apre il sentiero per Sabaudia (premio: supercarica +50% e 5 proiettili).
- **Luoghi da scoprire in ogni mappa:** 9 luoghi fuori dal percorso (edicole, idrovora, meridiana, piscina vuota, furgone, cabina, recinto, pontile). Ognuno ha un appunto che aggiunge un pezzo di storia e una scorta; le scoperte si salvano.
- **Epilogo:** dopo Lino, il vero risveglio sulla spiaggia del Circeo, con la mano umana e «I nomi sono liberi»; poi la schermata «Fine».
- **Continuità della storia verificata:**
  - il menu non dice più che si parte dal campo;
  - il Prestigiatore manda Aniele nel bosco;
  - le ore del giorno seguono la storia (Conad di notte → bosco notte e alba → Sabaudia di mattina).
- Nuove prove `bosco` e `luoghi`; la prova `finale` controlla l'epilogo.
- **Tolti gli script `Invia modifiche`:** si invia con `git add`, `git commit` e `git push`. Resta solo `Avvia Papyrus`, che scarica gli aggiornamenti e apre il gioco.
- **storia.md riallineato:** il Bosco del Circeo è nella tabella dei capitoli, e il backlog non segna più come mancanti Conad, timer e munizioni.
- **Quarta forma della chela: il cecchino** (tasto 4 o rotella). Si impara raccogliendo il fucile del guardiaparco nel Bosco del Circeo (o a Sabaudia, se nel bosco non lo si è preso).
  - Canna lunga con freno di bocca, cannocchiale e bipiede, modellati in Blender (`cecchino.glb`).
  - **Leva a sinistra della chela, riarmata con la mano sinistra**; l'otturatore scorre in una guida d'acciaio fissata alla chela con due fascette.  Leva corta: il pomello sta sul fianco del guscio.
- **Bottigliata (V) rifatta:** non più un affondo ma un fendente. Carica alta a sinistra col vetro rotto in su, colpo diagonale verso destra, poi ritorno.
  - **Otturatore a leva animato a ogni colpo:** si alza, va indietro, sputa il bossolo, torna avanti e giù, con i suoi clac e il tintinnio del bossolo.
  - **Mirino col destro tenuto:** zoom a 18°, mouse più lento, cannocchiale con reticolo.
  - Colpo fino a 160 m: un colpo in testa abbatte un morto, sui boss fa meno.
  - Proiettili: 10 col fucile, scatole da 5 nel bosco e a Sabaudia, massimo 30; si salvano.
  - Nuova prova automatica `cecchino`.
- **Urlo del diavolo (U) rifatto:** parte l'urlo registrato (`urlo.opus`); le braccia spingono in avanti; i nemici comuni perdono vita e volano via; i boss non volano ma per 8 s sono indeboliti (più lenti, colpi più deboli, +40% di danni subiti). Nuova prova `urlo`.
- **Schermata d'avvio centrata:** il logo è in un'immagine 16:9 adattata allo schermo, senza spostarsi sui Mac Retina.

## 23/11/2026

### Presentazione
- **Logo ufficiale** (`media/originali/logo_papyrus.png`): schermata d'avvio, schermata di morte con «SEI MORTO» e schermata di caricamento tra i livelli, a Continua e a Nuova partita.
- **Cinematica d'apertura** stile trailer, circa 30 s: sorvolo di Sabaudia, Bella Farnia, Colle Piuccio, Bosco del Circeo e Conad di notte, con titoli, musica sinistra, urla e ululati. Poi la spiaggia col papiro e il titolo. Un tasto la salta.
- **Splash della spiaggia:** alba sul Circeo, il papiro che si accende, il titolo.
- **Interfaccia proporzionata allo schermo:** a schermo intero le scritte si leggono.
- **Barra della vita** senza scritte; sezione **Comandi** nella pausa (Esc), con la spiegazione e tutti i tasti.

### Storia e livelli
- **Ordine del viaggio:** Bella Farnia → Conad Superstore → Colle Piuccio → Conad di notte → **Bosco del Circeo** → Sabaudia.
- **Prologo:** falso risveglio sulla spiaggia del Circeo con la chela, relitto da distruggere, frattura verso il campo di cocomeri.
- **Filmato del lago:** Aniele non perde mai la chela. Il gambero lo colpisce, lui lo decapita, e la chela del gambero si scioglie nella luce verde rafforzando la sua.
- **Conad Superstore:** supermercato visitabile (corsie, gastronomia, casse, magazzino, neon) con i Ricordi e le sfide a tempo.
  - la tiella per la Sora Ida: +10 salute massima;
  - le Peroni per Rocco: la chela spara più in fretta;
  - il carrello per il Prestigiatore, di notte: insegna la magia, e con l'oro dà l'Asso.
- **Bosco del Circeo:** sentieri veri, lecci, pini e boscaglia, nebbia verdastra; lupi mannari, daini demoniaci e sasquatch.
- **Sabaudia:**
  - Piazza del Comune lastricata in travertino;
  - Torre Civica con loggia campanaria, campana e quattro orologi;
  - portici a colonne sugli edifici della piazza.
- **Freccia dell'obiettivo** che segue le strade.

### Boss
- **Nomi definitivi:** Maze il Soverchiatore, Mattew l'Immondo, Lino il Divoratore di Mondi.
- **Maze:** carica annunciata e colpo a terra.
- **Mattew:** sparisce e riappare alle spalle, lascia pozze di melma da cui escono striscianti, le mosche spengono la torcia, il fuoco lo rende vulnerabile.
- **Lino:** rintocco che ferisce; sotto metà vita risucchia Aniele e divora i morti per curarsi.
- **Difficoltà resa costante** per tutti e tre: il bot li batte sempre con circa 40–60 di salute.

### Armi e abilità
- **Chela a tre forme** (rotella o 1/2/3), che resta sempre una chela:
  - bolle di cavitazione;
  - doppietta "ammazza-lupi-mannari", sbloccata da Maze;
  - lanciafiamme, sbloccato da Mattew.
- **Supercarica (R):** si carica con i nemici abbattuti e con le conchiglie. Aniele si pianta una siringa nella chela, parte l'audio «scharger» e la bomba di cavitazione abbatte tutto intorno e toglie un terzo della vita ai boss.
- **Magia delle carte:** Z per prendere le carte, clic per il trucco, rotella per cambiarlo. I trucchi sono la carta scelta, la spinta, la presa e il mazzo che vola; le carte orbitano intorno alla mano.
- **V, bottiglia di Peroni rotta:** colpo corpo a corpo.
- **U, urlo del diavolo:** stordisce bestie e morti vicini.
- **Molotov:** C per crearla, G per lanciarla; il fuoco si propaga.
- **Salto** con la barra spaziatrice.

### Grafica (Blender + MPFB, senza perdere FPS)
- **Chela, doppietta e lanciafiamme** modellate in Blender con texture cotte (placche, crepe, ruggine). Le dita della chela non si incrociano più.
- **Mano sinistra** realistica da MPFB, con le ossa delle dita e le texture.
- **Zombie, boss e bestie** con corpi umani veri da MPFB, vestiti veri (pacchetti CC0 di MakeHuman), volti mostruosi e texture.
- **Effetti:** fuoco, vampata della doppietta, spruzzo delle bolle, onda della bomba.

### Audio
- Suoni sintetizzati propri per ogni forma della chela, per il bosco, per l'urlo, per la siringa e per la bomba.
- Suoni d'ambiente dell'autore (`forest1-2`, `animal1-5`) a caso in tutti i livelli; nel bosco `forest1` parte 5 s dopo l'arrivo.

### Strumenti
- **Repository GitHub** con `Avvia Papyrus` (scarica gli aggiornamenti, e Godot se manca) e `Invia modifiche`, per Mac e Windows.
- **Prove automatiche:** 24 prove con esito OK/FALLITO, a schermo intero o in finestra (`godot/tools/prova_tutto.sh`); il bot gioca con tastiera e mouse simulati.
- **Script Blender** in `godot/tools/blender/` per rigenerare tutti i modelli.
- **Media** in `media/originali/` (file dell'autore) e `godot/audio/` (versioni per il gioco).

## 22/11/2026
- Playtest automatico, protezioni del Mac, incontri lungo i percorsi, boss ribilanciati, il Campanaro rifatto, barra della vita, salvataggi delle prove separati.

## 21/11/2026
- Prima versione Godot: tre zone reali da OpenStreetMap, zombie, case e ville visitabili, boss, voce di Mauro, mappa nella pausa.
