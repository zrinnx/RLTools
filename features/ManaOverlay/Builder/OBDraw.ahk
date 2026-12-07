; ============================================================================
;  OBDraw - draws Mana Overlay Builder layers (OBLogic.ahk) with GDI+. Used by the live overlay (OBLive.ahk)
;  and the editor's canvas (OBEditor.ahk), so both look the same.
;    OBDrawLayer(g, l, bar, client, ox, oy)   one layer; (ox, oy) = the screen point at the bitmap's top-left
;    OBDrawText(g, s, x, y, w, h, size, color, outline, align, bold, alpha)
;    OBLayerFiles(l)                          every picture it uses (GIF frames: OBFramesKey)
; ============================================================================

; OBEditDim: EDIT ON SCREEN is on (OBDrawLive): every layer but DEF. FRAME (by its type, whatever its name) at
; 30 % so the bar shows through while placing it (user, 2026-12-04)
global OBEditDim := false
OBDrawLayer(g, l, bar, client, ox, oy) {
    if l.hidden
        return
    alpha := OBAlpha(l, bar, client) * (OBEditDim && l.kind != "deframe" ? 0.3 : 1)
    mst := 0
    if OBMasked(l) {                                 ; KEEP BAR CLEAR: cut the bar's clear area out, wherever it is
        DllCall("gdiplus\GdipSaveGraphics", "ptr", g, "uint*", &mst)
        if (rg := OBClearRegion(bar)) {
            c := 0
            DllCall("gdiplus\GdipCloneRegion", "ptr", rg, "ptr*", &c)
            DllCall("gdiplus\GdipTranslateRegion", "ptr", c, "float", -ox, "float", -oy)
            DllCall("gdiplus\GdipSetClipRegion", "ptr", g, "ptr", c, "int", 4)
            DllCall("gdiplus\GdipDeleteRegion", "ptr", c)
        } else
            DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", bar.x - ox, "int", bar.y - oy, "int", bar.w, "int", bar.h, "int", 4)
    }
    for pt in OBParts(l, bar, client) {
        x := pt.x - ox, y := pt.y - oy
        st := OBTurn(g, x, y, pt.w, pt.h, pt.rot)
        a := pt.HasOwnProp("alpha") ? alpha * pt.alpha / 100 : alpha
        switch l.kind {
            case "text":
                OBDrawText(g, l.text, x, y, pt.w, pt.h, l.size, l.color, l.outline, 1, l.bold, a, l.font)
            case "shape":
                OBDrawShape(g, l.shape, x, y, pt.w, pt.h, l.color, l.thick, a)
            case "deframe":                            ; the game's own frame, inside cut out, maybe recoloured
                OBDrawBarImage(g, bar.x - ox + l.dx, bar.y - oy + l.dy, bar.w, bar.h, a, l.color, true, l.HasOwnProp("grad") ? l.grad : "")
            case "numbers":
                if pt.file != ""
                    BODrawPic(g, pt.file, x, y, pt.w, pt.h, a)
                else {
                    sst := 0
                    sw := Max(1, l.sw), sh := Max(1, l.sh)
                    if sw != 100 || sh != 100 {              ; STRETCH: the text too, around its middle
                        DllCall("gdiplus\GdipSaveGraphics", "ptr", g, "uint*", &sst)
                        DllCall("gdiplus\GdipTranslateWorldTransform", "ptr", g, "float", x + pt.w / 2, "float", y + pt.h / 2, "int", 0)
                        DllCall("gdiplus\GdipScaleWorldTransform", "ptr", g, "float", sw / 100, "float", sh / 100, "int", 0)
                        DllCall("gdiplus\GdipTranslateWorldTransform", "ptr", g, "float", -(x + pt.w / 2), "float", -(y + pt.h / 2), "int", 0)
                        uw := pt.w * 100 / sw, uh := pt.h * 100 / sh
                        x += (pt.w - uw) / 2, y += (pt.h - uh) / 2
                    } else
                        uw := pt.w, uh := pt.h
                    OBDrawText(g, pt.text, x, y, uw, uh, l.size, l.color, l.outline, l.side = "L" ? 2 : 0, 1, a, l.font)
                    if sst
                        DllCall("gdiplus\GdipRestoreGraphics", "ptr", g, "uint", sst)
                }
            default:
                if pt.HasOwnProp("file") && pt.file != ""
                    BODrawPic(g, pt.file, x, y, pt.w, pt.h, a)
                else if pt.HasOwnProp("color")               ; a tick line, a solid range band
                    RLChamfer(g, x, y, pt.w, pt.h, 0, BOFade(pt.color, a))
                else if l.kind = "pixel" || l.kind = "image"  ; no picture yet: a dashed placeholder
                    OBDrawShape(g, "frame", x, y, pt.w, pt.h, 0xFFE6AB71, 1, 60)
        }
        if st
            DllCall("gdiplus\GdipRestoreGraphics", "ptr", g, "uint", st)
    }
    if mst
        DllCall("gdiplus\GdipRestoreGraphics", "ptr", g, "uint", mst)
}

