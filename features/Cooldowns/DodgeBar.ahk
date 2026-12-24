global DOBOv := RLTOverlayNew(true), DOBKey := "", DOBX := Integer(IniRead(RLTINI, "Cooldowns", "DodgeX", 0)), DOBY := Integer(IniRead(RLTINI, "Cooldowns", "DodgeY", 0))

global DOBW := 164, DOBH := 34
DOBPicture(w) {
    bmp := RLTCanvas(DOBW, DOBH, &g, 0), x0 := 22, y0 := 12, bw := DOBW - x0 - 2, bh := 12
    full := w.wind ? 0xFF56CFE1 : 0xFFC22F36, lite := w.wind ? 0xFFA8F0F5 : 0xFFEE7B74, low := w.wind ? 0xFF3398AC : 0xFF861A22
    RLChamfer(g, x0 - 6, y0 - 3, bw + 8, bh + 6, 3, RL.dark)
    RLChamfer(g, x0 - 5, y0 - 2, bw + 6, bh + 4, 2, RL.copper)
    RLChamfer(g, x0 - 4, y0 - 1, bw + 4, bh + 2, 1, RL.dark)
    gap := w.max > 7 ? 1 : 2, inner := bw - 2, each := (inner - gap * (w.max - 1)) / w.max
    loop w.max {
        i := A_Index, x1 := x0 + Round((i - 1) * (each + gap)), x2 := x0 + Round((i - 1) * (each + gap) + each), ww := x2 - x1
        f := full, l := lite, d := low
        if w.wind && i = 1
            f := 0xFF2E9C8F, l := 0xFF7FD6C6, d := 0xFF1C6E66
        RLChamfer(g, x1, y0, ww, bh, 0, 0xFF3A2D22)
        share := i <= w.n ? 1 : w.cool ? Max(0, Min(1, w.fill * w.max - (i - 1))) : 0
        if (fw := Round(ww * share)) > 0 {
            if w.cool
                f := 0xFF7A3B3C, l := 0xFF95595A, d := 0xFF572528
            RLChamfer(g, x1, y0, fw, bh, 0, f), RLChamfer(g, x1, y0, fw, 2, 0, l), RLChamfer(g, x1, y0 + bh - 3, fw, 3, 0, d)
        }
    }
    r := 30, ex := 0, ey := 2
    RLChamfer(g, ex, ey, r, r, 9, RL.dark), RLChamfer(g, ex + 1, ey + 1, r - 2, r - 2, 8, RL.copper), RLChamfer(g, ex + 3, ey + 3, r - 6, r - 6, 7, RL.dark)
    f := w.n || w.cool ? (w.wind && w.n = 1 ? 0xFF2E9C8F : full) : 0xFF5C4A3A
    RLChamfer(g, ex + 4, ey + 4, r - 8, r - 8, 6, w.cool ? 0xFF572528 : w.wind ? 0xFF1F6E7C : low)
    DOBMark(g, ex + 9, ey + 8, w.wind, w.secs > 0 ? (f & 0xFFFFFF) | 0x70000000 : w.wind ? lite : 0xFFFFE9A8)
    Out(t, x, y, ww, hh, size) {
        for d in [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, 1], [-1, 1], [1, -1]]
            RLText(g, t, x + d[1], y + d[2], ww, hh, size, RL.dark)
        RLText(g, t, x, y, ww, hh, size, 0xFFFFF8EE)
    }
    if w.secs > 0
        Out(Ceil(w.secs) "", ex, ey, r, r, 14)
    if w.next > 0 && Ceil(w.next) < Ceil(w.secs)
        Out("next " Ceil(w.next), DOBW - 60, 0, 58, 12, 10)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return bmp
}
DOBMark(g, x, y, wind, c) {
    static drop := ["..X...", "..XX..", ".XXX..", ".XXXX.", "XXXXXX", "XXXXXX", ".XXXX."], eye := ["......", ".XXXX.", "XX..XX", "X.XX.X", "XX..XX", ".XXXX.", "......"]
    for r, row in wind ? drop : eye
        loop parse row
            if A_LoopField = "X"
                RLChamfer(g, x + (A_Index - 1) * 2, y + (r - 1) * 2, 2, 2, 0, c)
}
DOBShow(st, coolUntil) {
    global DOBKey
    try WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
    catch
        return DOBHide()
    w := DOBWhat(st, coolUntil, A_TickCount), x := cx + cw // 2 - 92 + DOBX, y := cy + ch - 246 + DOBY
    key := w.n "," w.max "," Round(w.fill * 130) "," Ceil(w.secs) "," Ceil(w.next) "," w.wind "," x "," y
    if key = DOBKey && DOBOv.shown
        return
    DOBKey := key, bmp := DOBPicture(w)
    RLTOverlayDraw(DOBOv, bmp, x, y, 1), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}
DOBHide() {
    if DOBOv.shown
        RLTOverlayHide(DOBOv)
}
DOBMove(on) {
    global DOBX, DOBY
    if !DOBOv.shown
        return
    if !on {
        try WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
        catch
            return
        WinGetPos &x, &y, , , DOBOv.hwnd
        DOBX := x - cx - cw // 2 + 92, DOBY := y - cy - ch + 246
        IniWrite DOBX, RLTINI, "Cooldowns", "DodgeX"
        IniWrite DOBY, RLTINI, "Cooldowns", "DodgeY"
    }
    RLTOverlayClickThrough(DOBOv, !on)
}
