; ============================================================================
;  ExternalLogic - the EXTERNAL tab's list of the user's own macros. Pure logic, tested by tests\test_external.ahk.
;    EXParse(body)          [External] section text (Macro1=path ...) -> [path, ...] in order
;    EXIniText(list)        the other way round
;    EXAdd(list, path)      add an .ahk file if it's new; true if added (no limit, user 2026-11-30)
;    EXMove(list, from, to) reorder (clamped)
;    EXName(path) / EXFolder(path)
;    EXTitleIs(title, path) is this AutoHotkey main window (hidden, "<path> - AutoHotkey v...") that script?
;    An entry is "path" or "path|group" (2026-12-04). A path with no drive ("macros\Shinobi.ahk") is a macro
;    moved INTO RLTools: it sits in features\External\macros\, so it travels with exports and backups.
;    EXStored(e) / EXGroupOf(e) / EXWithGroup(e, group)   the two parts of an entry
;    EXInside(stored) / EXResolve(stored, dir)            moved into RLTools? / the real path
;    EXGroups(list)                                       the groups, in the order they first show
;    EXRows(list, closed)  what the tab shows: [{i}] for a macro, [{head, n}] for a group (its macros under it
;                          unless its name is in closed); a group sits where its first macro is
; ============================================================================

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
        if EXStored(p) = path                        ; = is case-insensitive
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
