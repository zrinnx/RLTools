#Requires AutoHotkey v2.0
#SingleInstance Off
#Include %A_LineFile%\..\..\..\core\OneOnly.ahk
#NoTrayIcon
OnError((*) => ExitApp(1))
global SRHost := A_Args.Length ? Integer(A_Args[1]) : 0
if !DllCall("IsWindow", "ptr", SRHost)
    ExitApp
ProcessSetPriority "High"
global SR := {busy: false, mouse: false, f: false, win: 0, yours: false}
global SRMutex := DllCall("CreateMutex", "ptr", 0, "int", 0, "str", "RLToolsShieldBusy", "ptr")
SRBusy(on) => on ? (SR.busy := true, DllCall("WaitForSingleObject", "ptr", SRMutex, "uint", 5)) : (DllCall("ReleaseMutex", "ptr", SRMutex), SR.busy := false)
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
InstallKeybdHook()
OnMessage(0x8070, SRGo)
OnMessage(0x8072, SRIgnisGo)
OnExit((*) => SRLetGo())
SetTimer () => DllCall("IsWindow", "ptr", SRHost) ? 0 : ExitApp(), 500
DllCall("PostMessage", "ptr", SRHost, "uint", 0x8071, "ptr", A_ScriptHwnd, "ptr", 0)
Persistent

