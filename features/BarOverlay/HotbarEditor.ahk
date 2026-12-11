; ============================================================================
;  HotbarEditor - the hotbar recolour's own panel (user, 2026-12-08), opened by EDIT on its row in the General Overlay.
;  On top three slots in your colours (hotbar-sample.png through the same HBPaint the overlay uses): an ordinary one, the
;  selected one, and one with the gem you clicked last. Click a part of a slot, or its box below, then a colour.
;  Everything shows on the game's hotbar at once and is saved at once; UNDO goes back.
; ============================================================================
global HEW := 560, HEH := 566, HEZones := Map(), HELay := "", HEPart := "card", HEGem := "blue", HEUndo := [], HEArt := 0, HEArtKey := ""
global HESample := RegExReplace(A_LineFile, "\\[^\\]+$") "\hotbar-sample.png"
global HEWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Hotbar colours")
HEWin.BackColor := "2A1F14", HEWin.MarginX := 0, HEWin.MarginY := 0
global HEPic := HEWin.AddPicture("x0 y0 w" HEW " h" HEH " +0xE")
OnMessage(0x201, RLTP(HEClick))
global HEShot := {x: 64, y: 48}                       ; the three slots, twice their size (432 x 156)
global HEColours := [0xFFFFFFFF, 0xFFFFF8EE, 0xFFF4D4AC, 0xFFFFDDA2, 0xFFE6AB71, 0xFF8A6A4A, 0xFF423529, 0xFF2A1F14, 0xFF000000, 0xFF808890
    , 0xFF4A0A10, 0xFFBA0000, 0xFFFF5040, 0xFFFF9030, 0xFFFFD34D, 0xFF3E8E3E, 0xFF163A1A, 0xFF40C0C0, 0xFF6F8FE0, 0xFF1A6AFF
    , 0xFF10244A, 0xFF9370DB, 0xFF2E1560, 0xFFE070B0]
global HELooks := [["DARK", "card:FF2A1F14/name:FFFFDDA2/scard:FFBA0000"]
    , ["BLOOD", "card:FF2A0508/name:FFF4D4AC/border:FFBA0000/key:FFFFF8EE/tab:FF6A0A0A/scard:FFBA0000/sname:FFFFFFFF/sborder:FFFFDDA2"]
    , ["NIGHT", "card:FF101828/name:FFC9D8F0/border:FF6F8FE0/key:FFC9D8F0/tab:FF1E2E50/scard:FF3A5FC0/sname:FFFFFFFF/sborder:FFFFFFFF"]
    , ["FOREST", "card:FF16241A/name:FFD8E8C0/border:FF6FA860/key:FFD8E8C0/tab:FF24402A/scard:FF3E8E3E/sname:FFFFFFFF/sborder:FFD8E8C0"]
    , ["VOID", "card:FF1A0B3A/name:FFE0D0FF/border:FF9A4FE8/key:FFE0D0FF/tab:FF2E1560/scard:FF9A4FE8/sname:FFFFFFFF/sborder:FFFFFFFF"]
    , ["GOLD", "card:FF2F2912/name:FFFFDDA2/border:linear,0,100,0,0,1,0~0,FF8A5A1E~50,FFFFE29A~100,FF8A5A1E/key:FFFFDDA2/tab:FF423529/scard:FFE0A83A/sname:FF2F2912"]
    , ["BY GEM", "card:FF2A1F14/name:FFFFF8EE/scard:FFFFDDA2/sname:FF2F2912/red:FF4A1010/blue:FF10244A/yellow:FF4A4410/tan:FF40381E/green:FF163A1A/purple:FF2C2848/white:FF4A4A4A"]]

HBNew() {                                            ; dark cards, red while selected
    l := BLNew("hotbar", "hotbar"), l.tint := 0, l.grad := HELooks[1][2]
    return l
}

