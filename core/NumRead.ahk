global NRT := 0, NRTS := Map()
NRInk(c) => (r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255, Min(r, g, b) >= 120 && Max(r, g, b) - Min(r, g, b) <= 70)
NRV(c) => Max(0, Min(c >> 16 & 255, c >> 8 & 255, c & 255) - 80) / 175
NRFont() {
    for root in [EnvGet("LOCALAPPDATA") "\Roblox\Versions", A_ProgramFiles " (x86)\Roblox\Versions", A_ProgramFiles "\Roblox\Versions"] {
        best := "", at := "0"
        loop files root "\*", "D"
            if FileExist(f := A_LoopFileFullPath "\content\fonts\SourceSansPro-Bold.ttf") && A_LoopFileTimeModified > at
                best := f, at := A_LoopFileTimeModified
        if best != ""
            return best
    }
    return ""
}
NRTemplates() {
    global NRT
    if IsObject(NRT)
        return NRT
    pc := 0, ff := 0, file := NRFont(), NRT := Map()
    if file != "" {
        DllCall("gdiplus\GdipNewPrivateFontCollection", "ptr*", &pc)
        DllCall("gdiplus\GdipPrivateAddFontFile", "ptr", pc, "wstr", file)
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Source Sans Pro", "ptr", pc, "ptr*", &ff)
    }
    if !ff
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Arial", "ptr", 0, "ptr*", &ff)
    loop 10 {
        d := A_Index - 1, z := NRDraw(ff, 96, d "")
        for b in NRGlyphs(z, 0) {
            NRT[d] := {box: b, z: z}
            break
        }
    }
    DllCall("gdiplus\GdipDeleteFontFamily", "ptr", ff)
    if pc
        DllCall("gdiplus\GdipDeletePrivateFontCollection", "ptr*", &pc)
    return NRT
}
NRShrunk(d, w, h) {
    k := d "|" w "|" h
    if NRTS.Has(k)
        return NRTS[k]
    t := NRT[d], b := t.box, z := t.z, sx := b.w / w, sy := b.h / h, v := []
    loop h + 2 {
        cy := A_Index - 2, y1 := b.y + cy * sy, y2 := y1 + sy
        loop w + 2 {
            cx := A_Index - 2, x1 := b.x + cx * sx, x2 := x1 + sx, sum := 0, n := 0
            y := Floor(y1)
            while y < y2 {
                x := Floor(x1)
                while x < x2 {
                    if x >= 0 && y >= 0 && x < z.w && y < z.h
                        sum += NRV(NumGet(z.buf, (y * z.w + x) * 4, "uint"))
                    n++, x++
                }
                y++
            }
            v.Push(n ? sum / n : 0)
        }
    }
    return NRTS[k] := v
}
NRDraw(ff, size, text, sx := 0, sy := 0) {
    f := 0, bmp := 0, g := 0, br := 0, rf := Buffer(16, 0), W := Ceil(size * 1.2) + 8, H := Ceil(size * 1.6) + 8
    if DllCall("gdiplus\GdipCreateFont", "ptr", ff, "float", size, "int", 1, "int", 2, "ptr*", &f) || !f
        DllCall("gdiplus\GdipCreateFont", "ptr", ff, "float", size, "int", 0, "int", 2, "ptr*", &f)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", W, "int", H, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g)
    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", 0xFF000000)
    DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", g, "int", 4)
    DllCall("gdiplus\GdipCreateSolidFill", "uint", 0xFFFFFFFF, "ptr*", &br)
    NumPut("float", 4 + sx, "float", 4 + sy, "float", W - 4, "float", H - 4, rf)
    DllCall("gdiplus\GdipDrawString", "ptr", g, "wstr", text, "int", -1, "ptr", f, "ptr", rf, "ptr", 0, "ptr", br)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", br), DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), DllCall("gdiplus\GdipDeleteFont", "ptr", f)
    z := NRBits(bmp), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    return z
}
NRBits(bmp) {
    DllCall("gdiplus\GdipGetImageWidth", "ptr", bmp, "uint*", &w := 0), DllCall("gdiplus\GdipGetImageHeight", "ptr", bmp, "uint*", &h := 0)
    rc := Buffer(16, 0), NumPut("int", w, rc, 8), NumPut("int", h, rc, 12), bd := Buffer(16 + 2 * A_PtrSize, 0), buf := Buffer(w * h * 4)
    DllCall("gdiplus\GdipBitmapLockBits", "ptr", bmp, "ptr", rc, "uint", 1, "int", 0x26200A, "ptr", bd)
    px := NumGet(bd, 16, "ptr"), stride := NumGet(bd, 8, "int")
    loop h
        DllCall("RtlMoveMemory", "ptr", buf.Ptr + (A_Index - 1) * w * 4, "ptr", px + (A_Index - 1) * stride, "uptr", w * 4)
    DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", bmp, "ptr", bd)
    return {w: w, h: h, buf: buf}
}
NRGlyphs(gr, minH := 6) {
    cols := [], out := []
    loop gr.w {
        x := A_Index - 1, n := 0
        loop gr.h
            n += NRInk(NumGet(gr.buf, ((A_Index - 1) * gr.w + x) * 4, "uint"))
        cols.Push(n)
    }
    x := 0
    while x < gr.w {
        if !cols[x + 1] {
            x++
            continue
        }
        x1 := x
        while x < gr.w && cols[x + 1]
            x++
        y1 := gr.h, y2 := -1
        loop gr.h {
            y := A_Index - 1, xx := x1
            while xx < x
                if NRInk(NumGet(gr.buf, (y * gr.w + xx) * 4, "uint")) {
                    y1 := Min(y1, y), y2 := Max(y2, y)
                    break
                } else
                    xx++
        }
        if y2 - y1 + 1 >= minH
            out.Push({x: x1, y: y1, w: x - x1, h: y2 - y1 + 1})
    }
    return out
}
NRLike(gr, b, d) {
    best := -1
    loop 3 {
        tw := b.w + A_Index - 2
        if tw < 1
            continue
        t := NRShrunk(d, tw, b.h)
        loop 3 {
            ox := A_Index - 2, g := [], sa := 0, sb := 0
            loop b.h + 2 {
                y := b.y + A_Index - 2
                loop tw + 2 {
                    x := b.x + ox + A_Index - 2, g.Push(v := x >= 0 && y >= 0 && x < gr.w && y < gr.h ? NRV(NumGet(gr.buf, (y * gr.w + x) * 4, "uint")) : 0)
                    sa += v, sb += t[g.Length]
                }
            }
            n := g.Length, ma := sa / n, mb := sb / n, xy := 0, xx := 0, yy := 0
            loop n
                a := g[A_Index] - ma, c := t[A_Index] - mb, xy += a * c, xx += a * a, yy += c * c
            if xx && yy
                best := Max(best, xy / Sqrt(xx * yy))
        }
    }
    return best
}
NRRead(gr) {
    for lo in [0, 60, 100, 130]
        if (n := NRRead1(lo ? NRClean(gr, lo) : gr)) >= 0
            return n
    return -1
}
NRClean(gr, lo) {
    out := Buffer(gr.w * gr.h * 4), k := 255 / (255 - lo)
    loop gr.w * gr.h {
        c := NumGet(gr.buf, (A_Index - 1) * 4, "uint"), r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255, m := Min(r, g, b)
        v := Round(Max(0, Min(255, (m - (Max(r, g, b) - m) * 0.7 - lo) * k))), NumPut("uint", v * 0x010101, out, (A_Index - 1) * 4)
    }
    return {w: gr.w, h: gr.h, buf: out}
}
NRComma(small, a, b, tall) {
    if b.x - (a.x + a.w) > tall * 1.2
        return false
    for g in small
        if g.x >= a.x + a.w && g.x + g.w <= b.x && g.h < tall * 0.75 && g.y > a.y + tall * 0.5
            return true
    return false
}
NRRead1(gr) {
    gl := NRGlyphs(gr), s := "", last := "", tall := 0
    if !gl.Length || gl[1].x > 14
        return -1
    for b in gl
        tall := Max(tall, b.h)
    if NRTemplates().Count < 10
        return -1
    small := NRGlyphs(gr, 2)
    for b in gl {
        if b.h < tall * 0.75 && IsObject(last) && A_Index < gl.Length && b.y > last.y + tall * 0.5
            continue
        if b.h < tall * 0.75 || IsObject(last) && b.x - (last.x + last.w) > tall * 0.6 && !NRComma(small, last, b, tall)
            break
        best := -1, bestS := -1e9, next := -1e9
        loop 10
            if (sc := NRLike(gr, b, A_Index - 1)) > bestS
                next := bestS, best := A_Index - 1, bestS := sc
            else
                next := Max(next, sc)
        if bestS < 0.75 || bestS - next < 0.03
            return -1
        s .= best, last := b
    }
    return s = "" || StrLen(s) > 9 ? -1 : Integer(s)
}
