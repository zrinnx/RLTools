#Include %A_LineFile%\..\BackfireLogic.ahk
global BFEnabled := IniRead(RLTINI, "Features", "Backfire", 0) = 1
global BFMode := Integer(IniRead(RLTINI, "Backfire", "Mode", 1))
global BFRun := {hwnd: 0, sent: "-", at: 0}, BFFile := RegExReplace(A_LineFile, "\\[^\\]+$") "\BackfireRun.ahk"
global BFModeNames := ["BOTH", "SNAPS ONLY", "CASTS ONLY"], BFAllow := IniRead(RLTINI, "Backfire", "Allow", "")
if !(A_Args.Length && A_Args[1] = "--preview") {
    OnMessage(0x80B1, RLTP(BFHello))
    RLTRun("Backfire", BFSync, 50, () => BFEnabled || BFRun.hwnd, true)
}
BFIsOn() => BFEnabled
BFOn() {
    global BFEnabled := true
    IniWrite 1, RLTINI, "Features", "Backfire"
}
BFOff() {
    global BFEnabled := false
    IniWrite 0, RLTINI, "Features", "Backfire"
}
BFBlurb() => BFEnabled && !SWEnabled ? "Needs Selection Watching on (Spell Watch)." : ""
BFExtras() => [{zone: "x:Backfire:mode", label: BFModeNames[BFMode]}, {zone: "x:Backfire:allow", label: "MAY BACKFIRE"}]
BFExtra(action) {
    global BFMode
    if action = "mode" {
        BFMode := Mod(BFMode, 3) + 1
        IniWrite BFMode, RLTINI, "Backfire", "Mode"
    } else if action = "allow"
        BFAllowAsk()
}
BFAllowAsk(again := false) {
    static x := 0, y := 0
    if !again
        PSMouse &x, &y
    allow := IniRead(RLTINI, "Backfire", "Allow", ""), names := []
    for name in SWTaught
        names.Push((BFAllowed(allow, name) ? "MAY BACKFIRE: " : "PROTECTED: ") name)
    if !names.Length
        return PRTip("Teach your spells first (Spell Watch).")
    RLTDropdown(names, x, y, 280, BFAllowPick, "")
}
BFAllowPick(t) {
    name := RegExReplace(t, "^[A-Z ]+: "), allow := IniRead(RLTINI, "Backfire", "Allow", ""), out := []
    for s in StrSplit(allow, ";")
        if Trim(s) != "" && Trim(s) != name
            out.Push(Trim(s))
    if !BFAllowed(allow, name)
        out.Push(name)
    text := ""
    for s in out
        text .= (text = "" ? "" : ";") s
    IniWrite text, RLTINI, "Backfire", "Allow"
    global BFAllow := text
    BFAllowAsk(true)
}
BFHello(wParam, *) {
    BFRun.hwnd := wParam, BFRun.sent := "-"
    return 0
}
BFNow() {
    if !BFEnabled || !SWEnabled || RLTTyping || !RLTRobloxActive() || !IsObject(sel := SWSelected())
        return ""
    if BFAllowed(BFAllow, sel.name) || MHEnabled && sel.name = "Viribus"
        return ""
    bar := SWBox("ManaBar"), hb := SWBox("Hotbar")
    if !IsObject(bar) || !IsObject(hb)
        return ""
    return BFState(BFMode, sel.sp.reg, sel.hasSnap ? sel.sp.snap : "", bar, hb, SWInvOpen() || (RLTHud.bits & 2))
}
BFSync() {
    if BFRun.hwnd && !DllCall("IsWindow", "ptr", BFRun.hwnd)
        BFRun.hwnd := 0
    if !BFEnabled {
        if BFRun.hwnd
            DllCall("PostMessage", "ptr", BFRun.hwnd, "uint", 0x80B2, "ptr", 0, "ptr", 0), BFRun.hwnd := 0
        return
    }
    if !BFRun.hwnd {
        if !BFRun.at || A_TickCount - BFRun.at > 5000
            BFRun.at := A_TickCount
            , RLTryRun('"' RLTAhk("Backfire") '" "' BFFile '" ' A_ScriptHwnd)
        return
    }
    if (t := BFNow()) == BFRun.sent
        return
    b := Buffer(StrPut(t, "UTF-16")), StrPut(t, b, "UTF-16")
    cds := Buffer(3 * A_PtrSize, 0), NumPut("ptr", 0x4246, "ptr", b.Size, "ptr", b.Ptr, cds), r := 0
    if DllCall("SendMessageTimeoutW", "ptr", BFRun.hwnd, "uint", 0x4A, "ptr", A_ScriptHwnd, "ptr", cds, "uint", 2, "uint", 200, "ptr*", &r, "ptr")
        BFRun.sent := t
}
RLTryRun(cmd) {
    try Run cmd
}
