global RLTAlways := IniRead(RLTINI, "RLTools", "AlwaysShow", 0) = 1, RLTOverlaysOff := false
global ED := {on: IniRead(RLTINI, "RLTools", "EdgeTab", 0) = 1, side: "", x: 0, y: 0, s: 0.0, from: 0.0, t: 0, open: false, fit: "", area: "", hz: "", zones: Map(), seen: "", lit: -1}
global EDWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000000", "RLTools tab")
EDWin.BackColor := "2A1F14", EDWin.MarginX := 0, EDWin.MarginY := 0
global EDPic := EDWin.AddPicture("x0 y0 w" EDPW " h" EDPH " +0xE")
RLTStayOnTop.Push(EDWin.Hwnd)
OnMessage(0x201, RLTP(PSMsg(EDClick))), OnMessage(0x203, RLTP(PSMsg(EDClick)))
if ED.on && IsObject(EDSaved := EDWhere(IniRead(RLTINI, "RLTools", "EdgeAt", "")))
    ED.side := EDSaved.side, ED.x := EDSaved.x, ED.y := EDSaved.y

global EDSmall := IniRead(RLTINI, "RLTools", "EdgeSmall", 0) = 1, EDK := EDSmall ? 0.75 : 1
EDGetSmall() => EDSmall
EDSetSmall(on) {
    global EDSmall := on ? true : false, EDK := EDSmall ? 0.75 : 1
    IniWrite on ? 1 : 0, RLTINI, "RLTools", "EdgeSmall"
    if ED.side != ""
        EDPlace()
}
EDFitNow(side, x, y, l, t, r, b) {
    if EDK = 1 {
        f := EDFit(side, x, y, l, t, r, b)
        return {win: f.win, tab: f.tab, body: f.body, of: f}
    }
    o := EDFit(side, Round((x - l) / EDK), Round((y - t) / EDK), 0, 0, Round((r - l) / EDK), Round((b - t) / EDK))
    Sc(q) => [Round(q[1] * EDK), Round(q[2] * EDK), Round((q[1] + q[3]) * EDK) - Round(q[1] * EDK), Round((q[2] + q[4]) * EDK) - Round(q[2] * EDK)]
    w := Sc(o.win), w[3] := Round(o.win[3] * EDK), w[4] := Round(o.win[4] * EDK)
    w[1] := side = "R" ? r - w[3] : l + w[1], w[2] := side = "B" ? b - w[4] : t + w[2]
    return {win: w, tab: Sc(o.tab), body: Sc(o.body), of: o}
}
EDGetOn() => ED.on
EDSetOn(on) {
    ED.on := on ? true : false
    IniWrite ED.on ? 1 : 0, RLTINI, "RLTools", "EdgeTab"
    if on {
        RLTSetAlways(true)
        if RLTBtnHidden
            RLTSetBtnHidden(false)
        EDDropped()
        if ED.side = "" {
            ToolTip "Now drag the RL button to an edge of the screen."
            SetTimer () => ToolTip(), -3500
        }
    } else
        EDLeave()
    RLTTrayChecks(), RLTBtnSync()
}
RLTGetAlways() => RLTAlways
RLTSetAlways(on) {
    global RLTAlways := on ? true : false
    IniWrite RLTAlways ? 1 : 0, RLTINI, "RLTools", "AlwaysShow"
    RLTTrayChecks(), RLTBtnSync()
}

