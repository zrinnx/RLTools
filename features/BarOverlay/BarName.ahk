; ============================================================================
;  BarName - the General Overlay's NAME asset (user, 2026-12-08), included by BarOverlay.ahk: any name in the letters the
;  game writes it in over the health bar, in your colour or gradient, with the game's dark outline (or your own).
;  The font is "Roman Antique" (compared with the user's screenshot: 20 px, capitals). It isn't part of RLTools: it's
;  read from the Roblox on this PC (content\fonts\RomanAntique.otf), into memory, so Roblox's files are never held open.
;  GDI+ can't draw this kind of font (.otf), so GDI draws it 4 times as big, black and white, and it's made smaller.
;    A layer: kind "name", file = the text, tint / grad = its colour (0 = white), div = its outline's colour (0 = the game's)
;    BNFont()               the font's name, loaded once ("" = no Roblox found: Georgia is used)
;    BNSize(text, h)        how wide the text is in a box h px tall (both with room for the outline)
;    BNArt(l, w, h)         the layer's picture (kept, don't dispose)
; ============================================================================

global BNEm := 20, BNBox := 23                       ; the game's size: letters 20 px, a box 23 px tall round them
global BNArts := Map()

BNFont() {
    static name := -1, tried := 0, handle := 0
    if name != -1 && name != "" || A_TickCount - tried < 10000 && tried
        return name = -1 ? "" : name
    tried := A_TickCount, name := ""
    if (f := BNFontFile()) = ""
        return ""
    try data := FileRead(f, "RAW")
    catch
        return ""
    n := 0
    if handle := DllCall("gdi32\AddFontMemResourceEx", "ptr", data, "uint", data.Size, "ptr", 0, "uint*", &n, "ptr")
        name := "Roman Antique"
    return name
}

; the Roblox that is running, else the newest one installed (also Bloxstrap / Fishstrap)
BNFontFile() {
    tail := "\content\fonts\RomanAntique.otf"
    try if FileExist(f := RegExReplace(ProcessGetPath("RobloxPlayerBeta.exe"), "\\[^\\]+$") tail)
        return f
    best := "", newest := ""
    local_ := EnvGet("LOCALAPPDATA")
    for dir in [local_ "\Roblox", local_ "\Bloxstrap", local_ "\Fishstrap", EnvGet("ProgramFiles(x86)") "\Roblox", A_ProgramFiles "\Roblox"]
        loop files dir "\Versions\*", "D"
            if FileExist(A_LoopFileFullPath tail) && A_LoopFileTimeModified > newest
                best := A_LoopFileFullPath tail, newest := A_LoopFileTimeModified
    return best
}

BNText(text) => StrUpper(Trim(RegExReplace(text, "[|\r\n\t]")))        ; the game writes it in capitals

; GDI draws s, em px tall, white on black at every offset in at; returns {w, h, bits, ...} (BNFree)
BNDraw(s, em, w, h, x, y, at) {
    dc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr"), bits := 0
    bi := Buffer(40, 0), NumPut("uint", 40, "int", w, "int", -h, "ushort", 1, "ushort", 32, bi)
    hbm := DllCall("CreateDIBSection", "ptr", dc, "ptr", bi, "uint", 0, "ptr*", &bits, "ptr", 0, "uint", 0, "ptr")
    o1 := DllCall("SelectObject", "ptr", dc, "ptr", hbm, "ptr")
    font := BNMakeFont(em), o2 := DllCall("SelectObject", "ptr", dc, "ptr", font, "ptr")
    DllCall("SetBkMode", "ptr", dc, "int", 1), DllCall("SetTextColor", "ptr", dc, "uint", 0xFFFFFF)
    for p in at
        DllCall("gdi32\TextOutW", "ptr", dc, "int", x + p[1], "int", y + p[2], "wstr", s, "int", StrLen(s))
    DllCall("GdiFlush")
    DllCall("SelectObject", "ptr", dc, "ptr", o2), DllCall("DeleteObject", "ptr", font)
    return {w: w, h: h, bits: bits, dc: dc, hbm: hbm, old: o1}
}
BNFree(d) {
    DllCall("SelectObject", "ptr", d.dc, "ptr", d.old), DllCall("DeleteObject", "ptr", d.hbm), DllCall("DeleteDC", "ptr", d.dc)
}
BNMakeFont(em) => DllCall("CreateFontW", "int", -Round(em), "int", 0, "int", 0, "int", 0, "int", 400, "uint", 0, "uint", 0, "uint", 0, "uint", 1
    , "uint", 0, "uint", 0, "uint", 4, "uint", 0, "wstr", BNFont() = "" ? "Georgia" : BNFont(), "ptr")

