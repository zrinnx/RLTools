#Requires AutoHotkey v2.0
#SingleInstance Off
#Include %A_LineFile%\..\..\..\core\OneOnly.ahk
#NoTrayIcon
#Warn All, Off
OnError((*) => ExitApp(1))
SendMode "Event"
SetKeyDelay -1, -1
SetMouseDelay -1
CoordMode "Mouse", "Screen"
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
#Include %A_LineFile%\..\..\..\core\Screen.ahk
#Include %A_LineFile%\..\..\..\core\GradientLogic.ahk
#Include %A_LineFile%\..\..\..\core\Ocr.ahk
#Include %A_LineFile%\..\..\BarOverlay\HotbarLogic.ahk
#Include %A_LineFile%\..\..\SpellWatch\LearnLogic.ahk
#Include %A_LineFile%\..\..\Cooldowns\HotbarRead.ahk
#Include %A_LineFile%\..\..\ManaOverlay\ManaLevel.ahk
#Include %A_LineFile%\..\SnapLogic.ahk
global TGHost := A_Args.Length ? Integer(A_Args[1]) : 0
if !DllCall("IsWindow", "ptr", TGHost)
    ExitApp
if A_Args.Length < 7
    ExitApp
ProcessSetPriority "AboveNormal"
DllCall("winmm\timeBeginPeriod", "uint", 1)
DllCall("LoadLibrary", "str", "gdiplus")
tgSi := Buffer(24, 0), NumPut("uint", 1, tgSi), tgTok := 0
DllCall("gdiplus\GdiplusStartup", "ptr*", &tgTok, "ptr", tgSi, "ptr", 0)
global TGName := A_Args[2], TGLo := Number(A_Args[3]), TGHi := Number(A_Args[4]), TGCool := Integer(A_Args[5]), TGBar := TGBox(A_Args[6]), TGNames := StrSplit(A_Args[7], "|")
global TGGo := 3, TGAt := 0, TGDown := false, TGSt := STNew(), TGSeen := A_TickCount, TGEye := HRNew(), TGKnown := Map(), TGSaid := -1
OnExit((*) => (TGG(false), TGLetGo(), DllCall("PostMessage", "ptr", TGHost, "uint", 0x80C3, "ptr", -1, "ptr", 0)) ? 0 : 0)
TGLetGo() {
    if GetKeyState("LButton") && !GetKeyState("LButton", "P")
        Click "Up"
    if GetKeyState("Space") && !GetKeyState("Space", "P")
        SendEvent "{Blind}{Space up}"
}
OnMessage(0x80C1, TGTold)
OnMessage(0x80C2, (*) => ExitApp())
DllCall("PostMessage", "ptr", TGHost, "uint", 0x80C0, "ptr", A_ScriptHwnd, "ptr", 0)
SetTimer () => DllCall("IsWindow", "ptr", TGHost) ? 0 : ExitApp(), 500
SetTimer TGTick, 10

TGBox(s) => (p := StrSplit(s, ","), {x: Integer(p[1]), y: Integer(p[2]), w: Integer(p[3]), h: Integer(p[4])})
TGTold(wParam, *) {
    global TGGo := wParam, TGAt := A_TickCount
    return 0
}
TGSay(what, always := false) {
    global TGSaid
    if what != TGSaid || always
        TGSaid := what, DllCall("PostMessage", "ptr", TGHost, "uint", 0x80C3, "ptr", TGSt.casts, "ptr", what)
}
TGG(on) {
    global TGDown
    if on = TGDown
        return
    TGDown := on
    SendEvent on ? "{Blind}{g down}" : "{Blind}{g up}"
}
TGMana(h, cx, cy) {
    gr := RLTGrabWindow(h, cx + TGBar.x + TGBar.w // 2, cy + TGBar.y, 1, TGBar.h)
    if !IsObject(gr)
        return -1
    cols := []
    loop gr.h
        cols.Push(NumGet(gr.buf, (A_Index - 1) * 4, "uint") & 0xFFFFFF)
    return MRLevel(cols)
}
TGCard(h, cx, cy, cw, ch) {
    b := HRBox(cx, cy, cw, ch), gr := RLTGrabWindow(h, b.x, b.y, b.w, b.h), mine := "", other := false, todo := 0
    for c in HRLook(gr, TGEye, Max(0, cx - b.x), Min(b.w, cx + cw - b.x)) {
        if !TGKnown.Has(c.sig) {
            if TGKnown.Count > 400
                TGKnown.Clear()
            if todo < 2
                todo++, TGKnown[c.sig] := HRName(HRRead(gr, c.x, c.y), TGNames)
            else
                continue
        }
        if TGKnown[c.sig] = TGName
            mine := c
        else if c.sel
            other := true
    }
    return IsObject(mine) ? {key: mine.key, has: mine.sel ? 1 : other ? -1 : 0} : ""
}
TGTick() {
    global TGSeen
    static win := 0, seenAt := 0, last := "", busy := false, manaAt := 0
    if busy
        return
    h := WinActive("ahk_group Roblox"), now := A_TickCount
    if h && TGGo != 3 && (!win || !WinExist("ahk_id " win))
        win := h
    if TGGo = 3 || now - TGAt > 600 || !h || h != win {
        TGG(false)
        if now - TGSeen > 300000
            ExitApp
        return
    }
    TGSeen := now, busy := true
    try {
        WinGetClientPos &cx, &cy, &cw, &ch, h
        c := TGCard(h, cx, cy, cw, ch), now := A_TickCount
        if IsObject(c)
            last := c, seenAt := now
        else if IsObject(last) && now - seenAt < 250
            c := last
        if !IsObject(c) || c.key = "" {
            TGG(false), now - TGAt < 600 && TGSay(4)
            return
        }
        m := TGMana(h, cx, cy)
        if m >= 0
            manaAt := now
        TGSt.keep := TGName = "Gate"
        d := STStep(TGSt, m, TGLo, TGHi, c.has, now, TGCool)
        if d.act = "click" && !TGOnGame(h, cx, cy, cw, ch)
            TGSt.casts -= 1, d.act := ""
        TGG(d.g ? true : false)
        if d.act = "equip" {
            SendEvent "{Blind}{" c.key " down}"
            Sleep 25
            SendEvent "{Blind}{" c.key " up}"
        } else if d.act = "click" {
            Click "Down"
            if TGName = "Gate" {
                Sleep 20
                SendEvent "{Blind}{Space down}"
                Sleep 25
                Click "Up"
                SendEvent "{Blind}{Space up}"
            } else {
                Sleep 25
                Click "Up"
            }
        }
        TGSay(c.has < 0 ? 2 : now - manaAt > 500 ? 5 : c.has, d.act = "click")
    } finally
        busy := false
}
TGOnGame(h, cx, cy, cw, ch) {
    MouseGetPos &mx, &my, &under
    b := HRBox(cx, cy, cw, ch)
    return under = h && !(mx >= b.x - 10 && mx < b.x + b.w + 10 && my >= b.y - 10)
}
