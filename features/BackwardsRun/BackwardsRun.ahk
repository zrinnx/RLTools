
global BREnabled := IniRead(RLTINI, "Features", "BackwardsRun", 0) = 1
global BRKeysFile := RegExReplace(A_LineFile, "\\[^\\]+$") "\BackwardsRunKeys.ahk"
global BRHwnd := 0, BRSent := -1, BRStartAt := 0

BRIsOn() => BREnabled
BROn() {
    global BREnabled := true
    BRSync()
}
BROff() {
    global BREnabled := false, BRHwnd
    BRSync()
    if BRHwnd
        DllCall("PostMessage", "ptr", BRHwnd, "uint", 0x8013, "ptr", 0, "ptr", 0), BRHwnd := 0
}

BRInit() {
    if A_Args.Length && A_Args[1] = "--preview"
        return
    OnMessage(0x8011, BRHello)
    RLTSuspendFns.Push((on) => BRSync())
    RLTTypingFns.Push((on) => BRSync())
    RLTRun("BackwardsRun", BRSync, 100, () => BREnabled, true)
}

BRHello(wParam, *) {
    global BRHwnd := wParam, BRSent := -1
    if !BREnabled
        return (DllCall("PostMessage", "ptr", BRHwnd, "uint", 0x8013, "ptr", 0, "ptr", 0), BRHwnd := 0)
    BRSync()
    return 0
}

BRSync() {
    global BRHwnd, BRSent, BRStartAt
    if BRHwnd && !DllCall("IsWindow", "ptr", BRHwnd)
        BRHwnd := 0
    if !BRHwnd {
        if BREnabled && A_TickCount - BRStartAt > 5000 {
            BRStartAt := A_TickCount
            try Run '"' RLTAhk("Backwards Run") '" "' BRKeysFile '" ' A_ScriptHwnd
        }
        return
    }
    st := !BREnabled || RLTSuspended || RLTTyping || RLTPickPrompt != "" || CMBusy() ? 1 : 0
    if st != BRSent
        BRSent := st, DllCall("PostMessage", "ptr", BRHwnd, "uint", 0x8012, "ptr", st, "ptr", 0)
}
