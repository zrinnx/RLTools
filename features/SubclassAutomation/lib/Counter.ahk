; ============================================================================
;  Counter - reads the "x12" count badge under an inventory card.
;  The badge is written in Source Sans Pro, 12 px, so all ten digits are built in
;  (CntShapes), each at four in-between positions: the game doesn't draw them on
;  whole pixels (user, 2026-12-08: many counts came out as "?").
;  Only a digit that fits none of them falls back on the shapes learned from you
;  (digits.ini), and shows as "?" when that fails too; typing its number learns it.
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

; digit 0-9: its ink (0-F) in 7 x 8 pixels, when it starts 0, 1/4, 1/2 and 3/4 px into the first column.
; Made from the game's own font, checked against the digits the user had taught (all 12 fit)
CntShapes() {
    static all := []
    if all.Length
        return all
    for line in ["05CC5001D11D105900950780087078008705900A501D11D1005CC500 02CC8000C40B401D006903C004A03C004A01D006900C40B4002CC800 01ACA1008707800C202C00E000E00E000E00C202C0088078001ACA10 008CC3004B04C009600D10A400C30A400C309600D104B04C0008CC20"
        , "0399000048B000004B000004B000004B000004B000004B0000CCCC30 028C000026E000000E000000E000000E000000E000000E0000ACCC70 016C300016D300000C300000C300000C300000C300000C30007CCCA0 005B600005B7000008700000870000087000008700000870003CCCC0"
        , "1ACC4004502E000000E100004B00001D30001B60001B700006CCCC50 07CD7001701D300000A400001D10000A600008900008A10003CCCC90 05CDA100710A6000007800000B400006A00005C10004D20000CCCCC0 02BCC2006206A000003C000008800003D10002D30002D400009CCCC2"
        , "19CD6001501E100001E10018C5000048B100000A505301D302BCD700 07CD9000600C400000B40007B8000036C300000690260097019CD910 05CCB1005109800000880005AB100025B5000003C007106B007CCB20 03BCC3003305C000004B00039C200014A9000000E107202E104CCC40"
        , "000A700006C90002C69000B4590069169108BBCD7000059000004700 0007B00003CD0000C4D000771D003C12D106BBBEA00001D000001B00 0003C10001CD200086C2004B0D201C31D203BBBEB20000D200000A10 0001C40000AC50005A95001C19500A619600BBBDC400009500000740"
        , "0ACCC000D100000D000000EBD8000100C4000009605301D302BCD500 07CCC300A400000B300000BBCB10010098000005A02500B6019CD800 04CCC700680000076000008CBC3001005B000002D007007A007CDA10 01CCCA002C000003A000004DBD5000102E100000D206104D004CCC30"
        , "02BDB200C403003B000005A9B8006C20B504A007701D20B5004CC800 019DC4008801200E100002C7BA102E307901D003B00B4078002BCA10 007DD6005B10300B400000D6BB300D603D00C200E007803C0009CC30 004CD9002D20300770000097AB500AA01D208600B403B01D1006CC50"
        , "6CCCC600001C100008500001D0000059000009600000B400000A2000 3CCCC900000B300005900000C200002C000005900000880000075000 0CCCCC000007700001C000008600000D100002D000004B0000049000 09CCCC300004A00000C200004A000009500000D200000F000001C000"
        , "06CC7001D00C201D10B2006D89001B49B1067008605A00A6008CC900 03BBA000C308600C3076003D7B100A57D303B005A02D1069006CBA10 01BBB200860590087039001C9A200685C500D001E00D202D003BBB30 009BC4004A01D004A00C000AB95003A4B900A300C309601D201ABC60"
        , "08CC4005A02D107700A405A02C6008C99500000B300304C002BCB200 05CC6001D10C304A006802D11AA006CA79000007700302D200ADC400 03CC9000C308700E002C00D306D003BB6D000004A00300B5007DD700 01ACB2008704B00B300D109704E201AB7C200001D0021088004CD910"] {
        d := []
        for s in StrSplit(line, " ") {
            px := []
            for c in StrSplit(s)
                px.Push(Integer("0x" c) / 15)
            d.Push(px)
        }
        all.Push(d)
    }
    return all
}

; the badge's inside: the first and last row that are its light orange from one edge to the other, round the middle
CntBadge(IsFill, w, h, cx, y0, y1) {
    Run(y) {                                         ; its unbroken stretch through the middle: [from, to]
        if y < 0 || y >= h || !IsFill(cx, y)
            return ""
        a := b := cx
        while a > 0 && cx - a < 34 && IsFill(a - 1, y)
            a--
        while b < w - 1 && b - cx < 34 && IsFill(b + 1, y)
            b++
        return b - a >= 12 && b - a <= 60 ? [a, b] : ""
    }
    y := Max(0, y0)
    while y <= y1 {
        if IsObject(r := Run(y)) {
            last := 0, yy := y + 8                   ; the last such row with the same edges
            while yy <= y + 16 {
                if IsObject(q := Run(yy)) && Abs(q[1] - r[1]) <= 1 && Abs(q[2] - r[2]) <= 1
                    last := yy
                yy++
            }
            if last
                return {x0: r[1], x1: r[2], y0: y, y1: last}
        }
        y++
    }
    return ""
}

