@echo off
rem Scarica le ultime modifiche da GitHub (pull). Doppio clic.
cd /d "%~dp0"
echo Scarico gli aggiornamenti da GitHub...
git pull --rebase --autostash
if errorlevel 1 (
  echo.
  echo Conflitto: le stesse righe sono cambiate qui e sull'altro PC.
  echo Sistema i file indicati sopra, poi: git add -A ^&^& git rebase --continue
  echo Per annullare: git rebase --abort
) else (
  echo.
  echo Fatto. Ultime modifiche:
  git log --oneline -5
)
pause
