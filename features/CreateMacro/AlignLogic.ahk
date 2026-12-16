; ============================================================================
;  AlignLogic - how far is the camera turned away from a macro's start picture? Tested by tests\test_align.ahk.
;  Both pictures are made small and grey, and only their fine detail is kept (day and night, lights: gone). Then the shift
;  between them is looked for: roughly first (every shift on 48 x 27), then finer and finer to a part of a pixel.
;  The HUD, the player list and your own character in the middle are left out (ALOut).
;    ALPic(bmp)        a GDI+ bitmap -> {v: [48, 96, 192 wide levels]}
;    ALRef(pic)        the start picture, made ready for many looks
;    ALFind(ref, pic)  {x, y, fit}: the live picture's things sit x, y further right / down (parts of the picture's width),
;                      fit 0 - 1 = how alike they are once that's taken away. "" = nothing to go by (a plain wall)
;    ALStep(off, gain)   the mouse steps that take that away; gain = picture widths per mouse step
; ============================================================================
ALSizes() => [[48, 27], [96, 54], [192, 108]]
; parts of the picture that aren't the world: [x, y, w, h], 0 - 1
ALOut() => [[0, 0, .12, .07], [.8, 0, .2, .32], [0, .49, .04, .37], [0, .95, .05, .05], [.26, .84, .48, .16], [.36, .34, .28, .5]]

