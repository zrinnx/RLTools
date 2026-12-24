#Include %A_LineFile%\..\TiltLogic.ahk

global ANOn := IniRead(RLTINI, "RLTools", "Animated", 0) = 1 && !(A_Args.Length && A_Args[1] = "--preview")
global ANAmt := Max(0, Min(3, Integer(IniRead(RLTINI, "RLTools", "AnimatedTilt", 2))))
global ANRun := {hwnd: 0, started: 0, tries: 0}, ANMaps := Map(), ANGhosts := Map()
RL.bevel := ANOn
if !(A_Args.Length && A_Args[1] = "--preview")
    OnMessage(0x8076, RLTP(ANSaid)), OnExit((*) => (ANStop(), 0))

ANGet() => ANOn
ANSet(on) {
    global ANOn := on ? true : false
    IniWrite ANOn ? 1 : 0, RLTINI, "RLTools", "Animated"
    RL.bevel := ANOn, ANRun.tries := 0
    if !ANOn
        ANStop()
    ANRedraw()
}
ANGetAmt() => ANAmt
ANSetAmt(n) {
    global ANAmt := Mod(n, TLAmts.Length)
    IniWrite ANAmt, RLTINI, "RLTools", "AnimatedTilt"
    if ANRun.hwnd
        DllCall("PostMessage", "ptr", ANRun.hwnd, "uint", 0x8077, "ptr", ANAmt, "ptr", 0)
}
ANPanels() {
    static done := 0
    if !IsObject(done) {
        m := Map()
        for p in [[RLTMenu, RLTMenuPic], [BOPanel, BOPanelPic], [BOTkPanel, BOTkPic], [HEWin, HEPic], [TRPanel, TRPic], [KCPanel, KCPic], [ECWin, ECPic]
                , [G, bg], [MOPanel, MOPanelPic], [ABPkWin, ABPkPic], [JNWin, JNPic], [QJWin, QJPic], [RLTDrop, RLTDropPic], [BOAddMenu, BOAddMenuPic], [ACPanel, ACPic], [STPanel, STPic], [IHPanel, IHPic], [GRWin, GRPic], [SDWin, SDPic], [HLWin, HLPic], [HPWin, HPPic], [CMEWin, CMEPic], [EDWin, EDPic], [CMPanel, CMPPic], [CZWin, CZPic]]
            m[p[2].Hwnd] := p[1].Hwnd
        for pl in RLTPlugins()
            if pl.HasProp("panels")
                for p in pl.panels
                    m[p[2].Hwnd] := p[1].Hwnd
        done := m
    }
    if IsSet(DB) && IsObject(DB.lpic) && !done.Has(DB.lpic.Hwnd)
        done[DB.lpic.Hwnd] := DB.lwin.Hwnd
    return done
}
ANRedraw() {
    if RLTMenuOpen()
        RLTRenderMenu()
    for f in [[KCPanel, KCRender], [ECWin, ECRender], [BOPanel, BORenderPanel], [TRPanel, TRRender], [ACPanel, ACRender], [STPanel, STRender], [MOPanel, MORenderPanel], [CZWin, CZRender], [G, Render]]
        if DllCall("IsWindowVisible", "ptr", f[1].Hwnd)
            f[2].Call()
    for pl in RLTPlugins()
        if pl.HasProp("panels")
            for p in pl.panels
                if DllCall("IsWindowVisible", "ptr", p[1].Hwnd)
                    p[3].Call()
    if DllCall("IsWindowVisible", "ptr", EDWin.Hwnd)
        EDPlace()
    CMPRender(true)
}
global ANEdges := Map()
ANEdge(win, side, w, a, tab, body, dx, dy, shut) {
    if !ANOn
        return
    ANEdges[win.Hwnd] := [TLPack(TLPins(side, w, a), dx, dy, shut ? 1 : 0), TLPack(tab*), TLPack(body*)]
    ANEdgeSay(win.Hwnd)
}
ANEdgeSay(hwnd, again := false) {
    static said := Map()
    if !ANRun.hwnd || !ANEdges.Has(hwnd)
        return
    for i, v in ANEdges[hwnd]
        if again || !said.Has(k := hwnd " " i) || said[k] != v
            said[hwnd " " i] := v, DllCall("PostMessage", "ptr", ANRun.hwnd, "uint", 0x8078 + i, "ptr", hwnd, "ptr", v)
}
ANShape(win, tab, body) {
    k := PSk(win.Hwnd)
    if k != 1 {
        tab := tab.Clone(), body := body.Clone()
        loop 4
            tab[A_Index] := Round(tab[A_Index] * k), body[A_Index] := Round(body[A_Index] * k)
    }
    ANEdges[win.Hwnd] := [TLPack(0, 0, 0, 0), TLPack(tab*), TLPack(body*)]
    if ANOn
        ANEdgeSay(win.Hwnd)
}
global ANFlats := Map()
ANFlat(win, w, h) {
    k := PSk(win.Hwnd), w := Round(w * k), h := Round(h * k)
    ANFlats[win.Hwnd] := w | h << 16
    if !ANOn
        return
    if ANRun.hwnd
        DllCall("PostMessage", "ptr", ANRun.hwnd, "uint", 0x807D, "ptr", win.Hwnd, "ptr", w | h << 16)
    else
        ANStart()
}
ANField(edit, draw) {
    edit.OnEvent("Change", (*) => ANOn ? SetTimer(draw, -20) : 0)
    edit.OnEvent("Focus", (*) => ANOn ? SetTimer(Watch, 60) : 0)
    Watch() {
        static was := ""
        now := edit.Focused ? ANFieldSel(edit, &s, &e) : ""
        if now != was
            was := now, draw()
        if now = ""
            SetTimer(Watch, 0)
    }
}
ANFieldSel(edit, &s, &e) {
    s := 0, e := 0, at := 0, DllCall("SendMessageW", "ptr", edit.Hwnd, "uint", 0xB0, "uint*", &s, "uint*", &e), DllCall("GetCaretPos", "int64*", &at)
    return "|" s "|" e "|" at
}
ANFieldDraw(g, pic, edit, size) {
    if !ANBig(pic) || !edit.Visible
        return
    edit.GetPos(&x, &y, &w, &h), k := PSPic(pic), t := edit.Value, n := StrLen(t), al := DllCall("GetWindowLongW", "ptr", edit.Hwnd, "int", -16, "int") & 3
    px(i) => (DllCall("SendMessageW", "ptr", edit.Hwnd, "uint", 0xD6, "ptr", i, "ptr", 0, "int") << 48 >> 48) / k
    if k != 1
        x := Round(x / k), y := Round(y / k), w := Round(w / k), h := Round(h / k)
    if edit.Focused {
        ANFieldSel(edit, &s, &e)
        if e > s && n {
            a := Max(0, px(s)), b := Min(w, e < n ? px(e) : px(0) + RLTextWidth(g, t, size))
            RLChamfer(g, x + a, y + 1, Max(2, b - a), h - 2, 0, 0x90C98A4A)
        } else
            at := 0, DllCall("GetCaretPos", "int64*", &at), RLChamfer(g, x + Max(0, Min(w - 2, Round((at << 32 >> 32) / k))), y + 2, 1, h - 4, 0, RL.ink)
    }
    RLText(g, t, x - (al = 0 ? 2 : al = 1 ? 2 : 4), y - 1, w + 4, h + 2, size, RL.ink, al)
}
ANFade(&bmp, &g, pic, pct, w, h) {
    b := RLTCanvas(w, h, &g2, 0, pic), m := Buffer(100, 0), at := 0
    for i in [0, 6, 12, 24]
        NumPut("float", 1, m, i * 4)
    NumPut("float", pct / 100, m, 72)
    DllCall("gdiplus\GdipCreateImageAttributes", "ptr*", &at)
    DllCall("gdiplus\GdipSetImageAttributesColorMatrix", "ptr", at, "int", 0, "int", 1, "ptr", m, "ptr", 0, "int", 0)
    DllCall("gdiplus\GdipDrawImageRectRectI", "ptr", g2, "ptr", bmp, "int", 0, "int", 0, "int", w, "int", h, "int", 0, "int", 0, "int", w * 2, "int", h * 2, "int", 2, "ptr", at, "ptr", 0, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImageAttributes", "ptr", at)
    RL.big.Has(g) && RL.big.Delete(g)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp), bmp := b, g := g2
}

