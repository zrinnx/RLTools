global DB := {k: 1, gui: "", pic: "", ov: "", scroll: 0, most: 0, x: 0, y: 0, w: 0, h: 0, cols: 1, sig: "", tiles: [], danger: Map(), thumbs: Map(), warnAt: Map(), hold: false, note: "", hz: "", page: [], pthumbs: Map(), ing: Map(), picked: Map()
    , lean: false, plain: "", lwin: "", lpic: "", copy: Map(), ci: 0, cn: 0
    , wgc: Map(), wn: 0, lsent: "", lto: 0, copyAt: 0}
DBOn() => IniRead(RLTINI, "Accounts", "Dashboard", 0) = 1
DBSetOn(on) => (IniWrite(on ? 1 : 0, RLTINI, "Accounts", "Dashboard"), RLTHud.othOn := -1)
DBGetHold() => IniRead(RLTINI, "Accounts", "DashboardHold", 0) = 1 ? 1 : 0
DBSetHold(v) => IniWrite(Mod(v, 2), RLTINI, "Accounts", "DashboardHold")
DBLive() => IniRead(RLTINI, "Accounts", "LiveFight", 0) = 1
DBWarn() => IniRead(RLTINI, "Accounts", "DashboardWarn", 1) = 1
DBLean() => IniRead(RLTINI, "Accounts", "DashboardLean", 0) = 1
DBLeans() => DBLean() && ANGet()
DBShown() => IsObject(DB.gui) && DllCall("IsWindowVisible", "ptr", DB.gui.Hwnd)

DBKey() {
    static last := 0
    rep := A_TickCount - last < 120, last := A_TickCount
    if !DBGetHold()
        return rep ? 0 : DBShown() ? DBClose() : DBOpen()
    if DBShown() || DB.hold
        return
    DB.hold := true, DBOpen()
    SetTimer DBHoldLook, 100
}
DBHoldLook() {
    key := RLTBound.Has("Dashboard") ? RegExReplace(RLTBound["Dashboard"].key, "^[~*$^!+#<>]+") : ""
    if key != "" && GetKeyState(key, "P") && DBShown() || DBShown() && DllCall("IsWindowVisible", "ptr", RLTDrop.Hwnd)
        return
    SetTimer DBHoldLook, 0
    DB.hold := false, DBClose()
}

