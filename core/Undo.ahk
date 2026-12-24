#Include %A_LineFile%\..\UndoLogic.ahk
global UN := {list: [], before: "", at: 0}
UNRead() {
    m := Map()
    try for s in StrSplit(IniRead(RLTINI), "`n")
        for line in StrSplit(IniRead(RLTINI, s), "`n")
            if (i := InStr(line, "=")) > 1
                m[s "|" SubStr(line, 1, i - 1)] := SubStr(line, i + 1)
    return m
}
UNClicked() {
    if A_TickCount - UN.at > 9500 || !IsObject(UN.before)
        UN.before := UNRead(), UN.at := A_TickCount, UN.n := UN.list.Length
    SetTimer UNLook, -1500
    SetTimer UNLookLate, -9000
}
UNLookLate() => UNLook()
UNLook() {
    if !IsObject(UN.before) || !(d := UNDiff(UN.before, UNRead())).Length
        return
    if UN.list.Length > UN.n
        UN.list.Pop()
    UN.list.Push(d)
    while UN.list.Length > 20
        UN.list.RemoveAt(1), UN.n := Max(0, UN.n - 1)
    RLTMenuOpen() && RLTTab = "SETTINGS" ? RLTRenderMenu() : 0
}
UNLabel() {
    if !UN.list.Length
        return ""
    d := UN.list[UN.list.Length], k := StrSplit(d[1].k, "|")
    return k[1] " " (k.Length > 1 ? k[2] : "") (d.Length > 1 ? " (+" d.Length - 1 ")" : "")
}
UNUndo() {
    if !UN.list.Length
        return
    for c in UN.list.Pop() {
        k := StrSplit(c.k, "|", , 2)
        if c.old = ""
            IniDelete RLTINI, k[1], k[2]
        else IniWrite c.old, RLTINI, k[1], k[2]
    }
    Reload
}
UNRender(g, y) {
    if !UN.list.Length
        return 0
    RLBox(g, 16, y, RLTW - 32, 40)
    RLTextFit(g, "Last change: " UNLabel() "  ·  " UN.list.Length " to undo", 30, y, RLTW - 260, 40, 12, RL.sub, 0, 8)
    bw := 200, bx := RLTW - 32 - bw, RLTZones["un:go"] := [bx, y + 5, bw, 30]
    RLBox(g, bx, y + 5, bw, 30, RLTHz = "un:go" ? "hover" : "normal")
    RLTextFit(g, "UNDO (RESTARTS)", bx + 4, y + 5, bw - 8, 30, 12, RL.ink, 1, 8)
    return 48
}
