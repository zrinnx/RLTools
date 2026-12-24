#Include %A_LineFile%\..\OpenerLogic.ahk
global OP := {ov: "", look: OPKnown(IniRead(RLTINI, "RLTools", "Look", "ROGUE LINEAGE")), fight: false, n: 0, shown: false, frame: ""}
OPLook() => OP.look
OPOn() => OP.look != "ROGUE LINEAGE"
OPUnlocked() => IniRead(RLTINI, "RLTools", "OpenerUnlocked", 0) = 1
RLTRun("Opener", OPTick, 50, OPOn, true)
OnMessage(0x201, RLTP(OPTap))

OPGet() {
    for i, p in OPPacks
        if p = OP.look
            return i - 1
    return 0
}
OPSet(n) {
    OP.look := OPPacks[Mod(n, OPPacks.Length) + 1]
    IniWrite OP.look, RLTINI, "RLTools", "Look"
    OP.frame := "", OPSideNow()
    if !OPOn()
        OPHide(), OPQ.Hide(), OPK.Hide()
    if RLTMenuOpen()
        RLTMenuPlace("NA ")
    try RLTBtnSync()
    try RLTTrayChecks()
    if !OPOn()
        RLTSized(RZSaved("Window", 940, 640)*)
    RLTMenuOpen() ? RLTRenderMenu() : 0
}
OPSetUnlocked(on) {
    IniWrite on ? 1 : 0, RLTINI, "RLTools", "OpenerUnlocked"
    RLTTrayChecks()
}
OPHide() {
    if IsObject(OP.ov) && OP.ov.shown
        RLTOverlayHide(OP.ov)
    OP.shown := false
}
OPPos(&x, &y, &w, &h) {
    MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
    s := OPSize(OP.look), k := PSAt((l + r) // 2, (t + b) // 2), w := Round(s.w * k), h := Round(s.h * k)
    d := OPDefault(OP.look, l, t, r, b)
    d.x := l + (r - l - w) // 2, d.y := OP.look = "ASSISTANT" ? t - h // 6 : d.y
    x := Integer(IniRead(RLTINI, "RLTools", "Opener" StrReplace(OP.look, " ") "X", d.x))
    y := Integer(IniRead(RLTINI, "RLTools", "Opener" StrReplace(OP.look, " ") "Y", d.y))
    k := PSAt(x + w // 2, y + h // 2), w := Round(s.w * k), h := Round(s.h * k)
}
OPReset() {
    for p in OPPacks
        try IniDelete RLTINI, "RLTools", "Opener" StrReplace(p, " ") "X"
    for p in OPPacks
        try IniDelete RLTINI, "RLTools", "Opener" StrReplace(p, " ") "Y"
    OP.frame := ""
}

OPTick() {
    OP.n += 1
    if Mod(OP.n, 2) = 0
        OPBarSync(), OPQHover()
    show := OPOn() && !RLTBtnHidden && (RLTShownNow || RLTAlways && !RLTOtherFull())
    if !show
        return OPHide()
    open := RLTMenuOpen()
    if OP.look = "ASSISTANT" && Mod(OP.n, 20) = 0
        OP.fight := !open && WinActive("ahk_group Roblox") && FileExist(MMCombatPng) ? MMInCombatNow() : false
    frame := OP.look "|" open "|" OP.fight "|" (open && !OP.fight ? 0 : OP.fight ? OP.n : A_TickCount // OPFrameMs)
    if frame == OP.frame && OP.shown
        return
    OP.frame := frame
    OPDraw(open)
}
OPDraw(open) {
    if !IsObject(OP.ov) {
        OP.ov := RLTOverlayNew()
        WinSetExStyle "-0x20", OP.ov.hwnd
        WinSetExStyle "+0x08000000", OP.ov.hwnd
    }
    OPPos(&x, &y, &w, &h)
    k := w / OPSize(OP.look).w, c := RLCol(0xFFE6AB71)
    if OP.fight {
        bmp := OPFrame(w, h, k, 0xFFFF4A3A, open ? 1 : OPPulse(A_TickCount), true)
        RLTOverlayDraw(OP.ov, bmp, x, y, 1), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    } else
        RLTOverlayDraw(OP.ov, OPFrames(w, h, k, c)[open ? OPFrameN + 1 : Mod(A_TickCount // OPFrameMs, OPFrameN) + 1], x, y, 1)
    OP.shown := true
}
global OPFrameN := 48, OPFrameMs := 50, OPFrameSet := {key: "", list: []}
OPFrames(w, h, k, c) {
    if OPFrameSet.key == (key := w "x" h "|" c)
        return OPFrameSet.list
    for b in OPFrameSet.list
        DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    list := []
    loop OPFrameN
        list.Push(OPFrame(w, h, k, c, OPPulse((A_Index - 1) * OPFrameMs), false))
    list.Push(OPFrame(w, h, k, c, 1, false))
    OPFrameSet.key := key, OPFrameSet.list := list
    return list
}
OPFrame(w, h, k, c, p, fight) {
    bmp := RLTCanvas(w, h, &g, 0)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 4)
    OPOrb(g, w, h, k, c, p, fight)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return bmp
}
OPGlow(g, argb, cx, cy, rr, a) {
    DllCall("gdiplus\GdipCreatePath", "int", 0, "ptr*", &path := 0)
    DllCall("gdiplus\GdipAddPathEllipse", "ptr", path, "float", cx - rr, "float", cy - rr, "float", rr * 2, "float", rr * 2)
    DllCall("gdiplus\GdipCreatePathGradientFromPath", "ptr", path, "ptr*", &br := 0)
    DllCall("gdiplus\GdipSetPathGradientCenterColor", "ptr", br, "uint", OPA(argb, a))
    n := 1, DllCall("gdiplus\GdipSetPathGradientSurroundColorsWithCount", "ptr", br, "uint*", OPA(argb, 0), "int*", &n)
    DllCall("gdiplus\GdipFillPath", "ptr", g, "ptr", br, "ptr", path)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", br), DllCall("gdiplus\GdipDeletePath", "ptr", path)
}
OPFill(g, argb, x, y, w, h, round := true) {
    DllCall("gdiplus\GdipCreateSolidFill", "uint", argb, "ptr*", &br := 0)
    DllCall("gdiplus\" (round ? "GdipFillEllipse" : "GdipFillRectangle"), "ptr", g, "ptr", br, "float", x, "float", y, "float", w, "float", h)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", br)
}
OPRing(g, argb, x, y, w, h, thick) {
    DllCall("gdiplus\GdipCreatePen1", "uint", argb, "float", thick, "int", 2, "ptr*", &pen := 0)
    DllCall("gdiplus\GdipDrawEllipse", "ptr", g, "ptr", pen, "float", x, "float", y, "float", w, "float", h)
    DllCall("gdiplus\GdipDeletePen", "ptr", pen)
}
OPA(argb, a) => (Round(a) & 0xFF) << 24 | argb & 0xFFFFFF
OPOrb(g, w, h, k, c, p, fight) {
    cx := w / 2, cy := h / 2, r := 19 * k
    loop 2 {
        side := A_Index = 1 ? -1 : 1
        i := 0
        while i < 140 {
            OPFill(g, OPA(c, 210 * (1 - i / 140)), cx + side * (26 + i) * k - (side < 0 ? 3 * k : 0), cy - k, 3 * k, 2 * k, false)
            i += 4
        }
        OPFill(g, OPA(c, 200), cx + side * 60 * k, cy - 5 * k, 2 * k, 10 * k, false)
        OPFill(g, OPA(c, 120), cx + side * 100 * k, cy - 4 * k, 2 * k, 8 * k, false)
    }
    OPGlow(g, c, cx, cy, (30 + 12 * p) * k, 110 + 70 * p)
    OPRing(g, c, cx - r, cy - r, r * 2, r * 2, 2 * k)
    OPFill(g, 0xFF120D09, cx - 16 * k, cy - 16 * k, 32 * k, 32 * k)
    if fight {
        OPFill(g, OPA(c, 90), cx - 15 * k, cy - 15 * k, 30 * k, 30 * k)
        cell := Max(1, Round(2 * k)), sk := OPSkull()
        RLPixelArt(g, sk, Round(cx - StrLen(sk[1]) * cell / 2), Round(cy - sk.Length * cell / 2 + OPSkullY(A_TickCount) * k), cell
            , Map("K", 0xFF1B1512, "W", 0xFFF6EFE2, "w", 0xFFCFC4B0))
        return
    }
    OPFill(g, OPA(c, 110 + 60 * p), cx - 12 * k, cy - 12 * k, 24 * k, 24 * k)
    OPFill(g, c, cx - 7 * k, cy - 7 * k, 14 * k, 14 * k)
}
OPSkull() {
    static rows := ""
    if IsObject(rows)
        return rows
    rows := []
    for r in ["..KKKK", ".KWWWW", "KWWWWW", "KWWWWW", "KWKKWW", "KWKKwW", "KWWWWK", ".KwWWW", "..KWKW", "..KKKK"] {
        s := ""
        loop parse SubStr(r, 1, 5)
            s := A_LoopField s
        rows.Push(r s)
    }
    return rows
}
OPTap(wp, lp, msg, hwnd) {
    if !IsObject(OP.ov) || hwnd != OP.ov.hwnd
        return
    SetTimer(OPPress, -1)
    return 0
}
OPPress() {
    if !OPUnlocked()
        return OPToggle()
    WinGetPos &x0, &y0, , , OP.ov.hwnd
    SendMessage 0xA1, 2, 0, , OP.ov.hwnd
    WinGetPos &x1, &y1, , , OP.ov.hwnd
    if Abs(x1 - x0) + Abs(y1 - y0) < 4
        return OPToggle()
    IniWrite x1, RLTINI, "RLTools", "Opener" StrReplace(OP.look, " ") "X"
    IniWrite y1, RLTINI, "RLTools", "Opener" StrReplace(OP.look, " ") "Y"
    OP.frame := ""
}

global OPKW := 594, OPKH := 82, OPKTab := {w: 150, h: 28}, OPKZones := Map()
global OPQH := 72, OPQZones := Map(), OPQSeen := "", OPQHz := "", OPKHz := "", OPQMore := []
OPMake(title, w, h, draw) {
    win := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000000", title)
    win.BackColor := "2A1F14", win.MarginX := 0, win.MarginY := 0
    pic := win.AddPicture("x0 y0 w" w " h" h " +0xE")
    RLTStayOnTop.Push(win.Hwnd)
    PSOn(win, pic, draw)
    return [win, pic]
}
global OPK := OPMake("RLTools quick access", OPKW, OPKH + OPKTab.h - 6, OPKRender), OPKPic := OPK[2]
OPK := OPK[1]
global OPQ := OPMake("RLTools tabs", 940, OPQH, OPQRender), OPQPic := OPQ[2]
OPQ := OPQ[1]
OnMessage(0x201, RLTP(PSMsg(OPQClick)))
OPQOpen() => DllCall("IsWindowVisible", "ptr", OPQ.Hwnd) != 0
OPKOpen() => DllCall("IsWindowVisible", "ptr", OPK.Hwnd) != 0
OPSideless() => OP.look = "ASSISTANT"
OPSideNow() {
    global RLTSide := OPSideless() ? 12 : 176, RLTW := RLTWinW - RLTSide, RLTSideMost := 0
}
OPShutAll() {
    if RLTMenuOpen()
        RLTToggleMenu()
    OPK.Hide(), OPQ.Hide()
}

OPToggle() {
    if OPKOpen() || RLTMenuOpen()
        return OPShutAll()
    OPPos(&x, &y, &w, &h)
    MonitorGetWorkArea(MonitorUnder(x + w // 2, y + h // 2), &l, &t, &r, &b)
    k := PSAt(x + w // 2, y + h // 2), kh := OPKH + OPKTab.h - 6
    q := OPMenuAt(OP.look, x, y, w, h, Round(OPKW * k), Round(kh * k), l, t, r, b)
    OPK.Show("NA x" q.x " y" q.y " w" OPKW " h" kh)
    tx := (OPKW - OPKTab.w) // 2, rgn := RLRgn(0, 0, OPKW, OPKH), tab := RLRgn(tx, OPKH - 6, OPKTab.w, OPKTab.h)
    DllCall("CombineRgn", "ptr", rgn, "ptr", rgn, "ptr", tab, "int", 2), DllCall("DeleteObject", "ptr", tab)
    PSRgn(OPK.Hwnd, rgn)
    OPKRender()
}
OPPlaces(&qx, &qy, &mx, &my) {
    OPPos(&x, &y, &w, &h)
    if OPKOpen()
        WinGetPos &x, &y, &w, &h, OPK
    MonitorGetWorkArea(MonitorUnder(x + w // 2, y + h // 2), &l, &t, &r, &b)
    k := PSAt(x + w // 2, y + h // 2), qw := Round(RLTWinW * k), qh := Round(OPQH * k)
    room := Max(b - (y + h + 4), y - 6 - t) / k - OPQH - 2
    if RLTH > room && room >= 320
        RLTSized(RLTWinW, Floor(room))
    q := OPMenuAt(OP.look, x, y, w, h, qw, qh + Round(RLTH * k) + 2, l, t, r, b), qx := q.x, qy := q.y
    mx := qx, my := qy + qh + 2
}
OPBarSync(lit := "") {
    static lastLit := "", wasOpen := false
    global OPQSeen
    open := OPOn() && RLTMenuOpen()
    if open != wasOpen && OPKOpen()
        OPKRender()
    wasOpen := open
    if !open {
        if OPQOpen()
            OPQ.Hide()
        if !OPOn() && OPKOpen()
            OPK.Hide()
        return
    }
    if lit != ""
        lastLit := lit
    WinGetPos &mx, &my, , , RLTMenu
    k := PSk(RLTMenu.Hwnd), qx := mx, qy := my - Round(OPQH * k) - 2
    if !OPQOpen() {
        OPQ.Show("NA x" qx " y" qy " w" RLTWinW " h" OPQH)
        PSRgn(OPQ.Hwnd, RLRgn(0, 0, RLTWinW, OPQH))
        OPQSeen := ""
    } else {
        WinGetPos &bx, &by, &bw, , OPQ
        if bx != qx || by != qy || bw != Round(RLTWinW * k)
            OPQ.Show("NA x" qx " y" qy " w" RLTWinW " h" OPQH), PSRgn(OPQ.Hwnd, RLRgn(0, 0, RLTWinW, OPQH))
    }
    seen := RLTView() "|" RLTTab "|" lastLit "|" RLTBasicsOn "|" RLTWinW "|" OPQHz
    for m in RLTMarksDone
        seen .= "|" m.name
    if seen != OPQSeen
        OPQSeen := seen, OPQRender()
}
OPQGroups() {
    out := []
    for p in MNSide(RLTBasicsOn)
        if p.Length = 1
            out.Push({name: p[1], pages: []})
        else if out.Length
            out[out.Length].pages.Push([p[1], p[2]])
    return out
}
OPKRender() {
    global OPKZones
    kh := OPKH + OPKTab.h - 6, bmp := RLTCanvas(OPKW, kh, &g, , OPKPic)
    open := RLTMenuOpen(), tx := (OPKW - OPKTab.w) // 2
    RLChamfer(g, tx, OPKH - 6, OPKTab.w, OPKTab.h, 4, RL.copper), RLChamfer(g, tx + 2, OPKH - 6, OPKTab.w - 4, OPKTab.h - 2, 3, RL.panel)
    RLFrame(g, 0, 0, OPKW, OPKH, false)
    RLChamfer(g, tx + 2, OPKH - 8, OPKTab.w - 4, 6, 0, RL.panel)
    OPKZones := Map("fold", [tx, OPKH - 6, OPKTab.w, OPKTab.h])
    RLTextFit(g, open ? "▴  LESS" : "▾  RLTOOLS", tx + 4, OPKH - 4, OPKTab.w - 8, OPKTab.h - 6, 12, OPKHz = "fold" || open ? RL.gold : 0xFFC9B79C, 1, 8)
    for i, b in [["lists", "CHECKLISTS"], ["bank", "BANK"], ["kills", "KILL COUNTER"], ["over", "OVERLAYS: " (RLTOverlaysOff ? "OFF" : "ON")], ["kill", "+ KILL"], ["afk", "ANTI AFK / GACHA"], ["illu", "ILLU ALT JOIN"], ["quick", "QUICK JOIN"]] {
        bx := 12 + Mod(i - 1, 4) * 144, by := 9 + (i - 1) // 4 * 35
        OPKZones[b[1]] := [bx, by, 138, 31]
        RLBox(g, bx, by, 138, 31, OPKHz = b[1] ? "hover" : b[1] = "over" && !RLTOverlaysOff ? "selected" : "normal")
        RLTextFit(g, b[2], bx + 3, by, 132, 31, 12, RL.ink, 1, 8)
    }
    RLTShow(bmp, g, OPKPic)
}
OPQRender() {
    global OPQZones
    W := RLTWinW, bmp := RLTCanvas(W, OPQH, &g, , OPQPic)
    RLFrame(g, 0, 0, W, OPQH, false)
    OPQZones := Map()
    TabBox(z, label, x, y, w, h, on, size) {
        OPQZones[z] := [x, y, w, h]
        RLChamfer(g, x, y + h - 3, w, on ? 3 : 1, 0, on ? RL.gold : OPQHz = z ? RL.copper : 0x50E6AB71)
        RLTextFit(g, label, x + 2, y, w - 4, h - 4, size, on || OPQHz = z ? RL.gold : 0xFFC9B79C, 1, 8)
    }
    now := RLTView() = "SEARCH" && !RLTSearchAll ? RLTTab : RLTView(), groups := OPQGroups(), cur := 1
    for i, gr in groups
        for p in gr.pages
            if p[1] = RLTTab
                cur := i
    x := 12
    for i, gr in groups
        TabBox("g:" i, gr.name, x, 8, 84, 30, i = cur, 13), x += 88
    x += 6, RLChamfer(g, x - 4, 12, 1, 20, 0, 0x50E6AB71)
    pages := groups.Length ? groups[cur].pages : []
    pw := pages.Length ? Min(140, (W - 12 - x - (pages.Length - 1) * 4) / pages.Length) : 0
    for p in pages
        TabBox("p:" p[1], p[2], Round(x), 8, Round(pw), 30, p[1] = now, 12), x += pw + 4
    if !RLTMarksDone.Length || RLTView() = "SEARCH" {
        sub := RLTView() = "SEARCH" ? "Searching. Click ✕ in the search box or a page to go back." : MNPage(RLTTab)[3]
        RLTextFit(g, sub, 16, 44, W - 32, 22, 11, 0xFFC9B79C, 0, 8)
    } else {
        global OPQMore := []
        x := 12, lit := OPBarLit(), moreW := 96
        for i, m in RLTMarksDone {
            sw := RLTextWidth(g, m.name, 12) + 24
            if OPQMore.Length || x + sw > W - 12 - (i < RLTMarksDone.Length ? moreW : 0) {
                OPQMore.Push(m.name)
                continue
            }
            z := "s:" m.name, on := m.name = lit
            OPQZones[z] := [x, 42, sw, 26]
            RLChamfer(g, x, 64, sw, on ? 2 : 1, 0, on ? RL.gold : 0x50E6AB71)
            RLText(g, m.name, x, 42, sw, 22, 12, on || OPQHz = z ? RL.gold : 0xFFC9B79C)
            x += sw + 4
        }
        if OPQMore.Length {
            on := false
            for n in OPQMore
                on := on || n = lit
            z := "m:more", OPQZones[z] := [W - 12 - moreW, 42, moreW, 26]
            RLChamfer(g, W - 12 - moreW, 64, moreW, on ? 2 : 1, 0, on ? RL.gold : 0x50E6AB71)
            RLText(g, "MORE ▾", W - 12 - moreW, 42, moreW, 22, 12, on || OPQHz = z ? RL.gold : 0xFFC9B79C)
        }
    }
    RLTShow(bmp, g, OPQPic)
}
OPBarLit() {
    view := RLTView()
    return MNSection(RLTMarksDone, RLTScroll.Has(view) ? RLTScroll[view] : 0, RLTMost)
}
OPZoneAt(zones, x, y) {
    for z, r in zones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4]
            return z
    return ""
}
OPQClick(wp, lp, msg, hwnd) {
    x := lp & 0xFFFF, y := lp >> 16 & 0xFFFF
    if hwnd = OPQ.Hwnd || hwnd = OPQPic.Hwnd
        z := OPZoneAt(OPQZones, x, y)
    else if hwnd = OPK.Hwnd || hwnd = OPKPic.Hwnd
        z := OPZoneAt(OPKZones, x, y), z := z = "" ? "" : "k:" z
    else
        return
    if z != ""
        SetTimer(OPQDo.Bind(z), -1)
    return 0
}
OPQHover() {
    global OPQHz, OPKHz
    PSMouse(&mx, &my, &win)
    q := "", kz := ""
    if win = OPQ.Hwnd && OPQOpen()
        WinGetPos(&wx, &wy, , , OPQ), q := OPZoneAt(OPQZones, mx - wx, my - wy)
    if win = OPK.Hwnd && OPKOpen()
        WinGetPos(&wx, &wy, , , OPK), kz := OPZoneAt(OPKZones, mx - wx, my - wy)
    if q != OPQHz
        OPQHz := q, OPQRender()
    if kz != OPKHz
        OPKHz := kz, OPKRender()
}
OPQDo(z) {
    kind := SubStr(z, 1, 2), what := SubStr(z, 3)
    if kind = "p:"
        return RLTDoZone("tab:" what)
    if kind = "g:" {
        groups := OPQGroups()
        return groups.Length >= what && groups[what].pages.Length ? RLTDoZone("tab:" groups[what].pages[1][1]) : 0
    }
    if kind = "s:"
        return RLTGoSection(what)
    if kind = "m:" {
        PSMouse &mx, &my
        return RLTDropdown(OPQMore, mx - 100, my + 12, 240, (t) => RLTGoSection(t))
    }
    if what = "fold"
        return (RLTToggleMenu(), OPKRender())
    WinGetPos &wx, &wy, , , OPK
    k := PSk(OPK.Hwnd), r := OPKZones[what]
    if what = "quick"
        return QJOpen(wx + Round(r[1] * k), wy + Round((r[2] + r[4]) * k) + 4)
    if what = "afk"
        return AAPickAny(wx + Round(r[1] * k), wy + Round((r[2] + r[4]) * k))
    EDDo(what)
    OPKRender(), OPQSeen := "", OPBarSync()
}
