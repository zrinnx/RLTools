
RLTNewId(kind) {
    id := Buffer(16, 0), s := Buffer(80, 0)
    DllCall("ole32\CoCreateGuid", "ptr", id), DllCall("ole32\StringFromGUID2", "ptr", id, "ptr", s, "int", 40)
    return kind "-" StrLower(RegExReplace(StrGet(s), "[{}-]"))
}

SHSection(text, sec) => RegExMatch(text, "ims)^\[\Q" sec "\E\][ \t]*\R?(.*?)(?=^\[|\z)", &m) ? m[1] : ""
SHValue(text, sec, key) => RegExMatch(SHSection(text, sec), "im)^\Q" key "\E=([^\r\n]*)", &m) ? Trim(m[1]) : ""
SHPut(text, sec, key, v) {
    if !RegExMatch(text, "im)^\[\Q" sec "\E\][^\r\n]*", &m)
        return RTrim(text, "`r`n") (Trim(text, "`r`n `t") = "" ? "" : "`r`n") "[" sec "]`r`n" key "=" v "`r`n"
    if SHValue(text, sec, key) != "" {
        at := m.Pos + m.Len, RegExMatch(text, "im)^\Q" key "\E=[^\r\n]*", &k, at)
        return SubStr(text, 1, k.Pos - 1) key "=" v SubStr(text, k.Pos + k.Len)
    }
    return SubStr(text, 1, m.Pos + m.Len - 1) "`r`n" key "=" v SubStr(text, m.Pos + m.Len)
}

SHLines(text) {
    sec := "", out := ""
    loop parse text, "`n", "`r" {
        line := Trim(A_LoopField)
        if line ~= "^\[.*\]$"
            sec := line
        else if line != "" && !(line ~= "i)^Changed=") && SubStr(line, 1, 1) != ";"
            out .= sec line "`n"
    }
    return Sort(out)
}
SHSame(a, b) => SHLines(a) == SHLines(b)
SHNewer(mine, theirs) => !(mine ~= "^\d{14}$") || !(theirs ~= "^\d{14}$") || mine = theirs ? "" : theirs > mine ? "newer" : "older"
