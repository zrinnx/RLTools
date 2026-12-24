#Requires AutoHotkey v2.0
#SingleInstance Off
#Include %A_LineFile%\..\..\..\core\OneOnly.ahk
#NoTrayIcon
#Warn All, Off
OnError((*) => ExitApp(1))
CoordMode "Mouse", "Screen"
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
#Include %A_LineFile%\..\..\..\core\Eye.ahk
#Include %A_LineFile%\..\..\ManaOverlay\ManaLevel.ahk
#Include %A_LineFile%\..\BackfireLogic.ahk
global BRHost := A_Args.Length ? Integer(A_Args[1]) : 0
global BRS := "", BRMana := -1, BRManaAt := 0, BRDown := Map("L", false, "R", false)
if !DllCall("IsWindow", "ptr", BRHost)
    ExitApp
ProcessSetPriority "AboveNormal"
DllCall("winmm\timeBeginPeriod", "uint", 1)
OnMessage(0x4A, BRTake)
OnMessage(0x80B2, (*) => ExitApp())
DllCall("PostMessage", "ptr", BRHost, "uint", 0x80B1, "ptr", A_ScriptHwnd, "ptr", 0)
SetTimer () => DllCall("IsWindow", "ptr", BRHost) ? 0 : ExitApp(), 500
SetTimer BRMana_, 15

BRTake(wParam, lParam, *) {
    global BRS, BRMana
    text := StrGet(NumGet(lParam, A_PtrSize * 2, "ptr"), "UTF-16")
    BRS := text = "" ? "" : BFParse(text), BRMana := -1
    return true
}
BRMana_() {
    global BRMana, BRManaAt
    if !IsObject(BRS) || !IsObject(BRS.bar)
        return
    b := BRS.bar, gr := EYGrab(b.x + b.w // 2, b.y, 1, b.h)
    if !IsObject(gr)
        return BRMana := -1
    cols := []
    loop gr.h
        cols.Push(NumGet(gr.buf, (A_Index - 1) * 4, "uint") & 0xFFFFFF)
    BRMana := MRLevel(cols), BRManaAt := A_TickCount
}
BRBlock(btn) {
    if !IsObject(BRS) || BRMana < 0 || A_TickCount - BRManaAt > 120 || !WinActive("ahk_group Roblox")
        return false
    MouseGetPos &mx, &my, &under
    if !WinExist("ahk_id " under " ahk_group Roblox")
        return false
    return !BFOnUi(BRS, mx, my) && BFShouldBlock(btn, BRS.mode, BRMana, BRS.reg, BRS.snap)
}
BRDownBlock(btn) {
    if BRDown[btn] && !GetKeyState(btn "Button", "P")
        BRDown[btn] := false
    if BRDown[btn] || BRBlock(btn)
        return BRDown[btn] := true
    return false
}

#HotIf BRDownBlock("L")
*LButton::return
#HotIf BRDown["L"]
*LButton Up::BRDown["L"] := false
#HotIf BRDownBlock("R")
*RButton::return
#HotIf BRDown["R"]
*RButton Up::BRDown["R"] := false
#HotIf