ALPic(bmp) {
    out := {v: []}
    for s in ALSizes() {
        w := s[1], h := s[2]
        a := ALSmall(bmp, w, h), lo := ALSmall(a, w // 6, h // 6), b := ALSmall(lo, w, h)
        ga := ALGrey(a, w, h), gb := ALGrey(b, w, h), f := Buffer(w * h * 4)
        loop w * h
            NumPut("float", NumGet(ga, o := (A_Index - 1) * 4, "float") - NumGet(gb, o, "float"), f, o)
        for x in [a, lo, b]
            DllCall("gdiplus\GdipDisposeImage", "ptr", x)
        out.v.Push({w: w, h: h, f: f})
    }
    ; the same strength everywhere: the usual size of the detail (left-out parts don't count) becomes 1
    for l in out.v {
        n := 0, q := 0.0
        for o in ALSpots(l.w, l.h, 2)
            v := NumGet(l.f, o * 4, "float"), q += v * v, n++
        l.sd := Sqrt(q / Max(1, n)), k := l.sd > 0.02 ? 1 / l.sd : 0
        loop l.w * l.h
            NumPut("float", NumGet(l.f, o := (A_Index - 1) * 4, "float") * k, l.f, o)
    }
    return out
}
ALSmall(src, w, h) {
    static ia := 0
    if !ia                                           ; mirrored past its rim: without that the rim comes out darker
        DllCall("gdiplus\GdipCreateImageAttributes", "ptr*", &ia), DllCall("gdiplus\GdipSetImageAttributesWrapMode", "ptr", ia, "int", 3, "uint", 0, "int", 0)
    bmp := 0, g := 0, sw := 0, sh := 0
    DllCall("gdiplus\GdipGetImageWidth", "ptr", src, "uint*", &sw), DllCall("gdiplus\GdipGetImageHeight", "ptr", src, "uint*", &sh)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", 0, "int", 0x22009, "ptr", 0, "ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 6), DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    DllCall("gdiplus\GdipDrawImageRectRectI", "ptr", g, "ptr", src, "int", 0, "int", 0, "int", w, "int", h, "int", 0, "int", 0, "int", sw, "int", sh, "int", 2, "ptr", ia, "ptr", 0, "ptr", 0)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return bmp
}
ALGrey(bmp, w, h) {
    rc := Buffer(16, 0), NumPut("int", w, "int", h, rc, 8), bd := Buffer(32, 0), out := Buffer(w * h * 4)
    DllCall("gdiplus\GdipBitmapLockBits", "ptr", bmp, "ptr", rc, "uint", 1, "int", 0x22009, "ptr", bd)
    p := NumGet(bd, 16, "ptr"), st := NumGet(bd, 8, "int")
    loop h {
        y := A_Index - 1
        loop w
            c := NumGet(p + y * st + (A_Index - 1) * 4, "uint")
            , NumPut("float", (c >> 16 & 255) * .3 + (c >> 8 & 255) * .59 + (c & 255) * .11, out, (y * w + A_Index - 1) * 4)
    }
    DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", bmp, "ptr", bd)
    return out
}
; the places (numbers in the level) that count: not at the rim, not in ALOut; every step-th
ALSpots(w, h, step := 1) {
    static kept := Map()
    if kept.Has(k := w "x" h "/" step)
        return kept[k]
    out := [], y := 1
    while y < h - 1 {
        x := 1
        while x < w - 1 {
            ok := true
            for r in ALOut()
                if (x + .5) / w >= r[1] && (x + .5) / w < r[1] + r[3] && (y + .5) / h >= r[2] && (y + .5) / h < r[2] + r[4] {
                    ok := false
                    break
                }
            if ok
                out.Push(y * w + x)
            x += step
        }
        y += step
    }
    return kept[k] := out
}

ALRef(pic) {
    for i, l in pic.v {
        l.p := [], hxx := hxy := hyy := 0.0, w := l.w
        for o in ALSpots(l.w, l.h, i = 3 ? 2 : 1) {
            v := NumGet(l.f, o * 4, "float")
            gx := (NumGet(l.f, (o + 1) * 4, "float") - NumGet(l.f, (o - 1) * 4, "float")) / 2
            gy := (NumGet(l.f, (o + w) * 4, "float") - NumGet(l.f, (o - w) * 4, "float")) / 2
            l.p.Push([Mod(o, w), o // w, v, gx, gy])
        }
    }
    return pic
}

ALFind(ref, pic) {
    a := ref.v[1], b := pic.v[1]
    if a.sd < 0.4 || b.sd < 0.4
        return ""
    best := -9, dx := dy := 0.0                      ; the rough shift, on every 2nd place of the smallest pictures
    loop 13 {
        sy := (A_Index - 7) * 1
        loop 33 {
            sx := A_Index - 17
            if (s := ALAlike(a, b, sx, sy, 3) - 0.002 * (Abs(sx) + Abs(sy))) > best
                best := s, dx := sx, dy := sy
        }
    }
    for i, l in ref.v {
        if i > 1
            dx *= 2, dy *= 2
        loop i = 1 ? 4 : 6 {
            d := ALRefine(l, pic.v[i], dx, dy)
            if !IsObject(d)
                break
            dx -= d[1], dy -= d[2]
            if Abs(d[1]) + Abs(d[2]) < 0.02
                break
        }
    }
    if Abs(dx) > 80 || Abs(dy) > 50
        return ""
    return {x: dx / 192, y: dy / 192, fit: Max(0, ALAlike(ref.v[2], pic.v[2], dx / 2, dy / 2, 2))}
}
; -1 - 1: how alike the two are with the live one shifted
ALAlike(a, b, sx, sy, step) {
    n := 0, ab := aa := bb := 0.0, w := b.w, h := b.h, i := 1, rx := Round(sx), ry := Round(sy), whole := a.p.Length
    while i <= whole {
        p := a.p[i], x := p[1] + rx, y := p[2] + ry, i += step
        if x < 0 || y < 0 || x >= w || y >= h
            continue
        v := NumGet(b.f, (y * w + x) * 4, "float"), u := p[3]
        ab += u * v, aa += u * u, bb += v * v, n++
    }
    return n * step < whole * 0.4 || !aa || !bb ? -9 : ab / Sqrt(aa * bb)
}
; one step closer to the exact shift: from the slopes of the start picture (places that differ a lot, like someone walking by, don't count)
ALRefine(a, b, dx, dy) {
    w := b.w, h := b.h, bx := by := xx := xy := yy := 0.0, n := 0
    for p in a.p {
        x := p[1] + dx, y := p[2] + dy
        if x < 0 || y < 0 || x >= w - 1 || y >= h - 1
            continue
        ix := Floor(x), iy := Floor(y), fx := x - ix, fy := y - iy, o := (iy * w + ix) * 4
        v := (NumGet(b.f, o, "float") * (1 - fx) + NumGet(b.f, o + 4, "float") * fx) * (1 - fy)
            + (NumGet(b.f, o + w * 4, "float") * (1 - fx) + NumGet(b.f, o + w * 4 + 4, "float") * fx) * fy
        r := v - p[3]
        if Abs(r) > 1.5
            continue
        bx += p[4] * r, by += p[5] * r, xx += p[4] * p[4], xy += p[4] * p[5], yy += p[5] * p[5], n++
    }
    det := xx * yy - xy * xy
    if n < 60 || det <= 1e-6 * (xx + yy) ** 2
        return ""
    ex := (yy * bx - xy * by) / det, ey := (xx * by - xy * bx) / det
    return [Max(-2, Min(2, ex)), Max(-2, Min(2, ey))]
}

; things too far right = the camera has to turn right
ALStep(off, gain) => [Round(off.x / gain), Round(off.y / (gain * 0.77))]      ; (Roblox turns up and down at 0.77 of the speed)
