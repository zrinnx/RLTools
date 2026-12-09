; ============================================================================
;  HealthBar - is the game's health bar on screen? (part of the "in game" check, RLTools.ahk)
;    RLTHealthFrameIn(gr, sc)   true if a copy of the area around the bar's centre shows its copper frame
;    RLTHealthLookBox(cx, cy, cw, ch) / RLTMenuLookBox(...)   where to look on screen, from the client rect
;    RLTCountersIn(gr)          true if a copy of RLTCountersBox shows the lives / days counters' white tiles
;    RLTInvFrameIn(gr)          true if a copy of RLTInvFrameBox shows the open inventory's frame
;  Pure: reads a {w, h, buf} pixel copy (core/Screen.ahk), never the screen.
; ============================================================================
; The frame, measured from the user's 1920x1080 screenshot (2026-11-29): two copper lines (about #E0AD7A,
; 2 px each) 28 px apart (screen y 948 and 976), the red or empty bar between, centred on the window.
; [C] The HUD does NOT scale with the window (the user's screenshots at 8 sizes, 2026-11-30): the health bar
; is always 410 px wide with its lines 28 px apart, 132 and 104 px above the client's bottom, at its centre.
; So sc is 1 in game; the parameter stays for the tests.
; Five columns are checked; three that show "copper line, no copper, copper line 28 px lower" = seen.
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

; The lives and days counters under the bar's right end (user's idea, 2026-12-06: the overlay's frame never covers
; their inside, so any recolour or gradient is fine; the open inventory covers them). Measured from two of the user's
; screenshots: tiles 12 px wide, solid #FFF3E2 on their 2nd row and the one before last (the digit is between), at
; x 118 (lives), 137, 150, 163 (days) from the window's centre, those rows 100 and 89 px above its bottom, a dark edge
; on both sides. A selected inventory card is #FFF8EE: not this white. Two tiles are enough; 1 px off is fine.
RLTCountersBox(cx, cy, cw, ch) => {x: cx + cw // 2 + 115, y: cy + ch - 102, w: 64, h: 16}
RLTCountersIn(gr) {
    White(x, y) {
        c := RLTGrabPix(gr, x, y)
        return Abs((c >> 16) - 0xFF) <= 5 && Abs((c >> 8 & 255) - 0xF3) <= 4 && Abs((c & 255) - 0xE2) <= 5
    }
    Tile(x, y) {                                     ; its left edge, its upper solid row
        for yy in [y, y + 11] {
            hits := 0                                ; (its own name: n is the outer count)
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

; The open inventory's frame (user's idea, 2026-12-08, and their screenshots): a copper row between two dark ones, 11 px above
; the hotbar's own top line, so 81 px above the window's bottom. Looked at in six places left and right of the health bar,
; where no overlay of ours is; four are enough, all in the same row (1 px off is fine, like the rest of the HUD).
RLTInvFrameBox(cx, cy, cw, ch) => {x: cx + cw // 2 - 300, y: cy + ch - 84, w: 601, h: 7}
RLTInvFrameIn(gr) {
    Has(x, y, want) {
        c := RLTGrabPix(gr, x, y)
        return Abs((c >> 16 & 255) - (want >> 16)) <= 8 && Abs((c >> 8 & 255) - (want >> 8 & 255)) <= 8 && Abs((c & 255) - (want & 255)) <= 8
    }
    for y in [3, 2, 4] {
        n := 0
        for x in [0, 35, 70, 530, 565, 600]
            n += Has(x, y, 0xE6AB71) && Has(x, y - 1, 0x423529) && Has(x, y + 1, 0x423529)
        if n >= 4
            return true
    }
    return false
}

; the health frame's lines sit 132 and 104 px above the client's bottom, at its centre (fixed size)
RLTHealthLookBox(cx, cy, cw, ch) => {x: cx + cw // 2 - 30, y: cy + ch - 150, w: 60, h: 90}

; the Menu button: ~70-86 px below the client's top; its centre 224 + 0.051 x width px left of the right edge
; (measured: 322 at 1920 wide, 313 at 1770, 290 at 1320, 265 at 800). A generous box round that.
RLTMenuLookBox(cx, cy, cw, ch) {
    mx := cx + cw - Round(224 + 0.051 * cw)
    return {x: mx - 80, y: cy + 50, w: 160, h: 60}
}
