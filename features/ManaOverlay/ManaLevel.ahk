
MRIsEmpty(rgb) {
    for e in [0x4C3C44, 0x524049, 0x58454E]
        if Abs((rgb >> 16) - (e >> 16)) <= 14 && Abs(((rgb >> 8) & 0xFF) - ((e >> 8) & 0xFF)) <= 14
            && Abs((rgb & 0xFF) - (e & 0xFF)) <= 14
            return true
    return false
}

MRIsFrame(rgb) {
    for f in [0xE6AB71, 0xC99764, 0x423529]
        if Abs((rgb >> 16) - (f >> 16)) <= 16 && Abs(((rgb >> 8) & 0xFF) - ((f >> 8) & 0xFF)) <= 16
            && Abs((rgb & 0xFF) - (f & 0xFF)) <= 16
            return true
    return false
}

MRLevel(cols) {
    lim := cols.Length * 0.08, a := 1, b := cols.Length
    while a <= b && a - 1 < lim && cols[a] != -1 && MRIsFrame(cols[a])
        a++
    while b >= a && cols.Length - b < lim && cols[b] != -1 && MRIsFrame(cols[b])
        b--
    if a > 1 || b < cols.Length {
        inner := []
        loop b - a + 1
            inner.Push(cols[a + A_Index - 1])
        cols := inner
    }
    n := cols.Length
    if n < 10
        return -1
    emptyAbove := [0]
    for c in cols
        emptyAbove.Push(emptyAbove[A_Index] + (c != -1 && MRIsEmpty(c)))
    totalEmpty := emptyAbove[n + 1], best := -1, bestE := 0
    loop n + 1 {
        e := A_Index - 1
        score := emptyAbove[e + 1] + (n - e) - (totalEmpty - emptyAbove[e + 1])
        if score > best
            best := score, bestE := e
    }
    if bestE > 0 && emptyAbove[bestE + 1] < bestE * 0.9
        return -1
    filled := n - bestE
    if filled > 0 {
        if filled - (totalEmpty - emptyAbove[bestE + 1]) < filled * 0.9
            return -1
        ref := cols[bestE + (filled + 1) // 2], same := 0
        loop filled {
            c := cols[bestE + A_Index]
            same += c != -1 && Abs((c >> 16) - (ref >> 16)) <= 30 && Abs(((c >> 8) & 0xFF) - ((ref >> 8) & 0xFF)) <= 30
                && Abs((c & 0xFF) - (ref & 0xFF)) <= 30
        }
        if same < filled * 0.8 && filled - same > 1
            return -1
    }
    return Round(filled * 100 / n)
}

MRUnblend(screen, ov) {
    a := (ov >> 24) / 255
    if a = 0
        return screen
    if a > 0.85
        return -1
    out := 0
    for sh in [16, 8, 0] {
        v := Round((((screen >> sh) & 0xFF) - a * ((ov >> sh) & 0xFF)) / (1 - a))
        out |= Max(0, Min(255, v)) << sh
    }
    return out
}

MRBlend(under, ov) {
    a := (ov >> 24) / 255, out := 0
    for sh in [16, 8, 0]
        out |= Round(a * ((ov >> sh) & 0xFF) + (1 - a) * ((under >> sh) & 0xFF)) << sh
    return out
}

MRReadBar(scr, ov, ovX, ovY, dm, dmX, dmY) {
    cols := [], unknown := 0
    lo := scr.w // 4, hi := Max(lo, scr.w - 1 - scr.w // 4)
    order := [scr.w // 2 - 1, hi, lo]
    loop hi - lo + 1
        order.Push(lo + A_Index - 1)
    loop scr.h {
        y := A_Index - 1, bestX := -1, bestA := 256
        for x in order {
            da := IsObject(dm) ? RLTPixARGB(dm, x - dmX, y - dmY) >> 24 : 0
            if da > 180
                continue
            oa := IsObject(ov) ? RLTPixARGB(ov, x - ovX, y - ovY) >> 24 : 0
            a := 255 - (255 - oa) * (255 - da) // 255
            if a < bestA
                bestA := a, bestX := x
            if a <= 24
                break
        }
        c := -1
        if bestX >= 0 {
            c := RLTGrabPix(scr, bestX, y)
            if IsObject(dm) && (dp := RLTPixARGB(dm, bestX - dmX, y - dmY)) >> 24
                c := MRUnblend(c, dp)
            if c != -1 && IsObject(ov) && (op := RLTPixARGB(ov, bestX - ovX, y - ovY)) >> 24
                c := MRUnblend(c, op)
        }
        unknown += c = -1
        cols.Push(c)
    }
    if unknown > scr.h // 2
        return -1
    loop cols.Length
        if cols[A_Index] = -1 && A_Index > 1
            cols[A_Index] := cols[A_Index - 1]
    i := cols.Length
    while i >= 1 {
        if cols[i] = -1 && i < cols.Length
            cols[i] := cols[i + 1]
        i--
    }
    return MRLevel(cols)
}

MRFitToBar(p, chS, barS, barT, chT) {
    kx := barT.w / barS.w, ky := barT.h / barS.h
    top := barT.y + (chS - p.yb - barS.y) * ky
    return {x: barT.x + (p.x - barS.x) * kx, yb: chT - top, sx: p.sx * kx, sy: p.sy * ky}
}
