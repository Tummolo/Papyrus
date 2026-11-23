#!/bin/bash
# Scarica le ultime modifiche da GitHub (pull). Doppio clic dal Finder.
cd "$(dirname "$0")" || exit 1
echo "Scarico gli aggiornamenti da GitHub..."
if git pull --rebase --autostash; then
  echo; echo "Fatto. Ultime modifiche:"; git log --oneline -5
else
  echo; echo "Conflitto: le stesse righe sono cambiate qui e sull'altro PC."
  echo "Apri i file indicati sopra, sistema i punti tra <<<<<<< e >>>>>>>, poi: git add -A && git rebase --continue"
  echo "Per annullare e tornare a prima: git rebase --abort"
fi
read -r -p "Premi Invio per chiudere..." _
