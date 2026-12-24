
global BNEm := 20, BNBox := 23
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

BNFontFile() {
    tail := "\content\fonts\RomanAntique.otf"
    try if FileExist(f := RegExReplace(ProcessGetPath("RobloxPlayerBeta.exe"), "\\[^\\]+$") tail)
        return f
    best := "", newest := 0
    local_ := EnvGet("LOCALAPPDATA")
    for dir in [local_ "\Roblox", local_ "\Bloxstrap", local_ "\Fishstrap", EnvGet("ProgramFiles(x86)") "\Roblox", A_ProgramFiles "\Roblox"]
        loop files dir "\Versions\*", "D"
            if FileExist(A_LoopFileFullPath tail) && A_LoopFileTimeModified > newest
                best := A_LoopFileFullPath tail, newest := A_LoopFileTimeModified
    return best
}

BNText(text) => StrUpper(Trim(RegExReplace(text, "[|\r\n\t]")))

BNWho() => IsObject(a := YACur()) ? BNText(YAV(a.v, "Account|Game")) : ""
BNOf(l) => l.file = "*" ? BNWho() : BNText(l.file)
BNFit() {
    static said := ""
    s := BNWho()
    for l in BOLayers
        if l.kind = "name" && l.file = "*" && s != "" && (said != s || l.w < 9)
            l.w := BNSize(s, l.h)
    said := s
}
BNSoon() {
    for l in BOLayers
        if l.kind = "name" && l.file = "*" {
            SetTimer BODraw, -30
            return
        }
}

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

BNWidth(s, em) {
    dc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr"), font := BNMakeFont(em * 4), sz := Buffer(8, 0)
    old := DllCall("SelectObject", "ptr", dc, "ptr", font, "ptr")
    DllCall("gdi32\GetTextExtentPoint32W", "ptr", dc, "wstr", s, "int", StrLen(s), "ptr", sz)
    DllCall("SelectObject", "ptr", dc, "ptr", old), DllCall("DeleteObject", "ptr", font), DllCall("DeleteDC", "ptr", dc)
    return NumGet(sz, 0, "int") / 4
}
BNSize(text, h) => Max(8, Ceil(BNWidth(BNText(text), h * BNEm / BNBox) + 4 * h / BNBox))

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
    key := BNOf(l) "|" w "x" h "|" tint "|" grad "|" l.div "|" BNFont()
    if BNArts.Has(key)
        return BNArts[key]
    if BNArts.Count >= 12 {
        for k, b in BNArts
            DllCall("gdiplus\GdipDisposeImage", "ptr", b)
        BNArts.Clear()
    }
    s := BNOf(l), em := 4 * h * BNEm / BNBox, k := 4 * h / BNBox
    bw := Max(8, Round(BNSize(s, h) * 4)), bh := h * 4, x := Round(2 * k), y := Round(k), r := Max(1, Round(k))
    d := BNDraw(s, em, bw, bh, x, y, [[0, 0]]), ink := BNShrink(d, w, h), BNFree(d)
    d := BNDraw(s, em, bw, bh, x, y, [[-r, -r], [0, -r], [r, -r], [-r, 0], [r, 0], [-r, r], [0, r], [r, r]]), rim := BNShrink(d, w, h), BNFree(d)
    o := grad != "" ? GRParse(grad) : "", geo := IsObject(o) ? GRGeo(o, w, h) : "", lut := []
    if IsObject(o)
        loop 256
            lut.Push(GRAt(o, (A_Index - 1) / 255))
    line := l.div ? l.div : 0xFF423529, most := l.div ? 1 : 0.8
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
    b := 0, art := RLTCanvas(w, h, &g, 0)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", w * 4, "int", 0x26200A, "ptr", out, "ptr*", &b)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", b, "int", 0, "int", 0, "int", w, "int", h)
    DllCall("gdiplus\GdipDisposeImage", "ptr", b), DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return BNArts[key] := art
}

BNNew(text) => {kind: "name", file: BNText(text), div: 0, dx: -199, yb: 153, w: BNSize(text = "*" ? BNWho() : text, BNBox), h: BNBox, name: text = "*" ? "Your Name" : "Name: " BNText(text), alpha: 100
    , hidden: false, tint: 0, keep: false, grad: "", ticks: []}
BNAdd(text) {
    if BNText(text) = ""
        return
    if BNFont() = "" {
        ToolTip "The game's font wasn't found (is Roblox installed?). It shows in another font until it is."
        SetTimer () => ToolTip(), -4000
    }
    BOPutOnTop(BNNew(text)), BOAdded(), BOResizePanel(), BORenderPanel()
    if text = "*" && BNWho() = ""
        BNAskWho()
}
BNAskWho() {
    if !IsObject(a := YACur())
        return PRTip("It shows the account you're on. Open ACCOUNTS and click I'M ON THIS on yours.")
    RLTAsk("The name over your health bar on " YAName(a.v) ", all of it", "", (t) => YAClean(t, 60) = "" ? 0 : YAChange(a.id, (v) => v["Account|Game"] := YAClean(t, 60)), , , 320)
}
BNMenu(l, mx, my) {
    items := ["THE ACCOUNT YOU'RE ON", "ANOTHER TEXT..."]
    if l.file = "*" && IsObject(YACur())
        items.InsertAt(2, BNWho() = "" ? "TYPE ITS NAME IN THE GAME" : "CHANGE " BNWho())
    Pick(t) {
        if t = "ANOTHER TEXT..."
            return RLTAsk("The text", l.file = "*" ? BNWho() : l.file, BNSetText.Bind(l), , , 260)
        if t != "THE ACCOUNT YOU'RE ON"
            return BNAskWho()
        l.file := "*", l.name := "Your Name", l.w := BNSize(BNWho(), l.h)
        BOSave(), BODraw(), BORenderPanel()
        if BNWho() = ""
            BNAskWho()
    }
    RLTDropdown(items, mx, my, 240, Pick)
}
BNSetText(l, text) {
    if (t := BNText(text)) = ""
        return
    wide := l.file = "*" ? 1 : l.w / BNSize(l.file, l.h)
    if l.name = "Name: " l.file || l.name = "Your Name"
        l.name := "Name: " t
    l.file := t, l.w := Max(8, Round(BNSize(t, l.h) * wide))
    BOSave(), BODraw(), BORenderPanel()
}
