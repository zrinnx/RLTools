; ============================================================================
;  OBEditor - the Mana Overlay Builder window (CUSTOMIZE > OPEN BUILDER). Design:
;  docs/superpowers/specs/2026-11-30-mana-overlay-builder-design.md.
;  Left: ADD + the layer list (top = in front; DYNAMIC PARTS pinned first). Middle: the canvas, BAR view (zoomed on
;  the game's mana bar, a see-through guide of the default bar under your layers, a sample spell's ranges on
;  top) or SCREEN view (the whole Roblox window, a snapshot of the game behind). Right: the selected layer's
;  properties. Every change saves at once and shows live on the game.
;  Mouse: click selects, drag moves, corner handles resize (Shift keeps the shape), the round handle rotates
;  (Shift: 45° steps), empty space pans (BAR view). Wheel: Ctrl zooms, Shift pans sideways.
;  Keys: arrows nudge 1 px (Shift 10), Delete, Ctrl+Z / Ctrl+Y, Ctrl+D duplicates, Esc closes.
;  The drag uses SetCapture + mouse messages (no LButton hotkey, no loop waiting on the button: CLAUDE.md).
; ============================================================================

global OBEdW := 1120, OBEdH := 720
global OBL := {x: 12, w: 250}, OBC := {x: 272, y: 52, w: 536, h: 656}, OBR := {x: 820, w: 288}
global OBEd := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Mana Overlay Builder")
OBEd.BackColor := "2A1F14", OBEd.MarginX := 0, OBEd.MarginY := 0
global OBEdSink := OBEd.AddButton("x-300 y-300 w10 h10")          ; holds the keyboard focus
global OBEdPic := OBEd.AddPicture("x0 y0 w" OBEdW " h" OBEdH " +0xE")
DllCall("SetWindowPos", "ptr", OBEdPic.Hwnd, "ptr", 1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
global OBEdZones := Map(), OBEdHz := ""
global OBSel := 0                                    ; 0 = DYNAMIC PARTS, n = OBLayers[n]
global OBView := "bar", OBZoom := 3, OBPanX := 0, OBPanY := 0, OBListTop := 0, OBPropTop := 0, OBTickSel := 50
global OBHist := OBHistory(), OBDrag := "", OBShot := "", OBEdNext := 0, OBLiveNext := 0
global OBEyeOpen := ["....KKKKKKK....", "..KK...K...KK..", ".K....KKK....K.", "K....KKKKK....K", ".K....KKK....K."
    , "..KK...K...KK..", "....KKKKKKK...."]
global OBEyeShut := ["...............", "...............", "K.............K", ".KK.........KK.", "...KKKKKKKKK..."
    , "...K...K...K...", "..............."]
global OBPalette := [["COPPER", 0xFFE6AB71], ["PEACH", 0xFFF4D4AC], ["CREAM", 0xFFFFF8EE], ["GOLD", 0xFFFFDDA2]
    , ["INK", 0xFF2F2912], ["DARK", 0xFF423529], ["MANA PURPLE", 0xFF9370DB], ["RED", 0xFFBA0000]
    , ["GREEN", 0xFF3E8E3E], ["WHITE", 0xFFFFFFFF], ["BLACK", 0xFF000000]]
OnMessage(0x201, RLTP(OBEdDown))
OnMessage(0x203, RLTP(OBEdDown))                           ; a quick second click counts as a click
OnMessage(0x200, RLTP(OBEdMove))
OnMessage(0x202, RLTP(OBEdUp))
OnMessage(0x20A, RLTP(OBEdWheel))
OnMessage(0x100, RLTP(OBEdKey))

OBEdOpen() => IsSet(OBEd) && DllCall("IsWindowVisible", "ptr", OBEd.Hwnd)

OBOpenEditor() {
    global OBSel, OBView := "bar"
    ; the two overlay types are separate (user, 2026-11-30): IMAGE = one whole picture, BUILDER = this. Editing
    ; the builder shows it in game; CUSTOMIZE's IMAGE / BUILDER switch goes back any time.
    if !OBAdvanced()
        OBSetMode("advanced")
    if !MOEnabled
        MOOn(), IniWrite(1, RLTINI, "Features", "ManaOverlay")
    OBSel := OBLayers.Length ? 1 : 0
    OBFitZoom()
    l := 0, t := 0, r := A_ScreenWidth, b := A_ScreenHeight
    try MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
    OBEd.Show("x" (l + (r - l - OBEdW) // 2) " y" (t + (b - t - OBEdH) // 2) " w" OBEdW " h" OBEdH)
    DllCall("SetWindowRgn", "ptr", OBEd.Hwnd, "ptr", RLRgn(0, 0, OBEdW, OBEdH), "int", 1)
    RLTFront(OBEd, true)
    OBEdSink.Focus()
    OBEdRender()
}

; zoom so the whole bar (with its caps) fits the canvas, centred
OBFitZoom() {
    global OBZoom, OBPanX := 0, OBPanY := 0
    OBZoom := Max(1, Min(8, (OBC.h - 40) // (OBEdBar().h + 40)))
}

OBCloseEditor() {
    global OBDrag := "", OBShot
    DllCall("ReleaseCapture")
    if OBPxOpen()
        OBPixelClose(false)
    OBEd.Hide()
    OBAdoptAll()                                     ; its pictures into the overlay's own folder
    if OBShot
        DllCall("gdiplus\GdipDisposeImage", "ptr", OBShot), OBShot := ""
    if DllCall("IsWindowVisible", "ptr", MOPanel.Hwnd)
        MORenderPanel()
}

; ------------------------------------------------------------------ changes
OBSnap() => "#" OBIniText(OBLayers)                 ; "#": an empty list is still something to undo to

; change the layers through fn, with undo, save and a live redraw
OBChange(fn) {
    OBHist.Push(OBSnap())
    fn.Call()
    OBAfterChange()
}

OBAfterChange() {
    global OBLiveKey := ""
    OBSave()
    MODraw()
    OBEdRender()
}

OBRestore(t) {
    global OBLayers, OBSel
    OBLayers := OBParse(SubStr(t, 2))
    OBSel := Min(OBSel, OBLayers.Length)
    OBAfterChange()
}
OBUndo() => (t := OBHist.Undo(OBSnap())) != "" ? OBRestore(t) : 0
OBRedo() => (t := OBHist.Redo(OBSnap())) != "" ? OBRestore(t) : 0

OBAdd(kind) {
    global OBSel
    l := OBNew(kind), l.name := OBDefaultName(kind, OBLayers)
    if OBFree(kind) {                                ; a new free layer starts beside the bar, in view
        bar := OBEdBar()
        l.x := bar.w + 12, l.y := bar.h // 2 - l.h // 2
        if OBView = "screen"
            l.anchor := "screen"
    }
    OBChange(() => OBLayers.InsertAt(1, l))
    OBSel := 1
    OBEdRender()
    if kind = "image" || kind = "top" || kind = "bottom" || kind = "left" || kind = "right"
        OBChooseFile(l, "file")
    else if kind = "pixel"
        OBPixelOpen(l)
}

OBDelete(i) {
    global OBSel
    if i < 1 || i > OBLayers.Length
        return
    OBChange(() => OBLayers.RemoveAt(i))
    OBSel := Min(i, OBLayers.Length)
    OBEdRender()
}

OBPxOpen() => IsSet(OBPx) && DllCall("IsWindowVisible", "ptr", OBPx.Hwnd)

OBDuplicate(i) {
    global OBSel
    if i < 1 || i > OBLayers.Length
        return
    c := OBLayers[i].Clone(), c.name := OBDefaultName(c.kind, OBLayers)
    if OBFree(c.kind)
        c.x += 8, c.y += 8, c.fx += 0.005, c.fy += 0.005
    OBChange(() => OBLayers.InsertAt(i, c))
    OBSel := i
    OBEdRender()
}

OBMove(i, d) {
    global OBSel
    j := i + d
    if i < 1 || j < 1 || i > OBLayers.Length || j > OBLayers.Length
        return
    OBChange(() => (t := OBLayers[i], OBLayers[i] := OBLayers[j], OBLayers[j] := t))
    OBSel := j
    OBEdRender()
}

; ------------------------------------------------------------------ the bar and the canvas mapping
; the bar you edit over: always the game's default bar at its 1080p size (~30 x 346 inside, the user's
; screenshot 2026-11-30; user: no stand-in, always this bar). It sits where the real bar is (MANA BAR lines)
; so SCREEN view lines up, else at its usual spot. In game, layers follow the real bar.
global OBDefBarW := 30, OBDefBarH := 346
OBEdBar() {
    bar := OBBar(), c := OBClient()
    if IsObject(bar)
        return {x: bar.x, y: bar.y, w: OBDefBarW, h: OBDefBarH}     ; same top-left: layers sit as in game
    return {x: c.x + 22, y: c.y + c.h - 177 - OBDefBarH, w: OBDefBarW, h: OBDefBarH}
}

; scene (screen pixels) <-> canvas: {ox, oy, z, offx, offy, sw, sh}
OBMap() {
    c := OBClient()
    if OBView = "screen" {
        z := Min(OBC.w / c.w, OBC.h / c.h)
        return {ox: c.x, oy: c.y, z: z, offx: OBC.x + (OBC.w - c.w * z) / 2, offy: OBC.y + (OBC.h - c.h * z) / 2
            , sw: c.w, sh: c.h}
    }
    bar := OBEdBar(), z := OBZoom
    sw := Ceil(OBC.w / z) + 1, sh := Ceil(OBC.h / z) + 1
    return {ox: Round(bar.x + bar.w / 2 - OBC.w / (2 * z) + OBPanX), oy: Round(bar.y + bar.h / 2 - OBC.h / (2 * z) + OBPanY)
        , z: z, offx: OBC.x, offy: OBC.y, sw: sw, sh: sh}
}
OBToCanvas(m, x, y) => [m.offx + (x - m.ox) * m.z, m.offy + (y - m.oy) * m.z]
OBToScene(m, x, y) => [m.ox + (x - m.offx) / m.z, m.oy + (y - m.offy) / m.z]
OBInCanvas(x, y) => x >= OBC.x && x < OBC.x + OBC.w && y >= OBC.y && y < OBC.y + OBC.h

; a part's 4 corners and its rotate handle, in canvas pixels
OBHandles(m, pt) {
    cx := pt.x + pt.w / 2, cy := pt.y + pt.h / 2, r := pt.rot * 3.141592653589793 / 180
    pts := []
    for c in [[-1, -1], [1, -1], [1, 1], [-1, 1], [0, -1]] {
        lx := c[1] * pt.w / 2, ly := c[2] * pt.h / 2 - (c[1] = 0 ? 22 / m.z : 0)
        pts.Push(OBToCanvas(m, cx + lx * Cos(r) - ly * Sin(r), cy + lx * Sin(r) + ly * Cos(r)))
    }
    return pts                                       ; 1-4 corners (clockwise from top-left), 5 = rotate
}

; ------------------------------------------------------------------ drawing the window
OBEdRender() {
    global OBEdZones := Map(), OBEdNext := A_TickCount + 15
    if !OBEdOpen() && RLTPreviewFile = ""
        return
    bmp := RLTCanvas(OBEdW, OBEdH, &g)
    RLFrame(g, 0, 0, OBEdW, OBEdH)
    RLText(g, "MANA OVERLAY BUILDER", 18, 10, 300, 30, 18, RL.gold, 0)
    x := 330
    for b in [["view:bar", "BAR VIEW", 96, OBView = "bar"], ["view:screen", "SCREEN VIEW", 112, OBView = "screen"]
        , ["zoom:-", "−", 30, false], ["zoom:+", "+", 30, false], ["undo", "UNDO", 64, false], ["redo", "REDO", 64, false]
        , ["export", "EXPORT IMAGE", 116, false]] {
        if (b[1] = "zoom:-" || b[1] = "zoom:+") && OBView != "bar"
            continue
        OBEdZones[b[1]] := [x, 12, b[3], 28]
        RLBox(g, x, 12, b[3], 28, b[4] ? "selected" : OBEdHz = b[1] ? "hover" : "normal")
        RLText(g, b[2], x, 12, b[3], 28, 12, RL.ink)
        x += b[3] + 6
        if b[1] = "zoom:+"
            RLText(g, OBZoom "×", x - 98, 40, 60, 12, 10, 0xFFC9B79C)
    }
    OBEdZones["close"] := [OBEdW - 40, 12, 26, 26]
    RLText(g, "✕", OBEdW - 40, 12, 26, 26, 16, OBEdHz = "close" ? 0xFFFFFFFF : RL.gold)
    OBEdDrawList(g)
    OBEdDrawCanvas(g)
    OBEdDrawProps(g)
    RLTShow(bmp, g, OBEdPic)
}

OBEdDrawList(g) {
    global OBListTop
    x := OBL.x, w := OBL.w
    OBEdZones["add"] := [x, 52, w, 30]
    RLBox(g, x, 52, w, 30, OBEdHz = "add" ? "hover" : "normal")
    RLText(g, "ADD  ▾", x, 52, w, 30, 13, RL.ink)
    RLText(g, "LAYERS (top = in front)", x + 2, 86, w, 18, 11, RL.gold, 0)
    fit := (OBEdH - 12 - 108) // 32
    OBListTop := Max(0, Min(OBListTop, OBLayers.Length + 1 - fit))
    loop OBLayers.Length + 1 {
        i := A_Index - 1
        if i < OBListTop || i >= OBListTop + fit
            continue
        y := 108 + (i - OBListTop) * 32
        sel := OBSel = i
        OBEdZones["row:" i] := [x, y, w - 78, 30]      ; (not over its buttons: zones are looked up by name)
        RLBox(g, x, y, w, 30, sel ? "selected" : OBEdHz = "row:" i ? "hover" : "normal")
        hid := i ? OBLayers[i].hidden : OBDynHidden
        RLText(g, i ? OBLayers[i].name : "DYNAMIC PARTS", x + 10, y, w - 96, 30, 12, hid ? RL.disText : RL.ink, 0)
        bx := x + w - 76
        for b in i ? ["vis", "up", "dn"] : ["vis"] {   ; the eye shows / hides it (user, 2026-11-30)
            z := b ":" i
            OBEdZones[z] := [bx, y + 4, 22, 22]
            RLBox(g, bx, y + 4, 22, 22, OBEdHz = z ? "hover" : "input")
            if b = "vis"
                RLPixelArt(g, hid ? OBEyeShut : OBEyeOpen, bx + 4, y + 11, 1, Map("K", RL.ink))
            else
                RLText(g, b = "up" ? "▲" : "▼", bx, y + 4, 22, 22, 11, RL.ink)
            bx += 24
        }
    }
    if IsObject(OBDrag) && OBDrag.mode = "reorder" {   ; the gold line where the layer will land
        t := OBDrag.to, ly := 108 + (t - OBListTop) * 32 + (t > OBDrag.from ? 30 : -2)
        RLChamfer(g, x, ly, w, 3, 0, RL.gold)
    }
    if OBLayers.Length + 1 > fit
        RLText(g, "The mouse wheel scrolls the list.", x, OBEdH - 30, w, 18, 10, 0xFFC9B79C, 0)
}

OBEdDrawCanvas(g) {
    m := OBMap(), bar := OBEdBar(), c := OBClient()
    DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", OBC.x, "int", OBC.y, "int", OBC.w, "int", OBC.h, "int", 0)
    hb := 0                                          ; see-through: a dark checkerboard (one hatch brush)
    DllCall("gdiplus\GdipCreateHatchBrush", "int", 50, "uint", 0xFF33271C, "uint", 0xFF2A1F14, "ptr*", &hb)
    DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", hb, "int", OBC.x, "int", OBC.y, "int", OBC.w, "int", OBC.h)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", hb)
    scene := RLTCanvas(m.sw, m.sh, &sg, 0)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", sg, "int", 5)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", sg, "int", 4)
    if OBView = "screen" && OBShot
        DllCall("gdiplus\GdipDrawImageRectI", "ptr", sg, "ptr", OBShot, "int", 0, "int", 0, "int", c.w, "int", c.h)
    ; the guide: the default mana bar, see-through (user, 2026-11-30)
    OBDrawGuide(sg, bar.x - m.ox, bar.y - m.oy, bar.w, bar.h, 75)
    i := OBLayers.Length
    while i >= 1
        OBDrawLayer(sg, OBLayers[i], bar, c, m.ox, m.oy), i--
    if OBView = "bar" && !OBDynHidden                ; a sample spell's ranges, brackets and fills on top
        DMDrawItems(sg, DMLayout(bar, 55, {name: "Ignis", reg: [85, 100], snap: [50, 60]}, true), m.ox, m.oy, "Ignis", bar)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", sg)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", OBView = "bar" ? 5 : 7)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", scene, "int", Round(m.offx), "int", Round(m.offy)
        , "int", Round(m.sw * m.z), "int", Round(m.sh * m.z))
    DllCall("gdiplus\GdipDisposeImage", "ptr", scene)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5)
    ; the selection: an outline, the rotate handle (any layer; the selected tick / label), corner handles (free layers)
    if OBSel >= 1 && OBSel <= OBLayers.Length {
        l := OBLayers[OBSel], rp := OBRotPart(l, bar, c)
        for pt in OBParts(l, bar, c) {
            hs := OBHandles(m, pt)
            mark := l.kind = "ticks" || l.kind = "numbers" ? pt.p = OBTickSel : true
            pen := 0
            DllCall("gdiplus\GdipCreatePen1", "uint", mark ? 0xFFFFDDA2 : 0x80FFDDA2, "float", mark ? 2 : 1, "int", 2, "ptr*", &pen)
            loop 4
                a := hs[A_Index], b := hs[Mod(A_Index, 4) + 1]
                , DllCall("gdiplus\GdipDrawLine", "ptr", g, "ptr", pen, "float", a[1], "float", a[2], "float", b[1], "float", b[2])
            if OBFree(l.kind)
                loop 4
                    RLChamfer(g, hs[A_Index][1] - 4, hs[A_Index][2] - 4, 9, 9, 0, RL.dark)
                    , RLChamfer(g, hs[A_Index][1] - 3, hs[A_Index][2] - 3, 7, 7, 0, RL.fill)
            if IsObject(rp) && pt.x = rp.x && pt.y = rp.y && pt.w = rp.w {
                top := [(hs[1][1] + hs[2][1]) / 2, (hs[1][2] + hs[2][2]) / 2]
                DllCall("gdiplus\GdipDrawLine", "ptr", g, "ptr", pen, "float", top[1], "float", top[2], "float", hs[5][1], "float", hs[5][2])
                RLChamfer(g, hs[5][1] - 5, hs[5][2] - 5, 11, 11, 3, RL.dark)
                RLChamfer(g, hs[5][1] - 4, hs[5][2] - 4, 9, 9, 2, RL.gold)
            }
            DllCall("gdiplus\GdipDeletePen", "ptr", pen)
        }
    }
    DllCall("gdiplus\GdipResetClip", "ptr", g)
    tip := OBView = "bar" ? "Ctrl+wheel zooms · drag empty space or the wheel to pan" : "The whole Roblox window"
        . (OBShot ? "" : " (no snapshot: click SCREEN VIEW again with Roblox open)")
    RLText(g, tip, OBC.x, OBEdH - 12 - 2, OBC.w, 12, 10, 0xFFC9B79C, 0)
}