HEOpen(l) {
    global HELay, HEUndo
    if HELay != l
        HELay := l, HEUndo := []
    WinGetPos &px, &py, &pw, , BOPanel               ; next to the General Overlay panel
    MonitorGetWorkArea(MonitorUnder(px + 10, py + 10), &wl, &wt, &wr, &wb)
    x := px + pw + 8 + HEW <= wr ? px + pw + 8 : Max(wl, px - HEW - 8)
    HEWin.Show("x" x " y" Max(wt, Min(py, wb - HEH)) " w" HEW " h" HEH)
    RLTFront(HEWin)
    DllCall("SetWindowRgn", "ptr", HEWin.Hwnd, "ptr", RLRgn(0, 0, HEW, HEH), "int", 1)
    HERender()
}
HEHas() {                                            ; is its layer still in the list?
    for l in BOLayers
        if l = HELay
            return true
    return false
}

HEPartOf(key) {
    for p in HBParts()
        if p[1] = key
            return p
}

HESet(text, undo := true) {                          ; every change comes through here
    if text = HELay.grad
        return
    if undo
        HEKeep(HELay.grad)
    HELay.grad := text
    BOSave(), BODraw(), BORenderPanel(), HERender()
}
HEKeep(text) {
    HEUndo.Push(text)
    if HEUndo.Length > 50
        HEUndo.RemoveAt(1)
}
HEPut(key, v) {                                      ; v = a colour, a gradient's text, "" = none of its own
    if !HEHas()
        return
    HESet(HEWith(HELay.grad, key, v))
}
HEWith(text, key, v) {
    m := HBRead(text)
    if v != ""
        m[key] := v
    else if m.Has(key)
        m.Delete(key)
    return HBText(m)
}

