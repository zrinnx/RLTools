#Include %A_LineFile%\..\SkillData.ahk
global CSMax := 10

CSClean(s) => Trim(RegExReplace(s, "[~;\r\n]", " "))
CSRead(text) {
    out := []
    for part in StrSplit(text, ";") {
        f := StrSplit(part, "~")
        if f.Length < 2 || Trim(f[1]) = "" || !IsNumber(f[2]) || f[2] <= 0 || out.Length >= CSMax
            continue
        out.Push({name: Trim(f[1]), secs: Number(f[2]), by: f.Length > 2 ? f[3] : ""})
    }
    return out
}
CSText(list) {
    s := ""
    for k in list
        s .= (s = "" ? "" : ";") CSClean(k.name) "~" CSNum(k.secs) "~" k.by
    return s
}
CSNum(n) => Round(n, 1) = Round(n) ? Round(n) "" : Round(n, 1) ""
CSOf(owner) {
    out := []
    if CSData.Has(owner)
        for k in CSData[owner]
            out.Push({name: k[1], secs: k[2] + (k.Length > 2 ? k[3] : 0), about: k.Length > 3 && k[4] = "~", note: k.Length > 3 && k[4] != "~" ? k[4] : ""})
    return out
}
CSAll() {
    out := [], seen := Map()
    for o in CSData
        for k in CSOf(o)
            if !seen.Has(k.name)
                seen[k.name] := {name: k.name, secs: k.secs, owner: o, about: k.about}
    for n, k in seen
        out.Push(k)
    return out
}
CSBothClicks(name) => StrLower(name) = "demon flip"
CSPutAway(name) {
    static m := Map("enshroud", 1, "demon flip", 1, "spin kick", 1, "leg breaker", 1, "rising dragon", 1, "lightning elbow", 1, "lightning drop", 1, "monastic stance", 1)
    return m.Has(StrLower(name))
}
CSSlots() => ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "="]
CSSlotName(by) {
    if by = ""
        return "not set"
    if SubStr(by, 1, 2) = "k:"
        return StrUpper(SubStr(by, 3))
    n := Integer(RegExReplace(by, "\D"))
    return (n >= 1 && n <= 12 ? CSSlots()[n] : n) (InStr(by, "R") ? " right click" : "")
}
CSSays(secs) => secs > 99 ? Ceil(secs / 60) "m" : secs >= 10 ? Ceil(secs) "" : Format("{:.1f}", secs)
CSInitials(name) {
    words := StrSplit(RegExReplace(Trim(name), "i)\b(of|the|M[12])\b|[^\w ]"), " "), s := ""
    for w in words
        if w != "" && StrLen(s) < 2
            s .= StrUpper(SubStr(w, 1, 1))
    if StrLen(s) = 1
        for w in words
            if StrLen(w) > 1
                return s StrLower(SubStr(w, 2, 1))
    return s = "" ? "?" : s
}
