; ============================================================================
;  GateMatch - the Gate Autofill dictionary and matcher. Pure logic (no screen, no keys), tested by
;  tests\test_gate.ahk.
;  GALoad(file) -> Map("abbr", Map(short -> destination), "typo", Map(mistake -> destination)), lower case.
;  GAMatch(m, typed) -> the destination to fill, or "" (no match yet, or ambiguous).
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

; ---- pressing "/" when the Gate box opens (2026-12-06)
; the taught title's pixels ({w, h, buf}; 0xFF00FF = not text) as lists: its white cells, and the gaps between
GATitleCells(px) {
    on := [], off := []
    loop px.w * px.h
        (NumGet(px.buf, (A_Index - 1) * 4, "uint") & 0xFFFFFF) = 0xFF00FF ? off.Push(A_Index - 1) : on.Push(A_Index - 1)
    return {w: px.w, h: px.h, on: on, off: off}
}
; is the title exactly here (gr: a screen copy as big as it)? Its letters are white AND the gaps aren't: white
; snow or sky alone never counts
GATitleHere(t, gr) {
    White(i, least) {
        c := NumGet(gr.buf, i * 4, "uint")
        return (c >> 16 & 255) > least && (c >> 8 & 255) > least && (c & 255) > least
    }
    miss := 0, most := t.on.Length * 0.2
    for i in t.on
        if !White(i, 190) && ++miss > most
            return false
    lit := 0, most := t.off.Length * 0.15
    for i in t.off
        if White(i, 215) && ++lit > most
            return false
    return t.on.Length > 0
}
; press "/" now? Once each time the box opens, when it has been there for two looks, you aren't typing already, and
; no key that would type into it (or mouse button) is held. st: {seen, gone, done}
GASlashStep(st, open, typing, held) {
    if !open {
        st.seen := 0
        if ++st.gone >= 8                             ; (a third of a second)
            st.done := false
        return false
    }
    st.gone := 0
    if st.done || ++st.seen < 2
        return false
    if typing {                                      ; you pressed it yourself
        st.done := true
        return false
    }
    return held ? false : st.done := true
}