; ------------------------------------------------------------------ properties
; a property row: [key, label, type, options]; types: text num pct angle file color outline choice bool btn
OBPropList(l) {
    ; rows: [key, label, type, options]. Grouped under headings (user, 2026-11-30: make it clear what changes the
    ; whole layer and what changes one tick / label; a LOOK switch instead of picture and colour at once)
    common := [["name", "NAME", "text"], ["hidden", "SHOWN", "shown"], ["alpha", "OPACITY %", "pct"]]
    rows := []
    Add(list*) {
        for r in list
            rows.Push(r)
    }
    switch l.kind {
        case "ticks", "numbers":
            t := l.kind = "ticks"
            if t && OBTickSel = 0                     ; (0 % is a label, not a tick)
                OBSetTick(10)
            k := (t ? "t" : "n") OBTickSel "_"
            Add(["", t ? "WHICH TICK (or click one on the bar)" : "WHICH LABEL (or click one on the bar)", "head"]
                , t ? ["", "", "tickrow", [10, 20, 30, 40, 50]] : ["", "", "tickrow", [0, 10, 20, 30, 40, 50]]
                , t ? ["", "", "tickrow", [60, 70, 80, 90, 100]] : ["", "", "tickrow", [60, 70, 80, 90, 100]])
            Add(["", (t ? "THIS TICK: " : "THIS LABEL: ") OBTickSel " %", "head"], [k "on", "SHOWN", "bool"])
            if t {
                Add([k "mode", "LOOK", "switch", [["color", "COLOUR"], ["image", "PICTURE"]]])
                if l.%k "mode"% = "image"
                    Add([k "file", "PICTURE", "file"])
                else
                    Add([k "color", "COLOUR", "color"], [k "len", "LENGTH %", "num"], [k "thick", "THICKNESS", "num"])
                Add([k "alpha", "OPACITY %", "pct"], [k "dx", "MOVE X", "num"], [k "dy", "MOVE Y", "num"], [k "rot", "ANGLE °", "angle"]
                    , ["", "COPY THIS LOOK TO EVERY TICK", "btn", "tickall"])
                Add(["", "ALL TICKS (THE WHOLE LAYER)", "head"], common*)
                Add(["dx", "MOVE ALL X", "num"], ["dy", "MOVE ALL Y", "num"], ["sw", "STRETCH ALL W %", "num"]
                    , ["sh", "STRETCH ALL H %", "num"])
            } else {
                Add([k "mode", "LOOK", "switch", [["text", "TEXT"], ["image", "PICTURE"]]])
                Add(l.%k "mode"% = "image" ? [k "file", "PICTURE", "file"] : [k "text", "TEXT", "text"])
                Add(["", "ALL LABELS (THE WHOLE LAYER)", "head"], common*)
                Add(["side", "SIDE", "switch", [["L", "LEFT"], ["R", "RIGHT"]]], ["gap", "GAP", "num"])
                Add(["", "TEXT LOOK (ALL TEXT LABELS)", "head"], ["font", "FONT", "font"], ["size", "FONT SIZE", "num"], ["color", "COLOUR", "color"]
                    , ["outline", "OUTLINE", "outline"])
                Add(["", "PLACE", "head"], ["dx", "MOVE ALL X", "num"], ["dy", "MOVE ALL Y", "num"], ["sw", "STRETCH ALL W %", "num"]
                    , ["sh", "STRETCH ALL H %", "num"], ["rot", "ANGLE ° (EACH)", "angle"])
            }
            return rows
    }
    Add(["", "LAYER", "head"], common*)
    if OBMaskable(l.kind)
        Add(["mask", "KEEP BAR CLEAR", "bool"])
    Add(["", "PLACE", "head"])
    if OBFree(l.kind) {
        Add(["anchor", "STICKS TO", "switch", [["bar", "BAR"], ["screen", "SCREEN"]]])
        if l.anchor = "screen"
            Add(["fx", "X (% of window)", "frac"], ["fy", "Y (% of window)", "frac"])
        else
            Add(["x", "X (from bar)", "num"], ["y", "Y (from bar)", "num"])
        Add(["w", "WIDTH", "num"], ["h", "HEIGHT", "num"], ["rot", "ANGLE °", "angle"])
    } else
        Add(["dx", "MOVE X", "num"], ["dy", "MOVE Y", "num"], ["rot", "ANGLE °", "angle"])
    if l.kind = "range"
        Add(["", "RANGE", "head"], ["from", "FROM %", "num"], ["to", "TO %", "num"])
    Add(["", "LOOK", "head"])
    switch l.kind {
        case "image":
            Add(["file", "PICTURE", "file"], ["", "ORIGINAL SIZE", "btn", "origsize"])
        case "pixel":
            Add(["", "DRAW / EDIT", "btn", "pixel"], ["", "ORIGINAL SIZE", "btn", "origsize"])
        case "text":
            Add(["text", "TEXT", "text"], ["font", "FONT", "font"], ["size", "FONT SIZE", "num"], ["color", "COLOUR", "color"]
                , ["outline", "OUTLINE", "outline"], ["bold", "BOLD", "bool"])
        case "shape":
            Add(["shape", "SHAPE", "choice", ["box", "frame", "line", "circle", "ring"]], ["color", "COLOUR", "color"]
                , ["thick", "THICKNESS", "num"])
        case "top", "bottom":
            Add(["file", "PICTURE", "file"], ["stretch", "BAR WIDTH", "bool"])
        case "left", "right":
            Add(["file", "PICTURE", "file"])
        case "deframe":
            Add(["color", "COLOUR", "tint"])              ; ORIGINAL = its own colours
        case "range":
            Add(["fill", "FILL WITH", "switch", [["color", "COLOUR"], ["image", "PICTURE"]]])
            Add(l.fill = "image" ? ["file", "PICTURE", "file"] : ["color", "COLOUR", "color"])
    }
    return rows
}
OBDynRows() => [["", "BRACKET PICTURES", "head"], ["SnapTop", "SNAP TOP", "bracket"], ["SnapBottom", "SNAP BOTTOM", "bracket"]
    , ["RegTop", "REGULAR TOP", "bracket"], ["RegBottom", "REGULAR BOTTOM", "bracket"]
    , ["", "REGULAR RANGE FILL", "head"], ["Reg", "FILL WITH", "dynfill"], ["Reg", "OPACITY %", "dynalpha"]
    , ["", "SNAP RANGE FILL", "head"], ["Snap", "FILL WITH", "dynfill"], ["Snap", "OPACITY %", "dynalpha"]
    , ["", "MOVE PARTS (or drag them on the canvas)", "head"]
    , ["SnapBr", "SNAP BRACKETS X", "dynoff", "dx"], ["SnapBr", "SNAP BRACKETS Y", "dynoff", "dy"]
    , ["RegBr", "REG. BRACKETS X", "dynoff", "dx"], ["RegBr", "REG. BRACKETS Y", "dynoff", "dy"]
    , ["Icon", "SPELL ICONS X", "dynoff", "dx"], ["Icon", "SPELL ICONS Y", "dynoff", "dy"]
    , ["Mark", "BOOK / CHECK X", "dynoff", "dx"], ["Mark", "BOOK / CHECK Y", "dynoff", "dy"]]