SRGo(wParam, lParam, *) {
    if SR.busy
        return
    SetTimer SRRun.Bind(wParam & 0xFFFF, wParam >> 16 & 0xFFFF, lParam), -1
}
SRRun(fat, ffor, win) {
    Critical "On"
    SetMouseDelay(-1), SetKeyDelay(-1, -1), SendMode("Event")
    SRBusy(true), SR.win := win, SR.yours := false, alt := GetKeyState("Alt"), at := [], t0 := SRNow(), held1 := "", held2 := ""
    DllCall("winmm\timeBeginPeriod", "uint", 1)
    try {
        if DllCall("GetForegroundWindow", "ptr") != win
            return
        held1 := SRHeld(), t0 := SRNow(), SRMouse(true), at.Push(0), tDown := SRNow()
        if !SRWaitTo(tDown + 10)
            return
        SRMouse(false), tUp := SRNow(), at.Push(Round(tUp - t0))
        if !SRWaitTo(tUp + fat)
            return
        held2 := SRHeld(), SRF(true), tF := SRNow(), at.Push(Round(tF - t0))
        if !SRWaitTo(tF + ffor)
            return
        SRFUp(), at.Push(Round(SRNow() - t0))
    } finally {
        SRLetGo(), DllCall("winmm\timeEndPeriod", "uint", 1), SRBusy(false)
        s := "", names := ["click", "let go", "F down", "F up"]
        for a in at
            s .= (A_Index = 1 ? "" : ", ") . names[A_Index] " " a
        if IsSet(tDown)
            s .= "  (click went out in " Round(tDown - t0) " ms" (IsSet(tUp) ? ", let go in " Round(tUp - tDown - 10) " ms" : "") ")"
        if FileExist(A_Temp "\RLTools\debug-logs") {
            try (FileGetSize(A_Temp "\rltools-shield.txt") > 100000) && FileDelete(A_Temp "\rltools-shield.txt")
            try FileAppend(FormatTime(, "HH:mm:ss") "." Format("{:03}", A_MSec) "  Viribus: " s " ms" (at.Length < 4 ? "  (stopped: Roblox not in front)" : "")
            . (alt ? "  (Alt looks held)" : "") . (SR.yours ? "  (you held F: left held for you)" : "") "  held at the click: " (held1 = "" ? "nothing" : held1) ", at F: " (held2 = "" ? "nothing" : held2) "`n", A_Temp "\rltools-shield.txt", "UTF-8")
        }
    }
}
SRIgnisGo(wParam, lParam, *) {
    if SR.busy
        return SRLog("Ignis: nothing, the last one is still running")
    g := wParam & 0xFFFF, sent := wParam >> 16 & 0xFFFFFFFF
    if sent
        took := Mod(Round(SRNow()) - sent + 0x100000000, 0x100000000), g := took < 1000 ? Max(0, g - took) : g
    SetTimer SRIgnis.Bind(g, lParam), -1
}
global SRG := {own: false, on: false}
SRGKeep(on) {
    static made := false
    if on = SRG.on
        return
    SRG.on := on
    if !made && on
        made := true, Hotkey("*sc022", (*) => 0, "Off"), Hotkey("*sc022 up", SRGUp, "Off")
    if made
        Hotkey("*sc022", on ? "On" : "Off"), Hotkey("*sc022 up", on ? "On" : "Off")
}
SRGUp(*) {
    if SRG.own
        SendEvent("{Blind}{sc022 up}"), SRG.own := false
    if !SR.busy
        SRGKeep(false)
}
SRIgnis(gAt, win) {
    Critical "On"
    SetKeyDelay(-1, -1), SendMode("Event")
    SRBusy(true), SR.win := win, SR.yours := false, at := [], t0 := SRNow(), held := SRHeld(), g := false
    DllCall("winmm\timeBeginPeriod", "uint", 1)
    if GetKeyState("sc022", "P")
        SRG.own := false, SRGKeep(true)
    try {
        if DllCall("GetForegroundWindow", "ptr") != win
            return
        if !SRWaitTo(t0 + gAt)
            return
        SendEvent("{Blind}{sc022 down}"), g := true, at.Push(Round(SRNow() - t0))
        if !SRWaitTo(t0 + gAt + 50)
            return
        SendEvent("{Blind}{sc022 up}"), g := false, at.Push(Round(SRNow() - t0))
        if !SRWaitTo(t0 + gAt + 51)
            return
        SRF(true), at.Push(Round(SRNow() - t0))
        if !SRWaitTo(t0 + gAt + 451)
            return
        SRFUp(), at.Push(Round(SRNow() - t0))
        SRGKeep(true)
        if GetKeyState("sc022", "P") {
            SendEvent("{Blind}{sc022 down}"), SRG.own := true
            if !GetKeyState("sc022", "P")
                SendEvent("{Blind}{sc022 up}"), SRG.own := false
        }
    } finally {
        if g
            SendEvent("{Blind}{sc022 up}")
        if SRG.on && !SRG.own && !GetKeyState("sc022", "P")
            SRGKeep(false)
        SRLetGo(), DllCall("winmm\timeEndPeriod", "uint", 1), SRBusy(false)
        s := "", names := ["G down", "G up", "F down", "F up"]
        for a in at
            s .= (A_Index = 1 ? "" : ", ") . names[A_Index] " " a
        SRLog("Ignis: " (s = "" ? "nothing pressed" : s " ms") (at.Length < 4 ? "  (stopped: Roblox not in front)" : "") "  held: " (held = "" ? "nothing" : held))
    }
}
SRLog(s) {
    if !FileExist(A_Temp "\RLTools\debug-logs")
        return
    try FileAppend(FormatTime(, "HH:mm:ss") "." Format("{:03}", A_MSec) "  " s "`n", A_Temp "\rltools-shield.txt", "UTF-8")
}
SRHeld() {
    s := ""
    for k in ["G", "Shift", "Ctrl", "Space", "W", "A", "S", "D", "Q", "E", "R", "RButton"]
        if GetKeyState(k, "P")
            s .= (s = "" ? "" : " ") k
    return s
}
SRMouse(down) => (Click(down ? "Down" : "Up"), SR.mouse := down)
SRF(down) => (SendEvent("{Blind}{sc021 " (down ? "down}" : "up}")), SR.f := down)
SRFUp() => GetKeyState("sc021", "P") ? (SR.f := false, SR.yours := true) : SRF(false)
SRLetGo() {
    if SR.f
        SRFUp()
    if SR.mouse
        SRMouse(false)
}
SRNow() {
    static f := 0
    if !f
        DllCall("QueryPerformanceFrequency", "int64*", &f)
    DllCall("QueryPerformanceCounter", "int64*", &c := 0)
    return c * 1000 / f
}
SRWaitTo(t) {
    while (left := t - SRNow()) > 0 {
        if DllCall("GetForegroundWindow", "ptr") != SR.win
            return false
        DllCall("Sleep", "uint", left > 2 ? 1 : 0)
    }
    return DllCall("GetForegroundWindow", "ptr") = SR.win
}
