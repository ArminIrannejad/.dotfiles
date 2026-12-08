#Requires AutoHotkey v2.0
#SingleInstance Force

; Started by Start-Komorebi.ps1 with the komorebic.exe that matches the running
; komorebi.exe, plus the komorebi.json path.
komorebic := A_Args.Length >= 1 ? A_Args[1] : "komorebic.exe"
config := A_Args.Length >= 2 ? A_Args[2] : A_ScriptDir "\komorebi.json"
launcher := A_ScriptDir "\Start-Komorebi.ps1"

; Keys use GlazeWM syntax and resolve like GlazeWM (named keys or a literal on
; the active layout), so the Programmer Dvorak layers send the same chords.
; Hotkeys are registered with Windows, so keys sent by real-prog-dvorak.ahk work.
defaultMode := [
    [["alt+h", "alt+left"], "focus left"],
    [["alt+l", "alt+right"], "focus right"],
    [["alt+k", "alt+up"], "focus up"],
    [["alt+j", "alt+down"], "focus down"],
    [["alt+shift+h", "alt+shift+left"], "move left"],
    [["alt+shift+l", "alt+shift+right"], "move right"],
    [["alt+shift+k", "alt+shift+up"], "move up"],
    [["alt+shift+j", "alt+shift+down"], "move down"],
    [["alt+r"], SetMode.Bind("resize")],
    [["alt+shift+p"], SetMode.Bind("pause")],
    [["alt+shift+space"], "toggle-float"],
    [["alt+f"], "toggle-monocle"],
    [["alt+m"], "minimize"],
    [["alt+q"], "close"],
    [["alt+shift+e"], StopWM],
    [["alt+shift+r"], Format('replace-configuration "{1}"', config)],
    [["alt+shift+w"], "retile"],
    [["alt+``"], "focus-last-workspace"],
    [["alt+shift+a"], "cycle-move-workspace-to-monitor previous"],
    [["alt+shift+s"], "cycle-move-workspace-to-monitor next"],
    [["alt+enter"], Launch.Bind("wt -f")],
    [["alt+e"], Launch.Bind("explorer")],
    [["alt+b"], Launch.Bind("brave")],
    [["alt+y"], Launch.Bind("brave.exe --new-tab https://www.youtube.com")],
    [["alt+shift+b"], RestartBars]
]
; GlazeWM: the base row (+ [ { ( & = ) } ] *) focuses 1-0; the shift layer's
; digits move the window there and follow it.
focusKeys := ["alt+shift+oem_plus", "alt+[", "alt+shift+[", "alt+shift+9", "alt+shift+7",
    "alt+oem_plus", "alt+shift+0", "alt+shift+oem_close_brackets", "alt+oem_close_brackets", "alt+shift+8"]
for index, key in focusKeys {
    workspace := Mod(index, 10)
    defaultMode.Push([[key], "focus-named-workspace " workspace])
    defaultMode.Push([["alt+" workspace], "move-to-named-workspace " workspace])
}

; Like GlazeWM binding modes: while a mode is active, only its bindings work.
modes := Map(
    "", defaultMode,
    "resize", [
        [["l", "left"], "resize-axis horizontal decrease"],
        [["h", "right"], "resize-axis horizontal increase"],
        [["k", "up"], "resize-axis vertical increase"],
        [["j", "down"], "resize-axis vertical decrease"],
        [["escape", "enter"], SetMode.Bind("")]
    ],
    "pause", [
        [["alt+shift+p"], SetMode.Bind("")]
    ]
)

actions := Map()
actions.CaseSense := "Off"
for mode, bindings in modes {
    for binding in bindings {
        for keys in binding[1] {
            name := HotkeyName(keys)
            if !actions.Has(name)
                actions[name] := Map()
            actions[name][mode] := binding[2]
        }
    }
}
for name in actions
    Hotkey(name, Dispatch, "Off")

currentMode := ""
SetMode("")

A_IconTip := "Dotfiles Komorebi hotkeys"
A_TrayMenu.Add()
A_TrayMenu.Add("Restart bars", RestartBars)
A_TrayMenu.Add("Stop Komorebi and bars", StopWM)

Dispatch(thisHotkey) {
    action := actions[thisHotkey].Get(currentMode, "")
    if action is String
        WM(action)
    else
        action()
}

SetMode(mode, *) {
    global currentMode := mode
    for name, byMode in actions
        Hotkey(name, , byMode.Has(mode) ? "On" : "Off")
    ToolTip(mode = "resize" ? "Resize: H/J/K/L or arrows · Esc/Enter to exit"
        : mode = "pause" ? "Komorebi hotkeys paused · Alt+Shift+P to resume" : "")
}

WM(command) {
    ; Start komorebic directly: no PowerShell/cmd per keypress.
    Run(Format('"{1}" {2}', komorebic, command), , "Hide")
}

Launch(target, *) {
    try Run(target)
    catch as err
        TrayTip("Could not start " target, err.Message)
}

RestartBars(*) {
    Run(Format('powershell.exe -NoProfile -WindowStyle Hidden -File "{1}" -RestartBars', launcher), , "Hide")
}

StopWM(*) {
    ToolTip()
    if RunWait(Format('"{1}" stop --bar', komorebic), , "Hide") = 0
        ExitApp()
    MsgBox("Could not stop Komorebi. Run 'komorebic stop --bar' in PowerShell.")
}

HotkeyName(binding) {
    static modifiers := Map(
        "alt", "!", "menu", "!", "lalt", "<!", "lmenu", "<!", "ralt", ">!", "rmenu", ">!",
        "shift", "+", "lshift", "<+", "rshift", ">+",
        "ctrl", "^", "control", "^", "lctrl", "<^", "rctrl", ">^",
        "win", "#", "lwin", "<#", "rwin", ">#")
    parts := StrSplit(binding, "+")
    prefix := ""
    loop parts.Length - 1 {
        part := StrLower(Trim(parts[A_Index]))
        if !modifiers.Has(part)
            throw ValueError("Unknown modifier '" part "' in " binding)
        prefix .= modifiers[part]
    }
    return prefix Format("vk{:02X}", KeyVk(Trim(parts[parts.Length]), binding))
}

KeyVk(key, binding) {
    static named := Map(
        "space", 0x20, "tab", 0x09, "enter", 0x0D, "return", 0x0D, "escape", 0x1B,
        "backspace", 0x08, "delete", 0x2E, "left", 0x25, "up", 0x26, "right", 0x27, "down", 0x28,
        "oem_semicolon", 0xBA, "oem_plus", 0xBB, "oem_comma", 0xBC, "oem_minus", 0xBD,
        "oem_period", 0xBE, "oem_question", 0xBF, "oem_tilde", 0xC0, "oem_open_brackets", 0xDB,
        "oem_pipe", 0xDC, "oem_close_brackets", 0xDD, "oem_quotes", 0xDE)
    lower := StrLower(key)
    if named.Has(lower)
        return named[lower]
    if RegExMatch(lower, "^[a-z0-9]$")
        return Ord(StrUpper(lower))
    if RegExMatch(lower, "^f([1-9]|1[0-9]|2[0-4])$", &match)
        return 0x6F + match[1]
    ; Like GlazeWM: a literal must exist on the active layout without Shift/AltGr.
    if StrLen(key) = 1 {
        layout := DllCall("GetKeyboardLayout", "UInt", 0, "Ptr")
        scan := DllCall("VkKeyScanExW", "UShort", Ord(key), "Ptr", layout, "Short")
        if scan != -1 && (scan >> 8) = 0
            return scan & 0xFF
    }
    throw ValueError("Unknown key '" key "' in " binding)
}
