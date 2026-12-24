
global MODir := RegExReplace(A_LineFile, "\\[^\\]+$")
global MOEnabled := IniRead(RLTINI, "Features", "ManaOverlay", 0) = 1
global MOImage := IniRead(RLTINI, "ManaOverlay", "Image", MODir "\overlays\default.png")
global MOAlpha := BOAlphaPct(IniRead(RLTINI, "ManaOverlay", "Opacity", 100))
global MOEditing := false, MOFilling := false
global MODragging := false
global MOP := ""
global MOWin := RLTOverlayNew()
global MOLast := ""
global MODrawn := ""
global MOHidden := IniRead(RLTINI, "ManaOverlay", "Hidden", 0) = 1
#Include %A_LineFile%\..\Builder\OBLive.ahk
#Include %A_LineFile%\..\Builder\OBEditor.ahk
#Include %A_LineFile%\..\Builder\OBPixel.ahk
#Include %A_LineFile%\..\Builder\OBScreenPick.ahk
OnMessage(0x201, RLTP(PSMsg(MOClick)))
RLTRun("ManaOverlay", MOWatch, 1000, () => MOEnabled)
RLTRun("ManaOverlay pictures", MOAnimTick, 50, () => MOEnabled)
global MOAnimFrame := 0
MOAnimTick() {
    global MOAnimFrame
    if OBAdvanced()
        return
    if !MOEnabled || MOImage = "" || !MOWin.shown || (a := BOAnim(MOImage)).delays.Length < 2
        return
    f := BOGifFrame(a.delays, A_TickCount - BOAnimT0)
    if f != MOAnimFrame
        MOAnimFrame := f, MODraw()
}

MOReread() {
    global MOImage := IniRead(RLTINI, "ManaOverlay", "Image", MODir "\overlays\default.png"), MOAlpha := BOAlphaPct(IniRead(RLTINI, "ManaOverlay", "Opacity", 100))
    global MOHidden := IniRead(RLTINI, "ManaOverlay", "Hidden", 0) = 1, MOP := "", MOLast := "", MODrawn := "", MOAnimFrame := 0
    OBReread(), DMReread()
    RLTOverlayHide(MOWin), OBHideLive(), MOView(RLTOverlayNow)
}
MOIsOn() => MOEnabled
MOOn() {
    global MOEnabled := true
    MODraw()
}
MOOff() {
    global MOEnabled := false
    if MOEditing
        MOStopEditing()
    RLTOverlayHide(MOWin)
    OBHideLive()
}
MOView(show) {
    if MOEnabled && (show || MOEditing && RLTShownNow)
        MODraw()
    else
        RLTOverlayHide(MOWin), OBHideLive()
}

MOClient(&cx, &cy, &cw, &ch) {
    try {
        WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
        return true
    }
    cx := 0, cy := 0, cw := A_ScreenWidth, ch := A_ScreenHeight
    return false
}

MOPlacement(cw, ch) {
    try body := IniRead(RLTINI, "ManaOverlay")
    catch
        body := ""
    best := {p: {x: 3, yb: 599, sx: 100, sy: 100}, w: 1920, h: 1080}, bestD := -1
    for line in StrSplit(body, "`n", "`r") {
        if !RegExMatch(line, "^Pos_(\d+)x(\d+)=(.+)$", &m)
            continue
        v := StrSplit(m[3], ",")
        if v.Length < 4
            continue
        p := {x: Number(v[1]), yb: Number(v[2]), sx: Number(v[3]), sy: Number(v[4])}
        if m[1] = cw && m[2] = ch
            return p
        d := Abs(m[2] - ch)
        if bestD < 0 || d < bestD
            best := {p: p, w: Integer(m[1]), h: Integer(m[2])}, bestD := d
    }
    return MRFitToBar(best.p, best.h, SWManaBarAt(best.w, best.h), SWManaBarAt(cw, ch), ch)
}

MOSave() {
    if OBAdvanced()
        return
    MOClient(&cx, &cy, &cw, &ch)
    IniWrite Round(MOP.x) "," Round(MOP.yb) "," Round(MOP.sx, 1) "," Round(MOP.sy, 1), RLTINI, "ManaOverlay", "Pos_" cw "x" ch
}

