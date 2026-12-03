#!/bin/bash
# Papyrus: crea sulla Scrivania uno zip con le informazioni utili a capire un problema.
# Contiene: versione del gioco, sistema operativo, processore, scheda grafica, memoria, ultimi log del gioco,
# impostazioni e salvataggio. Il nome utente e la cartella personale vengono sostituiti da <utente> e ~.
# Non contiene password, file personali, indirizzi o altro.
set -u
DIR="$(cd "$(dirname "$0")" && pwd)"
DATI="$HOME/Library/Application Support/Godot/app_userdata/Papyrus"
ORA="$(date +%Y%m%d-%H%M%S)"
TMP="$(mktemp -d)"
OUT="$TMP/papyrus_diagnostica_$ORA"
mkdir -p "$OUT/log"

pulisci() {   # toglie nome utente, cartella personale e nome del computer
  sed -e "s|$HOME|~|g" -e "s|$(whoami)|<utente>|g" -e "s|$(scutil --get ComputerName 2>/dev/null || echo NOME_PC_ASSENTE)|<computer>|g"
}

{
  echo "Papyrus — diagnostica del $ORA"
  echo "Versione del gioco: $(git -C "$DIR" log -1 --format='%h %ad %s' --date=short 2>/dev/null || echo 'sconosciuta (niente git)')"
  echo "Branch: $(git -C "$DIR" rev-parse --abbrev-ref HEAD 2>/dev/null)"
  echo "Modifiche locali: $(git -C "$DIR" status --short 2>/dev/null | wc -l | tr -d ' ') file"
  echo "macOS: $(sw_vers -productVersion) ($(sw_vers -buildVersion))"
  echo "Modello: $(sysctl -n hw.model)"
  echo "Processore: $(sysctl -n machdep.cpu.brand_string 2>/dev/null || sysctl -n hw.model)"
  echo "Memoria: $(( $(sysctl -n hw.memsize) / 1073741824 )) GB"
  system_profiler SPDisplaysDataType 2>/dev/null | grep -E "Chipset Model|VRAM|Metal|Resolution" | sed 's/^ */Grafica: /'
  echo "Alimentazione: $(pmset -g batt 2>/dev/null | head -1)"
  for g in "$DIR/.godot-motore/Godot.app/Contents/MacOS/Godot" "/Applications/Godot.app/Contents/MacOS/Godot"; do
    [[ -x "$g" ]] && echo "Godot: $("$g" --version 2>/dev/null | head -1) ($g)"
  done
} 2>/dev/null | pulisci > "$OUT/sistema.txt"

if [[ -d "$DATI/logs" ]]; then
  ls -t "$DATI/logs"/*.log 2>/dev/null | head -5 | while read -r f; do pulisci < "$f" > "$OUT/log/$(basename "$f")"; done
fi
for f in papyrus_impostazioni.json papyrus_salvataggio.json; do
  [[ -f "$DATI/$f" ]] && pulisci < "$DATI/$f" > "$OUT/$f"
done

(cd "$TMP" && zip -qr "$HOME/Desktop/papyrus_diagnostica_$ORA.zip" "papyrus_diagnostica_$ORA")
rm -rf "$TMP"
echo "Creato sulla Scrivania: papyrus_diagnostica_$ORA.zip"
echo "Allegalo alla segnalazione (vedi PLAYTEST.md). Puoi aprirlo e controllarne il contenuto prima di inviarlo."
read -r -p "Premi Invio per chiudere." _ || true
