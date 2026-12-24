global HAHidden := false
OnMessage(0x80E0, (wParam, *) => (HAMine(wParam = 1), 0))
HAMine(hide) {
    static done := Map()
    global HAHidden := hide
    if !hide && !done.Count
        return
    dhw := A_DetectHiddenWindows
    DetectHiddenWindows true
    list := WinGetList("ahk_pid " DllCall("GetCurrentProcessId"))
    DetectHiddenWindows dhw
    seen := Map()
    for h in list {
        seen[h] := 1
        if hide != done.Has(h)
            DllCall("dwmapi\DwmSetWindowAttribute", "ptr", h, "uint", 13, "int*", hide ? 1 : 0, "uint", 4)
        if hide
            done[h] := 1
    }
    if !hide
        done.Clear()
    else
        for h in done.Clone()
            if !seen.Has(h)
                done.Delete(h)
}
HASetAll(hide) {
    HAMine(hide), HATell(hide)
    SetTimer HAAgain, hide ? 500 : 0
}
HAAgain() => (HAMine(true), HATell(true))
HATell(hide) {
    me := DllCall("GetCurrentProcessId"), dir := RegExReplace(A_LineFile, "\\core\\[^\\]+$")
    dhw := A_DetectHiddenWindows
    DetectHiddenWindows true
    for h in WinGetList("ahk_class AutoHotkey")
        try if WinGetPID(h) != me && InStr(WinGetTitle(h), dir) = 1
            DllCall("PostMessage", "ptr", h, "uint", 0x80E0, "ptr", hide ? 1 : 0, "ptr", 0)
    DetectHiddenWindows dhw
}
