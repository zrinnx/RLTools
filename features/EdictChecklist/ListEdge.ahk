global ELTabW := 30, ELTabH := 118, ELLap := 3
global EL := {on: IniRead(RLTINI, "EdictChecklist", "Edge", 1) = 1, side: "", x: 0, y: 0, s: 0.0, from: 0.0, t: 0, open: false, fit: "", area: [0, 0, 0, 0], hot: false}

ELFit(side, y, l, t, r, b, w, h) {
    lap := ELTabW - ELLap
    if side ~= "T|B" {
        left := Max(l, Min(r - w, y - w // 2)), tx := Max(0, Min(w - ELTabH, y - ELTabH // 2 - left))
        return {win: [left, side = "T" ? t : b - h - lap, w, h + lap], tab: [tx, 0, ELTabH, ELTabW], body: [0, lap, w, h]}
    }
    top := Max(t, Min(b - h, y - h // 2)), ty := Max(0, Min(h - ELTabH, y - ELTabH // 2 - top))
    return {win: [side = "L" ? l : r - w - lap, top, w + lap, h], tab: [side = "L" ? w - ELLap : 0, ty, ELTabW, ELTabH], body: [side = "L" ? 0 : lap, 0, w, h]}
}
ELStart() {
    if EL.side != "" || !EL.on
        return
    if IsObject(at := EDWhere(IniRead(RLTINI, "EdictChecklist", "EdgeAt", ""))) && at.side ~= "L|R|T|B"
        EL.side := at.side, EL.x := at.x, EL.y := at.y
    else {
        c := KCClient(), EL.side := "T", EL.x := c.x + c.w // 2, EL.y := c.y + 10
    }
}
ELSetOn(on) {
    EL.on := on ? true : false, IniWrite(EL.on ? 1 : 0, RLTINI, "EdictChecklist", "Edge")
    if on {
        IniWrite "", RLTINI, "EdictChecklist", "EdgeAt"
        ELStart(), ECEnabled ? ELShow() : 0
    } else
        ECWin.Hide(), ELFree()
}
ELGetOn() => EL.on
ELBack() => ELView(RLTShownNow)
ELView(on) {
    if !on || !ECEnabled || RLTPreviewFile != ""
        return
    ELStart()
    if EL.side != "" && !DllCall("IsWindowVisible", "ptr", ECWin.Hwnd)
        ELShow()
}
ELShow(open := "") {
    if open != ""
        EL.open := open
    SetTimer(RLTP(ELStep), 0), EL.s := EL.open ? 1.0 : 0.0
    ELPlace(true)
    if !EL.open && RLTDesk.Has(ECWin.Hwnd)
        RLTDesk.Delete(ECWin.Hwnd)
    SetTimer RLTP(ECHoverWatch), 120
    ECRender(), ELMove()
}
ELPlace(show := false) {
    PSSet(ECWin.Hwnd, k := PSAt(EL.x, EL.y))
    EDArea(EL.x, EL.y, &l, &t, &r, &b), EL.area := [l, t, r, b], at := ELFlat() ? EL.x : EL.y
    if k != 1
        at := Round(at / k), l := Round(l / k), t := Round(t / k), r := Round(r / k), b := Round(b / k)
    EL.fit := ELFit(EL.side, at, l, t, r, b, ECW, ECH), w := EL.fit.win, o := ELOut(w*)
    ECRender(), ELMove()
    DllCall("SetWindowPos", "ptr", ECWin.Hwnd, "ptr", -1, "int", o[1], "int", o[2], "int", o[3], "int", o[4], "uint", 0x10)
    if show
        ECWin.Show("NA x" o[1] " y" o[2] " w" w[3] " h" w[4])
}
ELFlat() => EL.side ~= "T|B"
ELShift() => EL.side = "T" ? 0 : Round((1 - EL.s) * ((ELFlat() ? ECH : ECW) - ELLap)) * (EL.side ~= "L|T" ? -1 : 1)
ELMove() {
    d := ELShift(), flat := ELFlat(), dx := flat ? 0 : d, dy := flat ? d : 0, q := EL.fit.tab, p := EL.fit.body, o := EL.s > 0 ? 8 : 0
    rgn := flat ? RLRgn(q[1], q[2] + dy, q[3], q[4] + o) : RLRgn(q[1] + dx - (EL.side = "L" ? o : 0), q[2], q[3] + o, q[4])
    if EL.s > 0 {
        part := RLRgn(p[1] + dx, p[2] + dy, p[3], EL.side = "T" ? Max(1, Round(p[4] * EL.s)) : p[4])
        DllCall("CombineRgn", "ptr", rgn, "ptr", rgn, "ptr", part, "int", 2), DllCall("DeleteObject", "ptr", part)
    }
    DllCall("SetWindowPos", "ptr", ECPic.Hwnd, "ptr", 0, "int", Round(dx * ELK()), "int", Round(dy * ELK()), "int", 0, "int", 0, "uint", 0x15)
    PSRgn(ECWin.Hwnd, rgn)
    ANEdge(ECWin, EL.side, ELOut(EL.fit.win*), EL.area, ELOut(q*), EL.s > 0 ? ELOut(p*) : [0, 0, 0, 0], ELOut(dx)[1], ELOut(dy)[1], EL.s = 0)
}
ELSlide(open := "") {
    EL.open := open = "" ? !EL.open : open, EL.from := EL.s, EL.t := A_TickCount, EL.s := Max(EL.s, 0.001)
    ECRender()
    SetTimer RLTP(ELStep), 10
}
ELStep() {
    f := Min(1, (A_TickCount - EL.t) / 190), f := 1 - (1 - f) ** 3
    EL.s := EL.from + ((EL.open ? 1 : 0) - EL.from) * f
    if f >= 1 || EL.side = ""
        SetTimer(RLTP(ELStep), 0), EL.s := EL.open ? 1.0 : 0.0
    if EL.side = ""
        return
    ELMove()
    if EL.s = 0
        ECRender()
}
ELAt(mx, my) {
    if EL.side = "" || !IsObject(EL.fit)
        return ""
    k := ELK()
    if k != 1
        mx := Floor(mx / k), my := Floor(my / k)
    x := mx - EL.fit.win[1] - (ELFlat() ? 0 : ELShift()), y := my - EL.fit.win[2] - (ELFlat() ? ELShift() : 0), q := EL.fit.tab
    return x >= q[1] && x < q[1] + q[3] && y >= q[2] && y < q[2] + q[4] ? "tab" : "body"
}
ELGrab(tab) {
    CoordMode "Mouse", "Screen"
    MouseGetPos &sx, &sy
    moved := false, lx := sx, ly := sy, dy := ELFlat() ? 0 : sy - EL.y, dx := ELFlat() ? sx - EL.x : 0
    EDArea(sx, sy, &l, &t, &r, &b), s0 := EL.side, far0 := s0 = "L" ? sx - l : s0 = "R" ? r - sx : s0 = "T" ? sy - t : b - sy
    while GetKeyState("LButton", "P") {
        MouseGetPos &mx, &my
        if (moved || Abs(mx - sx) > 4 || Abs(my - sy) > 4) && (!moved || mx != lx || my != ly) {
            moved := true, lx := mx, ly := my
            EDArea(mx, my, &l, &t, &r, &b), side := ELNearest(mx, my, l, t, r, b), far := side = "L" ? mx - l : side = "R" ? r - mx : side = "T" ? my - t : b - my
            if far - (side = s0 ? far0 : 0) > 110 {
                IniWrite "off", RLTINI, "EdictChecklist", "EdgeAt"
                ELFree(), ECPlace(mx - PSN(ECW, mx, my) // 2, my - 20)
                return PostMessage(0xA1, 2, , , ECWin)
            }
            if side ~= "T|B"
                EL.side := side, EL.x := mx - dx, EL.y := my
            else
                EL.side := side, EL.x := mx, EL.y := my - dy
            ELPlace()
        }
        Sleep 10
    }
    if moved
        IniWrite EL.x "," EL.y "," EL.side, RLTINI, "EdictChecklist", "EdgeAt"
    else if tab
        ELSlide()
}
ELNearest(x, y, l, t, r, b) {
    best := "L", most := x - l
    for e in [["R", r - x], ["T", y - t], ["B", b - y]]
        if e[2] < most
            best := e[1], most := e[2]
    return best
}
ELFree() {
    SetTimer(RLTP(ELStep), 0)
    EL.side := "", EL.s := 0.0, EL.open := false
    DllCall("SetWindowPos", "ptr", ECPic.Hwnd, "ptr", 0, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x15)
    ANShape(ECWin, [0, 0, 0, 0], [0, 0, ECW, ECH])
}
ELDropped() {
    if !EL.on || EL.side != "" || !ECShown
        return
    WinGetPos &x, &y, &w, &h, ECWin
    EDArea(x + w // 2, y + h // 2, &l, &t, &r, &b)
    if (side := EDSnap(x, y, w, h, l, t, r, b)) = ""
        return
    EL.side := side, EL.x := side = "L" ? l + 10 : side = "R" ? r - 10 : x + w // 2, EL.y := side = "T" ? t + 10 : side = "B" ? b - 10 : y + h // 2
    IniWrite EL.x "," EL.y "," EL.side, RLTINI, "EdictChecklist", "EdgeAt"
    ELShow(true)
}

ELK() => PSk(ECWin.Hwnd)
ELOut(v*) {
    k := ELK()
    for i, n in v
        v[i] := Round(n * k)
    return v
}

ELDrawTab(g, share) {
    if ELFlat()
        return ELDrawFlat(g, share)
    q := EL.fit.tab, x := q[1], y := q[2], w := q[3], h := q[4], left := EL.side = "L", hot := EL.hot, o := EL.open || EL.s > 0 ? 8 : 0
    DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", x, "int", y, "int", w, "int", h, "int", 0)
    RLFrame(g, left ? x - o : x, y, w + o, h, false)
    if hot
        RLChamfer(g, x + 5, y + 5, w - 10, h - 10, 2, 0xFF46341F)
    DllCall("gdiplus\GdipResetClip", "ptr", g)
    RLPixelArt(g, [".....KK", "....KK.", "K..KK..", "KKKK...", ".KK...."], x + w // 2 - 7, y + 9, 2, Map("K", share >= 1 ? RL.green : RL.copper))
    for i, c in StrSplit("LISTS")
        RLText(g, c, x, y + 20 + (i - 1) * 13, w, 15, 12, hot ? 0xFFFFFFFF : RL.gold)
    RLChamfer(g, x + 8, y + h - 27, w - 16, 5, 0, 0xFF1B130B)
    if share > 0
        RLChamfer(g, x + 8, y + h - 27, Max(1, Round((w - 16) * Min(1, share))), 5, 0, share >= 1 ? 0xFF6BBF59 : 0xFFE9B45C)
    RLPixelArt(g, left != EL.open ? ["K..", "KK.", "KKK", "KK.", "K.."] : ["..K", ".KK", "KKK", ".KK", "..K"], x + w // 2 - 3, y + h - 17, 2, Map("K", RL.copper))
}
ELDrawFlat(g, share) {
    q := EL.fit.tab, x := q[1], y := q[2], w := q[3], h := q[4], top := EL.side = "T", hot := EL.hot, o := EL.open || EL.s > 0 ? 8 : 0
    DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", x, "int", y, "int", w, "int", h, "int", 0)
    RLFrame(g, x, y, w, h + o, false)
    if hot
        RLChamfer(g, x + 5, y + 5, w - 10, h - 10, 2, 0xFF46341F)
    DllCall("gdiplus\GdipResetClip", "ptr", g)
    RLPixelArt(g, [".....KK", "....KK.", "K..KK..", "KKKK...", ".KK...."], x + 9, y + h // 2 - 5, 2, Map("K", share >= 1 ? RL.green : RL.copper))
    RLText(g, "LISTS", x + 26, y, 50, h, 12, hot ? 0xFFFFFFFF : RL.gold, 0)
    RLChamfer(g, x + 72, y + h // 2 - 2, 22, 5, 0, 0xFF1B130B)
    if share > 0
        RLChamfer(g, x + 72, y + h // 2 - 2, Max(1, Round(22 * Min(1, share))), 5, 0, share >= 1 ? 0xFF6BBF59 : 0xFFE9B45C)
    RLPixelArt(g, top != EL.open ? ["KKKKK", ".KKK.", "..K.."] : ["..K..", ".KKK.", "KKKKK"], x + w - 16, y + h // 2 - 3, 2, Map("K", RL.copper))
}
