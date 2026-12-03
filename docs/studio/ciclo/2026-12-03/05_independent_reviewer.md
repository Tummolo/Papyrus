# Ciclo 1 — Independent Reviewer (3/12/2026), sola lettura, diff 5bf4fe2..9a36e27

| # | Finding | Grado | Esito |
|---|---|---|---|
| 1 | Cuore di Lino: raggio 0,28·s copre quasi tutto il busto davanti (petto 62 invece di 25; cecchino 150 invece di 70); `t_punti_deboli` non prova un colpo di lato | PROBABILE | da correggere in godot/ dopo il QA |
| 2 | Uccidere un boss con un colpo debole nasconde la testa (`_kill` usa `head`); sangue a 1,6 m invece che sul punto colpito | CERTO | da correggere |
| 3 | `tools/galleria/genera.py` ignorato da git (`galleria/` non ancorato) | CERTO | **corretto**: `/galleria/` |
| 4 | Il budget di `servizi.py` controllava solo limite > 0, non l'usato | CERTO | **corretto**: rifiuta se usato ≥ limite |
| 5 | `cc0.py`: controllo percorsi con `startswith` senza separatore; id non validato da riga di comando; md5 assente saltato in silenzio | CERTO, impatto basso | **corretto**: `commonpath`, id validato, avviso |
| 6 | `papyrus_mcp.py`: `$` accetta un a capo finale | CERTO, impatto basso | **corretto**: `fullmatch` |
| 7 | `t_vetrina` non può fallire | CERTO | da correggere |
| 8 | Lago allargato fino a lake_r·1,6 ma alberi esclusi solo entro lake_r+5; minimappa col cerchio vecchio | PROBABILE | da verificare in foto |
| 9 | Velo di nebbia basso acceso anche in casa | PROBABILE | da verificare in foto (`interno`) |
| 10 | storia.md:381 dice ancora «solo visivi»; la carica di Maze rilancia il raggio a ogni fotogramma se bloccata | CERTO | da correggere |

Controllato senza problemi: nessuno stato tra zone (`senza_ssao`, `shadow_blur`, `fog_height_density`, `slice` reimpostati in `_zone_light`), tipi espliciti, morso (`t_morso` prova vera), pustola di Maze, interni/idrovora/lago solo a Bella Farnia, budget per variante, server MCP senza shell e chiavi solo dall'ambiente.
