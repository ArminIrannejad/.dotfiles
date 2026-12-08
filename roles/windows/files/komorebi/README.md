# Komorebi trial (opt-in)

This setup is separate from the GlazeWM role. It doesn't write to `.glzr`, change
YASB or existing AutoHotkey scripts, or install anything at login.

1. Have Komorebi (`komorebi.exe`, `komorebic.exe`, `komorebi-bar.exe`) and
   AutoHotkey v2 installed. The launcher uses the `komorebic` and bar from the
   same build as the `komorebi.exe` on `PATH`, so a mix of Scoop's stable and
   nightly packages is fine. For a non-standard AutoHotkey location, pass
   `-AutoHotkey 'C:\path\to\AutoHotkey64.exe'`.
2. From the repo root in WSL, copy to a **new** Windows-local folder. `mkdir`
   fails if the destination already exists; update it manually if needed.

   ```bash
   local_appdata=$(powershell.exe -NoProfile -Command '$env:LOCALAPPDATA' | tr -d '\r')
   dest="$(wslpath "$local_appdata")/dotfiles-komorebi"
   mkdir "$dest" && cp roles/windows/files/komorebi/{*.json,*.ahk,*.ps1} "$dest/"
   ```

3. Exit GlazeWM and YASB from the tray first (also exit any old `whkd` session).
   Start from Windows PowerShell:

   ```powershell
   & "$env:LOCALAPPDATA\dotfiles-komorebi\Start-Komorebi.ps1"
   ```

4. To go back, press **Alt+Shift+E** or use **Stop Komorebi and bars** in the
   *Dotfiles Komorebi hotkeys* tray menu. Then start GlazeWM as usual.

## Keys

[`hotkeys.ahk`](hotkeys.ahk) uses the GlazeWM key syntax and resolves keys the
same way GlazeWM does, so both Programmer Dvorak setups send matching chords:
the keyboard firmware layer, or a normal keyboard with `real-prog-dvorak.ahk`.

- `Alt+H/J/K/L` or arrows: focus. Add Shift to move a window.
- Hold `Alt` on the base row (`+ [ { ( & = ) } ] *`) to focus workspaces `1–0`.
  On the shift layer (digits), `Alt` moves the window there and follows it.
- `` Alt+` ``: previous workspace on the current monitor.
- `Alt+Shift+A/S`: move the workspace to the previous/next monitor.
- `Alt+R`: resize mode, using GlazeWM's keys: `L`/Left narrower, `H`/Right
  wider, `K`/Up taller, `J`/Down shorter. Esc or Enter exits.
- `Alt+Shift+Space`: float/tile. `Alt+F`: monocle. `Alt+M`: minimize. `Alt+Q`: close.
- `Alt+Enter/E/B/Y`: Windows Terminal, Explorer, Brave, or YouTube.
- `Alt+Shift+P`: pause/resume hotkeys. `Alt+Shift+R`: reload the WM JSON.
  `Alt+Shift+W`: retile. `Alt+Shift+B`: restart the bars.

Not ported: `Alt+V` and launch-time tiling-direction toggles (BSP decides splits),
and `Alt+T` (Komorebi only has a float toggle, on `Alt+Shift+Space`).

If a chord does nothing, run `debug-keys.ahk` from the same folder, press the
chord, and check `debug-keys.log`. For 2 minutes it logs only keys pressed
while Alt is held, as Windows receives them.

## Workspaces and bars

Workspaces `1–0` start on the primary monitor. A second monitor starts on a
placeholder workspace `·`; move numbered workspaces there with `Alt+Shift+A/S`.

Every monitor gets a bar styled after Omarchy's Waybar: workspaces on the left
(empty ones hidden unless focused), day and time in the center, CPU and battery
on the right. Tokyo Night colors, JetBrainsMono Nerd Font. If the bar overlaps
windows at your display scale, adjust `monitor.work_area_offset.top` in
`komorebi.bar.json` and press `Alt+Shift+B`.
