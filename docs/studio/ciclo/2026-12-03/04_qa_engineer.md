# Ciclo 1 — QA Engineer (3/12/2026) e chiusura di BUG-01

## Serie completa (`prove_risultati/20261203-102128`)
- 35 prove su 38 OK, comprese vetrina, punti_deboli, morso e lotti.
- 3 in tempo scaduto: `regressioni`, `libero_bella_farnia`, `libero_colle_piuccio`.
- Da sole passano 3 volte su 3 (75-77 s, 105-106 s, 104-105 s). La frequenza del tempo scaduto è quindi 1 su 4. Nessun «NO» nei log.
- Durante la serie la macchina era carica: carico medio a 15 minuti 6,57, contro 1,80 nelle ripetizioni. Gli FPS di libero_bella_farnia erano 26,6 di media, contro 44-47.
- Il margine è stretto: libero usa l'81% del tempo massimo.

## Difetti trovati dal QA
1. **La diagnosi dei danni sommava a ogni fotogramma.** La funzione anonima copia le variabili locali, quindi «dal boss 2434» compariva con salute finale 94. Corretto tenendo il valore in un Dictionary.
2. **`_solo` non è davvero solo.** Con meno di 12 morti vivi, Lino ne richiama 2 a ogni rintocco. È la meccanica del gioco (BOSS-03, «richiama zombie»), quindi la variante resta così e lo si dichiara.
3. **La vetrina aveva un solo controllo.** Ora controlla che ogni modello abbia geometria e che la collisione arrivi nel gioco per idrovora, barile e arredi.

## I punti deboli e l'equilibrio di Lino
Con il cuore «a sfera» (0,28·s, quasi tutto il busto, finding 1 del revisore) Lino moriva 9 volte su 9 e il bot finiva con 88-94 di salute. Era il punto debole a renderlo facile, non BUG-01 guarito.

La zona ora è un cilindro di 0,1 attorno al cuore, nel sistema del petto, e un colpo al petto di lato non conta più. Dopo la correzione:

| Prova | Esito | Salute finale | Danni subiti |
|---|---|---|---|
| boss_sabaudia (Lino + 24 morti, come la prova) | 4 su 4 OK | 24, 58, 18, 48 | tutti da Lino: 86, 52, 92, 62; 0 dai morti a contatto |
| boss_sabaudia_solo | 1 su 2 OK | 14 e 0 | dal boss 26 e 16; dai morti richiamati 60 e 66 |

## Conclusione su BUG-01
Il gioco non ha un difetto.
- Nella prova il danno viene dal rintocco di Lino (14 entro 9 m): il bot spara restando dentro quel raggio.
- Con Lino da solo il danno viene dai morti che il rintocco richiama: il bot non se ne occupa.

È un limite della strategia del bot e una scelta di difficoltà del boss, da decidere con l'autore. Il fallimento storico, 3 su 5 col codice vecchio, aveva la stessa forma: Lino abbattuto ma giocatore morto.

**Da fare:** il bot deve uscire dal raggio del rintocco quando Lino lo carica, e pulire i morti richiamati prima di sparare al boss.
