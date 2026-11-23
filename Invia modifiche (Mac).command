#!/bin/bash
# Salva le modifiche e le manda su GitHub (commit + push). Doppio clic dal Finder.
cd "$(dirname "$0")" || exit 1
git add -A
if git diff --cached --quiet; then
  echo "Niente di nuovo da inviare."
else
  git status --short
  read -r -p "Descrivi in breve cosa hai cambiato: " MSG
  [[ -z "$MSG" ]] && MSG="Modifiche dal Mac del $(date '+%d/%m/%Y %H:%M')"
  git commit -q -m "$MSG"
fi
echo "Allineo con GitHub e invio..."
if git pull --rebase --autostash && git push; then
  echo "Inviato."
else
  echo "Invio non riuscito (conflitto o accesso a GitHub). Leggi il messaggio sopra."
fi
read -r -p "Premi Invio per chiudere..." _
