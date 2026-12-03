# Renderer: Compatibility, Forward+, Mobile (prove del 3/12/2026)

Macchina: MacBook Intel i5-1038NG7, Intel Iris Plus, macOS 26.7.3, Godot 4.7.2 stable.
Le prove usano solo l'opzione da riga di comando (`--rendering-method`, `--rendering-driver`): il progetto resta su Compatibility e niente va annullato.

## Cosa parte su questa macchina
| Renderer | Driver | Esito | Prova |
|---|---|---|---|
| Compatibility | OpenGL 3.3 nativo (`opengl3`) | **funziona**: è la base del gioco | tutte le prove |
| Compatibility | ANGLE su Metal (`opengl3_angle`) | **funziona**: OpenGL ES 3.0 tradotto in Metal | `avvio` OK (24 s) |
| Forward+ | Vulkan (MoltenVK 1.2.334) | **non parte**: `Couldn't create Vulkan compute pipelines (VkResult error -3)`; resta appeso, nessuna immagine | `avvio`, timeout 90 s |
| Mobile | Vulkan (MoltenVK) | **non parte**: stesso errore delle pipeline di calcolo | `avvio`, timeout 90 s |
| Forward+ / Mobile | Metal | **non disponibile**: «Unknown rendering driver 'metal'»; in questa build per Mac Intel i driver validi sono vulkan, opengl3, opengl3_angle, dummy | — |

Per rifarle:
```bash
/Applications/Godot.app/Contents/MacOS/Godot --path godot --rendering-method forward_plus --rendering-driver vulkan -- --auto=suite --test=avvio --dir=/tmp/prova
DRIVER=opengl3_angle MODO=finestra godot/tools/prova_tutto.sh osserva_bella_farnia
```

## Compatibility è un limite?
**Sì, per alcune cose, e su questa GPU non c'è alternativa.** Ciò che manca in Compatibility (documentazione 4.7) e che pesa per un horror nella nebbia:
- nebbia volumetrica (luce che si vede nella nebbia);
- SDFGI, VoxelGI e SSIL, cioè la luce indiretta in tempo reale;
- SSR;
- decal;
- le ombre morbide di qualità di Forward+.

**Il divario si colma con il lavoro, non col renderer:**
- **materiali PBR veri:** texture CC0 da 1k;
- **luce indiretta cotta:** occlusione nei vertici o lightmap;
- **nebbia di profondità e d'altezza:** supportata in Compatibility;
- **color grading:** con `Environment.adjustment` o una LUT;
- **luci finte:** sprite e piani additivi per i fasci;
- **meno primitive nude.**

È quello che fa la scena campione di M2.1.

**Su altro hardware** Forward+ diventa possibile: Apple Silicon (driver Metal) o un PC Windows con GPU dedicata (DEC-08). Il passaggio sarebbe una configurazione a parte e reversibile: un preset di esportazione o `--rendering-method`, non il progetto. Va misurato su quella macchina, non stimato da qui.

## ANGLE: escluso (3/12, 14:50)
Il secondo giro con ANGLE coincide con il blocco di WindowServer (`INCIDENTI.md`). Il confronto non è valido: c'era un tetto a 30 FPS che va e viene anche con OpenGL nativo. **Compatibility con OpenGL nativo resta l'unico renderer delle prove.**

## Confronto misurato tra i renderer che partono (non concluso)
Da completare a macchina ferma: `osserva_bella_farnia`, a corrente, alternando OpenGL nativo e ANGLE. I numeri vanno nella galleria (sezione Prestazioni).
