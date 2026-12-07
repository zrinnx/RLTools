; ============================================================================
;  Backwards Run / Block Run  -  a feature of RLTools (RLTools.ahk includes this file).
;  The user's "Backwards Running.ahk", moved in unchanged in behaviour:
;    double-tap S (within 200 ms) -> tap W, hold W, tap Up, hold Down; release S -> release W and Down.
;    a single S is a normal S.
;  New: it never fires while you're typing (chat / Gate box), so S types normally there.
;  The old script's F1 Suspend is now RLTools' Suspend key (Settings > Hotkeys, F1 by default); it pauses
;  Backwards Run and Gate Autofill.
;  Facts: docs/FEATURES.md §2.
; ============================================================================

global BREnabled := IniRead(RLTINI, "Features", "BackwardsRun", 0) = 1
global BRTapped := false, BRTapTime := 0, BRActive := false, BRHeld := false

BRIsOn() => BREnabled
BROn() {
    global BREnabled := true
}
BROff() {
    global BREnabled := false
    BRRelease()
}

RLTSuspendFns.Push((on) => on ? BRRelease() : 0)

; the S hotkeys exist only while it's on, Roblox is active and you aren't typing;
; the key-up handler is active whenever our S-down handler took the press, so keys are always released
BRHIDown(*) => BREnabled && !RLTSuspended && RLTCanAct() && !BRModsHeld()
; Win / Ctrl / Alt + S belong to Windows and other apps (Win+Shift+S = screenshot); Shift is fine (sprint)
BRModsHeld() => GetKeyState("LWin", "P") || GetKeyState("RWin", "P") || GetKeyState("Ctrl", "P") || GetKeyState("Alt", "P")
BRHIUp(*) => BRHeld

BRInit() {
    HotIf BRHIDown
    Hotkey "$*s", BRDown
    HotIf BRHIUp
    Hotkey "$*s up", BRUp
    HotIf
}

BRDown(*) {
    global BRTapped, BRTapTime, BRActive, BRHeld
    if BRHeld                                       ; key repeat while held
        return
    BRHeld := true
    if BRTapped && A_TickCount - BRTapTime < 200 {
        ; double tap: W tap, hold W, tap Up, hold Down (exactly the old script's order)
        BRTapped := false, BRActive := true
        SendInput "{w down}"
        SendInput "{w up}"
        SendInput "{w down}"
        SendInput "{Up}"
        SendInput "{Down down}"
    } else {
        BRTapped := true, BRTapTime := A_TickCount
        SetTimer BRResetTap, -200
        SendInput "{s down}"
    }
}

BRUp(*) {
    global BRHeld := false
    if BRActive
        BRRelease()
    else
        SendInput "{s up}"
}

BRRelease() {
    global BRActive
    if !BRActive
        return
    SendInput "{w up}"
    SendInput "{Down up}"
    BRActive := false
}

BRResetTap() {
    global BRTapped := false
}
