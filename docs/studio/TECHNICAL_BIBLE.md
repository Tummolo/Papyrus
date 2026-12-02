# Technical Bible

## Architettura
`main.gd` (circa 4.000 righe: stati, giocatore, nemici, armi, filmati, salvataggi) orchestra `world.gd` (mondo da OSM), `interiors.gd`, `market.gd`, `superstore.gd` (Ricordi), `esplora.gd` (luoghi, indizi, bosco), `creatures.gd`, `viewmodel.gd`, `ui.gd`, `sfx.gd`, `cinematic.gd`, `splash.gd`, `atmosphere.gd`, `shaders.gd`, `gen.gd`. Prove: `suite.gd`, `bot.gd`.

## Vincoli
- Renderer Compatibility (OpenGL 4.1 su Mac). La documentazione 4.7 segna **non supportata la nebbia volumetrica**; SSR non supportato nelle versioni stable/latest. `atmosphere.gd` li accende in Alta senza effetto: da togliere.
- Mac di sviluppo: Intel i5-1038NG7, Iris Plus, 16 GB. Nessun Apple Silicon disponibile: M5 Max e GPU dedicate non sono misurabili qui.
- Godot non salva import nel repository: gli script di avvio lanciano `--import`.

## Debito tecnico (dal codice)
| ID | Problema | Rischio |
|---|---|---|
| TD-01 | `main.gd` fa troppe cose | regressioni a distanza |
| TD-02 | Nessuna navmesh: zombie in linea retta | si incastrano, niente inseguimento in casa |
| TD-03 | Luci e nebbia cambiate da più punti (`_zone_light`, `esplora._apply_night`, spiaggia, epilogo) senza ripristino comune | colori che restano nella zona dopo |
| TD-04 | Nessun menu opzioni (volume, sensibilità, FOV, tasti) | accessibilità |
| TD-05 | Un solo salvataggio | perdita di progressi |
| TD-06 | Lo scontro con Lino è incostante per il bot | difficoltà percepita |
| TD-07 | Soglie di `qualita` troppo basse (8 FPS) | regressioni invisibili |

## Integrazioni (verificate sulle fonti il 2/12/2026)
| Strumento | Cosa esiste | Stato e motivo |
|---|---|---|
| Blender | 4.5.16 da riga di comando + MPFB | **IN USO.** Il server MCP ufficiale (Blender Lab) dichiara di eseguire codice senza protezioni; quello della community ha vulnerabilità segnalate. Non installati. |
| Godot | 4.7.2, CLI e prove proprie | **IN USO.** `@coding-solo/godot-mcp` (MIT, Node 18+) aggiungerebbe poco alle nostre prove: non installato. |
| Meshy | MCP ufficiale `@meshy-ai/meshy-mcp-server`, chiave `MESHY_API_KEY`, API prepagata | BLOCKED: budget 0. Attenzione: il piano gratuito dà licenza **CC BY 4.0** (attribuzione obbligatoria). |
| ElevenLabs | MCP ufficiale `elevenlabs/elevenlabs-mcp` | BLOCKED: budget 0; i diritti commerciali del piano gratuito non sono stati verificati. |
| ComfyUI | non installato | BLOCKED: la GPU è un'Iris Plus integrata, generazione locale non realistica. |
| MLX | non installabile | Solo Apple Silicon. |
| Poly Haven, ambientCG | CC0 | Serve un sì dell'autore per scaricare file. |
| Git LFS | non installato | Non necessario: il repository pesa 46 MB. |

Configurazione pronta ma spenta: `.mcp.example.json`. Le chiavi vanno in variabili d'ambiente, mai nel repository.