OBColorName(c) {
    for p in OBPalette
        if p[2] = c
            return p[1]
    return Format("#{:06X}", c & 0xFFFFFF)
}

OBPropValue(l, r) {
    switch r[3] {
        case "shown": return l.hidden ? "NO" : "YES"
        case "bool": return l.%r[1]% ? "YES" : "NO"
        case "file":
            f := l.%r[1]%
            return f = "" ? "NONE" : RegExReplace(f, "^.*\\")
        case "color": return OBColorName(l.%r[1]%)
        case "outline": return l.%r[1]% ? OBColorName(l.%r[1]%) : "NONE"
        case "tint": return l.HasOwnProp("grad") && l.grad != "" ? "GRADIENT" : l.%r[1]% ? OBColorName(l.%r[1]%) : "ORIGINAL"
        case "frac": return Round(l.%r[1]% * 100, 1)
        case "choice":
            v := l.%r[1]%
            return v = "L" ? "LEFT" : v = "R" ? "RIGHT" : StrUpper(v)
        case "tick": return OBTickSel " %"
        case "font": return l.%r[1]% = "RL" ? "RL (MENU FONT)" : StrUpper(l.%r[1]%)
        case "btn": return ""
        case "bracket":
            f := DMBr[r[1]]
            return f = "" ? "DEFAULT" : RegExReplace(f, "^.*\\")
        case "dynoff": return DMOff[r[1]].%r[4]%
        case "dynalpha": return OBFillAlpha[r[1]] (OBFillAlpha[r[1]] > OBCap ? " (shows " OBCap ")" : "")
        case "dynfill":
            v := OBFill[r[1]]
            return v = "" ? "NONE" : SubStr(v, 1, 6) = "color:" ? OBColorName(Integer(SubStr(v, 7))) : RegExReplace(SubStr(v, 7), "^.*\\")
        default: return l.%r[1]%
    }
}