; ---- drawing
HERender() {
    global HEZones := Map()
    if !DllCall("IsWindowVisible", "ptr", HEWin.Hwnd) && RLTPreviewFile = ""
        return
    if !HEHas()
        return HEWin.Hide()
    m := HBRead(HELay.grad)
    bmp := RLTCanvas(HEW, HEH, &g)
    RLFrame(g, 0, 0, HEW, HEH)
    Btn(z, text, x, y, w, h, kind := "normal", size := 12) => (HEZones[z] := [x, y, w, h], RLBox(g, x, y, w, h, kind), RLTextFit(g, text, x, y, w, h, size, RL.ink))
    RLText(g, "HOTBAR COLOURS", 18, 12, 300, 26, 18, RL.gold, 0)
    HEZones["close"] := [HEW - 40, 12, 26, 26], RLText(g, "✕", HEW - 40, 12, 26, 26, 16, RL.gold)
    ; (user, 2026-12-10: their friends didn't see that the slots can be clicked)
    RLText(g, "▼ CLICK ANY PART OF THESE SLOTS", 214, 8, HEW - 262, 18, 12, RL.fill, 2)
    RLText(g, "(card, name, border, key) to pick it, then a colour", 214, 25, HEW - 262, 16, 11, 0xFFC9B79C, 2)
    ; the three slots
    RLChamfer(g, HEShot.x - 2, HEShot.y - 2, 436, 160, 0, RL.copper)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5), DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", HEPicture(), "int", HEShot.x, "int", HEShot.y, "int", 432, "int", 156)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 0)
    HEZones["shot"] := [HEShot.x, HEShot.y, 432, 156]
    for i, t in ["SLOTS", "SELECTED", StrUpper(HEGem) " GEM"]
        RLText(g, t, HEShot.x + (i - 1) * 144, 206, 144, 18, 11, 0xFFC9B79C)
    ; parts: ordinary and selected side by side
    RLText(g, "SLOTS", 100, 226, 104, 20, 12, RL.gold), RLText(g, "SELECTED", 210, 226, 104, 20, 12, RL.gold)
    for i, r in [["card", "CARD"], ["name", "NAME"], ["border", "BORDER"], ["key", "KEY TEXT"], ["tab", "KEY TAB"]] {
        y := 248 + (i - 1) * 32
        RLText(g, r[2], 22, y, 78, 28, 12, RL.fill, 0)
        HEBox(g, m, r[1], 100, y, 104), HEBox(g, m, "s" r[1], 210, y, 104)
    }
    ; a card per gem
    RLText(g, "CARD BY GEM", 338, 226, 200, 20, 12, RL.gold, 0)
    for i, k in HEGems() {
        y := 248 + (i - 1) * 23
        for j, w in [1, 3, 5, 7, 5, 3, 1]
            RLChamfer(g, 350 - w // 2 - 1, y + 5 + j, w + 2, 1, 0, 0xFF000000), RLChamfer(g, 350 - w // 2, y + 5 + j, w, 1, 0, 0xFF000000 | k[2])
        RLText(g, StrUpper(k[1]), 364, y, 62, 21, 11, RL.fill, 0)
        HEBox(g, m, k[1], 428, y, 112, 21)
    }
    ; the chosen part's colour
    p := HEPartOf(HEPart), now := m.Has(HEPart) ? m[HEPart] : ""
    RLTextFit(g, "COLOUR OF  " p[2], 18, 416, HEW - 36, 22, 14, RL.gold, 0)
    for i, c in HEColours {
        x := 18 + Mod(i - 1, 12) * 44, y := 442 + (i - 1) // 12 * 26
        HEZones["c:" i] := [x, y, 40, 23]
        RLChamfer(g, x, y, 40, 23, 2, now is Integer && now = c ? 0xFFFFD34D : RL.dark), RLChamfer(g, x + 2, y + 2, 36, 19, 1, c)
    }
    Btn("custom", "CUSTOM…", 18, 498, 92, 26), Btn("pick", "PICK FROM SCREEN", 114, 498, 142, 26)
    Btn("grad", "GRADIENT…", 260, 498, 104, 26, now != "" && !(now is Integer) ? "selected" : "normal")
    Btn("none", p[3], 368, 498, 174, 26, now = "" ? "selected" : "normal")
    Btn("looks", "READY-MADE LOOKS ▾", 18, 530, 174, 24)
    Btn("undo", "UNDO", 368, 530, 64, 24, HEUndo.Length ? "normal" : "input"), Btn("clear", "ALL ORIGINAL", 436, 530, 106, 24)
    RLTShow(bmp, g, HEPic)
}
HEGems() {
    static k := [["red", 0xBA0000], ["blue", 0x1A6AFF], ["yellow", 0xE8DD41], ["tan", 0xD3C67D], ["green", 0x379B3C], ["purple", 0x696193], ["white", 0xFEFEFA]]
    return k
}
HEBox(g, m, key, x, y, w, h := 28) {
    HEZones["p:" key] := [x, y, w, h]
    if key = HEPart                                  ; the one you're colouring
        RLChamfer(g, x - 2, y - 2, w + 4, h + 4, 2, 0xFFFFD34D)
    RLBox(g, x, y, w, h, "input")
    if !m.Has(key)
        return RLTextFit(g, HEPartOf(key)[3] = "ORIGINAL" ? "ORIGINAL" : "SAME", x, y, w, h, 11, RL.disText)
    if m[key] is Integer
        RLChamfer(g, x + 5, y + 5, w - 10, h - 10, 0, m[key])
    else
        GRDrawStrip(g, GRParse(m[key]), x + 5, y + 5, w - 10, h - 10)
}

; the sample slots in the layer's colours, made again only when something changed
HEPicture() {
    global HEArt, HEArtKey
    static px := ""
    if !IsObject(px) && (b := RLTLoadImage(HESample))
        px := RLTBitmapPixels(b), DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    key := HELay.grad "|" HEGem
    if HEArt && HEArtKey = key
        return HEArt
    if HEArt
        DllCall("gdiplus\GdipDisposeImage", "ptr", HEArt), HEArt := 0
    HEArtKey := key
    if !IsObject(px)                                 ; (the picture is missing: an empty one)
        return (DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", 216, "int", 78, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &HEArt), HEArt)
    inks := Map(), out := Buffer(216 * 78 * 4, 0), gem := 0
    for k, v in HBRead(HELay.grad)
        inks[k] := HBInk(v, 216, 78)
    for k in HEGems()
        gem := k[1] = HEGem ? k[2] : gem
    for i, s in [[0, ""], [1, ""], [0, HEGem]]           ; (the first one: always the plain CARD)
        HBPaint(px, (i - 1) * 72, 0, HBPick(inks, s[1], s[2]), s[1], out, 216, (i - 1) * 72)
    loop 216 * 78 {                                  ; what isn't recoloured: the game's own
        o := (A_Index - 1) * 4
        if !NumGet(out, o, "uint")
            NumPut("uint", NumGet(px.buf, o, "uint") | 0xFF000000, out, o)
    }
    loop 7 {                                         ; the third slot's gem
        dy := A_Index - 4
        loop 7 {
            dx := A_Index - 4
            if Abs(dx) + Abs(dy) <= 3
                o := ((71 + dy) * 216 + 144 + 35 + dx) * 4
                , NumPut("uint", HBBlend(gem, 0, HBNear(NumGet(px.buf, o, "uint"), 0x1A6AFF, 20) ? 0 : 0.2), out, o)
        }
    }
    b := 0, g := 0                                   ; (a copy: the buffer goes away)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", 216, "int", 78, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &HEArt)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", HEArt, "ptr*", &g)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", 216, "int", 78, "int", 216 * 4, "int", 0x26200A, "ptr", out, "ptr*", &b)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", b, "int", 0, "int", 0, "int", 216, "int", 78)
    DllCall("gdiplus\GdipDisposeImage", "ptr", b), DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return HEArt
}

