
SWSlotRects(x, y, w, h, odd := false) {
    r := [], sh := odd ? w / 24 : 0
    loop odd ? 11 : 12 {
        x1 := x + Round(sh + w * (A_Index - 1) / 12), x2 := x + Round(sh + w * A_Index / 12)
        r.Push({x: x1, y: y, w: x2 - x1, h: h})
    }
    return r
}
SWPickGrid(even, odd) {
    a := SWBestSlot(even), b := SWBestSlot(odd)
    if a && b
        return even[a] >= odd[b] ? [0, a] : [1, b]
    return b ? [1, b] : [0, a]
}

SWSelectedSlot(colours) {
    found := 0
    for i, c in colours
        if Abs((c >> 16) - 0xFF) <= 18 && Abs(((c >> 8) & 0xFF) - 0xF8) <= 18 && Abs((c & 0xFF) - 0xEE) <= 18 {
            if found
                return 0
            found := i
        }
    return found
}

SPLoad(file) {
    m := Map()
    try body := IniRead(file, "Spells")
    catch
        return m
    for line in StrSplit(body, "`n", "`r") {
        kv := StrSplit(line, "=", " `t", 2)
        if kv.Length != 2 || kv[1] = ""
            continue
        parts := StrSplit(kv[2], "|", " `t")
        m[StrLower(kv[1])] := {name: kv[1], reg: SPRange(parts.Length >= 1 ? parts[1] : "-")
            , snap: SPRange(parts.Length >= 2 ? parts[2] : "-")
            , group: parts.Length >= 3 && parts[3] != "" ? StrLower(parts[3]) : "regular", cls: parts.Length >= 4 && parts[4] = "class"}
    }
    return m
}

SPRange(s) => RegExMatch(s, "^(\d+)\s*-\s*(\d+)$", &mm) ? [Integer(mm[1]), Integer(mm[2])] : ""

SWCreamBox(w, h, get) {
    IsCream(c) => Abs((c >> 16) - 0xFF) <= 18 && Abs(((c >> 8) & 0xFF) - 0xF8) <= 18 && Abs((c & 0xFF) - 0xEE) <= 18
    cols := [], rows := []
    loop w
        cols.Push(0)
    loop h
        rows.Push(0)
    loop h {
        y := A_Index - 1
        loop w
            if IsCream(get(A_Index - 1, y))
                cols[A_Index]++, rows[y + 1]++
    }
    x1 := -1, x2 := -1, y1 := -1, y2 := -1
    for i, n in cols
        if n >= h * 0.4
            x1 := x1 < 0 ? i - 1 : x1, x2 := i - 1
    for i, n in rows
        if n >= w * 0.4
            y1 := y1 < 0 ? i - 1 : y1, y2 := i - 1
    if x1 < 0 || y1 < 0 || x2 - x1 < 8 || y2 - y1 < 8
        return ""
    return {x: x1 + 2, y: y1 + 2, w: x2 - x1 - 3, h: y2 - y1 - 3}
}

SWWhich(hotSlot, invKey, keyPressed) => hotSlot ? "hot" : invKey != "" ? "inv" : keyPressed ? "none" : "keep"

SWInvArea(hb) => {x: hb.x - 80, y: hb.y - 560, w: hb.w + 160, h: 557}

SWHasInk(n) => n >= 40

SWCreamShare(colours) {
    if !colours.Length
        return 0
    n := 0
    for c in colours
        n += Abs((c >> 16) - 0xFF) <= 18 && Abs(((c >> 8) & 0xFF) - 0xF8) <= 18 && Abs((c & 0xFF) - 0xEE) <= 18
    return n / colours.Length
}

RLTManaBarRule(ch) => {x: 17, y: Round(0.5988 * ch - 93.7), w: 36, h: Round(0.3015 * ch + 26.4)}
RLTHotbarRule(cw, ch) => {x: (cw - 866) // 2, y: ch - 79, w: 866, h: 74}

RLTBoxFromIni(body, prefix, cw, ch, anchor := "scale") {
    best := "", bestD := 0
    for line in StrSplit(body, "`n", "`r") {
        if !RegExMatch(line, "^" prefix "_(\d+)x(\d+)=(-?\d+),(-?\d+),(\d+),(\d+)$", &m)
            continue
        if m[1] = cw && m[2] = ch
            return {x: Integer(m[3]), y: Integer(m[4]), w: Integer(m[5]), h: Integer(m[6])}
        k := ch / m[2], d := Abs(m[2] - ch)
        if (!IsObject(best) || d < bestD) && anchor = "manabar" {
            now := RLTManaBarRule(ch), was := RLTManaBarRule(Integer(m[2]))
            best := {x: Integer(m[3]), y: now.y + Integer(m[4]) - was.y, w: Integer(m[5]), h: Max(20, now.h + Integer(m[6]) - was.h)}
                , bestD := d
        } else if (!IsObject(best) || d < bestD) && anchor = "bottom"
            best := {x: Integer(m[3]) - m[1] // 2 + cw // 2, y: Integer(m[4]) - m[2] + ch, w: Integer(m[5]), h: Integer(m[6])}
                , bestD := d
        else if !IsObject(best) || d < bestD
            best := {x: Round(m[3] * k), y: Round(m[4] * k), w: Round(m[5] * k), h: Round(m[6] * k)}, bestD := d
    }
    return best
}

SWBestSlot(shares) {
    best := 0, top := 0, second := 0
    for i, v in shares
        if v > top
            second := top, top := v, best := i
        else if v > second
            second := v
    return top >= 0.25 && top - second >= 0.15 ? best : 0
}

SWKeySlot(key) {
    static m := Map("1", 1, "2", 2, "3", 3, "4", 4, "5", 5, "6", 6, "7", 7, "8", 8, "9", 9, "0", 10, "-", 11, "=", 12)
    return m.Has(key) ? m[key] : 0
}
SWKeyNext(cur, slot) => slot = cur ? 0 : slot

SWPicSolid(kept, w, h) => kept >= 150 && kept >= w * h * 0.10

SWCropRows(h) => h >= 50 ? {top: 6, h: h - 9} : ""