OBRowH(r) => r[3] = "head" ? 26 : 30

OBEdDrawProps(g) {
    global OBPropTop
    x := OBR.x, w := OBR.w
    dyn := OBSel < 1 || OBSel > OBLayers.Length
    l := dyn ? "" : OBLayers[OBSel]
    RLText(g, dyn ? "DYNAMIC PARTS" : OBKindLabel(l.kind) ": " l.name, x, 52, w, 24, 15, RL.gold, 0)
    rows := dyn ? OBDynRows() : OBPropList(l)
    bottom := OBEdH - 12 - 150
    OBPropTop := Max(0, Min(OBPropTop, rows.Length - 1))
    y := 82, shown := 0
    for i, r in rows {
        if i <= OBPropTop
            continue
        if y + OBRowH(r) > bottom
            break
        shown := i
        switch r[3] {
            case "head":                              ; a heading with a copper line under it
                RLText(g, r[2], x, y + 4, w, 18, 12, RL.fill, 0)
                RLChamfer(g, x, y + 22, w, 1, 0, 0x80E6AB71)
            case "tickrow":                           ; which tick / label: 5 buttons a row
                bw := (w - 4 * (r[4].Length - 1)) // r[4].Length
                for j, p in r[4] {
                    z := "tk:" p, bx := x + (j - 1) * (bw + 4)
                    on := l.%(l.kind = "ticks" ? "t" : "n") p "_on"%
                    OBEdZones[z] := [bx, y, bw, 28]
                    RLBox(g, bx, y, bw, 28, p = OBTickSel ? "selected" : OBEdHz = z ? "hover" : "normal")
                    RLText(g, p "%", bx, y, bw, 28, 12, on ? RL.ink : RL.disText)
                }
            case "switch":                            ; a choice of 2-3 shown side by side
                RLText(g, r[2], x, y, 120, 28, 11, RL.gold, 0)
                n := r[4].Length, bw := (w - 124 - 4 * (n - 1)) // n
                for j, o in r[4] {
                    z := "sw:" i ":" j, bx := x + 124 + (j - 1) * (bw + 4)
                    OBEdZones[z] := [bx, y, bw, 28]
                    RLBox(g, bx, y, bw, 28, l.%r[1]% = o[1] ? "selected" : OBEdHz = z ? "hover" : "normal")
                    RLText(g, o[2], bx, y, bw, 28, 11, RL.ink)
                }
            case "btn":
                z := "p:" i
                OBEdZones[z] := [x, y, w, 28]
                RLBox(g, x, y, w, 28, OBEdHz = z ? "hover" : "normal")
                RLText(g, r[2], x, y, w, 28, 12, RL.ink)
            default:
                z := "p:" i
                RLText(g, r[2], x, y, 120, 28, 11, RL.gold, 0)
                bx := x + 124, bw := w - 124
                OBEdZones[z] := [bx, y, bw, 28]
                RLBox(g, bx, y, bw, 28, OBEdHz = z ? "hover" : "input")
                v := dyn ? OBPropValue({}, r) : OBPropValue(l, r)
                if r[3] = "tint" && v = "GRADIENT"
                    GRDrawStrip(g, GRParse(l.grad), bx + bw - 44, y + 7, 36, 14)
                else if r[3] = "color" || (r[3] = "outline" || r[3] = "tint") && l.%r[1]% || r[3] = "dynfill" && SubStr(OBFill[r[1]], 1, 6) = "color:"
                    RLChamfer(g, bx + bw - 24, y + 6, 16, 16, 0, r[3] = "dynfill" ? Integer(SubStr(OBFill[r[1]], 7)) : l.%r[1]%)
                RLText(g, v, bx + 8, y, bw - 36, 28, 12, RL.ink, 0)
        }
        y += OBRowH(r)
    }
    if shown < rows.Length || OBPropTop > 0
        RLText(g, "More below / above: the mouse wheel scrolls these.", x, bottom + 2, w, 16, 10, 0xFFC9B79C, 0)
    ; notes and the layer's buttons
    y := OBEdH - 12 - 130
    note := ""
    if dyn
        note := "Drag the sample brackets, icons or book on the bar to move them (in game too). Fills cover the "
            . "selected spell's range, see-through (default 40 %, at most " OBCap " %) so the mana reader still reads the bar."
    else if OBMasked(l)
        note := "KEEP BAR CLEAR is on: wherever you move it, the inside of the mana bar is cut out of it (not the frame)."
    else if OBCapped(l, OBEdBar(), OBClient())
        note := "It covers the bar, so it is shown at most " OBCap " % solid: the mana reader reads the game's bar through it."
    else if l.kind = "ticks" || l.kind = "numbers"
        note := "Drag one to move it" (l.kind = "ticks" ? "; Ctrl+drag moves every tick" : "s all") ". Solid ticks / numbers over the "
            . "bar are fine; very big ones can make the spell ranges flicker."
    else if !OBFree(l.kind)
        note := "Placed on the bar for you (MANA BAR lines): drag it, or MOVE X / Y, to nudge it."
    else
        note := "Drag to move · corners resize (Shift keeps the shape) · round handle rotates (Shift: 45° steps)."
    OBWrapText(g, note, x, y, w, 86, 11, 0xFFC9B79C)
    if !dyn
        for b in [["dup", "DUPLICATE", x, 140], ["del", "DELETE", x + 148, 140]] {
            OBEdZones[b[1]] := [b[3], OBEdH - 12 - 40, b[4], 32]
            RLBox(g, b[3], OBEdH - 12 - 40, b[4], 32, OBEdHz = b[1] ? "hover" : "normal")
            RLText(g, b[2], b[3], OBEdH - 12 - 40, b[4], 32, 13, RL.ink)
        }
}
; a property row was clicked; (sx, sy) = where on screen, for its dropdown
OBPropClick(i, sx, sy) {
    dyn := OBSel < 1 || OBSel > OBLayers.Length
    rows := dyn ? OBDynRows() : OBPropList(OBLayers[OBSel])
    if i > rows.Length
        return
    r := rows[i], key := r[1]
    if dyn {
        if r[3] = "bracket"
            return RLTDropdown(["CHOOSE PICTURE", "DEFAULT (" (SubStr(key, 1, 4) = "Snap" ? "ARROW" : "SWORD") ")"]
                , sx, sy, 220, (it) => (DMBracketPick(key, it), OBEdRender()), "")
        if r[3] = "dynoff"
            return RLTAsk(r[2] " (pixels)", DMOff[key].%r[4]%, (t) => IsNumber(t)
                ? (DMSetOff(key, r[4] = "dx" ? Number(t) : DMOff[key].dx, r[4] = "dy" ? Number(t) : DMOff[key].dy), OBEdRender()) : 0)
        if r[3] = "dynalpha"
            return RLTAsk(r[2], OBFillAlpha[key], (t) => IsNumber(t) ? (OBSetFillAlpha(key, Number(t)), OBEdRender()) : 0)
        return RLTDropdown(["NONE", "COLOUR", "PICTURE"], sx, sy, 200, OBDynFillPick.Bind(key), "")
    }
    l := OBLayers[OBSel]
    switch r[3] {
        case "text": RLTAsk(r[2], l.%key%, (t) => OBChange(() => l.%key% := t))
        case "num", "pct", "angle":
            RLTAsk(r[2] (r[3] = "angle" ? " (0-359)" : ""), l.%key%, (t) => IsNumber(t)
                ? OBChange(() => l.%key% := r[3] = "pct" ? Max(0, Min(100, Number(t))) : r[3] = "angle" ? OBSnapAngle(Number(t)) : Number(t)) : 0)
        case "frac":
            RLTAsk(r[2], Round(l.%key% * 100, 1), (t) => IsNumber(t) ? OBChange(() => l.%key% := Number(t) / 100) : 0)
        case "shown": OBChange(() => l.hidden := !l.hidden)
        case "bool": OBChange(() => l.%key% := !l.%key%)
        case "choice":
            names := []
            for o in r[4]
                names.Push(o = "L" ? "LEFT" : o = "R" ? "RIGHT" : StrUpper(o))
            RLTDropdown(names, sx, sy, 180, (it) => OBChange(key = "anchor" ? OBSetAnchor.Bind(l, r[4][OBIndexOf(names, it)])
                : () => l.%key% := r[4][OBIndexOf(names, it)]), OBPropValue(l, r))
        case "color", "outline", "tint":
            names := []
            for p in OBPalette
                names.Push(p[1])
            if r[3] != "color"
                names.InsertAt(1, r[3] = "tint" ? "ORIGINAL" : "NONE")
            names.Push("PICK FROM SCREEN", "CUSTOM…")
            if r[3] = "tint"
                names.InsertAt(2, "GRADIENT…")
            RLTDropdown(names, sx, sy, 180, OBColorPick.Bind(l, key), OBPropValue(l, r))
        case "file": OBChooseFile(l, key)
        case "font":
            names := ["RL (MENU FONT)"]
            for f in OBFonts
                if f != "RL"
                    names.Push(f)
            names.Push("OTHER…")
            RLTDropdown(names, sx, sy, 220, OBFontPick.Bind(l, key), OBPropValue(l, r))
        case "tick":
            names := []
            for p in OBPsOf(l)
                names.Push(p " %")
            RLTDropdown(names, sx, sy, 140, (it) => (OBSetTick(Integer(RegExReplace(it, "\D"))), OBEdRender()), OBTickSel " %")
        case "btn":
            switch r[4] {
                case "pixel": OBPixelOpen(l)
                case "origsize":
                    if l.file != "" && (BOPicSize(l.file, &w, &h), w)
                        OBChange(() => (l.w := w, l.h := h))
                case "tickall":
                    OBChange(OBTickAll.Bind(l))
            }
    }
}