; ---- clicks
HEClick(wParam, lParam, msg, hwnd) {
    if hwnd != HEWin.Hwnd && hwnd != HEPic.Hwnd
        return
    MouseGetPos &mx, &my
    WinGetPos &px, &py, , , HEWin
    for k, r in HEZones
        if mx - px >= r[1] && mx - px < r[1] + r[3] && my - py >= r[2] && my - py < r[2] + r[4] {
            SetTimer(HEZone.Bind(k = "shot" ? "p:" HBPartAt((mx - px - r[1]) // 2, (my - py - r[2]) // 2, HEGem) : k), -1)
            return 0
        }
    PostMessage 0xA1, 2, , , HEWin
    return 0
}

HEZone(z) {
    global HEPart, HEGem
    if z = "close"
        return HEWin.Hide()
    if !HEHas()
        return HEWin.Hide()
    now := (m := HBRead(HELay.grad)).Has(HEPart) ? m[HEPart] : ""
    if SubStr(z, 1, 2) = "p:" {
        HEPart := SubStr(z, 3)
        for k in HEGems()
            if k[1] = HEPart
                HEGem := HEPart
        return HERender()
    }
    if SubStr(z, 1, 2) = "c:"
        return HEPut(HEPart, HEColours[Integer(SubStr(z, 3))])
    switch z {
        case "none": HEPut(HEPart, "")
        case "pick": OBScreenPick(HEPut.Bind(HEPart))
        case "custom":
            HEWin.Opt("+OwnDialogs"), part := HEPart
            if c := OBAskColor(now is Integer ? now : 0xFFE6AB71, HEWin.Hwnd)
                HEPut(part, c)
        case "grad": HEGradient(HELay, HEPart, now)
        case "undo":
            if HEUndo.Length
                HESet(HEUndo.Pop(), false)
        case "clear": HESet("")
        case "looks":
            names := []
            for k in HELooks
                names.Push(k[1])
            WinGetPos &wx, &wy, , , HEWin
            RLTDropdown(names, wx + 18, wy + 530 - (names.Length * 26 + 12), 174, HELook)
    }
}
HELook(name) {
    for k in HELooks
        if k[1] = name && HEHas()
            HESet(k[2])
}
; shown while it's edited, kept at the end; cancelled = what the part had
HEGradient(l, key, now) {
    was := l.grad
    Live(t) => (l.grad := HEWith(was, key, t), BODraw(), HERender())
    Ended(t) {
        l.grad := HEWith(was, key, t = "" && now is Integer ? now : t)
        if l.grad != was
            HEKeep(was)
        BOSave(), BODraw(), BORenderPanel(), HERender()
    }
    GREdit("Hotbar: " HEPartOf(key)[2], now is Integer ? "" : now, Live, Ended)
}
