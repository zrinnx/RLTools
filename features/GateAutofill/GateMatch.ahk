
GALoad(file) {
    m := Map("abbr", Map(), "typo", Map())
    for pair in [["Abbreviations", "abbr"], ["Typos", "typo"]] {
        sec := pair[1], key := pair[2]
        try body := IniRead(file, sec)
        catch
            continue
        for line in StrSplit(body, "`n", "`r")
            if (kv := StrSplit(line, "=", " `t", 2)).Length = 2 && kv[1] != "" && kv[2] != ""
                m[key][StrLower(kv[1])] := StrLower(kv[2])
    }
    return m
}

GAMatchStart(m, typed) {
    loop StrLen(typed)
        if (d := GAMatch(m, SubStr(typed, 1, A_Index))) != ""
            return d
    return ""
}
GAMatch(m, typed) {
    t := StrLower(typed)
    if t = ""
        return ""
    dest := ""
    for kind in ["abbr", "typo"]
        if m[kind].Has(t)
            dest := m[kind][t]
    if dest = ""
        return ""
    for kind in ["abbr", "typo"]
        for k, d in m[kind]
            if StrLen(k) > StrLen(t) && SubStr(k, 1, StrLen(t)) = t && d != dest
                return ""
    return dest
}

global GAMoveKeys := ["w", "a", "s", "d", "q", "e", "f", "g", "Space", "Up", "Down", "Left", "Right"]
GATitleCells(px) {
    on := [], rim := [], w := px.w, h := px.h
    Text(x, y) => x >= 0 && y >= 0 && x < w && y < h && (NumGet(px.buf, (y * w + x) * 4, "uint") & 0xFFFFFF) != 0xFF00FF
    loop w * h {
        i := A_Index - 1, x := Mod(i, w), y := i // w
        if Text(x, y)
            on.Push(i)
        else if Text(x - 1, y) || Text(x + 1, y) || Text(x - 1, y - 1) || Text(x, y - 1) || Text(x + 1, y - 1)
            || Text(x - 1, y + 1) || Text(x, y + 1) || Text(x + 1, y + 1)
            rim.Push(i)
    }
    return {w: w, h: h, on: on, rim: rim}
}
GATitleHere(t, gr, at := 0) => GATitleScore(t, gr, at) >= 40
GATitleScore(t, gr, at := 0) {
    miss := 0, most := t.on.Length * 0.45, a := 0, b := 0
    for i in t.on {
        c := NumGet(gr.buf, (i + at) * 4, "uint"), r := c >> 16 & 255, g := c >> 8 & 255, l := c & 255, a += r + g + l
        if (r <= 190 || g <= 190 || l <= 190) && ++miss > most
            return 0
    }
    for i in t.rim
        c := NumGet(gr.buf, (i + at) * 4, "uint"), b += (c >> 16 & 255) + (c >> 8 & 255) + (c & 255)
    return t.on.Length && t.rim.Length ? a / 3 / t.on.Length - b / 3 / t.rim.Length : 0
}
GATitleFind(t, gr) {
    Wide(list) {
        o := []
        for i in list
            o.Push(i // t.w * gr.w + Mod(i, t.w))
        return o
    }
    Some(list, n) {
        o := []
        loop Min(n, list.Length)
            o.Push(list[(A_Index - 1) * list.Length // Min(n, list.Length) + 1])
        return o
    }
    static kept := {t: 0, w: 0, big: 0, few: 0, some_: 0}
    if kept.t != t || kept.w != gr.w
        big := {on: Wide(t.on), rim: Wide(t.rim)}, kept := {t: t, w: gr.w, big: big, few: Some(big.rim, 10), some_: Some(big.on, 12)}
    big := kept.big, few := kept.few, some_ := kept.some_, buf := gr.buf, best := 40, spot := ""
    loop Max(0, gr.h - t.h + 1) {
        y := A_Index - 1
        if IsObject(spot) && y > spot[2] + 1
            break
        loop Max(0, gr.w - t.w + 1) {
            at := y * gr.w + A_Index - 1, dim := 0, a := 0, b := 0
            for i in some_
                if (a += c := NumGet(buf, (i + at) * 4, "uint") >> 8 & 255, c <= 190) && ++dim = 8
                    continue 2
            for i in few
                b += NumGet(buf, (i + at) * 4, "uint") >> 8 & 255
            if a / some_.Length - b / few.Length > 15 && (v := GATitleScore(big, gr, at)) >= best
                best := v, spot := [A_Index - 1, y]
        }
    }
    return spot
}
GASlashStep(st, open, typing, held, need := 2, gone := 320, now := A_TickCount) {
    if !open {
        st.seen := 0
        if !st.HasOwnProp("last") || now - st.last >= gone
            st.done := false
        return false
    }
    st.last := now
    if st.done || ++st.seen < need
        return false
    if typing {
        st.done := true
        return false
    }
    return held ? false : st.done := true
}

GASpotGet(text, size) => RegExMatch(text, "(?:^|;)" size ":(-?\d+),(-?\d+)(?:;|$)", &m) ? [Integer(m[1]), Integer(m[2])] : ""
GASpotPut(text, size, at) {
    out := size ":" at[1] "," at[2], n := 1
    for s in StrSplit(text, ";")
        if s != "" && InStr(s, size ":") != 1 && ++n <= 10
            out .= ";" s
    return out
}

GASpotGuess(tw, wh) => [1 - tw // 2, -Floor(wh / 4 + 8.3)]
GATitleNear(t, x, y, by) => IsObject(at := GATitleFind(t, {w: t.w + 2 * by, h: t.h + 2 * by, buf: RLTGrab(x - by, y - by, t.w + 2 * by, t.h + 2 * by).buf})) ? [x - by + at[1], y - by + at[2]] : ""

GAWithQuick(base, slots) {
    m := Map("abbr", base["abbr"].Clone(), "typo", base["typo"])
    for i, d in slots
        if Trim(d) != ""
            m["abbr"][String(i)] := StrLower(Trim(d))
    return m
}
GAQuickDest(base, typed) => (d := GAMatch(base, Trim(typed))) != "" ? d : StrLower(Trim(typed))
GAQuickLabel(dest) => StrTitle(dest)
GAQuickRects(tx, ty, tw, n) {
    r := [], w := 208, h := 26, cx := tx + tw // 2
    loop n
        r.Push({x: cx - w // 2, y: ty + 82 + (A_Index - 1) * (h + 3), w: w, h: h})
    return r
}
