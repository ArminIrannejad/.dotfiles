#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent

; Hides the Windows taskbar on every monitor. Auto-hide is switched on while
; this runs so no screen space is reserved. Win+T docks the taskbar normally
; until you press it again. Quitting from the tray restores the previous
; auto-hide setting and shows the taskbar again.

ABM_GETSTATE := 0x4
ABM_SETSTATE := 0xA
ABS_AUTOHIDE := 0x1
TASKBARS := ["ahk_class Shell_TrayWnd", "ahk_class Shell_SecondaryTrayWnd"]

originalState := AppBarState()
AppBarState(originalState | ABS_AUTOHIDE)
HideTaskbars()
; Explorer shows the taskbar again on some events, so keep hiding it.
SetTimer(HideTaskbars, 500)
OnExit(Restore)
A_IconTip := "Taskbar hidden (Win+T to show, quit to restore)"
hidden := true

; Win+T normally cycles taskbar buttons, which is useless while it is hidden.
#t::ToggleTaskbars()

ToggleTaskbars() {
    global hidden := !hidden
    if hidden {
        AppBarState(originalState | ABS_AUTOHIDE)
        HideTaskbars()
        SetTimer(HideTaskbars, 500)
    } else {
        ; Turn auto-hide off too, otherwise the taskbar stays slid off screen.
        SetTimer(HideTaskbars, 0)
        ShowTaskbars()
        AppBarState(originalState & ~ABS_AUTOHIDE)
    }
}

; ShowWindowAsync never waits on Explorer, so a busy Explorer can't stall the
; script long enough for Windows to drop its keyboard hook (Win+T).
HideTaskbars() {
    for title in TASKBARS {
        for hwnd in WinGetList(title)
            DllCall("ShowWindowAsync", "Ptr", hwnd, "Int", 0)
    }
}

ShowTaskbars() {
    DetectHiddenWindows(true)
    for title in TASKBARS {
        for hwnd in WinGetList(title)
            DllCall("ShowWindowAsync", "Ptr", hwnd, "Int", 8)
    }
}

Restore(*) {
    SetTimer(HideTaskbars, 0)
    ShowTaskbars()
    AppBarState(originalState)
}

; Reads the taskbar state, or sets it when a value is passed.
AppBarState(state?) {
    DetectHiddenWindows(true)
    data := Buffer(A_PtrSize = 8 ? 48 : 36, 0)
    NumPut("UInt", data.Size, data, 0)
    NumPut("Ptr", WinExist("ahk_class Shell_TrayWnd"), data, A_PtrSize = 8 ? 8 : 4)
    if !IsSet(state)
        return DllCall("Shell32\SHAppBarMessage", "UInt", ABM_GETSTATE, "Ptr", data, "UPtr")
    NumPut("Ptr", state, data, data.Size - A_PtrSize)
    DllCall("Shell32\SHAppBarMessage", "UInt", ABM_SETSTATE, "Ptr", data, "UPtr")
}
