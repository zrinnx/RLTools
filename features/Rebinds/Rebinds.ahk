#Include %A_LineFile%\..\RebindLogic.ahk
global RBEnabled := IniRead(RLTINI, "Features", "Rebinds", 0) = 1
global RB := {hwnd: 0, sent: -1, at: 0, file: RegExReplace(A_LineFile, "\\[^\\]+$") "\RebindRun.ahk"}
if !(A_Args.Length && A_Args[1] = "--preview") {
    OnMessage(0x8031, RLTP(RBHello))
    RLTSuspendFns.Push((on) => RBSync()), RLTTypingFns.Push((on) => RBSync())
}
RLTRun("Key rebinds", RBSync, 100, () => RBEnabled, true)

RBList() => RBParse(IniRead(RLTINI, "Rebinds", "List", ""))
RBIsOn() => RBEnabled
RBOn() => RBSet(true)
RBOff() => RBSet(false)
RBSet(on) {
    global RBEnabled := on
    IniWrite on ? 1 : 0, RLTINI, "Features", "Rebinds"
    if !on && RB.hwnd
        DllCall("PostMessage", "ptr", RB.hwnd, "uint", 0x8033, "ptr", 0, "ptr", 0), RB.hwnd := 0
    RBSync()
}
RBHello(wParam, *) {
    RB.hwnd := wParam, RB.sent := -1
    if !RBEnabled
        return (DllCall("PostMessage", "ptr", RB.hwnd, "uint", 0x8033, "ptr", 0, "ptr", 0), RB.hwnd := 0)
    RBSync()
    return 0
}
RBSync() {
    if RB.hwnd && !DllCall("IsWindow", "ptr", RB.hwnd)
        RB.hwnd := 0
    if !RB.hwnd {
        if RBEnabled && A_TickCount - RB.at > 5000 && RLTPreviewFile = "" && !(A_Args.Length && A_Args[1] = "--preview") {
            RB.at := A_TickCount
            try Run '"' RLTAhk("Key Rebinds") '" "' RB.file '" ' A_ScriptHwnd ' "' RLTINI '"'
        }
        return
    }
    st := !RBEnabled || RLTSuspended || RLTTyping || RLTKeyWait || RLTPickPrompt != "" || CMBusy() ? 1 : 0
    if st != RB.sent
        RB.sent := st, DllCall("PostMessage", "ptr", RB.hwnd, "uint", 0x8032, "ptr", st, "ptr", 0)
}
RBBlurb() => !RBEnabled ? "" : (n := RBList().Length) ? n " rebind" (n = 1 ? "" : "s") ", only in Rogue Lineage and never while you type." : "No rebinds yet: SET THEM UP."
RBExtras() => [{zone: "x:Rebinds:list", label: "SET THEM UP"}]
RBExtra(action) => RLTDoZone("tab:KEYS")
RBAsk() {
    PSMouse &x, &y
    items := ["ADD A REBIND"], of := Map()
    for r in RBList()
        items.Push(t := RBName(r.from) "  >  " RBName(r.to)), of[t] := r.from
    RLTDropdown(items, x, y, 300, (t) => of.Has(t) ? SetTimer(() => RBOne(of[t], x, y), -50) : SetTimer(RBAdd, -50))
}
RBOne(from, x, y) => RLTDropdown(["CHANGE THE KEY IT GIVES", "REMOVE IT"], x, y, 260, (t) => InStr(t, "REMOVE") = 1 ? RBSave(RBDrop(RBList(), from)) : SetTimer(() => RBAdd(from), -50))
RBAdd(from := "") {
    if from = "" {
        ToolTip "Press the key YOU will press (a mouse button works too: middle, 4, 5). Esc: cancel."
        from := RBCapture(true)
        if from = "" || from = -1
            return ToolTip()
    }
    ToolTip "Now press the key the GAME should get for " RBName(from) ". Esc: cancel."
    to := RBCapture(false), ToolTip()
    if to = "" || to = -1
        return
    taken := Map()
    for b in KMBinds()
        if b.key != ""
            taken[b.key] := b.label
    if (why := RBWhy(from, to, RBList(), taken)) != ""
        return PRTipLong(why)
    RBSave(RBPut(RBList(), from, to))
    if from ~= "i)^[LR]?Alt$"
        PRTipLong("Alt is rebound: Alt+Tab won't work while Roblox is in front. The Windows key still does, and so does PAUSE ALL.")
}
RBSave(list) {
    IniWrite RBText(list), RLTINI, "Rebinds", "List"
    if RB.hwnd
        DllCall("PostMessage", "ptr", RB.hwnd, "uint", 0x8034, "ptr", 0, "ptr", 0)
    RLTMenuOpen() ? RLTRenderMenu() : 0
}
RBCapture(mouse) {
    global RLTKeyWait := true
    ih := InputHook("L0 T8"), ih.KeyOpt("{All}", "ES"), btn := ""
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
    return ih.EndKey = "Escape" ? "" : ih.EndKey
}