; STICKS TO changed: the layer stays where it is on screen
OBSetAnchor(l, a) {
    if a = l.anchor
        return
    bar := OBEdBar(), c := OBClient()
    pt := OBParts(l, bar, c)[1]
    l.anchor := a
    if a = "screen"
        l.fx := (pt.x + pt.w / 2 - c.x) / c.w, l.fy := (pt.y + pt.h / 2 - c.y) / c.h
    else
        l.x := pt.x - bar.x, l.y := pt.y - bar.y
}

; a LOOK / SIDE / STICKS TO switch button
OBPropSwitch(i, j) {
    if OBSel < 1 || OBSel > OBLayers.Length
        return
    l := OBLayers[OBSel], rows := OBPropList(l)
    if i > rows.Length || rows[i][3] != "switch"
        return
    key := rows[i][1], v := rows[i][4][j][1]
    if key = "anchor"
        return OBChange(OBSetAnchor.Bind(l, v))
    OBChange(() => l.%key% := v)
}

; the part the rotate handle sits on: the selected tick / label, else the layer's (first) part
OBRotPart(l, bar, c) {
    parts := OBParts(l, bar, c)
    if !parts.Length
        return ""
    if l.kind = "ticks" || l.kind = "numbers" {
        for pt in parts
            if pt.p = OBTickSel
                return pt
        return ""
    }
    return parts[1]
}

