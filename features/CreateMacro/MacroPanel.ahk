
global CMPW := 276, CMPTabW := 26, CMPTabH := 108, CMPOver := 3, CMPRow := 30, CMPMax := 10, CMPZones := Map(), CMPHz := "", CMPTop := 0, CMPSeen := ""
global CMP := {k: 1, on: false, open: true, side: "R", x: 0, y: 0, s: 1.0, from: 1.0, t: 0, h: 0, w: {x: 0, y: 0, w: 0, h: 0}, p: [0, 0], q: [0, 0, 0, 0], rows: [], drag: ""}
global CMPanel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000000", "Macro panel")
CMPanel.BackColor := "2A1F14", CMPanel.MarginX := 0, CMPanel.MarginY := 0
global CMPTabPic := CMPanel.AddPicture("x0 y0 w" CMPTabW " h" CMPTabH " +0xE +0x4000000")
global CMPPic := CMPanel.AddPicture("x0 y0 w" CMPW " h" (56 + CMPMax * CMPRow) " +0xE +0x4000000")
global CMEW := 400, CMEH := 680, CMEZones := Map(), CMEHz := ""
global CMEdit := {stored: "", set: Map(), len: 0, n: 0, pics: 0, shot: false}
global CMEWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Macro settings")
CMEWin.BackColor := "2A1F14", CMEWin.MarginX := 0, CMEWin.MarginY := 0
global CMEPic := CMEWin.AddPicture("x0 y0 w" CMEW " h" CMEH " +0xE")
global CMAW := 380, CMAZones := Map()
global CMAWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000000", "Line up")
CMAWin.BackColor := "2A1F14", CMAWin.MarginX := 0, CMAWin.MarginY := 0
global CMAPic := CMAWin.AddPicture("x0 y0 w" CMAW " h400 +0xE")
global CMDemo := ""
global CMGhost := RLTOverlayNew(), CMSign := RLTOverlayNew()
OnMessage(0x201, RLTP(PSMsg(CMClick)))
OnMessage(0x203, RLTP(PSMsg(CMClick)))
OnMessage(0x20A, RLTP(PSMsg(CMWheel)))
OnMessage(0x14, (wParam, lParam, msg, hwnd) => hwnd = CMPanel.Hwnd || hwnd = CMPPic.Hwnd || hwnd = CMPTabPic.Hwnd ? 1 : "")

global CMIcoPencil := [".......K.", "......KWK", ".....KWWK", "....KWWK.", "...KWWK..", "..KWWK...", ".KPWK....", ".KPK.....", ".KK......"]
global CMIcoPlay := ["G......", "GGG....", "GGGGG..", "GGGGGGG", "GGGGG..", "GGG....", "G......"]
global CMIcoStop := ["RRRRRRR", "RRRRRRR", "RRRRRRR", "RRRRRRR", "RRRRRRR", "RRRRRRR", "RRRRRRR"]
global CMIcoRec := ["..RRR..", ".RRRRR.", "RRRRRRR", "RRRRRRR", "RRRRRRR", ".RRRRR.", "..RRR.."]
global CMIcoPin := ["..KKKKK..", "...KPK...", "...KPK...", "..KPPPK..", ".KKKKKKK.", "....K....", "....K....", "....K...."]
global CMIcoGrip := ["KK.KK", "KK.KK", ".....", "KK.KK", "KK.KK", ".....", "KK.KK", "KK.KK"]
global CMIcoDots := ["KK..KK..KK", "KK..KK..KK"]
global CMIcoUp := ["...K...", "..KKK..", ".KKKKK."], CMIcoDn := [".KKKKK.", "..KKK..", "...K..."]
global CMIcoPal := Map("K", RL.ink, "W", 0xFFFFF1D8, "P", 0xFFC98A4A, "G", 0xFF3E7A2E, "R", 0xFFBA2A1A)

CMPMouse(&mx, &my, &over := 0) {
    MouseGetPos &mx, &my, &over
    if CMP.k != 1
        mx := Round(mx / CMP.k), my := Round(my / CMP.k)
}
CMPOut(v*) {
    for i, n in v
        v[i] := Round(n * CMP.k)
    return v
}

CMWinWatch() {
    global CMPHz, CMEHz
    static n := 0
    if DllCall("IsWindowVisible", "ptr", CMPanel.Hwnd) && !IsObject(CMP.drag) {
        CMPMouse(&mx, &my, &over)
        if (z := over = CMPanel.Hwnd ? CMPAt(mx, my) : "") != CMPHz
            CMPHz := z, CMPRender()
        if !Mod(++n, 10) && CMPState() != CMPSeen
            CMPRender()
    }
    if DllCall("IsWindowVisible", "ptr", CMEWin.Hwnd) && (z := CMZoneAt(CMEWin, CMEZones)) != CMEHz
        CMEHz := z, CMERender()
}
CMZoneAt(win, zones) {
    PSMouse &mx, &my, &h
    if h != win.Hwnd
        return ""
    WinGetPos &px, &py, , , win
    return CMZoneIn(zones, mx - px, my - py)
}
CMZoneIn(zones, x, y) {
    for k, r in zones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4]
            return k
    return ""
}

CMPanelIsOn() => IniRead(RLTINI, "MacroPanel", "On", 0) = 1
CMPanelSwitch() {
    on := !CMPanelIsOn()
    IniWrite on ? 1 : 0, RLTINI, "MacroPanel", "On"
    if on
        CMPanelShow(true)
    else
        CMPanel.Hide()
    if RLTMenuOpen() && RLTTab = "EXTERNAL"
        RLTRenderMenu()
}
CMPins() => CMNames("Pins")
CMNone() => CMNames("Groups")
CMNames(key) {
    out := []
    loop parse IsObject(CMDemo) ? CMDemo[key] : IniRead(RLTINI, "MacroPanel", key, ""), "|"
        if A_LoopField != ""
            out.Push(A_LoopField)
    return out
}
CMSaveNames(key, arr) {
    s := ""
    for x in arr
        s .= (s = "" ? "" : "|") x
    IniWrite s, RLTINI, "MacroPanel", key
}
CMPChange(fn) {
    list := EXList(), pins := CMPins(), none := CMNone()
    fn.Call(list, pins, none)
    EXSave(list), CMSaveNames("Pins", pins), CMSaveNames("Groups", none), CMRefresh()
}
CMPinsFollow(old, new) {
    pins := CMPins()
    if CPFollow(pins, old, new)
        CMSaveNames("Pins", pins)
}
CMPRows() => CPRows(EXList(), EXClosed(), CMPins(), CMNone())
CMPState() {
    s := CMRec.on ? "R" : "", titles := EXTitles()
    for e in EXList()
        s .= e "`n" (EXRunning(EXPathOf(e), titles) ? 1 : 0)
    return s
}

