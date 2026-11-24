#!/bin/bash
# Avvia Papyrus su Mac. Doppio clic dal Finder (o: bash "Avvia Papyrus (Mac).command").
# Se non trova Godot 4.7 o più recente, lo scarica una volta sola dentro questa cartella (.godot-motore).
set -euo pipefail

VERSIONE="4.7.2"
DIR="$(cd "$(dirname "$0")" && pwd)"
MOTORE="${PAPYRUS_MOTORE:-$DIR/.godot-motore}"
URL="https://github.com/godotengine/godot/releases/download/${VERSIONE}-stable/Godot_v${VERSIONE}-stable_macos.universal.zip"

# true se il Godot indicato è 4.7 o più recente
va_bene() {
  local v
  v="$("$1" --version 2>/dev/null | head -n1)" || return 1
  local maj min
  maj="$(echo "$v" | cut -d. -f1)"
  min="$(echo "$v" | cut -d. -f2)"
  [[ "$maj" =~ ^[0-9]+$ && "$min" =~ ^[0-9]+$ ]] || return 1
  (( maj > 4 || (maj == 4 && min >= 7) ))
}

GODOT=""
for c in "$MOTORE/Godot.app/Contents/MacOS/Godot" "/Applications/Godot.app/Contents/MacOS/Godot" "$HOME/Applications/Godot.app/Contents/MacOS/Godot" "$(command -v godot 2>/dev/null || true)"; do
  if [[ -n "$c" && -x "$c" ]] && [[ -z "${PAPYRUS_SCARICA:-}" ]] && va_bene "$c"; then
    GODOT="$c"
    break
  fi
done

if [[ -z "$GODOT" ]]; then
  echo "Godot ${VERSIONE} non trovato: lo scarico (circa 170 MB, una volta sola)..."
  mkdir -p "$MOTORE"
  curl -L --fail --progress-bar -o "$MOTORE/godot.zip" "$URL"
  unzip -q -o "$MOTORE/godot.zip" -d "$MOTORE"
  rm -f "$MOTORE/godot.zip"
  GODOT="$MOTORE/Godot.app/Contents/MacOS/Godot"
  va_bene "$GODOT" || { echo "Download non riuscito: Godot non parte."; exit 1; }
fi

echo "Avvio Papyrus con $("$GODOT" --version | head -n1)"
if [[ -n "${PAPYRUS_SOLO_PROVA:-}" ]]; then
  exit 0   # usato dalle prove: trova o scarica Godot ma non apre il gioco
fi
# scarica gli aggiornamenti fatti sull'altro PC (se c'è git e la rete); non blocca mai l'avvio
if command -v git >/dev/null 2>&1 && [[ -d "$DIR/.git" ]]; then
  echo "Controllo aggiornamenti su GitHub..."
  git -C "$DIR" pull --rebase --autostash -q 2>/dev/null || echo "(aggiornamento saltato: niente rete o modifiche in conflitto)"
fi
# importa le risorse nuove o cambiate (serve dopo un clone o un pull; se non c'è niente di nuovo è veloce)
echo "Preparo le risorse..."
"$GODOT" --headless --path "$DIR/godot" --import >/dev/null 2>&1 || true
exec "$GODOT" --path "$DIR/godot" --fullscreen "$@"   # sempre a schermo intero
