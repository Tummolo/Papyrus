# Papyrus: crea sul Desktop uno zip con le informazioni utili a capire un problema (Windows).
# Contiene: versione del gioco, Windows, processore, scheda grafica, memoria, ultimi log, impostazioni, salvataggio.
# Nome utente, cartella personale e nome del PC vengono sostituiti. Si lancia da "Esporta diagnostica (Windows).bat".
$ErrorActionPreference = 'Continue'
$Radice = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$Dati = Join-Path $env:APPDATA 'Godot\app_userdata\Papyrus'
$Ora = Get-Date -Format 'yyyyMMdd-HHmmss'
$Tmp = Join-Path $env:TEMP "papyrus_diagnostica_$Ora"
New-Item -ItemType Directory -Force -Path (Join-Path $Tmp 'log') | Out-Null

function Pulisci([string]$t) {
    $t = $t.Replace($env:USERPROFILE, '~').Replace($env:USERNAME, '<utente>').Replace($env:COMPUTERNAME, '<computer>')
    return $t
}

$righe = @("Papyrus - diagnostica del $Ora")
try { $righe += "Versione del gioco: " + (& git -C $Radice log -1 --format='%h %ad %s' --date=short 2>$null) } catch { $righe += 'Versione del gioco: sconosciuta' }
try { $righe += "Branch: " + (& git -C $Radice rev-parse --abbrev-ref HEAD 2>$null) } catch {}
$os = Get-CimInstance Win32_OperatingSystem
$righe += "Windows: $($os.Caption) $($os.Version)"
$righe += "Processore: " + (Get-CimInstance Win32_Processor | Select-Object -First 1).Name
$righe += "Memoria: {0:N0} GB" -f ($os.TotalVisibleMemorySize / 1MB)
foreach ($g in Get-CimInstance Win32_VideoController) { $righe += "Grafica: $($g.Name), driver $($g.DriverVersion), $($g.CurrentHorizontalResolution)x$($g.CurrentVerticalResolution)" }
$exe = Join-Path $Radice '.godot-motore\Godot_v4.7.2-stable_win64.exe'
if (Test-Path $exe) { $righe += "Godot: " + (& $exe --version | Select-Object -First 1) }
Set-Content -Path (Join-Path $Tmp 'sistema.txt') -Value (Pulisci ($righe -join "`r`n")) -Encoding UTF8

$logs = Join-Path $Dati 'logs'
if (Test-Path $logs) {
    Get-ChildItem $logs -Filter *.log | Sort-Object LastWriteTime -Descending | Select-Object -First 5 | ForEach-Object {
        Set-Content -Path (Join-Path $Tmp "log\$($_.Name)") -Value (Pulisci (Get-Content $_.FullName -Raw)) -Encoding UTF8
    }
}
foreach ($f in 'papyrus_impostazioni.json', 'papyrus_salvataggio.json') {
    $p = Join-Path $Dati $f
    if (Test-Path $p) { Set-Content -Path (Join-Path $Tmp $f) -Value (Pulisci (Get-Content $p -Raw)) -Encoding UTF8 }
}
$Zip = Join-Path ([Environment]::GetFolderPath('Desktop')) "papyrus_diagnostica_$Ora.zip"
Compress-Archive -Path $Tmp -DestinationPath $Zip -Force
Remove-Item -Recurse -Force $Tmp
Write-Host "Creato sul Desktop: papyrus_diagnostica_$Ora.zip"
Write-Host 'Allegalo alla segnalazione (vedi PLAYTEST.md). Puoi aprirlo e controllarne il contenuto prima di inviarlo.'
