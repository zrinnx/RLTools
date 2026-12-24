#Requires AutoHotkey v2.0
#SingleInstance Off
#Include %A_LineFile%\..\..\..\core\OneOnly.ahk
#Include %A_LineFile%\..\RebindLogic.ahk
OnError((*) => ExitApp(1))
#NoTrayIcon
SendMode "Input"
SendLevel 1
ProcessSetPriority "High"
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"

global RRHost := A_Args.Length ? Integer(A_Args[1]) : 0, RRIni := A_Args.Length > 1 ? A_Args[2] : ""
global RRPaused := true, RRList := [], RRHeld := Map()
if !DllCall("IsWindow", "ptr", RRHost)
    ExitApp
OnExit((*) => RRDrop())
OnMessage(0x8032, RRState)
OnMessage(0x8033, (*) => ExitApp())
OnMessage(0x8034, (*) => (RRLoad(), 0))
RRLoad()
DllCall("PostMessage", "ptr", RRHost, "uint", 0x8031, "ptr", A_ScriptHwnd, "ptr", 0)
SetTimer () => DllCall("IsWindow", "ptr", RRHost) ? 0 : ExitApp(), 500
SetTimer RRCheck, 50

RRLoad() {
    global RRList
    RRDrop()
    HotIfWinActive "ahk_group Roblox"
    for r in RRList
        try Hotkey("*" r.from, "Off"), Hotkey("*" r.from " up", "Off")
    RRList := RRIni = "" ? [] : RBParse(IniRead(RRIni, "Rebinds", "List", ""))
    for r in RRList
        try Hotkey("*" r.from, RRDown.Bind(r), "On I1"), Hotkey("*" r.from " up", RRUp.Bind(r), "On I1")
    HotIfWinActive
    Suspend RRPaused
}
RRState(wParam, *) {
    global RRPaused := wParam != 0
    if RRPaused
        RRDrop()
    Suspend RRPaused
    return 0
}
RRDown(r, *) {
    if RRPaused
        return
    RRHeld[r.to] := r.from
    Send "{Blind}{" r.to " DownR}"
}
RRUp(r, *) {
    if RRHeld.Has(r.to) && RRHeld[r.to] = r.from
        RRHeld.Delete(r.to), Send("{Blind}{" r.to " Up}")
}
RRCheck() {
    if !RRHeld.Count
        return
    if !WinActive("ahk_group Roblox")
        return RRDrop()
    for to, from in RRHeld.Clone()
        if !GetKeyState(from, "P")
            RRHeld.Delete(to), Send("{Blind}{" to " Up}")
}
RRDrop() {
    global RRHeld
    for to in RRHeld
        Send "{" to " Up}"
    RRHeld := Map()
}
