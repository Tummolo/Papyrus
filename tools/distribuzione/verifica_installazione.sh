#!/bin/bash
# Verifica di un'installazione pulita, come la farebbe un giocatore nuovo: clone da GitHub in una cartella temporanea,
# file indispensabili, percorsi portabili, script di avvio, importazione Godot, prove di gioco DENTRO il clone.
#   tools/distribuzione/verifica_installazione.sh [URL] [BRANCH]
#     URL     default: l'origin di questo repository      BRANCH  default: main
#   SCARICA_GODOT=1 ...   fa scaricare Godot allo script di avvio come su un PC nuovo (circa 170 MB)
#   PROVE="avvio prologo" ...   prove da lanciare (default: l'elenco qui sotto)
# Esce con 0 solo se tutto passa. Il riepilogo finisce in <clone>/verifica.txt e viene stampato.
# Un solo Godot alla volta (docs/studio/INCIDENTI.md): non lanciarla mentre girano altre prove.
set -u
QUI="$(cd "$(dirname "$0")/../.." && pwd)"
URL="${1:-$(git -C "$QUI" remote get-url origin)}"
BRANCH="${2:-main}"
PROVE="${PROVE:-avvio prologo zona_bella_farnia mischia armi salvataggio morte suoni boss_bella_farnia uscita}"
TMP="$(mktemp -d)"
C="$TMP/Papyrus"
R="$TMP/verifica.txt"
ko=0
nota() { echo "$*" | tee -a "$R"; }
ok() { nota "OK   $*"; }
no() { nota "NO   $*"; ko=$((ko + 1)); }

nota "Verifica installazione pulita — $(date)"
nota "Sorgente: $URL  branch $BRANCH  →  $C"
if git clone -q --depth 1 --branch "$BRANCH" "$URL" "$C"; then ok "clone"; else no "clone"; cat "$R"; exit 1; fi
nota "Commit: $(git -C "$C" log -1 --format='%h %s' | cut -c1-100)"
nota "Peso del clone: $(du -sh "$C" | cut -f1)"

# 1. file indispensabili
for f in "godot/project.godot" "godot/main.tscn" "Avvia Papyrus (Mac).command" "Avvia Papyrus (Windows).bat" "godot/tools/avvia_windows.ps1" \
         "Esporta diagnostica (Mac).command" "Esporta diagnostica (Windows).bat" "README.md" "PLAYTEST.md" "godot/assets/ATTRIBUTION.txt"; do
  [[ -f "$C/$f" ]] && ok "presente: $f" || no "manca: $f"
done
for d in scripts assets/props assets/mostri audio data; do
  n=$(find "$C/godot/$d" -type f 2>/dev/null | wc -l | tr -d ' ')
  [[ "$n" -gt 0 ]] && ok "godot/$d: $n file" || no "godot/$d vuota"
done
[[ -x "$C/Avvia Papyrus (Mac).command" ]] && ok "lo script di avvio per Mac è eseguibile" || no "lo script di avvio per Mac non è eseguibile"

# 2. riferimenti res:// e portabilità (maiuscole, percorsi assoluti, nomi vietati su Windows)
if python3 "$C/tools/validation/controlla_windows.py" > "$TMP/portabilita.txt" 2>&1; then ok "portabilità: $(tail -1 "$TMP/portabilita.txt")"; else no "portabilità: $(tail -1 "$TMP/portabilita.txt")"; cat "$TMP/portabilita.txt" >> "$R"; fi
if grep -rIl --exclude-dir=.git -e "/Users/" -e "C:\\\\Users\\\\" "$C/godot" > "$TMP/assoluti.txt" 2>/dev/null; then no "percorsi assoluti nel gioco: $(tr '\n' ' ' < "$TMP/assoluti.txt")"; else ok "nessun percorso assoluto in godot/"; fi
if grep -rIlE "(sk-ant-|msy_[A-Za-z0-9]{20,}|xi-api-key: [A-Za-z0-9]{10,}|ghp_[A-Za-z0-9]{20,})" "$C" --exclude-dir=.git --exclude=verifica_installazione.sh > "$TMP/chiavi.txt" 2>/dev/null; then no "possibili chiavi nel repository: $(tr '\n' ' ' < "$TMP/chiavi.txt")"; else ok "nessuna chiave API nel repository"; fi

# 3. script di avvio: trova (o scarica) Godot senza aprire il gioco
export PAPYRUS_SOLO_PROVA=1
[[ -n "${SCARICA_GODOT:-}" ]] && export PAPYRUS_SCARICA=1
if out=$(bash "$C/Avvia Papyrus (Mac).command" 2>&1); then ok "avvio: $(echo "$out" | tail -1)"; else no "avvio: $(echo "$out" | tail -2 | tr '\n' ' ')"; fi
unset PAPYRUS_SOLO_PROVA PAPYRUS_SCARICA
GODOT=""
for g in "$C/.godot-motore/Godot.app/Contents/MacOS/Godot" "/Applications/Godot.app/Contents/MacOS/Godot"; do [[ -x "$g" ]] && GODOT="$g" && break; done
[[ -z "$GODOT" ]] && { no "Godot non trovato dopo lo script di avvio"; cat "$R"; exit 1; }

# 4. importazione da zero (niente cache: è un clone nuovo)
t0=$(date +%s)
"$GODOT" --headless --path "$C/godot" --import > "$TMP/import.log" 2>&1
errs=$(grep -cE "^(ERROR|SCRIPT ERROR)" "$TMP/import.log")
nota "Importazione: $(( $(date +%s) - t0 )) s, $errs errori"
[[ "$errs" -eq 0 ]] && ok "importazione senza errori" || { no "importazione con $errs errori"; grep -E "^(ERROR|SCRIPT ERROR)" "$TMP/import.log" | head -10 >> "$R"; }

# 5. prove di gioco nel clone (nuova partita, mappe, combattimento, audio, salvataggi, uscita tra zone)
GODOT="$GODOT" MODO=finestra "$C/godot/tools/prova_tutto.sh" $PROVE > "$TMP/prove.txt" 2>&1
RIE="$(ls -d "$C"/prove_risultati/*/ 2>/dev/null | tail -1)riepilogo.txt"
if [[ -f "$RIE" ]]; then
  cat "$RIE" >> "$R"
  grep -q "FALLITE: 0" "$RIE" && ok "prove di gioco: $(tail -1 "$RIE")" || no "prove di gioco: $(tail -1 "$RIE")"
else
  no "le prove non hanno prodotto un riepilogo"
fi

nota ""
nota "ESITO: $([[ $ko -eq 0 ]] && echo 'INSTALLAZIONE PULITA VERIFICATA' || echo "$ko PROBLEMI")  (cartella: $TMP)"
cp "$R" "$C/verifica.txt" 2>/dev/null
exit $(( ko > 0 ))
