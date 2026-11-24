# Avvia Papyrus su Windows. Si lancia da "Avvia Papyrus (Windows).bat" nella cartella principale.
# Se non trova Godot 4.7 o piu' recente, lo scarica una volta sola in .godot-motore.
$ErrorActionPreference = 'Stop'
$Versione = '4.7.2'
$Radice = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)   # godot\tools -> cartella principale
$Motore = if ($env:PAPYRUS_MOTORE) { $env:PAPYRUS_MOTORE } else { Join-Path $Radice '.godot-motore' }
$Nome = "Godot_v$Versione-stable_win64.exe"
$Url = "https://github.com/godotengine/godot/releases/download/$Versione-stable/$Nome.zip"

function Va-Bene([string]$exe) {
    if (-not $exe -or -not (Test-Path $exe)) { return $false }
    try { $v = (& $exe --version 2>$null | Select-Object -First 1) } catch { return $false }
    if ($v -notmatch '^(\d+)\.(\d+)') { return $false }
    $maj = [int]$Matches[1]; $min = [int]$Matches[2]
    return ($maj -gt 4) -or ($maj -eq 4 -and $min -ge 7)
}

$Godot = $null
$cand = @((Join-Path $Motore $Nome))
$inPath = Get-Command godot -ErrorAction SilentlyContinue
if ($inPath) { $cand += $inPath.Source }
if (-not $env:PAPYRUS_SCARICA) {
    foreach ($c in $cand) { if (Va-Bene $c) { $Godot = $c; break } }
}

if (-not $Godot) {
    Write-Host "Godot $Versione non trovato: lo scarico (circa 86 MB, una volta sola)..."
    New-Item -ItemType Directory -Force -Path $Motore | Out-Null
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $zip = Join-Path $Motore 'godot.zip'
    $ProgressPreference = 'SilentlyContinue'   # senza barra il download e' molto piu' veloce
    Invoke-WebRequest -Uri $Url -OutFile $zip -UseBasicParsing
    Expand-Archive -Path $zip -DestinationPath $Motore -Force
    Remove-Item $zip
    $Godot = Join-Path $Motore $Nome
    if (-not (Va-Bene $Godot)) { throw 'Download non riuscito: Godot non parte.' }
}

Write-Host "Avvio Papyrus con $(& $Godot --version | Select-Object -First 1)"
if ($env:PAPYRUS_SOLO_PROVA) { exit 0 }
# scarica gli aggiornamenti fatti sull'altro PC (se c'e' git e la rete); non blocca mai l'avvio
if ((Get-Command git -ErrorAction SilentlyContinue) -and (Test-Path (Join-Path $Radice '.git'))) {
    Write-Host 'Controllo aggiornamenti su GitHub...'
    & git -C $Radice pull --rebase --autostash -q 2>$null
    if ($LASTEXITCODE -ne 0) { Write-Host '(aggiornamento saltato: niente rete o modifiche in conflitto)' }
}
# importa le risorse nuove o cambiate (serve dopo un clone o un pull; se non c'e' niente di nuovo e' veloce)
Write-Host 'Preparo le risorse...'
$Proj = Join-Path $Radice 'godot'
& $Godot --headless --path $Proj --import 2>$null | Out-Null
& $Godot --path $Proj --fullscreen @args   # sempre a schermo intero