; turn the drawing about the box's centre (returns the saved state, or 0 when not turned)
OBTurn(g, x, y, w, h, rot) {
    if !rot
        return 0
    st := 0
    DllCall("gdiplus\GdipSaveGraphics", "ptr", g, "uint*", &st)
    DllCall("gdiplus\GdipTranslateWorldTransform", "ptr", g, "float", x + w / 2, "float", y + h / 2, "int", 0)
    DllCall("gdiplus\GdipRotateWorldTransform", "ptr", g, "float", rot, "int", 0)
    DllCall("gdiplus\GdipTranslateWorldTransform", "ptr", g, "float", -(x + w / 2), "float", -(y + h / 2), "int", 0)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 7)         ; turned pictures: smooth
    return st
}

; box (filled), frame (border), line (across the middle), circle (filled), ring (border)
OBDrawShape(g, shape, x, y, w, h, color, thick, alpha) {
    c := BOFade(color, alpha), thick := Max(1, thick)
    switch shape {
        case "frame":
            for r in [[x, y, w, thick], [x, y + h - thick, w, thick], [x, y, thick, h], [x + w - thick, y, thick, h]]
                RLChamfer(g, r[1], r[2], r[3], r[4], 0, c)
        case "line":
            RLChamfer(g, x, y + (h - thick) // 2, w, thick, 0, c)
        case "circle", "ring":
            DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 4)
            if shape = "circle" {
                b := 0
                DllCall("gdiplus\GdipCreateSolidFill", "uint", c, "ptr*", &b)
                DllCall("gdiplus\GdipFillEllipse", "ptr", g, "ptr", b, "float", x, "float", y, "float", w, "float", h)
                DllCall("gdiplus\GdipDeleteBrush", "ptr", b)
            } else {
                pen := 0
                DllCall("gdiplus\GdipCreatePen1", "uint", c, "float", thick, "int", 2, "ptr*", &pen)
                DllCall("gdiplus\GdipDrawEllipse", "ptr", g, "ptr", pen, "float", x + thick / 2, "float", y + thick / 2
                    , "float", w - thick, "float", h - thick)
                DllCall("gdiplus\GdipDeletePen", "ptr", pen)
            }
            DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 0)
        default:                                     ; box
            RLChamfer(g, x, y, w, h, 0, c)
    }
}

; a font family by name, kept ("RL" or a font that isn't installed = the RL font)
global OBFontFams := Map()
OBFontFam(name) {
    if name = "" || name = "RL"
        return RLFont.fam
    if !OBFontFams.Has(name) {
        fam := 0
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", name, "ptr", 0, "ptr*", &fam)
        OBFontFams[name] := fam
    }
    return OBFontFams[name] ? OBFontFams[name] : RLFont.fam
}

; text in a font (default the RL one), with an outline (outline 0 = none); align 0 left, 1 centre, 2 right
OBDrawText(g, s, x, y, w, h, size, color, outline, align, bold, alpha, font := "RL") {
    if !RLFont.fam
        RLFontInit(A_LineFile "\..\..\..\..\core\fonts")
    fam := OBFontFam(font), ok := 0
    if bold && !DllCall("gdiplus\GdipIsStyleAvailable", "ptr", fam, "int", 1, "int*", &ok) && !ok
        bold := 0                                    ; a font with no bold face (Impact, Arial Black, ...): its regular
    path := 0, fmt := 0, rc := Buffer(16)
    NumPut("float", x, "float", y, "float", w, "float", h, rc)
    DllCall("gdiplus\GdipCreateStringFormat", "int", 0x5000, "int", 0, "ptr*", &fmt)    ; no wrap, no clip
    DllCall("gdiplus\GdipSetStringFormatAlign", "ptr", fmt, "int", align)
    DllCall("gdiplus\GdipSetStringFormatLineAlign", "ptr", fmt, "int", 1)
    DllCall("gdiplus\GdipCreatePath", "int", 0, "ptr*", &path)
    DllCall("gdiplus\GdipAddPathString", "ptr", path, "wstr", s, "int", -1, "ptr", fam, "int", bold ? 1 : 0
        , "float", size, "ptr", rc, "ptr", fmt)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 4)
    if outline {
        pen := 0
        DllCall("gdiplus\GdipCreatePen1", "uint", BOFade(outline, alpha), "float", Max(2, size / 5), "int", 2, "ptr*", &pen)
        DllCall("gdiplus\GdipSetPenLineJoin", "ptr", pen, "int", 2)                 ; round corners on the outline
        DllCall("gdiplus\GdipDrawPath", "ptr", g, "ptr", pen, "ptr", path)
        DllCall("gdiplus\GdipDeletePen", "ptr", pen)
    }
    b := 0
    DllCall("gdiplus\GdipCreateSolidFill", "uint", BOFade(color, alpha), "ptr*", &b)
    DllCall("gdiplus\GdipFillPath", "ptr", g, "ptr", b, "ptr", path)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", b)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 0)
    DllCall("gdiplus\GdipDeletePath", "ptr", path)
    DllCall("gdiplus\GdipDeleteStringFormat", "ptr", fmt)
}

