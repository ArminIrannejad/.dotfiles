#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent

; Opt-in for 2 minutes: logs only keys pressed while Alt is held, as Windows
; sees them (after firmware or real-prog-dvorak.ahk), to debug-keys.log.
logFile := FileOpen(A_ScriptDir "\debug-keys.log", "w")
logFile.WriteLine("time`tevent`tvk`tsc`tinjected`tmods (A=Alt S=Shift C=Ctrl W=Win)")
callback := CallbackCreate(OnKey, "F", 3)
hook := DllCall("SetWindowsHookEx", "Int", 13, "Ptr", callback
    , "Ptr", DllCall("GetModuleHandle", "Ptr", 0, "Ptr"), "UInt", 0, "Ptr")
OnExit(Unhook)
SetTimer(() => ExitApp(), -120000)
TrayTip("Logging Alt chords for 2 minutes", "debug-keys.log")

OnKey(nCode, wParam, lParam) {
    if nCode = 0 && Down(0x12) {
        vk := NumGet(lParam, 0, "UInt"), sc := NumGet(lParam, 4, "UInt"), flags := NumGet(lParam, 8, "UInt")
        mods := (Down(0x12) ? "A" : "") (Down(0x10) ? "S" : "") (Down(0x11) ? "C" : "")
            . (Down(0x5B) || Down(0x5C) ? "W" : "")
        logFile.WriteLine(Format("{1}`t{2}`t0x{3:02X}`t0x{4:02X}`t{5}`t{6}", A_TickCount
            , (flags & 0x80) ? "up" : "down", vk, sc, (flags & 0x10) ? "yes" : "no", mods))
        logFile.Read(0)
    }
    return DllCall("CallNextHookEx", "Ptr", 0, "Int", nCode, "Ptr", wParam, "Ptr", lParam, "Ptr")
}

Down(vk) => DllCall("GetAsyncKeyState", "Int", vk, "Short") < 0

Unhook(*) {
    DllCall("UnhookWindowsHookEx", "Ptr", hook)
    logFile.Close()
}
