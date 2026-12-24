
global RLTTyping := false
global RLTBound := Map()
global RLTSuspended := false
global RLTTypingFns := []
global RLTSlashFns := []

RLTRobloxActive() => WinActive("ahk_group Roblox")
RLTCanAct() => RLTRobloxActive() && !RLTTyping && RLTPickPrompt = ""
RLTHIRoblox(*) => RLTRobloxActive()
RLTHIAct(hk := "", *) => RLTCanAct() || RLTAnywhere(hk)
RLTAnywhere(hk) {
    if hk = "" || !RLTBound.Has("Dashboard") || RLTBound["Dashboard"].key != hk || IniRead(RLTINI, "Accounts", "DashboardAnywhere", 1) != 1
        return false
    return RLTCapturing = ""
}

RLTInputInit() {
    HotIfWinActive "ahk_group Roblox"
    Hotkey "~/", RLTSlash
    for k in RLTEndKeys
        Hotkey k, (*) => RLTSetTyping(false), "Off"
    HotIfWinActive
}
global RLTEndKeys := ["~Enter", "~NumpadEnter", "~Esc Up"], RLTClickWas := false
RLTWatchEnd(on) {
    global RLTClickWas
    HotIfWinActive "ahk_group Roblox"
    for k in RLTEndKeys
        Hotkey k, on ? "On" : "Off"
    HotIfWinActive
    if on
        RLTClickWas := (DllCall("GetAsyncKeyState", "int", 1, "short") & 0x8000) != 0
    SetTimer RLTP(RLTClickLook), on ? 20 : 0
}
RLTClickLook() {
    global RLTClickWas
    s := DllCall("GetAsyncKeyState", "int", 1, "short"), down := (s & 0x8000) != 0
    let := !down && (RLTClickWas || s & 1), RLTClickWas := down
    if let && RLTRobloxActive()
        RLTSetTyping(false)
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
    RLTWatchEnd(on)
    for fn in RLTTypingFns
        fn.Call(on)
}

RLTBindHotkey(name, fn, def := "") {
    if RLTBound.Has(name) && RLTBound[name].key != "" && RLTBound[name].fn != "" {
        HotIf RLTHIAct
        try Hotkey RLTBound[name].key, "Off"
        HotIf
    }
    key := IniRead(RLTINI, "Hotkeys", name, def)
    RLTBound[name] := {key: key, fn: fn}
    if key = "" || fn = ""
        return
    HotIf RLTHIAct
    try Hotkey key, (*) => fn.Call(), "On"
    catch
        RLTBound[name].key := ""
    HotIf
}

RLTHotkeyName(name) => RLTBound.Has(name) ? RLTBound[name].key : IniRead(RLTINI, "Hotkeys", name, "")

global RLTKeyWait := false
RLTCaptureKey(mouse := true) {
    global RLTKeyWait := true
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
    RLTKeyWait := false
    if btn != ""
        return btn
    if ih.EndReason != "EndKey"
        return -1
    if ih.EndKey = "Backspace" || ih.EndKey = "Escape"
        return ""
    mods := RegExReplace(ih.EndMods, "[<>]")
    m := ""
    for c in ["^", "!", "+", "#"]
        if InStr(mods, c)
            m .= c
    return m ih.EndKey
}

RLTToggleSuspend() {
    global RLTSuspended := !RLTSuspended
    for fn in RLTSuspendFns
        fn.Call(RLTSuspended)
    if RLTSuspended {
        if CMPid
            try WinClose("ahk_pid " CMPid " ahk_class AutoHotkey")
        if STT.on
            STStop()
    }
    ToolTip RLTSuspended ? "PAUSE ALL: nothing of RLTools presses keys" : "PAUSE ALL off: back on"
    SetTimer () => ToolTip(), -1500
    if RLTMenuOpen()
        RLTRenderMenu()
}
global RLTSuspendFns := []