; the game's default mana bar as the guide: the user's own close-up of it (2026-11-30), cut out as
; Builder\default-bar.png (261 x 2237; its inside, the purple-grey, is x 51-210, y 58-2178). Its inside is fitted
; to the bar box; the end caps keep their shape (scaled by width) and only the middle stretches to the height.
; mana % = a sample purple fill over the inside, so the sample spell ranges make sense.
global OBGuideFile := A_LineFile "\..\default-bar.png"
global OBGuideCap := 110                             ; rows kept whole at each end (OBDefIn: OBLogic.ahk)
; DEF. FRAME draws Builder\default-frame.png: the same close-up with the inside AND the dark border cleared by a flood
; fill from the middle that stops at copper (user, 2026-11-30: a rectangle cut either left a dark strip or took
; the inner copper line and its corner curls); made once from default-bar.png
global OBGuideFrameFile := A_LineFile "\..\def-frame.png"   ; (dim copper counts too: keeps the corner notches)
OBDrawGuide(g, bx, by, bw, bh, alpha, mana := 55) {
    OBDrawBarImage(g, bx, by, bw, bh, alpha)
    if mana > 0
        RLChamfer(g, bx, by + bh - bh * mana // 100, bw, bh * mana // 100, 0, BOFade(0xFF9370DB, alpha * 0.8))
}

; the default bar picture with its inside on (bx, by, bw, bh); tint = a colour to recolour it to (0 = as it is);
; frameOnly = the inside cut out (DEF. FRAME); grad = a gradient to recolour it to (its text, "" = none)
OBDrawBarImage(g, bx, by, bw, bh, alpha, tint := 0, frameOnly := false, grad := "") {
    if grad != "" && IsObject(o := GRParse(grad)) {
        p := OBGradFrame(bx, by, bw, bh, grad, o, frameOnly)
        return OBDrawSlice(g, p.bmp, p.x, p.y, p.w, p.h, 0, 0, p.w, p.h, alpha)
    }
    a := BOAnim(frameOnly ? OBGuideFrameFile : OBGuideFile)
    if !a.img
        return
    iw := 0, ih := 0
    DllCall("gdiplus\GdipGetImageWidth", "ptr", a.img, "uint*", &iw)
    DllCall("gdiplus\GdipGetImageHeight", "ptr", a.img, "uint*", &ih)
    s := bw / OBDefIn.w, cap := OBGuideCap
    dx := bx - OBDefIn.x * s, dw := iw * s
    topY := by - OBDefIn.y * s, botH := cap * s, topH := cap * s
    botY := by + bh + (ih - OBDefIn.y - OBDefIn.h) * s - botH
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 7)      ; a photo, made smaller: smooth
    OBDrawSlice(g, a.img, dx, topY, dw, topH, 0, 0, iw, cap, alpha, tint)
    if botY > topY + topH
        OBDrawSlice(g, a.img, dx, topY + topH, dw, botY - topY - topH, 0, cap, iw, ih - 2 * cap, alpha, tint)
    OBDrawSlice(g, a.img, dx, botY, dw, botH, 0, ih - cap, iw, cap, alpha, tint)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5)
}

