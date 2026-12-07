; ============================================================================
;  OBPixel - the pixel-art editor for a PIXEL ART layer (Mana Overlay Builder). Draw on a grid (up to 512 x 512,
;  user 2026-11-30) with PENCIL, ERASER, FILL and PICK, in the RL colours, any colour, or a colour picked from
;  anywhere on the screen (OBScreenPick.ahk); SAVE writes a PNG to features\ManaOverlay\art\ and the layer shows
;  it (pixel-sharp). Opening it again loads the PNG back.
;  The picture is one 32-bit buffer (OBPxBuf) drawn as one scaled image, so big grids stay quick.
;  Mouse: left paints (the pencil draws a line between moves), the wheel zooms around the mouse, right-drag pans.
;  Painting and panning use SetCapture + mouse messages, like the builder's canvas (no LButton hotkey).
; ============================================================================

global OBPxW := 700, OBPxH := 620, OBPxGrid := {x: 16, y: 56, w: 528, h: 528}, OBPxMax := 512
global OBPx := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Pixel art")
OBPx.BackColor := "2A1F14", OBPx.MarginX := 0, OBPx.MarginY := 0
global OBPxSink := OBPx.AddButton("x-300 y-300 w10 h10")
global OBPxPic := OBPx.AddPicture("x0 y0 w" OBPxW " h" OBPxH " +0xE")
DllCall("SetWindowPos", "ptr", OBPxPic.Hwnd, "ptr", 1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
global OBPxCols := 16, OBPxRows := 16, OBPxBuf := Buffer(16 * 16 * 4, 0), OBPxTool := "pencil", OBPxColor := 0xFFE6AB71
global OBPxLayer := "", OBPxZones := Map(), OBPxPainting := false, OBPxDirty := false, OBPxLast := ""
global OBPxZoom := 32, OBPxPanX := 0, OBPxPanY := 0, OBPxPanning := "", OBPxNext := 0
global OBPxZooms := [1, 2, 3, 4, 6, 8, 12, 16, 24, 32, 48]
OnMessage(0x201, OBPxDown)
OnMessage(0x200, OBPxMove)
OnMessage(0x202, OBPxUp)
OnMessage(0x204, OBPxRDown)
OnMessage(0x205, OBPxRUp)
OnMessage(0x20A, OBPxWheel)

OBPxGet(x, y) => NumGet(OBPxBuf, (y * OBPxCols + x) * 4, "uint")
OBPxSet(x, y, c) => NumPut("uint", c, OBPxBuf, (y * OBPxCols + x) * 4)

OBPixelOpen(l) {
    global OBPxLayer := l, OBPxDirty := false
    OBPxLoad(l.file)
    OBPxFit()
    WinGetPos &ex, &ey, , , OBEd
    OBPx.Show("x" (ex + 220) " y" (ey + 40) " w" OBPxW " h" OBPxH)
    DllCall("SetWindowRgn", "ptr", OBPx.Hwnd, "ptr", RLRgn(0, 0, OBPxW, OBPxH), "int", 1)
    RLTFront(OBPx, true)
    OBPxSink.Focus()
    OBPxRender()
}

; the whole picture in view, as big as fits
OBPxFit() {
    global OBPxZoom := 1, OBPxPanX := 0, OBPxPanY := 0
    for z in OBPxZooms
        if z * Max(OBPxCols, OBPxRows) <= OBPxGrid.w
            OBPxZoom := z
    OBPxPanX := -(OBPxGrid.w / OBPxZoom - OBPxCols) / 2, OBPxPanY := -(OBPxGrid.h / OBPxZoom - OBPxRows) / 2
}

; save: write the PNG and point the layer at it
OBPixelClose(save) {
    global OBPxPainting := false, OBPxPanning := ""
    DllCall("ReleaseCapture")
    if save && IsObject(OBPxLayer) {
        l := OBPxFindLayer(OBPxLayer)
        f := OBPxNewFile(l.name)                     ; a new file each SAVE: undo keeps the old picture, and a
        if OBPxSave(f) {                             ; duplicated layer never shares one
            first := l.file = "", k := OBPxCols <= 64 && OBPxRows <= 64 ? 2 : 1
            OBChange(() => (l.file := f, first ? (l.w := OBPxCols * k, l.h := OBPxRows * k) : 0))
        } else
            MsgBox "The picture couldn't be saved to " f ".", "Pixel art", "Owner" OBPx.Hwnd
    }
    OBPx.Hide()
    if OBEdOpen()
        RLTFront(OBEd, true), OBEdRender()
}

; the layer being drawn, as it is in the list now (an undo / redo rebuilds the list's objects)
OBPxFindLayer(l) {
    for x in OBLayers
        if x = l
            return x
    for x in OBLayers
        if x.kind = "pixel" && x.name = l.name
            return x
    return l
}

OBPxNewFile(name) {
    DirCreate MODir "\art"
    base := RegExReplace(name, "[^\w -]", "")
    base := base = "" ? "pixel" : base, f := MODir "\art\" base ".png", n := 2
    while FileExist(f)
        f := MODir "\art\" base " " n++ ".png"
    return f
}

; the grid from a PNG (up to 512 x 512: a bigger picture keeps its top-left part), or an empty 16 x 16
OBPxLoad(file) {
    global OBPxCols, OBPxRows, OBPxBuf
    if file != "" && FileExist(file) {
        b := 0
        DllCall("gdiplus\GdipCreateBitmapFromFile", "wstr", file, "ptr*", &b)
        if b {
            w := 0, h := 0
            DllCall("gdiplus\GdipGetImageWidth", "ptr", b, "uint*", &w)
            DllCall("gdiplus\GdipGetImageHeight", "ptr", b, "uint*", &h)
            OBPxCols := Max(1, Min(OBPxMax, w)), OBPxRows := Max(1, Min(OBPxMax, h))
            OBPxBuf := Buffer(OBPxCols * OBPxRows * 4, 0)
            rc := Buffer(16, 0), bd := Buffer(16 + 2 * A_PtrSize, 0)
            NumPut("int", 0, "int", 0, "int", OBPxCols, "int", OBPxRows, rc)
            if !DllCall("gdiplus\GdipBitmapLockBits", "ptr", b, "ptr", rc, "uint", 1, "int", 0x26200A, "ptr", bd) {
                stride := NumGet(bd, 8, "int"), scan := NumGet(bd, 16, "ptr")
                loop OBPxRows
                    DllCall("RtlMoveMemory", "ptr", OBPxBuf.Ptr + (A_Index - 1) * OBPxCols * 4
                        , "ptr", scan + (A_Index - 1) * stride, "uptr", OBPxCols * 4)
                DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", b, "ptr", bd)
            }
            DllCall("gdiplus\GdipDisposeImage", "ptr", b)
            return
        }
    }
    OBPxCols := 16, OBPxRows := 16, OBPxBuf := Buffer(16 * 16 * 4, 0)
}

; a GDI+ bitmap over the buffer (dispose it before the buffer changes)
OBPxBitmap() {
    b := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", OBPxCols, "int", OBPxRows, "int", OBPxCols * 4, "int", 0x26200A
        , "ptr", OBPxBuf.Ptr, "ptr*", &b)
    return b
}

OBPxSave(file) {
    Critical                                         ; no redraw may load the file half-way
    if BOAnims.Has(file) {                           ; the overlay holds the old one open: let it go first
        try DllCall("gdiplus\GdipDisposeImage", "ptr", BOAnims[file].img)
        BOAnims.Delete(file)
    }
    b := OBPxBitmap()
    clsid := Buffer(16)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)   ; PNG
    r := DllCall("gdiplus\GdipSaveImageToFile", "ptr", b, "wstr", file, "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    return r = 0
}

OBPxRender() {
    global OBPxZones := Map(), OBPxNext := A_TickCount + 15
    if !DllCall("IsWindowVisible", "ptr", OBPx.Hwnd) && RLTPreviewFile = ""
        return
    bmp := RLTCanvas(OBPxW, OBPxH, &g)
    RLFrame(g, 0, 0, OBPxW, OBPxH)
    RLText(g, "PIXEL ART" (IsObject(OBPxLayer) ? ": " OBPxLayer.name : ""), 18, 10, 500, 30, 18, RL.gold, 0)
    RLText(g, OBPxCols " × " OBPxRows "   ·   zoom " OBPxZoom "×", 18, 36, 300, 16, 11, 0xFFC9B79C, 0)
    ; the picture on a checkerboard (see-through), clipped to the grid area
    GA := OBPxGrid, cs := OBPxZoom
    RLChamfer(g, GA.x - 1, GA.y - 1, GA.w + 2, GA.h + 2, 0, RL.dark)
    DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", GA.x, "int", GA.y, "int", GA.w, "int", GA.h, "int", 0)
    px := Round(GA.x - OBPxPanX * cs), py := Round(GA.y - OBPxPanY * cs)
    hb := 0
    DllCall("gdiplus\GdipCreateHatchBrush", "int", 50, "uint", 0xFF4A3B2C, "uint", 0xFF3A2D20, "ptr*", &hb)
    DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", hb, "int", px, "int", py, "int", OBPxCols * cs, "int", OBPxRows * cs)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", hb)
    b := OBPxBitmap()
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", b, "int", px, "int", py, "int", OBPxCols * cs, "int", OBPxRows * cs)
    DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    if cs >= 8 {                                     ; grid lines, only the ones in view
        x0 := Max(0, Floor(OBPxPanX)), x1 := Min(OBPxCols, Ceil(OBPxPanX + GA.w / cs))
        y0 := Max(0, Floor(OBPxPanY)), y1 := Min(OBPxRows, Ceil(OBPxPanY + GA.h / cs))
        loop x1 - x0 + 1
            RLChamfer(g, px + (x0 + A_Index - 1) * cs, py + y0 * cs, 1, (y1 - y0) * cs, 0, 0x30FFFFFF)
        loop y1 - y0 + 1
            RLChamfer(g, px + x0 * cs, py + (y0 + A_Index - 1) * cs, (x1 - x0) * cs, 1, 0, 0x30FFFFFF)
    }
    DllCall("gdiplus\GdipResetClip", "ptr", g)
    ; tools, colour, palette, size, buttons
    x := 560, w := 124, y := 56
    for t in [["pencil", "PENCIL"], ["eraser", "ERASER"], ["fill", "FILL"], ["pick", "PICK (GRID)"]] {
        OBPxZones["tool:" t[1]] := [x, y, w, 28]
        RLBox(g, x, y, w, 28, OBPxTool = t[1] ? "selected" : "normal")
        RLText(g, t[2], x, y, w, 28, 12, RL.ink)
        y += 32
    }
    y += 4
    RLText(g, "COLOUR", x, y, w, 20, 12, RL.gold, 0)
    RLChamfer(g, x, y + 22, w, 26, 0, RL.dark), RLChamfer(g, x + 2, y + 24, w - 4, 22, 0, OBPxColor)
    y += 54
    for i, p in OBPalette {
        bx := x + Mod(i - 1, 4) * 31, by := y + (i - 1) // 4 * 31
        OBPxZones["pal:" i] := [bx, by, 28, 28]
        RLChamfer(g, bx, by, 28, 28, 0, OBPxColor = p[2] ? RL.gold : RL.dark)
        RLChamfer(g, bx + 3, by + 3, 22, 22, 0, p[2])
    }
    y += Ceil(OBPalette.Length / 4) * 31 + 4
    for b in [["screen", "PICK FROM SCREEN"], ["custom", "ANY COLOUR"], ["size", "GRID SIZE"], ["fit", "FIT IN VIEW"], ["clear", "CLEAR"]] {
        OBPxZones[b[1]] := [x, y, w, 28]
        RLBox(g, x, y, w, 28, "normal")
        RLText(g, b[2], x, y, w, 28, 11, RL.ink)
        y += 32
    }
    for b in [["save", "SAVE", OBPxH - 52], ["cancel", "CANCEL", OBPxH - 52]] {
        bx := b[1] = "save" ? x : x - 136
        OBPxZones[b[1]] := [bx, b[3], w, 36]
        RLBox(g, bx, b[3], w, 36, b[1] = "save" ? "selected" : "normal")
        RLText(g, b[2], bx, b[3], w, 36, 13, RL.ink)
    }
    OBWrapText(g, "Left-drag paints · wheel zooms · right-drag moves the view. Up to " OBPxMax " × " OBPxMax ". Saved pictures stay "
        . "pixel-sharp at any size.", 18, OBPxH - 50, 390, 44, 11, 0xFFC9B79C)
    RLTShow(bmp, g, OBPxPic)
}

