# Integrazioni dello studio (verificate il 3/12/2026)

Come gli agenti usano davvero gli strumenti. Ogni riga dice cosa è stato provato su questa macchina e con quale esito.
Riprova completa: `python3 tools/integrations/prova_mcp.py --godot` e `python3 tools/integrations/servizi.py stato`.

## Stato
| Strumento | Versione qui | Come lo usano gli agenti | Smoke test reale (3/12) | Stato |
|---|---|---|---|---|
| Server MCP `papyrus` | `tools/integrations/papyrus_mcp.py` (stdlib, protocollo 2025-06-18) | registrato in `.mcp.json`: 7 strumenti chiusi (stato_progetto, godot_controlla, godot_prova, fabbrica, cc0, confronta, servizi) | `prova_mcp.py`: 11/11 controlli OK; rifiuta percorsi fuori lista e iniezioni (`x; rm -rf /`) | **PRONTO** — Claude Code chiede all'autore di approvarlo al primo avvio di una sessione |
| Godot | 4.7.2 stable (`/Applications/Godot.app`) | CLI: `--check-only`, `prova_tutto.sh`, `--write-movie`; via MCP `godot_controlla`, `godot_prova` | `vetrina`, `lotti`, `regressioni`, `zona_bella_farnia` OK via CLI; `godot_controlla` OK via MCP | **IN USO** |
| Blender | 4.5.16 LTS (CLI) | `fabbrica.py` → `props.py` (ricette a colori nei vertici) e `pipeline.py` (2.0: importa, riduce, UV, PBR, collisioni, LOD, GLB, anteprime) | idrovora (1.580 tri, 3 collisioni) e barile CC0 (2.688 → 1.164 tri) generati, validati e fotografati nel motore | **IN USO** |
| Poly Haven (CC0) | API pubblica | `cc0.py cerca/scarica/elenco`; via MCP `cc0` | 4 texture e 1 modello scaricati, md5 verificato, licenza in ATTRIBUTION.txt e `art/registro/cc0_*.json` | **IN USO** (DEC-04 autorizzato) |
| Meshy | API v2 `POST /openapi/v2/text-to-3d` | `servizi.py meshy testo/stato`; il GLB passa da `pipeline.py importa` | senza chiave: **401 Missing API key** (raggiungibile, nessun credito). Con chiave e budget 0 il client rifiuta prima di partire | **PRONTO, BLOCCATO DAL BUDGET** (DEC-05). Non esiste una chiave di prova pubblica; il piano gratuito non dà API (402) |
| ElevenLabs | API v1 `POST /v1/sound-generation` | `servizi.py elevenlabs effetto` | senza chiave: **404 workspace_not_found** (raggiungibile, rifiuto senza consumo) | **PRONTO, BLOCCATO DAL BUDGET** (DEC-05). Il piano gratuito non ha licenza commerciale |
| ComfyUI | non installato | `servizi.py comfyui immagine` + flusso `comfyui_concept.json` (SD 1.5, 512×384) | il client rileva l'assenza del server su 127.0.0.1:8188 | **PREPARATO, DA AUTORIZZARE**: `comfyui_installa.sh` (circa 3 GB fuori dal repository, solo CPU: 3-8 min a immagine) |
| MCP ufficiale di Blender (Blender Lab) | richiede Blender 5.1+ | — | non installato | **SCARTATO per ora**: Blender qui è 4.5 e il server esegue codice generato senza protezioni (avviso del produttore) |
| `@coding-solo/godot-mcp` | Node 26 disponibile | — | non installato | **NON NECESSARIO**: il server `papyrus` copre le stesse azioni con strumenti chiusi |
| MCP ufficiali Meshy / ElevenLabs | `@meshy-ai/meshy-mcp-server`, `elevenlabs-mcp` | `.mcp.example.json` (spento) | non installati | **SPENTI**: consumano crediti; i client `servizi.py` con il cancello del budget li sostituiscono finché il budget è 0 |

## Regole
- Le chiavi si leggono solo da variabili d'ambiente (`MESHY_API_KEY`, `ELEVENLABS_API_KEY`); non vanno mai su disco né nel repository.
- Il budget è la colonna «Limite» di `COST_TRACKER.md`: con 0 nessuna chiamata a pagamento parte, anche con la chiave presente.
- Il server MCP non espone le chiamate a pagamento: si lanciano solo da `servizi.py`, a mano, dopo l'approvazione del budget.
- Gli scaricamenti CC0 vanno in `art/source/cc0/` (fuori da git, riproducibili con md5); nel gioco entrano solo i GLB che li usano.

## Richieste di autorizzazione raggruppate
1. **Budget Meshy** (crediti API: serve un piano a pagamento) e **ElevenLabs** (piano con licenza commerciale): limite da scrivere in COST_TRACKER.
2. **Installazione di ComfyUI** in `~/papyrus-strumenti/` (GPL-3, solo strumento) e del modello SD 1.5 (CreativeML OpenRAIL-M).
3. **Approvazione del server MCP `papyrus`** al prossimo avvio di Claude Code (lo chiede l'applicazione).
4. **Aggiornamento a Blender 5.1+** solo se si vuole il MCP ufficiale: rischio per MPFB e le ricette; oggi non serve.

## Fonti consultate
- Meshy: docs.meshy.ai/en/api/authentication, /en/api/quick-start, /en/api/v2/text-to-3d (lette il 3/12).
- ElevenLabs: help center «Can I publish the content I generate» (piano gratuito senza licenza commerciale).
- Poly Haven: polyhaven.com/our-api, polyhaven.com/license (CC0), github.com/Poly-Haven/Public-API.
- Blender MCP: pagina Blender Lab (requisito 5.1+, avviso di esecuzione senza protezioni) via resoconti; da rileggere sulla fonte prima di installarlo.
