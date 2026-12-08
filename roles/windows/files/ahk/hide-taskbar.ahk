#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent

; Hides the Windows taskbar on every monitor. Auto-hide is switched on while
; this runs so no screen space is reserved. Win+T shows the taskbar until you
; press it again. Quitting from the tray restores the previous auto-hide
; setting and shows the taskbar again.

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
        HideTaskbars()
        SetTimer(HideTaskbars, 500)
    } else {
        SetTimer(HideTaskbars, 0)
        ShowTaskbars()
    }
}

HideTaskbars() {
    for title in TASKBARS {
        for hwnd in WinGetList(title)
            WinHide(hwnd)
    }
}

ShowTaskbars() {
    DetectHiddenWindows(true)
    for title in TASKBARS {
        for hwnd in WinGetList(title)
            WinShow(hwnd)
    }
    ; With auto-hide on, activating the taskbar slides it into view.
    try WinActivate("ahk_class Shell_TrayWnd")
}

Restore(*) {
    SetTimer(HideTaskbars, 0)
    DetectHiddenWindows(true)
    AppBarState(originalState)
    ShowTaskbars()
}

; Reads the taskbar state, or sets it when a value is passed.
AppBarState(state?) {
    data := Buffer(A_PtrSize = 8 ? 48 : 36, 0)
    NumPut("UInt", data.Size, data, 0)
    NumPut("Ptr", WinExist("ahk_class Shell_TrayWnd"), data, A_PtrSize = 8 ? 8 : 4)
    if !IsSet(state)
        return DllCall("Shell32\SHAppBarMessage", "UInt", ABM_GETSTATE, "Ptr", data, "UPtr")
    NumPut("Ptr", state, data, data.Size - A_PtrSize)
    DllCall("Shell32\SHAppBarMessage", "UInt", ABM_SETSTATE, "Ptr", data, "UPtr")
}
