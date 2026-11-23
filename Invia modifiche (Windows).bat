@echo off
rem Salva le modifiche e le manda su GitHub (commit + push). Doppio clic.
cd /d "%~dp0"
git add -A
git diff --cached --quiet
if not errorlevel 1 goto nienteda
git status --short
set "MSG="
set /p MSG="Descrivi in breve cosa hai cambiato: "
if not defined MSG set "MSG=Modifiche da Windows"
git commit -q -m "%MSG%"
goto invia
:nienteda
echo Niente di nuovo da inviare.
:invia
echo Allineo con GitHub e invio...
git pull --rebase --autostash
if errorlevel 1 goto errore
git push
if errorlevel 1 goto errore
echo Inviato.
goto fine
:errore
echo Invio non riuscito (conflitto o accesso a GitHub): leggi il messaggio sopra.
:fine
pause