; the number in ink (Ink(x, y) = 0..1) inside badge b: {text, sigs}; text has a ? for a digit that fits nothing
CntRead(Ink, b) {
    top := -1, y := b.y0                             ; the first row with writing
    while y <= b.y1 && top < 0 {
        x := b.x0
        while x <= b.x1 && top < 0
            (Ink(x, y) >= 0.4 && top := y), x++
        y++
    }
    if top < 0
        return {text: "", sigs: []}
    left := right := -1, x := b.x0
    while x <= b.x1 {
        loop 8
            if top + A_Index - 1 <= b.y1 && Ink(x, top + A_Index - 1) >= 0.2 {
                left := left < 0 ? x : left, right := x
                break
            }
        x++
    }
    n := Round((right - left + 1 - 5) / 6)           ; the "x" is 5 columns wide, a digit 6
    if n < 1 || n > 6
        return {text: "", sigs: []}
    shapes := CntShapes(), best := ""
    for ty in [top, top - 1]                         ; ("4" and "1" can look one row shorter)
        loop 11 {                                    ; all digits together up to 1 1/4 px left or right of where they should be
            at := left + 5 + (A_Index - 6) / 4, sum := 0, list := []
            loop n {
                pos := at + (A_Index - 1) * 5.96, c0 := Floor(pos), ph := Round((pos - c0) * 4)
                if ph = 4
                    ph := 0, c0++
                px := [], from := ph >= 2 ? 1 : 0    ; the 6 columns this digit has to itself
                loop 8 {
                    yy := ty + A_Index - 1
                    loop 6
                        xx := c0 + from + A_Index - 1, px.Push(xx >= b.x0 && xx <= b.x1 && yy >= b.y0 && yy <= b.y1 ? Ink(xx, yy) : 0)
                }
                e1 := e2 := 9, d1 := ""
                loop 10 {
                    d := A_Index, sh := shapes[d][ph + 1], e := 0, i := 0
                    loop 8 {
                        o := (A_Index - 1) * 7 + from
                        loop 6
                            e += (px[++i] - sh[o + A_Index]) ** 2
                        if e > e2 * 48
                            break
                    }
                    e /= 48
                    if e < e1
                        e2 := e1, e1 := e, d1 := d - 1
                    else if e < e2
                        e2 := e
                }
                sum += e1, list.Push({d: d1, e: e1, next: e2})
            }
            if !IsObject(best) || sum < best.sum
                best := {sum: sum, list: list}
        }
    text := "", sigs := []
    for i, d in best.list {
        sig := "6x8:"                                ; as digits.ini has them: how dark, 0-3
        loop 8 {
            yy := top + A_Index - 1
            loop 6
                xx := left + 5 + (i - 1) * 6 + A_Index - 1, v := xx <= b.x1 && yy <= b.y1 ? Ink(xx, yy) : 0, sig .= v < 0.18 ? 0 : v < 0.48 ? 1 : v < 0.78 ? 2 : 3
        }
        sigs.Push(sig)
        if d.e <= 0.05 && d.next - d.e >= 0.01
            text .= d.d
        else
            m := MatchDigit(sig), text .= m[1] = "" ? "?" : m[1]
    }
    return {text: text, sigs: sigs}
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
    IsFill(x, y) {       ; the badge's light orange (255, 221, 162)
        c := NumGet(scan, y * stride + x * 4, "uint"), r := (c >> 16) & 0xFF, g := (c >> 8) & 0xFF, b := c & 0xFF
        return r > 228 && g > 196 && g < 240 && b > 130 && b < 206
    }
    Ink(x, y) {          ; how much of the letters' colour a pixel has: 0..1
        c := NumGet(scan, y * stride + x * 4, "uint")
        return Max(0, Min(1, (224 - ((c >> 16) & 0xFF) * 0.3 - ((c >> 8) & 0xFF) * 0.59 - (c & 0xFF) * 0.11) / 166))
    }
    res := {n: "", sigs: [], badge: false}
    if IsObject(b := CntBadge(IsFill, w, h, cx, cy + 12, cy + 46)) {       ; (none = a single item)
        res.badge := true, t := CntRead(Ink, b), res.sigs := t.sigs
        if RegExMatch(t.text, "^\d+$")
            res.n := Integer(t.text)
    }
    DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", pBmp, "ptr", bd)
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