; the grid cell under window point (x, y)
OBPxCellAt(x, y, &cx, &cy) {
    GA := OBPxGrid
    cx := Floor((x - GA.x) / OBPxZoom + OBPxPanX), cy := Floor((y - GA.y) / OBPxZoom + OBPxPanY)
    return x >= GA.x && y >= GA.y && x < GA.x + GA.w && y < GA.y + GA.h && cx >= 0 && cy >= 0 && cx < OBPxCols && cy < OBPxRows
}
OBPxInGrid(x, y) => x >= OBPxGrid.x && y >= OBPxGrid.y && x < OBPxGrid.x + OBPxGrid.w && y < OBPxGrid.y + OBPxGrid.h

OBPxDown(wParam, lParam, msg, hwnd) {
    global OBPxPainting, OBPxLast
    if hwnd != OBPx.Hwnd && hwnd != OBPxPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    OBPxSink.Focus()
    if OBPxInGrid(x, y) {
        if OBPxCellAt(x, y, &cx, &cy) {
            OBPxLast := [cx, cy]
            OBPxPaint(cx, cy)
        }
        if OBPxTool = "pencil" || OBPxTool = "eraser"
            OBPxPainting := true, DllCall("SetCapture", "ptr", OBPx.Hwnd)
        return 0
    }
    for k, r in OBPxZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4] {
            SetTimer(OBPxZone.Bind(k), -1)
            return 0
        }
    if y < 48
        PostMessage 0xA1, 2, , , OBPx
    return 0
}

