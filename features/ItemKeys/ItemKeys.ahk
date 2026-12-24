global IKEnabled := IniRead(RLTINI, "Features", "ItemKeys", 0) = 1, IKRun := {hwnd: 0, at: 0, sent: ""}, IKFile := RegExReplace(A_LineFile, "\\[^\\]+$") "\ItemRun.ahk"
if !(A_Args.Length && A_Args[1] = "--preview")
    OnMessage(0x80D1, RLTP(IKHello)), OnMessage(0x80D2, RLTP(IKSaid))
RLTRun("Item keys", IKSync, 200, () => IKEnabled, true)
IKList() {
    out := []
    for n in StrSplit(IniRead(RLTINI, "ItemKeys", "List", ""), "|")
        if Trim(n) != ""
            out.Push(Trim(n))
    return out
}
IKInit() {
    for n in IKList()
        IKPut(n)
}
IKPut(n) => RLTHotkeyFns["Item:" n] := {label: "Item: " n, fn: IKGo.Bind(n), def: ""}
IKIsOn() => IKEnabled
IKOn() => IKSet(true)
IKOff() => IKSet(false)
IKSet(on) {
    global IKEnabled := on
    IniWrite on ? 1 : 0, RLTINI, "Features", "ItemKeys"
    if on && !IKList().Length
        SetTimer IKAsk, -50
}
IKBlurb() => !IKEnabled ? "" : (n := IKList().Length) ? n " item" (n = 1 ? "" : "s") ". Press one's key and it's in your hand." : "No items yet: ITEMS."
IKExtras() => [{zone: "x:ItemKeys:items", label: "ITEMS"}]
IKExtra(action) => IKAsk()
IKAsk() {
    PSMouse &x, &y
    items := ["ADD AN ITEM"], of := Map()
    for n in IKList()
        k := RLTHotkeyName("Item:" n), items.Push(t := n "   [" (k = "" ? "NO KEY" : StrUpper(k)) "]"), of[t] := n
    RLTDropdown(items, x, y, 300, (t) => of.Has(t) ? SetTimer(() => IKOne(of[t], x, y), -50) : RLTAsk("ITEM (its name as on its card in the game)", "", IKAdd, x, y, 300))
}
IKOne(n, x, y) {
    RLTDropdown(["CHANGE ITS KEY", "REMOVE " n], x, y, 260, (t) => InStr(t, "REMOVE") = 1 ? IKDrop(n) : PGKeyFor("Item:" n))
}
IKAdd(t) {
    if (n := Trim(RegExReplace(t, "[|=\[\]\x00-\x1F]"))) = ""
        return
    for o in IKList()
        if o = n
            return PRTip(n " is on the list already.")
    IniWrite (s := IniRead(RLTINI, "ItemKeys", "List", "")) (s = "" ? "" : "|") n, RLTINI, "ItemKeys", "List"
    IKPut(n), RLTBindHotkey("Item:" n, RLTHotkeyFns["Item:" n].fn), PGKeyFor("Item:" n)
    RLTMenuOpen() ? RLTRenderMenu() : 0
}
IKDrop(n) {
    s := ""
    for o in IKList()
        if o != n
            s .= (s = "" ? "" : "|") o
    KMPut("rlt:Item:" n, ""), RLTHotkeyFns.Delete("Item:" n), RLTBound.Has("Item:" n) ? RLTBound.Delete("Item:" n) : 0
    IniDelete(RLTINI, "Hotkeys", "Item:" n), IniWrite(s, RLTINI, "ItemKeys", "List"), RLTMenuOpen() ? RLTRenderMenu() : 0
}
IKGo(n) => IKEnabled && !RLTSuspended && IKRun.hwnd ? IKSend("go=" n) : 0
IKSend(text) {
    buf := Buffer(StrPut(text, "UTF-16") * 2), StrPut(text, buf, "UTF-16"), cds := Buffer(A_PtrSize * 3, 0)
    NumPut("uptr", 0x494B, cds, 0), NumPut("uint", buf.Size, cds, A_PtrSize), NumPut("ptr", buf.Ptr, cds, A_PtrSize * 2)
    return DllCall("SendMessageTimeout", "ptr", IKRun.hwnd, "uint", 0x4A, "ptr", A_ScriptHwnd, "ptr", cds, "uint", 0x2, "uint", 200, "ptr*", &r := 0)
}
IKHello(wParam, *) {
    IKRun.hwnd := wParam, IKRun.sent := ""
    return 0
}
IKSaid(wParam, *) {
    SetTimer(() => PRTip(wParam = 1 ? "That item isn't on your hotbar or in your inventory." : "The inventory didn't open."), -1)
    return 0
}
IKSync() {
    if IKRun.hwnd && !DllCall("IsWindow", "ptr", IKRun.hwnd)
        IKRun.hwnd := 0
    if !IKEnabled {
        if IKRun.hwnd
            DllCall("PostMessage", "ptr", IKRun.hwnd, "uint", 0x80D3, "ptr", 0, "ptr", 0), IKRun.hwnd := 0
        return
    }
    if !IKRun.hwnd {
        if !IKRun.at || A_TickCount - IKRun.at > 5000
            IKRun.at := A_TickCount, RLTryRun('"' RLTAhk("Item Keys") '" "' IKFile '" ' A_ScriptHwnd)
        return
    }
    if (t := RLTRobloxActive() && !SABusy() && !SWLearning ? "look=1" : "look=0") != IKRun.sent && IKSend(t)
        IKRun.sent := t
}