MOImageOff() => !MOEditing && (MOHidden || MBEditing)

MOSetHidden(on) {
    global MOHidden := on
    IniWrite on ? 1 : 0, RLTINI, "ManaOverlay", "Hidden"
    MODraw()
}

MODraw() {
    global MOP, MOLast
    if MOImageOff() {
        global MODrawn := "", MOLast := ""
        if MOWin.shown
            RLTOverlayHide(MOWin)
        OBHideLive()
        return
    }
    if !MOEnabled || !(RLTOverlayNow || MOEditing && RLTShownNow)
        return
    if OBAdvanced()
        return OBDrawLive()
    MOClient(&cx, &cy, &cw, &ch)
    if !IsObject(MOP) || !MOEditing
        MOP := MOPlacement(cw, ch)
    BOPicSize(MOImage, &iw, &ih)
    if !iw || !ih
        return
    w := Max(4, Round(iw * MOP.sx / 100)), h := Max(4, Round(ih * MOP.sy / 100))
    bmp := RLTCanvas(w, h, &g, 0)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", w = iw && h = ih ? 5 : 7)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    BODrawPic(g, MOImage, 0, 0, w, h, MOAlpha)
    if MOEditing
        MODrawHandles(g, w, h)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    x := cx + MOP.x, y := cy + ch - MOP.yb
    RLTOverlayDraw(MOWin, bmp, x, y, 1)
    global MODrawn := {px: RLTBitmapPixels(bmp), x: MOWin.x, y: MOWin.y}
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    MOLast := cw "x" ch "," x "," y
}

MOSetAlpha(text) {
    global MOAlpha := BOAlphaPct(text)
    IniWrite MOAlpha, RLTINI, "ManaOverlay", "Opacity"
    MODraw(), MORenderPanel()
}

MODrawHandles(g, w, h) {
    for r in [[0, 0, w, 2], [0, h - 2, w, 2], [0, 0, 2, h], [w - 2, 0, 2, h]]
        RLChamfer(g, r[1], r[2], r[3], r[4], 0, RL.copper)
    for p in MOHandlePoints(w, h) {
        RLChamfer(g, p[1] - 5, p[2] - 5, 10, 10, 0, RL.dark)
        RLChamfer(g, p[1] - 3, p[2] - 3, 6, 6, 0, RL.fill)
    }
}