OBFontPick(l, key, item) {
    if item = "OTHER…"
        return RLTAsk("Font name (any font installed on this PC)", l.%key% = "RL" ? "" : l.%key%
            , (t) => Trim(t) != "" ? OBChange(() => l.%key% := Trim(t)) : 0)
    f := item = "RL (MENU FONT)" ? "RL" : item
    OBChange(() => l.%key% := f)
}

OBSetTick(p) {
    global OBTickSel := p
}
OBIndexOf(arr, v) {
    for i, x in arr
        if x = v
            return i
    return 1
}

; the selected tick's look (picture, length, thickness, colour, opacity) for every tick
OBTickAll(l) {
    k := "t" OBTickSel "_"
    for p in OBTickPs
        for f in ["mode", "file", "w", "h", "len", "thick", "color", "alpha"]
            l.%"t" p "_" f% := l.%k f%
}

OBColorPick(l, key, item) {
    Put(c) => OBChange(OBPutColor.Bind(l, key, c))
    if item = "GRADIENT…"
        return OBGradient(l)
    if item = "NONE" || item = "ORIGINAL"
        return Put(0)
    if item = "PICK FROM SCREEN"
        return OBScreenPick(Put)
    if item = "CUSTOM…" {
        c := OBAskColor(l.%key% ? l.%key% : 0xFFE6AB71)
        return c ? Put(c) : 0
    }
    for p in OBPalette
        if p[1] = item
            return Put(p[2])
}
OBPutColor(l, key, c) {                              ; a plain colour replaces a gradient
    l.%key% := c
    if l.kind = "deframe"
        l.grad := ""
}

; DEF. FRAME's gradient: shown live on the canvas and the overlay; one undo step when it's done
OBGradient(l) {
    Live(text) {
        global OBLiveKey := ""
        x := OBSameLayer(l), x.grad := text
        MODraw(), OBEdRender()
    }
    old := l.grad
    Ended(text) {
        x := OBSameLayer(l), x.grad := old
        if text != old
            OBChange(() => x.grad := text)
        else
            MODraw(), OBEdRender()
    }
    GREdit(l.name, old, Live, Ended)
}
; the layer as it is in the list now (an undo rebuilds the list's objects)
OBSameLayer(l) {
    for x in OBLayers
        if x = l
            return x
    for x in OBLayers
        if x.kind = l.kind && x.name = l.name
            return x
    return l
}

OBDynFillPick(which, item) {
    if item = "NONE"
        OBSetFill(which, "")
    else if item = "COLOUR" {
        names := []
        for p in OBPalette
            names.Push(p[1])
        names.Push("PICK FROM SCREEN", "CUSTOM…")
        MouseGetPos &mx, &my
        return RLTDropdown(names, mx, my, 180, OBDynFillColor.Bind(which), "")
    } else {
        OBEd.Opt("+OwnDialogs")
        f := FileSelect(1, MODir "\overlays", "Choose the " (which = "Reg" ? "regular" : "snap") " range fill picture"
            , "Images (*.png; *.gif; *.jpg; *.jpeg; *.bmp)")
        if f = ""
            return
        OBSetFill(which, "image:" OBAdopt(f))
    }
    OBEdRender()
}
OBDynFillColor(which, item) {
    c := 0
    if item = "PICK FROM SCREEN"
        return OBScreenPick((c) => (OBSetFill(which, "color:" c), OBEdRender()))
    if item = "CUSTOM…"
        c := OBAskColor(0xFF9370DB)
    else
        for p in OBPalette
            if p[1] = item
                c := p[2]
    if c
        OBSetFill(which, "color:" c)
    OBEdRender()
}

; Windows' colour box over a window (the builder's by default); returns an ARGB colour (opaque) or 0
OBAskColor(cur, owner := 0) {
    static cust := Buffer(64, 0)
    cc := Buffer(9 * A_PtrSize, 0)
    NumPut("uint", cc.Size, cc, 0)
    NumPut("ptr", owner ? owner : OBEd.Hwnd, cc, A_PtrSize)
    NumPut("uint", ((cur & 0xFF) << 16) | (cur & 0xFF00) | ((cur >> 16) & 0xFF), cc, 3 * A_PtrSize)
    NumPut("ptr", cust.Ptr, cc, 4 * A_PtrSize)
    NumPut("uint", 0x3, cc, 5 * A_PtrSize)          ; CC_RGBINIT | CC_FULLOPEN
    if !DllCall("comdlg32\ChooseColorW", "ptr", cc)
        return 0
    v := NumGet(cc, 3 * A_PtrSize, "uint")
    return 0xFF000000 | ((v & 0xFF) << 16) | (v & 0xFF00) | ((v >> 16) & 0xFF)
}

