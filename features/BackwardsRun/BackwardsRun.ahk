; ============================================================================
;  Backwards Run / Block Run  -  a feature of RLTools (RLTools.ahk includes this file).
;  The user's "Backwards Running.ahk": double-tap S = run backwards, letting go of S or pressing W ends it.
;  The keys themselves are in BackwardsRunKeys.ahk, a small program of its own (why: see there). This file starts
;  and stops it, and tells it when to keep still: off, the Suspend key, typing (chat / Gate box), a box setup.
;  Facts: docs/FEATURES.md §2.
; ============================================================================

global BREnabled := IniRead(RLTINI, "Features", "BackwardsRun", 0) = 1
global BRKeysFile := RegExReplace(A_LineFile, "\\[^\\]+$") "\BackwardsRunKeys.ahk"
global BRHwnd := 0, BRSent := -1, BRStartAt := 0      ; its window, the last state sent, when it was started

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
    SetTimer BRSync, 100
    BRSync()
}

BRHello(wParam, *) {
    global BRHwnd := wParam, BRSent := -1
    if !BREnabled                                    ; switched off while it was starting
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
            try Run '"' A_AhkPath '" "' BRKeysFile '" ' A_ScriptHwnd
        }
        return
    }
    st := !BREnabled || RLTSuspended || RLTTyping || RLTPickPrompt != "" || CMBusy() ? 1 : 0     ; (a macro recorded or played: still)
    if st != BRSent
        BRSent := st, DllCall("PostMessage", "ptr", BRHwnd, "uint", 0x8012, "ptr", st, "ptr", 0)
}
