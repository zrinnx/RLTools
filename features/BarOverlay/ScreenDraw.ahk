; ============================================================================
;  ScreenDraw - DRAW ON SCREEN (General Overlay; user, 2026-12-06): a close-up of the game's screen with a pixel grid.
;  Zoom in (25 % at a time) and draw right on the game's own pixels; SAVE turns the drawing into a layer that sits
;  exactly there, a PIXEL ART layer. The screen is a still picture (NEW SHOT takes another). Opened from ADD ASSETS > PIXEL
;  ART, from the grid editor (DRAW ON SCREEN), or on a picture layer
;  to change it where it is.
;  Mouse: left draws, the wheel zooms round the mouse (Shift: 100 % at a time), right-drag moves the view. Ctrl+Z undoes.
;  SetCapture + mouse messages, no LButton hotkey. The drawing is one ARGB buffer as big as the Roblox window; undo
;  keeps each stroke's old cells. FRAMES: each is kept as just its drawn part; several are saved as an animated GIF
;  (core/PixelFrames.ahk). Saved as a PNG / GIF beside the builder's pixel art (ManaOverlay\art). Logic: ScreenDrawLogic.ahk.
; ============================================================================
#Include %A_LineFile%\..\ScreenDrawLogic.ahk

global SDW := 1060, SDH := 756, SDView := {x: 16, y: 56, w: 856, h: 604}
global SDWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Draw on screen")
SDWin.BackColor := "2A1F14", SDWin.MarginX := 0, SDWin.MarginY := 0
global SDSink := SDWin.AddButton("x-300 y-300 w10 h10")                       ; has the keyboard (Ctrl+Z)
global SDPic := SDWin.AddPicture("x0 y0 w" SDW " h" SDH " +0xE")
DllCall("SetWindowPos", "ptr", SDPic.Hwnd, "ptr", 1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
global SDcw := 0, SDch := 0, SDShot := "", SDShotBmp := 0, SDBuf := "", SDBmp := 0, SDBox := ""
global SDZoom := 400, SDPanX := 0, SDPanY := 0, SDTool := "pencil", SDSize := 1, SDColor := 0xFFE6AB71, SDDim := false
global SDLayer := "", SDUndo := [], SDStroke := "", SDLast := "", SDPanning := "", SDZones := Map(), SDNext := 0, SDCell := "", SDFr := "", SDDirty := false
global SDNoOv := IniRead(RLTINI, "BarOverlay_Draw", "HideOverlays", 0) = 1     ; the close-up without RLTools' overlays (user, 2026-12-06)
OnMessage(0x201, RLTP(SDDown))
OnMessage(0x200, RLTP(SDMove))
OnMessage(0x202, RLTP(SDUp))
OnMessage(0x204, RLTP(SDRDown))
OnMessage(0x205, RLTP(SDRUp))
OnMessage(0x20A, RLTP(SDWheel))
OnMessage(0x100, RLTP(SDKey))

; l = a picture layer to change in place, "" = a new one
SDOpen(l := "") {
    global SDLayer, SDBuf, SDBmp, SDBox, SDUndo, SDcw, SDch, SDPanX, SDPanY, SDZoom, SDFr, SDDirty := false
    if DllCall("IsWindowVisible", "ptr", SDWin.Hwnd)
        return RLTFront(SDWin, true)
    if !WinExist("ahk_group Roblox") || WinGetMinMax("ahk_group Roblox") = -1 {
        ToolTip "Open Roblox first (not minimized): you draw on a picture of it."
        return SetTimer(() => ToolTip(), -3000)
    }
    BOClient(&cx, &cy, &cw, &ch)
    SDFree()
    SDLayer := l, SDcw := cw, SDch := ch, SDUndo := [], SDBox := "", SDBuf := Buffer(cw * ch * 4, 0), SDBmp := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", cw, "int", ch, "int", cw * 4, "int", 0x26200A, "ptr", SDBuf.Ptr, "ptr*", &SDBmp)
    mid := {x: cw / 2, y: ch - 118}                  ; the health bar's middle
    SDFr := PFNew([{d: SDBlank(), ms: 100}])
    if IsObject(l) && IsObject(pic := PFRead(l.file)) {          ; its picture goes into the drawing, where it is
        r := BOPlace(l, 0, 0, cw, ch, BLOff), list := []
        for f in pic.list
            list.Push({d: SDPiece(f.d, pic.w, pic.h, r), ms: f.ms})
        SDFr := PFNew(list), mid := {x: r.x + r.w / 2, y: r.y + r.h / 2}
        SDPut(list[1].d)
    }
    SDTakeShot()
    SDZoom := 400, SDPanX := mid.x - SDView.w / 8, SDPanY := mid.y - SDView.h / 8
    SDShow()
}

SDShow() {
    MonitorGetWorkArea(MonitorGetPrimary(), &ml, &mt, &mr, &mb)
    global SDH := Max(680, Min(756, mb - mt)), SDView := {x: 16, y: 56, w: 856, h: SDH - 152}       ; fits a low screen too
    SDWin.Show("x" (ml + (mr - ml - SDW) // 2) " y" (mt + (mb - mt - SDH) // 2) " w" SDW " h" SDH)
    DllCall("SetWindowRgn", "ptr", SDWin.Hwnd, "ptr", RLRgn(0, 0, SDW, SDH), "int", 1)
    RLTFront(SDWin, true)
    SDSink.Focus()
    SDRender()
}

; a still picture of the game, without RLTools' panels and without the layer being changed
SDTakeShot() {
    global SDShot, SDShotBmp
    BOClient(&cx, &cy, &cw, &ch)
    lay := SDLayer, shown := IsObject(lay) && !(lay.HasProp("hidden") && lay.hidden), without := []
    for p in RLTPanelsZ(true)
        without.Push(p.Hwnd)
    if SDNoOv {                                      ; HIDE OVERLAYS: only the game (also without the RL and Autoclicker buttons)
        for o in RLTOverlays()
            without.Push(o.hwnd)
        without.Push(RLTBtn.Hwnd, ACInd.Hwnd)
    }
    try {
        if shown
            lay.hidden := true, BODraw()
        shot := RLTGrabWithout(without, cx, cy, SDcw, SDch)
    } finally
        if shown
            lay.hidden := false, BODraw()
    if SDShotBmp
        DllCall("gdiplus\GdipDisposeImage", "ptr", SDShotBmp)
    SDShot := shot, SDShotBmp := 0                   ; (0x22009: the copy has no alpha)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", SDcw, "int", SDch, "int", SDcw * 4, "int", 0x22009, "ptr", SDShot.buf.Ptr, "ptr*", &SDShotBmp)
}

SDFree() {
    global SDShotBmp, SDBmp, SDBuf := "", SDShot := "", SDUndo := [], SDStroke := "", SDFr := "", SDBox := "", SDCell := ""
    for b in [SDShotBmp, SDBmp]
        if b
            DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    SDShotBmp := 0, SDBmp := 0
}

; ---- a frame: {r: its rect in the window or "", buf: its cells, undo: its strokes}
SDBlank() => {r: "", buf: "", undo: []}
SDCopyPiece(d) => {r: d.r, buf: IsObject(d.buf) ? OBPxCopy(d.buf) : "", undo: []}
SDTake() {
    r := IsObject(SDBox) ? SDTrim(SDBuf, SDcw, SDBox) : ""
    if !IsObject(r)
        return {r: "", buf: "", undo: SDUndo}
    b := Buffer(r.w * r.h * 4)
    loop r.h
        DllCall("RtlMoveMemory", "ptr", b.Ptr + (A_Index - 1) * r.w * 4, "ptr", SDBuf.Ptr + ((r.y + A_Index - 1) * SDcw + r.x) * 4, "uptr", r.w * 4)
    return {r: r, buf: b, undo: SDUndo}
}
SDPut(d) {
    global SDBox, SDUndo := d.undo
    if IsObject(SDBox)                               ; wipe what's there
        loop SDBox.y1 - SDBox.y0 + 1
            DllCall("RtlZeroMemory", "ptr", SDBuf.Ptr + ((SDBox.y0 + A_Index - 1) * SDcw + SDBox.x0) * 4, "uptr", (SDBox.x1 - SDBox.x0 + 1) * 4)
    SDBox := ""
    if !IsObject(r := d.r)
        return
    loop r.h
        DllCall("RtlMoveMemory", "ptr", SDBuf.Ptr + ((r.y + A_Index - 1) * SDcw + r.x) * 4, "ptr", d.buf.Ptr + (A_Index - 1) * r.w * 4, "uptr", r.w * 4)
    SDBox := {x0: r.x, y0: r.y, x1: r.x + r.w - 1, y1: r.y + r.h - 1}
}
; a w x h picture's cells stretched over rect r of the window (pixel-sharp), the part outside it cut off
SDPiece(cells, w, h, r) {
    x0 := Max(0, r.x), y0 := Max(0, r.y), x1 := Min(SDcw, r.x + r.w), y1 := Min(SDch, r.y + r.h)
    if x1 <= x0 || y1 <= y0
        return SDBlank()
    b := Buffer((x1 - x0) * (y1 - y0) * 4), i := 0
    loop y1 - y0 {
        sy := Min(h - 1, (y0 + A_Index - 1 - r.y) * h // r.h)
        loop x1 - x0
            NumPut("uint", NumGet(cells, (sy * w + Min(w - 1, (x0 + A_Index - 1 - r.x) * w // r.w)) * 4, "uint"), b, 4 * i++)
    }
    return {r: {x: x0, y: y0, w: x1 - x0, h: y1 - y0}, buf: b, undo: []}
}
SDPlay() {
    if !IsObject(SDFr) || !SDFr.play
        return SetTimer(RLTP(SDPlay), 0)
    if !DllCall("IsWindowVisible", "ptr", SDWin.Hwnd)          ; tabbed out: goes on when you're back
        return
    if PFStep(SDFr, SDPut)
        SDRender()
}

; the part of the window that may have something drawn on it
SDGrow(x, y) {
    global SDBox
    x := Max(0, Min(SDcw - 1, x)), y := Max(0, Min(SDch - 1, y))
    SDBox := IsObject(SDBox) ? {x0: Min(SDBox.x0, x), y0: Min(SDBox.y0, y), x1: Max(SDBox.x1, x), y1: Max(SDBox.y1, y)} : {x0: x, y0: y, x1: x, y1: y}
}

; save: crop the drawing, write it, put it in the list
SDClose(save) {
    global SDLayer, SDPanning := "", SDLast := ""
    DllCall("ReleaseCapture")
    SDEndStroke()
    PFStop(SDFr, SDPut), PFKeep(SDFr, SDTake)
    SetTimer RLTP(SDPlay), 0
    if !save && SDDirty
        && MsgBox("Close without saving your drawing?", "Draw on screen", "YesNo Icon? 0x40000 Owner" SDWin.Hwnd) != "Yes"
        return
    if save {
        box := ""                                    ; round everything drawn in any frame
        for f in SDFr.list
            if IsObject(r := f.d.r)
                box := IsObject(box) ? {x0: Min(box.x0, r.x), y0: Min(box.y0, r.y), x1: Max(box.x1, r.x + r.w), y1: Max(box.y1, r.y + r.h)}
                    : {x0: r.x, y0: r.y, x1: r.x + r.w, y1: r.y + r.h}
        if !IsObject(box) {
            ToolTip "Nothing is drawn yet."
            return SetTimer(() => ToolTip(), -2000)
        }
        w := box.x1 - box.x0, h := box.y1 - box.y0, list := []
        for f in SDFr.list {
            b := Buffer(w * h * 4, 0)
            if IsObject(r := f.d.r)
                loop r.h
                    DllCall("RtlMoveMemory", "ptr", b.Ptr + ((r.y - box.y0 + A_Index - 1) * w + r.x - box.x0) * 4
                        , "ptr", f.d.buf.Ptr + (A_Index - 1) * r.w * 4, "uptr", r.w * 4)
            list.Push({d: b, ms: f.ms})
        }
        base := OBPxNewBase(IsObject(SDLayer) ? BOLayerName(SDLayer) : "Pixel Art")
        if (file := PFWrite(base, list, w, h)) = ""
            return MsgBox("The drawing couldn't be saved to " base ".", "Draw on screen", "Owner" SDWin.Hwnd)
        BOPutPicture(SDLayer, file, {dx: box.x0 - SDcw // 2, yb: SDch - box.y0, w: w, h: h}, "Pixel Art")
    }
    SDWin.Hide()
    SDFree()
    SDLayer := ""
    if DllCall("IsWindowVisible", "ptr", BOPanel.Hwnd)
        RLTFront(BOPanel, true)
}

SDRender() {
    global SDZones := Map(), SDNext := A_TickCount + 15
    if !IsObject(SDFr) || !DllCall("IsWindowVisible", "ptr", SDWin.Hwnd) && RLTPreviewFile = ""
        return                                       ; (closed: e.g. a colour picked after it)
    bmp := RLTCanvas(SDW, SDH, &g)
    RLFrame(g, 0, 0, SDW, SDH)
    RLTextFit(g, "DRAW ON SCREEN" (IsObject(SDLayer) ? ": " BOLayerName(SDLayer) : ""), 18, 10, 600, 28, 18, RL.gold, 0)
    RLText(g, IsObject(SDCell) ? "pixel " SDCell[1] ", " SDCell[2] : "", 18, 37, 300, 16, 11, 0xFFC9B79C, 0)
    VA := SDView, z := SDZoom / 100
    RLChamfer(g, VA.x - 2, VA.y - 2, VA.w + 4, VA.h + 4, 0, RL.copper), RLChamfer(g, VA.x, VA.y, VA.w, VA.h, 0, 0xFF120D08)
    DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", VA.x, "int", VA.y, "int", VA.w, "int", VA.h, "int", 0)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5), DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    x0 := Max(0, Floor(SDPanX)), y0 := Max(0, Floor(SDPanY))            ; the whole pixels in view
    x1 := Min(SDcw, Ceil(SDPanX + VA.w / z)), y1 := Min(SDch, Ceil(SDPanY + VA.h / z))
    vx := VA.x + (x0 - SDPanX) * z, vy := VA.y + (y0 - SDPanY) * z
    if x1 > x0 && y1 > y0 {
        Part(b) => DllCall("gdiplus\GdipDrawImageRectRect", "ptr", g, "ptr", b, "float", vx, "float", vy, "float", (x1 - x0) * z, "float", (y1 - y0) * z
            , "float", x0, "float", y0, "float", x1 - x0, "float", y1 - y0, "int", 2, "ptr", 0, "ptr", 0, "ptr", 0)
        Part(SDShotBmp)
        if SDDim
            RLChamfer(g, VA.x, VA.y, VA.w, VA.h, 0, 0xA0000000)
        if SDFr.onion && !SDFr.play && SDFr.cur > 1 && IsObject(r := SDFr.list[SDFr.cur - 1].d.r) {       ; GHOST: the frame before, faint
            gb := 0
            DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", r.w, "int", r.h, "int", r.w * 4, "int", 0x26200A
                , "ptr", SDFr.list[SDFr.cur - 1].d.buf.Ptr, "ptr*", &gb)
            OBDrawSlice(g, gb, VA.x + (r.x - SDPanX) * z, VA.y + (r.y - SDPanY) * z, r.w * z, r.h * z, 0, 0, r.w, r.h, 35)
            DllCall("gdiplus\GdipDisposeImage", "ptr", gb)
        }
        Part(SDBmp)
        if SDZoom >= 600 {                           ; the pixel grid, once a pixel is 6 wide
            loop x1 - x0 + 1
                RLChamfer(g, Round(vx + (A_Index - 1) * z), Round(vy), 1, Round((y1 - y0) * z), 0, 0x38FFFFFF)
            loop y1 - y0 + 1
                RLChamfer(g, Round(vx), Round(vy + (A_Index - 1) * z), Round((x1 - x0) * z), 1, 0, 0x38FFFFFF)
        }
        if IsObject(SDCell) && (SDTool = "pencil" || SDTool = "eraser" || PFShades(SDTool)) {       ; what the brush covers
            b := SDBrush(SDCell[1], SDCell[2], SDSize), bw := Max(2, Round(SDSize * z))
            bx := Round(VA.x + (b[1] - SDPanX) * z), by := Round(VA.y + (b[2] - SDPanY) * z)
            for r in [[bx - 1, by - 1, bw + 2, 1], [bx - 1, by + bw, bw + 2, 1], [bx - 1, by, 1, bw], [bx + bw, by, 1, bw]]
                RLChamfer(g, r[1], r[2], r[3], r[4], 0, RL.gold)
        }
    }
    DllCall("gdiplus\GdipResetClip", "ptr", g)
    PFBar(g, VA.x, VA.y + VA.h + 8, SDFr, SDZones)
    Btn(id, label, x, y, w, h := 28, sel := false, size := 11) {
        SDZones[id] := [x, y, w, h]
        RLBox(g, x, y, w, h, sel ? "selected" : "normal")
        RLTextFit(g, label, x, y, w, h, size, RL.ink)
    }
    x := 886, w := 158, y := 52
    for i, t in [["pencil", "PENCIL"], ["eraser", "ERASER"], ["fill", "FILL"], ["pick", "PICK"], ["brighten", "BRIGHTEN"], ["darken", "DARKEN"]]
        Btn("tool:" t[1], t[2], x + Mod(i - 1, 2) * 80, y + (i - 1) // 2 * 32, 78, , SDTool = t[1])
    y += 102
    RLText(g, "BRUSH SIZE", x, y, w, 16, 11, RL.gold, 0), y += 18
    Btn("size-", "−", x, y, 30), Btn("size", SDSize " px", x + 34, y, 90), Btn("size+", "+", x + 128, y, 30)
    y += 36
    RLText(g, "ZOOM (25 % AT A TIME)", x, y, w, 16, 11, RL.gold, 0), y += 18
    Btn("zoom-", "−", x, y, 30), Btn("zoom", SDZoom " %", x + 34, y, 90), Btn("zoom+", "+", x + 128, y, 30)
    y += 36
    if PFShades(SDTool)
        PFStrengthBar(g, x, y, w, SDZones)
    else
        RLText(g, "COLOUR", x, y, w, 16, 11, RL.gold, 0)
            , RLChamfer(g, x, y + 18, w, 24, 0, RL.dark), RLChamfer(g, x + 2, y + 20, w - 4, 20, 0, SDColor)
    y += 48
    for i, p in OBPalette {
        bx := x + Mod(i - 1, 5) * 32, by := y + (i - 1) // 5 * 30
        SDZones["pal:" i] := [bx, by, 28, 27]
        RLChamfer(g, bx, by, 28, 27, 0, SDColor = p[2] ? RL.gold : RL.dark), RLChamfer(g, bx + 3, by + 3, 22, 21, 0, p[2])
    }
    y += Ceil(OBPalette.Length / 5) * 30 + 4
    Btn("screen", "PICK FROM SCREEN", x, y, w), y += 34
    Btn("custom", "ANY COLOUR", x, y, w), y += 34
    Btn("undo", "UNDO", x, y, 78), Btn("clear", "CLEAR", x + 80, y, 78), y += 34
    Btn("noov", "HIDE OVERLAYS: " (SDNoOv ? "ON" : "OFF"), x, y, w, , SDNoOv, 10), y += 34
    Btn("dim", "DIM: " (SDDim ? "ON" : "OFF"), x, y, 78, , SDDim, 10), Btn("shot", "NEW SHOT", x + 80, y, 78, , , 10)
    Btn("cancel", "CANCEL", x, SDH - 92, w, 34, , 12), Btn("save", "SAVE AS LAYER", x, SDH - 52, w, 36, true, 12)
    RLText(g, "Left-drag draws  ·  the wheel zooms by 25 % (Shift: 100 %)  ·  right-drag moves the view  ·  Ctrl+Z undoes.", 18, SDH - 56, 860, 18, 11, 0xFFC9B79C, 0)
    RLText(g, "The grid shows from 600 %. Your drawing stays on exactly these pixels of the game. BRIGHTEN / DARKEN change what you've drawn.", 18, SDH - 38, 860, 18, 11, 0xFFC9B79C, 0)
    RLTShow(bmp, g, SDPic)
}

SDInView(x, y) => x >= SDView.x && y >= SDView.y && x < SDView.x + SDView.w && y < SDView.y + SDView.h
SDCellAt(x, y) {                                     ; the game pixel under window point (x, y), or ""
    cx := Floor((x - SDView.x) * 100 / SDZoom + SDPanX), cy := Floor((y - SDView.y) * 100 / SDZoom + SDPanY)
    return SDInView(x, y) && cx >= 0 && cy >= 0 && cx < SDcw && cy < SDch ? [cx, cy] : ""
}

SDDown(wParam, lParam, msg, hwnd) {
    global SDStroke, SDLast, SDColor, SDTool, SDDirty
    if hwnd != SDWin.Hwnd && hwnd != SDPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    SDSink.Focus()
    if SDInView(x, y) {
        if !IsObject(c := SDCellAt(x, y)) || IsObject(SDPanning)
            return 0
        PFStop(SDFr, SDPut)
        switch SDTool {
            case "pick":                             ; the drawing's colour there, else the game's
                v := NumGet(SDBuf, (c[2] * SDcw + c[1]) * 4, "uint")
                SDColor := v >> 24 ? v | 0xFF000000 : 0xFF000000 | RLTGrabPix(SDShot, c[1], c[2]), SDTool := "pencil"
            case "fill":
                cells := SDFlood(SDBuf, SDcw, SDch, c[1], c[2], SDColor)
                if !IsObject(cells) {
                    ToolTip "That area isn't closed (or it's very big): draw round it first."
                    SetTimer () => ToolTip(), -2500
                } else if cells.Count {
                    SDUndo.Push(cells), SDDirty := true
                    for i in cells
                        SDGrow(Mod(i, SDcw), i // SDcw)
                }
            default:
                SDStroke := Map(), SDLast := c
                SDDab(c[1], c[2])
                DllCall("SetCapture", "ptr", SDWin.Hwnd)
        }
        SDRender()
        return 0
    }
    for k, r in SDZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4] {
            SetTimer(SDZone.Bind(k), -1)
            return 0
        }
    if y < 50
        PostMessage 0xA1, 2, , , SDWin
    return 0
}

; one brush mark; the cells' old colours go into the stroke (for undo)
SDDab(cx, cy) {
    b := SDBrush(cx, cy, SDSize), c := SDTool = "eraser" ? 0 : SDColor, shade := PFShades(SDTool) ? PFShadeBy(SDTool) : 0
    loop SDSize {
        y := b[2] + A_Index - 1
        if y < 0 || y >= SDch
            continue
        loop SDSize {
            x := b[1] + A_Index - 1
            if x < 0 || x >= SDcw
                continue
            i := y * SDcw + x
            if shade {                               ; a drawn pixel, once a stroke
                if !SDStroke.Has(i) && (old := NumGet(SDBuf, i * 4, "uint")) >> 24
                    SDStroke[i] := old, NumPut("uint", PFShade(old, shade), SDBuf, i * 4)
                continue
            }
            if !SDStroke.Has(i)
                SDStroke[i] := NumGet(SDBuf, i * 4, "uint")
            NumPut("uint", c, SDBuf, i * 4)
        }
    }
    if !shade
        SDGrow(b[1], b[2]), SDGrow(b[1] + SDSize - 1, b[2] + SDSize - 1)
}

SDMove(wParam, lParam, msg, hwnd) {
    global SDPanX, SDPanY, SDLast, SDCell
    if hwnd != SDWin.Hwnd && hwnd != SDPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    if IsObject(SDPanning) && !(wParam & 2)          ; let go while the window was hidden (tabbed out)
        return SDRUp(wParam, lParam, msg, hwnd)
    if IsObject(SDStroke) && !(wParam & 1)
        return SDUp(wParam, lParam, msg, hwnd)
    if IsObject(SDPanning) {
        SDPanX := SDPanning.px - (x - SDPanning.sx) * 100 / SDZoom, SDPanY := SDPanning.py - (y - SDPanning.sy) * 100 / SDZoom
        SDKeepView()
        if A_TickCount >= SDNext
            SDRender()
        return 0
    }
    c := SDCellAt(x, y), was := IsObject(SDCell) ? SDCell[1] "," SDCell[2] : "", SDCell := c
    if IsObject(SDStroke) {
        if IsObject(c) && IsObject(SDLast) {         ; a line from the last cell, so fast strokes have no gaps
            n := Max(Abs(c[1] - SDLast[1]), Abs(c[2] - SDLast[2]), 1), l := SDLast
            loop n
                SDDab(Round(l[1] + (c[1] - l[1]) * A_Index / n), Round(l[2] + (c[2] - l[2]) * A_Index / n))
        } else if IsObject(c)
            SDDab(c[1], c[2])
        SDLast := c
    }
    if A_TickCount >= SDNext && (IsObject(c) ? c[1] "," c[2] : "") != was
        SDRender()
    return 0
}

SDEndStroke() {
    global SDStroke, SDLast := "", SDDirty
    if IsObject(SDStroke) && SDStroke.Count {
        SDUndo.Push(SDStroke), SDDirty := true
        if SDUndo.Length > 100
            SDUndo.RemoveAt(1)
    }
    SDStroke := ""
}

SDUp(wParam, lParam, msg, hwnd) {
    if !IsObject(SDStroke)
        return
    SDEndStroke()
    DllCall("ReleaseCapture")
    SDRender()
    return 0
}

SDRDown(wParam, lParam, msg, hwnd) {
    global SDPanning
    if hwnd != SDWin.Hwnd && hwnd != SDPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    if SDInView(x, y) && !IsObject(SDStroke)
        SDPanning := {sx: x, sy: y, px: SDPanX, py: SDPanY}, DllCall("SetCapture", "ptr", SDWin.Hwnd)
    return 0
}
SDRUp(wParam, lParam, msg, hwnd) {
    global SDPanning
    if !IsObject(SDPanning)
        return
    SDPanning := ""
    DllCall("ReleaseCapture")
    SDRender()
    return 0
}

SDWheel(wParam, lParam, msg, hwnd) {
    if hwnd != SDWin.Hwnd && hwnd != SDPic.Hwnd && hwnd != SDSink.Hwnd
        return
    MouseGetPos &mx, &my
    WinGetPos &wx, &wy, , , SDWin
    if SDInView(mx - wx, my - wy)
        SDSetZoom(SDZoomStep(SDZoom, (wParam << 32 >> 48) > 0 ? 1 : -1, GetKeyState("Shift")), mx - wx, my - wy)
    return 0
}

; the game pixel under window point (x, y) stays there ("" = the view's middle)
SDSetZoom(z, x := "", y := "") {
    global SDZoom, SDPanX, SDPanY
    if x = ""
        x := SDView.x + SDView.w / 2, y := SDView.y + SDView.h / 2
    fx := (x - SDView.x) * 100 / SDZoom + SDPanX, fy := (y - SDView.y) * 100 / SDZoom + SDPanY
    SDZoom := z, SDPanX := fx - (x - SDView.x) * 100 / z, SDPanY := fy - (y - SDView.y) * 100 / z
    SDKeepView()
    SDRender()
}

; never lose the picture: the view stays over it (a picture smaller than the view sits in its middle)
SDKeepView() {
    global SDPanX, SDPanY
    vw := SDView.w * 100 / SDZoom, vh := SDView.h * 100 / SDZoom
    SDPanX := vw >= SDcw ? (SDcw - vw) / 2 : Max(0, Min(SDcw - vw, SDPanX))
    SDPanY := vh >= SDch ? (SDch - vh) / 2 : Max(0, Min(SDch - vh, SDPanY))
}

SDKey(wParam, lParam, msg, hwnd) {
    if hwnd != SDWin.Hwnd && hwnd != SDSink.Hwnd
        return
    if wParam = 0x5A && GetKeyState("Ctrl") {        ; Ctrl+Z
        SDZone("undo")
        return 0
    }
}

SDSetSize(n) {
    global SDSize := Max(1, Min(40, Round(n)))
    SDRender()
}

SDSetColor(c) {
    global SDColor := c, SDTool := SDTool = "fill" ? "fill" : "pencil"
    SDRender()
}

SDZone(z) {
    global SDTool, SDColor, SDDim, SDDirty, SDNoOv
    p := StrSplit(z, ":")
    if !IsObject(SDFr)
        return
    if p[1] != "pf"
        PFStop(SDFr, SDPut)
    switch p[1] {
        case "pf":
            if PFAct(SDFr, p[2], SDTake, SDPut, SDBlank, SDCopyPiece, SDRender)
                SDDirty := true
            SetTimer RLTP(SDPlay), SDFr.play ? 15 : 0
        case "tool": SDTool := p[2]
        case "str-", "str", "str+": return PFStrengthAct(p[1], SDRender)
        case "size-": SDSetSize(SDSize - 1)
        case "size+": SDSetSize(SDSize + 1)
        case "size": return RLTAsk("Brush size (1-40 pixels)", SDSize, (t) => IsNumber(Trim(t)) ? SDSetSize(Trim(t)) : 0)
        case "zoom-", "zoom+": return SDSetZoom(SDZoomStep(SDZoom, p[1] = "zoom+" ? 1 : -1))
        case "zoom": return RLTAsk("Zoom % (100-3200)", SDZoom, (t) => IsNumber(Trim(t)) ? SDSetZoom(Max(100, Min(3200, Round(Trim(t) / 25) * 25))) : 0)
        case "pal": return SDSetColor(OBPalette[Integer(p[2])][2])
        case "screen": return OBScreenPick(SDSetColor)         ; from anywhere: the game, another window, RLTools
        case "custom":
            if c := OBAskColor(SDColor, SDWin.Hwnd)
                SDColor := c
        case "undo":
            if IsObject(SDStroke) || !SDUndo.Length
                return
            for i, old in SDUndo.Pop()
                NumPut("uint", old, SDBuf, i * 4), SDGrow(Mod(i, SDcw), i // SDcw)
        case "clear":
            r := IsObject(SDBox) ? SDTrim(SDBuf, SDcw, SDBox) : ""
            if !IsObject(r)
                return
            cells := Map()
            loop r.h {
                y := r.y + A_Index - 1
                loop r.w
                    if v := NumGet(SDBuf, (i := y * SDcw + r.x + A_Index - 1) * 4, "uint")
                        cells[i] := v, NumPut("uint", 0, SDBuf, i * 4)
            }
            SDUndo.Push(cells), SDDirty := true
        case "dim": SDDim := !SDDim
        case "shot", "noov":
            if p[1] = "noov" {
                SDNoOv := !SDNoOv
                IniWrite SDNoOv ? 1 : 0, RLTINI, "BarOverlay_Draw", "HideOverlays"
            }
            SDTakeShot()
            RLTFront(SDWin, true), SDSink.Focus()
        case "cancel": return SDClose(false)
        case "save": return SDClose(true)
    }
    SDRender()
}
