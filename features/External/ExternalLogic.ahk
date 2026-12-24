
EXStored(e) => (p := InStr(e, "|")) ? SubStr(e, 1, p - 1) : e
EXGroupOf(e) => (p := InStr(e, "|")) ? SubStr(e, p + 1) : ""
EXWithGroup(e, grp) => EXStored(e) (Trim(grp) != "" ? "|" Trim(StrReplace(grp, "|")) : "")
EXInside(stored) => !RegExMatch(stored, "^([A-Za-z]:|\\)")
EXResolve(stored, dir) => EXInside(stored) ? dir "\" stored : stored

EXHas(arr, s) {
    for x in arr
        if x = s
            return true
    return false
}

EXGroups(list) {
    out := []
    for e in list
        if (g := EXGroupOf(e)) != "" && !EXHas(out, g)
            out.Push(g)
    return out
}

EXRows(list, closed) {
    rows := [], done := []
    for i, e in list {
        grp := EXGroupOf(e)
        if grp = "" {
            rows.Push({i: i})
            continue
        }
        if EXHas(done, grp)
            continue
        done.Push(grp)
        members := []
        for j, e2 in list
            if EXGroupOf(e2) = grp
                members.Push(j)
        rows.Push({head: grp, n: members.Length})
        if !EXHas(closed, grp)
            for j in members
                rows.Push({i: j, grp: grp})
    }
    return rows
}

EXParse(body) {
    list := []
    for line in StrSplit(body, "`n", "`r")
        if RegExMatch(line, "^Macro\d+=(.+)$", &m) && Trim(m[1]) != ""
            list.Push(Trim(m[1]))
    return list
}

EXIniText(list) {
    s := ""
    for i, p in list
        s .= (i > 1 ? "`n" : "") "Macro" i "=" p
    return s
}

EXAdd(list, path) {
    if !(path ~= "i)\.ahk$")
        return false
    for p in list
        if EXStored(p) = path
            return false
    list.Push(path)
    return true
}

EXName(path) => RegExReplace(RegExReplace(path, "^.*\\"), "i)\.ahk$")
EXFolder(path) => RegExReplace(path, "\\[^\\]*$")

EXTitleIs(title, path) => SubStr(title, 1, StrLen(path) + 13) = path " - AutoHotkey"

EXMove(list, from, to) {
    to := Max(1, Min(list.Length, to))
    if from < 1 || from > list.Length || from = to
        return
    p := list.RemoveAt(from)
    list.InsertAt(to, p)
}

EXVersion(text) {
    if RegExMatch(text, "im)^[\s\x{FEFF}]*#Requires\s+AutoHotkey\s+[<>=v\s]*(\d)", &m)
        return m[1] = "1" ? 1 : 2
    text := RegExReplace(text, "s)/\*.*?\*/")
    if RegExMatch(text, "im)^\s*(#NoEnv|#IfWin(Not)?(Active|Exist)\b|#If\b|SetBatchLines\b|IfWin(Not)?(Active|Exist)\b|IfEqual\b|StringReplace\b|(Send(Input|Raw|Event|Play)?|Sleep|MouseMove|MouseClick|Click|SetTimer|Gui|Hotkey|MsgBox|ToolTip|WinActivate|CoordMode|PixelSearch|PixelGetColor|ImageSearch|SendMode|SetWorkingDir|IniRead|IniWrite|Loop|Run)\s*,)")
        return 1
    return 0
}
