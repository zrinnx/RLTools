#Include %A_LineFile%\..\RamLogic.ahk

global RMIni := STDir "\this-pc\ram.ini"
global RM := {path: RMRead("Path"), key: RMRead("Key"), auto: RMRead("Auto") = 1, same: RMRead("SameTexts", 1) = 1, was: RMWas(), send: [], sending: false, refused: Map(), sure: "", sureAt: 0, follow: RMRead("Follow", 1) = 1
    , list: "", at: 0, busy: false, said: "", bad: false, asked: Map(), wins: Map(), open: Map(), front: 0, seen: "", told: Map()}
RLTRun("Roblox windows", RMWatch, 1000, RMNeeded, true)
RLTRun("Account Manager in OneDrive", RMMark, 30000, () => RM.auto && RMShared())
RMWith() => RMRead("StartWith", 0) = 1
if RMWith() && !(A_Args.Length && A_Args[1] = "--preview")
    SetTimer () => (FileExist(RM.path) ? RMStartIt() : 0), -4000

RMOneDrive() {
    for v in ["OneDrive", "OneDriveConsumer", "OneDriveCommercial"]
        if (p := EnvGet(v)) != "" && DirExist(p)
            return RTrim(p, "\")
    return ""
}
RMShared() => RM.path != "" && (od := RMOneDrive()) != "" && InStr(RM.path, od "\") = 1
RMMarkFile() => RegExReplace(RM.path, "\\[^\\]+$") "\RLTools-open-here.txt"
RMMark() {
    if !RMShared()
        return
    f := RMMarkFile(), mine := RMMarkOf() = A_ComputerName
    try {
        if RMRunning()
            FileOpen(f, "w", "UTF-8").Write(A_ComputerName "|" A_NowUTC)
        else if mine
            FileDelete f
    }
    if RMRunning() && (o := RMOtherPC(true)) != ""
        RMSay("Account Manager is open on " o " too. Close it on one of them: open on both, OneDrive keeps two copies of its accounts.", true)
}
RMMarkOf(fresh := false) {
    try t := StrSplit(Trim(FileRead(RMMarkFile(), "UTF-8"), " `r`n"), "|")
    catch
        return ""
    return t.Length = 2 && t[2] ~= "^\d{14}$" && (!fresh || DateDiff(A_NowUTC, t[2], "Seconds") < 120) ? t[1] : ""
}
RMOtherPC(any := false) => RMShared() && (o := RMMarkOf(true)) != "" && o != A_ComputerName ? o : ""
RMStartOk() {
    if (o := RMOtherPC()) = ""
        return true
    return MsgBox("Account Manager is open on " o " (its folder is in OneDrive). Close it there first: open on both at once, OneDrive keeps two copies of your accounts and one of them gets lost.`n`nStart it here anyway?"
        , "RLTools", "YesNo Icon! Default2 0x40000 Owner" RLTMenu.Hwnd) = "Yes"
}

RMRead(k, def := "") => IniRead(RMIni, "Ram", k, def)
RMKeep(k, v) {
    if !FileExist(RMIni) {
        DirCreate RegExReplace(RMIni, "\\[^\\]+$")
        FileAppend "; This PC's link with Roblox Account Manager. Key is locked by Windows: it only opens for your user on this PC.`n[Ram]`n", RMIni, "UTF-16"
    }
    IniWrite v, RMIni, "Ram", k
}
RMOn() => RM.auto && RM.key != ""
RMWas() {
    m := Map()
    try loop parse IniRead(RMIni, "Texts"), "`n"
        if (p := StrSplit(A_LoopField, "=", , 2)).Length = 2 && (q := StrSplit(p[2], ",")).Length = 2
            m[p[1]] := q
    return m
}
RMWasNow(id, was) {
    if RM.was.Has(id) && RM.was[id][1] == was[1] && RM.was[id][2] == was[2]
        return
    RMKeep("Auto", RM.auto ? 1 : 0), RM.was[id] := was
    IniWrite was[1] "," was[2], RMIni, "Texts", id
}

RMLock(text) {
    b := Buffer(StrPut(text, "UTF-8")), n := StrPut(text, b, "UTF-8") - 1
    return RMCrypt("CryptProtectData", b, n, &size, &p) ? RMHex(p, size) : ""
}
RMUnlock(hex) {
    if !(hex ~= "^([0-9a-f]{2})+$")
        return ""
    b := Buffer(StrLen(hex) // 2)
    loop b.Size
        NumPut("uchar", Integer("0x" SubStr(hex, A_Index * 2 - 1, 2)), b, A_Index - 1)
    if !RMCrypt("CryptUnprotectData", b, b.Size, &size, &p)
        return ""
    text := StrGet(p, size, "UTF-8")
    DllCall("RtlZeroMemory", "ptr", p, "uptr", size), DllCall("LocalFree", "ptr", p)
    return text
}
RMCrypt(fn, b, n, &size, &p) {
    i := Buffer(16, 0), o := Buffer(16, 0), NumPut("uint", n, i), NumPut("ptr", b.Ptr, i, A_PtrSize)
    ok := DllCall("crypt32\" fn, "ptr", i, "ptr", 0, "ptr", 0, "ptr", 0, "ptr", 0, "uint", 1, "ptr", o)
    size := NumGet(o, 0, "uint"), p := NumGet(o, A_PtrSize, "ptr")
    return ok
}
RMHex(p, size) {
    s := ""
    loop size
        s .= Format("{:02x}", NumGet(p, A_Index - 1, "uchar"))
    DllCall("LocalFree", "ptr", p)
    return s
}
RMTypeKey() {
    RLTMenu.Opt("+OwnDialogs")
    r := InputBox("The same Webserver Password you typed in Roblox Account Manager.", "RLTools", "Password* w380 h130")
    if r.Result != "OK"
        return
    if !(r.Value ~= "^[0-9A-Za-z ]{6,}$")
        return RMSay("It has to be 6 or more letters and numbers, like in Account Manager.", true)
    if (k := RMLock(r.Value)) = ""
        return RMSay("Windows couldn't lock it away, so it wasn't kept.", true)
    RMKeep("Key", RM.key := k), RMCheck()
}
RMSetUp() {
    RLTMenu.Opt("+OwnDialogs")
    if !FileExist(RM.path) {
        f := FileSelect(1, , "Where is Roblox Account Manager.exe?", "Roblox Account Manager (*.exe)")
        if f = ""
            return
        RMKeep("Path", RM.path := f)
    }
    if MsgBox("RLTools sets Account Manager up for itself: its web server on, with a password, and only the switches RLTools needs. "
        . (RMRunning() ? "Account Manager closes for a moment and opens again." : "Then it starts Account Manager.") "`n`nGo ahead?", "RLTools", "YesNo Icon? 0x40000 Owner" RLTMenu.Hwnd) != "Yes"
        return
    if pid := RMRunning() {
        RMSay("Closing Account Manager...")
        loop 3
            try WinClose("ahk_pid " pid)
            until !ProcessExist(pid) || ProcessWaitClose(pid, 4) = 0 && !ProcessExist(pid)
        if ProcessExist(pid)
            return RMSay("Account Manager didn't close. Close it yourself, then click SET IT ALL UP FOR ME again.", true)
    }
    f := RegExReplace(RM.path, "\\[^\\]+$") "\RAMSettings.ini"
    try {
        for s in [["Developer", "EnableWebServer", "true"], ["WebServer", "EveryRequestRequiresPassword", "true"], ["WebServer", "AllowGetAccounts", "true"]
                , ["WebServer", "AllowLaunchAccount", "true"], ["WebServer", "AllowAccountEditing", "true"], ["WebServer", "AllowExternalConnections", "false"]]
            IniWrite s[3], f, s[1], s[2]
        if !(IniRead(f, "WebServer", "WebServerPort", "") ~= "^\d{2,5}$")
            IniWrite 7963, f, "WebServer", "WebServerPort"
        pw := IniRead(f, "WebServer", "Password", "")
        if !(pw ~= "^[0-9A-Za-z]{6,}$") {
            pw := ""
            loop 20
                pw .= SubStr("abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789", Random(1, 56), 1)
            IniWrite pw, f, "WebServer", "Password"
        }
    } catch as e
        return RMSay("Account Manager's settings couldn't be written (" e.Message "). Is its folder read-only?", true)
    k := RMLock(pw), pw := ""
    if k = ""
        return RMSay("Windows couldn't lock the password away. Type it with TYPE IT.", true)
    RMKeep("Key", RM.key := k)
    if !RMStartOk()
        return RMSay("Set up. Start Account Manager when it's closed on your other computer.")
    try Run('"' RM.path '"', RegExReplace(RM.path, "\\[^\\]+$"))
    RMSay("Set up. Account Manager is starting: RLTools asks it for your accounts in a few seconds.")
    SetTimer(RLTP(RMCheck), -8000)
}
RMForget() {
    if MsgBox("Disconnect RLTools from Roblox Account Manager? Its copy of the password is deleted. Your accounts stay here.", "RLTools", "YesNo Icon? 0x40000 Owner" RLTMenu.Hwnd) != "Yes"
        return
    RMKeep("Key", RM.key := ""), RMKeep("Auto", 0), RM.auto := false, RM.list := "", RMSay("Disconnected.")
}
RMSay(text, bad := false) {
    RM.said := text, RM.bad := bad, YARefresh()
}

RMExe := "Roblox Account Manager.exe"
RMRunning() {
    static at := 0, pid := 0
    if !at || A_TickCount - at > 1000 {
        at := A_TickCount, pid := ProcessExist(RMExe)
        if pid && (p := RMPathOf(pid)) != "" && p != RM.path
            RMKeep("Path", RM.path := p)
    }
    return pid
}
RMPathOf(pid) {
    try return ProcessGetPath(pid)
    return ""
}
RMStartIt() {
    if RMRunning()
        return
    if !FileExist(RM.path) {
        RLTMenu.Opt("+OwnDialogs")
        f := FileSelect(1, , "Where is Roblox Account Manager.exe?", "Roblox Account Manager (*.exe)")
        if f = ""
            return
        RMKeep("Path", RM.path := f)
    }
    if !RMStartOk()
        return
    try Run('"' RM.path '"', RegExReplace(RM.path, "\\[^\\]+$")), RMSay("Started Account Manager. Give it a moment."), SetTimer(RLTP(RMMark), -5000)
    catch
        RMSay("It couldn't be started.", true)
}
RMSwitches() {
    static was := "", at := 0
    if at && A_TickCount - at < 1000
        return was
    at := A_TickCount, RMRunning(), f := RegExReplace(RM.path, "\\[^\\]+$") "\RAMSettings.ini", was := ""
    if RM.path = "" || !FileExist(f)
        return ""
    was := []
    for s in [["Developer", "EnableWebServer", "Enable Web Server", 1], ["WebServer", "EveryRequestRequiresPassword", "Every Request Requires Password", 1], ["WebServer", "AllowGetAccounts", "Allow GetAccounts Method", 1]
            , ["WebServer", "AllowLaunchAccount", "Allow LaunchAccount Method", 1], ["WebServer", "AllowExternalConnections", "Allow External Connections", 0]]
        was.Push({name: s[3], want: s[4], right: (IniRead(f, s[1], s[2], "false") = "true") = s[4]})
    was.cookie := IniRead(f, "WebServer", "AllowGetCookie", "false") = "true"
    return was
}
RMPort() {
    p := RM.path = "" ? "" : IniRead(RegExReplace(RM.path, "\\[^\\]+$") "\RAMSettings.ini", "WebServer", "WebServerPort", "")
    return p ~= "^\d{2,5}$" ? p : 7963
}
RMMayEdit() => RM.path != "" && IniRead(RegExReplace(RM.path, "\\[^\\]+$") "\RAMSettings.ini", "WebServer", "AllowAccountEditing", "false") = "true"
global RMPlace := 3016661674

RMAsk(method, params, done, body := "") {
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.Open(body = "" ? "GET" : "POST", "http://localhost:" RMPort() "/" method "?" (params = "" ? "" : params "&") "Password=" StrReplace(RMUnlock(RM.key), " ", "%20"), true)
        req.SetProxy(1), req.Option[6] := false, req.SetTimeouts(3000, 3000, 5000, 40000)
        if body = ""
            req.Send()
        else {
            n := StrPut(body, "UTF-8") - 1, b := Buffer(n + 1), StrPut(body, b, "UTF-8")
            arr := ComObjArray(0x11, n), DllCall("RtlMoveMemory", "ptr", NumGet(ComObjValue(arr), 8 + A_PtrSize, "ptr"), "ptr", b, "uptr", n), req.Send(arr)
        }
    } catch
        return done.Call(0, "")
    since := A_TickCount
    Poll() {
        ready := false, status := 0, text := ""
        try ready := req.WaitForResponse(0)
        catch
            return (SetTimer(, 0), req := "", done.Call(0, ""))
        if !ready && A_TickCount - since < 45000
            return
        SetTimer , 0
        try if ready
            status := req.Status, text := req.ResponseText
        req := "", done.Call(status, text)
    }
    SetTimer Poll, 50
}
RMStarted(status, text) => status = 200 || status = 400 && (Trim(text, " `r`n") = "" || text ~= "i)^(Launched|Joining) ")
RMWhy(status, text) {
    if !status
        return RMRunning() ? "Account Manager doesn't answer. Is Enable Web Server on, and did you restart it after?" : "Account Manager isn't running."
    if InStr(text, "Invalid Password")
        return "The password isn't the same as in Account Manager, or it's shorter than 6."
    if InStr(text, "not allowed")
        return "Account Manager doesn't allow that yet. Look at the switches."
    if InStr(text, "Failed to find ROBLOX")
        return "Account Manager can't find Roblox on this PC."
    if InStr(text, "Invalid Account") || InStr(text, "Session Expired") || InStr(text, "Authentication Ticket")
        return "Account Manager can't use that account: log it in again there."
    return "Account Manager said no (" status ")."
}
RMCheck(done := "") {
    if RM.busy || RM.key = ""
        return
    RM.busy := true, RM.at := A_TickCount
    Got(status, text) {
        RM.busy := false, list := status = 200 ? RMAccounts(text) : "", text := status = 200 ? "" : text
        if !IsObject(list)
            return RMSay(RMWhy(status, text), true)
        RM.list := list
        if RM.auto
            RMBringIn()
        else {
            m := RMMerge(YAAll(), list)
            RMSay("Connected. " YAMany(list.Length, "account", "accounts") " there, " m.news.Length " of them not here yet.")
        }
        RSConnected()
        if IsObject(done)
            done.Call()
    }
    RMAsk("GetAccountsJson", "", Got)
}
RMKeepFresh() {
    if RMOn() && !RM.busy && A_TickCount - RM.at > 20000 && RMRunning()
        RMCheck()
}
RMBringIn() {
    if !IsObject(RM.list)
        return
    m := RMMerge(YAAll(), RM.list), n := 0
    try {
        for v in m.news
            id := STNewId(), YAList.Push({id: id, v: STChange("accounts", id, YAPutIn.Bind(v, true))}), n++
        for c in m.changes
            if IsObject(a := YAGet(c.id))
                a.v := STChange("accounts", c.id, RMPut.Bind(c.set))
        if RM.same
            RMSameTexts()
    } catch as e
        return RMSay("Not everything was saved. " e.Message, true)
    if !RM.auto
        RMKeep("Auto", 1), RM.auto := true
    RMSay("Connected. " YAMany(RM.list.Length, "account", "accounts") " in Account Manager" (n ? ", " n " new here." : "."))
}
RMPut(more, v) {
    for k, x in more
        YASet(v, k, x)
    return ""
}
RMFoldersBack() {
    for a in YAAll()
        if YAV(a.v, "Account|Ram") = "1" && !(YAV(a.v, "Account|Folder") == YAV(a.v, "Account|RamGroup"))
            YAChange(a.id, (v) => YASet(v, "Account|Folder", YAV(v, "Account|RamGroup")))
}

RMLaunch(id, user := "") {
    if !IsObject(a := YAGet(id))
        return
    if h := RMWindow(a.v)
        return (WinGetMinMax(h) = -1 ? WinRestore(h) : 0, WinActivate(h))
    if !RMOn() || YAV(a.v, "Account|Ram") != "1" {
        if RMOn()
            PRTip(YAName(a.v) " isn't in Roblox Account Manager. Add it there first.")
        return YASideTo("ram")
    }
    if !RMRunning() {
        if MsgBox("Roblox Account Manager isn't running. Start it? Then click LAUNCH again.", "RLTools", "YesNo Icon? 0x40000 Owner" RLTMenu.Hwnd) = "Yes"
            RMStartIt()
        return
    }
    if RMAsked(id)
        return
    RM.asked[id] := A_TickCount
    Got(status, text) {
        if !RMStarted(status, text) {
            RM.asked.Has(id) && RM.asked.Delete(id)
            why := user != "" && InStr(text, "Failed to get UserId") ? "Account Manager couldn't find " user " on Roblox." : RMWhy(status, text)
            return (RMSay(why, true), PRTip(why))
        }
        if user != ""
            JNUsed(user)
        try YAChange(id, (v) => YASet(v, "Account|Played", A_NowUTC))
        PRTip("Account Manager is launching " YAName(a.v) (user = "" ? "" : " to join " user) ".")
    }
    name := YAV(a.v, "Account|Name")
    RMAsk(user = "" ? "LaunchAccount" : "FollowUser", "Account=" (name ~= "^\w+$" ? name : YAV(a.v, "Account|Rid")) (user = "" ? "&PlaceId=" RMPlace : "&Username=" user), Got), YARefresh()
    SetTimer YARefresh, -20500
}
RMAsked(id) => RM.asked.Has(id) && A_TickCount - RM.asked[id] < 20000
RMSure(id) => RM.sure = id && A_TickCount - RM.sureAt < 4000
RMStop(id) {
    if !IsObject(a := YAGet(id)) || !(h := RMWindow(a.v))
        return YARefresh()
    if !RMSure(id) {
        RM.sure := id, RM.sureAt := A_TickCount, YARefresh()
        return SetTimer(YARefresh, -4100)
    }
    RM.sure := ""
    RMCloseWin(h), SetTimer(RMLeftovers, -7000)
}
RMLeftovers() {
    DetectHiddenWindows false
    for id, at in RM.asked
        if A_TickCount - at < 90000
            return
    shown := Map()
    for h in WinGetList("ahk_exe RobloxPlayerBeta.exe")
        try shown[WinGetPID(h)] := 1
    for p in ComObjGet("winmgmts:").ExecQuery("SELECT ProcessId FROM Win32_Process WHERE Name = 'RobloxPlayerBeta.exe'")
        if !shown.Has(pid := p.ProcessId) && (t := RMBegan(pid)) != "" && DateDiff(A_NowUTC, t, "Seconds") > 120
            try ProcessClose pid
}
RMCloseWin(h) {
    try pid := WinGetPID(h)
    catch
        return YARefresh()
    n := 0
    Again() {
        if !ProcessExist(pid) || !(RMPathOf(pid) ~= "i)\\RobloxPlayerBeta\.exe$") && !WinExist("ahk_id " h) || ++n > 10
            return (SetTimer(Again, 0), YARefresh())
        if n = 1 && WinExist("ahk_id " h)
            try WinClose "ahk_id " h
        if n = 10 && RMPathOf(pid) ~= "i)\\RobloxPlayerBeta\.exe$"
            try ProcessClose pid
    }
    try WinClose "ahk_id " h
    SetTimer Again, 500
}

RMChanged(id) {
    if RM.same && RMOn() && !RM.refused.Has(id) && IsObject(a := YAGet(id)) && YAV(a.v, "Account|Ram") = "1" && RM.was.Has(id)
        && (d := RMJoinDesc(RMOwnText(YAV(a.v, "Account|Notes")), YAV(a.v, "Account|Flags")), !(RM.was[id][1] == RMSum(YAAlias(a.v)) && RM.was[id][2] == RMSum(d)))
            SetTimer(RMSoon, -3000), RMTellEdit(id, RMSum(YAAlias(a.v)) "," RMSum(d))
}
RMTellEdit(id, now) {
    if RMMayEdit() || RM.told.Has(id) && RM.told[id] = now
        return
    RM.told[id] := now, PRTip("Saved here. Account Manager only takes it with Allow Account Modification Methods ON (its settings, Developer).")
}
RMSoon() {
    if RM.busy || RM.sending
        SetTimer RMSoon, -2000
    else if RMRunning() && RMMayEdit()
        RMCheck()
}
RMSameTexts() {
    byRid := Map(), may := RMMayEdit()
    for a in YAAll()
        if YAV(a.v, "Account|Rid") != ""
            byRid[YAV(a.v, "Account|Rid")] := a
    if RM.sending
        return
    RM.send := []
    for r in RM.list {
        if !byRid.Has(r.rid)
            continue
        a := byRid[r.rid], t := RMTexts(a.v, r, RM.was.Has(a.id) ? RM.was[a.id] : ["", ""])
        if t.set.Count
            a.v := STChange("accounts", a.id, RMPut.Bind(t.set))
        RMWasNow(a.id, t.was)
        if may && !(RM.refused.Has(a.id) && A_TickCount - RM.refused[a.id] < 600000)
            for m, text in t.send
                if RMFits(text)
                    RM.send.Push({id: a.id, name: r.name, method: m, text: text})
    }
    RMSendNext()
}
RMSendNext() {
    if RM.sending || !RM.send.Length
        return
    s := RM.send.RemoveAt(1), RM.sending := true
    Got(status, text) {
        RM.sending := false
        if status = 200 {
            was := RM.was[s.id].Clone(), was[s.method = "SetAlias" ? 1 : 2] := RMSum(s.text), RMWasNow(s.id, was)
            RM.refused.Has(s.id) && RM.refused.Delete(s.id)
        } else if !status
            RM.send := []
        else
            RM.refused[s.id] := A_TickCount, RMSay(s.name ": its alias or description didn't go to Account Manager. " RMWhy(status, text), true)
        RMSendNext()
    }
    RMAsk(s.method, "Account=" s.name, Got, s.text = "" ? " " : StrReplace(s.text, "`n", "`r`n"))
}

RMNeeded() => RM.auto && WinExist("ahk_exe RobloxPlayerBeta.exe")
RMWindow(v) => (rid := YAV(v, "Account|Rid")) != "" && RM.open.Has(rid) && WinExist("ahk_id " RM.open[rid]) ? RM.open[rid] : 0
RMOpenCount() => RM.open.Count
RMSeen(v) => RM.seen != "" && YAV(v, "Account|Rid") = RM.seen && RMWindow(v) != 0
RMWatch() {
    seen := Map(), open := Map(), lone := [], top := 0
    for h in WinGetList("ahk_exe RobloxPlayerBeta.exe")
        try {
            pid := WinGetPID(h), seen[pid] := 1
            if !top && WinGetMinMax(h) != -1
                top := pid
            if !RM.wins.Has(pid)
                RM.wins[pid] := {h: h, start: RMBegan(pid), file: "", at: 0, rid: "", since: A_TickCount}
            w := RM.wins[pid], w.h := h
            if w.file = "" && w.start != "" && DateDiff(A_NowUTC, w.start, "Seconds") > 3 && A_TickCount - w.since < 30000
                lone.Push(pid)
        }
    for pid in [RM.wins*]
        if !seen.Has(pid)
            RM.wins.Delete(pid)
    if lone.Length
        RMFindLogs()
    for pid, w in RM.wins {
        if w.file != ""
            RMReadOn(w)
        if w.HasOwnProp("newJob") && w.newJob && WinActive("ahk_id " w.h)
            w.newJob := false, MHServerNote(w.h, w.job)
        if w.rid != ""
            open[w.rid] := w.h
    }
    same := open.Count = RM.open.Count
    for rid, h in open
        same := same && RM.open.Has(rid) && RM.open[rid] = h
    now := top && RM.wins.Has(top) ? RM.wins[top].rid : "", same := same && now = RM.seen, RM.seen := now
    gone := IsObject(cur := YACur()) && (crid := YAV(cur.v, "Account|Rid")) != "" && RM.open.Has(crid) && !open.Has(crid)
    RM.open := open
    if gone
        YAPickOn(YACurId), RM.front := ""
    if !same
        YARefresh()
    RMFollow()
}
RMFollow() {
    if AA.busy
        return
    if !RM.follow || !(h := WinActive("ahk_exe RobloxPlayerBeta.exe"))
        return
    for a in YAAll()
        if RMWindow(a.v) = h {
            if RM.front != h "|" a.id && a.id != YACurId
                YAPickOn(a.id)
            RM.front := h "|" a.id
            return
        }
}
RMElse(id) {
    p := StrSplit(RM.front, "|")
    return p.Length = 2 && p[2] != id && IsObject(a := YAGet(p[2])) && RMWindow(a.v) = p[1] ? a : ""
}
RMBegan(pid) {
    if !(p := DllCall("OpenProcess", "uint", 0x1000, "int", 0, "uint", pid, "ptr"))
        return ""
    t := Buffer(32, 0), ok := DllCall("GetProcessTimes", "ptr", p, "ptr", t, "ptr", t.Ptr + 8, "ptr", t.Ptr + 16, "ptr", t.Ptr + 24), DllCall("CloseHandle", "ptr", p)
    return ok ? DateAdd(16010101, NumGet(t, 0, "int64") // 10000000, "Seconds") : ""
}
RMFindLogs() {
    procs := [], logs := [], first := A_NowUTC
    for pid, w in RM.wins
        if w.start != "" {
            procs.Push({pid: pid, start: w.start})
            if DateDiff(w.start, first, "Seconds") < 0
                first := w.start
        }
    tids := RMThreads(), left := []
    loop files EnvGet("LOCALAPPDATA") "\Roblox\logs\*_Player_*_last.log"
        if (at := RMLogTime(A_LoopFileName)) != "" && DateDiff(at, first, "Seconds") > -5 {
            tid := 0
            try f := FileOpen(A_LoopFileFullPath, "r", "CP1252"), tid := RMLogTid(f.Read(4000)), f.Close()
            if tid && tids.Has(tid) && RM.wins.Has(p := tids[tid]) {
                if RM.wins[p].file = ""
                    RM.wins[p].file := A_LoopFileFullPath
            } else if !tid || !tids.Has(tid)
                logs.Push({file: A_LoopFileFullPath, at: at})
        }
    for x in procs
        if RM.wins[x.pid].file = ""
            left.Push(x)
    for pid, f in RMPair(left, logs)
        if RM.wins[pid].file = ""
            RM.wins[pid].file := f
}
RMThreads() {
    out := Map()
    if (s := DllCall("CreateToolhelp32Snapshot", "uint", 4, "uint", 0, "ptr")) = -1
        return out
    e := Buffer(28, 0), NumPut("uint", 28, e)
    ok := DllCall("Thread32First", "ptr", s, "ptr", e)
    while ok
        out[NumGet(e, 8, "uint")] := NumGet(e, 12, "uint"), ok := DllCall("Thread32Next", "ptr", s, "ptr", e)
    DllCall("CloseHandle", "ptr", s)
    return out
}
RMReadOn(w) {
    static most := 2097152, b := Buffer(most)
    try {
        f := FileOpen(w.file, "r", "CP1252"), from := Max(0, w.at - 1000)
        if f.Length <= w.at
            return f.Close()
        f.Pos := from, n := f.RawRead(b, Min(most, f.Length - from)), f.Close(), w.at := from + n
        if (rid := RMUserOf(t := StrGet(b, n, "CP1252"))) != ""
            w.rid := rid
        if MHEnabled && (j := RMJobOf(t)) != "" && (!w.HasOwnProp("job") || j != w.job) {
            w.newJob := true, w.job := j
        }
    }
}
