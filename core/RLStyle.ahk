
global RLCutLog := A_Args.Length && A_Args[1] = "--preview" && InStr(A_ScriptName, "RLTools") ? A_Temp "\rltools-cut.txt" : ""
if RLCutLog != ""
    try FileDelete(RLCutLog)
global RL := {cv: Map(), bevel: false, sizing: false, big: Map(), cutG: 0, cutT: 0, cutB: 0, dark: 0xFF423529, copper: 0xFFE6AB71, copperIn: 0xFFC99764
    , fill: 0xFFF4D4AC, shade: 0xFFDFC29D, shadeTop: 0xFFC9AF8E
    , inFill: 0xFFE9C9A2, inShade: 0xFFD3B791, inTop: 0xFFBFA584
    , hovFill: 0xFFAB9478, hovTop: 0xFF8D7A63
    , selFill: 0xFFFAECDA, selShade: 0xFFE3CBAE
    , swap: false
    , disFill: 0xFFC9B8A0, disText: 0xFF7A6A55
    , panel: 0xFF2A1F14, ink: 0xFF2F2912, gold: 0xFFFFDDA2
    , gem: 0xFFBA0000, green: 0xFF3E8E3E
    , sub: 0xFF5A4A36
    , th: "", tw: Map(), gen: 0, vines: 1, plain: Map()}
#Include %A_LineFile%\..\ThemeLogic.ahk
RLCol(argb) => RL.th != "" && RL.th.Has(argb & 0xFFFFFF) ? argb & 0xFF000000 | RL.th[argb & 0xFFFFFF] : argb
RLTone(g, argb) => RL.th = "" || RL.plain.Has(g) ? argb : !(argb & 0xFFFFFF) && argb >>> 24 < 0x80 && RL.th.Has("light") ? (argb >>> 24) // 3 << 24 : RLCol(argb)
RLThemeUse(roles) => (RL.th := TMTable(roles), RL.tw := TMWords(roles), RL.gen += 1)
RLThemeLoad(ini) {
    RLThemeUse(TMRead(IniRead(ini, "Theme", "Colours", ""))), RL.vines := Max(0, Min(2, Integer(IniRead(ini, "Theme", "Vines", 1)))), RL.gen += 1
}

global RLVinePal := Map("G", 0xFF4E8A3A, "g", 0xFF2F5E26, "L", 0xFF7CC25A, "F", 0xFFE8B84A, "P", 0xFFD86AA0)
global RLVineStrip := ["....LL......LL......", "..LLGGg..gGGLL..L...", "gGGGGGGGGGGGGGGGGGGG", "...g..LLg...gLL..gg.", "......LL.....L...LL."]
global RLVineHang := ["gG..", ".GL.", ".GLL", "gG..", "G...", "GL..", "LGG.", ".gG.", "..G.", ".LG.", "LLg.", ".G..", ".G..", "gGL.", "..GL", "..g."]
global RLVineTuft := ["...L..L.", ".L.GL.GL", "GGgGGgGG"]
global RLFlower := [".P.", "PFP", ".P."]