; a picture for key ("file", or a tick's / number's "t50_file"): CHOOSE or NONE; its size is remembered
OBChooseFile(l, key) {
    MouseGetPos &mx, &my
    RLTDropdown(["CHOOSE PICTURE", "NONE"], mx, my, 200, OBChooseFilePick.Bind(l, key), "")
}
OBChooseFilePick(l, key, item) {
    sk := RegExReplace(key, "file$")                 ; "" or "t50_": where w / h go
    if item = "NONE"
        return OBChange(() => (l.%key% := "", sk != "" ? (l.%sk "w"% := 0, l.%sk "h"% := 0) : 0))
    OBEd.Opt("+OwnDialogs")
    f := FileSelect(1, MODir "\overlays", "Choose a picture", "Images (*.png; *.gif; *.jpg; *.jpeg; *.bmp)")
    if f = ""
        return
    f := OBAdopt(f)                                  ; a copy in the overlay's own folder
    BOPicSize(f, &w, &h)
    ; a tick's / label's picture also switches its LOOK to PICTURE
    OBChange(() => (l.%key% := f, w ? (l.%sk "w"% := w, l.%sk "h"% := h) : 0, sk != "" ? l.%sk "mode"% := "image" : 0))
}

; ------------------------------------------------------------------ mouse
OBEdXY(lParam, &x, &y) {
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
}

OBEdDown(wParam, lParam, msg, hwnd) {
    if hwnd != OBEd.Hwnd && hwnd != OBEdPic.Hwnd
        return
    OBEdXY(lParam, &x, &y)
    OBEdSink.Focus()
    if OBInCanvas(x, y) {
        OBCanvasDown(x, y, wParam & 4)
        return 0
    }
    for k, r in OBEdZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4] {
            ; a layer row: a drag moves it up / down the list (user, 2026-12-01), a click selects it
            if RegExMatch(k, "^row:(\d+)$", &m) && Integer(m[1]) >= 1 {
                pt := Buffer(8)
                DllCall("GetCursorPos", "ptr", pt)
                if DllCall("DragDetect", "ptr", OBEd.Hwnd, "int64", NumGet(pt, 0, "int64")) {
                    global OBDrag := {mode: "reorder", from: Integer(m[1]), to: Integer(m[1]), sx: x, sy: y, before: OBSnap()}
                    global OBSel := Integer(m[1])
                    DllCall("SetCapture", "ptr", OBEd.Hwnd)
                    OBEdRender()
                    return 0
                }
            }
            WinGetPos &wx, &wy, , , OBEd
            SetTimer(OBEdZone.Bind(k, wx + r[1], wy + r[2] + r[4]), -1)
            return 0
        }
    if y < 48
        PostMessage 0xA1, 2, , , OBEd                ; drag the window by its title
    return 0
}

OBEdZone(z, sx, sy) {
    global OBView, OBZoom, OBSel, OBShot, OBPropTop
    p := StrSplit(z, ":")
    switch p[1] {
        case "close": return OBCloseEditor()
        case "add":
            names := []
            for k in OBKinds
                names.Push(k[2])
            return RLTDropdown(names, sx, sy, OBL.w, (it) => OBAdd(OBKinds[OBIndexOf(names, it)][1]), "")
        case "view":
            OBView := p[2]
            if OBView = "screen"
                OBTakeShot()
        case "zoom": OBZoom := Max(1, Min(8, OBZoom + (p[2] = "+" ? 1 : -1)))
        case "undo": return OBUndo()
        case "export": return OBExportImage()
        case "redo": return OBRedo()
        case "row": OBSel := Integer(p[2]), OBPropTop := 0
        case "vis":
            if p[2] = "0"
                OBSetDynHidden(!OBDynHidden)
            else
                l := OBLayers[Integer(p[2])], OBChange(() => l.hidden := !l.hidden)
        case "up": return OBMove(Integer(p[2]), -1)
        case "dn": return OBMove(Integer(p[2]), 1)
        case "dup": return OBDuplicate(OBSel)
        case "del": return OBDelete(OBSel)
        case "p": return OBPropClick(Integer(p[2]), sx, sy)
        case "tk": OBSetTick(Integer(p[2]))
        case "sw": return OBPropSwitch(Integer(p[2]), Integer(p[3]))
    }
    OBEdRender()
}

; a snapshot of the game for SCREEN view (our windows hidden for a moment)
OBTakeShot() {
    global OBShot
    c := OBClient()
    if OBShot
        DllCall("gdiplus\GdipDisposeImage", "ptr", OBShot), OBShot := ""
    if !WinExist("ahk_group Roblox")
        return
    OBEd.Hide(), RLTOverlayHide(MOWin), OBHideLive()
    Sleep 150
    OBShot := CaptureBitmap(c.x, c.y, c.w, c.h)
    OBEd.Show("NA")
    RLTFront(OBEd, true)
    global OBLiveKey := ""
    MODraw()
}

OBCanvasDown(x, y, shift) {
    global OBDrag, OBSel, OBTickSel
    m := OBMap(), bar := OBEdBar(), c := OBClient()
    s := OBToScene(m, x, y)
    before := OBSnap()
    ; a handle of the selected layer? (rotate: any layer; resize corners: free layers)
    if OBSel >= 1 && OBSel <= OBLayers.Length && IsObject(pt := OBRotPart(l := OBLayers[OBSel], bar, c)) {
        hs := OBHandles(m, pt)
        for i, h in hs
            if (i = 5 || OBFree(l.kind)) && Abs(x - h[1]) <= 7 && Abs(y - h[2]) <= 7 {
                OBDrag := {mode: i = 5 ? "rotate" : "resize", corner: i, l: l, l0: l.Clone(), pt0: pt, sx: x, sy: y, before: before
                    , p: l.kind = "ticks" ? pt.p : ""}
                return DllCall("SetCapture", "ptr", OBEd.Hwnd)
            }
    }
    pad := Max(2, 4 / m.z)
    ; DYNAMIC PARTS selected: the sample spell's brackets / icons / book can be dragged (user, 2026-11-30)
    if OBSel = 0 && OBView = "bar" && !OBDynHidden {
        items := DMLayout(bar, 55, {name: "Ignis", reg: [85, 100], snap: [50, 60]}, true)
        DMShift(items)
        i := items.Length
        while i >= 1 {
            it := items[i--]
            if (k := DMPartKey(it)) = ""
                continue
            r := DMPartRect(it)
            if s[1] >= r.x - pad && s[1] < r.x + r.w + pad && s[2] >= r.y - pad && s[2] < r.y + r.h + pad {
                OBDrag := {mode: "dyn", key: k, dx0: DMOff[k].dx, dy0: DMOff[k].dy, sx: x, sy: y, before: before}
                return DllCall("SetCapture", "ptr", OBEd.Hwnd)
            }
        }
    }
    ; the front-most layer under the mouse (thin parts get a few pixels of slack)
    for i, l in OBLayers {
        if l.hidden
            continue
        for pt in OBParts(l, bar, c)
            if OBHit({x: pt.x - pad, y: pt.y - pad, w: pt.w + 2 * pad, h: pt.h + 2 * pad, rot: pt.rot}, s[1], s[2]) {
                OBSel := i
                if pt.HasOwnProp("p")
                    OBTickSel := pt.p
                ; a tick moves by itself; Ctrl+drag moves every tick (user, 2026-11-30)
                OBDrag := {mode: "move", l: l, l0: l.Clone(), p: l.kind = "ticks" && pt.HasOwnProp("p") && !GetKeyState("Ctrl") ? pt.p : ""
                    , sx: x, sy: y, before: before}
                DllCall("SetCapture", "ptr", OBEd.Hwnd)
                return OBEdRender()
            }
    }
    if OBView = "bar"                                ; empty space: pan
        OBDrag := {mode: "pan", px: OBPanX, py: OBPanY, sx: x, sy: y, before: before}, DllCall("SetCapture", "ptr", OBEd.Hwnd)
}

