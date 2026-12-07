; ============================================================================
;  ShapeMatch - recognises a taught picture by the SHAPE of its text, when ImageSearch's every-pixel match fails
;  (user, 2026-12-04: taught spells stopped being recognised; the game now draws the letters' edges about a pixel
;  differently: 32 of Viribus' 2376 pixels were off, so ImageSearch missed even at tolerance 90). Pure: works on
;  {w, h, buf} pixel copies (core/Screen.ahk RLTGrab / RLTBitmapPixels). Tested by tests\test_shapematch.ahk.
;    SMInk(px)                           the ink (dark text) mask of a pixel copy + a summed table, for SMScore
;    SMPoints(px)                        a taught picture's ink pixels {w, h, pts: [x | y << 16, ...]}
;    SMBest(cap, pic, ox, oy, r)         the best overlap (0..1, ink in common / ink in either) with the picture's
;                                        top-left within r pixels of (ox, oy)
; ============================================================================

SMIsInk(c) => (c >> 16 & 255) + (c >> 8 & 255) + (c & 255) < 450

SMInk(px) {
    w := px.w, h := px.h, ink := [], sum := []
    ink.Length := w * h, sum.Length := (w + 1) * (h + 1)
    loop (w + 1)
        sum[A_Index] := 0
    loop h {
        y := A_Index - 1, row := 0
        sum[(y + 1) * (w + 1) + 1] := 0
        loop w {
            x := A_Index - 1
            v := SMIsInk(NumGet(px.buf, (y * w + x) * 4, "uint")) ? 1 : 0
            ink[y * w + x + 1] := v, row += v
            sum[(y + 1) * (w + 1) + x + 2] := sum[y * (w + 1) + x + 2] + row
        }
    }
    return {w: w, h: h, ink: ink, sum: sum}
}

; ink pixels inside [x, x + w) x [y, y + h) of the capture
SMCount(cap, x, y, w, h) {
    sw := cap.w + 1, s := cap.sum                    ; (not W: AutoHotkey names ignore case, W would be w)
    return s[(y + h) * sw + x + w + 1] - s[y * sw + x + w + 1] - s[(y + h) * sw + x + 1] + s[y * sw + x + 1]
}

SMPoints(px) {
    pts := []
    loop px.h {
        y := A_Index - 1
        loop px.w
            if SMIsInk(NumGet(px.buf, (y * px.w + A_Index - 1) * 4, "uint"))
                pts.Push((A_Index - 1) | y << 16)
    }
    return {w: px.w, h: px.h, pts: pts}
}

SMBest(cap, pic, ox, oy, r := 4) {
    best := 0, n := pic.pts.Length
    if !n
        return 0
    loop 2 * r + 1 {
        y0 := oy + A_Index - 1 - r
        if y0 < 0 || y0 + pic.h > cap.h
            continue
        loop 2 * r + 1 {
            x0 := ox + A_Index - 1 - r
            if x0 < 0 || x0 + pic.w > cap.w
                continue
            hit := 0
            for p in pic.pts
                hit += cap.ink[(y0 + (p >> 16)) * cap.w + x0 + (p & 0xFFFF) + 1]
            s := hit / (n + SMCount(cap, x0, y0, pic.w, pic.h) - hit)
            best := Max(best, s)
        }
    }
    return best
}
