global BK := {w: 30, h: 34, cx: 15, cy: 23, r: 10, heat: "", at: 0}
global BKPal := [[7, 0x70300E4C], [10, 0xD03A1260], [14, 0xFF561B8E], [19, 0xFF7B2FBE], [24, 0xFFA255E2], [29, 0xFFC890F6], [34, 0xFFEEDCFF]]

BKFireStep() {
    w := BK.w, h := BK.h, cx := BK.cx, cy := BK.cy, r := BK.r
    if !IsObject(BK.heat) {
        BK.heat := [], BK.heat.Length := w * h
        loop w * h
            BK.heat[A_Index] := 0
    }
    if A_TickCount - BK.at < 90
        return
    BK.at := A_TickCount, ht := BK.heat
    sway := Random(-1, 1)
    loop h - 2 {
        y := A_Index - 1
        loop w {
            x := A_Index - 1, b := (y + 1) * w, xs := Max(1, Min(w - 2, x + sway))
            ht[y * w + x + 1] := Max(0, (ht[b + xs] + ht[b + xs + 1] + ht[b + xs + 2] + ht[b + w + xs + 1]) / 4 - 1.1 - Random(0, 2.6) - Abs(x - cx) * 0.16)
        }
    }
    loop h {
        y := A_Index - 1
        loop w {
            x := A_Index - 1, d := Sqrt((x - cx) ** 2 + (y - cy) ** 2), i := y * w + x + 1
            if d < r
                ht[i] := 0
            else if d < r + 1.6 && y <= cy + 3
                ht[i] := Random(0, 5) ? Random(30, 40) : Random(10, 20)
            else if y = h - 1
                ht[i] := 0
        }
    }
}
BKColour(v) {
    c := 0
    for p in BKPal
        if v >= p[1]
            c := p[2]
    return c
}
BKBerserkBmp(left) {
    BKFireStep()
    w := BK.w, h := BK.h, cx := BK.cx, cy := BK.cy, r := BK.r, ht := BK.heat
    bmp := RLTCanvas(w, h, &g, 0), DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", g, "int", 4)
    loop h {
        y := A_Index - 1, run := 0, from := 0
        loop w + 1 {
            x := A_Index - 1, c := x < w ? BKColour(ht[y * w + x + 1]) : -1
            if c != run {
                if run
                    RLChamfer(g, from, y, x - from, 1, 0, run, true)
                run := c, from := x
            }
        }
    }
    loop h {
        y := A_Index - 1
        loop w {
            x := A_Index - 1, dx := x - cx, dy := y - cy, d := Sqrt(dx * dx + dy * dy)
            if d > r - 0.4
                continue
            c := d > r - 1.5 ? 0xFF14081E : d > r - 2.6 ? (dx + dy < -2 ? 0xFF9A66D0 : dx + dy < 3 ? 0xFF6A3B98 : 0xFF3E2160)
                : (dx + dy < -6 ? 0xFF2C1846 : 0xFF1E1030)
            RLChamfer(g, x, y, 1, 1, 0, c, true)
        }
    }
    t := Ceil(left) "", s := StrLen(t) > 1 ? 10 : 11
    for d in [[-1, 0], [1, 0], [0, -1], [0, 1]]
        RLText(g, t, cx - r + d[1], cy - r + d[2], 2 * r + 1, 2 * r + 1, s, 0xFF000000, 1, true)
    RLText(g, t, cx - r, cy - r, 2 * r + 1, 2 * r + 1, s, 0xFFF0E2FF, 1, true)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return bmp
}
BKReadyBmp(secs) {
    bmp := RLTCanvas(24, 16, &g, 0), t := Ceil(secs) "", DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", g, "int", 4)
    for d in [[-1, 0], [1, 0], [0, -1], [0, 1]]
        RLText(g, t, d[1], d[2], 24, 16, 12, 0xE00A0410, 1, true)
    RLText(g, t, 0, 0, 24, 16, 12, 0xFFE8D6FA, 1, true)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return bmp
}
