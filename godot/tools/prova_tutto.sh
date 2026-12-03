#!/bin/bash
# Lancia le prove automatiche del gioco, una per processo, con le protezioni per il Mac
# (caffeinate, pause tra le prove, tempo massimo) e scrive un riepilogo OK/FALLITO.
#
#   godot/tools/prova_tutto.sh                 tutte le prove
#   godot/tools/prova_tutto.sh morte pausa     solo quelle indicate
#   MODO=finestra godot/tools/prova_tutto.sh   finestrella 960x540 sempre in primo piano invece dello schermo intero
#   GRUPPO=campione RISOLUZIONE=1920x1080 MODO=finestra godot/tools/prova_tutto.sh osserva_bella_farnia   scena campione (M2.1)
#   DRIVER=opengl3_angle ...                   Compatibility via ANGLE (OpenGL su Metal) invece di OpenGL nativo; RISOLUZIONE=1920x1080
#
# Risultati in prove_risultati/<data-ora>/: un .log per prova, le foto e riepilogo.txt.
set -u
DIR="$(cd "$(dirname "$0")/../.." && pwd)"
PROG="$DIR/godot"
GODOT="${GODOT:-}"
if [[ -z "$GODOT" ]]; then
  for c in "$DIR/.godot-motore/Godot.app/Contents/MacOS/Godot" "/Applications/Godot.app/Contents/MacOS/Godot" "$(command -v godot 2>/dev/null || true)"; do
    [[ -n "$c" && -x "$c" ]] && GODOT="$c" && break
  done
fi
[[ -z "$GODOT" ]] && { echo "Godot non trovato: lancia prima 'Avvia Papyrus (Mac).command'"; exit 1; }

TUTTE=(avvio vetrina punti_deboli chela cecchino urlo mischia armi bosco luoghi indizi sigilli lago magia bottiglia supercarica comandi salto zona_bella_farnia zona_colle_piuccio zona_sabaudia molotov lotti morso salvataggio regressioni morte pausa uscita finale qualita boss_bella_farnia boss_colle_piuccio boss_sabaudia prologo libero_bella_farnia libero_colle_piuccio libero_sabaudia)
PROVE=("$@")
[[ ${#PROVE[@]} -eq 0 ]] && PROVE=("${TUTTE[@]}")
OUT="$DIR/prove_risultati/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"
# schermo intero (predefinito): si prova il gioco come lo vede il giocatore
if [[ "${MODO:-schermo_intero}" == "finestra" ]]; then
  SCHERMO=(--resolution "${RISOLUZIONE:-960x540}"); EXTRA=(--ontop)
else
  SCHERMO=(--fullscreen); EXTRA=()
fi

"$GODOT" --headless --path "$PROG" --import >/dev/null 2>&1 || true

durata() {   # tempo massimo per prova (secondi)
  case "$1" in
    prologo) echo 300 ;;
    boss_*) echo 220 ;;
    libero_*) echo 130 ;;
    osserva_*) echo 200 ;;
    *) echo 120 ;;
  esac
}

ok=0; ko=0
echo "Prove in $OUT"
# condizioni della macchina: gli FPS si confrontano solo a parità di alimentazione e carico
[[ -n "${DRIVER:-}" ]] && SCHERMO+=(--rendering-driver "$DRIVER")
[[ -n "${GRUPPO:-}" ]] && EXTRA+=(--gruppo="$GRUPPO")   # GRUPPO=campione: solo le viste della scena campione
{ date; git -C "$DIR" rev-parse --short HEAD 2>/dev/null; echo "driver ${DRIVER:-opengl3} risoluzione ${RISOLUZIONE:-960x540}"; uptime; command -v pmset >/dev/null && pmset -g batt | head -1; } >"$OUT/condizioni.txt" 2>/dev/null
for p in "${PROVE[@]}"; do
  log="$OUT/$p.log"
  printf "%-22s " "$p"
  caffeinate -d -i "$GODOT" --path "$PROG" "${SCHERMO[@]}" -- --auto=suite --test="$p" --dir="$OUT" ${EXTRA[@]+"${EXTRA[@]}"} >"$log" 2>&1 &
  pid=$!
  lim=$(durata "$p"); t=0
  while kill -0 $pid 2>/dev/null && (( t < lim )); do sleep 1; t=$((t+1)); done
  if kill -0 $pid 2>/dev/null; then
    kill $pid 2>/dev/null; sleep 1; kill -9 $pid 2>/dev/null
    echo "ESITO $p: FALLITO — tempo scaduto (${lim} s)" >>"$log"
  fi
  wait $pid 2>/dev/null
  # errori di script: una prova con errori non è OK anche se i controlli passano
  errs=$(grep -E "SCRIPT ERROR|^ERROR" "$log" | grep -v "resources still in use" | sort -u | head -3)
  esito=$(grep "^ESITO" "$log" | tail -1)
  [[ -z "$esito" ]] && esito="ESITO $p: FALLITO — nessun esito (crash?)"
  if [[ -n "$errs" && "$esito" == *": OK"* ]]; then esito="ESITO $p: FALLITO — errori di script nel log"; fi
  if [[ "$esito" == *": OK"* ]]; then ok=$((ok+1)); else ko=$((ko+1)); fi
  echo "${esito#ESITO $p: }"
  { echo "$esito"; grep "PROVA $p: NO\|PROVA $p: --" "$log" | sed 's/^/    /'; [[ -n "$errs" ]] && echo "$errs" | sed 's/^/    errore: /'; } >>"$OUT/riepilogo.txt"
  sleep 6   # respiro per la GPU tra una prova e l'altra
done
echo "----"
echo "OK: $ok   FALLITE: $ko   (dettagli: $OUT/riepilogo.txt)"
echo "OK: $ok   FALLITE: $ko" >>"$OUT/riepilogo.txt"
[[ $ko -eq 0 ]]
