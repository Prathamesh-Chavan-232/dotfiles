; Window-management hotkeys for plain Windows (no tiling WM).
; Adds only these two shortcuts; every other Windows shortcut is untouched.
;
;   Win+M      minimize ONLY the active window, whatever its state
;              (maximized, snapped or floating). Win+Shift+M still restores.
;   Win+Alt+S  swap the active window's position/size with the window you
;              would Alt+Tab to (the next one down in z-order). Maximized
;              state swaps too, and it works across monitors.
;
; Setup (AutoHotkey v2):
;   winget install AutoHotkey.AutoHotkey
; Run it straight from the repo (like wezterm.lua) by double-clicking
;   \\wsl.localhost\Ubuntu\home\prath\coding\dotfiles\windows\autohotkey\window-keys.ahk
; Start at login: Win+R -> shell:startup, and create a shortcut there to that
; same path. (Opening a \\wsl.localhost path boots WSL; if that is slow at
; login, copy the script to a Windows folder and point the shortcut there.)
;
; Limitation: windows running as administrator can't be moved/minimized from a
; non-admin script (Windows UIPI); they are left alone.

#Requires AutoHotkey v2.0
#SingleInstance Force
A_IconTip := "window-keys: Win+M minimize, Win+Alt+S swap"

#m::MinimizeActive()
#!s::SwapWithNext()

MinimizeActive() {
    hwnd := WinExist("A")
    if !hwnd || IsShellWindow(hwnd)
        return
    try WinMinimize hwnd
}

SwapWithNext() {
    a := WinExist("A")
    if !a || !IsSwapCandidate(a)
        return
    ; WinGetList is ordered topmost -> bottommost, so the first other candidate
    ; is the window Alt+Tab would switch to.
    b := 0
    for hwnd in WinGetList() {
        if hwnd != a && IsSwapCandidate(hwnd) {
            b := hwnd
            break
        }
    }
    if !b
        return

    ; Per-monitor-v2 DPI awareness so all coordinates are physical pixels,
    ; otherwise mixed-scaling monitors give mismatched rects.
    oldCtx := DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")
    try {
        rectA := VisibleRect(a), rectB := VisibleRect(b)
        maxA := WinGetMinMax(a) = 1, maxB := WinGetMinMax(b) = 1
        Place(a, rectB, maxB, maxA)
        Place(b, rectA, maxA, maxB)
        WinActivate a
    } finally {
        DllCall("SetThreadDpiAwarenessContext", "ptr", oldCtx, "ptr")
    }
}

; Put hwnd where `target` (a visible rect) is, maximizing it if the window that
; used to be there was maximized.
Place(hwnd, target, maximize, isMaximized) {
    if isMaximized
        WinRestore hwnd
    MoveToVisible(hwnd, target)
    if maximize
        WinMaximize hwnd
}

; Move so the window's *visible* frame matches target. Windows 10/11 windows
; have invisible resize borders, which differ per app, so compensate for them.
MoveToVisible(hwnd, t) {
    ; Second pass: per-monitor-DPI apps resize themselves when they land on a
    ; monitor with different scaling, so re-apply after that settles.
    loop 2 {
        o := WindowRect(hwnd), v := VisibleRect(hwnd)
        x := t.l - (v.l - o.l)
        y := t.t - (v.t - o.t)
        w := (t.r - t.l) + (v.l - o.l) + (o.r - v.r)
        h := (t.b - t.t) + (v.t - o.t) + (o.b - v.b)
        ; SWP_NOZORDER | SWP_NOACTIVATE
        DllCall("SetWindowPos", "ptr", hwnd, "ptr", 0, "int", x, "int", y, "int", w, "int", h, "uint", 0x14)
    }
}

WindowRect(hwnd) {
    buf := Buffer(16, 0)
    DllCall("GetWindowRect", "ptr", hwnd, "ptr", buf)
    return RectFrom(buf)
}

; DWMWA_EXTENDED_FRAME_BOUNDS = the frame you actually see (no invisible borders)
VisibleRect(hwnd) {
    buf := Buffer(16, 0)
    if DllCall("dwmapi\DwmGetWindowAttribute", "ptr", hwnd, "uint", 9, "ptr", buf, "uint", 16) != 0
        return WindowRect(hwnd)
    return RectFrom(buf)
}

RectFrom(buf) {
    return {l: NumGet(buf, 0, "int"), t: NumGet(buf, 4, "int")
          , r: NumGet(buf, 8, "int"), b: NumGet(buf, 12, "int")}
}

IsShellWindow(hwnd) {
    try cls := WinGetClass(hwnd)
    catch
        return true
    return cls = "Progman" || cls = "WorkerW"
        || cls = "Shell_TrayWnd" || cls = "Shell_SecondaryTrayWnd"
}

; Roughly "would this show up in Alt+Tab": visible (WinGetList already skips
; hidden windows), titled, not minimized, not a tool/owned popup, not cloaked
; (UWP background windows and windows on other virtual desktops are cloaked).
IsSwapCandidate(hwnd) {
    try {
        if IsShellWindow(hwnd) || WinGetTitle(hwnd) = "" || WinGetMinMax(hwnd) = -1
            return false
        ex := WinGetExStyle(hwnd)
        if ex & 0x80 || ex & 0x08000000          ; WS_EX_TOOLWINDOW, WS_EX_NOACTIVATE
            return false
        if DllCall("GetWindow", "ptr", hwnd, "uint", 4, "ptr") && !(ex & 0x40000)  ; owned && !WS_EX_APPWINDOW
            return false
        cloaked := 0
        DllCall("dwmapi\DwmGetWindowAttribute", "ptr", hwnd, "uint", 14, "int*", &cloaked, "uint", 4)
        return !cloaked
    }
    return false
}
