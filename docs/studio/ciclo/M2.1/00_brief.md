# M2.1 — Scena campione di Bella Farnia (brief, 3/12/2026)

Il direttore creativo non approva ancora la slice come standard: il risultato sembra «un prototipo 3D avanzato». L'obiettivo è un survival horror indie **realistico e cinematografico**. I riferimenti sono di qualità, non contenuti da copiare:
- materiali e ambienti: Resident Evil 7;
- atmosfera e nebbia: Silent Hill 2 Remake;
- luce e composizione: Alan Wake 2;
- vegetazione e campagna: S.T.A.L.K.E.R. 2;
- identità del luogo: le foto vere dell'Agro Pontino.

## Ambito: solo la scena campione
Nove inquadrature fisse in 1920×1080, gruppo `campione` in `godot/tools/osservatori.json`: strada, campo, campo da vicino, casa, rimessa, rimessa dentro, edicola, edicola da vicino, interno.

Comando:
```bash
GRUPPO=campione RISOLUZIONE=1920x1080 MODO=finestra godot/tools/prova_tutto.sh osserva_bella_farnia
```

Niente sforzo sul resto della mappa finché la scena campione non convince. Tutto il codice nuovo vale solo per Bella Farnia (`zone_id == "bella_farnia"` o la uniform `slice`).

## Priorità del direttore creativo
1. Vegetazione credibile, varia, dell'Agro Pontino: eucalipti (corteccia `bark_bluegum`), pini domestici, canne, finocchio selvatico, ortiche, erbe dei fossi. Niente coni e niente sfere.
2. Materiali PBR veri con texture CC0 (scaricate in `art/source/cc0/texture/`): terreno `farm_soil`, `dry_mud_field_001`, `brown_mud_dry`; ghiaia `bicolour_gravel`; prato `leafy_grass`, `aerial_grass_rock`; coppi `clay_roof_tiles_02`; intonaci `white_plaster_rough_02`, `beige_wall_001`, `rough_plaster_brick_04`; legni `wood_shutter`, `distressed_painted_planks`, `old_wood_floor`; ferro `rusty_metal_02`.
3. Case con componenti modulari: tetto a coppi con gronda e colmo, cornicione, persiane, davanzali, porta, zoccolo umido, pluviale.
4. Dettagli veri dei poderi: cassette, bidoni, attrezzi, panni stesi, la Madonna dell'edicola.
5. Coltivazioni: cocomeri vari per forma, taglia e striatura, con foglie lobate e tralci; terreno a solchi con paglia e pacciame.
6. Nebbia, luce, ombre, color grading, profondità.
7. Meno ripetizione: varianti, rotazioni, scale, tinte.
8. Alberi, siepi, interni migliori.
9. Via l'aspetto da prototipo, senza rompere il gioco.

## Strumenti
- Modelli CC0 pronti in `godot/assets/props/`, schede in `art/registro/`:
  - erbe in varianti (`Props.parti(id)[k]` per il MultiMesh): `erba_ciuffo_a`, `erba_ciuffo_b`, `erbaccia`, `ortica`, `tarassaco`;
  - piantine basse: `arbusto_a`, `arbusto_b`, `arbusto_c`;
  - natura: `tronco_morto`, `ceppo`, `sasso`;
  - arredo: `sedia_dipinta`, `tavolo_dipinto`, `credenza_dipinta`, `lume_petrolio`, `pentola_smaltata`, `cesto_vimini`, `bottiglie_vino`, `cornice`;
  - attrezzi: `vanga`, `annaffiatoio`, `botte`, `pneumatico`, `barile`.
- Asset nuovi: ricetta Blender in `tools/blender/pipeline.py`, con materiali `pbr_<nome>` aggiunti a `PBR`, più una specifica in `art/specifiche/`, poi `python3 tools/asset_factory/fabbrica.py genera ID`. Per i modelli esterni: `cc0.py scarica`.
- Meshy e ComfyUI: preparati, ma il budget è 0. **Non usarli.**

## Ciclo di ogni iterazione
1. Foto della scena campione.
2. Confronto con i riferimenti fotografici e con l'ART_BIBLE.
3. Revisione dell'Art Director e revisione tecnica del Technical Artist.
4. Misura: draw call e triangoli sempre; FPS solo a macchina ferma.
5. Correzioni.

**Passare le prove non vuol dire che la qualità artistica sia sufficiente.**

## Vincoli
- Renderer Compatibility su Intel Iris Plus. Forward+ e Mobile non partono (`docs/studio/RENDERER.md`).
- MultiMesh per tutto ciò che si ripete.
- Texture a 1k, a 512 px per gli oggetti piccoli.
- Budget a Media: draw call della scena campione non oltre il +25% di oggi; FPS a Media non sotto 40 a 1600×900 a corrente.
