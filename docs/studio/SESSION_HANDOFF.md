# Passaggio di sessione — 2/12/2026

**Branch:** `studio/m0-m2`, commit locali, niente push (serve l'autorizzazione dell'autore). `main` è fermo a `737447c`.

## Dove siamo
- M0 e M1 fatti; M2 (slice di Bella Farnia) fatta nella prima versione, aspetta l'autore.
- Prima di lavorare: `TASK_QUEUE.md`. I numeri sono in `PERFORMANCE_BASELINE.md`.

## Regole scoperte
- `boss_sabaudia` è intermittente da prima (3 fallimenti su 5 anche col codice vecchio): non è un segnale.
- FPS: solo confronto alla pari, vecchio e nuovo alternati nella stessa ora.
- `t_galleria` fotografa i boss anche da dietro.
- Le celle MultiMesh misurano `visibility_range_end` dal proprio centro.
- `fabbrica.py lotto` rigenera tutto quando cambia `props.py`.
- Il hook rtk riscrive grep e ls: `rtk proxy grep`.
