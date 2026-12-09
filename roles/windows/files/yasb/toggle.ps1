# Show or hide YASB. YASB 1.8's hide-bar leaves the work area reserved,
# so release it on hide and restore it on show.

$ErrorActionPreference = 'Stop'
Add-Type @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;

public static class YasbAppBar {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }

    [StructLayout(LayoutKind.Sequential)]
    public struct APPBARDATA {
        public int cbSize;
        public IntPtr hWnd;
        public uint uCallbackMessage;
        public uint uEdge;
        public RECT rc;
        public IntPtr lParam;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct MONITORINFO {
        public int cbSize;
        public RECT rcMonitor, rcWork;
        public uint dwFlags;
    }

    delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr lParam);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr hWnd, StringBuilder s, int n);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr hWnd, out RECT r);
    [DllImport("user32.dll")] static extern IntPtr MonitorFromWindow(IntPtr hWnd, uint flags);
    [DllImport("user32.dll")] static extern bool GetMonitorInfo(IntPtr hMon, ref MONITORINFO mi);
    [DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr ctx);
    [DllImport("shell32.dll")] static extern UIntPtr SHAppBarMessage(uint msg, ref APPBARDATA data);

    const uint ABM_NEW = 0, ABM_REMOVE = 1, ABM_SETPOS = 3, ABE_TOP = 1;

    public static List<IntPtr> Bars() {
        var bars = new List<IntPtr>();
        EnumWindows((h, _) => {
            var s = new StringBuilder(64);
            GetWindowText(h, s, s.Capacity);
            if (s.ToString() == "YasbBar") bars.Add(h);
            return true;
        }, IntPtr.Zero);
        return bars;
    }

    static APPBARDATA Data(IntPtr h) {
        var d = new APPBARDATA();
        d.cbSize = Marshal.SizeOf(d);
        d.hWnd = h;
        d.uEdge = ABE_TOP;
        return d;
    }

    public static void Remove(IntPtr h) {
        var d = Data(h);
        SHAppBarMessage(ABM_REMOVE, ref d);
    }

    static RECT MonitorRect(IntPtr h) {
        var mi = new MONITORINFO();
        mi.cbSize = Marshal.SizeOf(mi);
        if (!GetMonitorInfo(MonitorFromWindow(h, 2), ref mi))
            throw new InvalidOperationException("Could not read the YASB monitor bounds.");
        return mi.rcMonitor;
    }

    static RECT WindowRect(IntPtr h) {
        RECT rect;
        if (!GetWindowRect(h, out rect))
            throw new InvalidOperationException("Could not read the YASB bar bounds.");
        return rect;
    }

    // Reserve from the monitor top to the bottom of the inset bar.
    public static void Reserve(IntPtr h) {
        var previous = SetThreadDpiAwarenessContext(new IntPtr(-4)); // per-monitor v2
        try {
            var d = Data(h);
            d.rc = MonitorRect(h);
            d.rc.Bottom = WindowRect(h).Bottom;
            SHAppBarMessage(ABM_NEW, ref d);
            SHAppBarMessage(ABM_SETPOS, ref d);
        } finally {
            SetThreadDpiAwarenessContext(previous);
        }
    }
}
"@

$bars = [YasbAppBar]::Bars()
if (-not $bars) { exit }

if ($bars | Where-Object { [YasbAppBar]::IsWindowVisible($_) }) {
    $bars | ForEach-Object { [YasbAppBar]::Remove($_) }
    yasbc hide-bar | Out-Null
} else {
    $bars | ForEach-Object { [YasbAppBar]::Reserve($_) }
    yasbc show-bar | Out-Null
}