RLVines(g, x, y, w, h) {
    if !RL.vines
        return
    pal := RLVinePal
    if RL.vines = 2
        b := RLCol(0xFFE6AB71), p := RLCol(0xFF2A1F14), pal := Map("G", 0xFF000000 | TMMix(b & 0xFFFFFF, p & 0xFFFFFF, 0.35), "g", 0xFF000000 | TMMix(b & 0xFFFFFF, p & 0xFFFFFF, 0.6)
            , "L", b, "F", RLCol(0xFFFFF8EE), "P", RLCol(0xFFFFDDA2))
    n := Min(7, (w * 45 // 100) // 38 + 1)
    loop n
        RLPixelArt(g, RLVineStrip, x - 4 + (A_Index - 1) * 38, y + 1, 2, pal)
    loop Min(3, (h * 35 // 100) // 32 + 1)
        RLPixelArt(g, RLVineHang, x + 2, y + 8 + (A_Index - 1) * 32, 2, pal)
    RLPixelArt(g, RLFlower, x + 50, y + 3, 2, pal)
    if n >= 5
        RLPixelArt(g, RLFlower, x + 196, y + 5, 2, pal)
    RLPixelArt(g, RLFlower, x + 8, y + 70, 2, pal)
    RLPixelArt(g, RLVineTuft, x + w - 60, y + h - 10, 2, pal)
    if w >= 360
        RLPixelArt(g, RLVineTuft, x + w - 110, y + h - 10, 2, pal)
}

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

RLPicSet(pic, bmp, back) {
    hbm := 0
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "ptr", bmp, "ptr*", &hbm, "uint", RLCol(back))
    if old := SendMessage(0x172, 0, hbm, pic)
        DllCall("DeleteObject", "ptr", old)
    if SendMessage(0x173, 0, 0, pic) != hbm
        DllCall("DeleteObject", "ptr", hbm)
}

RLGdipStart() {
    DllCall("LoadLibrary", "str", "gdiplus")
    si := Buffer(24, 0), NumPut("uint", 1, si), t := 0
    DllCall("gdiplus\GdiplusStartup", "ptr*", &t, "ptr", si, "ptr", 0)
    return t
}

RLLook(kind) {
    switch kind {
        case "input":    return {fill: RL.inFill, shade: RL.inShade, top: RL.inTop}
        case "hover":    return RL.swap ? {fill: RL.selFill, shade: RL.selShade, top: RL.selShade} : {fill: RL.hovFill, shade: RL.shade, top: RL.hovTop}
        case "selected": return RL.swap ? {fill: RL.hovFill, shade: RL.shade, top: RL.hovTop} : {fill: RL.selFill, shade: RL.selShade, top: RL.selShade}
        case "disabled": return {fill: RL.disFill, shade: RL.disFill, top: RL.disFill}
        default:         return {fill: RL.fill, shade: RL.shade, top: RL.shadeTop}
    }
}

RLCut(g, y, h) => g = RL.cutG && (y > RL.cutB || y + h < RL.cutT)
RLChamfer(g, x, y, w, h, c, argb, raw := false) {
    if w <= 0 || h <= 0 || RLCut(g, y, h)
        return
    mode := 0, b := RLBrush(raw ? argb : RLTone(g, argb), &own)
    DllCall("gdiplus\GdipGetSmoothingMode", "ptr", g, "int*", &mode)
    if mode != 3
        DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 3)
    c := Min(c, (Floor(h) - 1) // 2, (Floor(w) - 1) // 2)
    loop c {
        r := A_Index - 1, i := c - r
        DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", b, "int", x + i, "int", y + r, "int", w - 2 * i, "int", 1)
        DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", b, "int", x + i, "int", y + h - 1 - r, "int", w - 2 * i, "int", 1)
    }
    DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", b, "int", x, "int", y + c, "int", w, "int", h - 2 * c)
    if own
        DllCall("gdiplus\GdipDeleteBrush", "ptr", b)
    if mode != 3
        DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", mode)
}

RLPixel(g, x, y, argb) => RLChamfer(g, x, y, 1, 1, 0, argb)

RLBox(g, x, y, w, h, kind := "normal") {
    if RLCut(g, y, h + 2) || RL.big.Has(g) && RLBoxKept(g, x, y, w, h, kind)
        return
    k := RLLook(kind)
    RLChamfer(g, x, y, w, h, 4, RL.dark)
    RLChamfer(g, x + 1, y + 1, w - 2, h - 2, 3, kind = "selected" ? RL.green : RL.copper)
    RLChamfer(g, x + 2, y + 2, w - 4, h - 4, 2, RL.dark)
    for p in [[x + 3, y + 3], [x + w - 4, y + 3], [x + 3, y + h - 4], [x + w - 4, y + h - 4]]
        RLPixel(g, p[1], p[2], RL.copperIn)
    RLChamfer(g, x + 3, y + 3, w - 6, h - 6, 1, k.shade)
    RLChamfer(g, x + 4, y + 4, w - 7, h - 7, 0, k.fill)
    RLChamfer(g, x + 4, y + 3, w - 8, 1, 0, k.top)
    if RL.bevel && w > 14 && h > 14
        RLBevel(g, x, y, w, h, kind = "input" || kind = "disabled")
}
RLBoxKept(g, x, y, w, h, kind) {
    static kept := Map()
    static gen := 0
    if gen != RL.gen {
        for kk, b in kept
            DllCall("gdiplus\GdipDisposeImage", "ptr", b)
        kept := Map(), gen := RL.gen
    }
    if !kept.Has(k := w "x" h kind RL.bevel RL.swap) {
        if kept.Count >= 250 || RL.sizing || w != Integer(w) || h != Integer(h)
            return false
        bmp := 0, bg := 0
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w * 2, "int", h * 2 + 4, "int", 0, "int", 0xE200B, "ptr", 0, "ptr*", &bmp)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &bg), DllCall("gdiplus\GdipGraphicsClear", "ptr", bg, "uint", 0), RL.plain.Has(bg) && RL.plain.Delete(bg)
        DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", bg, "int", 4), DllCall("gdiplus\GdipScaleWorldTransform", "ptr", bg, "float", 2, "float", 2, "int", 0)
        RLBox(bg, 0, 0, w, h, kind), DllCall("gdiplus\GdipDeleteGraphics", "ptr", bg), kept[k] := bmp
    }
    at := Buffer(8), NumPut("float", x, "float", y, at), st := 0
    DllCall("gdiplus\GdipTransformPoints", "ptr", g, "int", 1, "int", 0, "ptr", at, "int", 1)
    DllCall("gdiplus\GdipSaveGraphics", "ptr", g, "uint*", &st), DllCall("gdiplus\GdipResetWorldTransform", "ptr", g)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", kept[k], "int", Round(NumGet(at, 0, "float")), "int", Round(NumGet(at, 4, "float")), "int", w * 2, "int", h * 2 + 4)
    DllCall("gdiplus\GdipRestoreGraphics", "ptr", g, "uint", st)
    return true
}
RLBevel(g, x, y, w, h, sunk) {
    hi := sunk ? 0x30000000 : 0x78FFFFFF, lo := sunk ? 0x40FFFFFF : 0x38000000, half := (Floor(h) - 8) // 2
    RLChamfer(g, x + 5, y + 4, w - 10, 1, 0, hi), RLChamfer(g, x + 4, y + 5, 1, h - 10, 0, hi)
    RLChamfer(g, x + 5, y + h - 5, w - 10, 1, 0, lo), RLChamfer(g, x + w - 5, y + 5, 1, h - 10, 0, lo)
    if sunk
        return
    RLChamfer(g, x + 5, y + 5, w - 10, Max(1, half // 2), 0, 0x1CFFFFFF)
    RLChamfer(g, x + 5, y + h - 5 - Max(1, half // 2), w - 10, Max(1, half // 2), 0, 0x12000000)
    RLChamfer(g, x + 3, y + h, w - 6, 1, 0, 0x60000000), RLChamfer(g, x + 5, y + h + 1, w - 10, 1, 0, 0x28000000)
}

RLFrame(g, x, y, w, h, deco := true, n := 0) {
    static kept := Map(), gen := 0
    if n {
        if gen != RL.gen {
            for kk, b in kept
                DllCall("gdiplus\GdipDisposeImage", "ptr", b)
            kept := Map(), gen := RL.gen
        }
        if !kept.Has(k := w "x" h "x" n RL.bevel) {
            if kept.Count >= 24 {
                for kk, b in kept
                    DllCall("gdiplus\GdipDisposeImage", "ptr", b)
                kept := Map()
            }
            bmp := 0, bg := 0
            DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w * n, "int", h * n, "int", 0, "int", 0xE200B, "ptr", 0, "ptr*", &bmp)
            DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &bg), DllCall("gdiplus\GdipGraphicsClear", "ptr", bg, "uint", RLCol(RL.panel)), RL.plain.Has(bg) && RL.plain.Delete(bg)
            DllCall("gdiplus\GdipScaleWorldTransform", "ptr", bg, "float", n, "float", n, "int", 0)
            DllCall("gdiplus\GdipSetInterpolationMode", "ptr", bg, "int", 5), DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", bg, "int", 4)
            RLFrame(bg, 0, 0, w, h, deco), DllCall("gdiplus\GdipDeleteGraphics", "ptr", bg), kept[k] := bmp
        }
        st := 0, DllCall("gdiplus\GdipSaveGraphics", "ptr", g, "uint*", &st), DllCall("gdiplus\GdipResetWorldTransform", "ptr", g)
        DllCall("gdiplus\GdipSetCompositingMode", "ptr", g, "int", 1)
        DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", kept[k], "int", x * n, "int", y * n, "int", w * n, "int", h * n)
        DllCall("gdiplus\GdipRestoreGraphics", "ptr", g, "uint", st)
        return
    }
    RLChamfer(g, x, y, w, h, 4, RL.dark)
    RLChamfer(g, x + 1, y + 1, w - 2, h - 2, 3, RL.copper)
    RLChamfer(g, x + 2, y + 2, w - 4, h - 4, 2, RL.dark)
    RLChamfer(g, x + 3, y + 3, w - 6, h - 6, 1, RL.panel)
    if deco
        DllCall("gdiplus\GdipDrawImageI", "ptr", g, "ptr", RLDeco(w, h), "int", x, "int", y)
}

RLDeco(w, h) {
    static cache := Map()
    k := w "x" h (RL.bevel ? "b" : "") RL.gen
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
    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", 0), RL.plain.Has(g) && RL.plain.Delete(g)
    loop (h - 8) // 4
        RLChamfer(g, 4, 4 + (A_Index - 1) * 4, w - 8, 1, 0, 0x07FFFFFF)
    if RL.bevel {
        loop 16
            RLChamfer(g, 4, 4 + (h - 8) * (A_Index - 1) // 16, w - 8, (h - 8) * A_Index // 16 - (h - 8) * (A_Index - 1) // 16, 0, (A_Index < 6 ? 0x0D - 2 * A_Index : 0) << 24 | 0xFFE9BE)
                , RLChamfer(g, 4, 4 + (h - 8) * (A_Index - 1) // 16, w - 8, (h - 8) * A_Index // 16 - (h - 8) * (A_Index - 1) // 16, 0, Max(0, A_Index - 6) * 4 << 24)
        RLChamfer(g, 4, 3, w - 8, 1, 0, 0x60FFE9BE), RLChamfer(g, 3, 4, 1, h - 8, 0, 0x40FFE9BE)
        RLChamfer(g, 4, h - 4, w - 8, 1, 0, 0x80000000), RLChamfer(g, w - 4, 4, 1, h - 8, 0, 0x60000000)
    }
    if w >= 260 && h >= 150
        RLVines(g, 0, 0, w, h)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return cache[k] := bmp
}

RLRgn(x, y, w, h, c := 4) {
    c := Min(c, (Floor(h) - 1) // 2, (Floor(w) - 1) // 2)
    rgn := DllCall("CreateRectRgn", "int", x, "int", y + c, "int", x + w, "int", y + h - c, "ptr")
    loop c {
        r := A_Index - 1, i := c - r
        for yy in [y + r, y + h - 1 - r] {
            part := DllCall("CreateRectRgn", "int", x + i, "int", yy, "int", x + w - i, "int", yy + 1, "ptr")
            DllCall("CombineRgn", "ptr", rgn, "ptr", rgn, "ptr", part, "int", 2)
            DllCall("DeleteObject", "ptr", part)
        }
    }
    return rgn
}

RLPixelArt(g, rows, x, y, scale, pal, raw := false) {
    if RLCut(g, y, rows.Length * scale)
        return
    for ri, row in rows
        loop parse row
            if pal.Has(A_LoopField)
                RLChamfer(g, x + (A_Index - 1) * scale, y + (ri - 1) * scale, scale, scale, 0, pal[A_LoopField], raw)
}

RLFontInit(dir) {
    RLFontFree()
    path := dir "\SourceSans3-Bold.ttf", fam := 0, coll := 0
    try {
        if FileExist(path)
            && !DllCall("gdiplus\GdipNewPrivateFontCollection", "ptr*", &coll)
            && !DllCall("gdiplus\GdipPrivateAddFontFile", "ptr", coll, "wstr", path)
            && !DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Source Sans 3", "ptr", coll, "ptr*", &fam) {
            DllCall("gdi32\AddFontResourceExW", "wstr", path, "uint", 0x10, "ptr", 0)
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

RLText(g, s, x, y, w, h, size, argb, align := 1, raw := false) {
    if RLCut(g, y, h)
        return
    wrap := false
    if s != "" && w > 30 && !InStr(s, "`n") && RLTextWidth(g, s, size) > w + 2 {
        least := Max(8, size * 0.82)
        while size > least && RLTextWidth(g, s, size) > w - 2
            size -= 0.5
        if RLTextWidth(g, s, size) > w + 2 && h >= size * 2.7
            wrap := true
        else if RLCutLog != "" && RLTextWidth(g, s, size) > w + 2
            try FileAppend((pf := %"RLTPreviewFile"%) "`t" s "`t" Round(w) "`n", RLCutLog, "UTF-8")
    }
    argb := raw ? argb : !RL.plain.Has(g) && RL.tw.Has(argb & 0xFFFFFF) ? argb & 0xFF000000 | RL.tw[argb & 0xFFFFFF] : RLTone(g, argb)
    if RL.th != "" && !raw
        argb := RLReads(g, argb, x, y, w, h, size * StrLen(s) * 0.5, align)
    if !RLFont.fam
        RLFontInit(A_LineFile "\..\fonts")
    if RegExMatch(s, "[\x{1F000}-\x{1FAFF}\x{2600}-\x{2712}\x{2717}-\x{27BF}]")
        return RLTextEmoji(g, s, x, y, w, h, size, argb, align)
    rc := Buffer(16)
    NumPut("float", x, "float", y, "float", w, "float", h, rc)
    b := RLBrush(argb, &own)
    DllCall("gdiplus\GdipDrawString", "ptr", g, "wstr", s, "int", -1, "ptr", RLTextFont(size), "ptr", rc, "ptr", RLTextFmt(align, wrap), "ptr", b)
    if own
        DllCall("gdiplus\GdipDeleteBrush", "ptr", b)
}
RLReads(g, argb, x, y, w, h, tw, align := 0) {
    if !RL.cv.Has(g) || RL.plain.Has(g) || argb >>> 24 < 0x60
        return argb
    static p := Buffer(24)
    tw := Min(tw, w - 2), x0 := align = 0 ? x : align = 1 ? x + (w - tw) / 2 : x + w - tw, sum := 0, n := 0
    for f in [0.15, 0.5, 0.85]
        NumPut("float", x0 + tw * f, "float", y + h / 2, p, (A_Index - 1) * 8)
    if DllCall("gdiplus\GdipTransformPoints", "ptr", g, "int", 2, "int", 0, "ptr", p, "int", 3)
        return argb
    loop 3
        if !DllCall("gdiplus\GdipBitmapGetPixel", "ptr", RL.cv[g], "int", Floor(NumGet(p, A_Index * 8 - 8, "float")), "int", Floor(NumGet(p, A_Index * 8 - 4, "float")), "uint*", &c := 0) && c >>> 24 > 0x80
            sum += TMLight(c & 0xFFFFFF), n += 1
    return n ? argb & 0xFF000000 | TMClear(argb & 0xFFFFFF, sum / n) : argb
}
RLTextFont(size) {
    static fonts := Map()
    if fonts.Has(k := RLFont.fam "|" size)
        return fonts[k]
    font := 0, DllCall("gdiplus\GdipCreateFont", "ptr", RLFont.fam, "float", size, "int", 1, "int", 2, "ptr*", &font)
    return fonts[k] := font
}
RLTextFmt(align, wrap := false) {
    static fmts := Map()
    if fmts.Has(k := align (wrap ? "w" : ""))
        return fmts[k]
    fmt := 0
    DllCall("gdiplus\GdipCreateStringFormat", "int", wrap ? 0 : 0x1000, "int", 0, "ptr*", &fmt)
    DllCall("gdiplus\GdipSetStringFormatAlign", "ptr", fmt, "int", align)
    DllCall("gdiplus\GdipSetStringFormatLineAlign", "ptr", fmt, "int", 1)
    DllCall("gdiplus\GdipSetStringFormatTrimming", "ptr", fmt, "int", 3)
    return fmts[k] := fmt
}
RLBrush(argb, &own) {
    static kept := Map()
    own := false
    if kept.Has(argb)
        return kept[argb]
    b := 0, DllCall("gdiplus\GdipCreateSolidFill", "uint", argb, "ptr*", &b)
    if kept.Count >= 300
        own := true
    else
        kept[argb] := b
    return b
}

RLTextFit(g, s, x, y, w, h, size, argb, align := 1, minSize := 8, raw := false) {
    if RLCut(g, y, h)
        return
    if !RLFont.fam
        RLFontInit(A_LineFile "\..\fonts")
    while size > minSize && RLTextWidth(g, s, size) > w - 4
        size -= 0.5
    RLText(g, s, x, y, w, h, size, argb, align, raw)
}

RLTextWidth(g, s, size) {
    static known := Map()
    how := 0, DllCall("gdiplus\GdipGetTextRenderingHint", "ptr", g, "int*", &how)
    if known.Has(k := RLFont.name how "|" size "|" s)
        return known[k]
    if known.Count > 3000
        known.Clear()
    font := 0, fmt := 0, rc := Buffer(16, 0), bb := Buffer(16, 0)
    NumPut("float", 0, "float", 0, "float", 10000, "float", 1000, rc)
    DllCall("gdiplus\GdipCreateFont", "ptr", RLFont.fam, "float", size, "int", 1, "int", 2, "ptr*", &font)
    DllCall("gdiplus\GdipCreateStringFormat", "int", 0x1000 | 0x800, "int", 0, "ptr*", &fmt)
    DllCall("gdiplus\GdipMeasureString", "ptr", g, "wstr", s, "int", -1, "ptr", font, "ptr", rc, "ptr", fmt, "ptr", bb, "ptr", 0, "ptr", 0)
    DllCall("gdiplus\GdipDeleteStringFormat", "ptr", fmt)
    DllCall("gdiplus\GdipDeleteFont", "ptr", font)
    return known[k] := NumGet(bb, 8, "float")
}

global RLEmojiFam := 0
RLTextEmoji(g, s, x, y, w, h, size, argb, align := 1) {
    global RLEmojiFam
    if !RLEmojiFam
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Segoe UI Emoji", "ptr", 0, "ptr*", &RLEmojiFam)
    runs := [], cur := "", curE := -1, i := 1
    while i <= StrLen(s) {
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
    DllCall("gdiplus\GdipCreateStringFormat", "int", 0x1000 | 0x800, "int", 0, "ptr*", &fmt)
    DllCall("gdiplus\GdipSetStringFormatLineAlign", "ptr", fmt, "int", 1)
    for e in [0, 1] {
        f := 0
        DllCall("gdiplus\GdipCreateFont", "ptr", e && RLEmojiFam ? RLEmojiFam : RLFont.fam, "float", size, "int", e ? 0 : 1, "int", 2, "ptr*", &f)
        fonts[e] := f
    }
    widths := []
    for r in runs {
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
