# BSP-like tiling for GlazeWM: whenever a tiled window is opened or focused,
# point its next split along its longest side (wide = side by side,
# tall = stacked). Alt+V still overrides until focus moves.
$created = $false
$instance = [Threading.Mutex]::new($true, 'Local\Dotfiles.GlazeAutotile', [ref]$created)
if (-not $created) { return }

$glaze = (Get-Command glazewm.exe -ErrorAction Stop).Source

function Set-Split($window) {
    if ($window.type -ne 'window' -or $window.state.type -ne 'tiling') { return }
    $direction = if ($window.width -ge $window.height) { 'horizontal' } else { 'vertical' }
    & $glaze command --id $window.id set-tiling-direction $direction | Out-Null
}

try {
    # The subscription ends when GlazeWM exits, so retry across restarts.
    while (Get-Process glazewm -ErrorAction SilentlyContinue) {
        & $glaze sub -e window_managed focus_changed | ForEach-Object {
            try {
                $event = ($_ | ConvertFrom-Json).data
                if ($event.managedWindow) { Set-Split $event.managedWindow }
                elseif ($event.focusedContainer) { Set-Split $event.focusedContainer }
            } catch {}
        }
        Start-Sleep -Seconds 2
    }
} finally {
    $instance.ReleaseMutex()
    $instance.Dispose()
}