DBList() {
    if DB.HasOwnProp("demo")
        return DB.demo
    keys := Map(), out := []
    for a in YAAll()
        if h := RMWindow(a.v)
            keys[(YAV(a.v, "Account|Star") = 1 ? "0" : "1") StrLower(YAName(a.v)) "|" a.id] := {a: a, h: h}
    for k, t in keys
        out.Push(t)
    return out
}
DBOpen() {
    DB.tiles := DBList()
    if !IsObject(DB.plain) {
        DB.gui := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale", "Accounts dashboard")
        DB.gui.BackColor := "120D08", DB.gui.MarginX := 0, DB.gui.MarginY := 0
        DB.pic := DB.gui.AddText("x0 y0 w10 h10")
        DB.pic.OnEvent("Click", DBClick), DB.pic.OnEvent("DoubleClick", DBClick)
        PSOn(DB.gui, , , false)
        DB.gui.OnEvent("Escape", (*) => DBClose())
        DB.ov := RLTOverlayNew()
        DllCall("SetWindowLongPtr", "ptr", DB.ov.hwnd, "int", -8, "ptr", DB.gui.Hwnd)
        DllCall("SetWindowDisplayAffinity", "ptr", DB.ov.hwnd, "uint", 0x11), DllCall("SetWindowDisplayAffinity", "ptr", DB.gui.Hwnd, "uint", 0x11)
        DB.plain := DB.gui
        DB.lwin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale", "Accounts dashboard")
        DB.lwin.BackColor := "120D08", DB.lwin.MarginX := 0, DB.lwin.MarginY := 0
        DB.lpic := DB.lwin.AddPicture("x0 y0 w10 h10 +0xE")
        DB.lpic.OnEvent("Click", DBClick), DB.lpic.OnEvent("DoubleClick", DBClick)
        PSOn(DB.lwin, DB.lpic, , false), DB.lwin.OnEvent("Escape", (*) => DBClose())
        DllCall("SetWindowDisplayAffinity", "ptr", DB.lwin.Hwnd, "uint", 0x11)
        for w in [DB.plain, DB.lwin]
            DllCall("SetWindowLongPtr", "ptr", w.Hwnd, "int", -8, "ptr", RLTMenu.Hwnd)
    }
    if (lean := DBLeans()) != DB.lean && DBShown()
        DBClose()
    DB.lean := lean, DB.gui := lean ? DB.lwin : DB.plain
    DB.mon := DBMonitor(), MonitorGetWorkArea(DB.mon, &l, &t, &r, &b), DB.k := PSAt((l + r) // 2, (t + b) // 2)
    DBCopiesGone()
    if DB.lean
        DB.copyAt := A_TickCount + 1500, SetTimer(DBCopyTick, 250)
    DBSize()
    try if h := WinActive("ahk_group Roblox") {
        WinGetPos &wx, &wy, &ww, &wh, h
        l := wx, t := wy, r := wx + ww, b := wy + wh
    }
    DB.x := l + (r - l - Round(DB.w * DB.k)) // 2, DB.y := t + (b - t - Round(DB.h * DB.k)) // 2, DB.sig := ""
    DB.gui.Show("NoActivate x" DB.x " y" DB.y " w" DB.w " h" DB.h), DB.k := PSk(DB.gui.Hwnd)
    DllCall("SetWindowPos", "ptr", DB.gui.Hwnd, "ptr", -1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
    DBThumbs(), DBDraw()
}
DBMonitor() {
    CoordMode("Mouse", "Screen"), MouseGetPos(&x, &y)
    return MonitorUnder(x, y)
}
DBGo(h, mon, move := false) {
    try {
        mm := WinGetMinMax("ahk_id " h)
        if mm = -1
            WinRestore("ahk_id " h), mm := WinGetMinMax("ahk_id " h)
        WinGetPos &x, &y, &w, &hh, "ahk_id " h
        was := MonitorUnder(x + w // 2, y + hh // 2)
        if move && was != mon && mon <= MonitorGetCount() {
            MonitorGet(was, &al, &at, &ar, &ab), MonitorGet(mon, &bl, &bt, &br, &bb)
            p := DBMoved({x: x, y: y, w: w, h: hh}, {l: al, t: at, r: ar, b: ab}, {l: bl, t: bt, r: br, b: bb})
            if mm = 1
                WinRestore "ahk_id " h
            WinMove p.x, p.y, p.w, p.h, "ahk_id " h
            if mm = 1
                WinMaximize "ahk_id " h
        }
        WinActivate "ahk_id " h
    }
}
DBMoved(p, a, b) {
    if p.x <= a.l && p.y <= a.t && p.x + p.w >= a.r && p.y + p.h >= a.b
        return {x: b.l, y: b.t, w: b.r - b.l, h: b.b - b.t}
    w := Min(p.w, b.r - b.l), h := Min(p.h, b.b - b.t)
    fx := a.r - a.l > p.w ? (p.x - a.l) / (a.r - a.l - p.w) : 0, fy := a.b - a.t > p.h ? (p.y - a.t) / (a.b - a.t - p.h) : 0
    return {x: b.l + Round(Max(0, Min(1, fx)) * (b.r - b.l - w)), y: b.t + Round(Max(0, Min(1, fy)) * (b.b - b.t - h)), w: w, h: h}
}
DBClose() {
    if IsObject(DB.gui)
        DB.gui.Hide(), RLTOverlayHide(DB.ov), DBThumbs(true), DB.picked := Map(), SetTimer(DBCopyTick, 0), DBCopiesGone()
            , DB.lean && IsObject(DB.lwin) ? DBLiveSend(DB.lwin.Hwnd "|") : 0, DB.wgc := Map()
}
DBSize() {
    MonitorGetWorkArea(DB.HasOwnProp("mon") && DB.mon <= MonitorGetCount() ? DB.mon : MonitorGetPrimary(), &l, &t, &r, &b)
    if DB.k != 1
        l := Round(l / DB.k), t := Round(t / DB.k), r := Round(r / DB.k), b := Round(b / DB.k)
    n := DB.tiles.Length, cols := n <= 4 ? Max(1, n) : n <= 6 ? 3 : n <= 12 ? 4 : n <= 20 ? 5 : 6
    cols := Max(1, Min(cols, (r - l - 60) // 214))
    full := n ? 52 + Ceil(n / cols) * 214 + 4 : 150
    DB.w := Max(n > 1 ? 600 : 470, n ? 14 + cols * 214 + 16 : 440), DB.h := Min(full, b - t - 40), DB.cols := cols
    DB.most := full - DB.h, DB.scroll := Max(0, Min(DB.scroll, DB.most))
    DB.pic.Move(0, 0, Round(DB.w * DB.k), Round(DB.h * DB.k)), DB.lpic.Move(0, 0, Round(DB.w * DB.k), Round(DB.h * DB.k))
    if DBShown()
        DB.gui.Move(, , DB.w, DB.h)
}
DBTile(i) => {x: (DB.w - 16 - DB.cols * 214 + 14) // 2 + Mod(i - 1, DB.cols) * 214, y: 52 + (i - 1) // DB.cols * 214 - DB.scroll, w: 200, h: 200}
DBWheel(wParam, lParam, msg, hwnd) {
    if !DBShown() || DB.most <= 0 || hwnd != DB.gui.Hwnd && hwnd != DB.pic.Hwnd
        return
    d := (wParam << 32 >> 48) > 0 ? -107 : 107, was := DB.scroll
    DB.scroll := Max(0, Min(DB.most, DB.scroll + d))
    if DB.scroll != was
        DBThumbs(), DB.sig := "", DBDraw()
    return 0
}
OnMessage(0x20A, RLTP(PSMsg(DBWheel)))
DBButtons() {
    out := DBPicked(DB.tiles).Length > 1 ? [["menu", "MENU", 228, 84], ["play", "PLAY", 316, 84], ["afk", "AFK / GACHA ▾", 404, 132]] : []
    out.Push(["close", "✕", DB.w - 52, 36])
    return out
}
DBPicked(tiles) {
    out := []
    for t in tiles
        if DB.picked.Has(t.a.id)
            out.Push({id: t.a.id, h: t.h})
    return out
}
DBPick(id) => DB.picked.Has(id) ? DB.picked.Delete(id) : DB.picked[id] := 1
DBPickHint(n) => n = 1 ? "1 picked: CTRL + CLICK another one" : "CTRL + CLICK picks several: MENU, PLAY or AFK them all"
DBAll(what, tiles, sx, sy) {
    list := DBPicked(tiles), ids := []
    if what != "afk"
        return AAPress(list, what)
    for t in list
        ids.Push(t.id)
    AAPick(ids, sx, sy)
}
DBCheck(g, x, y) {
    RLChamfer(g, x, y, 22, 22, 3, 0xFF1B130B), RLChamfer(g, x + 2, y + 2, 18, 18, 2, 0xFFFFD45E)
    RLPixelArt(g, ["......K", ".....KK", "K...KK.", "KK.KK..", ".KKK...", "..K...."], x + 4, y + 5, 2, Map("K", 0xFF3A2508))
}

DBThumbs(off := false) {
    static props := Buffer(48, 0)
    off := off || DB.lean
    for h, id in DB.thumbs.Clone()
        if off || !DBHas(h)
            DllCall("dwmapi\DwmUnregisterThumbnail", "ptr", id), DB.thumbs.Has(h) ? DB.thumbs.Delete(h) : 0
    if off
        return
    for i, t in DB.tiles {
        if !DB.thumbs.Has(t.h) {
            id := 0
            if DllCall("dwmapi\DwmRegisterThumbnail", "ptr", DB.gui.Hwnd, "ptr", t.h, "ptr*", &id) || !id
                continue
            DB.thumbs[t.h] := id
        }
        try WinGetClientPos , , &cw, &ch, t.h
        catch
            continue
        p := DBTile(i), q := Min(cw, ch)
        NumPut("uint", 0x1F, props, 0)
        NumPut("int", Round(p.x * DB.k), "int", Round(p.y * DB.k), "int", Round((p.x + p.w) * DB.k), "int", Round((p.y + p.h) * DB.k), props, 4)
        NumPut("int", (cw - q) // 2, "int", (ch - q) // 2, "int", (cw - q) // 2 + q, "int", (ch - q) // 2 + q, props, 20)
        NumPut("uchar", 255, props, 36), NumPut("int", WinGetMinMax(t.h) != -1, props, 40), NumPut("int", 1, props, 44)
        DllCall("dwmapi\DwmUpdateThumbnailProperties", "ptr", DB.thumbs[t.h], "ptr", props)
    }
}
DBHas(h) {
    for t in DB.tiles
        if t.h = h
            return true
    return false
}

DBDraw() {
    Critical
    if !DBShown() && RLTPreviewFile = ""
        return
    if DB.lean && ANRun.hwnd != DB.lto
        DB.sig := ""
    fg := WinActive("ahk_group Roblox"), sig := DB.w "x" DB.h "|" DB.scroll "|" fg "|" DBWarn() "|" RLTHz "|" DB.hz
    for t in DB.tiles
        sig .= "|" t.h YAV(t.a.v, "Life|Lives") YAV(t.a.v, "Life|Day") YAName(t.a.v) YAAlias(t.a.v) YAColor(t.a.v) (DB.danger.Has(t.h) && DB.danger[t.h]) DB.picked.Has(t.a.id) DB.thumbs.Has(t.h) DBIng(t.h) AAWhat(t.a.id)
    sig .= DB.lean ? "|" DB.cn "|" DB.wn : ""
    if sig = DB.sig && RLTPreviewFile = ""
        return
    DB.sig := sig
    bmp := RLTCanvas(DB.w, DB.h, &g, , DB.lean ? DB.lpic : DB.k = 1 ? "" : 2)
    RLFrame(g, 0, 0, DB.w, DB.h, false)
    RLText(g, "ACCOUNTS DASHBOARD", 14, 10, 300, 28, 14, RL.gold, 0)
    if DB.tiles.Length > 1 && DBButtons().Length = 1
        RLTextFit(g, DBPickHint(DBPicked(DB.tiles).Length), 228, 10, DB.w - 290, 28, 11, 0xFFC9B79C, 0, 8)
    for b in DBButtons()
        RLBox(g, b[3], 10, b[4], 28, DB.hz = "top:" b[1] ? "hover" : "normal"), RLTextFit(g, b[2], b[3] + 3, 10, b[4] - 6, 28, 12, RL.ink, 1, 8)
    if !DB.tiles.Length {
        RLTextFit(g, "None of your accounts is open in Roblox.", 14, 56, DB.w - 28, 24, 12, RL.gold, 0)
        RLTextFit(g, "Roblox Account Manager tells RLTools which window is whose (SETTINGS > ACCOUNTS).", 14, 84, DB.w - 28, 20, 10, 0xFFC9B79C, 0)
        if !DBOn()
            RLTextFit(g, "Lives and IN DANGER of other windows: the DASHBOARD page > WATCH OTHER WINDOWS.", 14, 106, DB.w - 28, 20, 10, 0xFFC9B79C, 0)
        return DBPut(bmp, g)
    }
    if DB.most > 0 {
        bh := DB.h - 60, th := Max(30, bh * DB.h // (DB.h + DB.most)), ty := 50 + (bh - th) * DB.scroll // DB.most
        RLChamfer(g, DB.w - 14, 50, 6, bh, 1, 0xFF1B130B), RLChamfer(g, DB.w - 14, ty, 6, th, 1, RL.copper)
    }
    DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", 0, "int", 46, "int", DB.w - 18, "int", DB.h - 50, "int", 0)
    for i, t in DB.tiles {
        if (q := DBTile(i)).y > DB.h || q.y + q.h < 46
            continue
        p := DBTile(i), v := t.a.v, lives := YAV(v, "Life|Lives"), day := YAV(v, "Life|Day"), x := p.x, y := p.y, s := p.w
        col := YAColor(v) ? YAColor(v) : RL.copper, path := DBRound(x, y, s, s, 14), lw := DB.lean && DB.wgc.Has(t.h), cp := DB.lean ? DB.copy.Get(t.h, 0) : 0, live := DB.lean ? lw || cp : DB.thumbs.Has(t.h)
        DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 4)
        for k in [[7, 0x18], [5, 0x22], [3, 0x30]] {
            sh := DBRound(x - k[1] + 4, y - k[1] + 7, s + 2 * k[1] - 4, s + 2 * k[1] - 4, 14 + k[1]), br := 0
            DllCall("gdiplus\GdipCreateSolidFill", "uint", k[2] << 24, "ptr*", &br), DllCall("gdiplus\GdipFillPath", "ptr", g, "ptr", br, "ptr", sh)
            DllCall("gdiplus\GdipDeleteBrush", "ptr", br), DllCall("gdiplus\GdipDeletePath", "ptr", sh)
        }
        DllCall("gdiplus\GdipSetCompositingMode", "ptr", g, "int", 1)
        br := RLBrush((DB.lean ? lw : live) ? 0x00000000 : 0xFF120D08, &own1), DllCall("gdiplus\GdipFillPath", "ptr", g, "ptr", br, "ptr", path)
        own1 ? DllCall("gdiplus\GdipDeleteBrush", "ptr", br) : 0
        DllCall("gdiplus\GdipSetCompositingMode", "ptr", g, "int", 0)
        DllCall("gdiplus\GdipSetClipPath", "ptr", g, "ptr", path, "int", 1)
        if !lw && cp
            DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", cp, "int", x, "int", y, "int", s, "int", s)
        if !live
            RLText(g, "no picture of this window", x, y + 72, s, 24, 10, 0xFFC9B79C)
        fy := y + s * 45 // 100, p1 := Buffer(8), p2 := Buffer(8), lb := 0
        NumPut("float", x, "float", fy, p1), NumPut("float", x, "float", y + s, p2)
        DllCall("gdiplus\GdipCreateLineBrush", "ptr", p1, "ptr", p2, "uint", 0x00000000, "uint", 0xF2000000, "int", 0, "ptr*", &lb)
        DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", lb, "int", x, "int", fy, "int", s, "int", y + s - fy + 1)
        DllCall("gdiplus\GdipDeleteBrush", "ptr", lb)
        p1 := Buffer(8), p2 := Buffer(8), lb := 0
        NumPut("float", x, "float", y, p1), NumPut("float", x, "float", y + 40, p2)
        DllCall("gdiplus\GdipCreateLineBrush", "ptr", p1, "ptr", p2, "uint", 0x90000000, "uint", 0x00000000, "int", 0, "ptr*", &lb)
        DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", lb, "int", x, "int", y, "int", s, "int", 40), DllCall("gdiplus\GdipDeleteBrush", "ptr", lb)
        if t.h != fg && DB.danger.Has(t.h) && DB.danger[t.h] {
            br := RLBrush(0xE0B02A1E, &own2), DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", br, "int", x, "int", y + 40, "int", s, "int", 22)
            own2 ? DllCall("gdiplus\GdipDeleteBrush", "ptr", br) : 0
            RLText(g, "IN DANGER", x, y + 40, s, 22, 12, 0xFFFFE9D0)
        }
        DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", 0, "int", 46, "int", DB.w - 18, "int", DB.h - 50, "int", 0)
        if t.h = fg {
            glow := DBRound(x - 5, y - 5, s + 10, s + 10, 18), pen := 0
            DllCall("gdiplus\GdipCreatePen1", "uint", 0xC0FFF1C4, "float", 3, "int", 2, "ptr*", &pen)
            DllCall("gdiplus\GdipDrawPath", "ptr", g, "ptr", pen, "ptr", glow), DllCall("gdiplus\GdipDeletePen", "ptr", pen), DllCall("gdiplus\GdipDeletePath", "ptr", glow)
        }
        if DB.picked.Has(t.a.id)
            col := 0xFFFFD45E, DBCheck(g, x + 10, y + 10)
        pen := 0, DllCall("gdiplus\GdipCreatePen1", "uint", col, "float", DB.picked.Has(t.a.id) ? 6 : 3, "int", 2, "ptr*", &pen)
        DllCall("gdiplus\GdipDrawPath", "ptr", g, "ptr", pen, "ptr", path), DllCall("gdiplus\GdipDeletePen", "ptr", pen)
        inner := DBRound(x + 2, y + 2, s - 4, s - 4, 12), pen := 0
        DllCall("gdiplus\GdipCreatePen1", "uint", 0x38FFF1DC, "float", 1, "int", 2, "ptr*", &pen)
        DllCall("gdiplus\GdipDrawPath", "ptr", g, "ptr", pen, "ptr", inner), DllCall("gdiplus\GdipDeletePen", "ptr", pen), DllCall("gdiplus\GdipDeletePath", "ptr", inner)
        DllCall("gdiplus\GdipDeletePath", "ptr", path), DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 3)
        tx := x + 12, tw := s - 24, ty := y + s - 90, star := YAV(v, "Account|Star") = 1 ? "★ " : ""
        RLTextFit(g, star YAName(v), tx, ty, tw, 22, 14, 0xFFFFFFFF, 0), ty += 22
        game := YAV(v, "Account|Game")
        RLTextFit(g, (game != "" && game != YAName(v) ? game "  ·  " : "") YAAlias(v), tx, ty, tw, 18, 11, 0xFFE6D6C0, 0), ty += 20
        RLTextFit(g, YAKhei(v) ? "KHEI" : (lives = "1" ? "1 LIFE" : lives = "" ? "LIVES ?" : "LIVES " lives) "  ·  " (day = "" ? "DAY ?" : "DAY " day), tx, ty, tw, 20, 12, lives = "1" ? 0xFFFF5A48 : RL.gold, 0), ty += 22
        if t.h = fg
            RLText(g, "PLAYING", tx, ty, tw, 16, 10, 0xFF8FE07A, 0)
        else if (aw := AAWhat(t.a.id)) != ""
            RLTextFit(g, aw, tx, ty, tw, 16, 10, 0xFFB9D8FF, 0, 8)
        for b in DBTileBtns(i, t)
            DBSmallBtn(g, b, DB.hz = b.z)
    }
    DllCall("gdiplus\GdipResetClip", "ptr", g)
    DBPut(bmp, g)
    if DB.lean {
        s := DB.lwin.Hwnd "|0,46," (DB.w - 18) "," (DB.h - 50)
        for i, t in DB.tiles
            p := DBTile(i), s .= "|" t.h "," p.x "," p.y "," p.w
        DBLiveSend(s)
    }
}
DBLiveSend(s) {
    if !ANRun.hwnd || s = DB.lsent && ANRun.hwnd = DB.lto
        return
    b := Buffer(StrPut(s, "UTF-16")), StrPut(s, b, "UTF-16")
    cds := Buffer(3 * A_PtrSize, 0), NumPut("ptr", 0x4C56, "ptr", b.Size, "ptr", b.Ptr, cds), r := 0
    if DllCall("SendMessageTimeoutW", "ptr", ANRun.hwnd, "uint", 0x4A, "ptr", A_ScriptHwnd, "ptr", cds, "uint", 2, "uint", 200, "ptr*", &r, "ptr")
        DB.lsent := s, DB.lto := ANRun.hwnd
}
DBLiveSaid(wParam, lParam, *) {
    if lParam
        DB.wgc[wParam] := 1
    else if DB.wgc.Has(wParam)
        DB.wgc.Delete(wParam)
    DB.wn += 1
    SetTimer(DBLiveLater, -20)
    return 0
}
DBLiveLater() => DBShown() && DB.lean ? DBDraw() : 0
if !(A_Args.Length && A_Args[1] = "--preview")
    OnMessage(0x80E2, RLTP(DBLiveSaid))
DBTileBtns(i, t) {
    p := DBTile(i), out := [], x := p.x + p.w - 8, y := p.y + 8
    mn := DBMenuWait.Has(t.h) ? "WAIT…" : DBIng(t.h) ? "MENU" : "PLAY"
    for b in AAFarming(t.a.id) ? [["gains", "GAINS"], ["afk", "AFK ▾"], ["menu", mn]] : [["afk", "AFK ▾"], ["menu", mn]] {
        w := b[1] = "menu" ? 52 : 50, x -= w
        out.Push({z: b[1] ":" t.h, t: b[2], x: x, y: y, w: w, h: 22, on: b[1] = "afk" && AAOn(t.a.id)}), x -= 4
    }
    return out
}
DBSmallBtn(g, b, hover) {
    a := hover ? 0xFF : 0xA0
    RLChamfer(g, b.x, b.y, b.w, b.h, 2, a << 24 | 0x1B130B), RLChamfer(g, b.x + 1, b.y + 1, b.w - 2, b.h - 2, 1, a << 24 | (b.on ? 0x4E8A3A : hover ? 0xFFE9BE : 0xE6AB71))
    RLChamfer(g, b.x + 2, b.y + 2, b.w - 4, b.h - 4, 1, a << 24 | (b.on ? 0x2F5A24 : hover ? 0xF4C98E : 0x3A2A1A))
    RLTextFit(g, b.t, b.x + 2, b.y, b.w - 4, b.h, 10, hover && !b.on ? RL.ink : a << 24 | 0xFFF1DC, 1, 7)
}
DBPut(bmp, g) {
    if RLTPreviewFile != ""
        return RLTShow(bmp, g, "")
    if DB.lean
        return RLTShow(bmp, g, DB.lpic)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    RL.big.Has(g) && RL.big.Delete(g)
    RLTOverlayDraw(DB.ov, bmp, DB.x, DB.y, DB.k = 1 ? 1 : DB.k / 2)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}
DBRound(x, y, w, h, r) {
    path := 0, d := r * 2
    DllCall("gdiplus\GdipCreatePath", "int", 0, "ptr*", &path)
    DllCall("gdiplus\GdipAddPathArcI", "ptr", path, "int", x, "int", y, "int", d, "int", d, "float", 180, "float", 90)
    DllCall("gdiplus\GdipAddPathArcI", "ptr", path, "int", x + w - d, "int", y, "int", d, "int", d, "float", 270, "float", 90)
    DllCall("gdiplus\GdipAddPathArcI", "ptr", path, "int", x + w - d, "int", y + h - d, "int", d, "int", d, "float", 0, "float", 90)
    DllCall("gdiplus\GdipAddPathArcI", "ptr", path, "int", x, "int", y + h - d, "int", d, "int", d, "float", 90, "float", 90)
    DllCall("gdiplus\GdipClosePathFigure", "ptr", path)
    return path
}
DBRightClick(wParam, lParam, msg, hwnd) {
    if !DBShown() || hwnd != DB.gui.Hwnd && hwnd != DB.pic.Hwnd && hwnd != DB.lpic.Hwnd
        return
    PSMouse &mx, &my
    x := mx - DB.x, y := my - DB.y
    for i, t in DB.tiles {
        p := DBTile(i)
        if y >= 46 && x >= p.x && x < p.x + p.w && y >= p.y && y < p.y + p.h {
            h := t.h
            SetTimer(RLTP(() => (DB.picked := Map(), DBGo(h, DB.mon, true), (DB.hold || DBGetHold()) ? DBClose() : 0)), -1)
            return 0
        }
    }
}
OnMessage(0x204, RLTP(PSMsg(DBRightClick)))
DBClick(*) {
    PSMouse &mx, &my
    WinGetPos &wx, &wy, , , DB.gui
    x := mx - wx, y := my - wy
    for b in DBButtons()
        if y >= 10 && y < 38 && x >= b[3] && x < b[3] + b[4] {
            if b[1] = "close"
                return DBClose()
            DBAll(b[1], DB.tiles, wx + b[3], wy + 40), DB.sig := ""
            return DBDraw()
        }
    for i, t in DB.tiles
        for b in DBTileBtns(i, t)
            if y >= 46 && x >= b.x && x < b.x + b.w && y >= b.y && y < b.y + b.h
                return DBTileDo(StrSplit(b.z, ":")[1], t, wx + b.x, wy + b.y + b.h)
    for i, t in DB.tiles {
        p := DBTile(i)
        if y >= 46 && x >= p.x && x < p.x + p.w && y >= p.y && y < p.y + p.h {
            if GetKeyState("Ctrl", "P") {
                DBPick(t.a.id), DB.sig := ""
                return DBDraw()
            }
            DB.picked := Map()
            DBGo(t.h, DB.mon)
            if DB.hold || DBGetHold()
                DBClose()
            return
        }
    }
}

DBTileDo(what, t, sx, sy) {
    switch what {
        case "menu": AAPress([{id: t.a.id, h: t.h}], DBIng(t.h) ? "menu" : "play")
        case "afk": AAPick(t.a.id, sx, sy)
        case "gains": AAGains(t.a.id, sx, sy)
    }
    DB.sig := "", DBDraw()
}
DBHover(wParam, lParam, msg, hwnd) {
    if !DBShown() || hwnd != DB.gui.Hwnd && hwnd != DB.pic.Hwnd && hwnd != DB.lpic.Hwnd
        return
    PSMouse &mx, &my
    x := mx - DB.x, y := my - DB.y, hz := ""
    for b in DBButtons()
        if y >= 10 && y < 38 && x >= b[3] && x < b[3] + b[4]
            hz := "top:" b[1]
    for i, t in DB.tiles
        for b in DBTileBtns(i, t)
            if x >= b.x && x < b.x + b.w && y >= b.y && y < b.y + b.h
                hz := b.z
    if hz != DB.hz
        DB.hz := hz, DB.sig := "", DBDraw()
}
OnMessage(0x200, RLTP(PSMsg(DBHover)))
global DBMenuWait := Map()
DBMenuWaitTick() {
    for h, w in DBMenuWait.Clone() {
        if !WinExist("ahk_id " h) || !DBIng(h) || A_TickCount - w.at > 600000 {
            DBMenuWait.Delete(h), RLTMenuOpen() ? RLTRenderMenu() : 0
            continue
        }
        if DB.danger.Get(h, 0)
            w.off := 0
        else if !w.off
            w.off := A_TickCount
        else if A_TickCount - w.off >= 150 && !AA.busy {
            DBMenuWait.Delete(h), AAPress([{id: w.id, h: h}], "menu"), RLTMenuOpen() ? RLTRenderMenu() : 0
        }
    }
    if !DBMenuWait.Count
        SetTimer(RLTP(DBMenuWaitTick), 0)
}
DBIng(h) => DB.ing.Get(h, true)
DBIngLook(list) {
    for t in list
        if (v := AAMenuSeen(t.h)) != ""
            DB.ing[t.h] := v
}
DBTick() {
    tiles := DBList(), same := tiles.Length = DB.tiles.Length
    DBIngLook(tiles)
    if same
        for i, t in tiles
            same := same && t.h = DB.tiles[i].h
    DB.tiles := tiles
    if !same
        DBSize()
    DBThumbs(), DBDraw()
}

DBMine(hwnd) {
    if hwnd = WinActive("ahk_group Roblox")
        return true
    for h in WinGetList("ahk_exe RobloxPlayerBeta.exe")
        try if WinGetMinMax(h) != -1
            return h = hwnd || IsObject(a := YACur()) && RMWindow(a.v) = hwnd
    return IsObject(a := YACur()) && RMWindow(a.v) = hwnd
}
global DBOffAt := Map()
DBDanger(w, hwnd, *) {
    was := DB.danger.Get(hwnd, 0), DB.danger[hwnd] := w
    if !w && was
        DBOffAt[hwnd] := A_TickCount
    if w && !was && (!DB.warnAt.Has(hwnd) || DBOffAt.Has(hwnd) && DBOffAt[hwnd] > DB.warnAt[hwnd] && A_TickCount - DBOffAt[hwnd] > 2000)
        SetTimer(DBWarnLater.Bind(hwnd, A_TickCount), -1500)
    else if w && !was && DB.warnAt.Has(hwnd)
        DB.warnAt[hwnd] := A_TickCount
    if DBShown()
        SetTimer DBDraw, -30
    return 0
}
DBWarnLater(hwnd, since) {
    if !DB.danger.Get(hwnd, 0) || DBOffAt.Get(hwnd, 0) > since || !DBOn() || !DBWarn() || DBMine(hwnd)
        return
    name := ""
    for a in YAAll()
        if RMWindow(a.v) = hwnd
            name := YAName(a.v)
    if name != ""
        DB.warnAt[hwnd] := A_TickCount, DBNote(name " is IN DANGER"), DBSound()
}
DBNote(text) {
    if IsObject(DB.note)
        try DB.note.Destroy()
    DB.note := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x20 +E0x08000000", "RLTools note")
    DB.note.BackColor := "2A1F14", DB.note.MarginX := 0, DB.note.MarginY := 0
    pic := DB.note.AddPicture("x0 y0 w340 h44 +0xE")
    PSOn(DB.note, pic), k := PSAt(A_ScreenWidth // 2, 60), PSSet(DB.note.Hwnd, k)
    bmp := RLTCanvas(340, 44, &g, , pic)
    RLFrame(g, 0, 0, 340, 44, false), RLTextFit(g, text, 10, 8, 320, 28, 14, RL.gold, 1, 9)
    RLTShow(bmp, g, pic)
    DB.note.Show("NoActivate x" (A_ScreenWidth - Round(340 * k)) // 2 " y60 w340 h44")
    WinSetAlwaysOnTop true, DB.note
    n := DB.note
    SetTimer () => (DB.note == n ? (PS.win.Delete(n.Hwnd), n.Destroy(), DB.note := "") : 0), -4000
}
DBSound() {
    f := A_Temp "\RLTools\soft.wav"
    if !FileExist(f) {
        DirCreate A_Temp "\RLTools"
        rate := 22050, n := 5000, data := Buffer(n * 2, 0)
        loop n {
            i := A_Index - 1, hz := i < n // 2 ? 784 : 659
            NumPut("short", Round(Sin(6.2831853 * hz * i / rate) * Sin(3.14159265 * Mod(i, n // 2) / (n // 2)) * 5200), data, i * 2)
        }
        h := Buffer(44, 0)
        StrPut("RIFF", h, 4, "CP0"), NumPut("uint", 36 + n * 2, h, 4), StrPut("WAVEfmt ", h.Ptr + 8, 8, "CP0")
        NumPut("uint", 16, h, 16), NumPut("ushort", 1, h, 20), NumPut("ushort", 1, h, 22), NumPut("uint", rate, h, 24)
        NumPut("uint", rate * 2, h, 28), NumPut("ushort", 2, h, 32), NumPut("ushort", 16, h, 34), StrPut("data", h.Ptr + 36, 4, "CP0"), NumPut("uint", n * 2, h, 40)
        fo := FileOpen(f, "w"), fo.RawWrite(h), fo.RawWrite(data), fo.Close()
    }
    try SoundPlay f
}
OnMessage(0x80A8, RLTP(DBDanger))
RLTRun("Accounts dashboard", DBTick, 1000, DBShown)
RLTRun("Accounts dashboard: IN DANGER's place", DLCombatAt, 5000, DBOn)

DBSub() => "Your open accounts as tiles, over the game."
DBBtn(g, z, t, x, y, w, h := 28, kind := "normal") {
    RLTZones["db:" z] := [x, y, w, h]
    RLBox(g, x, y, w, h, RLTHz = "db:" z ? "hover" : kind), RLTextFit(g, t, x + 3, y, w - 6, h, 12, kind = "selected" ? RL.green : RL.ink, 1, 8)
}
DBDrawHead(g) => DBBtn(g, "open", "OPEN DASHBOARD", RLTWinW - 16 - 150, 56, 150)
DBRender(g, y) {
    sw := 220, sx := RLTW - 16 - sw, tx := 16, tw := sx - 16 - tx, gap := 10, s := (tw - 2 * gap) // 3, y0 := y
    DB.page := []
    tiles := DBList(), all := DBPicked(tiles)
    if tiles.Length > 1 {
        if all.Length > 1 {
            RLTextFit(g, all.Length " PICKED", tx, y, 78, 32, 13, RL.gold, 0, 9), bw := (tw - 78 - 90 - 12) // 3, bx := tx + 78
            for b in [["menu", "MENU", bw], ["play", "PLAY", bw], ["afk", "AFK / GACHA ▾", bw], ["none", "NONE", 90]]
                DBBtn(g, "all:" b[1], b[2], bx, y, b[3], 32), bx += b[3] + 4
        } else
            RLTextFit(g, DBPickHint(all.Length), tx, y, tw, 32, 12, 0xFFC9B79C, 0, 9)
        y += 40
    }
    if !tiles.Length {
        RLTextFit(g, "None of your accounts is open in Roblox.", tx, y, tw, 24, 13, RL.gold, 0)
        OBWrapText(g, "Account Manager tells RLTools which window is whose (ACCOUNTS > CONNECT IT).", tx, y + 26, tw, 40, 11, 0xFFC9B79C)
        ty := y + 70
    } else {
        for i, t in tiles {
            x := tx + Mod(i - 1, 3) * (s + gap), yy := y + (i - 1) // 3 * (s + 92), v := t.a.v
            col := YAColor(v) ? YAColor(v) : RL.copper, lives := YAV(v, "Life|Lives"), day := YAV(v, "Life|Day")
            RLChamfer(g, x + 3, yy + 5, s, s, 4, 0x50000000)
            pk := DB.picked.Has(t.a.id), RLTZones["db:pic:" t.a.id] := [x, yy, s, s]
            pk ? RLChamfer(g, x - 5, yy - 5, s + 10, s + 10, 5, 0xFFFFD45E) : 0
            RLChamfer(g, x - 2, yy - 2, s + 4, s + 4, 4, col), RLChamfer(g, x, yy, s, s, 3, 0xFF120D08)
            if RLCut(g, yy, s) || !DBPagePic(g, t.h, x, yy, s)
                RLText(g, "no picture", x, yy + s // 2 - 10, s, 20, 10, 0xFFC9B79C)
            pk ? DBCheck(g, x + 6, yy + 6) : 0
            if DB.danger.Has(t.h) && DB.danger[t.h]
                RLChamfer(g, x, yy + s - 4, s, 4, 0, 0xFFB02A1E)
            star := YAV(v, "Account|Star") = 1 ? "★ " : ""
            RLTextFit(g, star YAName(v), x, yy + s + 6, s, 18, 12, RL.gold, 0, 8)
            RLTextFit(g, YAKhei(v) ? "KHEI" : (lives = "1" ? "1 LIFE" : lives = "" ? "LIVES ?" : "LIVES " lives) "  ·  " (day = "" ? "DAY ?" : "DAY " day), x, yy + s + 24, s, 16, 10, lives = "1" ? 0xFFFF5A48 : 0xFFD9C7A8, 0, 8)
            aw := AAWhat(t.a.id)
            RLTextFit(g, aw != "" ? aw : DB.danger.Has(t.h) && DB.danger[t.h] ? "IN DANGER" : "", x, yy + s + 40, s, 14, 9, aw != "" ? 0xFFB9D8FF : 0xFFFF5A48, 0, 7)
            bw := (s - 8) // 3
            DBBtn(g, "go:" t.h, "GO", x, yy + s + 58, bw, 24), DBBtn(g, "menu:" t.h, DBMenuWait.Has(t.h) ? "IN COMBAT…" : DBIng(t.h) ? "MENU" : "PLAY", x + bw + 4, yy + s + 58, bw, 24)
            DBBtn(g, "afk:" t.a.id, "AFK ▾", x + 2 * bw + 8, yy + s + 58, bw, 24, AAOn(t.a.id) ? "selected" : "normal")
        }
        ty := y + Ceil(tiles.Length / 3) * (s + 92)
    }

    y := y0, x := sx
    RLChamfer(g, x - 10, y - 4, 1, Max(ty, y0 + 520) - y0, 0, 0x50E6AB71)
    Opt(label, z, on, note) {
        RLTextFit(g, label, x, y, sw - 70, 24, 11, RL.gold, 0, 8)
        DBBtn(g, z, on ? "ON" : "OFF", x + sw - 64, y, 64, 24, on ? "selected" : "normal")
        OBWrapText(g, note, x, y + 26, sw, 44, 9, 0xFFB8A488), y += 72
    }
    Opt("WATCH OTHER WINDOWS", "watch", DBOn(), "Lives, day and IN DANGER of your other Roblox windows. Needs Account Manager and Menu Macro's IN DANGER.")
    Opt("COMBAT WARNINGS", "warn", DBWarn(), "A soft sound and a note when another account is IN DANGER (not the window you're in).")

    Opt("LEANING DASHBOARD", "lean", DBLean(), "It leans like the other panels (SETTINGS > INTERFACE: ANIMATED), its pictures live. Windows 10 puts a yellow border round the windows while it's open.")
    Opt("LIVE IN A FIGHT", "live", DBLive(), "Another window in a fight: its picture here moves live, and the Death Log clips it like your own. More work for the PC.")
    Opt("CLOSE WHEN TIME'S UP", "timeup", AATimeUp(), "Windows' screen time runs out: Roblox windows with Anti AFK on are closed (nobody could keep them safe).")
    Opt("ANTI AFK WAITS WHILE YOU FIGHT", "fightafk", AAFightWait(), "On: while the Roblox window you're in is in a fight, no Anti AFK or gacha farm switches to another window until it's over. Needs Menu Macro's SET UP.")
    Opt("ANTI AFK STAYS ON WHEN CLOSED", "keepafk", AAKeepClosed(), "Off: an account's Roblox closed for a minute turns its Anti AFK and gacha farm off. On: they wait for it to open again.")
    Opt("OUTSIDE ROBLOX", "any", IniRead(RLTINI, "Accounts", "DashboardAnywhere", 1) = 1, "Its hotkey works in any window, not only in Roblox.")
    RLTextFit(g, "HOTKEY", x, y, 90, 24, 11, RL.gold, 0, 8)
    key := RLTBound.Has("Dashboard") ? RLTBound["Dashboard"].key : ""
    RLTZones["hk:Dashboard"] := [x + 96, y, sw - 96, 24]
    RLBox(g, x + 96, y, sw - 96, 24, RLTCapturing = "Dashboard" ? "selected" : RLTHz = "hk:Dashboard" ? "hover" : "input")
    RLTextFit(g, RLTCapturing = "Dashboard" ? "PRESS A KEY" : key = "" ? "NONE" : StrUpper(key), x + 98, y, sw - 100, 24, 11, RL.ink, 1, 8), y += 30
    hd := DBGetHold(), hw := (sw - 4) // 2
    DBBtn(g, "toggle", "TOGGLE", x, y, hw, 24, hd ? "normal" : "selected"), DBBtn(g, "hold", "HOLD", x + hw + 4, y, hw, 24, hd ? "selected" : "normal")
    OBWrapText(g, "TOGGLE: a press opens it, another closes it. HOLD: open while you hold the key.", x, y + 26, sw, 44, 9, 0xFFB8A488), y += 72
    OBWrapText(g, "GO (or its picture) goes to that window. MENU / PLAY and AFK ▾ go into it for a moment and straight back; W A S D and G you hold are kept.", x, y, sw, 60, 9, 0xFFB8A488), y += 60
    return Max(ty, y) + 8
}
DBPagePic(g, h, x, y, s) {
    if !IsObject(gr := DBGrabMid(h))
        return false
    DBPicDraw(g, gr, x, y, s)
    return true
}
DBGrabMid(h) {
    try WinGetClientPos &cx, &cy, &cw, &ch, "ahk_id " h
    catch
        return ""
    if cw < 50 || ch < 50 || WinGetMinMax("ahk_id " h) = -1
        return ""
    q := Min(cw, ch), gr := ""
    try gr := RLTGrabWindow("ahk_id " h, cx + (cw - q) // 2, cy + (ch - q) // 2, q, q)
    if !IsObject(gr) || !gr.w
        return ""
    nz := 0
    loop 40
        nz += NumGet(gr.buf, (Random(0, gr.w * gr.h - 1)) * 4, "uint") & 0xFFFFFF ? 1 : 0
    return nz ? gr : ""
}
DBPicDraw(g, gr, x, y, s) {
    bmp := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", gr.w, "int", gr.h, "int", gr.w * 4, "int", 0x22009, "ptr", gr.buf, "ptr*", &bmp)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 7)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", bmp, "int", x, "int", y, "int", s, "int", s)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}
DBCopyTick() {
    if !DBShown() || !DB.lean
        return SetTimer(DBCopyTick, 0)
    if !(n := DB.tiles.Length) || A_TickCount < DB.copyAt
        return
    t0 := A_TickCount
    loop n
        if !DB.wgc.Has((t := DB.tiles[DB.ci := Mod(DB.ci, n) + 1]).h)
            break
    if DB.wgc.Has(t.h)
        return
    if !IsObject(gr := DBGrabMid(t.h))
        return
    small := 0, g := 0, z := DBTile(1).w * 2
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", z, "int", z, "int", 0, "int", 0x22009, "ptr", 0, "ptr*", &small)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", small, "ptr*", &g)
    DBPicDraw(g, gr, 0, 0, z), DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    if DB.copy.Has(t.h)
        DllCall("gdiplus\GdipDisposeImage", "ptr", DB.copy[t.h])
    DB.copy[t.h] := small, DB.cn += 1
    DBDraw()
    DB.copyAt := A_TickCount + Max(400, 3 * (A_TickCount - t0))
}
DBCopiesGone() {
    for h, b in DB.copy
        DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    DB.copy := Map()
}
DBPageSync() {
    static props := Buffer(48, 0)
    show := false
    want := Map()
    if show
        for p in DB.page
            want[p.h] := p
    for h, id in DB.pthumbs.Clone()
        if !want.Has(h)
            DllCall("dwmapi\DwmUnregisterThumbnail", "ptr", id), DB.pthumbs.Delete(h)
    for h, p in want {
        if !DB.pthumbs.Has(h) {
            id := 0
            if DllCall("dwmapi\DwmRegisterThumbnail", "ptr", RLTMenu.Hwnd, "ptr", h, "ptr*", &id) || !id
                continue
            DB.pthumbs[h] := id
        }
        try WinGetClientPos , , &cw, &ch, h
        catch
            continue
        q := Min(cw, ch), sx := (cw - q) // 2, sy := (ch - q) // 2, top := p.y, bot := p.y + p.s
        y1 := Max(top, RLTTop), y2 := Min(bot, RLTH - 6)
        if y2 <= y1 {
            NumPut("uint", 0x08, props, 0), NumPut("int", 0, props, 40)
            DllCall("dwmapi\DwmUpdateThumbnailProperties", "ptr", DB.pthumbs[h], "ptr", props)
            continue
        }
        f1 := (y1 - top) / p.s, f2 := (y2 - top) / p.s
        NumPut("uint", 0x1F, props, 0)
        NumPut("int", p.x, "int", y1, "int", p.x + p.s, "int", y2, props, 4)
        NumPut("int", sx, "int", sy + Round(q * f1), "int", sx + q, "int", sy + Round(q * f2), props, 20)
        NumPut("uchar", 255, props, 36), NumPut("int", WinGetMinMax(h) != -1, props, 40), NumPut("int", 1, props, 44)
        DllCall("dwmapi\DwmUpdateThumbnailProperties", "ptr", DB.pthumbs[h], "ptr", props)
    }
}
RLTRun("Accounts dashboard page", () => (RLTMenuOpen() && RLTView() = "DASH" ? (DBIngLook(DBList()), RLTRenderMenu()) : 0, DBPageSync()), 1000, () => RLTMenuOpen() && RLTView() = "DASH" || DB.pthumbs.Count, true)
DBFightOn() {
    if !DBLive() || !RLTMenuOpen() || RLTView() != "DASH"
        return false
    for h, on in DB.danger
        if on && !DBMine(h) && WinExist("ahk_id " h)
            return true
    return false
}
RLTRun("Accounts dashboard page, a fight", () => RLTRenderMenu(), 125, DBFightOn)
DBZone(z) {
    p := StrSplit(z, ":")
    if p.Length = 2 {
        PSMouse &mx, &my
        switch p[1] {
            case "go": DBGo(Integer(p[2]), DBMonitor(), true)
            case "menu", "pic":
                for t in DBList()
                    if p[1] = "menu" && t.h = p[2] {
                        if DBMenuWait.Has(t.h)
                            DBMenuWait.Delete(t.h)
                        else if DBIng(t.h) && DB.danger.Get(t.h, 0)
                            DBMenuWait[t.h] := {id: t.a.id, at: A_TickCount, off: 0}, SetTimer(RLTP(DBMenuWaitTick), 100), DBNote("In combat: MENU as soon as it's out of danger")
                        else
                            AAPress([{id: t.a.id, h: t.h}], DBIng(t.h) ? "menu" : "play")
                    }
                    else if p[1] = "pic" && t.a.id = p[2] {
                        if GetKeyState("Ctrl", "P")
                            DBPick(t.a.id)
                        else {
                            DB.picked := Map()
                            DBGo(t.h, DBMonitor())
                        }
                    }
            case "afk": AAPick(p[2], mx - 40, my + 14)
            case "all":
                if p[2] = "none"
                    DB.picked := Map()
                else
                    DBAll(p[2], DBList(), mx - 40, my + 14)
        }
        return RLTRenderMenu()
    }
    switch z {
        case "open": return (RLTToggleMenu(), DBOpen())
        case "watch": DBSetOn(!DBOn())
        case "warn": IniWrite(DBWarn() ? 0 : 1, RLTINI, "Accounts", "DashboardWarn")
        case "live": IniWrite(DBLive() ? 0 : 1, RLTINI, "Accounts", "LiveFight"), DLOthersSync(), DLTell(), RLTHud.othOn := -1
        case "timeup": AASet("TimeUp", AATimeUp() ? "" : 1)
        case "fightafk": AASet("FightWait", AAFightWait() ? 0 : 1)
        case "keepafk": AASet("KeepClosed", AAKeepClosed() ? "" : 1)
        case "lean": IniWrite(DBLean() ? 0 : 1, RLTINI, "Accounts", "DashboardLean"), DBShown() ? DBOpen() : 0
        case "toggle": DBSetHold(0)
        case "hold": DBSetHold(1)

        case "any": IniWrite(IniRead(RLTINI, "Accounts", "DashboardAnywhere", 1) = 1 ? 0 : 1, RLTINI, "Accounts", "DashboardAnywhere")
    }
    RLTRenderMenu()
}
DBPicMove(id) {
    for t in DBList()
        if t.a.id = id
            return (DB.picked := Map(), DBGo(t.h, DBMonitor(), true))
}
