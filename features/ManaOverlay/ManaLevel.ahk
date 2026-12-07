; ============================================================================
;  ManaLevel - reads the mana % from a column of colours down the game's mana bar. Pure logic (no screen),
;  tested by tests\test_mana.ahk. Facts (docs/GAME-HUD.md): the empty part is always the same dark colour,
;  the fill is the player's colour and the same all the way down, the edge is sharp.
;    MRIsEmpty(rgb)          is this the empty-bar colour?
;    MRLevel(cols)           cols = 0xRRGGBB top -> bottom; returns 0..100, or -1 if it doesn't look like the bar
;    MRUnblend(screen, ov)   the game's colour under one of our overlay pixels (0xAARRGGBB); -1 if too opaque
;    MRBlend(under, ov)      the other way round (what the screen shows)
;    MRFitToBar(p, chS, barS, barT, chT)  a mana overlay placement {x, yb, sx, sy} of one size, fitted to another
; ============================================================================

MRIsEmpty(rgb) {
    for e in [0x4C3C44, 0x524049, 0x58454E]
        if Abs((rgb >> 16) - (e >> 16)) <= 14 && Abs(((rgb >> 8) & 0xFF) - ((e >> 8) & 0xFF)) <= 14
            && Abs((rgb & 0xFF) - (e & 0xFF)) <= 14
            return true
    return false
}

; the game's frame round the bar: copper #E6AB71 (GAME-HUD.md), #C99764 and dark #423529 (measured on the
; user's PC, 2026-11-29, where the MANA BAR lines sat a few px onto it)
MRIsFrame(rgb) {
    for f in [0xE6AB71, 0xC99764, 0x423529]
        if Abs((rgb >> 16) - (f >> 16)) <= 16 && Abs(((rgb >> 8) & 0xFF) - ((f >> 8) & 0xFF)) <= 16
            && Abs((rgb & 0xFF) - (f & 0xFF)) <= 16
            return true
    return false
}

MRLevel(cols) {
    ; drop frame rows at the top and bottom ends (up to 8 % each): the lines needn't be pixel-exact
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
    ; the edge e (rows above it empty, from it down filled) that explains the most rows
    emptyAbove := [0]                                ; emptyAbove[i + 1] = empty rows among the first i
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
        ; the fill is one colour all the way down
        ref := cols[bestE + (filled + 1) // 2], same := 0
        loop filled {
            c := cols[bestE + A_Index]
            same += c != -1 && Abs((c >> 16) - (ref >> 16)) <= 30 && Abs(((c >> 8) & 0xFF) - ((ref >> 8) & 0xFF)) <= 30
                && Abs((c & 0xFF) - (ref & 0xFF)) <= 30
        }
        if same < filled * 0.8 && filled - same > 1  ; one off row = the blended edge (a sliver under 5 %)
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

; The mana % from a screen copy of the bar (scr = RLTGrab of the boxed bar), even though our own overlays are
; in that copy: ov = the mana overlay's drawn pixels (RLTBitmapPixels) at (ovX, ovY) relative to the bar,
; dm = the dynamic layer's (swords, icons) at (dmX, dmY). Either may be "". Each row uses a column the dynamic
; layer leaves clear, with the least overlay over it, and undoes the overlay's tint there. Rows with no such
; column copy the row above (a sword hides ~9 rows at its line). Needs core/Screen.ahk.
MRReadBar(scr, ov, ovX, ovY, dm, dmX, dmY) {
    cols := [], unknown := 0
    ; only the middle half of the box: its edges can be the game's frame (user's PC, 2026-11-29)
    lo := scr.w // 4, hi := Max(lo, scr.w - 1 - scr.w // 4)
    order := [scr.w // 2 - 1, hi, lo]
    loop hi - lo + 1
        order.Push(lo + A_Index - 1)
    loop scr.h {
        y := A_Index - 1, bestX := -1, bestA := 256
        for x in order {
            ; the dynamic layer: solid parts (swords, icons) are skipped; see-through ones (range fills, capped at
            ; 70 %, Overlay Builder 2026-11-30) are undone like the overlay's tint
            da := IsObject(dm) ? RLTPixARGB(dm, x - dmX, y - dmY) >> 24 : 0
            if da > 180
                continue
            oa := IsObject(ov) ? RLTPixARGB(ov, x - ovX, y - ovY) >> 24 : 0
            a := 255 - (255 - oa) * (255 - da) // 255   ; how much of the game the two layers cover together
            if a < bestA
                bestA := a, bestX := x
            if a <= 24                                   ; nearly clear: good enough, stop looking
                break
        }
        c := -1
        if bestX >= 0 {
            c := RLTGrabPix(scr, bestX, y)               ; the dynamic layer is on top: undo it first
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
    loop cols.Length                                 ; fill hidden rows from the row above (top rows: below)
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

; the overlay keeps its place relative to the game's bar: barS / barT = the MANA BAR boxes {x, y, w, h} (client
; coordinates) at the saved size (client height chS) and at this size (chT)
MRFitToBar(p, chS, barS, barT, chT) {
    kx := barT.w / barS.w, ky := barT.h / barS.h
    top := barT.y + (chS - p.yb - barS.y) * ky
    return {x: barT.x + (p.x - barS.x) * kx, yb: chT - top, sx: p.sx * kx, sy: p.sy * ky}
}
