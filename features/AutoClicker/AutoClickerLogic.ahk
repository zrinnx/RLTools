; ============================================================================
;  AutoClickerLogic - the Autoclicker's pure parts. Tested by tests\test_autoclicker.ahk.
;    ACCps(v)                       a CPS typed or stepped: a whole number 1..99 (else 10; 99 max, user 2026-12-04)
;    ACDelay(minCps, maxCps, rnd)   ms to the next click: a CPS picked between min and max (rnd 0..1), like
;                                  7Clicker's CPS range
;    ACShade(argb, f)               the colour made darker (f 0..1 = how much of it is kept)
;    ACLook(argb, on)               {fill, shade, top, ink} of a box in that colour: bright when on, very dark off
; ============================================================================

ACCps(v) => IsNumber(v) && Round(v) >= 1 ? Min(99, Round(v)) : 10

ACDelay(minCps, maxCps, rnd) {
    lo := ACCps(minCps), hi := Max(lo, ACCps(maxCps))
    return Round(1000 / (lo + (hi - lo) * Max(0, Min(1, rnd))))
}

ACShade(c, f) {
    out := c & 0xFF000000
    for sh in [16, 8, 0]
        out |= Round((c >> sh & 0xFF) * f) << sh
    return out
}

ACLook(c, on) => on ? {fill: c, shade: ACShade(c, 0.91), top: ACShade(c, 0.82), ink: 0xFF2F2912}
    : {fill: ACShade(c, 0.26), shade: ACShade(c, 0.22), top: ACShade(c, 0.18), ink: ACShade(c, 0.5)}
