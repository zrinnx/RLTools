; ============================================================================
;  Input - shared hotkey handling for RLTools features.
;    * Typing state: Roblox's "/" focuses chat and the Gate box; Enter, Esc or a
;      click ends typing. [U] Opening chat by clicking its icon isn't seen. Macros don't fire while the user is typing.
;    * User hotkeys from settings.ini [Hotkeys], bound with RLTBindHotkey.
;    * RLTCaptureKey(): wait for the next key press, for Settings > Hotkeys.
;  Needs RLTINI and the "Roblox" window group.
; ============================================================================

global RLTTyping := false
global RLTBound := Map()               ; name -> {key, fn}
global RLTSuspended := false           ; F1 (Settings > Hotkeys): pauses Backwards Run and Gate Autofill
global RLTTypingFns := []              ; called with true / false when typing starts / ends
global RLTSlashFns := []               ; called when "/" is pressed in Roblox (Gate Autofill listens)

RLTRobloxActive() => WinActive("ahk_group Roblox")
RLTCanAct() => RLTRobloxActive() && !RLTTyping && RLTPickPrompt = ""   ; true when a macro may send keys
; #HotIf criteria must be the same function object every time, so they are named
RLTHIRoblox(*) => RLTRobloxActive()
RLTHIAct(*) => RLTCanAct()

RLTInputInit() {
    HotIf RLTHIRoblox
    Hotkey "~/", RLTSlash
    for k in ["~Enter", "~NumpadEnter", "~Esc Up", "~LButton Up"]   ; key-ups: no clash with *Esc / *LButton
        Hotkey k, (*) => RLTSetTyping(false)
    HotIf
}

RLTSlash(*) {
    RLTSetTyping(true)
    for fn in RLTSlashFns
        fn.Call()
}

RLTSetTyping(on) {
    global RLTTyping
    if RLTTyping = on
        return
    RLTTyping := on
    for fn in RLTTypingFns
        fn.Call(on)
}

; (re)binds a named hotkey to fn; the key comes from [Hotkeys] name. "" = not set.
; It only fires while Roblox is active and the user isn't typing, so a letter key still types in chat.
RLTBindHotkey(name, fn, def := "") {
    if RLTBound.Has(name) && RLTBound[name].key != "" && RLTBound[name].fn != "" {
        HotIf RLTHIAct
        try Hotkey RLTBound[name].key, "Off"
        HotIf
    }
    key := IniRead(RLTINI, "Hotkeys", name, def)
    RLTBound[name] := {key: key, fn: fn}
    if key = "" || fn = ""                           ; (fn "": another program of ours reads that key itself)
        return
    HotIf RLTHIAct
    try Hotkey key, (*) => fn.Call(), "On"
    catch
        RLTBound[name].key := ""                     ; not a valid key name
    HotIf
}

RLTHotkeyName(name) => RLTBound.Has(name) ? RLTBound[name].key : IniRead(RLTINI, "Hotkeys", name, "")

; waits up to 8 s for one key (with Ctrl/Alt/Shift/Win if held). Esc = cancel (returns -1),
; Backspace = clear (returns ""), otherwise an AHK hotkey string such as "F4" or "^m". mouse: the middle and side
; buttons count too ("MButton", "XButton1", "XButton2"; 2026-12-04, the Autoclicker's toggle like 7Clicker's).
RLTCaptureKey(mouse := true) {
    ih := InputHook("L0 T8")
    ih.KeyOpt("{All}", "ES")
    ih.KeyOpt("{LCtrl}{RCtrl}{LAlt}{RAlt}{LShift}{RShift}{LWin}{RWin}", "-ES")
    btn := ""
    Watch() {
        for b in ["MButton", "XButton1", "XButton2"]
            if GetKeyState(b, "P")
                return (btn := b, ih.Stop())
    }
    ih.Start()
    if mouse
        SetTimer RLTP(Watch), 20
    ih.Wait()
    SetTimer RLTP(Watch), 0
    if btn != ""
        return btn
    if ih.EndReason != "EndKey" || ih.EndKey = "Escape"
        return -1
    if ih.EndKey = "Backspace"
        return ""
    mods := RegExReplace(ih.EndMods, "[<>]")
    m := ""
    for c in ["^", "!", "+", "#"]
        if InStr(mods, c)
            m .= c
    return m ih.EndKey
}

; the Suspend key: like the old script's F1 Suspend, for Backwards Run and Gate Autofill. Not saved.
RLTToggleSuspend() {
    global RLTSuspended := !RLTSuspended
    for fn in RLTSuspendFns
        fn.Call(RLTSuspended)
    ToolTip RLTSuspended ? "Backwards Run and Gate Autofill paused" : "Backwards Run and Gate Autofill back on"
    SetTimer () => ToolTip(), -1500
    if RLTMenuOpen()
        RLTRenderMenu()
}
global RLTSuspendFns := []             ; features that need to react (stop hooks, release keys)