; the text's width in px at em
BNWidth(s, em) {
    dc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr"), font := BNMakeFont(em * 4), sz := Buffer(8, 0)
    old := DllCall("SelectObject", "ptr", dc, "ptr", font, "ptr")
    DllCall("gdi32\GetTextExtentPoint32W", "ptr", dc, "wstr", s, "int", StrLen(s), "ptr", sz)
    DllCall("SelectObject", "ptr", dc, "ptr", old), DllCall("DeleteObject", "ptr", font), DllCall("DeleteDC", "ptr", dc)
    return NumGet(sz, 0, "int") / 4
}
BNSize(text, h) => Max(8, Ceil(BNWidth(BNText(text), h * BNEm / BNBox) + 4 * h / BNBox))

; a GDI drawing made smaller to w x h: its pixels ({w, h, buf}; any channel = how much is covered)
BNShrink(d, w, h) {
    src := 0, bmp := RLTCanvas(w, h, &g, 0xFF000000)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", d.w, "int", d.h, "int", d.w * 4, "int", 0x22009, "ptr", d.bits, "ptr*", &src)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 6), DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", src, "int", 0, "int", 0, "int", w, "int", h)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), DllCall("gdiplus\GdipDisposeImage", "ptr", src)
    px := RLTBitmapPixels(bmp), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    return px
}

BNArt(l, w, h) {
    grad := l.HasProp("grad") ? l.grad : "", tint := l.HasProp("tint") && l.tint ? l.tint : 0xFFFFFFFF
    key := l.file "|" w "x" h "|" tint "|" grad "|" l.div "|" BNFont()
    if BNArts.Has(key)
        return BNArts[key]
    if BNArts.Count >= 12 {                          ; resizing or editing a gradient makes many
        for k, b in BNArts
            DllCall("gdiplus\GdipDisposeImage", "ptr", b)
        BNArts.Clear()
    }
    s := BNText(l.file), em := 4 * h * BNEm / BNBox, k := 4 * h / BNBox          ; k = one game pixel, at 4 times the size
    bw := Max(8, Round(BNSize(s, h) * 4)), bh := h * 4, x := Round(2 * k), y := Round(k), r := Max(1, Round(k))
    d := BNDraw(s, em, bw, bh, x, y, [[0, 0]]), ink := BNShrink(d, w, h), BNFree(d)
    d := BNDraw(s, em, bw, bh, x, y, [[-r, -r], [0, -r], [r, -r], [-r, 0], [r, 0], [-r, r], [0, r], [r, r]]), rim := BNShrink(d, w, h), BNFree(d)
    o := grad != "" ? GRParse(grad) : "", geo := IsObject(o) ? GRGeo(o, w, h) : "", lut := []
    if IsObject(o)
        loop 256
            lut.Push(GRAt(o, (A_Index - 1) / 255))
    line := l.div ? l.div : 0xFF423529, most := l.div ? 1 : 0.8                  ; the game's outline is a little see-through
    out := Buffer(w * h * 4, 0)
    loop w * h {
        i := A_Index - 1, a := (NumGet(ink.buf, i * 4, "uint") & 255) / 255, b := (NumGet(rim.buf, i * 4, "uint") & 255) / 255 * most * (1 - a)
        if (t := a + b) < 0.004
            continue
        c := IsObject(o) ? lut[Round(GRSpot(geo, Mod(i, w), i // w) * 255) + 1] : tint
        v := Round(t * 255) << 24
        for sh in [16, 8, 0]
            v |= Round(((c >> sh & 255) * a + (line >> sh & 255) * b) / t) << sh
        NumPut("uint", v, out, i * 4)
    }
    b := 0, art := RLTCanvas(w, h, &g, 0)            ; (a copy: the buffer goes away)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", w * 4, "int", 0x26200A, "ptr", out, "ptr*", &b)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", b, "int", 0, "int", 0, "int", w, "int", h)
    DllCall("gdiplus\GdipDisposeImage", "ptr", b), DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return BNArts[key] := art
}

; a new one sits exactly where the game writes the name
BNNew(text) => {kind: "name", file: BNText(text), div: 0, dx: -199, yb: 153, w: BNSize(text, BNBox), h: BNBox, name: "Name: " BNText(text), alpha: 100
    , hidden: false, tint: 0, keep: false, grad: "", ticks: []}
BNAdd(text) {
    if BNText(text) = ""
        return
    if BNFont() = "" {
        ToolTip "The game's font wasn't found (is Roblox installed?). It shows in another font until it is."
        SetTimer () => ToolTip(), -4000
    }
    BOPutOnTop(BNNew(text)), BOAdded(), BOResizePanel(), BORenderPanel()
}
; another name in the same layer: same height, same left edge, stretched as much as it was
BNSetText(l, text) {
    if (t := BNText(text)) = ""
        return
    wide := l.w / BNSize(l.file, l.h)
    if l.name = "Name: " l.file
        l.name := "Name: " t
    l.file := t, l.w := Max(8, Round(BNSize(t, l.h) * wide))
    BOSave(), BODraw(), BORenderPanel()
}
