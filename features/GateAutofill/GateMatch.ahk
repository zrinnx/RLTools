; ============================================================================
;  GateMatch - the Gate Autofill dictionary and matcher. Pure logic (no screen, no keys), tested by
;  tests\test_gate.ahk.
;  GALoad(file) -> Map("abbr", Map(short -> destination), "typo", Map(mistake -> destination)), lower case.
;  GAMatch(m, typed) -> the destination to fill, or "" (no match yet, or ambiguous).
;  GAMatchStart(m, typed) -> the same for the shortest start of it that matches: what came after was typed before RLTools
;                            got to it (a fast typer's "skyc" is "sk").
;  Rules (docs/FEATURES.md §8): exact abbreviation or known typo, and every longer entry that starts with
;  the same letters leads to the same destination. Never guesses.
; ============================================================================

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
    ; ambiguous if a longer entry with the same start leads elsewhere ("ab" vs "abc")
    for kind in ["abbr", "typo"]
        for k, d in m[kind]
            if StrLen(k) > StrLen(t) && SubStr(k, 1, StrLen(t)) = t && d != dest
                return ""
    return dest
}

global GAMoveKeys := ["w", "a", "s", "d", "q", "e", "f", "g", "Space", "Up", "Down", "Left", "Right"]
; ---- pressing "/" when the Gate box opens (2026-12-06)
; the taught title's pixels ({w, h, buf}; 0xFF00FF = not text) as lists: its white cells (on) and the cells touching them
; (rim: the game draws a thin dark outline there)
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
; is the title exactly here (gr: a screen copy as wide as t; at = the pixel its corner is on)? Its letters are white AND
; clearly brighter than their own outline. The world shows through the Gate box, so what's further away says nothing: a
; white place is white there too. Measured on the user's screenshots (2026-12-08): 63 brighter in a white place, 87 in a
; dark one, 27 at most anywhere else; plain white, snow or sky is 0.
GATitleHere(t, gr, at := 0) => GATitleScore(t, gr, at) >= 40
; how much brighter the letters are than their outline (0 = too few of them are white: up to 33 % weren't in a real one,
; 66 % or more anywhere else)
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
; where the title is in a bigger screen copy ({w, h, buf}): [x, y] or "". For white places, where a picture search stops
; at the first white spot. Most places are out after a few pixels.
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
    big := {on: Wide(t.on), rim: Wide(t.rim)}, few := Some(big.rim, 10), some_ := Some(big.on, 12), buf := gr.buf, best := 40, spot := ""
    loop Max(0, gr.h - t.h + 1) {
        y := A_Index - 1
        if IsObject(spot) && y > spot[2] + 1             ; (the next pixel over can look like it too: the best one counts)
            break
        loop Max(0, gr.w - t.w + 1) {
            at := y * gr.w + A_Index - 1, dim := 0, a := 0, b := 0
            for i in some_
                if (a += c := NumGet(buf, (i + at) * 4, "uint") >> 8 & 255, c <= 190) && ++dim = 8       ; not white letters
                    continue 2
            for i in few
                b += NumGet(buf, (i + at) * 4, "uint") >> 8 & 255
            if a / some_.Length - b / few.Length > 15 && (v := GATitleScore(big, gr, at)) >= best
                best := v, spot := [A_Index - 1, y]
        }
    }
    return spot
}
; press "/" now? Once each time the box opens, when it has been there for `need` looks, you aren't typing already, and
; no key that would type into it (or mouse button) is held. st: {seen, done, last}. A new box = gone for `gone` ms since
; it was last seen: real time, not a count of looks (a busy, slower PC looked less often, and Gate cast again within a few
; seconds counted as the same box: the auto "/" seemed to work only now and then, the user's Win10 PC 2026-12-09)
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
    if typing {                                      ; you pressed it yourself
        st.done := true
        return false
    }
    return held ? false : st.done := true
}

; ---- the title's spot, one per window size (user, 2026-12-15: "every resolution"): "1920x1080:-18,-278;1036x610:..."
GASpotGet(text, size) => RegExMatch(text, "(?:^|;)" size ":(-?\d+),(-?\d+)(?:;|$)", &m) ? [Integer(m[1]), Integer(m[2])] : ""
GASpotPut(text, size, at) {
    out := size ":" at[1] "," at[2], n := 1
    for s in StrSplit(text, ";")                     ; the newest first, ten at most
        if s != "" && InStr(s, size ":") != 1 && ++n <= 10
            out .= ";" s
    return out
}

; ---- the quick-selection menu (user, 2026-12-10): 3-5 numbered buttons under the Gate box, each with a location
; the dictionary with "1", "2" ... leading to the quick slots' locations (slots: [location or ""])
GAWithQuick(base, slots) {
    m := Map("abbr", base["abbr"].Clone(), "typo", base["typo"])
    for i, d in slots
        if Trim(d) != ""
            m["abbr"][String(i)] := StrLower(Trim(d))
    return m
}
; what a slot's typed text means: an abbreviation (or typo) becomes its location; anything else stays as typed
GAQuickDest(base, typed) => (d := GAMatch(base, Trim(typed))) != "" ? d : StrLower(Trim(typed))
; how a location shows on a button: "desert 3" -> "Desert 3"
GAQuickLabel(dest) => StrTitle(dest)
; the buttons on screen, from the Gate title's top-left (tx, ty) and width: about the box's width (208 px), stacked down
; from its bottom (84 px below the title's top at both window sizes in the user's screenshots, 2026-12-10; moved up a little,
; user 2026-12-10)
GAQuickRects(tx, ty, tw, n) {
    r := [], w := 208, h := 26, cx := tx + tw // 2
    loop n
        r.Push({x: cx - w // 2, y: ty + 82 + (A_Index - 1) * (h + 3), w: w, h: h})
    return r
}
