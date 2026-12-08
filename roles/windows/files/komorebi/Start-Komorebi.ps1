param(
    [string]$AutoHotkey,
    [switch]$NoBar,
    [switch]$RestartBars
)

$ErrorActionPreference = 'Stop'

function Resolve-ScoopShim([string]$Name) {
    $command = Get-Command $Name -CommandType Application | Select-Object -First 1
    $shim = [IO.Path]::ChangeExtension($command.Source, '.shim')
    if (Test-Path -LiteralPath $shim -PathType Leaf) {
        $line = Get-Content -LiteralPath $shim | Where-Object { $_ -match '^\s*path\s*=' } | Select-Object -First 1
        if ($line -match '=\s*"?([^"]+?)"?\s*$') { return $Matches[1] }
    }
    $command.Source
}

# Use komorebic and komorebi-bar from the same build as komorebi.exe. Scoop's
# stable and nightly packages can leave shims pointing at different builds.
$komorebiExe = Resolve-ScoopShim 'komorebi.exe'
$binDir = Split-Path -Parent $komorebiExe
$komorebic = Join-Path $binDir 'komorebic.exe'
$barExe = Join-Path $binDir 'komorebi-bar.exe'
$config = Join-Path $PSScriptRoot 'komorebi.json'
$barTemplate = Join-Path $PSScriptRoot 'komorebi.bar.json'

function Test-Komorebi {
    $ErrorActionPreference = 'SilentlyContinue'
    & $komorebic state *> $null
    $LASTEXITCODE -eq 0
}

function Start-Bars {
    if (-not (Test-Komorebi)) { throw 'Komorebi is not running.' }
    $state = & $komorebic state | ConvertFrom-Json
    $template = [IO.File]::ReadAllText($barTemplate)
    if (-not ($template -match '"index":\s*0')) { throw "$barTemplate must contain `"index`": 0" }
    $count = @($state.monitors.elements).Count
    for ($i = 0; $i -lt $count; $i++) {
        $path = Join-Path $PSScriptRoot "komorebi.bar.monitor$i.json"
        [IO.File]::WriteAllText($path, ($template -replace '"index":\s*0', "`"index`": $i"))
        Start-Process -FilePath $barExe -ArgumentList ('--config "{0}"' -f $path) -WindowStyle Hidden
    }
}

if ($RestartBars) {
    Get-Process -Name komorebi-bar -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Bars
    return
}

$running = Get-Process -Name glazewm, komorebi, komorebi-bar, whkd -ErrorAction SilentlyContinue
if ($running) {
    throw ('Exit these first; nothing was stopped: ' + ($running.ProcessName -join ', '))
}

if (-not $AutoHotkey) {
    $ahkOnPath = Get-Command AutoHotkey64.exe, AutoHotkey.exe -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    $candidates = @(
        if ($ahkOnPath) {
            Join-Path (Split-Path -Parent $ahkOnPath.Source) '..\apps\autohotkey\current\v2\AutoHotkey64.exe'
        }
        Join-Path $env:ProgramFiles 'AutoHotkey\v2\AutoHotkey64.exe'
        if ($ahkOnPath) { $ahkOnPath.Source }
    )
    $AutoHotkey = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    if (-not $AutoHotkey) {
        throw 'AutoHotkey v2 not found. Pass -AutoHotkey with the path to AutoHotkey64.exe.'
    }
}
$AutoHotkey = (Resolve-Path -LiteralPath $AutoHotkey).Path

$hotkeys = Join-Path $PSScriptRoot 'hotkeys.ahk'
$required = @($hotkeys, $config, $komorebic)
if (-not $NoBar) { $required += $barTemplate, $barExe }
foreach ($file in $required) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing $file" }
}

$validate = Start-Process -FilePath $AutoHotkey -ArgumentList ('/Validate /ErrorStdOut "{0}"' -f $hotkeys) -Wait -PassThru
if ($validate.ExitCode -ne 0) { throw "AutoHotkey could not validate $hotkeys" }

$previousConfigHome = $env:KOMOREBI_CONFIG_HOME
try {
    $env:KOMOREBI_CONFIG_HOME = $PSScriptRoot
    Start-Process -FilePath $komorebiExe -ArgumentList ('--config="{0}"' -f $config), '--clean-state' -WindowStyle Hidden
    $deadline = (Get-Date).AddSeconds(15)
    do {
        Start-Sleep -Milliseconds 250
        $ready = Test-Komorebi
    } until ($ready -or (Get-Date) -gt $deadline)
    if (-not $ready) { throw 'Komorebi failed to start.' }

    try {
        if (-not $NoBar) { Start-Bars }
        Start-Process -FilePath $AutoHotkey -ArgumentList ('"{0}" "{1}" "{2}"' -f $hotkeys, $komorebic, $config)
    } catch {
        & $komorebic stop --bar
        throw
    }
} finally {
    $env:KOMOREBI_CONFIG_HOME = $previousConfigHome
}
"Komorebi $((& $komorebic --version)[0]) from $binDir"
