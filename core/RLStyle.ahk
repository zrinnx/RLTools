; ============================================================================
;  RLStyle - the Rogue Lineage look, reusable by every RLTools feature.
;  Everything is pixel-sharp, built like the game's Menu button:
;    1 px dark / 1 px copper / 1 px dark border, 45° stair-step corners,
;    a 1 px shade on the top and left, then the fill.
;  Colours were measured from in-game screenshots (see docs/ROADMAP.md).
;  Needs GDI+ started by the caller. Uses no globals from the macro.
; ============================================================================

global RL := {dark: 0xFF423529, copper: 0xFFE6AB71, copperIn: 0xFFC99764
    , fill: 0xFFF4D4AC, shade: 0xFFDFC29D, shadeTop: 0xFFC9AF8E          ; Menu button
    , inFill: 0xFFE9C9A2, inShade: 0xFFD3B791, inTop: 0xFFBFA584          ; boxes you type / pick in
    , hovFill: 0xFFAB9478, hovTop: 0xFF8D7A63                            ; game's hover: darker
    , selFill: 0xFFFFF8EE, selShade: 0xFFD2CCC4                          ; selected hotbar slot
    , disFill: 0xFFC9B8A0, disText: 0xFF7A6A55
    , panel: 0xFF2A1F14, ink: 0xFF2F2912, gold: 0xFFFFDDA2
    , gem: 0xFFBA0000, green: 0xFF3E8E3E
    , sub: 0xFF5A4A36}                                                   ; second-line text on peach (easier to read)

; the polish (user, 2026-12-04, "apply all" to the mock-up docs/superpowers/samples/gui-polish-mock.png): a vine
; along every big panel's top edge and down its left side, a tuft bottom right, faint rows on the dark panel
global RLVinePal := Map("G", 0xFF4E8A3A, "g", 0xFF2F5E26, "L", 0xFF7CC25A, "F", 0xFFE8B84A, "P", 0xFFD86AA0)
global RLVineStrip := ["....LL......LL......", "..LLGGg..gGGLL..L...", "gGGGGGGGGGGGGGGGGGGG", "...g..LLg...gLL..gg.", "......LL.....L...LL."]
global RLVineHang := ["gG..", ".GL.", ".GLL", "gG..", "G...", "GL..", "LGG.", ".gG.", "..G.", ".LG.", "LLg.", ".G..", ".G..", "gGL.", "..GL", "..g."]
global RLVineTuft := ["...L..L.", ".L.GL.GL", "GGgGGgGG"]
global RLFlower := [".P.", "PFP", ".P."]