RLTBtnSync() {
    if RLTPreviewFile != "" || !IsSet(RLTMenu)
        return
    show := !OPOn() && !RLTBtnHidden && (RLTShownNow || RLTAlways && !RLTOtherFull())
    for w in [[RLTBtn, show && ED.side = ""], [EDWin, show && ED.side != ""]] {
        if (DllCall("IsWindowVisible", "ptr", w[1].Hwnd) != 0) = (w[2] != 0)
            continue
        if !w[2]
            w[1].Hide()
        else if w[1] = EDWin
            EDPlace(true)
        else
            RLTBtn.Show("NA")
    }
    static other := "", since := 0
    if show && ED.side != "" && ED.s = (ED.open ? 1 : 0) {
        now := EDArea(ED.x, ED.y, &l, &t, &r, &b)
        if now = ED.area
            other := ""
        else if now != other
            other := now, since := A_TickCount
        else if A_TickCount - since > 400
            other := "", EDPlace(true)
    }
}
RLTOtherFull() {
    try {
        h := WinExist("A")
        if !h || RLTRobloxActive() || RLTOursActive() || WinGetClass(h) ~= "^(Progman|WorkerW|Shell_TrayWnd|Shell_SecondaryTrayWnd|XamlExplorerHostIslandWindow|MultitaskingViewFrame|TopLevelWindowForOverflowXamlIsland|Windows\.UI\.Core\.CoreWindow)$"
            return false
        WinGetPos &x, &y, &w, &hh, h
        WinGetPos &bx, &by, , , RLTBtn
        if (m := MonitorUnder(x + w // 2, y + hh // 2)) != (ED.side = "" ? MonitorUnder(bx + 24, by + 24) : MonitorUnder(ED.x, ED.y))
            return false
        MonitorGet(m, &l, &t, &r, &b)
        return x <= l && y <= t && x + w >= r && y + hh >= b && !(WinGetStyle(h) & 0xC00000)
    }
    return false
}

EDArea(x, y, &l, &t, &r, &b) {
    m := MonitorUnder(x, y), MonitorGetWorkArea(m, &l, &t, &r, &b), MonitorGet(m, &ml, &mt, &mr, &mb)
    for h in WinGetList("ahk_group Roblox") {
        try {
            if WinGetMinMax(h) = -1
                continue
            WinGetClientPos &cx, &cy, &cw, &ch, h
            if !(cw > (mr - ml) * 0.6 && ch > (mb - mt) * 0.6 && cx + cw // 2 > ml && cx + cw // 2 < mr && cy + ch // 2 > mt && cy + ch // 2 < mb)
                continue
            if !(on := WinActive(h)) && !EDSeen(h, ml, Max(mt, cy), mr, Min(mb, cy + ch))
                continue
            bar := !on && (b < mb && !EDSeen(h, ml, b, mr, mb) || t > mt && !EDSeen(h, ml, mt, mr, t) || l > ml && !EDSeen(h, ml, mt, l, mb) || r < mr && !EDSeen(h, r, mt, mr, mb))
            if bar
                t := Max(t, cy), b := Min(b, cy + ch)
            else
                l := ml, r := mr, t := Max(mt, cy), b := Min(mb, cy + ch)
            break
        }
    }
    return l "," t "," r "," b
}
EDSeen(hwnd, l, t, r, b) {
    for fx in [0.1, 0.35, 0.65, 0.9]
        for fy in [0.2, 0.5, 0.8] {
            x := Round(l + (r - l) * fx), y := Round(t + (b - t) * fy)
            if DllCall("GetAncestor", "ptr", DllCall("WindowFromPoint", "int64", y << 32 | x & 0xFFFFFFFF, "ptr"), "uint", 2, "ptr") = hwnd
                return true
        }
    return false
}
EDPlace(show := false) {
    global EDK := (EDSmall ? 0.75 : 1) * PSAt(ED.x, ED.y)
    ED.area := EDArea(ED.x, ED.y, &l, &t, &r, &b), ED.fit := EDFitNow(ED.side, ED.x, ED.y, l, t, r, b)
    EDRender(), EDMove(), w := ED.fit.win
    DllCall("SetWindowPos", "ptr", EDWin.Hwnd, "ptr", -1, "int", w[1], "int", w[2], "int", w[3], "int", w[4], "uint", 0x10)
    if show
        EDWin.Show("NA x" w[1] " y" w[2] " w" w[3] " h" w[4])
    EDAlpha()
}
EDShift(&dx, &dy) {
    off := Round((1 - ED.s) * ((ED.side = "L" || ED.side = "R" ? EDPW : EDPH) - EDLap) * EDK)
    dx := ED.side = "L" ? -off : ED.side = "R" ? off : 0, dy := ED.side = "T" ? -off : ED.side = "B" ? off : 0
}
EDMove() {
    EDShift(&dx, &dy), q := ED.fit.tab, p := ED.fit.body, more := Round(8 * EDK)
    tx := q[1] - (ED.side = "L" ? more : 0), ty := q[2] - (ED.side = "T" ? more : 0)
    rgn := RLRgn(tx + dx, ty + dy, q[3] + (ED.side = "L" || ED.side = "R" ? more : 0), q[4] + (ED.side = "T" || ED.side = "B" ? more : 0))
    if ED.s > 0 {
        part := RLRgn(p[1] + dx, p[2] + dy, p[3], p[4])
        DllCall("CombineRgn", "ptr", rgn, "ptr", rgn, "ptr", part, "int", 2), DllCall("DeleteObject", "ptr", part)
    }
    DllCall("SetWindowPos", "ptr", EDPic.Hwnd, "ptr", 0, "int", dx, "int", dy, "int", 0, "int", 0, "uint", 0x15)
    PSRgn(EDWin.Hwnd, rgn)
    ANEdge(EDWin, ED.side, ED.fit.win, StrSplit(ED.area, ","), q, ED.s > 0 ? p : [0, 0, 0, 0], dx, dy, ED.s = 0)
}
EDSlide(open := "") {
    ED.open := open = "" ? !ED.open : open, ED.from := ED.s, ED.t := A_TickCount
    EDAlpha(), EDRender()
    SetTimer RLTP(EDStep), 10
}
EDStep() {
    f := Min(1, (A_TickCount - ED.t) / 190), f := 1 - (1 - f) ** 3
    ED.s := ED.from + ((ED.open ? 1 : 0) - ED.from) * f
    if f >= 1 || ED.side = ""
        SetTimer(RLTP(EDStep), 0), ED.s := ED.open ? 1.0 : 0.0
    if ED.side != ""
        EDMove()
    if ED.s = 0
        EDAlpha(), EDRender()
}
EDPanelActive() {
    if !(a := WinExist("A")) || a = ACPanel.Hwnd || a = ACInd.Hwnd || a = RLTBtn.Hwnd
        return false
    try
        return WinGetPID("ahk_id " a) = DllCall("GetCurrentProcessId")
    return false
}
EDAlpha() {
    lit := ED.open || ED.s > 0 || ED.hz != "" || RLTBtnAlpha >= 100 || EDPanelActive() ? 100 : RLTBtnAlpha
    if lit = ED.lit
        return
    ED.lit := lit
    if ANGhosts.Has(EDWin.Hwnd)
        EDRender()
    else
        WinSetTransparent(lit >= 100 ? "Off" : Round(lit * 255 / 100), EDWin)
}

EDDropped() {
    if !ED.on || RLTBtnHidden
        return
    WinGetPos &x, &y, &w, &h, RLTBtn
    EDArea(x + w // 2, y + h // 2, &l, &t, &r, &b)
    MonitorGet(MonitorUnder(x + w // 2, y + h // 2), &ml, &mt, &mr, &mb)
    if (side := EDSnap(x, y, w, h, ml, mt, mr, mb)) = "" && (side := EDSnap(x, y, w, h, l, t, r, b, -20)) = ""
        return
    ED.side := side, ED.x := Max(l, Min(r - 1, x + w // 2)), ED.y := Max(t, Min(b - 1, y + h // 2)), ED.s := 0.0, ED.open := false
    EDSave(), RLTBtnSync()
}
EDSave() => IniWrite(ED.side = "" ? "" : ED.x "," ED.y "," ED.side, RLTINI, "RLTools", "EdgeAt")
EDLeave(x := "", y := "") {
    if ED.side = ""
        return
    if x = "" {
        x := ED.x - 24 + (ED.side = "L" ? 56 : ED.side = "R" ? -56 : 0), y := ED.y - 24 + (ED.side = "T" ? 56 : ED.side = "B" ? -56 : 0)
    }
    ED.side := "", ED.s := 0.0, ED.open := false, ED.hz := ""
    EDSave(), RLTBtn.Move(x, y), RLTBtnSync()
}

EDAt(mx, my) {
    if ED.side = "" || !IsObject(ED.fit)
        return ""
    EDShift(&dx, &dy), x := (mx - ED.fit.win[1] - dx) / EDK, y := (my - ED.fit.win[2] - dy) / EDK
    for z, r in ED.zones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4]
            return z
    return "panel"
}
EDHover() {
    static n := 0
    if ED.side = "" || !DllCall("IsWindowVisible", "ptr", EDWin.Hwnd)
        return
    MouseGetPos &mx, &my, &over
    if (z := over = EDWin.Hwnd ? EDAt(mx, my) : "") != ED.hz
        ED.hz := z, EDAlpha(), EDRender()
    else if ED.open && !Mod(++n, 10) && EDState() != ED.seen
        EDRender()
    if ED.open && RLTPickPrompt != ""
        EDSlide(false)
}
EDClick(wParam, lParam, msg, hwnd) {
    if hwnd != EDWin.Hwnd && hwnd != EDPic.Hwnd
        return
    SetTimer RLTP(EDGrab), -1
    return 0
}
EDGrab() {
    CoordMode "Mouse", "Screen"
    MouseGetPos &sx, &sy
    z := EDAt(sx, sy), moved := false, lx := sx, ly := sy, ox := ED.x - sx, oy := ED.y - sy
    EDArea(sx, sy, &l, &t, &r, &b), s0 := ED.side, far0 := s0 = "L" ? sx - l : s0 = "R" ? r - sx : s0 = "T" ? sy - t : b - sy
    while GetKeyState("LButton", "P") {
        MouseGetPos &mx, &my
        if z = "tab" && (moved || Abs(mx - sx) > 6 || Abs(my - sy) > 6) && (!moved || mx != lx || my != ly) {
            moved := true, lx := mx, ly := my
            EDArea(mx, my, &l, &t, &r, &b), side := EDNear(mx, my, l, t, r, b, ED.side)
            far := side = "L" ? mx - l : side = "R" ? r - mx : side = "T" ? my - t : b - my
            if far - (side = s0 ? far0 : 0) > 90 {
                EDLeave(mx - 24, my - 24)
                return PostMessage(0xA1, 2, , , RLTBtn)
            }
            ED.side := side, ED.x := side = s0 ? mx + ox : mx, ED.y := side = s0 ? my + oy : my
            EDPlace()
        }
        Sleep 10
    }
    if moved
        return EDSave()
    MouseGetPos &mx, &my
    if z != "panel" && EDAt(mx, my) = z
        EDDo(z)
}
EDDo(z) {
    static wins := Map("kills", [() => KCPanel, KCOpen])
    global RLTOverlaysOff
    if z = "tab"
        return EDSlide()
    if z = "lists"
        return (ECToggle(), EDRender())
    if z = "illu"
        return QJIllu()
    if z = "quick" {
        WinGetPos &wx, &wy, &ww, , EDWin
        r := ED.zones["quick"]
        return QJOpen(wx + Round(r[1] * EDK) - (ED.side = "R" ? PSN(QJW, wx, wy) + 8 : 0), wy + Round((ED.side = "B" ? r[2] : r[2] + 36) * EDK) - (ED.side = "B" ? PSN(QJH, wx, wy) + 8 : 0))
    }
    if z = "bank"
        return (RLTMenuOpen() && RLTView() = "BANK" ? RLTToggleMenu() : ABOpen(), EDRender())
    if !RLTMenuOpen()
        RLTMenuPlace()
    if z = "logo"
        RLTToggleMenu()
    else if z = "over"
        RLTOverlaysOff := !RLTOverlaysOff, RLTVisCheck()
    else if z = "afk" {
        WinGetPos &wx, &wy, , , EDWin
        r := ED.zones["afk"]
        return AAPickAny(wx + Round(r[1] * EDK), wy + Round((r[2] + r[4]) * EDK))
    } else if z = "kill" || z = "died" {
        if !KCEnabled || z = "died" && !KCOn("LifeOn", 1)
            KCOpen()
        else
            z = "kill" ? KCKey() : KCDied()
    } else if wins.Has(z) {
        w := wins[z][1].Call()
        DllCall("IsWindowVisible", "ptr", w.Hwnd) ? w.Hide() : wins[z][2].Call()
    }
    EDRender()
}

EDState() => YACurId "|" PRActive("global") "|" KCEnabled "|" KCNum("Total") "|" KCNum("Life") "|" KCOn("LifeOn", 1) "|" RLTOverlaysOff "|" RLTMenuOpen()
EDRender() {
    if !IsObject(ED.fit)
        return
    w := ED.fit.win, p := ED.fit.of.body, q := ED.fit.of.tab, ED.zones := Map(), ED.seen := EDState()
    bmp := RLTCanvas(w[3], w[4], &g, 0, EDPic), faded := ANBig(EDPic) && ANGhosts.Has(EDWin.Hwnd) && ED.lit > 0 && ED.lit < 100
    if EDK != 1
        DllCall("gdiplus\GdipScaleWorldTransform", "ptr", g, "float", EDK, "float", EDK, "int", 0), RL.big.Has(g) && RL.big.Delete(g)
    s := ED.side, vert := s = "L" || s = "R"
    if ED.open || ED.s > 0 {
        RLChamfer(g, q[1] - (s = "L" ? 8 : 0), q[2] - (s = "T" ? 8 : 0), q[3] + (vert ? 8 : 0), q[4] + (vert ? 0 : 8), 4, RL.panel)
        EDDrawBody(g, p[1], p[2])
    }
    EDDrawTab(g, q[1], q[2])
    if faded
        ANFade(&bmp, &g, EDPic, ED.lit, w[3], w[4])
    RLTShow(bmp, g, EDPic)
}
EDDrawBody(g, x, y) {
    RLFrame(g, x, y, EDPW, EDPH, false)
    pw := 104, flip := ED.side = "R", px := flip ? x + EDPW - pw - 4 : x + 4, cx := flip ? x + 14 : x + pw + 18
    EDDrawPlate(g, px, y + 4, pw, EDPH - 8)
    RLChamfer(g, flip ? px - 1 : px + pw, y + 4, 1, EDPH - 8, 0, RL.copper)
    name := IsObject(a := YACur()) ? YAName(a.v) : PRActive("global"), life := KCOn("LifeOn", 1)
    RLTextFit(g, name = "" ? "RLTOOLS" : name, cx, y + 9, 130, 24, 16, RL.gold, 0, 11)
    if KCEnabled
        RLTextFit(g, (life ? "this life " KCNum("Life") "  ·  " : "") KCNum("Total") " kills", cx + 134, y + 10, 148, 22, 11, 0xFFC9B79C, 2)
    for i, b in [["lists", "CHECKLISTS"], ["bank", "BANK"], ["kills", "KILL COUNTER"], ["over", "OVERLAYS: " (RLTOverlaysOff ? "OFF" : "ON")], ["kill", "+ KILL"], ["afk", "ANTI AFK / GACHA"], ["illu", "ILLU ALT JOIN"], ["quick", "QUICK JOIN"]] {
        bx := cx + Mod(i - 1, 2) * 144, by := y + 38 + (i - 1) // 2 * 35
        ED.zones[b[1]] := [bx, by, 138, 31]
        RLBox(g, bx, by, 138, 31, ED.hz = b[1] ? "hover" : b[1] = "over" && !RLTOverlaysOff ? "selected" : "normal")
        RLText(g, b[2], bx, by, 138, 31, 12, RL.ink)
    }
}
EDDrawPlate(g, x, y, w, h) {
    static bmp := 0
    if !bmp {
        bmp := RLTCanvas(w, h, &pg, 0xFF17110B), gear := RLTGearRows(36)
        for p in [[-30, -34, 2, 1], [w - 46, h - 42, 2, 1], [w - 32, 4, 1, 2], [-4, h - 42, 1, 2], [38, -14, 1, 2], [30, h - 22, 1, 2]] {
            c := p[4] = 1 ? [0xFF8A6A44, 0xFF6E5335, 0xFF3A2B1B] : [0xFF6B6258, 0xFF544C43, 0xFF2E2924]
            RLPixelArt(pg, gear, p[1] + 2, p[2] + 2, p[3], Map("G", 0xFF0C0805, "S", 0xFF0C0805, "D", 0xFF0C0805))
            RLPixelArt(pg, gear, p[1], p[2], p[3], Map("G", c[1], "S", c[2], "D", c[3]))
        }
        for p in [[5, 5], [w - 10, 5], [5, h - 10], [w - 10, h - 10]]
            RLChamfer(pg, p[1], p[2], 5, 5, 1, RL.dark), RLChamfer(pg, p[1] + 1, p[2] + 1, 3, 3, 0, RL.copper)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", pg)
    }
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", bmp, "int", x, "int", y, "int", w, "int", h)
    lx := x + w // 2 - 24, ly := y + h // 2 - 24
    RLChamfer(g, lx - 4, ly - 4, 56, 56, 5, RL.dark), RLChamfer(g, lx - 3, ly - 3, 54, 54, 4, 0xFF6B5038), RLChamfer(g, lx - 1, ly - 1, 50, 50, 3, RL.dark)
    ED.zones["logo"] := [lx, ly, 48, 48]
    RLTDrawButton(g, RLTMenuOpen() ? "selected" : ED.hz = "logo" ? "hover" : "normal", lx, ly)
}
EDLow(c) {
    out := []
    for i, row in c
        loop i = 3 || i = 5 ? 1 : 2
            out.Push(RegExReplace(row, "(.)", "$1$1"))
    return out
}
EDDrawTab(g, x, y) {
    static T := ["XXXXXX", "..XX..", "..XX..", "..XX..", "..XX..", "..XX..", "..XX.."], O := [".XXXX.", "XX..XX", "XX..XX", "XX..XX", "XX..XX", "XX..XX", ".XXXX."]
    static L := ["XX....", "XX....", "XX....", "XX....", "XX....", "XX....", "XXXXXX"], S := [".XXXXX", "XX....", "XX....", ".XXXX.", "....XX", "....XX", "XXXXX."]
    static RLs := ["XXX..X...", "X..X.X...", "X..X.X...", "XXX..X...", "X.X..X...", "X..X.X...", "X..X.XXXX"]
    static tiny := [[".XX..", "X..X.", "XXXX.", "X..X.", "X..X."], ["X..X.", "X..X.", "XXXX.", "X..X.", "X..X."], ["X..X.", "X.X..", "XX...", "X.X..", "X..X."], ""
        , ["X...X", "XX.XX", "X.X.X", "X...X", "X...X"], [".XX..", "X..X.", "XXXX.", "X..X.", "X..X."], [".XXX.", "X....", "X....", "X....", ".XXX."], ["XXX..", "X..X.", "XXX..", "X.X..", "X..X."], [".XX..", "X..X.", "X..X.", "X..X.", ".XX.."]]
    static low := [EDLow(T), EDLow(O), EDLow(O), EDLow(L), EDLow(S)]
    vert := ED.side = "L" || ED.side = "R", w := vert ? EDTab : EDPH, h := vert ? EDPH : EDTab, more := 8, hot := ED.hz = "tab"
    ED.zones["tab"] := [x, y, w, h]
    DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", x, "int", y, "int", w, "int", h, "int", 0)
    RLFrame(g, x - (ED.side = "L" ? more : 0), y - (ED.side = "T" ? more : 0), w + (vert ? more : 0), h + (vert ? 0 : more), false)
    if hot
        RLChamfer(g, x + 5, y + 5, w - 10, h - 10, 2, 0xFF46341F)
    DllCall("gdiplus\GdipResetClip", "ptr", g)
    ink := Map("X", hot ? 0xFFFFFFFF : RL.gold), dim := Map("X", hot ? 0xFFF1E6CF : 0xFFC9A67C), arrow := Map("K", RL.copper)
    if vert {
        mid := x + w // 2
        RLPixelArt(g, RLs, mid - 7, y + 12, 2, ink)
        for i, c in [T, O, O, L, S]
            RLPixelArt(g, c, mid - 2, y + 15 + i * 19, 2, ink)
        ty := y + 34
        for c in tiny
            IsObject(c) ? (RLPixelArt(g, c, mid - 10, ty, 1, dim), ty += 7) : ty += 5
        RLPixelArt(g, (ED.side = "L") != ED.open ? ["K..", "KK.", "KKK", "KK.", "K.."] : ["..K", ".KK", "KKK", ".KK", "..K"], mid - 3, y + h - 18, 2, arrow)
        return
    }
    RLPixelArt(g, RLs, x + 12, y + 7, 2, ink)
    for i, c in low
        RLPixelArt(g, c, x + 20 + i * 17, y + 7, 1, ink)
    tx := x + 37
    for c in tiny
        IsObject(c) ? (RLPixelArt(g, c, tx, y + 21, 1, dim), tx += 6) : tx += 4
    RLPixelArt(g, (ED.side = "T") != ED.open ? ["KKKKK", ".KKK.", "..K.."] : ["..K..", ".KKK.", "KKKKK"], x + w - 22, y + 14, 2, arrow)
}