OBPxMove(wParam, lParam, msg, hwnd) {
    global OBPxPanX, OBPxPanY, OBPxLast
    if hwnd != OBPx.Hwnd && hwnd != OBPxPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    if IsObject(OBPxPanning) {                       ; right-drag: move the view
        OBPxPanX := OBPxPanning.px - (x - OBPxPanning.sx) / OBPxZoom
        OBPxPanY := OBPxPanning.py - (y - OBPxPanning.sy) / OBPxZoom
        if A_TickCount >= OBPxNext
            OBPxRender()
        return 0
    }
    if !OBPxPainting
        return
    if OBPxCellAt(x, y, &cx, &cy) {                  ; a line from the last cell, so fast strokes have no gaps
        if IsObject(OBPxLast)
            OBPxLine(OBPxLast[1], OBPxLast[2], cx, cy)
        else
            OBPxPaint(cx, cy, false)
        OBPxLast := [cx, cy]
        if A_TickCount >= OBPxNext
            OBPxRender()
    } else
        OBPxLast := ""
    return 0
}

OBPxUp(wParam, lParam, msg, hwnd) {
    global OBPxPainting, OBPxLast := ""
    if !OBPxPainting
        return
    OBPxPainting := false
    DllCall("ReleaseCapture")
    OBPxRender()
    return 0
}

