#Include %A_LineFile%\..\ShiftLock.ahk
global SLEnabled := IniRead(RLTINI, "Features", "ShiftLock", 1) = 1, SL := {ov: RLTOverlayNew(), key: "", mana: -1, manaAt: 0, lock: false}
RLTRun("Shift lock display", SLTick, 50, () => SLEnabled || SL.ov.shown)
SLIsOn() => SLEnabled
SLOn() {
    global SLEnabled := true
}
SLOff() {
    global SLEnabled := false
    SLHide()
}
SLView(show) => show ? 0 : SLHide()
SLHide() {
    SL.key := ""
    if SL.ov.shown
        RLTOverlayHide(SL.ov)
}
SLBlurb() => SLEnabled && !SWTaught.Count ? "Teach your spells first: SETUP > TEACH RLTOOLS." : ""
SLTick() {
    if !SLEnabled || !RLTOverlayNow || RLTTyping || !(h := WinActive("ahk_group Roblox")) || !MLPinned()
        return (SL.lock := false, SLHide())
    if !SL.lock && GetKeyState("RButton", "P")
        return
    SL.lock := true, sel := SWSelected(), left := CRLeft()
    if !left && SWSelectedIsPotion()
        left := Max(0, CDFind("Potion").until - A_TickCount) / 1000
    if !IsObject(sel) && left <= 0
        return SLHide()
    st := {on: true, snap: false}
    if IsObject(sel) {
        bar := SWBox("ManaBar"), m := IsObject(bar) ? DMReadMana(bar) : -1
        if m >= 0
            SL.mana := m, SL.manaAt := A_TickCount
        else if A_TickCount - SL.manaAt < 400
            m := SL.mana
        st := SLState(m, sel.sp.reg, sel.hasSnap ? sel.sp.snap : "")
    }
    WinGetClientPos &cx, &cy, &cw, &ch, h
    x := cx + cw // 2 + 11, y := cy + ch // 2 - 30
    txt := SLText(left), name := IsObject(sel) ? sel.name : ""
    if (key := name "|" st.on st.snap "|" txt "|" x "," y) = SL.key && SL.ov.shown
        return
    SL.key := key, bmp := SLPicture(name, st, txt)
    RLTOverlayDraw(SL.ov, bmp, x, y, 1), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}
SLPicture(name, st, txt) {
    bmp := RLTCanvas(48, 20, &g, 0)
    if name != ""
        SIDraw(g, name, 1, 2, 1, st.snap)
    if name != "" && !st.on
        SLFade(g, bmp)
    if txt != "" {
        x := name != "" ? 19 : 0
        for d in [[-1, 0], [1, 0], [0, -1], [0, 1]]
            RLText(g, txt, x + d[1], 1 + d[2], 28, 18, 12, 0xFF1B130B, 0)
        RLText(g, txt, x, 1, 28, 18, 12, RL.gold, 0)
    }
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return bmp
}
SLFade(g, bmp) {
    DllCall("gdiplus\GdipFlush", "ptr", g, "int", 1), rc := Buffer(16, 0), d := Buffer(32, 0)
    NumPut("int", 0, "int", 0, "int", 20, "int", 20, rc)
    if DllCall("gdiplus\GdipBitmapLockBits", "ptr", bmp, "ptr", rc, "uint", 3, "int", 0x26200A, "ptr", d)
        return
    at := NumGet(d, 16, "ptr"), stride := NumGet(d, 8, "int")
    loop 20 {
        row := at + (A_Index - 1) * stride
        loop 20
            NumPut("uchar", NumGet(row, (A_Index - 1) * 4 + 3, "uchar") * 35 // 100, row, (A_Index - 1) * 4 + 3)
    }
    DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", bmp, "ptr", d)
}
