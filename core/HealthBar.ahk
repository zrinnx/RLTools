; ============================================================================
;  HealthBar - is the game's health bar on screen? (part of the "in game" check, RLTools.ahk)
;    RLTHealthFrameIn(gr, sc)   true if a copy of the area around the bar's centre shows its copper frame
;    RLTHealthLookBox(cx, cy, cw, ch) / RLTMenuLookBox(...)   where to look on screen, from the client rect
;  Pure: reads a {w, h, buf} pixel copy (core/Screen.ahk), never the screen.
; ============================================================================
; The frame, measured from the user's 1920x1080 screenshot (2026-11-29): two copper lines (about #E0AD7A,
; 2 px each) 28 px apart (screen y 948 and 976), the red or empty bar between, centred on the window.
; [C] The HUD does NOT scale with the window (the user's screenshots at 8 sizes, 2026-11-30): the health bar
; is always 410 px wide with its lines 28 px apart, 132 and 104 px above the client's bottom, at its centre.
; So sc is 1 in game; the parameter stays for the tests.
; Five columns are checked; three that show "copper line, no copper, copper line 28 px lower" = seen.
; tints: the General Overlay's recoloured frames over it ([[rgb, opacity 0-1], ...]): a pixel of that colour,
; blended over the copper at that opacity (or at the 20 % dim), counts as copper too. Else a recoloured DEF.
; FRAME hid the frame from this check and every overlay dimmed (user, 2026-12-04).
RLTHealthFrameIn(gr, sc := 1, tints := "") {
    gap := 28 * sc, tol := Max(3, 4 * sc), maxRun := Max(3, 6 * sc)
    want := IsObject(tints) ? RLTFrameLooks(tints) : []
    good := 0
    loop 5 {
        x := Round(gr.w * A_Index / 6)
        runs := [], start := -1
        loop gr.h + 1 {
            y := A_Index - 1
            cu := y < gr.h && RLTFrameish(RLTGrabPix(gr, x, y), want)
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

RLTFrameish(c, want) {
    if RLTCopperish(c)
        return true
    for w in want
        if Abs((c >> 16 & 0xFF) - (w >> 16 & 0xFF)) <= 24 && Abs((c >> 8 & 0xFF) - (w >> 8 & 0xFF)) <= 24
            && Abs((c & 0xFF) - (w & 0xFF)) <= 24
            return true
    return false
}

; the colours a recoloured frame shows over the copper (E0AD7A): at its opacity, and at 20 % of it (dimmed)
RLTFrameLooks(tints) {
    out := []
    for t in tints
        for a in [t[2], t[2] * 0.2] {
            px := 0
            for sh in [16, 8, 0]
                px |= Round((t[1] >> sh & 0xFF) * a + (0xE0AD7A >> sh & 0xFF) * (1 - a)) << sh
            out.Push(px)
        }
    return out
}

RLTCopperish(c) => Abs((c >> 16 & 0xFF) - 0xE0) <= 24 && Abs((c >> 8 & 0xFF) - 0xAD) <= 24 && Abs((c & 0xFF) - 0x7A) <= 24

; the health frame's lines sit 132 and 104 px above the client's bottom, at its centre (fixed size)
RLTHealthLookBox(cx, cy, cw, ch) => {x: cx + cw // 2 - 30, y: cy + ch - 150, w: 60, h: 90}

; the Menu button: ~70-86 px below the client's top; its centre 224 + 0.051 x width px left of the right edge
; (measured: 322 at 1920 wide, 313 at 1770, 290 at 1320, 265 at 800). A generous box round that.
RLTMenuLookBox(cx, cy, cw, ch) {
    mx := cx + cw - Round(224 + 0.051 * cw)
    return {x: mx - 80, y: cy + 50, w: 160, h: 60}
}
