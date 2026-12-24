global HMEnabled := IniRead(RLTINI, "Features", "House", 0) = 1, HMRun := {hwnd: 0, at: 0, sent: "", n: -1}, HMFile := RegExReplace(A_LineFile, "\\[^\\]+$") "\HouseRun.ahk"
if !(A_Args.Length && A_Args[1] = "--preview")
    OnMessage(0x80D5, RLTP(HMHello)), OnMessage(0x80D6, RLTP(HMCount))
RLTRun("Housemates", HMSync, 200, () => HMEnabled, true)
HMIsOn() => HMEnabled
HMHouses() {
    out := []
    for p in StrSplit(RMUnlock(IniRead(RLTINI, "House", "Code", "")), ",")
        if (c := HMCode(StrSplit(p, "=")[1])) != ""
            out.Push({code: c, on: !InStr(p, "=") || StrSplit(p, "=")[2] = "1"})
    return out
}
HMHousesPut(list) {
    s := ""
    for h in list
        s .= (s = "" ? "" : ",") h.code "=" (h.on ? 1 : 0)
    IniWrite s = "" ? "" : RMLock(s), RLTINI, "House", "Code"
}
HMHouse() {
    s := ""
    for h in HMHouses()
        if h.on
            s .= (s = "" ? "" : ",") h.code
    return s
}
HMOn() {
    if IniRead(RLTINI, "House", "Ok", 0) = 1 && HMHouse() != ""
        return HMSet(true)
    SetTimer HMSetup, -50
}
HMOff() => HMSet(false)
HMSet(on) {
    global HMEnabled := on
    IniWrite on ? 1 : 0, RLTINI, "Features", "House"
    RLTRunSync(), RLTMenuOpen() ? RLTRenderMenu() : 0
}
HMBlurb() => !HMEnabled ? "" : HMRun.n = -1 ? "Connecting..." : HMRun.n = 0 ? "Connected. Nobody else is on yet." : HMRun.n " housemate" (HMRun.n = 1 ? "" : "s") " on."
HMExtras() => [{zone: "x:House:setup", label: "SETUP"}]
HMExtra(action) => HMSetup()
HMSetup() {
    PSMouse &x, &y
    if IniRead(RLTINI, "House", "Ok", 0) != 1 {
        PRTipLong("Your name and health go to your housemates through a free public server (EMQX, HiveMQ or Eclipse).`nThey are encrypted with the house code: only people with the code can read them, and they never see your internet address.`nThe server does see it, like any website you open.")
        return RLTDropdown(["OK, USE A PUBLIC SERVER", "NO, LEAVE IT OFF"], x, y, 300, (t) => InStr(t, "OK") = 1 ? (ToolTip(), IniWrite(1, RLTINI, "House", "Ok"), SetTimer(HMSetup, -50)) : ToolTip())
    }
    side := Integer(IniRead(RLTINI, "House", "Side", 0)), top := Integer(IniRead(RLTINI, "House", "Top", 30)), big := IniRead(RLTINI, "House", "Big", 0) = 1
    hs := HMHouses(), names := []
    for i, h in hs
        names.Push("HOUSE " i ": " SubStr(h.code, 1, 4) "-…  " (h.on ? "ON" : "OFF") "  (click: " (h.on ? "OFF" : "ON") ")")
    if hs.Length > 1
        names.Push("COPY A HOUSE CODE", "LEAVE ONE HOUSE")
    RLTDropdown(!hs.Length ? ["MAKE A NEW HOUSE", "JOIN WITH A CODE", "YOUR NAME: " (PGName() = "" ? "NOT SET" : PGName())]
        : HMNoBlank(names, ["MAKE ANOTHER HOUSE", hs.Length = 1 ? "COPY THE HOUSE CODE" : "", "JOIN WITH A CODE", "YOUR NAME: " (PGName() = "" ? "NOT SET" : PGName()), "SIDE: " (side ? "RIGHT" : "LEFT"), "HEIGHT: " top " %", "SIZE: " (big ? "BIG" : "SMALL"), hs.Length = 1 ? "LEAVE THE HOUSE" : "LEAVE ALL HOUSES"]), x, y, 320, Pick)
    Pick(t) {
        if RegExMatch(t, "^HOUSE (\d+):", &m) {
            hs[Integer(m[1])].on := !hs[Integer(m[1])].on, HMHousesPut(hs), HMSet(HMHouse() != "")
            return HMSetup()
        }
        if InStr(t, "COPY A") = 1
            return HMPickOne(hs, x, y, (h) => (A_Clipboard := h.code, PRTip("House code copied.")))
        if InStr(t, "LEAVE ONE") = 1
            return HMPickOne(hs, x, y, (h) => (hs.RemoveAt(HMAt(hs, h.code)), HMHousesPut(hs), HMSet(HMHouse() != "")))
        if InStr(t, "MAKE") = 1
            Join(c := HMNewCode()), A_Clipboard := c, PRTipLong("The house code is copied (" SubStr(c, 1, 4) "-…).`nGive it to your housemates (JOIN WITH A CODE). Anyone who has it sees your health.")
        else if InStr(t, "COPY") = 1
            A_Clipboard := hs[1].code, PRTip("House code copied.")
        else if InStr(t, "JOIN") = 1
            RLTAsk("THE HOUSE CODE (from a housemate)", "", (c) => Trim(c) = "" ? 0 : HMCode(c) = "" ? PRTipLong("A house code looks like ABCD-EFGH-JKLM-NPQR.") : Join(HMCode(c)), x, y, 300)
        else if InStr(t, "YOUR NAME") = 1
            PGAskName()
        else if InStr(t, "SIDE") = 1
            IniWrite(!side ? 1 : 0, RLTINI, "House", "Side"), HMSetup()
        else if InStr(t, "HEIGHT") = 1
            IniWrite(top >= 70 ? 10 : top + 10, RLTINI, "House", "Top"), HMSetup()
        else if InStr(t, "SIZE") = 1
            IniWrite(!big ? 1 : 0, RLTINI, "House", "Big"), HMSetup()
        else if InStr(t, "LEAVE") = 1
            HMHousesPut([]), HMSet(false)
    }
    Join(c) {
        if !HMAt(hs, c)
            hs.Push({code: c, on: true})
        else
            hs[HMAt(hs, c)].on := true
        HMHousesPut(hs)
        HMSet(true), PGName() = "" ? PGAskName() : 0
    }
}
HMNoBlank(out, a) {
    for s in a
        if s != ""
            out.Push(s)
    return out
}
HMAt(hs, c) {
    for i, h in hs
        if h.code = c
            return i
    return 0
}
HMPickOne(hs, x, y, then) {
    names := []
    for i, h in hs
        names.Push("HOUSE " i ": " SubStr(h.code, 1, 4) "-…")
    RLTDropdown(names, x, y, 300, (t) => RegExMatch(t, "^HOUSE (\d+):", &m) ? then(hs[Integer(m[1])]) : 0)
}
HMHello(wParam, *) {
    HMRun.hwnd := wParam, HMRun.sent := "", HMRun.n := -1
    return 0
}
HMCount(wParam, *) {
    HMRun.n := wParam = 0xFFFF ? -1 : wParam
    RLTMenuOpen() ? SetTimer(RLTRenderMenu, -1) : 0
    return 0
}
HMSync() {
    static read_ := 0, conf := ""
    if HMRun.hwnd && !DllCall("IsWindow", "ptr", HMRun.hwnd)
        HMRun.hwnd := 0, HMRun.n := -1
    if !HMEnabled {
        if HMRun.hwnd
            DllCall("PostMessage", "ptr", HMRun.hwnd, "uint", 0x80D7, "ptr", 0, "ptr", 0), HMRun.hwnd := 0
        HMRun.n := -1, read_ := 0
        return
    }
    if !HMRun.hwnd {
        if !HMRun.at || A_TickCount - HMRun.at > 5000
            HMRun.at := A_TickCount, RLTryRun('"' RLTAhk("Housemates") '" "' HMFile '" ' A_ScriptHwnd)
        return
    }
    if !read_ || A_TickCount - read_ > 1000
        read_ := A_TickCount, conf := "code=" HMHouse() "`nname=" (PGName() = "" ? "Housemate" : PGName()) "`nside=" IniRead(RLTINI, "House", "Side", 0) "`ntop=" IniRead(RLTINI, "House", "Top", 30) "`nbig=" IniRead(RLTINI, "House", "Big", 0)
    t := conf "`nshow=" (RLTOverlayNow ? 1 : 0)
    if t == HMRun.sent
        return
    buf := Buffer(StrPut(t, "UTF-16") * 2), StrPut(t, buf, "UTF-16"), cds := Buffer(A_PtrSize * 3, 0)
    NumPut("uptr", 0x484D, cds, 0), NumPut("uint", buf.Size, cds, A_PtrSize), NumPut("ptr", buf.Ptr, cds, A_PtrSize * 2)
    if DllCall("SendMessageTimeout", "ptr", HMRun.hwnd, "uint", 0x4A, "ptr", A_ScriptHwnd, "ptr", cds, "uint", 0x2, "uint", 60, "ptr*", &r := 0)
        HMRun.sent := t
}
