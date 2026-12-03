# Papyrus — istruzioni operative

Survival horror in prima persona, Godot 4.7.2 Compatibility, tutto GDScript. Lingua del progetto: italiano.

1. **Prima di lavorare:** `docs/studio/SESSION_HANDOFF.md`, poi `TASK_QUEUE.md`. Storia e canone: `storia.md` (fonte unica; [CANONE] non si cambia senza l'autore).
2. **Branch:** si lavora su `main`, unico branch (decisione dell'autore, 3/12); `main` resta sempre giocabile: si fa il commit solo dopo le prove. Commit piccoli in italiano. **Niente push, pubblicazioni o acquisti senza autorizzazione esplicita.** Budget esterno: 0 € (`COST_TRACKER.md`).
3. **Prove:** `MODO=finestra godot/tools/prova_tutto.sh [nomi]`. Non toccare `godot/` mentre girano. Leggere `riepilogo.txt` PRIMA del commit: mai concatenare il commit a una pipe.
4. **Foto e FPS:** `osserva_<zona>` e `tools/playtesting/confronta.py`. Le foto si guardano davvero. FPS confrontabili solo a parità di `condizioni.txt`.
5. **Asset:** `python3 tools/asset_factory/fabbrica.py` (genera, lotto, valida, censisci, duplicati, report, annulla). Licenze in `godot/assets/ATTRIBUTION.txt`.
6. **Onestà:** un fallimento intermittente si riporta con la frequenza; ciò che non è stato visto o ascoltato si dichiara.

Dettagli: `docs/studio/` (ART_BIBLE, AUDIO_BIBLE, TECHNICAL_BIBLE, ROADMAP, DECISION_LOG). Agenti e skill in `.claude/`.