CMPVert() => CMP.side = "L" || CMP.side = "R"
CMPanelShow(open := "") {
    if !CMP.on {
        CMP.on := true, c := KCClient(), CMP.x := c.x + c.w - CMPTabW, CMP.y := c.y + c.h // 3, CMP.side := "R"
        if RegExMatch(IniRead(RLTINI, "MacroPanel", "TabAt", ""), "^(-?\d+),(-?\d+)(?:,([LRTB]))?$", &m) {
            CMP.x := Integer(m[1]), CMP.y := Integer(m[2]), CMP.side := m[3]
            if m[3] = ""
                MonitorGet(MonitorUnder(CMP.x, CMP.y), &l, , &r), CMP.side := CMP.x < (l + r) // 2 ? "L" : "R"
        }
        CMPScale(CMP.x, CMP.y), CMP.x := Round(CMP.x / CMP.k), CMP.y := Round(CMP.y / CMP.k)
        CMP.open := IniRead(RLTINI, "MacroPanel", "Tab", 0) != 1
    }
    if open != ""
        CMP.open := open
    SetTimer(CMPSlideStep, 0), CMP.s := CMP.open ? 1.0 : 0.0
    CMPRender(true)
    CMPanel.GetPos(&x, &y, &w, &h)
    CMPanel.Show("NA x" x " y" y " w" w " h" h)
    RLTFront(CMPanel)
}
CMPScale(x, y) {
    CMP.k := PSAt(x, y), PS.own[CMPanel.Hwnd] := CMP.k
    PS.pic[CMPPic.Hwnd] := PS.pic[CMPTabPic.Hwnd] := CMPanel.Hwnd
}
CMPSlide() {
    CMP.open := !CMP.open, CMP.from := CMP.s, CMP.t := A_TickCount
    IniWrite CMP.open ? 0 : 1, RLTINI, "MacroPanel", "Tab"
    CMP.s := Max(CMP.s, 0.001)
    CMPRender()
    SetTimer CMPSlideStep, 10
    CMPSlideStep()
}
CMPSlideStep() {
    f := Min(1, (A_TickCount - CMP.t) / 170), f := 1 - (1 - f) ** 3
    CMP.s := CMP.from + ((CMP.open ? 1 : 0) - CMP.from) * f
    if f >= 1 {
        SetTimer(CMPSlideStep, 0), CMP.s := CMP.open ? 1.0 : 0.0
        CMPRender()
    }
    CMPPlace()
}
CMPArea(x, y, &l, &t, &r, &b) {
    MonitorGet(MonitorUnder(Round(x * CMP.k), Round(y * CMP.k)), &l, &t, &r, &b)
    c := KCClient()
    if c.h > (b - t) * 0.6 && c.x + c.w // 2 > l && c.x + c.w // 2 < r && c.y + c.h // 2 > t && c.y + c.h // 2 < b
        t := Max(t, c.y), b := Min(b, c.y + c.h)
    if CMP.k != 1
        l := Round(l / CMP.k), t := Round(t / CMP.k), r := Round(r / CMP.k), b := Round(b / CMP.k)
}
CMPFit(n) {
    CMPArea(CMP.x, CMP.y, &l, &t, &r, &b)
    CMP.h := Max(CMPTabH + 16, 52 + Max(1, Min(CMPMax, n)) * CMPRow), lap := CMPTabW - CMPOver
    if CMPVert() {
        CMP.x := CMP.side = "L" ? l : r - CMPTabW, CMP.y := Max(t, Min(b - CMPTabH, CMP.y))
        top := Max(t, Min(b - CMP.h, CMP.y - 8)), CMP.w := {x: CMP.side = "L" ? l : r - CMPW - lap, y: top, w: CMPW + lap, h: CMP.h}
        CMP.p := [CMP.side = "L" ? lap : 0, 0], CMP.q := [CMP.side = "L" ? 0 : CMPW - CMPOver, CMP.y - top, CMPTabW, CMPTabH]
    } else {
        CMP.y := CMP.side = "T" ? t : b - CMPTabW, CMP.x := Max(l, Min(r - CMPTabH, CMP.x))
        lft := Max(l, Min(r - CMPW, CMP.x - (CMPW - CMPTabH) // 2)), CMP.w := {x: lft, y: CMP.side = "T" ? t : b - CMP.h - lap, w: CMPW, h: CMP.h + lap}
        CMP.p := [0, CMP.side = "T" ? lap : 0], CMP.q := [CMP.x - lft, CMP.side = "T" ? 0 : CMP.h - CMPOver, CMPTabH, CMPTabW]
    }
}
CMPOff() {
    off := (1 - CMP.s) * (CMPVert() ? CMPW : CMP.h), off := Round(CMP.side = "L" || CMP.side = "T" ? -off : off)
    return CMPVert() ? [off, 0] : [0, off]
}
CMPPlace() {
    w := CMP.w, p := CMP.p, q := CMP.q, off := CMPOff(), x := p[1] + off[1], y := p[2] + off[2]
    rgn := RLRgn(q[1], q[2], q[3], q[4])
    if CMP.s > 0 {
        part := RLRgn(x, y, CMPW, CMP.h), box := DllCall("CreateRectRgn", "int", p[1], "int", p[2], "int", p[1] + CMPW, "int", p[2] + CMP.h, "ptr")
        DllCall("CombineRgn", "ptr", part, "ptr", part, "ptr", box, "int", 1), DllCall("CombineRgn", "ptr", rgn, "ptr", rgn, "ptr", part, "int", 2)
        DllCall("DeleteObject", "ptr", part), DllCall("DeleteObject", "ptr", box)
    }
    DllCall("SetWindowPos", "ptr", CMPTabPic.Hwnd, "ptr", 0, "int", Round(q[1] * CMP.k), "int", Round(q[2] * CMP.k), "int", 0, "int", 0, "uint", 0x11)
    DllCall("SetWindowPos", "ptr", CMPPic.Hwnd, "ptr", 0, "int", Round(x * CMP.k), "int", Round(y * CMP.k), "int", 0, "int", 0, "uint", 0x15)
    DllCall("SetWindowPos", "ptr", CMPanel.Hwnd, "ptr", 0, "int", Round(w.x * CMP.k), "int", Round(w.y * CMP.k), "int", Round(w.w * CMP.k), "int", Round(w.h * CMP.k), "uint", 0x14)
    PSRgn(CMPanel.Hwnd, rgn)
    CMPJoin()
}
CMPAt(mx, my) {
    x := mx - CMP.w.x, y := my - CMP.w.y, q := CMP.q
    if x >= q[1] && x < q[1] + q[3] && y >= q[2] && y < q[2] + q[4]
        return "tab"
    return CMP.s < 1 ? "" : CMZoneIn(CMPZones, x - CMP.p[1], y - CMP.p[2])
}

CMPGrab(tab) {
    CoordMode "Mouse", "Screen"
    CMPMouse(&sx, &sy)
    moved := false, lx := sx, ly := sy, from := CMP.side, dx := sx - CMP.x, dy := sy - CMP.y
    while GetKeyState("LButton", "P") {
        MouseGetPos &mx, &my
        if (k := PSAt(mx, my)) != CMP.k
            sx := Round(sx * CMP.k / k), sy := Round(sy * CMP.k / k), CMPScale(mx, my)
        CMPMouse(&mx, &my)
        if (moved || Abs(mx - sx) > 4 || Abs(my - sy) > 4) && (!moved || mx != lx || my != ly) {
            moved := true, lx := mx, ly := my
            CMPArea(mx, my, &l, &t, &r, &b)
            best := ""
            for e in [["L", mx - l], ["R", r - mx], ["T", my - t], ["B", b - my]]
                if best = "" || e[2] - (e[1] = CMP.side ? 40 : 0) < best[2]
                    best := [e[1], e[2] - (e[1] = CMP.side ? 40 : 0)]
            CMP.side := best[1], same := CMPVert() = (from = "L" || from = "R")
            if CMPVert()
                CMP.x := CMP.side = "L" ? l : r - CMPTabW, CMP.y := Max(t, Min(b - CMPTabH, my - (same ? dy : CMPTabH // 2)))
            else
                CMP.y := CMP.side = "T" ? t : b - CMPTabW, CMP.x := Max(l, Min(r - CMPTabH, mx - (same ? dx : CMPTabH // 2)))
            CMPRender(true)
        }
        Sleep 10
    }
    if moved
        IniWrite Round(CMP.x * CMP.k) "," Round(CMP.y * CMP.k) "," CMP.side, RLTINI, "MacroPanel", "TabAt"
    else if tab
        CMPSlide()
}

CMPRender(place := false) {
    global CMPZones, CMPTop, CMPSeen
    static was := ""
    if RLTPreviewFile = "" && !place && !DllCall("IsWindowVisible", "ptr", CMPanel.Hwnd)
        return
    list := EXList(), titles := EXTitles(), CMPSeen := CMPState(), CMPZones := Map(), rows := CMP.rows := CMPRows(), keys := CMKeys()
    CMPFit(rows.Length)
    CMPTop := Max(0, Min(CMPTop, rows.Length - CMPMax))
    runs := Map()
    for i, e in list
        path := EXPathOf(e), runs[i] := {path: path, there: FileExist(path) != "", on: FileExist(path) != "" && EXRunning(path, titles)}
    busy := 0
    for i, r in runs
        busy += r.on
    tb := CMPTabDraw(CMRec.on ? 0xFFE04030 : busy ? 0xFF7CC25A : 0xFF5A452E)
    h := CMP.h, px := 0
    bmp := RLTCanvas(CMPW, h, &g, 0, CMPPic)
    RLFrame(g, px, 0, CMPW, h, false)

    Ico(z, art, x, y, w, ih, box := false) {
        CMPZones[z] := [x, y, w, ih]
        if box || CMPHz = z
            RLBox(g, x, y, w, ih, CMPHz = z ? "hover" : "normal")
        RLPixelArt(g, art, x + (w - StrLen(art[1])) // 2, y + (ih - art.Length) // 2, 1, CMIcoPal)
    }
    RLText(g, "MACROS", px + 14, 9, 90, 26, 16, RL.gold, 0)

    CMPZones["zhead"] := [px, 0, CMPW, 42]
    rk := CMRec.on ? "STOP" : "RECORD"
    CMPZones["rec"] := [px + CMPW - 132, 10, 84, 24]
    RLBox(g, px + CMPW - 132, 10, 84, 24, CMPHz = "rec" ? "hover" : CMRec.on ? "selected" : "normal")
    RLPixelArt(g, CMRec.on ? CMIcoStop : CMIcoRec, px + CMPW - 122, 19, 1, CMIcoPal)
    RLText(g, rk, px + CMPW - 112, 10, 60, 24, 12, RL.ink)
    Ico("plus", CMIcoDots, px + CMPW - 42, 10, 28, 24, true)
    RLChamfer(g, px + 12, 41, CMPW - 24, 1, 0, 0x60E6AB71)

    bar := rows.Length > CMPMax, x0 := px + 10, rw := CMPW - 20 - (bar ? 12 : 0)
    DrawRow(k, y, live := true) {
        r := rows[k], hov := live && !IsObject(CMP.drag) && RegExMatch(CMPHz, ":" k "$"), bh := CMPRow - 3
        if r.HasOwnProp("head") {
            if live
                CMPZones["zrow:" k] := [x0, y, rw, CMPRow]
            RLChamfer(g, x0, y, rw, bh, 3, hov ? 0xFF4A3822 : 0xFF3A2B1B), RLChamfer(g, x0, y + bh - 1, rw, 1, 0, 0x70E6AB71)
            RLPixelArt(g, r.shut ? ["K..", "KK.", "KKK", "KK.", "K.."] : ["KKKKK", ".KKK.", "..K.."], x0 + 9, y + (r.shut ? 9 : 11), 2, Map("K", RL.copper))
            xr := x0 + rw - 4, on := 0
            for i, e in list
                on += EXGroupOf(e) = r.head && runs[i].on
            if hov
                xr := Tools(k, xr - 24, y, bh, r, true)
            else {
                t := on ? on " ON" : r.n ? r.n "" : "EMPTY", tw := Ceil(RLTextWidth(g, t, 11)) + 6
                RLText(g, t, xr - tw - 2, y, tw, bh, 11, on ? 0xFF7CC25A : 0xFFC9B79C, 2), xr -= tw + 4
                if r.pin
                    RLPixelArt(g, CMIcoPin, xr -= 14, y + 9, 1, Map("K", RL.gold, "P", RL.copper))
            }
            RLText(g, StrUpper(r.head), x0 + 26, y, xr - x0 - 28, bh, 12, RL.gold, 0)
            return
        }
        if !runs.Has(r.i)
            return
        m := runs[r.i], xx := x0 + (r.grp != "" ? 14 : 0), w := x0 + rw - xx
        if r.grp != ""
            RLChamfer(g, x0 + 5, y - 3, 1, CMPRow, 0, 0x90E6AB71), RLChamfer(g, x0 + 5, y + 13, 7, 1, 0, 0x90E6AB71)
        RLBox(g, xx, y, w, bh, m.on ? "selected" : "normal")
        if col := EXColor(EXStored(list[r.i]))
            RLChamfer(g, xx + 4, y + 4, w - 8, bh - 8, 0, 0x26000000 | col & 0xFFFFFF), RLChamfer(g, xx + 3, y + 5, 3, bh - 10, 0, col)
        if live
            CMPZones["zrow:" k] := [xx, y, w, CMPRow]
        if hov || !live
            RLPixelArt(g, CMIcoGrip, xx + 8, y + 9, 1, Map("K", 0xFF9C7F5E))
        else if r.pin
            RLPixelArt(g, CMIcoPin, xx + 6, y + 9, 1, CMIcoPal)
        else if m.on
            RLPixelArt(g, [".KK.", "KKKK", "KKKK", ".KK."], xx + 9, y + 12, 1, Map("K", RL.green))
        xr := xx + w - 4
        if live {
            if m.there
                Ico("run:" k, m.on ? CMIcoStop : CMIcoPlay, xr - 25, y + 2, 24, bh - 4)
            Ico("ed:" k, CMIcoPencil, xr - 49, y + 2, 24, bh - 4)
        }
        xr -= 50, key := keys.Has(st := EXStored(list[r.i])) ? StrUpper(keys[st]) : ""
        if hov
            xr := Tools(k, xr, y, bh, r, false)
        else if key != "" {
            tw := Min(54, Ceil(RLTextWidth(g, key, 10)) + 8), xr -= tw + 2
            RLChamfer(g, xr, y + 6, tw, bh - 12, 2, RL.dark), RLChamfer(g, xr + 1, y + 7, tw - 2, bh - 14, 1, RL.gold)
            RLTextFit(g, key, xr, y + 6, tw, bh - 12, 10, RL.ink, 1, 7)
        }
        RLText(g, EXName(m.path), xx + 20, y, xr - xx - 22, bh, 13, m.there ? RL.ink : RL.disText, 0)
    }
    Tools(k, xr, y, bh, r, head) {
        if head
            CMPZones["ed:" k] := [xr, y + 2, 24, bh - 4], RLBox(g, xr, y + 2, 24, bh - 4, CMPHz = "ed:" k ? "hover" : "normal")
            , RLPixelArt(g, CMIcoPencil, xr + 7, y + 9, 1, CMIcoPal)
        for z in [["pin:", CMIcoPin, xr -= 24, y + 2, 22, bh - 4], ["up:", CMIcoUp, xr -= 22, y + 1, 20, bh // 2], ["dn:", CMIcoDn, xr, y + 1 + bh // 2, 20, bh // 2 - 1]] {
            CMPZones[z[1] k] := [z[3], z[4], z[5], z[6]], on := z[1] = "pin:" && r.pin
            if head || on || CMPHz = z[1] k
                RLBox(g, z[3], z[4], z[5], z[6], CMPHz = z[1] k ? "hover" : on ? "selected" : "normal")
            RLPixelArt(g, z[2], z[3] + (z[5] - StrLen(z[2][1])) // 2, z[4] + (z[6] - z[2].Length) // 2, 1, CMIcoPal)
        }
        return xr - 2
    }
    y := 47
    loop Min(CMPMax, rows.Length) {
        k := CMPTop + A_Index
        if !IsObject(CMP.drag) || CMP.drag.k != k
            DrawRow(k, y)
        else
            RLChamfer(g, x0, y, rw, CMPRow - 3, 3, 0xFF21180F)
        y += CMPRow
    }
    if !rows.Length
        RLText(g, "RECORD makes your first macro.", px + 14, 47, CMPW - 28, 26, 12, 0xFFC9B79C, 0)
    if bar {
        th := CMPMax * CMPRow - 3, bh := Max(24, th * CMPMax // rows.Length), by := 47 + (th - bh) * CMPTop // (rows.Length - CMPMax), bx := px + CMPW - 18
        CMPZones["bar"] := [bx - 4, 47, 16, th]
        RLChamfer(g, bx, 47, 6, th, 1, 0xFF1A130C), RLChamfer(g, bx, by, 6, bh, 1, CMPHz = "bar" ? RL.fill : RL.copper)
    }
    if IsObject(d := CMP.drag) {
        if d.to
            yy := 47 + (d.to - CMPTop - 1) * CMPRow + (d.after ? CMPRow : 0) - 3
            , into := !d.end && ((tr := rows[d.to]).HasOwnProp("head") ? d.after && !rows[d.k].HasOwnProp("head") : tr.grp != "")
            , RLChamfer(g, x0 + (into ? 14 : 0), yy, rw - (into ? 14 : 0), 3, 1, RL.gold)
        DrawRow(d.k, Max(44, Min(h - CMPRow, d.y)), false)
    }
    if RLTPreviewFile != "" {
        all := RLTCanvas(CMP.w.w, CMP.w.h, &ag, 0)
        if CMP.s > 0
            DllCall("gdiplus\GdipDrawImageRectI", "ptr", ag, "ptr", bmp, "int", CMP.p[1], "int", CMP.p[2], "int", CMPW, "int", h)
        DllCall("gdiplus\GdipDrawImageRectI", "ptr", ag, "ptr", tb, "int", CMP.q[1], "int", CMP.q[2], "int", CMP.q[3], "int", CMP.q[4])
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp), DllCall("gdiplus\GdipDisposeImage", "ptr", tb)
        return RLTShow(all, ag, CMPPic)
    }
    spot := CMP.w.x "|" CMP.w.y "|" CMP.h "|" CMP.q[1] "|" CMP.q[2] "|" CMP.side
    if ANBig(CMPPic) {
        if !ANGhosts.Has(CMPanel.Hwnd)
            ANHalf(bmp, CMPPic, CMPW * 2, h * 2), ANHalf(tb, CMPTabPic, CMP.q[3] * 2, CMP.q[4] * 2)
        RL.big.Has(g) && RL.big.Delete(g)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
        crit := Critical("On"), CMPKeep(bmp, tb), Critical(crit)
        if !place && was = spot
            CMPJoin()
    } else {
        RLTShow(bmp, g, CMPPic), CMPKeep()
        (PSPic(CMPTabPic) = 1 ? RLPicSet(CMPTabPic, tb, RL.panel) : ANSmall(tb, CMPTabPic)), DllCall("gdiplus\GdipDisposeImage", "ptr", tb)
    }
    if place || was != spot
        was := spot, CMPPlace()
}
CMPKeep(now*) {
    static kept := []
    for b in kept
        DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    CMP.pics := kept := now
}
CMPJoin() {
    crit := Critical("On")
    if CMP.HasOwnProp("pics") && CMP.pics.Length {
        p := CMP.p, q := CMP.q, off := CMPOff(), all := RLTCanvas(CMP.w.w, CMP.w.h, &g, 0, CMPPic)
        if CMP.s > 0 {
            v := CMPVert(), s := CMP.side
            RLChamfer(g, q[1] - (s = "R" ? 8 : 0), q[2] - (s = "B" ? 8 : 0), q[3] + (v ? 8 : 0), q[4] + (v ? 0 : 8), 4, RL.panel)
            DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", p[1], "int", p[2], "int", CMPW, "int", CMP.h, "int", 0)
            DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", CMP.pics[1], "int", p[1] + off[1], "int", p[2] + off[2], "int", CMPW, "int", CMP.h)
            DllCall("gdiplus\GdipResetClip", "ptr", g)
        }
        DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", CMP.pics[2], "int", q[1], "int", q[2], "int", q[3], "int", q[4])
        TAFade(&all, &g, CMPPic, "Macros", CMP.w.w, CMP.w.h)
        RLTShow(all, g, CMPPic)
        CMPArea(CMP.x, CMP.y, &l, &t, &r, &b), w := CMP.w
        ANEdge(CMPanel, CMP.side, CMPOut(w.x, w.y, w.w, w.h), CMPOut(l, t, r, b), CMPOut(q*), CMP.s = 1 ? CMPOut(p[1], p[2], CMPW, CMP.h) : [0, 0, 0, 0], 0, 0, CMP.s = 0)
    }
    Critical(crit)
}
CMPTabDraw(dot) {
    w := CMP.q[3], h := CMP.q[4], s := CMP.side, out := CMP.s > 0, more := out ? 8 : 0, hot := CMPHz = "tab"
    bmp := RLTCanvas(w, h, &g, 0, CMPPic)
    RLFrame(g, s = "R" ? -more : 0, s = "B" ? -more : 0, w + (CMPVert() ? more : 0), h + (CMPVert() ? 0 : more), false)
    if hot
        RLChamfer(g, 5, 5, w - 10, h - 10, 2, 0xFF46341F)
    if CMPVert() {
        RLPixelArt(g, [".KK.", "KKKK", "KKKK", ".KK."], 9, 9, 2, Map("K", dot))
        for i, c in StrSplit("MACROS")
            RLText(g, c, 0, 18 + (i - 1) * 12, w, 14, 11, hot ? 0xFFFFFFFF : RL.gold)
        toR := (s = "L") = !CMP.open
        RLPixelArt(g, toR ? ["K..", "KK.", "KKK", "KK.", "K.."] : ["..K", ".KK", "KKK", ".KK", "..K"], 10, 93, 2, Map("K", RL.copper))
    } else {
        RLPixelArt(g, [".KK.", "KKKK", "KKKK", ".KK."], 10, 9, 2, Map("K", dot))
        RLText(g, "MACROS", 20, 0, h * 2 + 14, h, 11, hot ? 0xFFFFFFFF : RL.gold)
        dn := (s = "T") = !CMP.open
        RLPixelArt(g, dn ? ["KKKKK", ".KKK.", "..K.."] : ["..K..", ".KKK.", "KKKKK"], 89, 10, 2, Map("K", RL.copper))
    }
    RL.big.Has(g) && RL.big.Delete(g)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return bmp
}

CMWheel(wParam, lParam, msg, hwnd) {
    global CMPTop
    if hwnd != CMPanel.Hwnd && hwnd != CMPPic.Hwnd && hwnd != CMPTabPic.Hwnd
        return
    CMPTop += (wParam << 32 >> 48) > 0 ? -1 : 1
    SetTimer RLTP(CMPRender), -1
    return 0
}
CMBarSlide() {
    global CMPTop
    n := CMP.rows.Length - CMPMax, th := CMPMax * CMPRow - 3
    while GetKeyState("LButton", "P") && n > 0 {
        CMPMouse(&mx, &my)
        py := CMP.w.y + CMP.p[2]
        to := Round(Max(0, Min(1, (my - py - 57) / Max(1, th - 20))) * n)
        if to != CMPTop
            CMPTop := to, CMPRender()
        Sleep 15
    }
}
CMRowDrag(k) {
    global CMPTop
    if k > CMP.rows.Length
        return
    row := CMP.rows[k], at := A_TickCount
    CMPMouse(&sx, &sy)
    last := sy, d := ""
    try while GetKeyState("LButton", "P") {
        CMPMouse(&mx, &my)
        if !IsObject(CMP.drag) && Abs(my - sy) < 6 {
            Sleep 10
            continue
        }
        py := CMP.w.y + CMP.p[2]
        y := my - py - 47, shown := Min(CMPMax, CMP.rows.Length), scroll := 0
        if (y < 0 || y > shown * CMPRow) && A_TickCount - at > 110
            at := A_TickCount, was := CMPTop, CMPTop := Max(0, Min(CMP.rows.Length - CMPMax, CMPTop + (y < 0 ? -1 : 1))), scroll := CMPTop != was
        if !IsObject(CMP.drag) || my != last || scroll {
            to := CMPTop + Max(1, Min(shown, y // CMPRow + 1)), last := my
            after := y - (to - CMPTop - 1) * CMPRow > CMPRow // 2
            CMP.drag := {k: k, y: my - py - CMPRow // 2, to: to, after: after, end: to = CMP.rows.Length && y > shown * CMPRow + 4}
            CMPRender()
        }
        Sleep 10
    }
    finally d := CMP.drag, CMP.drag := ""
    if !IsObject(d) {
        if row.HasOwnProp("head")
            EXZone("grp:" row.head), CMRefresh()
        return
    }
    if d.to = k && !d.end || d.to > CMP.rows.Length
        return CMPRender()
    to := d.end ? "" : CMP.rows[d.to]
    CMPChange((list, pins, none) => CPDrop(list, pins, none, row, to, d.after))
}

CMClick(wParam, lParam, msg, hwnd) {
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    if hwnd = CMPanel.Hwnd || hwnd = CMPPic.Hwnd || hwnd = CMPTabPic.Hwnd {
        CMPMouse(&mx, &my)
        z := CMPAt(mx, my)
        if z != "" && (msg = 0x201 || !(z ~= "^(tab|zrow|zhead)"))
            SetTimer CMPZone.Bind(z), -1
        return 0
    }
    if msg != 0x201
        return
    for p in [[CMEWin, CMEPic, CMEZones, CMEZone], [CMAWin, CMAPic, CMAZones, CMAZone]]
        if hwnd = p[1].Hwnd || hwnd = p[2].Hwnd {
            if (z := CMZoneIn(p[3], x, y)) != ""
                SetTimer p[4].Bind(z), -1
            else
                PostMessage 0xA1, 2, , , p[1]
            return 0
        }
}
CMPZone(z) {
    switch z {
        case "tab": return CMPGrab(true)
        case "zhead": return CMPGrab(false)
        case "rec": return CMRec.on ? CMRecStop(true) : CMRecord()
        case "bar": return CMBarSlide()
        case "plus":
            MouseGetPos &mx, &my
            return RLTDropdown(["RECORD A ROUTE (ZOOM FIRST)", "ADD MACRO…", "NEW GROUP…", "TURN THE PANEL OFF"], mx - 150, my + 10, 210, CMPPlus)
    }
    if !RegExMatch(z, "^(\w+):(\d+)$", &m) || m[2] > CMP.rows.Length
        return
    k := Integer(m[2]), row := CMP.rows[k], list := EXList(), head := row.HasOwnProp("head")
    if !head && row.i > list.Length
        return
    MouseGetPos &mx, &my
    switch m[1] {
        case "zrow": return CMRowDrag(k)
        case "up", "dn": return CMPChange((l, p, n) => CPArrow(l, p, n, row, m[1] = "up" ? -1 : 1))
        case "pin": return CMPChange((l, p, n) => CPPin(p, row, l))
        case "run": return CMPlay(EXStored(list[row.i]))
        case "ed":
            if head
                return RLTDropdown(["RENAME THE GROUP", "TAKE IT APART"], mx - 180, my + 8, 200, CMGroupPick.Bind(row.head))
            items := CMMenu(st := EXStored(list[row.i])), items.InsertAt(items.Length, "GROUP…"), items.InsertAt(items.Length, "COLOUR…")
            if row.grp != ""
                items.InsertAt(items.Length, "TAKE OUT OF " StrUpper(row.grp))
            return RLTDropdown(items, mx - 200, my + 8, 220, CMPick.Bind(st))
    }
}
CMPPlus(item) {
    if InStr(item, "ROUTE")
        return CMRec.on ? 0 : CMRecord(, true)
    if InStr(item, "ADD")
        return SetTimer(() => EXZone("add"), -10)
    if InStr(item, "OFF")
        return CMPanelSwitch()
    RLTAsk("Name the new group", "", CMNewGroup)
}
CMNewGroup(text) {
    if (text := Trim(StrReplace(text, "|"))) != ""
        CMPChange((list, pins, none) => CPFind(none, text) || CPFind(EXGroups(list), text) ? 0 : none.Push(text))
}
CMGroupPick(grp, item) {
    if InStr(item, "RENAME")
        return RLTAsk("Rename the group " grp, grp, (t) => Trim(StrReplace(t, "|")) = "" ? 0 : CMPChange((l, p, n) => CPRenameGroup(l, p, n, grp, t)))
    CMPChange((l, p, n) => CPRenameGroup(l, p, n, grp, ""))
}

CMEditLoad(st) {
    try m := MLParse(FileRead(CMStoredPath(st), "UTF-8"))
    catch
        m := ""
    if !IsObject(m)
        return false
    CMEdit.stored := st, CMEdit.len := MLLength(m.events), CMEdit.n := m.events.Length, CMEdit.pics := m.pics.Count
    CMEdit.set := m.set, CMEdit.shot := m.shot != ""
    return true
}
CMOpenEdit(st) {
    if !CMEditLoad(st)
        return EXTip("This macro's steps can't be read.")
    c := KCClient()
    if !DllCall("IsWindowVisible", "ptr", CMEWin.Hwnd)
        CMEWin.Show("x" (c.x + (c.w - PSN(CMEW, c.x + 20, c.y + 20)) // 2) " y" (c.y + Max(0, (c.h - PSN(CMEH, c.x + 20, c.y + 20)) // 2)) " w" CMEW " h" CMEH)
    PSRgn(CMEWin.Hwnd, RLRgn(0, 0, CMEW, CMEH))
    RLTFront(CMEWin)
    CMERender()
}
CMERender() {
    global CMEZones := Map()
    s := CMEdit.set, st := CMEdit.stored, key := CMKeyOf(st)
    bmp := RLTCanvas(CMEW, CMEH, &g, , CMEPic)
    RLFrame(g, 0, 0, CMEW, CMEH)
    RLText(g, "MACRO SETTINGS", 18, 12, 240, 26, 18, RL.gold, 0)
    CMEZones["close"] := [CMEW - 40, 12, 26, 26]
    RLText(g, "✕", CMEW - 40, 12, 26, 26, 16, CMEHz = "close" ? 0xFFFFFFFF : RL.gold)
    Btn(z, label, x, y, w, kind := "normal", ink := "") {
        CMEZones[z] := [x, y, w, 28]
        RLBox(g, x, y, w, 28, CMEHz = z ? "hover" : kind)
        RLTextFit(g, label, x + 2, y, w - 4, 28, 12, ink = "" ? RL.ink : ink)
    }
    Row(label, note, y, z, val, on := false) {
        RLText(g, label, 20, y - 2, 226, 20, 13, RL.fill, 0)
        RLTextFit(g, note, 20, y + 15, 226, 16, 11, 0xFFC9B79C, 0, 9)
        Btn(z, val, 252, y, CMEW - 272, on ? "selected" : "normal", on ? RL.green : "")
    }
    RLTextFit(g, EXName(st), 20, 44, 226, 24, 16, RL.fill, 0, 10)
    Btn("name", "RENAME", 252, 42, CMEW - 272)
    RLText(g, MLTime(CMEdit.len) " long · " CMEdit.n " steps" (CMEdit.pics ? " · " CMEdit.pics " waits" : "") (s["size"] != "" ? " · recorded at " s["size"] : "")
        , 20, 70, CMEW - 40, 18, 11, 0xFFC9B79C, 0)
    y := 98, cam := s["camera"]
    Row("HOTKEY", "Starts it, and stops it again.", y, "key", key = "" ? "NONE" : StrUpper(key)), y += 38
    Row("CAMERA", cam = "locked" ? "Plays your turns; your mouse can't turn it." : cam = "off" ? "The macro never turns the camera." : "Plays your turns; your mouse stays free."
        , y, "cam", cam = "locked" ? "LOCKED TO ROUTE" : cam = "off" ? "OFF" : "RECORDED"), y += 38
    Row("CAMERA SPEED", "Lower it if turns go too far in game.", y, "turn", s["turn"] " %"), y += 38
    Row("MOUSE CLICKS", "Plays your clicks and where the mouse was.", y, "clicks", s["clicks"] ? "ON" : "OFF", s["clicks"]), y += 38
    Row("LINE UP FIRST", "Shows the start picture before it runs.", y, "align", !CMEdit.shot ? "NO PICTURE" : s["align"] ? "ON" : "OFF", s["align"] && CMEdit.shot), y += 38
    Row("INSTRUCTIONS", s["note"] = "" ? "Your text, shown while lining up." : s["note"], y, "note", s["note"] = "" ? "WRITE" : "CHANGE"), y += 38
    Row("PLAY W A S D", "Off: it never walks; you move yourself.", y, "move", s["move"] ? "ON" : "OFF", s["move"]), y += 38
    Row("WASD STOPS IT", "Press W, A, S or D to take over.", y, "wasd", s["wasd"] ? "ON" : "OFF", s["wasd"]), y += 38
    Row("ANY OTHER KEY STOPS IT", "Every key of yours but W, A, S and D.", y, "anykey", s["anykey"] ? "ON" : "OFF", s["anykey"]), y += 38
    Row("ZOOM FIRST", "All the way in, then steps out, as recorded.", y, "zoom", s["zoom"] ? s["zoom"] " STEPS OUT" : "OFF"), y += 38
    Row("EXTRA WAIT FOR PING", "After pauses. For menus; NONE for routes.", y, "ping", s["ping"] ? s["ping"] " MS" : "NONE"), y += 38
    Row("REPEAT", "How many times in a row.", y, "repeat", s["repeat"] = 0 ? "UNTIL STOPPED" : s["repeat"] = 1 ? "ONCE" : s["repeat"] " TIMES"), y += 40
    RLChamfer(g, 20, y, CMEW - 40, 1, 0, 0x80E6AB71), y += 9
    stop := RLTHotkeyName("MacroStop"), w := (CMEW - 52) // 3
    on := EXRunning(CMStoredPath(st), EXTitles())
    Btn("run", on ? "STOP" : "RUN", 20, y, w, "selected"), Btn("again", "RECORD AGAIN", 26 + w, y, w), Btn("shot", "NEW PICTURE", 32 + 2 * w, y, w), y += 33
    Btn("steps", "EDIT THE STEPS", 20, y, w), Btn("del", "DELETE", 26 + w, y, w), y += 31
    RLTextFit(g, (stop = "" ? "" : StrUpper(stop) " stops a playing macro. ") "Its file has the picture in it: look at it before you share it."
        , 20, y, CMEW - 40, 16, 11, 0xFFC9B79C, 0, 9)
    RLTShow(bmp, g, CMEPic)
}
CMEZone(z) {
    st := CMEdit.stored, s := CMEdit.set
    switch z {
        case "close": return CMEWin.Hide()
        case "name": return CMPick(st, "RENAME")
        case "key": return CMAskKey(st)
        case "cam": CMSet(st, "camera", s["camera"] = "locked" ? "recorded" : s["camera"] = "recorded" ? "off" : "locked")
        case "zoom": return RLTAsk("Zoom steps out before it starts (0 = leave the zoom alone)", s["zoom"], (t) => IsInteger(t := Trim(t)) && t >= 0 ? (CMSet(st, "zoom", Min(20, Integer(t))), CMERender()) : 0)
        case "clicks", "wasd", "anykey", "move": CMSet(st, z, s[z] ? 0 : 1)
        case "align":
            if CMEdit.shot
                CMSet(st, z, s[z] ? 0 : 1)
            else
                EXTip("Click NEW PICTURE first.")
        case "ping": CMSet(st, "ping", s["ping"] < 50 ? 50 : s["ping"] < 100 ? 100 : s["ping"] < 150 ? 150 : s["ping"] < 250 ? 250 : 0)
        case "turn": return RLTAsk("Camera speed in % (100 = as recorded)", s["turn"], (t) => (CMSet(st, "turn", MLTurn(t)), CMERender()))
        case "note": return RLTAsk("What to do before it starts", s["note"], (t) => (CMSet(st, "note", Trim(t)), CMERender()), , , 340)
        case "repeat": return RLTAsk("How many times? 0 = until stopped", s["repeat"], CMSetRepeat.Bind(st))
        case "run":
            CMEWin.Hide()
            return CMPlay(st)
        case "again": return CMRecord(st)
        case "shot": return CMNewShot(st)
        case "steps": return CMPick(st, "EDIT THE STEPS")
        case "del": return CMDelete(st)
    }
    CMERender()
}
CMSetRepeat(st, t) {
    if IsInteger(t := Trim(t)) && t >= 0
        CMSet(st, "repeat", Integer(t)), CMERender()
}
CMNewShot(st) {
    path := CMStoredPath(st), shot := ""
    try shot := CMTakeShot()
    if shot = ""
        return EXTip("Open Roblox first: the picture is what the game shows now.")
    try CMWrite(path, MLSetText(MLSetShot(FileRead(path, "UTF-8"), MLFold(shot)), "align", 1))
    catch
        return EXTip("Couldn't change the macro's file.")
    CMEditLoad(st), CMERender(), EXTip("The start picture is now what the game shows.")
}

CMAlignDraw() {
    global CMAZones := Map()
    c := KCClient()
    if CMAl.bmp && CMAl.view != "OFF" && RLTPreviewFile = "" {
        iw := 0, ih := 0
        DllCall("gdiplus\GdipGetImageWidth", "ptr", CMAl.bmp, "uint*", &iw), DllCall("gdiplus\GdipGetImageHeight", "ptr", CMAl.bmp, "uint*", &ih)
        ghost := CMAl.view = "GHOST", CMGhost.alpha := ghost ? 120 : 255
        s := ghost ? Min(c.w / Max(1, iw), c.h / Max(1, ih)) : c.w * 0.3 / Max(1, iw)
        RLTOverlayDraw(CMGhost, CMAl.bmp, ghost ? c.x + (c.w - iw * s) / 2 : c.x + c.w - iw * s - 12, ghost ? c.y + (c.h - ih * s) / 2 : c.y + c.h * 0.3, s)
    } else if CMGhost.shown
        RLTOverlayHide(CMGhost)
    tmp := RLTCanvas(4, 4, &mg)
    lines := RLTWrap(mg, [CMAl.note != "" ? CMAl.note : "Stand and look exactly like the picture, then start."], CMAW - 46, 13)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", mg), DllCall("gdiplus\GdipDisposeImage", "ptr", tmp)
    other := CMAl.size != "" && CMAl.size != c.w "x" c.h
    warn := other ? ["Recorded with the game at " CMAl.size ", it's " c.w "x" c.h " now:", "clicks on the screen can be off."] : []
    low := CMAl.mana != "" && CMAl.now != "" && Abs(CMAl.mana - CMAl.now) > 10
    if CMAl.mana != "" && CMAl.now != ""
        warn.Push("MANA: " CMAl.mana " % in the picture, " CMAl.now " % now." (low ? " Make it the same." : ""))
    h := 90 + lines.Length * 18 + (warn.Length ? warn.Length * 16 + 2 : 0)
    bmp := RLTCanvas(CMAW, h, &g, , CMAPic)
    RLFrame(g, 0, 0, CMAW, h, false)
    RLTextFit(g, "LINE UP: " StrUpper(EXName(CMAl.path)), 20, 10, CMAW - 40, 24, 15, RL.gold, 0, 10)
    y := 38
    for line in lines
        RLText(g, line, 20, y, CMAW - 40, 18, 13, 0xFFF1E6CF, 0), y += 18
    for i, line in warn
        RLText(g, line, 20, y + 2, CMAW - 40, 16, 11, i = warn.Length && CMAl.now != "" && !low ? 0xFF7CC25A : 0xFFE8846A, 0), y += 16
    y += warn.Length ? 2 : 0
    key := RLTHotkeyName("MacroRecord")
    for b in [["go", "START" (key = "" ? "" : " (" StrUpper(key) ")"), 20, 126, "selected"], ["view", "PICTURE: " CMAl.view, 152, 124, "normal"], ["no", "CANCEL", 282, 78, "normal"]] {
        CMAZones[b[1]] := [b[3], y + 8, b[4], 30]
        RLBox(g, b[3], y + 8, b[4], 30, b[5]), RLTextFit(g, b[2], b[3], y + 8, b[4], 30, 12, RL.ink)
    }
    RLTShow(bmp, g, CMAPic)
    if RLTPreviewFile != ""
        return
    CMAWin.Show("NA x" (c.x + (c.w - PSN(CMAW, c.x + 20, c.y + 20)) // 2) " y" (c.y + 90) " w" CMAW " h" h)
    PSRgn(CMAWin.Hwnd, RLRgn(0, 0, CMAW, h))
    RLTFront(CMAWin)
}
CMAZone(z) {
    if z = "go"
        return CMAlignGo()
    if z = "no"
        return CMAlignEnd()
    CMAl.view := CMAl.view = "GHOST" ? "CORNER" : CMAl.view = "CORNER" ? "OFF" : "GHOST"
    CMAlignDraw()
}

CMSignDraw() {
    if RLTPreviewFile = "" && (!CMRec.on || !CMRec.hwnd || CMRec.saving)
        return
    key := RLTHotkeyName("MacroRecord"), mk := RLTHotkeyName("MacroMark")
    l1 := "RECORDING  " MLTime(A_TickCount - CMRec.at) (key = "" ? "" : "     " StrUpper(key) " stops")
    l2 := mk = "" ? "" : StrUpper(mk) ": wait here for what's under the mouse" (CMRec.marks ? "  (" CMRec.marks ")" : "")
    h := l2 = "" ? 30 : 48, bmp := RLTCanvas(330, h, &g, 0)
    RLChamfer(g, 0, 0, 330, h, 3, RL.dark), RLChamfer(g, 1, 1, 328, h - 2, 2, RL.copper), RLChamfer(g, 3, 3, 324, h - 6, 1, 0xF02A1F14)
    RLPixelArt(g, [".RRR.", "RRRRR", "RRRRR", "RRRRR", ".RRR."], 14, 10, 2, Map("R", 0xFFE04030))
    RLText(g, l1, 32, 3, 290, 24, 14, RL.gold, 0)
    if l2 != ""
        RLText(g, l2, 14, 25, 308, 18, 11, 0xFFC9B79C, 0)
    if RLTPreviewFile != ""
        return RLTShow(bmp, g, CMPPic)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    c := KCClient()
    RLTOverlayDraw(CMSign, bmp, c.x + (c.w - 330) // 2, c.y + 44)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}
