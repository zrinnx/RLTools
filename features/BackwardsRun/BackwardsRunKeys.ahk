; ============================================================================
;  BackwardsRunKeys - the keys of Backwards Run, as a small program of its own (BackwardsRun.ahk starts and stops it).
;  Why on its own (2026-12-08): inside RLTools the S keys had to wait for whatever RLTools was doing (reading the
;  screen, drawing). When that took too long, Windows let the "S up" through unseen, and W + Down stayed held: you
;  kept running backwards until S was double-tapped again (user). Here nothing else runs.
;    double-tap S (within 200 ms) -> tap W, hold W, tap Up, hold Down.  Letting go of S, pressing W, leaving Roblox
;    or starting to type ends it. A single S is a normal S. A check every 20 ms lets go of everything if an "S up"
;    was ever missed.
;  Started with RLTools' window as its argument. Messages: it sends 0x8011 (its window) there; RLTools sends
;  0x8012 (0 = go, else paused: off, typing, suspended, boxing) and 0x8013 (exit). It ends by itself with RLTools.
; ============================================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
SendMode "Input"
ProcessSetPriority "High"
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"

global BKHost := A_Args.Length ? Integer(A_Args[1]) : 0
global BKPaused := true, BKTyping := false, BKHeld := false, BKActive := false, BKTapAt := 0, BKMiss := 0
if !DllCall("IsWindow", "ptr", BKHost)
    ExitApp
OnExit((*) => BKDrop())
OnMessage(0x8012, BKState)
OnMessage(0x8013, (*) => ExitApp())
DllCall("PostMessage", "ptr", BKHost, "uint", 0x8011, "ptr", A_ScriptHwnd, "ptr", 0)
SetTimer () => DllCall("IsWindow", "ptr", BKHost) ? 0 : ExitApp(), 500

BKState(wParam, *) {
    global BKPaused := wParam != 0, BKTyping := false     ; (RLTools' word on typing counts: it's in wParam too)
    if BKPaused
        BKDrop()
    return 0
}
BKRoblox() => WinActive("ahk_group Roblox")
; Win / Ctrl / Alt + S belong to Windows and other apps; Shift is fine (sprint)
BKMods() => GetKeyState("LWin", "P") || GetKeyState("RWin", "P") || GetKeyState("Ctrl", "P") || GetKeyState("Alt", "P")
BKCan() => !BKPaused && !BKTyping && BKRoblox() && !BKMods()

; chat / the Gate box: seen here at once, RLTools tells the rest (a click ends typing)
#HotIf BKRoblox()
~/:: {
    global BKTyping := true
    BKDrop()
}
~Enter::
~NumpadEnter::
~Esc Up:: {
    global BKTyping := false
}

#HotIf BKHeld || BKCan()
$*s:: {
    Critical
    global BKHeld, BKActive, BKTapAt, BKMiss := 0
    if BKHeld                                        ; key repeat while held
        return
    BKHeld := true
    SetTimer BKWatch, 20
    if BKTapAt && A_TickCount - BKTapAt < 200 {
        BKTapAt := 0, BKActive := true
        Send "{w down}"
        Send "{w up}"
        Send "{w down}"
        Send "{Up}"
        Send "{Down down}"
    } else {
        BKTapAt := A_TickCount
        Send "{s down}"
    }
}

#HotIf BKHeld
$*s up:: {
    Critical
    BKDrop()
}

; W ends it (user, 2026-12-08): you walk forwards, W is yours again
#HotIf BKActive
$*w:: {
    Critical
    BKStop()
    Send "{w down}"                                  ; (your own W up goes through as normal)
}
#HotIf

; ends the run, S may still be held
BKStop() {
    global BKActive
    if !BKActive
        return
    BKActive := false
    Send "{w up}"
    Send "{Down up}"
}

; lets go of everything
BKDrop() {
    global BKHeld
    SetTimer BKWatch, 0
    if BKActive
        BKStop()
    else if BKHeld
        Send "{s up}"
    BKHeld := false
}

BKWatch() {
    Critical
    global BKMiss := GetKeyState("s", "P") && BKRoblox() ? 0 : BKMiss + 1
    if BKHeld && BKMiss >= 2
        BKDrop()
}
