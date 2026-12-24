#Requires AutoHotkey v2.0
#SingleInstance Off
#Include %A_LineFile%\..\..\..\core\OneOnly.ahk
OnError((*) => ExitApp(1))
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
    global BKPaused := wParam != 0, BKTyping := false
    if BKPaused
        BKDrop()
    return 0
}
BKRoblox() => WinActive("ahk_group Roblox")
BKMods() => GetKeyState("LWin", "P") || GetKeyState("RWin", "P") || GetKeyState("Ctrl", "P") || GetKeyState("Alt", "P")
BKCan() => !BKPaused && !BKTyping && BKRoblox() && !BKMods()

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
    if BKHeld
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

#HotIf BKActive
$*w:: {
    Critical
    BKStop()
    Send "{w down}"
}
#HotIf

BKStop() {
    global BKActive
    if !BKActive
        return
    BKActive := false
    Send "{w up}"
    Send "{Down up}"
}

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