MOHandlePoints(w, h) => [[5, 5], [w - 5, 5], [5, h - 5], [w - 5, h - 5], [w // 2, 5], [w // 2, h - 5], [5, h // 2], [w - 5, h // 2]]

MOWatch() {
    if !MOEnabled || !RLTOverlayNow || MOEditing || OBAdvanced()
        return
    MOClient(&cx, &cy, &cw, &ch)
    P := MOPlacement(cw, ch)
    if cw "x" ch "," (cx + P.x) "," (cy + ch - P.yb) != MOLast
        MODraw()
}

MOStartEditing() {
    global MOEditing := true
    if !MOEnabled
        MOOn(), IniWrite(1, RLTINI, "Features", "ManaOverlay")
    RLTOverlayClickThrough(MOWin, false)
    MODraw()
}

MOStopEditing() {
    global MOEditing := false
    RLTOverlayClickThrough(MOWin, true)
    MOSave()
    MODraw()
}

MOClick(wParam, lParam, msg, hwnd) {
    if hwnd = MOPanel.Hwnd || hwnd = MOPanelPic.Hwnd
        return MOPanelClick()
    if hwnd != MOWin.hwnd || !MOEditing
        return
    SetTimer RLTP(MODragLoop), -1
    return 0
}

MODragLoop() {
    global MOP
    MouseGetPos &sx, &sy
    x0 := MOWin.x, y0 := MOWin.y, w0 := MOWin.w, h0 := MOWin.h
    lx := sx - x0, ly := sy - y0, grab := 0
    for i, p in MOHandlePoints(w0, h0)
        if Abs(lx - p[1]) <= 9 && Abs(ly - p[2]) <= 9
            grab := i
    p0 := IsObject(MOP) ? {x: MOP.x, yb: MOP.yb, sx: MOP.sx, sy: MOP.sy} : "", a0 := OBAdj()
    MOClient(&cx, &cy, &cw, &ch)
    bar0 := OBBar(), last := ""
    global MODragging := true
    while GetKeyState("LButton", "P") {
        MouseGetPos &mx, &my
        if mx "," my = last {
            Sleep 10
            continue
        }
        last := mx "," my
        dx := mx - sx, dy := my - sy
        nx := x0, ny := y0, nw := w0, nh := h0
        if grab = 0
            nx += dx, ny += dy
        else if grab <= 4 {
            left := grab = 1 || grab = 3, top := grab <= 2
            f := Max((w0 + (left ? -dx : dx)) / w0, (h0 + (top ? -dy : dy)) / h0, 0.05)
            nw := w0 * f, nh := h0 * f
            nx := left ? x0 + w0 - nw : x0, ny := top ? y0 + h0 - nh : y0
        } else if grab <= 6 {
            nh := Max(8, grab = 5 ? h0 - dy : h0 + dy), ny := grab = 5 ? y0 + h0 - nh : y0
        } else {
            nw := Max(8, grab = 7 ? w0 - dx : w0 + dx), nx := grab = 7 ? x0 + w0 - nw : x0
        }
        if OBAdvanced() && grab && IsObject(bar0)
            OBSetAdj(OBScaleAdj(a0, bar0, nw / w0, nh / h0, grab = 1 || grab = 3 || grab = 7, grab = 1 || grab = 2 || grab = 5), false)
        else if OBAdvanced()
            OBSetAdj({dx: a0.dx + nx - x0, dy: a0.dy + ny - y0, sx: a0.sx, sy: a0.sy}, false)
        else
            MOP := {x: nx - cx, yb: cy + ch - ny, sx: p0.sx * nw / w0, sy: p0.sy * nh / h0}
        MODraw()
        Sleep 10
    }
    MODragging := false
    if OBAdvanced()
        OBSetAdj(OBAdj())
    MODraw(), MOFillPanel()
    MOSave()
}

global MOPW := 360, MOPH := 676, MOPZones := Map()
global MOPanel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Mana overlay")
MOPanel.BackColor := "2A1F14"
MOPanel.MarginX := 0, MOPanel.MarginY := 0
MOPanel.SetFont("s10 c2F2912 bold", RLFontName)
global MOPanelPic := MOPanel.AddPicture("x0 y0 w" MOPW " h" MOPH " +0xE")
global MOEdX := MOPanel.AddEdit("x52 y57 w76 h20 -E0x200 Center BackgroundE9C9A2")
global MOEdY := MOPanel.AddEdit("x206 y57 w76 h20 -E0x200 Center BackgroundE9C9A2")
global MOEdW := MOPanel.AddEdit("x110 y97 w56 h20 -E0x200 Center BackgroundE9C9A2")
global MOEdH := MOPanel.AddEdit("x276 y97 w56 h20 -E0x200 Center BackgroundE9C9A2")
for e in [MOEdX, MOEdY, MOEdW, MOEdH]
    e.OnEvent("Change", MOFromFields), ANField(e, MORenderPanel)
DllCall("SetWindowPos", "ptr", MOPanelPic.Hwnd, "ptr", 1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)

MOExtras() => [{zone: "x:ManaOverlay:custom", label: "CUSTOMIZE"}]
MOExtra(action) {
    if action = "custom"
        MOOpenPanel()
}

MOOpenPanel() {
    global MOP
    MOClient(&cx, &cy, &cw, &ch)
    MOP := MOPlacement(cw, ch)
    WinGetPos &mx, &my, &mw, &mh, RLTMenu
    MOPanel.Show("x" (mx + mw + 8) " y" my " w" MOPW " h" MOPH)
    RLTFront(MOPanel)
    PSRgn(MOPanel.Hwnd, RLRgn(0, 0, MOPW, MOPH))
    MORenderPanel()
    MOFillPanel()
}

MOClosePanel() {
    if MOEditing
        MOStopEditing()
    MBDone()
    MOPanel.Hide()
}

MORenderPanel() {
    global MOPZones := Map()
    bmp := RLTCanvas(MOPW, MOPH, &g, , MOPanelPic)
    RLFrame(g, 0, 0, MOPW, MOPH)
    RLText(g, "MANA OVERLAY", 18, 12, 240, 26, 18, RL.gold, 0)
    MOPZones["close"] := [MOPW - 40, 12, 26, 26]
    MOPZones["hide"] := [MOPW - 124, 13, 76, 26]
    RLBox(g, MOPW - 124, 13, 76, 26, MOHidden ? "selected" : "normal")
    RLText(g, MOHidden ? "SHOW" : "HIDE", MOPW - 124, 13, 76, 26, 12, RL.ink)
    RLText(g, "✕", MOPW - 40, 12, 26, 26, 16, RL.gold)
    RLText(g, "X", 20, 50, 24, 32, 14, RL.gold, 0), RLBox(g, 44, 50, 92, 32, "input")
    RLText(g, "Y", 176, 50, 24, 32, 14, RL.gold, 0), RLBox(g, 198, 50, 92, 32, "input")
    RLText(g, "WIDTH %", 20, 90, 84, 32, 13, RL.gold, 0), RLBox(g, 102, 90, 72, 32, "input")
    RLText(g, "HEIGHT %", 186, 90, 84, 32, 13, RL.gold, 0), RLBox(g, 268, 90, 72, 32, "input")
    for b in [["edit", MOEditing ? "DONE" : "EDIT ON SCREEN", 20, 140], ["image", "PICTURE", 172, 68], ["reset", "RESET", 264, 76]] {
        MOPZones[b[1]] := [b[3], 134, b[4], 30]
        RLBox(g, b[3], 134, b[4], 30, b[1] = "edit" && MOEditing ? "selected" : "normal")
        RLText(g, b[2], b[3], 134, b[4], 30, 12, RL.ink)
    }
    MOPZones["opacity"] := [243, 134, 16, 30], RLBox(g, 243, 134, 16, 30, "normal"), RLTOpacityIcon(g, 247, 145)
    MOClient(&cx, &cy, &cw, &ch)
    RLText(g, "Edit on screen: drag to move, corners resize, edges stretch.", 20, 172, MOPW - 40, 20, 12, 0xFFC9B79C, 0)
    RLText(g, OBAdvanced() ? "BUILDER: X / Y move it from the MANA BAR lines, size stretches it."
        : "X and Y are from the Roblox window's top-left corner.", 20, 192, MOPW - 40, 20, 12, 0xFFC9B79C, 0)
    RLText(g, "Saved for this window size (" cw "×" ch ").", 20, 212, MOPW - 40, 20, 12, 0xFFC9B79C, 0)
    RLText(g, "SPELL RANGES", 18, 240, 240, 24, 15, RL.gold, 0)
    if !SWOn()
        RLText(g, "Selection Watching off: follows hotbar keys.", 150, 240, MOPW - 170, 24, 11, 0xFFC9B79C, 0)
    for b in [["hotbar", "HOTBAR", 20, 96, IsObject(SWBox("Hotbar"))], ["bar", MBEditing ? "DONE" : "MANA BAR", 122, 104
        , MBEditing || IsObject(SWBox("ManaBar"))]
        , ["teach", "TEACH SPELL", 232, 108, false]] {
        MOPZones[b[1]] := [b[3], 270, b[4], 30]
        RLBox(g, b[3], 270, b[4], 30, b[5] ? "selected" : "normal")
        RLText(g, b[2] (b[5] && b[2] != "DONE" ? " ✓" : ""), b[3], 270, b[4], 30, 12, RL.ink)
    }
    RLText(g, "NOW: " (DMStatus = "" ? "-" : DMStatus), 20, 304, MOPW - 40, 20, 11, RL.fill, 0)
    MOPZones["learn"] := [20, 326, MOPW - 40, 24]
    RLBox(g, 20, 326, MOPW - 40, 24, SWLearning ? "selected" : "normal")
    RLText(g, SWLearning ? "LEARNING..." : "TEACH RLTOOLS: ITEMS (hotbar and inventory)", 20, 326, MOPW - 40, 24, 11, RL.ink)
    RLText(g, "BRACKETS", 18, 356, 120, 24, 15, RL.gold, 0)
    RLText(g, "Your own picture for each one (✓ = yours).", 120, 356, MOPW - 140, 24, 11, 0xFFC9B79C, 0)
    for b in [["SnapTop", "SNAP TOP", 20, 386], ["SnapBottom", "SNAP BOTTOM", 184, 386]
        , ["RegTop", "REGULAR TOP", 20, 420], ["RegBottom", "REGULAR BOTTOM", 184, 420]] {
        mine := DMBr[b[1]] != ""
        MOPZones["br:" b[1]] := [b[3], b[4], 156, 28]
        RLBox(g, b[3], b[4], 156, 28, mine ? "selected" : "normal")
        RLText(g, b[2] (mine ? " ✓" : ""), b[3], b[4], 156, 28, 12, RL.ink)
    }
    RLText(g, "OVERLAY TYPE", 18, 458, 140, 24, 15, RL.gold, 0)
    for b in [["type:basic", "IMAGE", 20, 96, !OBAdvanced()], ["type:advanced", "BUILDER", 122, 96, OBAdvanced()]
        , ["builder", "OPEN BUILDER", 224, 116, false]] {
        MOPZones[b[1]] := [b[3], 486, b[4], 30]
        RLBox(g, b[3], 486, b[4], 30, b[5] ? "selected" : "normal")
        RLText(g, b[2] (b[5] ? " ✓" : ""), b[3], 486, b[4], 30, 12, RL.ink)
    }
    RLText(g, OBAdvanced() ? "Showing your builder overlay. The image settings above are kept for IMAGE."
        : "Showing your one-picture overlay (X, Y, size above).", 20, 520, MOPW - 40, 20, 11, 0xFFC9B79C, 0)
    RLText(g, "PRESETS", 18, 552, 120, 24, 15, RL.gold, 0)
    cur := PRActive("mana")
    MOPZones["mp:pick"] := [20, 580, 196, 30]
    RLBox(g, 20, 580, 196, 30, "input")
    RLText(g, cur = "" ? "(none saved yet)" : cur, 30, 580, 160, 30, 12, RL.ink, 0)
    RLPixelArt(g, ["X.....X", "XX...XX", ".XX.XX.", "..XXX..", "...X..."], 196, 591, 2, Map("X", RL.ink))
    for b in [["save", "SAVE", 222, 580, 56], ["new", "NEW", 284, 580, 56], ["ren", "RENAME", 20, 616, 76]
        , ["del", "DELETE", 102, 616, 72], ["exp", "EXPORT", 180, 616, 76], ["imp", "IMPORT", 262, 616, 78]] {
        MOPZones["mp:" b[1]] := [b[3], b[4], b[5], 30]
        RLBox(g, b[3], b[4], b[5], 30, "normal")
        RLText(g, b[2], b[3], b[4], b[5], 30, 12, RL.ink)
    }
    RLText(g, "Same presets as the PRESETS tab. Picking one restarts RLTools.", 20, 650, MOPW - 40, 20, 11, 0xFFC9B79C, 0)
    for e in [MOEdX, MOEdY, MOEdW, MOEdH]
        ANFieldDraw(g, MOPanelPic, e, 13)
    RLTShow(bmp, g, MOPanelPic)
    for e in [MOEdX, MOEdY, MOEdW, MOEdH]
        e.Redraw()
}

MOFillPanel() {
    global MOFilling := true
    if DllCall("IsWindowVisible", "ptr", MOPanel.Hwnd) && OBAdvanced() {
        a := OBAdj()
        MOEdX.Value := Round(a.dx), MOEdY.Value := Round(a.dy), MOEdW.Value := Round(a.sx), MOEdH.Value := Round(a.sy)
    } else if DllCall("IsWindowVisible", "ptr", MOPanel.Hwnd) && IsObject(MOP) {
        MOClient(&cx, &cy, &cw, &ch)
        MOEdX.Value := Round(MOP.x), MOEdY.Value := Round(ch - MOP.yb)
        MOEdW.Value := Round(MOP.sx), MOEdH.Value := Round(MOP.sy)
    }
    MOFilling := false
    static was := ""
    if ANBig(MOPanelPic) && was != (now := MOEdX.Value "|" MOEdY.Value "|" MOEdW.Value "|" MOEdH.Value) && DllCall("IsWindowVisible", "ptr", MOPanel.Hwnd)
        was := now, SetTimer(MORenderPanel, -20)
}

MOFromFields(*) {
    global MOP
    if MOFilling
        return
    for e in [MOEdX, MOEdY, MOEdW, MOEdH]
        if !IsNumber(e.Value)
            return
    if MOEdW.Value <= 0 || MOEdH.Value <= 0
        return
    if OBAdvanced() {
        a := OBAdj()
        cur := [Round(a.dx), Round(a.dy), Round(a.sx), Round(a.sy)]
    } else if IsObject(MOP) {
        MOClient(&cx0, &cy0, &cw0, &ch0)
        cur := [Round(MOP.x), Round(ch0 - MOP.yb), Round(MOP.sx), Round(MOP.sy)]
    } else
        cur := ""
    if IsObject(cur) && Number(MOEdX.Value) = cur[1] && Number(MOEdY.Value) = cur[2] && Number(MOEdW.Value) = cur[3]
        && Number(MOEdH.Value) = cur[4]
        return
    if OBAdvanced()
        return (OBSetAdj({dx: Number(MOEdX.Value), dy: Number(MOEdY.Value), sx: Number(MOEdW.Value), sy: Number(MOEdH.Value)}), MODraw())
    MOClient(&cx, &cy, &cw, &ch)
    MOP := {x: Number(MOEdX.Value), yb: ch - Number(MOEdY.Value), sx: Number(MOEdW.Value), sy: Number(MOEdH.Value)}
    MOSave()
    MODraw()
}

MOPanelClick() {
    PSMouse &mx, &my
    WinGetPos &px, &py, , , MOPanel
    for k, r in MOPZones
        if mx - px >= r[1] && mx - px < r[1] + r[3] && my - py >= r[2] && my - py < r[2] + r[4] {
            SetTimer(MODoPanelZone.Bind(k), -1)
            return 0
        }
    PostMessage 0xA1, 2, , , MOPanel
    return 0
}

MODoPanelZone(z) {
    global MOP
    if z = "close"
        return MOClosePanel()
    if z = "edit"
        MOEditing ? MOStopEditing() : MOStartEditing()
    else if z = "image"
        MOPickImage()
    else if z = "opacity"
        return RLTAsk("Mana overlay opacity % (0-100)", MOAlpha, MOSetAlpha)
    else if z = "hide"
        MOSetHidden(!MOHidden)
    else if z = "hotbar"
        return SWHotbarAsk()
    else if z = "bar"
        return MBEditing ? MBDone() : MBAsk()
    else if z = "teach"
        SWTeach()
    else if z = "learn"
        return SetTimer(RLTP(SWTeachItems), -1)
    else if z = "builder"
        return OBOpenEditor()
    else if z = "type:basic" || z = "type:advanced"
        OBSetMode(SubStr(z, 6)), MOFillPanel()
    else if SubStr(z, 1, 3) = "mp:" {
        WinGetPos &px, &py, , , MOPanel
        r := MOPZones[z]
        return PRZone(SubStr(z, 4) ":mana", px + r[1], py + r[2] + r[4])
    }
    else if SubStr(z, 1, 3) = "br:" {
        WinGetPos &px, &py, , , MOPanel
        r := MOPZones[z]
        return DMBracketMenu(SubStr(z, 4), px + r[1], py + r[2] + r[4])
    }
    else if z = "reset" && OBAdvanced()
        OBResetAdj(), MODraw()
    else if z = "reset" {
        MOClient(&cx, &cy, &cw, &ch)
        try IniDelete RLTINI, "ManaOverlay", "Pos_" cw "x" ch
        MOP := MOPlacement(cw, ch)
        MODraw()
    }
    MORenderPanel()
    MOFillPanel()
}

MOPickImage() {
    global MOImage
    MOPanel.Opt("+OwnDialogs")
    f := FileSelect(1, MODir "\overlays", "Choose an overlay image", "Images (*.png; *.gif; *.jpg; *.jpeg)")
    if f = ""
        return
    MOImage := f
    IniWrite f, RLTINI, "ManaOverlay", "Image"
    MODraw()
}
