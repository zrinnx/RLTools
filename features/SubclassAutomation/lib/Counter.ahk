; ============================================================================
;  Counter - reads the "x12" count badge under an inventory card.
;  The badge digits are matched against learned digit shapes kept in
;  digits.ini. A digit it has never seen shows as "?"; once you type the real
;  number for that item, every digit in it is learned for good.
;  Requires GDI+ to be started by the caller.
; ============================================================================

global DIGITS_INI := SADir "\digits.ini"
global DigitTpl := []          ; [{w, h, lv: "0123..", d: "4"}]
LoadDigits()

LoadDigits() {
    global DigitTpl := []
    if !FileExist(DIGITS_INI)
        return
    for line in StrSplit(IniRead(DIGITS_INI, "Digits"), "`n") {
        kv := StrSplit(line, "=", , 2)
        if kv.Length = 2
            DigitTpl.Push(ParseSig(kv[1], kv[2]))
    }
}

ParseSig(sig, d := "") {
    p := StrSplit(sig, ":"), wh := StrSplit(p[1], "x")
    return {w: Integer(wh[1]), h: Integer(wh[2]), lv: p[2], d: d, sig: sig}
}

LearnDigit(sig, d) {
    IniWrite d, DIGITS_INI, "Digits", sig
    DigitTpl.Push(ParseSig(sig, d))
}

; best matching known digit for a cell signature: [digit or "", score]
MatchDigit(sig) {
    g := ParseSig(sig), best := "", bestScore := 999
    for t in DigitTpl {
        if t.h != g.h || t.w != g.w
            continue
        diff := 0
        loop StrLen(g.lv)
            diff += Abs(Integer(SubStr(g.lv, A_Index, 1)) - Integer(SubStr(t.lv, A_Index, 1)))
        score := diff / StrLen(g.lv)
        if score < bestScore
            bestScore := score, best := t.d
    }
    return bestScore <= 0.35 ? [best, bestScore] : ["", bestScore]
}

; Reads the badge below a card. (cx, cy) = the card's name centre inside pBmp.
; Returns {n: number or "", sigs: [glyph signatures], badge: true/false}
ReadBadge(pBmp, cx, cy) {
    w := 0, h := 0
    DllCall("gdiplus\GdipGetImageWidth", "ptr", pBmp, "uint*", &w)
    DllCall("gdiplus\GdipGetImageHeight", "ptr", pBmp, "uint*", &h)
    rect := Buffer(16, 0), NumPut("int", 0, "int", 0, "int", w, "int", h, rect)
    bd := Buffer(32, 0)
    DllCall("gdiplus\GdipBitmapLockBits", "ptr", pBmp, "ptr", rect, "uint", 1, "int", 0x26200A, "ptr", bd)
    stride := NumGet(bd, 8, "int"), scan := NumGet(bd, 16, "ptr")
    Px(x, y) => NumGet(scan, y * stride + x * 4, "uint")
    IsFill(c) {          ; the badge's light orange (255, 221, 162)
        r := (c >> 16) & 0xFF, g := (c >> 8) & 0xFF, b := c & 0xFF
        return r > 228 && g > 196 && g < 240 && b > 130 && b < 196
    }
    Level(c) {           ; how dark a pixel is compared to the badge fill: 0..3
        lum := ((c >> 16) & 0xFF) * 0.3 + ((c >> 8) & 0xFF) * 0.59 + (c & 0xFF) * 0.11
        ink := 224 - lum
        return ink < 30 ? 0 : ink < 80 ? 1 : ink < 130 ? 2 : 3
    }
    res := {n: "", sigs: [], badge: false}

    ; 1) find the badge fill below the name
    x0 := Max(0, cx - 30), x1 := Min(w - 1, cx + 30), y0 := Min(h - 1, cy + 8), y1 := Min(h - 1, cy + 58)
    fx0 := 9999, fx1 := -1, fy0 := 9999, fy1 := -1, n := 0
    y := y0
    while y <= y1 {
        x := x0
        while x <= x1 {
            if IsFill(Px(x, y))
                fx0 := Min(fx0, x), fx1 := Max(fx1, x), fy0 := Min(fy0, y), fy1 := Max(fy1, y), n++
            x++
        }
        y++
    }
    if n < 40 {                                   ; no badge = a single item
        DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", pBmp, "ptr", bd)
        return res
    }
    res.badge := true

    ; 2) rows that hold text, and columns grouped into glyphs
    ty0 := -1, ty1 := -1
    y := fy0
    while y <= fy1 {
        x := fx0
        while x <= fx1 {
            if Level(Px(x, y)) >= 2 {
                if ty0 < 0
                    ty0 := y
                ty1 := y
                break
            }
            x++
        }
        y++
    }
    if ty0 < 0 {
        DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", pBmp, "ptr", bd)
        return res
    }
    ; first / last column with any ink
    cx0 := -1, cx1 := -1
    x := fx0
    while x <= fx1 {
        y := ty0
        while y <= ty1 {
            if Level(Px(x, y)) >= 1 {
                if cx0 < 0
                    cx0 := x
                cx1 := x
                break
            }
            y++
        }
        x++
    }

    ; 3) the badge font is a fixed grid: "x" is 5 columns, each digit a 6-column
    ;    cell (the letters touch, so they can't be split on gaps)
    Cell(x0c) {
        lv := ""
        y := ty0
        while y <= ty1 {
            x := x0c
            loop 6 {
                lv .= (x >= fx0 && x <= fx1) ? Level(Px(x, y)) : 0
                x++
            }
            y++
        }
        return "6x" (ty1 - ty0 + 1) ":" lv
    }
    ds := cx0 + 5, nd := Round((cx1 - ds + 1) / 6), num := ""
    loop nd {
        base := ds + (A_Index - 1) * 6
        res.sigs.Push(Cell(base))
        best := "", bestScore := 999
        for off in [0, -1, 1] {                     ; allow 1 pixel of drift
            m := MatchDigit(Cell(base + off))
            if m[1] != "" && m[2] < bestScore
                best := m[1], bestScore := m[2]
        }
        num .= best = "" ? "?" : best
    }
    DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", pBmp, "ptr", bd)
    if num != "" && !InStr(num, "?")
        res.n := Integer(num)
    return res
}

; Teaches the digits of one badge from the number the user typed.
LearnBadge(sigs, typed) {
    typed := Trim(typed)
    if !RegExMatch(typed, "^\d+$") || StrLen(typed) != sigs.Length
        return false
    for i, sig in sigs
        if MatchDigit(sig)[1] != SubStr(typed, i, 1)
            LearnDigit(sig, SubStr(typed, i, 1))
    return true
}