OBEdMove(wParam, lParam, msg, hwnd) {
    global OBEdHz
    if hwnd != OBEd.Hwnd && hwnd != OBEdPic.Hwnd
        return
    OBEdXY(lParam, &x, &y)
    if IsObject(OBDrag) && !(wParam & 1) && OBDrag.mode != "" {     ; the button came up elsewhere: end it
        OBEdUp(wParam, lParam, 0x202, OBEd.Hwnd)
        return 0
    }
    if IsObject(OBDrag) {
        OBDragTo(x, y, wParam & 4)
        return 0
    }
    hz := ""
    for k, r in OBEdZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4]
            hz := k
    if hz != OBEdHz
        OBEdHz := hz, OBEdRender()
}

OBDragTo(x, y, shift) {
    global OBPanX, OBPanY, OBLiveNext
    d := OBDrag, m := OBMap(), c := OBClient()
    dx := Round((x - d.sx) / m.z), dy := Round((y - d.sy) / m.z)
    switch d.mode {
        case "dyn":                                   ; a dynamic part: its offset (saved on release)
            DMSetOff(d.key, d.dx0 + dx, d.dy0 + dy, false)
        case "reorder":                               ; where the dragged layer would go
            d.to := Max(1, Min(OBLayers.Length, (y - 108) // 32 + OBListTop))
            return OBEdRender()
        case "pan":
            OBPanX := d.px - (x - d.sx) / m.z, OBPanY := d.py - (y - d.sy) / m.z
        case "move":
            l := d.l, l0 := d.l0
            if OBFree(l.kind) {
                if l.anchor = "screen"
                    l.fx := l0.fx + dx / c.w, l.fy := l0.fy + dy / c.h
                else
                    l.x := l0.x + dx, l.y := l0.y + dy
            } else if d.p != "" {                     ; one tick moves by itself
                k := "t" d.p "_"
                l.%k "dx"% := l0.%k "dx"% + dx, l.%k "dy"% := l0.%k "dy"% + dy
            } else
                l.dx := l0.dx + dx, l.dy := l0.dy + dy
        case "rotate":
            pt := d.pt0, cc := OBToCanvas(m, pt.x + pt.w / 2, pt.y + pt.h / 2)
            a := OBSnapAngle(OBAngle(cc[1], cc[2], x, y), shift)
            if d.p != ""                              ; one tick turns by itself
                d.l.%"t" d.p "_rot"% := a
            else
                d.l.rot := a
        case "resize":
            l := d.l, l0 := d.l0, pt := d.pt0
            sgx := d.corner = 2 || d.corner = 3 ? 1 : -1, sgy := d.corner >= 3 ? 1 : -1
            r := l0.rot * 3.141592653589793 / 180
            mx := (x - d.sx) / m.z, my := (y - d.sy) / m.z
            lx := mx * Cos(r) + my * Sin(r), ly := -mx * Sin(r) + my * Cos(r)   ; the mouse move along the layer
            w := Max(2, l0.w + sgx * lx), h := Max(2, l0.h + sgy * ly)
            if shift {                                ; keep the shape
                f := Max(w / l0.w, h / l0.h), w := Max(2, l0.w * f), h := Max(2, l0.h * f)
            }
            w := Round(w), h := Round(h)
            ox := sgx * (w - l0.w) / 2, oy := sgy * (h - l0.h) / 2  ; the centre moves half the growth
            cx := pt.x + pt.w / 2 + ox * Cos(r) - oy * Sin(r), cy := pt.y + pt.h / 2 + ox * Sin(r) + oy * Cos(r)
            l.w := w, l.h := h
            if l.anchor = "screen"
                l.fx := (cx - c.x) / c.w, l.fy := (cy - c.y) / c.h
            else {
                bar := OBEdBar()
                l.x := Round(cx - w / 2 - bar.x), l.y := Round(cy - h / 2 - bar.y)
            }
    }
    if A_TickCount >= OBEdNext
        OBEdRender()
    if d.mode != "pan" && A_TickCount >= OBLiveNext {
        global OBLiveKey := ""
        OBLiveNext := A_TickCount + 40
        MODraw()
    }
}

OBEdUp(wParam, lParam, msg, hwnd) {
    global OBDrag
    if !IsObject(OBDrag) || hwnd != OBEd.Hwnd && hwnd != OBEdPic.Hwnd
        return
    d := OBDrag, OBDrag := ""
    DllCall("ReleaseCapture")
    if d.mode = "dyn" {
        DMSetOff(d.key, DMOff[d.key].dx, DMOff[d.key].dy)
        return (OBEdRender(), 0)
    }
    if d.mode = "reorder" {
        if d.to != d.from {
            global OBSel := d.to
            OBChange(() => OBLayers.InsertAt(d.to, OBLayers.RemoveAt(d.from)))
        } else
            OBEdRender()
        return 0
    }
    if d.mode != "pan" && OBSnap() != d.before {
        OBHist.Push(d.before)
        OBAfterChange()
    } else
        OBEdRender()
    return 0
}

OBEdWheel(wParam, lParam, msg, hwnd) {
    global OBZoom, OBPanX, OBPanY, OBListTop, OBPropTop
    if hwnd != OBEd.Hwnd && hwnd != OBEdPic.Hwnd
        return
    up := (wParam << 32 >> 48) > 0
    MouseGetPos &mx, &my
    WinGetPos &wx, &wy, , , OBEd
    x := mx - wx, y := my - wy
    if OBInCanvas(x, y) {
        if OBView != "bar"
            return 0
        if GetKeyState("Ctrl")
            OBZoom := Max(1, Min(8, OBZoom + (up ? 1 : -1)))
        else if GetKeyState("Shift")
            OBPanX += (up ? -40 : 40) / OBZoom
        else
            OBPanY += (up ? -40 : 40) / OBZoom
    } else if x < OBC.x
        OBListTop := Max(0, OBListTop + (up ? -1 : 1))
    else if x >= OBR.x
        OBPropTop := Max(0, OBPropTop + (up ? -1 : 1))
    OBEdRender()
    return 0
}

OBEdKey(wParam, lParam, msg, hwnd) {
    if !OBEdOpen() || !WinActive("ahk_id " OBEd.Hwnd)
        return
    ctrl := GetKeyState("Ctrl"), shift := GetKeyState("Shift")
    switch wParam {
        case 0x1B: SetTimer(RLTP(OBCloseEditor), -1)
        case 0x5A: if ctrl
                SetTimer(RLTP(OBUndo), -1)
        case 0x59: if ctrl
                SetTimer(RLTP(OBRedo), -1)
        case 0x44: if ctrl
                SetTimer(() => OBDuplicate(OBSel), -1)
        case 0x2E: SetTimer(() => OBDelete(OBSel), -1)
        case 0x25, 0x26, 0x27, 0x28:
            n := shift ? 10 : 1
            dx := wParam = 0x25 ? -n : wParam = 0x27 ? n : 0, dy := wParam = 0x26 ? -n : wParam = 0x28 ? n : 0
            SetTimer(OBNudge.Bind(dx, dy), -1)
        default: return
    }
    return 0
}

OBNudge(dx, dy) {
    if OBSel < 1 || OBSel > OBLayers.Length
        return
    l := OBLayers[OBSel], c := OBClient()
    if OBFree(l.kind)
        OBChange(() => l.anchor = "screen" ? (l.fx += dx / c.w, l.fy += dy / c.h) : (l.x += dx, l.y += dy))
    else
        OBChange(() => (l.dx += dx, l.dy += dy))
}
