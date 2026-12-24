#Include %A_LineFile%\..\RefreshLogic.ahk
global RS := {list: [], live: Map(), away: Map(), n: 0, done: 0, failed: [], running: false}
RSBusy(id) => RS.live.Has(id) || RS.away.Has(id) && A_TickCount < RS.away[id].until
SetTimer(RSTip, -60000)

RSLast() => IniRead(RLTINI, "SignIns", "Last", "")
RSSince() => IniRead(RLTINI, "SignIns", "Since", "")
RSConnected() {
    if RSSince() = ""
        IniWrite A_NowUTC, RLTINI, "SignIns", "Since"
}
RSDueLine() {
    if !RMOn() || !RSDue(RSLast(), RSSince(), A_NowUTC)
        return ""
    return RSLast() = "" ? "Your Account Manager sign-ins were never refreshed: SETTINGS > ACCOUNT MANAGER."
        : "Your Account Manager sign-ins were last refreshed " RSDays(RSLast(), A_NowUTC) " days ago: SETTINGS > ACCOUNT MANAGER."
}
RSTip() {
    if RLTPreviewFile != "" || (t := RSDueLine()) = "" || IniRead(RLTINI, "SignIns", "Told", "") = FormatTime(, "yyyyMMdd")
        return
    IniWrite FormatTime(, "yyyyMMdd"), RLTINI, "SignIns", "Told"
    PRTip(t)
}

RSStart() {
    if RS.running
        return RSStop("Stopped. The accounts it had opened are closed.")
    if !RMOn()
        return YASideTo("ram")
    if !RMRunning() {
        if MsgBox("Roblox Account Manager isn't running. Start it? Then click REFRESH ALL SIGN-INS again.", "RLTools", "YesNo Icon? 0x40000 Owner" RLTMenu.Hwnd) = "Yes"
            RMStartIt()
        return
    }
    if YALaunching()
        return PRTip("Accounts are being launched already (ACCOUNTS): wait for that, or stop it.")
    todo := [], open := 0
    for a in YAAll()
        if YAV(a.v, "Account|Ram") = "1"
            RMWindow(a.v) ? open++ : todo.Push(a.id)
    if !todo.Length
        return PRTip(open ? "They're all open now: their sign-ins are fresh." : "None of your accounts is in Roblox Account Manager.")
    if MsgBox("Opens all " todo.Length " accounts in Account Manager, 2 at a time, and closes each once it's loaded in. About " RSMinutes(todo.Length) " minutes."
        . (open ? "`n`n" open " open now are left alone." : "") "`n`nStart?", "Refresh all sign-ins", "YesNo Icon? 0x40000 Owner" RLTMenu.Hwnd) != "Yes"
        return
    RS.list := todo, RS.live := Map(), RS.away := Map(), RS.n := todo.Length, RS.done := 0, RS.failed := [], RS.running := true
    SetTimer RSStep, 1000
    RSStep()
}
RSStep() {
    if !RS.running
        return SetTimer(RSStep, 0)
    if !RMRunning()
        return RSStop("Account Manager was closed: the refresh stopped.")
    for id in RSKeys(RS.live) {
        r := RS.live[id], a := YAGet(id), h := IsObject(a) ? RMWindow(a.v) : 0, t := A_TickCount - r.at
        if !h {
            if !r.came && (t > 3000 && !RM.asked.Has(id) || t > 60000) {
                RS.failed.Push(IsObject(a) ? YAName(a.v) : id), RS.live.Delete(id)
                if t > 60000
                    RS.away[id] := {until: A_TickCount + 60000, late: true}
                continue
            }
            if r.came
                RS.done++, RS.live.Delete(id)
            continue
        }
        if !r.came
            r.came := A_TickCount, r.h := h
        now := AALoading(h) > 40, r.seen := r.seen || now
        if RSLoaded(A_TickCount - r.came, r.seen, now) != "wait"
            RMCloseWin(h), RS.done++, RS.live.Delete(id), RS.away[id] := {until: A_TickCount + 6000, late: false}
    }
    late := false
    for id in RSKeys(RS.away) {
        w := RS.away[id]
        if A_TickCount >= w.until {
            RS.away.Delete(id)
            continue
        }
        if w.late && IsObject(a := YAGet(id)) && (h := RMWindow(a.v))
            RMCloseWin(h), w.until := A_TickCount + 6000, w.late := false
        late := late || w.late
    }
    while RS.live.Count < 2 && RS.list.Length {
        id := RS.list.RemoveAt(1)
        if !IsObject(a := YAGet(id)) || RMWindow(a.v) {
            RS.done++
            continue
        }
        RS.live[id] := {at: A_TickCount, came: 0, seen: false, h: 0}
        RMLaunch(id)
    }
    if !RS.live.Count && !RS.list.Length && !late {
        IniWrite A_NowUTC, RLTINI, "SignIns", "Last"
        names := ""
        for nm in RS.failed
            names .= (names = "" ? "" : ", ") nm
        return RSStop(RS.done " refreshed." (RS.failed.Length ? " " RS.failed.Length " need signing in again in Account Manager (or didn't start): " names "." : ""), true)
    }
    RSRedraw()
}
RSKeys(m) {
    out := []
    for k in m
        out.Push(k)
    return out
}
RSStop(why, long := false) {
    SetTimer RSStep, 0
    for id, r in RS.live
        if r.h && WinExist("ahk_id " r.h)
            RMCloseWin(r.h), RS.away[id] := {until: A_TickCount + 6000, late: false}
    for id, w in RS.away
        if w.late && IsObject(a := YAGet(id)) && (h := RMWindow(a.v))
            RMCloseWin(h), w.until := A_TickCount + 6000
        else if w.late
            w.until := 0
    RS.list := [], RS.live := Map(), RS.running := false
    if why != ""
        long ? PRTipLong(why) : PRTip(why)
    RSRedraw()
}
RSRedraw() => RLTMenuOpen() && RLTView() = "SETTINGS" ? RLTRenderMenu() : 0