ANStart() {
    if ANRun.hwnd || A_TickCount - ANRun.started < 5000 && ANRun.started || ANRun.tries >= 3
        return
    ANRun.started := A_TickCount, ANRun.tries += 1
    try Run '"' RLTAhk("Animation") '" "' A_LineFile '\..\PanelFxRun.ahk" ' A_ScriptHwnd ' ' ANAmt
}
ANStop() {
    if ANRun.hwnd
        DllCall("PostMessage", "ptr", ANRun.hwnd, "uint", 0x8073, "ptr", 0, "ptr", 0)
    ANGone()
    for hwnd, s in ANMaps
        DllCall("UnmapViewOfFile", "ptr", s.view), DllCall("CloseHandle", "ptr", s.map)
    ANMaps.Clear()
}
ANGone() {
    ANRun.hwnd := 0
    if A_TickCount - ANRun.started > 60000
        ANRun.tries := 0
    for hwnd in ANGhosts.Clone()
        ANPlain(hwnd)
    ANGhosts.Clear()
    SetTimer RLTP(ANWatch), 0
}
ANLeaveOut(on) {
    r := 0
    if ANRun.hwnd
        DllCall("SendMessageTimeoutW", "ptr", ANRun.hwnd, "uint", 0x807C, "ptr", on ? 1 : 0, "ptr", 0, "uint", 2, "uint", 300, "ptr*", &r, "ptr")
}
ANWatch() {
    if ANRun.hwnd && (!DllCall("IsWindow", "ptr", ANRun.hwnd) || DllCall("IsHungAppWindow", "ptr", ANRun.hwnd))
        DllCall("PostMessage", "ptr", ANRun.hwnd, "uint", 0x8073, "ptr", 0, "ptr", 0), ANGone(), ANRedraw()
}
ANSaid(wParam, lParam, *) {
    if !wParam {
        if lParam && ANOn {
            ANRun.hwnd := lParam, SetTimer(RLTP(ANWatch), 300)
            for hwnd in ANEdges
                ANEdgeSay(hwnd, true)
            for hwnd, v in ANFlats
                DllCall("PostMessage", "ptr", ANRun.hwnd, "uint", 0x807D, "ptr", hwnd, "ptr", v)
            for hwnd, s in ANMaps
                DllCall("PostMessage", "ptr", ANRun.hwnd, "uint", 0x8075, "ptr", hwnd, "ptr", s.n)
        } else if lParam
            DllCall("PostMessage", "ptr", lParam, "uint", 0x8073, "ptr", 0, "ptr", 0)
        return 0
    }
    if !lParam {
        if wParam = ANRun.hwnd
            ANGone(), ANRedraw()
        return 0
    }
    if lParam = 2 {
        ANPlain(wParam), ANGhosts.Has(wParam) && ANGhosts.Delete(wParam)
        if wParam = EDWin.Hwnd && ED.side != ""
            EDPlace()
        else if wParam = ECWin.Hwnd && EL.side != ""
            ELPlace()
        else if TDocks.Has(wParam) && TDocks[wParam].side != ""
            TDocks[wParam].Place()
        else if wParam = CMPanel.Hwnd
            CMPRender(true)
    } else if ANOn && ANRun.hwnd && ANMaps.Has(wParam) {
        try WinSetTransparent 1, "ahk_id " wParam
        ANGhosts[wParam] := NumGet(ANMaps[wParam].view, 0, "int") "," NumGet(ANMaps[wParam].view, 4, "int")
        if wParam = EDWin.Hwnd && RLTBtnAlpha < 100
            EDRender()
    }
    return 0
}

