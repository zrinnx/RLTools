#Include %A_LineFile%\..\BankLogic.ahk
#Include %A_LineFile%\..\BankDraw.ahk
#Include %A_LineFile%\..\BankFiles.ahk

global ABTab := "GAIA", ABSide := "", ABAccId := "", ABOpenRows := Map(), ABSideTop := 0, ABSaid := ""
global ABPlan := "", ABItemsTab := "SCROLLS", ABItemsFor := "", ABLogs := ""
global ABPk := {title: "", item: "", add: true, khei: false, top: 0, zones: Map(), hz: "", list: [], fresh: "", pick: "", least: 1}, ABPkW := 320, ABPkH := 300
global ABPkWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale", "Artifact Bank account")
ABPkWin.BackColor := "2A1F14", ABPkWin.MarginX := 0, ABPkWin.MarginY := 0
ABPkWin.SetFont("s11 bold c2A1F14", RLFont.name != "" ? RLFont.name : "Segoe UI")
global ABPkEdit := ABPkWin.AddEdit("x10 y48 w" ABPkW - 20 " r1 -E0x200 Background" Format("{:06X}", RL.fill & 0xFFFFFF))
global ABPkPic := ABPkWin.AddPicture("x0 y0 w" ABPkW " h" 78 + ABPkH " +0xE +0x04000000")
DllCall("SetWindowPos", "ptr", ABPkPic.Hwnd, "ptr", 1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
ABPkEdit.OnEvent("Change", (*) => (ABPk.top := 0, ABPkRender())), ANField(ABPkEdit, ABPkRender)
ABPkWin.OnEvent("Escape", (*) => ABPkWin.Hide())
ABPkOk := ABPkWin.AddButton("Default x0 y0 w0 h0")
ABPkOk.OnEvent("Click", (*) => ABPkEnter())
OnMessage(0x201, RLTP(PSMsg(ABPkDown)))
OnMessage(0x200, RLTP(PSMsg(ABPkMove)))
OnMessage(0x20A, RLTP(PSMsg(ABPkWheel)))
if A_Args.Length = 0 && DirExist(ABDir)
    SetTimer ABMoveIn, -1500

ABAccs(khei := "") {
    out := []
    for a in YAAll()
        if (khei = "" || YAKhei(a.v) = khei) && ABInBank(a.v)
            out.Push(ABAcc(a.id, a.v))
    return out
}
ABHas(item) => ABCount(ABAccs(item = "Valu" ? true : item = ABSilver ? false : ""), item = "Valu" ? ABSilver : item)
ABOne(id) => IsObject(a := YAGet(id)) ? ABAcc(a.id, a.v) : ""
ABDo(why, moves, op := "", force := false) {
    global ABLogs := ""
    accs := [], by := Map()
    for m in moves {
        if by.Has(m.id)
            by[m.id].Push(m)
        else {
            by[m.id] := [m]
            if IsObject(acc := ABOne(m.id))
                accs.Push(acc)
        }
    }
    if !moves.Length
        return false
    if !force && (no := ABCan(accs, moves)) != "" {
        PRTip(no)
        return false
    }
    try
        fresh := STHistory(op = "" ? STNewId() : op, ABLine(why, moves))
    catch as e {
        PRTip("That wasn't saved. " e.Message)
        return false
    }
    if !fresh {
        PRTip("That was counted already.")
        return false
    }
    YAEach(by, (id) => YAChange(id, (v) => ABPut(v, by[id])))
    ABRefresh()
    return true
}
ABPut(v, moves) {
    for m in moves
        n := YAN(v, "Items|" m.item) + m.n, YASet(v, "Items|" m.item, n > 0 ? n : "")
    if !YAHasFlag(v, "BANK")
        YAFlagFlip(v, "BANK")
}
ABSet(id, item, n) {
    acc := ABOne(id), d := n - ABHas1(acc, item)
    return d ? ABDo(ABSaid1(item, 2, acc.khei) " on " acc.name " set to " ABNum(n), [{id: id, item: item, n: d}]) : false
}
ABRefresh() {
    if DllCall("IsWindowVisible", "ptr", ECWin.Hwnd)
        ECRender()
    if RLTMenuOpen()
        RLTRenderMenu()
}
ABNamed(text, khei) {
    if !(nm := YANames(text)).Length
        return ""
    if IsObject(a := YAFind(YAAll(), nm[1])) {
        if !YAHasFlag(a.v, "BANK")
            YAChange(a.id, (v) => YAFlagFlip(v, "BANK"))
        return a.id
    }
    v := YANew(nm[1]), v["Account|Flags"] := "BANK", id := STNewId()
    if khei
        v["Account|World"] := "khei"
    try YAList.Push({id: id, v: STChange("accounts", id, YAPutIn.Bind(v, true))})
    catch as e {
        PRTip("That wasn't saved. " e.Message)
        return ""
    }
    return id
}
ABHistory() {
    global ABLogs
    if IsObject(ABLogs)
        return ABLogs
    all := "", undone := Map(), out := []
    loop files STDir "\history\*.txt"
        for line in StrSplit(FileRead(A_LoopFileFullPath, "UTF-8"), "`n", "`r")
            if (p := StrSplit(line, "`t")).Length = 3 {
                all .= p[2] Format("{:07}", A_Index) "`t" p[1] "`t" p[3] "`n"
                if SubStr(p[1], 1, 5) = "undo-"
                    undone[SubStr(p[1], 6)] := 1
            }
    for line in StrSplit(Sort(all, "R"), "`n")
        if (p := StrSplit(line, "`t")).Length = 3 && IsObject(x := ABUnline(STUnesc(p[3]))) && out.Length < 200
            out.Push({op: p[2], at: SubStr(p[1], 1, 14), why: x.why, moves: x.moves, undone: undone.Has(p[2])})
    return ABLogs := out
}
ABUndo(op) {
    for x in ABHistory()
        if x.op = op && !x.undone
            return ABDo("undo: " x.why, ABOpposite(x.moves), "undo-" op) ? PRTip("Undone.") : 0
}

ABOpen() {
    global RLTTab := "BANK", RLTSearch := "", ABTab := "GAIA", ABSide := ""
    MNSearchShut(), IniWrite(RLTTab, RLTINI, "RLTools", "Tab")
    if RLTMenuOpen()
        RLTRenderMenu()
    else
        RLTToggleMenu()
}
ABSideTo(what, id := "") {
    global ABSide := what, ABSideTop := 0, ABLogs := "", ABAccId := id = "" ? ABAccId : id
    ABRefresh()
}
ABZone(z) {
    global ABTab, ABItemsTab, ABItemsFor, ABSaid := "", ABSide
    WinGetPos &wx, &wy, , , RLTMenu
    r := RLTZones.Has("ab:" z) ? RLTZones["ab:" z] : [0, 0, 0, 0], sx := wx + r[1], sy := wy + r[2] + r[4]
    p := StrSplit(z, ":", , 2), v := p.Length > 1 ? p[2] : "", khei := ABTab = "KHEI"
    switch p[1] {
        case "t":
            ABTab := v, RLTScroll["BANK"] := RLTScrollGoal["BANK"] := 0
            return ABSideTo(ABSide = "acc" || ABSide = "log" ? ABSide : "")
        case "f": ABOpenRows.Has(v) ? ABOpenRows.Delete(v) : ABOpenRows[v] := 1
        case "o": return ABSideTo("acc", StrSplit(v, "|")[1])
        case "back": return ABSideTo("")
        case "log": return ABSideTo(ABSide = "log" ? "" : "log")
        case "more": return RLTDropdown(["EXPORT THE BANK...", "IMPORT A BANK..."], sx, sy, 190, (t) => InStr(t, "EXPORT") ? ABExport() : SHImportPick())
        case "add": return RLTAsk("The banking account's Roblox name", "", (t) => (id := ABNamed(t, khei)) = "" ? 0 : ABSideTo("acc", id), sx - 120, sy, 230)
        case "ap": return ABPlus(v, sx, sy)
        case "am": return ABMinus(v, sx, sy)
        case "other":
            ABItemsFor := ""
            return ABSideTo("items")
        case "items":
            ABItemsFor := ABAccId
            return ABSideTo("items")
        case "it": ABItemsTab := v
        case "i": return ABItem(v, sx, sy)
        case "itype": return RLTAsk("Which item?", "", (t) => (it := ABClean(t)) = "" ? 0 : ABItem(it, sx, sy), sx, sy, 220)
        case "undo": return ABUndo(v)
        case "pok": return ABPlanGo()
        case "pone": return ABPlanOne(sx, sy)
        case "pnew": return RLTAsk("The new banking account's Roblox name", "", ABPlanNew, sx - 60, sy, 240)
        case "info": return RLTAsk("Anything you want to see beside its name", ABOne(ABAccId).info, (t) => (YAChange(ABAccId, (o) => YASet(o, "Bank|Info", YALine(t))), ABRefresh()), sx, sy - r[4], r[3])
        case "world":
            YAChange(ABAccId, (o) => YASet(o, "Account|World", v))
            if ABTab != "TOTAL"
                ABTab := StrUpper(v)
        case "n":
            q := StrSplit(v, "|", , 2), acc := ABOne(q[1])
            return RLTAsk(ABSaid1(q[2], 2, acc.khei) " on " acc.name, ABHas1(acc, q[2]), (t) => (k := ABNumber(t)) = "" ? 0 : ABSet(q[1], q[2], k), sx, sy - r[4], 150)
        case "up", "dn":
            q := StrSplit(v, "|", , 2), acc := ABOne(q[1]), up := p[1] = "up", why := (up ? "put on " : "taken off ") acc.name
            if q[2] = ABSilver
                return RLTAsk(up ? "How much goes on it?" : "How much do you take?", "", (t) => (k := ABNumber(t)) = "" || !k ? 0 : ABDo(why, [{id: q[1], item: ABSilver, n: up ? k : -k}]), sx - 100, sy, 180)
            return ABDo(why, [{id: q[1], item: q[2], n: up ? 1 : -1}])
        case "art":
            acc := ABOne(ABAccId)
            if !ABRoom(acc, "Rift Gem")
                return PRTip(acc.name " is full: " ABMax " artifacts.")
            return RLTDropdown(acc.khei ? ABKheiArts.Clone() : ABArts.Clone(), sx - 148, sy, 230, (t) => ABDo("put on " acc.name, [{id: acc.id, item: t, n: 1}]))
        case "open": return YAOpen(ABAccId)
        case "gone": return ABOut(ABAccId)
    }
    ABRefresh()
}
ABOut(id) {
    acc := ABOne(id), says := ABSays(acc), moves := []
    if says != "" && MsgBox("Take " acc.name " out of your bank? It has " says ": that comes off your counts too.`n`nThe account itself stays on ACCOUNTS, and HISTORY can undo it.", "Bank", "YesNo Icon! 0x40000 Owner" RLTMenu.Hwnd) != "Yes"
        return
    for item, n in acc.items
        moves.Push({id: acc.id, item: item, n: -n})
    if moves.Length && !ABDo(acc.name " out of the bank", moves)
        return
    YAChange(acc.id, (o) => YAHasFlag(o, "BANK") ? YAFlagFlip(o, "BANK") : 0)
    ABSideTo("")
}
ABPlus(item, sx, sy) {
    if item = ABSilver
        return RLTAsk("How much " ABSaid1(item, 2, ABTab = "KHEI") " are you putting away?", "", (t) => ABPlanFor(true, ABNumber(t)), sx - 180, sy, 220)
    ABPick("Which account is it banked on?", item, true, (to) => ABHowMany(item, to, true, sx, sy), sx - ABPkW + 24, sy)
}
ABMinus(item, sx, sy) {
    if !ABCount(ABAccs(ABTab = "KHEI"), item)
        return
    if item = ABSilver
        return RLTAsk("How much " ABSaid1(item, 2, ABTab = "KHEI") " are you taking?", "", (t) => ABPlanFor(false, ABNumber(t)), sx - 100, sy, 200)
    ABPick("Which account was it taken from?", item, false, (to) => ABHowMany(item, to, false, sx, sy), sx - ABPkW + 118, sy)
}
ABHowMany(item, id, add, sx, sy) {
    acc := ABOne(id), most := add ? ABRoom(acc, item) : ABHas1(acc, item)
    Go(n) {
        if n && ABDo((add ? "put on " : "taken off ") acc.name, [{id: id, item: item, n: add ? n : -n}])
            PRTip((n > 1 ? ABNum(n) " " : "") ABSaid1(item, n) (add ? " banked on " : " taken off ") acc.name ".")
    }
    if !most
        return PRTip(acc.name " has no room for it.")
    if most = 1 || ABKind(item) = "art"
        return Go(1)
    RLTAsk("How many?", 1, (t) => (n := ABNumber(t)) = "" ? 0 : Go(Min(n, most)), sx - 100, sy, 150)
}
ABItem(item, sx, sy) {
    if ABItemsFor = ""
        return ABPick("Which account is it on?", item, true, (to) => (ABSideTo(""), ABHowMany(item, to, true, sx, sy)), sx, sy)
    id := ABItemsFor, ABSideTo("acc", id), ABHowMany(item, id, true, sx, sy)
}
ABPlanFor(into, n, kh := "") {
    global ABPlan
    if n = "" || !n
        return
    kh := kh = "" ? ABTab = "KHEI" : kh, accs := ABAccs(kh), ABPlan := {into: into, n: n, khei: kh, left: 0, rows: []}
    if into
        ABPlan.rows := ABPlanIn(accs, n)
    else
        out := ABPlanOut(accs, n), ABPlan.rows := out.rows, ABPlan.left := out.left
    ABSideTo("plan")
}
ABPlanNew(name) {
    if ABNamed(name, ABPlan.khei) != ""
        ABPlanFor(ABPlan.into, ABPlan.n, ABPlan.khei)
}
ABPlanGo() {
    moves := [], sum := 0, pl := ABPlan, money := ABSaid1(ABSilver, 2, pl.khei)
    for r in pl.rows
        if r.id != ""
            moves.Push({id: r.id, item: ABSilver, n: r.add}), sum += Abs(r.add)
    if !moves.Length || !ABDo(ABNum(sum) " " money (pl.into ? " put away" : " taken"), moves)
        return
    PRTip(ABNum(sum) " " money (pl.into ? " put away." : " taken."))
    if pl.into && sum < pl.n
        ABPlanFor(true, pl.n - sum, pl.khei)
    else
        ABSideTo("")
}
ABPlanOne(sx, sy) {
    pl := ABPlan
    if pl.n > ABMostSilver
        return
    All(id) {
        if ABDo(ABNum(pl.n) (pl.into ? " put on " : " taken off ") ABOne(id).name, [{id: id, item: ABSilver, n: pl.into ? pl.n : -pl.n}])
            ABSideTo("")
    }
    ABPick(pl.into ? "Which account gets all of it?" : "Which account is it taken from?", ABSilver, pl.into, All, sx, sy - 400, pl.n)
}

ABPick(title, item, add, pick, x, y, least := 1, khei := "tab") {
    ABPk.title := title, ABPk.item := item, ABPk.add := add, ABPk.pick := pick, ABPk.least := least, ABPk.khei := khei = "tab" ? ABTab = "KHEI" : khei, ABPk.top := 0, ABPk.hz := ""
    ABPkEdit.Value := "", ABPkRender(), PSReal(&x, &y), PSKeepOn(&x, &y, ABPkW, 78 + ABPkH)
    ABPkWin.Show("x" x " y" y " w" ABPkW " h" 78 + ABPkH)
    PSRgn(ABPkWin.Hwnd, RLRgn(0, 0, ABPkW, 78 + ABPkH))
    RLTFront(ABPkWin, true), ABPkEdit.Focus(), ABPkRender()
    SetTimer RLTP(ABPkWatch), 120
}
ABPkWatch() {
    if !DllCall("IsWindowVisible", "ptr", ABPkWin.Hwnd)
        return SetTimer(RLTP(ABPkWatch), 0)
    if !WinActive("ahk_id " ABPkWin.Hwnd)
        ABPkWin.Hide()
}
ABPkRender(*) {
    text := Trim(ABPkEdit.Value), ABPk.zones := Map(), accs := ABAccs(ABPk.khei), list := []
    for acc in ABPk.add ? ABFree(accs, ABPk.item) : ABHolders(accs, ABPk.item)
        if (ABPk.add ? ABRoom(acc, ABPk.item) : ABHas1(acc, ABPk.item)) >= ABPk.least
            list.Push(acc)
    ABPk.list := ABMatch(list, text), nm := YANames(text)
    ABPk.fresh := ABPk.add && nm.Length && (!IsObject(a := YAFind(YAAll(), nm[1])) || !ABInBank(a.v)) ? nm[1] : ""
    bmp := RLTCanvas(ABPkW, 78 + ABPkH, &g, , ABPkPic)
    RLFrame(g, 0, 0, ABPkW, 78 + ABPkH, false)
    for i, s in [ABPk.title, ABPk.item = ABSilver ? ABNum(ABPk.least) " " ABSaid1(ABSilver, 2, ABPk.khei) : ABPk.item]
        RLTextFit(g, s, 14, 6 + (i - 1) * 18, ABPkW - 28, 20, 12, i = 1 ? 0xFFDDB98A : RL.gold, 0)
    RLChamfer(g, 9, 47, ABPkW - 18, ABPkEditH() + 2, 1, RL.fill), ANFieldDraw(g, ABPkPic, ABPkEdit, 15)
    DllCall("gdiplus\GdipTranslateWorldTransform", "ptr", g, "float", 0, "float", 78, "int", 0)
    y := 4, rows := (ABPkH - 40) // 30
    if ABPk.fresh != ""
        ABPkRow(g, "new", "+ ADD ACCOUNT: " ABPk.fresh, "", y), y += 32, rows -= 1
    ABPk.top := Max(0, Min(ABPk.top, ABPk.list.Length - rows))
    loop Min(rows, ABPk.list.Length) {
        n := ABPk.top + A_Index, acc := ABPk.list[n], k := ABKind(ABPk.item)
        says := k ~= "art|special" && ABPk.add ? ABUsed(acc) " / " ABMax : k = "pd" ? "" : ABNum(ABHas1(acc, ABPk.item)) (k = "money" ? "" : "x")
        ABPkRow(g, "acc:" n, acc.name (acc.info = "" ? "" : "  (" acc.info ")"), says, y, ABPkRam(acc.id) ? "go:" n : ""), y += 30
    }
    note := ABPk.add ? "Who has room, the best one first. A new name adds it." : "Who has it."
    if !ABPk.list.Length && ABPk.fresh = ""
        note := text != "" ? (ABPk.add ? text " has no room for it." : "No account like that has it.") : ABPk.add ? "No account with room: type a name to add one." : "No account has that much."
    RLTextFit(g, (ABPk.list.Length > rows ? "The wheel scrolls. " : "") note, 10, ABPkH - 28, ABPkW - 20, 22, 10, 0xFFC9B79C, 0)
    RLTShow(bmp, g, ABPkPic)
}
ABPkRam(id) => RMOn() && IsObject(a := YAGet(id)) && YAV(a.v, "Account|Ram") = "1"
ABPkEditH() => PSCtlH(ABPkPic, ABPkEdit)
ABPkRow(g, z, text, right, y, go := "") {
    w := ABPkW - 20 - (go = "" ? 0 : 62), ABPk.zones[z] := [10, y, w, 27]
    RLBox(g, 10, y, w, 27, ABPk.hz = z ? "hover" : z = "new" ? "selected" : "normal")
    RLTextFit(g, text, 18, y, w - 66, 27, 12, RL.ink, 0, 9), RLText(g, right, w - 46, y, 48, 27, 11, RL.sub, 2)
    if go = ""
        return
    ABPk.zones[go] := [w + 14, y, 58, 27], RLBox(g, w + 14, y, 58, 27, ABPk.hz = go ? "hover" : "normal")
    RLTextFit(g, RMWindow(YAGet(ABPk.list[Integer(SubStr(go, 4))].id).v) ? "SHOW" : "LAUNCH", w + 16, y, 54, 27, 10, RL.ink, 1, 8)
}
ABPkEnter() {
    if ABPk.list.Length = 1 || ABPk.list.Length && ABPk.list[1].name = Trim(ABPkEdit.Value)
        ABPkDo("acc:1")
    else if ABPk.fresh != ""
        ABPkDo("new")
}
ABPkDo(z) {
    ABPkWin.Hide(), p := StrSplit(z, ":")
    if p[1] = "go" {
        RMLaunch(ABPk.list[Integer(p[2])].id)
        return PRTip("Do it in the game first. Then click " (ABPk.add ? "+" : "−") " again and pick the account.")
    }
    if (id := z = "new" ? ABNamed(ABPk.fresh, ABPk.khei) : ABPk.list[Integer(p[2])].id) != ""
        ABPk.pick.Call(id)
}
ABPkAt(lParam) {
    x := lParam << 48 >> 48, y := (lParam << 32 >> 48) - 78
    for k, r in ABPk.zones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4]
            return k
    return ""
}
ABPkDown(wParam, lParam, msg, hwnd) {
    if hwnd != ABPkPic.Hwnd && hwnd != ABPkWin.Hwnd
        return
    if (z := ABPkAt(lParam)) != ""
        SetTimer(ABPkDo.Bind(z), -1)
    return 0
}
ABPkMove(wParam, lParam, msg, hwnd) {
    if (hwnd = ABPkPic.Hwnd || hwnd = ABPkWin.Hwnd) && (z := ABPkAt(lParam)) != ABPk.hz
        ABPk.hz := z, ABPkRender()
}
ABPkWheel(wParam, lParam, msg, hwnd) {
    if hwnd != ABPkWin.Hwnd && hwnd != ABPkPic.Hwnd && hwnd != ABPkEdit.Hwnd
        return
    ABPk.top += (wParam << 32 >> 48) > 0 ? -1 : 1, ABPkRender()
    return 0
}
ABWheel(wParam, lParam) {
    global ABSideTop
    if RLTView() != "BANK"
        return false
    WinGetPos &wx, , , , RLTMenu
    if (lParam << 48 >> 48) - wx < RLTSide + YAPX - 8
        return false
    ABSideTop := Max(0, ABSideTop + ((wParam << 32 >> 48) > 0 ? -2 : 2)), RLTRenderMenu()
    return true
}
