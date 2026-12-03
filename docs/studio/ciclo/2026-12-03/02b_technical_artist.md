# Ciclo 1 — Technical Artist (3/12/2026): lavori 1, 3, 6

Commit `e3d1014` (branch `ciclo1/tecnica`, unito). Foto: prima `20261203-092223`, dopo `20261203-095419` (nel suo worktree).
- **Ombre (1):** a Bella Farnia `_ombra_fuori` 0,86 → 0,62, `shadow_blur` 2,5 → 5, due cascate. Ombra/sole sulla strada (ritaglio x 300-660, y 400-540, maschera Otsu): strada_25 60% → 81%, strada_60 63% → 85%; pendenza del bordo p90 6,7 → 4,2 e 6,2 → 3,3.
- **Erba (3):** `slice` nello shader GRASS (lame sottili e piegate, altezza variabile, chiazze di paglia); altre zone identiche. Tinta HSV in primo piano: rimessa 74° → 60°, edicola 77° → 64°; S 0,19; V 0,15 → 0,21. Draw call e triangoli invariati.
- **Orizzonte (6):** la fascia a y≈284-290 era l'SSAO sul suolo radente. SSAO spento solo a Bella Farnia (meta `senza_ssao` letto da `Atmo.apply_quality`). Salto massimo nel profilo: campo 28 → 7,7, riva 20 → 3, strada_25 21 → 4. Nebbia in altezza: `fog_height` 0,4, densità 0,45 (fonte: docs.godotengine.org renderers 4.7, «Fog (Depth and Height)» supportata in Compatibility).
- **Prove:** zona_bella_farnia, qualita, osserva_bella_farnia, osserva_sabaudia OK (Sabaudia invariata: differenza 0,4-0,6/255). `regressioni` in tempo scaduto 3/3 anche sul codice originale con load average circa 15; corretto un controllo di `suite.gd` che pretendeva ombra > 0,8 (ora confronta con `_ombra_fuori()`).
- **Non verificato:** FPS e ms (GPU condivisa), fine di `regressioni`, movimento, Bassa/Alta, Windows, SSAO spento sugli interni; in `interno` è sparita una macchia scura sul pavimento (causa non accertata).