ANBig(pic) => IsSet(EDWin) && ANOn && (ANRun.hwnd || ANRun.tries < 3) && ANPanels().Has(pic.Hwnd)

ANPut(bmp, pic) {
    hwnd := ANPanels()[pic.Hwnd], w := 0, h := 0
    DllCall("gdiplus\GdipGetImageWidth", "ptr", bmp, "uint*", &w), DllCall("gdiplus\GdipGetImageHeight", "ptr", bmp, "uint*", &h)
    edge := hwnd = EDWin.Hwnd || hwnd = CMPanel.Hwnd || hwnd = ECWin.Hwnd && EL.side != "" || TDocks.Has(hwnd) && TDocks[hwnd].side != ""
    if !ANGhosts.Has(hwnd) || ANGhosts[hwnd] != w "," h {
        if hwnd != CMPanel.Hwnd
            ANHalf(bmp, pic, w, h)
        if ANGhosts.Has(hwnd)
            ANGhosts[hwnd] := w "," h
    }
    if !ANOn
        return
    need := 16 + w * h * 4
    if !ANMaps.Has(hwnd) || ANMaps[hwnd].size < need {
        static count := 0
        if ANMaps.Has(hwnd)
            DllCall("UnmapViewOfFile", "ptr", ANMaps[hwnd].view), DllCall("CloseHandle", "ptr", ANMaps[hwnd].map), ANMaps.Delete(hwnd)
        n := ++count
        map_ := DllCall("CreateFileMapping", "ptr", -1, "ptr", 0, "uint", 4, "uint", 0, "uint", need, "str", "Local\RLTFx_" hwnd "_" n, "ptr")
        view := map_ ? DllCall("MapViewOfFile", "ptr", map_, "uint", 2, "uint", 0, "uint", 0, "uptr", 0, "ptr") : 0
        if !view
            return map_ ? DllCall("CloseHandle", "ptr", map_) : 0
        ANMaps[hwnd] := {n: n, map: map_, view: view, size: need}
    }
    s := ANMaps[hwnd], rc := Buffer(16, 0), bd := Buffer(32, 0)
    NumPut("int", 1, s.view, 8), NumPut("int", Round(PSPic(pic) * 10000), s.view, 12), NumPut("int", w, "int", h, s.view)
    NumPut("int", w, "int", h, rc, 8)
    NumPut("uint", w, "uint", h, "int", w * 4, "int", 0xE200B, "ptr", s.view + 16, bd)
    if !DllCall("gdiplus\GdipBitmapLockBits", "ptr", bmp, "ptr", rc, "uint", 5, "int", 0xE200B, "ptr", bd)
        DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", bmp, "ptr", bd)
    loop edge ? 0 : 8 {
        y := A_Index - 1, c := (4 - y // 2) * 8
        for yy in [y, h - 1 - y]
            DllCall("RtlZeroMemory", "ptr", s.view + 16 + yy * w * 4, "uptr", c), DllCall("RtlZeroMemory", "ptr", s.view + 16 + (yy + 1) * w * 4 - c, "uptr", c)
    }
    NumPut("int", 0, s.view, 8)
    if ANRun.hwnd
        DllCall("PostMessage", "ptr", ANRun.hwnd, "uint", 0x8075, "ptr", hwnd, "ptr", s.n)
    else
        ANStart()
}
ANSmall(bmp, pic) {
    w := 0, h := 0
    DllCall("gdiplus\GdipGetImageWidth", "ptr", bmp, "uint*", &w), DllCall("gdiplus\GdipGetImageHeight", "ptr", bmp, "uint*", &h)
    ANHalf(bmp, pic, w, h)
}
ANHalf(bmp, pic, w, h) {
    k := PSPic(pic), w := Round(w / 2 * k), h := Round(h / 2 * k), b := RLTCanvas(w, h, &g)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 3), DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", bmp, "int", 0, "int", 0, "int", w, "int", h)
    if k != 1
        DllCall("SetWindowPos", "ptr", pic.Hwnd, "ptr", 0, "int", 0, "int", 0, "int", w, "int", h, "uint", 0x16)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), RLPicSet(pic, b, RL.panel), DllCall("gdiplus\GdipDisposeImage", "ptr", b)
}
ANPlain(hwnd) {
    if hwnd = EDWin.Hwnd
        ED.lit := -1
    if ANMaps.Has(hwnd) && hwnd != CMPanel.Hwnd
        for pic, win in ANPanels()
            if win = hwnd {
                v := ANMaps[hwnd].view, w := NumGet(v, 0, "int"), h := NumGet(v, 4, "int"), bmp := 0
                DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", w * 4, "int", 0xE200B, "ptr", v + 16, "ptr*", &bmp)
                if bmp
                    ANHalf(bmp, GuiCtrlFromHwnd(pic), w, h), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
            }
    try WinSetTransparent("Off", "ahk_id " hwnd), DllCall("RedrawWindow", "ptr", hwnd, "ptr", 0, "ptr", 0, "uint", 0x485)
}
