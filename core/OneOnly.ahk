#Include %A_LineFile%\..\FullSpeed.ahk
#Include %A_LineFile%\..\ProcName.ahk
RLTOneOnly()
RLTOneOnly() {
    hid := A_DetectHiddenWindows, DetectHiddenWindows(true), old := []
    try for h in WinGetList(A_ScriptFullPath " ahk_class AutoHotkey")
        if h != A_ScriptHwnd
            try {
                old.Push(WinGetPID("ahk_id " h))
                PostMessage 0x10, 0, 0, , "ahk_id " h
            }
    t := A_TickCount
    for p in old
        while ProcessExist(p) {
            if A_TickCount - t > 1500 {
                try ProcessClose p
                break
            }
            Sleep 10
        }
    DetectHiddenWindows hid
}