RLVines(g, x, y, w, h) {
    n := Min(7, (w * 45 // 100) // 38 + 1)            ; along about half the top
    loop n
        RLPixelArt(g, RLVineStrip, x - 4 + (A_Index - 1) * 38, y + 1, 2, RLVinePal)
    loop Min(3, (h * 35 // 100) // 32 + 1)           ; down about a third of the left side
        RLPixelArt(g, RLVineHang, x + 2, y + 8 + (A_Index - 1) * 32, 2, RLVinePal)
    RLPixelArt(g, RLFlower, x + 50, y + 3, 2, RLVinePal)
    if n >= 5
        RLPixelArt(g, RLFlower, x + 196, y + 5, 2, RLVinePal)
    RLPixelArt(g, RLFlower, x + 8, y + 70, 2, RLVinePal)
    RLPixelArt(g, RLVineTuft, x + w - 60, y + h - 10, 2, RLVinePal)
    if w >= 360
        RLPixelArt(g, RLVineTuft, x + w - 110, y + h - 10, 2, RLVinePal)
}

; a section heading on a dark panel: a leaf, the words in gold, a thin copper rule to the right
RLHeader(g, s, x, y, w, size := 13) {
    RLPixelArt(g, [".L", "LG", "G."], x, y + 6, 2, RLVinePal)
    RLText(g, s, x + 10, y, w - 10, 20, size, RL.gold, 0)
    if !RLFont.fam
        RLFontInit(A_LineFile "\..\fonts")
    rx := x + 18 + Round(RLTextWidth(g, s, size))
    if rx < x + w - 10
        RLChamfer(g, rx, y + 11, x + w - rx, 1, 0, 0x80E6AB71)
}

global RLFont := {name: "", fam: 0, coll: 0, path: ""}

; start GDI+ once for the whole program; returns the token for GdiplusShutdown
; show a GDI+ bitmap in a picture control. Windows may keep its own COPY of it: ours must then be deleted here (until
; 2026-12-06 it wasn't: each redraw of a panel lost over 1 MB, 560 MB after a few minutes)
RLPicSet(pic, bmp, back) {
    hbm := 0
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "ptr", bmp, "ptr*", &hbm, "uint", back)
    if old := SendMessage(0x172, 0, hbm, pic)        ; STM_SETIMAGE
        DllCall("DeleteObject", "ptr", old)
    if SendMessage(0x173, 0, 0, pic) != hbm          ; STM_GETIMAGE
        DllCall("DeleteObject", "ptr", hbm)
}

RLGdipStart() {
    DllCall("LoadLibrary", "str", "gdiplus")
    si := Buffer(24, 0), NumPut("uint", 1, si), t := 0
    DllCall("gdiplus\GdiplusStartup", "ptr*", &t, "ptr", si, "ptr", 0)
    return t
}

; kind: "normal" | "input" | "hover" | "selected" | "disabled"
RLLook(kind) {
    switch kind {
        case "input":    return {fill: RL.inFill, shade: RL.inShade, top: RL.inTop}
        case "hover":    return {fill: RL.hovFill, shade: RL.shade, top: RL.hovTop}
        case "selected": return {fill: RL.selFill, shade: RL.selShade, top: RL.selShade}
        case "disabled": return {fill: RL.disFill, shade: RL.disFill, top: RL.disFill}
        default:         return {fill: RL.fill, shade: RL.shade, top: RL.shadeTop}
    }
}

; rectangle with all four corners cut by a 45° stair of c one-pixel steps
RLChamfer(g, x, y, w, h, c, argb) {
    if w <= 0 || h <= 0
        return
    b := 0, mode := 0
    DllCall("gdiplus\GdipGetSmoothingMode", "ptr", g, "int*", &mode)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 3)
    DllCall("gdiplus\GdipCreateSolidFill", "uint", argb, "ptr*", &b)
    c := Min(c, (h - 1) // 2, (w - 1) // 2)
    loop c {
        r := A_Index - 1, i := c - r
        DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", b, "int", x + i, "int", y + r, "int", w - 2 * i, "int", 1)
        DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", b, "int", x + i, "int", y + h - 1 - r, "int", w - 2 * i, "int", 1)
    }
    DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", b, "int", x, "int", y + c, "int", w, "int", h - 2 * c)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", b)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", mode)
}

RLPixel(g, x, y, argb) => RLChamfer(g, x, y, 1, 1, 0, argb)

; the Menu-button box
RLBox(g, x, y, w, h, kind := "normal") {
    k := RLLook(kind)
    RLChamfer(g, x, y, w, h, 4, RL.dark)
    RLChamfer(g, x + 1, y + 1, w - 2, h - 2, 3, RL.copper)
    RLChamfer(g, x + 2, y + 2, w - 4, h - 4, 2, RL.dark)
    for p in [[x + 3, y + 3], [x + w - 4, y + 3], [x + 3, y + h - 4], [x + w - 4, y + h - 4]]
        RLPixel(g, p[1], p[2], RL.copperIn)
    RLChamfer(g, x + 3, y + 3, w - 6, h - 6, 1, k.shade)
    RLChamfer(g, x + 4, y + 4, w - 7, h - 7, 0, k.fill)
    RLChamfer(g, x + 4, y + 3, w - 8, 1, 0, k.top)
}

; a dark panel in the same copper frame; deco: faint rows, and vines on panels big enough for them
RLFrame(g, x, y, w, h, deco := true) {
    RLChamfer(g, x, y, w, h, 4, RL.dark)
    RLChamfer(g, x + 1, y + 1, w - 2, h - 2, 3, RL.copper)
    RLChamfer(g, x + 2, y + 2, w - 4, h - 4, 2, RL.dark)
    RLChamfer(g, x + 3, y + 3, w - 6, h - 6, 1, RL.panel)
    if deco
        DllCall("gdiplus\GdipDrawImageI", "ptr", g, "ptr", RLDeco(w, h), "int", x, "int", y)
}

; the faint rows and vines for a w x h panel, drawn once into a see-through picture and kept (drawing them pixel by
; pixel on every redraw made the menu's scrolling lag; user, 2026-12-04)
RLDeco(w, h) {
    static cache := Map()
    k := w "x" h
    if cache.Has(k)
        return cache[k]
    if cache.Count > 40 {
        for kk, b in cache
            DllCall("gdiplus\GdipDisposeImage", "ptr", b)
        cache.Clear()
    }
    bmp := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g)
    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", 0)
    loop (h - 8) // 4
        RLChamfer(g, 4, 4 + (A_Index - 1) * 4, w - 8, 1, 0, 0x07FFFFFF)
    if w >= 260 && h >= 150
        RLVines(g, 0, 0, w, h)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return cache[k] := bmp
}

; window region covering exactly what RLChamfer(x, y, w, h, c) fills. Caller owns it.
RLRgn(x, y, w, h, c := 4) {
    c := Min(c, (h - 1) // 2, (w - 1) // 2)
    rgn := DllCall("CreateRectRgn", "int", x, "int", y + c, "int", x + w, "int", y + h - c, "ptr")
    loop c {
        r := A_Index - 1, i := c - r
        for yy in [y + r, y + h - 1 - r] {
            part := DllCall("CreateRectRgn", "int", x + i, "int", yy, "int", x + w - i, "int", yy + 1, "ptr")
            DllCall("CombineRgn", "ptr", rgn, "ptr", rgn, "ptr", part, "int", 2)      ; RGN_OR
            DllCall("DeleteObject", "ptr", part)
        }
    }
    return rgn
}

; rows: array of strings; pal: Map char -> ARGB; other chars are transparent
RLPixelArt(g, rows, x, y, scale, pal) {
    for ri, row in rows
        loop parse row
            if pal.Has(A_LoopField)
                RLChamfer(g, x + (A_Index - 1) * scale, y + (ri - 1) * scale, scale, scale, 0, pal[A_LoopField])
}

; loads the bundled font for GDI+ and for Gui.SetFont; falls back to Segoe UI. Never throws.
RLFontInit(dir) {
    RLFontFree()
    path := dir "\SourceSans3-Bold.ttf", fam := 0, coll := 0
    try {
        if FileExist(path)
            && !DllCall("gdiplus\GdipNewPrivateFontCollection", "ptr*", &coll)
            && !DllCall("gdiplus\GdipPrivateAddFontFile", "ptr", coll, "wstr", path)
            && !DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Source Sans 3", "ptr", coll, "ptr*", &fam) {
            DllCall("gdi32\AddFontResourceExW", "wstr", path, "uint", 0x10, "ptr", 0)   ; FR_PRIVATE
            RLFont.name := "Source Sans 3", RLFont.fam := fam, RLFont.coll := coll, RLFont.path := path
            return RLFont.name
        }
    }
    if coll
        DllCall("gdiplus\GdipDeletePrivateFontCollection", "ptr*", &coll)
    DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Segoe UI", "ptr", 0, "ptr*", &fam)
    RLFont.name := "Segoe UI", RLFont.fam := fam
    return RLFont.name
}

RLFontFree() {
    if RLFont.fam
        DllCall("gdiplus\GdipDeleteFontFamily", "ptr", RLFont.fam)
    if RLFont.path != ""
        DllCall("gdi32\RemoveFontResourceExW", "wstr", RLFont.path, "uint", 0x10, "ptr", 0)
    if RLFont.coll {
        coll := RLFont.coll
        DllCall("gdiplus\GdipDeletePrivateFontCollection", "ptr*", &coll)
    }
    RLFont.name := "", RLFont.fam := 0, RLFont.coll := 0, RLFont.path := ""
}

; bold text, size in pixels, line-centred, ellipsis. align: 0 left, 1 centre, 2 right
RLText(g, s, x, y, w, h, size, argb, align := 1) {
    if !RLFont.fam
        RLFontInit(A_LineFile "\..\fonts")
    if RegExMatch(s, "[\x{1F000}-\x{1FAFF}\x{2600}-\x{2712}\x{2717}-\x{27BF}]")   ; (not ✓ ✕: they stay in the RL font)     ; emojis: the RL font has none (user, 2026-12-01)
        return RLTextEmoji(g, s, x, y, w, h, size, argb, align)
    font := 0, fmt := 0, b := 0, rc := Buffer(16)
    NumPut("float", x, "float", y, "float", w, "float", h, rc)
    DllCall("gdiplus\GdipCreateFont", "ptr", RLFont.fam, "float", size, "int", 1, "int", 2, "ptr*", &font)
    DllCall("gdiplus\GdipCreateStringFormat", "int", 0x1000, "int", 0, "ptr*", &fmt)
    DllCall("gdiplus\GdipSetStringFormatAlign", "ptr", fmt, "int", align)
    DllCall("gdiplus\GdipSetStringFormatLineAlign", "ptr", fmt, "int", 1)
    DllCall("gdiplus\GdipSetStringFormatTrimming", "ptr", fmt, "int", 3)
    DllCall("gdiplus\GdipCreateSolidFill", "uint", argb, "ptr*", &b)
    DllCall("gdiplus\GdipDrawString", "ptr", g, "wstr", s, "int", -1, "ptr", font, "ptr", rc, "ptr", fmt, "ptr", b)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", b)
    DllCall("gdiplus\GdipDeleteStringFormat", "ptr", fmt)
    DllCall("gdiplus\GdipDeleteFont", "ptr", font)
}

; RLText, but the size steps down (to minSize) until the text fits on one line instead of ending in "…"
; (user, 2026-12-04: ADVANCED PROSTHETIC ARM ended in "…")
RLTextFit(g, s, x, y, w, h, size, argb, align := 1, minSize := 8) {
    if !RLFont.fam
        RLFontInit(A_LineFile "\..\fonts")
    while size > minSize && RLTextWidth(g, s, size) > w - 4
        size -= 0.5
    RLText(g, s, x, y, w, h, size, argb, align)
}

; how wide s is in the RL font at size (pixels)
RLTextWidth(g, s, size) {
    font := 0, fmt := 0, rc := Buffer(16, 0), bb := Buffer(16, 0)
    NumPut("float", 0, "float", 0, "float", 10000, "float", 1000, rc)
    DllCall("gdiplus\GdipCreateFont", "ptr", RLFont.fam, "float", size, "int", 1, "int", 2, "ptr*", &font)
    DllCall("gdiplus\GdipCreateStringFormat", "int", 0x1000 | 0x800, "int", 0, "ptr*", &fmt)
    DllCall("gdiplus\GdipMeasureString", "ptr", g, "wstr", s, "int", -1, "ptr", font, "ptr", rc, "ptr", fmt, "ptr", bb, "ptr", 0, "ptr", 0)
    DllCall("gdiplus\GdipDeleteStringFormat", "ptr", fmt)
    DllCall("gdiplus\GdipDeleteFont", "ptr", font)
    return NumGet(bb, 8, "float")
}

; text with emojis in it: the emoji parts in Windows' emoji font (one colour: GDI+ can't draw colour emojis), the
; rest in the RL font, one after another on one line; align 0 left, 1 centre, 2 right
global RLEmojiFam := 0
RLTextEmoji(g, s, x, y, w, h, size, argb, align := 1) {
    global RLEmojiFam
    if !RLEmojiFam
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Segoe UI Emoji", "ptr", 0, "ptr*", &RLEmojiFam)
    runs := [], cur := "", curE := -1, i := 1
    while i <= StrLen(s) {                           ; split into emoji / plain runs (a surrogate pair stays whole)
        ch := SubStr(s, i, 1), c := Ord(ch)
        if c >= 0xD800 && c <= 0xDBFF
            ch := SubStr(s, i, 2)
        e := c >= 0xD800 && c <= 0xDFFF || c >= 0x2600 && c <= 0x27BF || c = 0xFE0F || c = 0x200D
        if e != curE && cur != ""
            runs.Push([cur, curE]), cur := ""
        cur .= ch, curE := e, i += StrLen(ch)
    }
    if cur != ""
        runs.Push([cur, curE])
    fmt := 0, b := 0, total := 0, fonts := Map()
    DllCall("gdiplus\GdipCreateStringFormat", "int", 0x1000 | 0x800, "int", 0, "ptr*", &fmt)   ; no wrap, keep spaces
    DllCall("gdiplus\GdipSetStringFormatLineAlign", "ptr", fmt, "int", 1)
    for e in [0, 1] {
        f := 0
        DllCall("gdiplus\GdipCreateFont", "ptr", e && RLEmojiFam ? RLEmojiFam : RLFont.fam, "float", size, "int", e ? 0 : 1, "int", 2, "ptr*", &f)
        fonts[e] := f
    }
    widths := []
    for r in runs {                                  ; measure each run
        rc := Buffer(16, 0), bb := Buffer(16, 0)
        NumPut("float", 0, "float", 0, "float", 10000, "float", h, rc)
        DllCall("gdiplus\GdipMeasureString", "ptr", g, "wstr", r[1], "int", -1, "ptr", fonts[r[2]], "ptr", rc, "ptr", fmt, "ptr", bb, "ptr", 0, "ptr", 0)
        widths.Push(NumGet(bb, 8, "float")), total += NumGet(bb, 8, "float")
    }
    cx := align = 1 ? x + (w - total) / 2 : align = 2 ? x + w - total : x
    DllCall("gdiplus\GdipCreateSolidFill", "uint", argb, "ptr*", &b)
    for i, r in runs {
        if cx >= x + w
            break
        rc := Buffer(16)
        NumPut("float", cx, "float", y, "float", Min(widths[i], x + w - cx), "float", h, rc)
        DllCall("gdiplus\GdipDrawString", "ptr", g, "wstr", r[1], "int", -1, "ptr", fonts[r[2]], "ptr", rc, "ptr", fmt, "ptr", b)
        cx += widths[i]
    }
    DllCall("gdiplus\GdipDeleteBrush", "ptr", b)
    for e, f in fonts
        DllCall("gdiplus\GdipDeleteFont", "ptr", f)
    DllCall("gdiplus\GdipDeleteStringFormat", "ptr", fmt)
}