RSRender(g, y) {
    RLHeader(g, "ACCOUNT MANAGER", 22, y, RLTW - 44), y += 24
    on := RMOn(), last := RSLast()
    line := !on ? "Connect Roblox Account Manager first (ACCOUNTS > + ADD > ROBLOX ACCOUNT MANAGER)."
        : RS.running ? "Opening your accounts, 2 at a time: " RS.done " done" (RS.failed.Length ? ", " RS.failed.Length " didn't start" : "") "."
        : "Last refreshed: " (last = "" ? "never" : FormatTime(DateAdd(last, DateDiff(A_Now, A_NowUTC, "Minutes"), "Minutes"), "d MMM") " (" RSDays(last, A_NowUTC) " days ago)") "."
    RLBox(g, 16, y, RLTW - 32, 76)
    RLTextFit(g, "Refresh all sign-ins", 30, y + 4, 300, 30, 15, RL.ink, 0, 11)
    RLTextFit(g, "Opens every account in Account Manager once and closes it again, so its sign-in doesn't expire from not being used.", 30, y + 32, RLTW - 260, 18, 11, RL.sub, 0, 8)
    RLTextFit(g, line, 30, y + 50, RLTW - 260, 18, 11, RSDueLine() != "" && !RS.running ? RL.gold : RL.sub, 0, 8)
    bw := 200, bx := RLTW - 32 - bw
    RLTZones["rs:go"] := [bx, y + 24, bw, 30]
    RLBox(g, bx, y + 24, bw, 30, !on ? "normal" : RLTHz = "rs:go" ? "hover" : RS.running ? "selected" : "normal")
    RLTextFit(g, RS.running ? "STOP  " RS.done + RS.failed.Length " / " RS.n : "REFRESH ALL SIGN-INS", bx + 4, y + 24, bw - 8, 30, 12, on ? RL.ink : RL.sub, 1, 8)
    y += 82, with := RMWith(), has := RM.path != ""
    RLBox(g, 16, y, RLTW - 32, 56)
    RLTextFit(g, "Start with RLTools", 30, y + 4, 300, 26, 15, RL.ink, 0, 11)
    RLTextFit(g, has ? "Account Manager opens by itself a few seconds after RLTools starts (on this PC)." : "Tell RLTools where Account Manager is first (ACCOUNTS > + ADD > ROBLOX ACCOUNT MANAGER).", 30, y + 30, RLTW - 260, 18, 11, RL.sub, 0, 8)
    RLTZones["rs:with"] := [bx, y + 13, bw, 30]
    RLBox(g, bx, y + 13, bw, 30, RLTHz = "rs:with" ? "hover" : with ? "selected" : "normal")
    RLTextFit(g, with ? "ON" : "OFF", bx + 4, y + 13, bw - 8, 30, 12, has ? RL.ink : RL.sub, 1, 8)
    return 24 + 76 + 6 + 56 + 12
}
RSZone(z) {
    if z = "go"
        RMOn() ? RSStart() : YASideTo("ram")
    if z = "with"
        if RM.path != ""
            RMKeep("StartWith", RMWith() ? 0 : 1)
        else YASideTo("ram")
    RSRedraw()
}