OBPxRDown(wParam, lParam, msg, hwnd) {
    global OBPxPanning
    if hwnd != OBPx.Hwnd && hwnd != OBPxPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    if !OBPxInGrid(x, y)
        return 0
    OBPxPanning := {sx: x, sy: y, px: OBPxPanX, py: OBPxPanY}
    DllCall("SetCapture", "ptr", OBPx.Hwnd)
    return 0
}

OBPxRUp(wParam, lParam, msg, hwnd) {
    global OBPxPanning
    if !IsObject(OBPxPanning)
        return
    OBPxPanning := ""
    DllCall("ReleaseCapture")
    OBPxRender()
    return 0
}

; the wheel zooms around the mouse
OBPxWheel(wParam, lParam, msg, hwnd) {
    global OBPxZoom, OBPxPanX, OBPxPanY
    if hwnd != OBPx.Hwnd && hwnd != OBPxPic.Hwnd
        return
    MouseGetPos &mx, &my
    WinGetPos &wx, &wy, , , OBPx
    x := mx - wx, y := my - wy
    if !OBPxInGrid(x, y)
        return 0
    i := 1
    for k, z in OBPxZooms
        if z <= OBPxZoom
            i := k
    i := Max(1, Min(OBPxZooms.Length, i + ((wParam << 32 >> 48) > 0 ? 1 : -1)))
    fx := (x - OBPxGrid.x) / OBPxZoom + OBPxPanX, fy := (y - OBPxGrid.y) / OBPxZoom + OBPxPanY
    OBPxZoom := OBPxZooms[i]
    OBPxPanX := fx - (x - OBPxGrid.x) / OBPxZoom, OBPxPanY := fy - (y - OBPxGrid.y) / OBPxZoom
    OBPxRender()
    return 0
}

