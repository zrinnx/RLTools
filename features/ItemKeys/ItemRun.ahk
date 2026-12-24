#Requires AutoHotkey v2.0
#SingleInstance Off
#Include %A_LineFile%\..\..\..\core\OneOnly.ahk
#NoTrayIcon
OnError((*) => ExitApp(1))
OnExit((*) => (GetKeyState("LButton") && !GetKeyState("LButton", "P") ? Click("Up") : 0, 0))
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
#Include %A_LineFile%\..\..\..\core\Overlay.ahk
#Include %A_LineFile%\..\..\..\core\Screen.ahk
#Include %A_LineFile%\..\..\..\core\GradientLogic.ahk
#Include %A_LineFile%\..\..\..\core\RLStyle.ahk
#Include %A_LineFile%\..\..\..\core\HealthBar.ahk
#Include %A_LineFile%\..\..\BarOverlay\HotbarLogic.ahk
#Include %A_LineFile%\..\..\SpellWatch\LearnLogic.ahk
#Include %A_LineFile%\..\..\SpellWatch\InvRead.ahk
#Include %A_LineFile%\..\..\Cooldowns\HotbarRead.ahk
#Include %A_LineFile%\..\ItemLogic.ahk
global IRHost := A_Args.Length ? Integer(A_Args[1]) : 0
if !DllCall("IsWindow", "ptr", IRHost)
    ExitApp
DllCall("LoadLibrary", "str", "gdiplus")
irSi := Buffer(24, 0), NumPut("uint", 1, irSi), irTok := 0
DllCall("gdiplus\GdiplusStartup", "ptr*", &irTok, "ptr", irSi, "ptr", 0)
global IRNames := Map(), IRSlots := Map(), IREye := HRNew(), IRLookOn := false, IRBusy := false, IRWant := ""
CoordMode "Mouse", "Screen"
SendMode "Event"
SetMouseDelay -1
SetKeyDelay -1
OnMessage(0x4A, IRTake), OnMessage(0x80D3, (*) => ExitApp())
DllCall("PostMessage", "ptr", IRHost, "uint", 0x80D1, "ptr", A_ScriptHwnd, "ptr", 0)
SetTimer () => DllCall("IsWindow", "ptr", IRHost) ? 0 : ExitApp(), 500
SetTimer IRIdle, 350

IRTake(wParam, lParam, *) {
    global IRLookOn, IRWant
    if NumGet(lParam, "ptr") != 0x494B
        return 0
    kv := StrSplit(StrGet(NumGet(lParam, 2 * A_PtrSize, "ptr"), "UTF-16"), "=", , 2)
    if kv[1] = "look"
        IRLookOn := kv[2] = "1"
    else if kv[1] = "go" && !IRBusy
        IRWant := kv[2], SetTimer(IRGoNow, -1)
    return 1
}
IRFront() => (h := DllCall("GetForegroundWindow", "ptr")) && WinExist("ahk_id " h " ahk_group Roblox") ? h : 0
IRSeen(h, many) {
    WinGetClientPos &cx, &cy, &cw, &ch, h
    b := IVBox(cx, cy, cw, ch), gr := RLTGrabWindow(h, b.x, b.y, b.w, b.h), r := IVLook(gr, ""), out := {open: r.open, cards: [], all: "", x: cx + cw // 2, y: cy + ch - ch // 4}
    if IRNames.Count > 800
        IRNames.Clear()
    for c in r.cards {
        if c.y <= r.t || c.y + 62 >= r.b
            continue
        sig := IKSig(gr, c.x, c.y), out.all .= sig ","
        if !IRNames.Has(sig) && many > 0
            many--, got := IRRead(gr, b.x, b.y, [{x: b.x + c.x, y: b.y + c.y, w: 66, h: 66, sure: true}]), IRNames[sig] := got.Length ? got[1].name : ""
        out.cards.Push({x: b.x + c.x + 31, y: b.y + c.y + 31, sel: c.sel, name: IRNames.Get(sig, "")})
    }
    return out
}
IROpen(h) {
    WinGetClientPos &cx, &cy, &cw, &ch, h
    f := RLTInvFrameBox(cx, cy, cw, ch)
    return RLTInvFrameIn(RLTGrabWindow(h, f.x, f.y, f.w, f.h))
}
IRIdle() {
    if IRBusy || !IRLookOn || !(h := IRFront())
        return
    try if IROpen(h)
        IRSeen(h, 2)
}
IRSlotOf(h, name) {
    WinGetClientPos &cx, &cy, &cw, &ch, h
    b := HRBox(cx, cy, cw, ch), gr := RLTGrabWindow(h, b.x, b.y, b.w, b.h), list := []
    for c in HRLook(gr, IREye, Max(0, cx - b.x), Min(b.w, cx + cw - b.x)) {
        sig := StrSplit(c.sig, "|")[1]
        if !IRSlots.Has(c.sig) {
            if IRSlots.Count > 400
                IRSlots.Clear()
            IRSlots[c.sig] := HRRead(gr, c.x, c.y)
        }
        list.Push({key: c.key, sel: c.sel, name: IRSlots[c.sig]})
    }
    return (i := IKBest(list, name)) ? list[i] : ""
}
IRPinned() {
    static r := Buffer(16)
    return DllCall("GetClipCursor", "ptr", r) && NumGet(r, 8, "int") - NumGet(r, 0, "int") <= 2 && NumGet(r, 12, "int") - NumGet(r, 4, "int") <= 2
}
IRLock(on) {
    IRTap("LShift"), t := A_TickCount
    while IRPinned() != on && A_TickCount - t < 300
        Sleep 10
    return IRPinned() = on
}
IRTap(key) {
    Send "{Blind}{" key " down}"
    Sleep 25
    Send "{Blind}{" key " up}"
}
IRGoNow() {
    global IRBusy := true
    try IRGo(IRWant)
    finally
        IRBusy := false
}
IRGo(name) {
    if !(h := IRFront())
        return
    if IsObject(s := IRSlotOf(h, name)) && s.key != ""
        return s.sel ? 0 : IRTap(s.key)
    lock := IRPinned() && !GetKeyState("RButton", "P")
    if lock && !IRLock(false)
        lock := false
    try IRInv(h, name)
    finally
        if lock && IRFront() = h
            IRLock(true)
}
IRInv(h, name) {
    mine := !IROpen(h)
    if mine
        IRTap("vkC0")
    t := A_TickCount
    while !(see := IRSeen(h, 0)).open {
        if A_TickCount - t > 1200
            return DllCall("PostMessage", "ptr", IRHost, "uint", 0x80D2, "ptr", 2, "ptr", 0)
        Sleep 15
    }
    MouseGetPos &mx, &my
    hit := 0, was := "", turns := 0
    loop {
        see := IRSeen(h, 0)
        if !(hit := IKBest(see.cards, name))
            see := IRSeen(h, 200), hit := IKBest(see.cards, name)
        if hit || IRFront() != h || see.all = was || ++turns > 14
            break
        was := see.all
        MouseMove see.x, see.y, 0
        loop 3
            Send("{Blind}{WheelDown}"), Sleep(20)
        Sleep 130
    }
    if hit && IRFront() = h {
        c := see.cards[hit]
        if !c.sel {
            MouseMove c.x, c.y, 0
            Sleep 20
            Click "Down"
            Sleep 30
            Click "Up"
            Sleep 35
        }
    }
    if mine && IRFront() = h && IROpen(h)
        IRTap("vkC0")
    MouseMove mx, my, 0
    if !hit
        DllCall("PostMessage", "ptr", IRHost, "uint", 0x80D2, "ptr", 1, "ptr", 0)
}