; the bar picture at its size on screen, recoloured by a gradient pixel by pixel; kept until it changes
OBGradFrame(bx, by, bw, bh, grad, o, frameOnly) {
    static cache := Map()
    s := bw / OBDefIn.w, x := bx - OBDefIn.x * s, y := by - OBDefIn.y * s
    ix := Floor(x), iy := Floor(y), w := Ceil(x + OBDefImg.w * s) - ix, h := Ceil(y + bh + (OBDefImg.h - OBDefIn.h) * s) - iy
    k := Round(x - ix, 3) "," Round(y - iy, 3) "," bw "," bh "," frameOnly "," grad
    if !cache.Has(k) {
        if cache.Count >= 24 {
            for kk, b in cache
                DllCall("gdiplus\GdipDisposeImage", "ptr", b)
            cache.Clear()
        }
        bmp := RLTCanvas(Max(1, w), Max(1, h), &g, 0)
        DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
        OBDrawBarImage(g, bx - ix, by - iy, bw, bh, 100, 0, frameOnly)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
        GRPaintBitmap(bmp, o)
        cache[k] := bmp
    }
    return {bmp: cache[k], x: ix, y: iy, w: w, h: h}
}

; part of a picture (sx, sy, sw, sh) drawn into dx, dy, dw, dh at an opacity %; tint: recolour it to that colour,
; keeping its light and dark (brightness times the colour)
OBDrawSlice(g, img, dx, dy, dw, dh, sx, sy, sw, sh, alpha, tint := 0) {
    cm := Buffer(100, 0), ia := 0
    if tint {
        k := 1.35, t := [(tint >> 16 & 255) / 255 * k, (tint >> 8 & 255) / 255 * k, (tint & 255) / 255 * k]
        for i, lum in [0.3, 0.59, 0.11]              ; row i (the input's red / green / blue), column j (output)
            for j, tc in t
                NumPut("float", lum * tc, cm, ((i - 1) * 5 + j - 1) * 4)
        NumPut("float", 1.0, cm, 24 * 4)
    } else
        for k in [0, 6, 12, 24]
            NumPut("float", 1.0, cm, k * 4)
    NumPut("float", Max(0, Min(100, alpha)) / 100, cm, 18 * 4)
    DllCall("gdiplus\GdipCreateImageAttributes", "ptr*", &ia)
    DllCall("gdiplus\GdipSetImageAttributesColorMatrix", "ptr", ia, "int", 0, "int", 1, "ptr", cm, "ptr", 0, "int", 0)
    DllCall("gdiplus\GdipSetImageAttributesWrapMode", "ptr", ia, "int", 3, "uint", 0, "int", 0)   ; clamp: no seams
    DllCall("gdiplus\GdipDrawImageRectRect", "ptr", g, "ptr", img, "float", dx, "float", dy, "float", dw, "float", dh
        , "float", sx, "float", sy, "float", sw, "float", sh, "int", 2, "ptr", ia, "ptr", 0, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImageAttributes", "ptr", ia)
}

; the bar's clear area (KEEP BAR CLEAR, user 2026-11-30): the inside AND its dark border, never the copper (its edge,
; inner line, curls and notches). Traced once from the close-up (the pixels def-frame.png clears), stored as row runs
; in Builder\def-clear.txt ("y0,y1:x0-x1 ..." in the close-up's pixels), and fitted to the bar exactly like the frame
; picture (OBDrawBarImage: scaled by the bar's width, the middle stretched). Cached per bar box.
global OBClearBands := OBLoadClearBands(), OBClearCache := Map()
OBLoadClearBands() {
    out := []
    try text := FileRead(A_LineFile "\..\def-clear.txt")
    catch
        return out
    for line in StrSplit(text, "`n", "`r") {
        if !RegExMatch(line, "^(\d+),(\d+):(.+)$", &m)
            continue
        runs := []
        for r in StrSplit(Trim(m[3]), " ")
            if RegExMatch(r, "^(\d+)-(\d+)$", &q)
                runs.Push([Integer(q[1]), Integer(q[2])])
        out.Push({y0: Integer(m[1]), y1: Integer(m[2]), runs: runs})
    }
    return out
}

; a GDI+ region in screen pixels (0 when the bands are missing)
OBClearRegion(bar) {
    if !OBClearBands.Length
        return 0
    key := bar.x "," bar.y "," bar.w "," bar.h
    if OBClearCache.Has(key)
        return OBClearCache[key]
    if OBClearCache.Count > 8 {
        for k, r in OBClearCache
            DllCall("gdiplus\GdipDeleteRegion", "ptr", r)
        OBClearCache.Clear()
    }
    s := bar.w / OBDefIn.w, cap := OBGuideCap, ih := OBDefImg.h
    topY := bar.y - OBDefIn.y * s, botY := bar.y + bar.h + (ih - OBDefIn.y - OBDefIn.h) * s - cap * s
    midS := (botY - topY - cap * s) / (ih - 2 * cap)
    MapY(iy) => iy <= cap ? topY + iy * s : iy >= ih - cap ? botY + (iy - (ih - cap)) * s : topY + cap * s + (iy - cap) * midS
    ; whole pixels: a run from x0 to x1 clears the pixels whose middle is inside it, rounded the same on both sides
    ; (user, 2026-12-01: the old - 0.5 shift cleared the left dark column but not the right one)
    MapX(ix) => Round(bar.x - OBDefIn.x * s + ix * s)
    path := 0, rg := 0
    DllCall("gdiplus\GdipCreatePath", "int", 1, "ptr*", &path)
    for b in OBClearBands {
        y0 := Round(MapY(b.y0)), y1 := Round(MapY(b.y1))
        if y1 <= y0
            continue
        for r in b.runs
            if (x1 := MapX(r[2])) > (x0 := MapX(r[1]))
                DllCall("gdiplus\GdipAddPathRectangle", "ptr", path, "float", x0, "float", y0, "float", x1 - x0, "float", y1 - y0)
    }
    DllCall("gdiplus\GdipCreateRegionPath", "ptr", path, "ptr*", &rg)
    DllCall("gdiplus\GdipDeletePath", "ptr", path)
    return OBClearCache[key] := rg
}

; small text that wraps onto more lines inside w x h (notes)
OBWrapText(g, s, x, y, w, h, size, argb) {
    if !RLFont.fam
        RLFontInit(A_LineFile "\..\..\..\..\core\fonts")
    font := 0, fmt := 0, br := 0, rc := Buffer(16)
    NumPut("float", x, "float", y, "float", w, "float", h, rc)
    DllCall("gdiplus\GdipCreateFont", "ptr", RLFont.fam, "float", size, "int", 1, "int", 2, "ptr*", &font)
    DllCall("gdiplus\GdipCreateStringFormat", "int", 0, "int", 0, "ptr*", &fmt)
    DllCall("gdiplus\GdipCreateSolidFill", "uint", argb, "ptr*", &br)
    DllCall("gdiplus\GdipDrawString", "ptr", g, "wstr", s, "int", -1, "ptr", font, "ptr", rc, "ptr", fmt, "ptr", br)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", br)
    DllCall("gdiplus\GdipDeleteStringFormat", "ptr", fmt)
    DllCall("gdiplus\GdipDeleteFont", "ptr", font)
}

OBLayerFiles(l) {
    files := []
    for k, v in l.OwnProps()
        if (k = "file" || RegExMatch(k, "_file$")) && v != ""
            files.Push(v)
    return files
}

; the GIF frames showing now across these layers ("" when nothing animates)
OBFramesKey(layers) {
    k := ""
    for l in layers
        if !l.hidden
            for f in OBLayerFiles(l)
                if (a := BOAnim(f)).delays.Length > 1
                    k .= BOGifFrame(a.delays, A_TickCount - BOAnimT0) ","
    return k
}

; the box around everything these parts draw (screen pixels), or "" for none
OBBounds(parts) {
    x1 := "", y1 := "", x2 := "", y2 := ""
    for pt in parts {
        b := OBRotBox(pt.x, pt.y, pt.w, pt.h, pt.rot)
        x1 := x1 = "" ? b.x : Min(x1, b.x), y1 := y1 = "" ? b.y : Min(y1, b.y)
        x2 := x2 = "" ? b.x + b.w : Max(x2, b.x + b.w), y2 := y2 = "" ? b.y + b.h : Max(y2, b.y + b.h)
    }
    if x1 = ""
        return ""
    x1 := Floor(x1), y1 := Floor(y1), x2 := Ceil(x2), y2 := Ceil(y2)          ; whole pixels (turned parts aren't)
    return {x: x1 - 3, y: y1 - 3, w: x2 - x1 + 6, h: y2 - y1 + 6}            ; room for outlines
}