; the pencil / eraser between two cells
OBPxLine(x0, y0, x1, y1) {
    n := Max(Abs(x1 - x0), Abs(y1 - y0), 1)
    loop n
        OBPxPaint(Round(x0 + (x1 - x0) * A_Index / n), Round(y0 + (y1 - y0) * A_Index / n), false)
}

OBPxPaint(cx, cy, render := true) {
    global OBPxColor, OBPxTool, OBPxDirty := true
    switch OBPxTool {
        case "pencil": OBPxSet(cx, cy, OBPxColor)
        case "eraser": OBPxSet(cx, cy, 0)
        case "pick":
            if (c := OBPxGet(cx, cy)) >> 24
                OBPxColor := c, OBPxTool := "pencil"
        case "fill":                                  ; flood fill the touching cells of the same colour
            old := OBPxGet(cx, cy)
            if old = OBPxColor
                return render ? OBPxRender() : 0
            todo := [cy * OBPxCols + cx], W := OBPxCols, H := OBPxRows, buf := OBPxBuf, c := OBPxColor
            while todo.Length {
                j := todo.Pop()
                if NumGet(buf, j * 4, "uint") != old
                    continue
                NumPut("uint", c, buf, j * 4)
                jx := Mod(j, W)
                if jx > 0
                    todo.Push(j - 1)
                if jx < W - 1
                    todo.Push(j + 1)
                if j >= W
                    todo.Push(j - W)
                if j < (H - 1) * W
                    todo.Push(j + W)
            }
    }
    if render
        OBPxRender()
}

OBPxSetColor(c) {
    global OBPxColor := c, OBPxTool
    if OBPxTool = "eraser" || OBPxTool = "pick"
        OBPxTool := "pencil"
    OBPxRender()
}

OBPxZone(z) {
    global OBPxTool, OBPxColor, OBPxBuf
    p := StrSplit(z, ":")
    switch p[1] {
        case "tool": OBPxTool := p[2]
        case "pal": return OBPxSetColor(OBPalette[Integer(p[2])][2])
        case "screen": return OBScreenPick(OBPxSetColor)
        case "custom":
            OBPx.Opt("+OwnDialogs")
            c := OBAskColor(OBPxColor)                ; (owned by the builder: both stay on top)
            if c
                OBPxColor := c
        case "size": return RLTAsk("Grid size, e.g. 32x32 (up to " OBPxMax "x" OBPxMax ")", OBPxCols "x" OBPxRows, OBPxResize)
        case "fit": OBPxFit()
        case "clear": OBPxBuf := Buffer(OBPxCols * OBPxRows * 4, 0)
        case "save": return OBPixelClose(true)
        case "cancel": return OBPixelClose(false)
    }
    OBPxRender()
}

; a new grid size keeps the drawing in the top-left corner
OBPxResize(text) {
    global OBPxCols, OBPxRows, OBPxBuf
    if !RegExMatch(text, "^\s*(\d+)\s*[x×*, ]\s*(\d+)\s*$", &m)
        return
    w := Max(1, Min(OBPxMax, Integer(m[1]))), h := Max(1, Min(OBPxMax, Integer(m[2])))
    nb := Buffer(w * h * 4, 0), cw := Min(w, OBPxCols)
    loop Min(h, OBPxRows)
        DllCall("RtlMoveMemory", "ptr", nb.Ptr + (A_Index - 1) * w * 4, "ptr", OBPxBuf.Ptr + (A_Index - 1) * OBPxCols * 4, "uptr", cw * 4)
    OBPxCols := w, OBPxRows := h, OBPxBuf := nb
    OBPxFit()
    OBPxRender()
}
