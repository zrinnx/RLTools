RLTHealthFrameIn(gr, sc := 1) {
    gap := 28 * sc, tol := Max(3, 4 * sc), maxRun := Max(3, 6 * sc)
    good := 0
    loop 5 {
        x := Round(gr.w * A_Index / 6)
        runs := [], start := -1
        loop gr.h + 1 {
            y := A_Index - 1
            cu := y < gr.h && RLTCopperish(RLTGrabPix(gr, x, y))
            if cu && start < 0
                start := y
            else if !cu && start >= 0
                runs.Push({s: start, n: y - start}), start := -1
        }
        loop runs.Length - 1
            if runs[A_Index].n <= maxRun && runs[A_Index + 1].n <= maxRun
                && Abs(runs[A_Index + 1].s - runs[A_Index].s - gap) <= tol {
                good++
                break
            }
    }
    return good >= 3
}

RLTCopperish(c) => Abs((c >> 16 & 0xFF) - 0xE0) <= 24 && Abs((c >> 8 & 0xFF) - 0xAD) <= 24 && Abs((c & 0xFF) - 0x7A) <= 24

RLTCountersBox(cx, cy, cw, ch) => {x: cx + cw // 2 + 115, y: cy + ch - 102, w: 64, h: 16}
RLTCountersIn(gr) {
    White(x, y) {
        c := RLTGrabPix(gr, x, y)
        return Abs((c >> 16) - 0xFF) <= 5 && Abs((c >> 8 & 255) - 0xF3) <= 4 && Abs((c & 255) - 0xE2) <= 5
    }
    Tile(x, y) {
        for yy in [y, y + 11] {
            hits := 0
            loop 8
                hits += White(x + 1 + A_Index, yy)
            if hits < 7
                return false
        }
        return !White(x - 1, y + 11) && !White(x + 12, y + 11)
    }
    for oy in [0, -1, 1]
        for ox in [0, -1, 1] {
            n := 0
            for x in [3, 22, 35, 48]
                n += Tile(x + ox, 2 + oy)
            if n >= 2
                return true
        }
    return false
}

RLTInvFrameBox(cx, cy, cw, ch) => (half := Min(300, cw // 4 - 12), {x: cx + cw // 2 - half, y: cy + ch - 84, w: 2 * half + 1, h: 7})
RLTInvFrameIn(gr) {
    Has(x, y, want) {
        c := RLTGrabPix(gr, x, y)
        return Abs((c >> 16 & 255) - (want >> 16)) <= 8 && Abs((c >> 8 & 255) - (want >> 8 & 255)) <= 8 && Abs((c & 255) - (want & 255)) <= 8
    }
    for y in [3, 2, 4] {
        n := 0
        for x in [0, 35, 70, gr.w - 71, gr.w - 36, gr.w - 1]
            n += Has(x, y, 0xE6AB71) && Has(x, y - 1, 0x423529) && Has(x, y + 1, 0x423529)
        if n >= 4
            return true
    }
    return false
}

RLTHealthLookBox(cx, cy, cw, ch) => {x: cx + cw // 2 - 30, y: cy + ch - 150, w: 60, h: 90}

RLTMenuLookBox(cx, cy, cw, ch) {
    mx := cx + cw - Round(224 + 0.051 * cw)
    return {x: mx - 80, y: cy + 50, w: 160, h: 60}
}
