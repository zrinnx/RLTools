global MBW := 54, MBH := 24

MBFind(gr) {
    Near(x, y, w) => x >= 0 && y >= 0 && x < gr.w && y < gr.h && (c := RLTGrabPix(gr, x, y), Abs((c >> 16 & 255) - (w >> 16 & 255)) <= 14 && Abs((c >> 8 & 255) - (w >> 8 & 255)) <= 14 && Abs((c & 255) - (w & 255)) <= 14)
    mid := gr.w // 2
    loop gr.h - 22 {
        y := A_Index - 1
        if !Near(mid, y, 0xE6AB71) || !Near(mid, y + 21, 0xE6AB71) || Near(mid, y + 1, 0xE6AB71)
            continue
        x := mid
        while x > 0 && Near(x - 1, y, 0xE6AB71) && mid - x < MBW
            x--
        r := mid
        while Near(r + 1, y, 0xE6AB71) && r - mid < MBW
            r++
        if Abs(r - x - 48) <= 2 && y >= 1 && x >= 3
            return {x: x - 3 + (r - x - 48) // 2, y: y - 1}
    }
    return ""
}
MBPaint(pix, face, border) {
    out := Buffer(MBW * MBH * 4, 0)
    Ch(c, s) => c >> s & 255
    Mix(a, b, t) {
        o := 0xFF000000
        for s in [16, 8, 0]
            o |= Round(Ch(a, s) + (Ch(b, s) - Ch(a, s)) * t) << s
        return o
    }
    base := Max(1, Ch(NumGet(pix, (10 * MBW + 7) * 4, "uint"), 16))
    loop MBH {
        y := A_Index - 1, ey := Min(y, MBH - 1 - y)
        loop MBW {
            x := A_Index - 1, ex := Min(x, MBW - 1 - x), i := (y * MBW + x) * 4, c := NumGet(pix, i, "uint") & 0xFFFFFF
            if ex + ey < 3
                continue
            if ex < 3 || ey < 3 || ex = 3 && ey = 3 {
                if border
                    NumPut("uint", Mix(0x423529, border, Max(0, Min(1, (Ch(c, 16) - 0x42) / (0xE6 - 0x42)))), out, i)
            } else if (f := face(x, y)) != "" {
                f := Mix(0, f, Min(1, base / 0xF4)), dark := Ch(f, 16) * 3 + Ch(f, 8) * 6 + Ch(f, 0) < 1000
                NumPut("uint", Mix(dark ? 0xFFF3E2 : 0x1E1812, f, Max(0, Min(1, (Ch(c, 16) - 0x20) / Max(1, base - 0x20)))), out, i)
            }
        }
    }
    return out
}
