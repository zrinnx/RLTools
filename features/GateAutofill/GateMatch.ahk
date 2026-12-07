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
