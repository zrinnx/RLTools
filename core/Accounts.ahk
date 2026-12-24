#Include %A_LineFile%\..\AccountLogic.ahk
#Include %A_LineFile%\..\AccountsDraw.ahk
#Include %A_LineFile%\..\AccountsMany.ahk

global YAList := [], YALoaded := false, YABad := 0, YASrcAt := 0, YACurId := IniRead(RLTINI, "Accounts", "Cur", "")
global YAShade := IniRead(RLTINI, "RLTools", "CardShade", 1) = 1
YAGetShade() => YAShade
YASetShade(on) {
    global YAShade := on ? true : false
    IniWrite on ? 1 : 0, RLTINI, "RLTools", "CardShade"
}
global YASmall := IniRead(RLTINI, "Accounts", "View", "") = "SMALL"
global YAShow := IniRead(RLTINI, "Accounts", "Show", ""), YASortBy := IniRead(RLTINI, "Accounts", "Sort", "NAME")
global YAPlanned := "", YASaid := "", YADead := ""
global YAFoldCols := Map(), YATagCols := Map(), YATagInks := [["RED", 0xFFB03428], ["ORANGE", 0xFFB5641C], ["GREEN", 0xFF3F7F30], ["TEAL", 0xFF2A8378], ["BLUE", 0xFF3568B4], ["PINK", 0xFFB8487E], ["BROWN", 0xFF7A5230], ["GREY", 0xFF5C5C64]]
global YAId := "", YASide := "", YAFolds := "", YAShut := IniRead(RLTINI, "Accounts", "Shut", "")
global YAOrd := Map(), YADragging := "", YARead := IniRead(RLTINI, "Accounts", "Read", 1) = 1, YAGame := {id: "", day: "", lives: "", ask: ""}
RLTRun("Castle Rock timers", YARefresh, 1000, YATicking, true)
RLTRun("Lives and days", RLTHudFresh, 2000, YAReads)
RLTRun("Nobody playing", YAGoneWatch, 3000, () => YACurId != "")
if PRJustLoaded = "global"
    YAOfProfile(PRActive("global"))

YAAll() {
    if !YALoaded
        YALoad()
    return YAList
}
YALoad() {
    global YAList := [], YALoaded := true, YABad := 0, YASrcAt := 0
    for id in STList("accounts")
        try {
            v := STRead("accounts", id)
            if YAV(v, "Account|Class") = "Florist"
                v := STChange("accounts", id, (o) => (o["Account|Class"] := "Druid", ""))
            YAList.Push({id: id, v: v})
        } catch
            YABad++
}
YAGet(id) {
    for a in YAAll()
        if a.id = id
            return a
    return ""
}
YACur() => YACurId = "" ? "" : YAGet(YACurId)
YAChange(id, fn) {
    if !IsObject(a := YAGet(id))
        return false
    try a.v := STChange("accounts", id, (v) => (fn(v), ""))
    catch as e {
        PRTip("That wasn't saved. " e.Message)
        return false
    }
    KCRefreshSoon(), RMChanged(id), YARefresh()
    if id = YACurId
        BNSoon()
    return true
}
YAFresh() {
    global YAFolds := ""
    YALoad(), KCRefreshSoon(), YARefresh(), BNSoon()
}
YARefresh() {
    if !YAQuiet && RLTMenuOpen() && (RLTView() = "ACCOUNTS" || RLTView() ~= "^(BANK|LISTS|BUILDS|SEARCH)$")
        RLTRenderMenu()
}
YAGoneWatch() {
    static none := 0
    if YACurId = "" || WinExist("ahk_group Roblox")
        return none := 0
    if (none += 1) >= 2 {
        none := 0
        YAPickOn(YACurId)
    }
}
YAPickOn(id) {
    global YACurId := id = YACurId ? "" : id, YADead := ""
    IniWrite YACurId, RLTINI, "Accounts", "Cur"
    KCRefreshSoon(), YARefresh(), BNSoon(), LKSoon()
}

YAReads() => YARead && (RM.open.Count || IsObject(YACur())) && WinExist("ahk_group Roblox")
YASawCounters(w, hwnd, *) {
    global YAGame
    day := Mod(w, 1000), lives := w // 1000, hit := "", sure := false
    for a in YAAll()
        if RMWindow(a.v) = hwnd {
            hit := a, sure := true
            break
        }
    if !sure {
        for rid, h in RM.open
            if h = hwnd
                return 0
        if !IsObject(hit := YACur()) || RMWindow(hit.v)
            return 0
    }
    v := hit.v, was := YAV(v, "Life|Day"), same := was = day "" && YAV(v, "Life|Lives") = lives ""
    if !YARead || YAKhei(v)
        return 0
    ask := !sure && !same && was != "" && (day < YAN(v, "Life|Day") || day > YAN(v, "Life|Day") + 3) ? hit.id : ""
    new := YAGame.id != hit.id || YAGame.ask != ask || YAGame.day != day || YAGame.lives != lives
    YAGame := {id: hit.id, day: day, lives: lives, ask: ask}
    known := DLKnown(hit.id, hwnd)
    if !same && ask = "" && known
        CPGame(YAV(v, "Life|Lives"), was, lives, day, YAV(v, "Account|Race"))
    if !same && ask = "" && known && (kind := DLDeathKind(YAV(v, "Life|Lives"), YAV(v, "Life|Day"), lives, day, YAV(v, "Account|Race"))) != ""
        {
        ECScroomDied(hit.id, YAN(v, "Life|Lives"), lives, kind)
        try DLDeath(hit.id, YAV(v, "Life|Lives"), kind = "wiped" ? 0 : lives, kind, "counter")
        }
    if !same && ask = "" && YANewLineage(YAV(v, "Life|Lives"), lives)
        YANewSeen(hit.id, lives)
    if !same && ask = ""
        YATakeGame()
    else if new
        YARefresh()
    return 0
}
YASawOther(w, hwnd, *) {
    if !YARead || hwnd = WinActive("ahk_group Roblox")
        return 0
    day := Mod(w, 1000), lives := w // 1000, hit := ""
    for a in YAAll()
        if RMWindow(a.v) = hwnd
            hit := a
    if !IsObject(hit) || YAKhei(hit.v)
        return 0
    v := hit.v, wasL := YAV(v, "Life|Lives"), wasD := YAV(v, "Life|Day")
    known := DLKnown(hit.id, hwnd)
    if wasL = lives "" && wasD = day ""
        return 0
    if known && (kind := DLDeathKind(wasL, wasD, lives, day, YAV(v, "Account|Race"))) != ""
        {
        ECScroomDied(hit.id, Integer(wasL), lives, kind)
        try DLDeath(hit.id, wasL, kind = "wiped" ? 0 : lives, kind, "other", hwnd)
        }
    if YANewLineage(wasL, lives)
        YANewSeen(hit.id, lives)
    YAChange(hit.id, (o) => (YASetDay(o, day ""), o["Life|Lives"] := lives ""))
    YARefresh()
    return 0
}
YASawSilver(w, hwnd, *) {
    hit := ""
    for a in YAAll()
        if RMWindow(a.v) = hwnd {
            hit := a
            break
        }
    if !IsObject(hit) {
        for rid, h in RM.open
            if h = hwnd
                return 0
        if !IsObject(hit := YACur()) || RMWindow(hit.v)
            return 0
    }
    if YAV(hit.v, "Account|Silver") != w ""
        YAChange(hit.id, (v) => (v["Account|Silver"] := w "", v["Account|SilverAt"] := A_Now))
    return 0
}
YATakeGame() {
    global YAGame
    g := YAGame, YAGame := {id: g.id, day: g.day, lives: g.lives, ask: ""}
    Put(v) {
        YASetDay(v, g.day ""), v["Life|Lives"] := g.lives ""
    }
    YAChange(g.id, Put)
}
YAOfProfile(name) {
    global YACurId
    for a in YAAll()
        if name != "" && YAV(a.v, "Account|Profile") = name {
            YACurId := a.id, IniWrite(a.id, RLTINI, "Accounts", "Cur")
            return
        }
}
YAProfileNamed(old, nm) {
    for a in YAAll()
        if YAV(a.v, "Account|Profile") = old
            YAChange(a.id, (v) => (v["Account|Profile"] := nm, YAFromNamed(v, old, nm)))
}
YATicking() {
    if !RLTMenuOpen() || RLTView() != "ACCOUNTS" && RLTView() != "SEARCH"
        return false
    for a in YAAll()
        if YACastle(a.v, A_NowUTC)
            return true
    return false
}
YADied(id) {
    global YADead
    was := ""
    Die(v) {
        left := YAKhei(v) ? "" : YAV(v, "Life|Lives"), d := YAV(v, "Life|Deaths"), k := YAN(v, "Kills|Life"), was := YADie(v), dead := !(YAV(v, "Life|Deaths") == d)
        was[YALog(v, dead ? "died" : "life", A_NowUTC, (dead ? YAMany(k, "kill", "kills") " that life" : "lost a life") (left = "" ? "" : ", " YAMany(YAN(v, "Life|Lives"), "life", "lives") " left"))] := ""
    }
    if !YAChange(id, Die)
        return
    YADead := {id: id, was: was}, a := YAGet(id), n := was["Kills|Life"] = "" ? 0 : was["Kills|Life"]
    try (k := DLDeathKind(was.Has("Life|Lives") ? was["Life|Lives"] : "", "", YAV(a.v, "Life|Lives"), "", YAV(a.v, "Account|Race"))) != "" || !IsInteger(YAV(a.v, "Life|Lives"))
        ? DLDeath(id, was.Has("Life|Lives") ? was["Life|Lives"] : "", YAV(a.v, "Life|Lives"), k = "" ? "life" : k, "button") : 0
    if YAV(a.v, "Life|Deaths") == was["Life|Deaths"]
        return (PRTip(YAName(a.v) " lost a life. " YAMany(YAN(a.v, "Life|Lives"), "life", "lives") " left."), YARefresh())
    PRTip(YAName(a.v) " died with " YAMany(n, "kill", "kills") " this life" (YAV(a.v, "Life|Lives") = "" || YAKhei(a.v) ? "" : ". Lives left: " YAV(a.v, "Life|Lives")) ".")
    YARefresh()
}
global YAWipeWas := ""
YAWiped(id) {
    global YAWipeWas
    if !IsObject(a := YAGet(id))
        return
    RLTMenu.Opt("+OwnDialogs")
    if MsgBox("Was " YAName(a.v) " wiped?`n`nIts race and edict stay. Its class, artifact, days and lives start again. Its kills and deaths in all (its K/D) stay.", "RLTools", "YesNo Icon? 0x40000") != "Yes"
        return
    YAWipeNow(id)
}
YAWipeNow(id, keepGame := false) {
    global YAWipeWas
    if !IsObject(a := YAGet(id))
        return
    was := ""
    Wipe(v) {
        l := YAV(v, "Life|Lives"), d := YAV(v, "Life|Day"), was := YAWipe(v), YASet(v, "Life|NewAsk", "")
        if keepGame
            YASet(v, "Life|Lives", l), YASetDay(v, d)
        was[YALog(v, "wiped", A_NowUTC, "wiped: a new lineage")] := ""
    }
    if !YAChange(id, Wipe)
        return
    YAWipeWas := {id: id, was: was}
    PRTip(YAName(a.v) ": a new lineage. Pick its class when you have one."), YARefresh()
}
YAUnwiped() {
    global YAWipeWas
    if !IsObject(YAWipeWas)
        return
    w := YAWipeWas, YAWipeWas := ""
    YAChange(w.id, (v) => YAPutBack(v, w.was)), YARefresh()
}
global YANewAt := -999999
YAAskNewGet() => IniRead(RLTINI, "Accounts", "AskNewLineage", 1) = 1
YAAskNewSet(on) => IniWrite(on ? 1 : 0, RLTINI, "Accounts", "AskNewLineage")
YANewSeen(id, lives) {
    global YANewAt := A_TickCount
    if !YAAskNewGet() || !IsObject(a := YAGet(id))
        return
    YAChange(id, (v) => v["Life|NewAsk"] := "1")
    PRTipLong(YAName(a.v) ": its lives went up to " lives ". A new lineage? ACCOUNTS > " YAName(a.v) " > LINEAGE asks.")
    try DBNote(YAName(a.v) ": a new lineage? (ACCOUNTS)")
    YARefresh()
}
YANewAnswer(id, what) {
    if what = "off"
        YAAskNewSet(false)
    if what != "yes"
        return (YAChange(id, (v) => YASet(v, "Life|NewAsk", "")), YARefresh())
    YAWipeNow(id, true)
}
global YAPd := ""
YAPds() => ABHolders(ABAccs(false), ABPhoenix)
YAPdAsk(id, sx, sy) {
    if !IsObject(a := YAGet(id)) || !(who := YAPds()).Length
        return
    items := [], at := Map()
    for acc in who
        s := acc.id = id ? "IT'S ON THIS ONE" : "LAUNCH " acc.name, at[s] := acc, acc.id = id ? items.InsertAt(1, s) : items.Push(s)
    Pick(t) {
        global YAPd := {id: id, from: at[t].id, name: at[t].name, here: at[t].id = id, lives: YAN(a.v, "Life|Lives")}
        YARefresh()
        if YAPd.here
            return PRTip("Use it in the game, then click USED IT.")
        RMLaunch(YAPd.from)
    }
    RLTDropdown(items, sx - 60, sy, 260, Pick)
}
YAPdUsed(id) {
    global YAPd
    p := YAPd, YAPd := ""
    if !IsObject(p) || p.id != id
        return YARefresh()
    ABDo("Phoenix Down used on " YAName(YAGet(id).v), [{id: p.from, item: ABPhoenix, n: -1}])
    Add(v) {
        if YAN(v, "Life|Lives") = p.lives
            v["Life|Lives"] := Min(YAMaxLives(v), p.lives + 1) ""
        YALog(v, "pd", A_NowUTC, (p.here ? "its own" : "from " p.name) ", " YAMany(YAN(v, "Life|Lives"), "life", "lives") " now")
    }
    YAChange(id, Add)
    CPSay("pd")
    PRTip("One life more, and the Phoenix Down is off " p.name " in the bank.")
}
YAUndied() {
    global YADead
    d := YADead, YADead := ""
    if IsObject(d)
        YAChange(d.id, (v) => YAPutBack(v, d.was))
}

YASources() {
    global YASrcAt
    static rows := []
    if YASrcAt && A_TickCount - YASrcAt < 3000
        return rows
    profs := [], cur := PRActive("global")
    for nm in PRList("global") {
        if PRIsDefault("global", nm)
            continue
        f := nm = cur ? RLTINI : PRFile("global", nm), n := Map()
        for k in ["Total", "Life", "BestLife"]
            n[k] := IsInteger(x := IniRead(f, "KillCounter", k, 0)) ? Integer(x) : 0
        profs.Push({name: nm, total: n["Total"], life: n["Life"], best: n["BestLife"]})
    }
    YASrcAt := A_TickCount
    return rows := YAPlan([], profs, YAAll())
}
YAKillSum() {
    n := 0
    for a in YAAll()
        n += YAN(a.v, "Kills|Total")
    return n
}
YABringIn() {
    global YAPlanned, YASaid, YACurId
    YALoad()
    todo := YABring(YAPlanned), n := YAAll().Length, kills := YAKillSum(), before := Map(), fresh := [], on := YACurId
    try {
        dir := STDir "\backup-before-accounts-" A_Now, old := []
        loop files STDir "\backup-before-accounts-*", "D"
            old.Push(A_LoopFileName)
        loop old.Length
            loop old.Length - A_Index
                if StrCompare(old[A_Index], old[A_Index + 1]) > 0
                    t := old[A_Index], old[A_Index] := old[A_Index + 1], old[A_Index + 1] := t
        loop old.Length - 2
            try DirDelete STDir "\" old[A_Index], 1
        DirCreate dir
        FileCopy RLTINI, dir "\settings.ini"
        if DirExist(PRDir "\global")
            DirCopy PRDir "\global", dir "\global"
        if DirExist(ABDir)
            DirCopy ABDir, dir "\banks"
    } catch as e
        return PRTip("Nothing was changed: the copy of your old files didn't work (" e.Message ").")
    cur := PRActive("global"), wrong := ""
    try {
        for x in todo.adds {
            id := x.id = "" ? STNewId() : x.id
            if x.id = ""
                fresh.Push(id)
            else
                before[id] := STRead("accounts", id)
            STChange("accounts", id, YAPutIn.Bind(x.v, x.id = ""))
            if !RM.open.Count && cur != "" && InStr(";" YAV(x.v, "Account|From") ";", ";profile:" cur ";")
                on := id
        }
        YALoad()
        if YAAll().Length != n + todo.made || YAKillSum() != kills + todo.kills
            wrong := "the sums weren't the same"
    } catch as e
        wrong := e.Message
    if wrong != "" {
        for id in fresh
            try STDelete("accounts", id)
        for id, v in before
            try STChange("accounts", id, YAPutIn.Bind(v, true))
        YALoad(), YASaid := "Nothing was brought over: " wrong ". Your old data is as it was."
    } else {
        YACurId := on, IniWrite(YACurId, RLTINI, "Accounts", "Cur")
        YASaid := YAMany(todo.made, "new account", "new accounts") " and " YAMany(todo.kills, "kill", "kills") " brought over. The sums match, and your old files are still there."
    }
    YAPlanned := "", KCRefreshSoon(), YARefresh()
}
YAPutIn(more, whole, v) {
    if !whole
        return YAAdd(v, more)
    v.Clear()
    for k, x in more
        v[k] := x
}

YAOrder() => (YAMade(), YAOrd)
YAMade() {
    if RLTPreviewFile != "" || IsObject(YAFolds)
        return IsObject(YAFolds) ? YAFolds : []
    global YAFolds := [], YAOrd := Map()
    try v := STRead("folders", "list")
    catch
        return YAFolds
    global YATagCols := Map(), YAFoldCols := Map()
    if IsObject(v)
        for k, c in v
            if c ~= "i)^[0-9a-f]{6}$" && (SubStr(k, 1, 5) = "Tags|" || SubStr(k, 1, 13) = "FolderColors|")
                (SubStr(k, 1, 5) = "Tags|" ? YATagCols : YAFoldCols)[StrUpper(RegExReplace(k, "^[^|]*\|"))] := 0xFF000000 | Integer("0x" c)
    if IsObject(v)
        for f in StrSplit(YAV(v, "Folders|Names"), "|")
            if f != ""
                YAFolds.Push(f)
    if IsObject(v)
        for id in StrSplit(YAV(v, "Accounts|Order"), "|")
            YAOrd[id] := A_Index
    return YAFolds
}
YADrag(what, id) {
    global YADragging
    if RLTView() != "ACCOUNTS" || what = "folder" && id = "" || IsObject(YADragging)
        return false
    PSMouse &x0, &y0
    to := "", on := false
    while GetKeyState("LButton", "P") {
        Sleep 15
        PSMouse &mx, &my
        if !on && Abs(mx - x0) < 7 && Abs(my - y0) < 7
            continue
        WinGetPos &wx, &wy, , , RLTMenu
        y := my - wy, sc := RLTScroll.Has("ACCOUNTS") ? RLTScroll["ACCOUNTS"] : 0
        if y < RLTTop + 26 && sc > 0 || y > RLTH - 34 && sc < RLTMost
            RLTScrollTo(sc + (y < RLTTop + 26 ? -60 : 60))
        now := mx - wx < RLTSide || mx - wx > RLTSide + YAPX ? "" : YADropAt(what, id, y)
        if on && YADropSame(now, to)
            continue
        on := true, to := now, YADragging := {what: what, id: id, to: to}, YARefresh()
        if !RLTMenuOpen() || GetKeyState("Esc", "P") {
            to := ""
            break
        }
    }
    YADragging := ""
    if !on
        return false
    if IsObject(to)
        YADropped(what, id, to)
    YARefresh()
    return true
}
YADropSame(a, b) => IsObject(a) && IsObject(b) ? a.by = b.by && a.after = b.after && a.folder = b.folder : IsObject(a) = IsObject(b)
YADropAt(what, id, y) {
    best := ""
    for s in YASpots {
        if what = "folder" {
            if s.kind != "folder" || s.key = ""
                continue
            if best = "" || y >= s.y - 4
                best := {folder: "", by: s.key, after: y > s.y + s.all // 2}
        } else if best = "" || y >= s.y - 3
            best := s.kind = "folder" ? {folder: s.key, by: "", after: false} : {folder: s.folder, by: s.key, after: y > s.y + s.all // 2}
    }
    return IsObject(best) && best.by = id && best.by != "" ? "" : best
}
YADropped(what, id, to) {
    list := YAAll()
    if what = "folder" {
        names := YAMoved(YAFolders(list, YAMade()), id, to.by, to.after)
        return YAFoldersAre((x) => (x.Length := 0, x.Push(names*)))
    }
    if !IsObject(a := YAGet(id))
        return
    ids := []
    for grp in YAGroups(list, "", YASortBy, YAMade(), YAOrder())
        for x in grp.items
            ids.Push(x.id)
    all := YASel.Has(id) ? YAPicked() : [], all := all.Length ? all : [id]
    if YAIsOneOf(all, to.by)
        return
    by := to.by, after := to.after
    for one in all
        ids := YAMoved(ids, one, by, after), by != "" ? (by := one, after := true) : 0
    if !YAListPut("Accounts|Order", ids)
        return
    YAEach(all, (one) => YAV(YAGet(one).v, "Account|Folder") = to.folder ? 0 : YAChange(one, (v) => YASet(v, "Account|Folder", to.folder)))
    if YASortBy != "MY ORDER"
        YASortNow("MY ORDER")
}
YAListPut(key, names) {
    s := ""
    for x in names
        s .= (s = "" ? "" : "|") x
    try STChange("folders", "list", (v) => (v[key] := s, ""))
    catch as e
        return (PRTip("That wasn't saved. " e.Message), false)
    global YAFolds := ""
    return true
}
YAFoldersAre(change) {
    global YAFolds
    Put(v) {
        names := []
        for f in StrSplit(YAV(v, "Folders|Names"), "|")
            if f != ""
                names.Push(f)
        change(names), s := ""
        for f in names
            s .= (s = "" ? "" : "|") f
        v["Folders|Names"] := s
        return ""
    }
    try STChange("folders", "list", Put)
    catch as e
        return (PRTip("That wasn't saved. " e.Message), false)
    YAFolds := ""
    return true
}
YAFolderAt(names, f) {
    for i, x in names
        if x = f
            return i
    return 0
}
YAFolderColor(f) => (YAMade(), YAFoldCols.Has(StrUpper(f)) ? YAFoldCols[StrUpper(f)] : 0)
YAFolderColAsk(f, sx, sy) {
    items := ["NONE"]
    for c in YATagInks
        items.Push(c[1])
    items.Push("CUSTOM…")
    Pick(t) {
        c := 0
        for k in YATagInks
            if k[1] = t
                c := k[2]
        if t = "CUSTOM…" && !(c := OBAskColor(YAFolderColor(f) || YATagInks[1][2], RLTMenu.Hwnd))
            return
        try STChange("folders", "list", (v) => (YASet(v, "FolderColors|" StrUpper(f), c ? Format("{:06X}", c & 0xFFFFFF) : ""), ""))
        catch as e
            return PRTip("That wasn't saved. " e.Message)
        global YAFolds := ""
        YARefresh()
    }
    RLTDropdown(items, sx, sy, 160, Pick, "")
}
YATagColor(f) {
    YAMade()
    return YATagCols.Has(StrUpper(f)) ? YATagCols[StrUpper(f)] : YATags.flag
}
YATagAsk(f, sx, sy) {
    items := ["PURPLE (AS BEFORE)"], cur := YATagColor(f)
    for c in YATagInks
        items.Push(c[1])
    items.Push("CUSTOM…")
    Pick(t) {
        c := 0
        for k in YATagInks
            if k[1] = t
                c := k[2]
        if t = "CUSTOM…" && !(c := OBAskColor(cur, RLTMenu.Hwnd))
            return
        Put(v) {
            YASet(v, "Tags|" StrUpper(f), c ? Format("{:06X}", c & 0xFFFFFF) : "")
        }
        try STChange("folders", "list", Put)
        catch as e
            return PRTip("That wasn't saved. " e.Message)
        global YAFolds := ""
        YARefresh()
    }
    RLTDropdown(items, sx, sy, 190, Pick, "")
}
YAFolderNew(text) {
    if (f := YAClean(text)) = ""
        return ""
    for x in YAFolders(YAAll(), YAMade())
        if x = f
            return x
    return YAFoldersAre((names) => names.Push(f)) ? f : ""
}
YAFolderNamed(old, text) {
    if (f := YAClean(text)) = "" || f == old
        return
    for x in YAFolders(YAAll(), YAMade())
        if x = f && x != old
            return PRTip("You have a folder " x " already.")
    shut := YAIsShut(old), col := YAFolderColor(old)
    if !YAFoldersAre((names) => (i := YAFolderAt(names, old)) ? names[i] := f : names.Push(f))
        return
    if col
        try STChange("folders", "list", (v) => (YASet(v, "FolderColors|" StrUpper(old), ""), YASet(v, "FolderColors|" StrUpper(f), Format("{:06X}", col & 0xFFFFFF)), ""))
    global YAFolds := ""
    for a in YAAll()
        if YAV(a.v, "Account|Folder") = old
            YAChange(a.id, (v) => v["Account|Folder"] := f)
    if shut
        YAShutFlip(old), YAShutFlip(f)
    YARefresh()
}
YAFolderGone(f) {
    n := 0
    for a in YAAll()
        n += YAV(a.v, "Account|Folder") = f
    if n && MsgBox("Delete the folder " f "? " (n = 1 ? "The account in it stays, without a folder." : "The " n " accounts in it stay, without a folder."), "Accounts", "YesNo Icon? 0x40000 Owner" RLTMenu.Hwnd) != "Yes"
        return
    for a in YAAll()
        if YAV(a.v, "Account|Folder") = f
            YAChange(a.id, (v) => YASet(v, "Account|Folder", ""))
    if YAFolderAt(YAMade(), f)
        YAFoldersAre((names) => names.RemoveAt(YAFolderAt(names, f)))
    if YAIsShut(f)
        YAShutFlip(f)
    YARefresh()
}
YAFolderAdd(f, sx, sy) {
    items := [], ids := []
    for grp in YAGroups(YAAll(), "", "NAME")
        for a in grp.items
            if grp.folder != f
                items.Push(YAName(a.v) (grp.folder = "" ? "" : "  (" grp.folder ")")), ids.Push(a.id)
    if !items.Length
        return PRTip("Every account is in it.")
    Pick(t) {
        for i, it in items
            if it = t
                return YAChange(ids[i], (v) => YASet(v, "Account|Folder", f))
    }
    RLTDropdown(items, sx, sy, 240, Pick)
}
YAIsShut(f) => InStr("|" YAShut "|", "|" (f = "" ? "*" : f) "|") > 0
YAShutFlip(f) {
    global YAShut
    f := f = "" ? "*" : f, s := "", had := false
    for x in StrSplit(YAShut, "|")
        if x = f
            had := true
        else if x != ""
            s .= (s = "" ? "" : "|") x
    YAShut := had ? s : s (s = "" ? "" : "|") f
    IniWrite YAShut, RLTINI, "Accounts", "Shut"
}

YAZone(z, sx := "", sy := "") {
    global YAShow, YASortBy, YAPlanned, YASaid
    p := StrSplit(z, ":", , 2), id := p.Length > 1 ? p[2] : "", what := ""
    if sx = "" {
        WinGetPos &wx, &wy, , , RLTMenu
        r := RLTZones.Has("ya:" z) ? RLTZones["ya:" z] : [0, 0, 0, 0], sx := wx + r[1], sy := wy + r[2] + r[4]
    }
    if p[1] != "bringit"
        YASaid := ""
    ctrl := GetKeyState("Ctrl", "P"), shift := GetKeyState("Shift", "P")
    if p[1] = "dash"
        return DBOpen()
    if p[1] ~= "^(z|folder)$" && YADrag(p[1], id)
        return
    if p[1] = "z" && YASelClick(id, ctrl, shift)
        return
    if p[1] ~= "^(type|less|more)$"
        q := StrSplit(id, ":"), what := q[1], id := q[2]
    switch p[1] {
        case "s": return YASheetZone(id, sx, sy)
        case "z": return YAOpen(id)
        case "play": return YAOpen(YACurId)
        case "launch": return RMLaunch(id)
        case "on": return YAPickOn(id)
        case "how": return YAHow([id], sx, sy)
        case "fhow": return YAHow(YAInFolder(id), sx, sy)
        case "mhow": return YAHow(YAPicked(), sx, sy)
        case "flaunch": return YALaunchMany(YAInFolder(id))
        case "mlaunch": return YALaunchMany(YAPicked())
        case "mfolder": return YAManyFolder(sx, sy)
        case "mtag": return YAManyTag(sx, sy)
        case "stop": return RMStop(id)
        case "star", "mystar": return YAChange(id, (v) => YASet(v, "Account|Star", YAV(v, "Account|Star") = 1 ? "" : 1))
        case "roll": return YAChange(id, YARoll)
        case "castle": return YAChange(id, (v) => v["Castle|At"] := A_NowUTC)
        case "castlex": return YAChange(id, (v) => YASet(v, "Castle|At", ""))
        case "died": return YADied(id)
        case "undied": return YAUndied()
        case "wiped": return YAWiped(id)
        case "newyes": return YANewAnswer(id, "yes")
        case "newno": return YANewAnswer(id, "no")
        case "newoff": return YANewAnswer(id, "off")
        case "snaps": return YASnapsAsk(id, sx, sy)
        case "unwiped": return YAUnwiped()
        case "pd": return YAPdAsk(id, sx, sy)
        case "pdused": return YAPdUsed(id)
        case "pdno": global YAPd := ""
        case "c": return YAAskColor(id, sx, sy)
        case "view": return RLTDropdown(["DEFAULT", "SMALL", "DASHBOARD…"], sx, sy, 130, (t) => t = "DASHBOARD…" ? DBOpen() : YAViewNow(t), YASmall ? "SMALL" : "DEFAULT")
        case "line": return YAAskAlias(id, sx, sy - 26, 330)
        case "type": return YAAskNum(id, what, sx, sy)
        case "less", "more": return YAStep(id, what, p[1] = "more" ? 1 : -1)
        case "folder": YAShutFlip(id)
        case "fadd": return YAFolderAdd(id, sx, sy)
        case "fcol": return YAFolderColAsk(id, sx, sy)
        case "fname": return RLTAsk("The folder's name", id, YAFolderNamed.Bind(id), sx, sy, 220)
        case "fdel": return YAFolderGone(id)
        case "fmore": return RLTDropdown(["ADD ACCOUNTS TO IT...", "ITS COLOUR...", "RENAME...", "DELETE THE FOLDER"], sx - 200, sy, 220, (t) => YAZone((InStr(t, "ADD") ? "fadd:" : InStr(t, "COLOUR") ? "fcol:" : InStr(t, "RENAME") ? "fname:" : "fdel:") id, sx, sy))
        case "fnew": return RLTAsk("A new folder", "", (t) => (YAFolderNew(t), YARefresh()), sx, sy, 220)
        case "ram": return YASideTo("ram")
        case "add":
            return RLTDropdown(["TYPE ROBLOX NAMES...", "BRING THEM OVER...", "ROBLOX ACCOUNT MANAGER...", "A NEW FOLDER..."], sx - 160, sy, 240, (t) => InStr(t, "TYPE") ? RLTAsk("Roblox names, with commas between", "", YAAddNames, sx - 240, sy, 320) : YAZone(InStr(t, "FOLDER") ? "fnew" : InStr(t, "MANAGER") ? "ram" : "bring", sx, sy))
        case "show":
            items := ["ALL", "NOT ROLLED TODAY", "Gaia", "Khei"], items.Push(YAAllFlags(YAAll())*)
            for k in ["Account|Edict", "Account|Class", "Account|Race", "Account|Sub"]
                items.Push(YATagsInUse(YAAll(), k)*)
            return RLTDropdown(items, sx, sy, 180, YAShowOnly, YAShow = "" ? "ALL" : YAShow)
        case "sort": return RLTDropdown(["MY ORDER", "NAME", "CLASS", "KILLS", "DAY", "LIVES"], sx, sy, 130, YASortNow, YASortBy)
        case "bring":
            YAPlanned := YASources().Clone(), RLTScroll["ACCOUNTS"] := 0
            if RM.key != "" && RMRunning()
                RMCheck(YABringAgain)
        case "bringram": RMBringIn(), YABringAgain()
        case "bringcon": YAPlanned := "", YASide := "ram"
        case "bringno": YAPlanned := ""
        case "bringit": return YABringIn()
        case "what": return YAWhat(Integer(id), sx, sy)
    }
    YARefresh()
}
YAHow(ids, sx, sy) => ids.Length ? RLTDropdown(["JOIN WITH USERNAME...", "DELAY BETWEEN: " YALaunchDelayName()], sx - 178, sy, 200, (t) => t ~= "^DELAY" ? SetTimer(() => YALaunchDelayAsk(sx - 178, sy), -50) : JNOpen(ids, sx - 258, sy)) : PRTip("No accounts in it.")
YAStep(id, what, n) {
    all := KCAll(), life := KCOn("LifeOn", 1)
    Step(v) {
        switch what {
            case "day": YASetDay(v, Max(0, YAN(v, "Life|Day") + n) "")
            case "lives": v["Life|Lives"] := Max(0, Min(Max(YAMaxLives(v), YAN(v, "Life|Lives")), YAN(v, "Life|Lives") + n))
            case "chance": v["Life|Chance"] := Min(100, Max(0, YAN(v, "Life|Chance") + n))
            case "deaths": v["Life|Deaths"] := Max(0, YAN(v, "Life|Deaths") + n)
            case "rolls": v["Roll|Count"] := Max(0, YAN(v, "Roll|Count") + n)
            case "total":
                all -= YAN(v, "Kills|Total"), v["Kills|Total"] := Max(0, YAN(v, "Kills|Total") + n), all += v["Kills|Total"]
                if life
                    v["Kills|Life"] := Max(0, YAN(v, "Kills|Life") + n)
        }
    }
    if YAChange(id, Step) && what = "total"
        KCSetAll(all)
}
YAShown() {
    global YAId
    if IsObject(a := YAGet(YAId))
        return a
    if !IsObject(a := YACur())
        for grp in YAGroups(YAAll(), "", YASortBy, YAMade(), YAOrder())
            for a in grp.items
                break 2
    YAId := IsObject(a) ? a.id : ""
    return a
}
YAOpen(id) {
    global YAId := id, YASide := "", RLTTab, RLTSearch, YASel := Map()
    if RLTView() != "ACCOUNTS" {
        MNSearchShut(), RLTSearch := "", RLTTab := "ACCOUNTS"
        IniWrite RLTTab, RLTINI, "RLTools", "Tab"
    }
    RLTRenderMenu()
}
YABringAgain() {
    global YAPlanned, YASrcAt := 0
    if IsObject(YAPlanned)
        YAPlanned := YASources().Clone()
    YARefresh()
}
YASideTo(what) {
    global YASide := what
    YARefresh()
}
YASheetZone(z, sx, sy) {
    global YALogTop
    p := StrSplit(z, ":", , 2)
    switch p[1] {
        case "done": return YASideTo("")
        case "edit": return YASideTo("edit")
        case "fold":
            o := IniRead(RLTINI, "Accounts", "Open", ""), k := StrSplit(z, ":")[2]
            o := InStr("," o ",", "," k ",") ? Trim(StrReplace("," o ",", "," k ",", ","), ",") : Trim(o "," k, ",")
            return (IniWrite(o, RLTINI, "Accounts", "Open"), YARefresh())
        case "gamename": return YAAskText(YAId, "Account|Game", "Its name in Rogue Lineage, as the game shows it (EDIT changes it later)", sx, sy)
        case "log": return (YALogTop := 0, YASideTo("log"))
        case "older", "newer": return (YALogTop += p[1] = "older" ? 14 : -14, YARefresh())
        case "ramstart": return RMStartIt()
        case "ram": return YASideTo("ram")
        case "ramsetup": return SetTimer(RLTP(RMSetUp), -1)
        case "ramkey": return RMTypeKey()
        case "ramcheck": return (RMCheck(), YARefresh())
        case "ramin": return RMBringIn()
        case "ramfold": return RMFoldersBack()
        case "ramgone": return RMForget()
        case "ramfollow": return (RMKeep("Follow", RM.follow := !RM.follow), YARefresh())
        case "ramsame": return (RMKeep("SameTexts", RM.same := !RM.same), RM.same ? RMCheck() : 0, YARefresh())
    }
    if !IsObject(a := YAShown())
        return
    v := a.v, id := a.id
    Put(key, x) => YAChange(id, (v) => YASet(v, key, x))
    Flags(names) {
        items := []
        for f in names
            items.Push((YAHasFlag(v, f) ? "✓ " : "") f)
        RLTDropdown(items, sx, sy, 210, (t) => YAFlagNow(id, StrReplace(t, "✓ ")))
    }
    Arts() {
        had := ""
        for f in YAFlags(v)
            YAIsArt(f) ? had := f : 0
        YADropTo(YAArts[YAKhei(v) ? "khei" : "gaia"], "", (t) => t = had ? 0 : YAFlagNow(id, t = "" ? had : t), had, sx, sy)
    }
    Mine() {
        out := []
        for f in YAAllFlags(YAAll())
            if YAFlagKind(f) = "own"
                out.Push(f)
        return out
    }

    switch p[1] {
        case "name": return RLTAsk("Its Roblox username", YAV(v, "Account|Name"), YARename.Bind(id), sx, sy, 240)
        case "game": return YAAskText(id, "Account|Game", "Its name in Rogue Lineage", sx, sy)
        case "color": return YAAskColor(id, sx, sy)
        case "alias": return YAAskAlias(id, sx, sy, 240)
        case "notes": return YAAskText(id, "Account|Notes", "Description", sx, sy - 260, 318, 11)
        case "gaia", "khei": return Put("Account|World", p[1])
        case "build": return BMOfAccount(id)
        case "race": return YADropTo(YARaces[YAKhei(v) ? "khei" : "gaia"], "", (t) => Put("Account|Race", t), YAV(v, "Account|Race"), sx, sy)
        case "edict": return YADropTo(YAEdicts, "", (t) => Put("Account|Edict", t), YAV(v, "Account|Edict"), sx, sy)
        case "tag":
            what := StrSplit(p[2], ":")[1]
            if what = "art"
                return Arts()
            if what = "for"
                return Flags(YAOwnFlags)
            if what = "own" && RegExMatch(p[2], "^own:(.+):\d+$", &m) {
                tag := m[1], items := ["ITS COLOR", "TAKE IT OFF"]
                if Mine().Length > 1
                    items.Push("ANOTHER OF YOUR OWN")
                return RLTDropdown(items, sx, sy, 190, (t) => t = items[1] ? YATagAsk(tag, sx, sy) : t = items[2] ? YAFlagNow(id, tag) : Flags(Mine()), "")
            }
            return RLTDropdown(["TAKE IT OFF"], sx, sy, 150, (t) => YAFlagNow(id, what = "shared" ? "SHARED" : "VAMPIRE"))
        case "sub": return YADropTo(YASubs(), "", (t) => Put("Account|Sub", t), YAV(v, "Account|Sub"), sx, sy)
        case "class": return YAPickClass((t) => Put("Account|Class", t), YAV(v, "Account|Class"), sx, sy)
        case "folder": return YADropTo(YAFolders(YAAll(), YAMade()), (t) => RLTAsk("Name the folder", "", (s) => (f := YAFolderNew(s)) = "" ? 0 : Put("Account|Folder", f), sx, sy, 220), (t) => Put("Account|Folder", t), YAV(v, "Account|Folder"), sx, sy, "NEW FOLDER...")
        case "lookm", "lookg": return LKMenu(id, what = "lookm" ? "mana" : "general", sx, sy)
        case "load": return PRLoad("global", YAV(v, "Account|Profile"))
        case "profile":
            names := []
            for nm in PRList("global")
                PRIsDefault("global", nm) ? 0 : names.Push(nm)
            return YADropTo(names, "", (t) => Put("Account|Profile", t), YAV(v, "Account|Profile"), sx, sy)
        case "flags", "flags+":
            Kind(t) {
                switch t {
                    case "EDICT": YASheetZone("edict", sx, sy)
                    case "SHARED", "✓ SHARED": YAFlagNow(id, "SHARED")
                    case "RACE", "CLASS", "SUBCLASS": YASheetZone(t = "RACE" ? "race" : t = "CLASS" ? "class" : "sub", sx, sy)
                    case "ARTIFACT": Arts()
                    case "WHAT IT'S FOR": Flags(YAOwnFlags)
                    case "GAIA / KHEI": RLTDropdown(["GAIA", "KHEI"], sx, sy, 180, (w) => Put("Account|World", StrLower(w)), YAKhei(v) ? "KHEI" : "GAIA")
                    case "VAMPIRE", "✓ VAMPIRE": YAFlagNow(id, "VAMPIRE")
                    case "YOUR OWN, AGAIN": Flags(Mine())
                    case "WRITE YOUR OWN...": RLTAsk("A tag of your own", "", YAFlagNew.Bind(id), sx, sy, 180)
                }
            }
            items := ["EDICT", "RACE", "CLASS", "SUBCLASS", "ARTIFACT", (YAHasFlag(v, "SHARED") ? "✓ " : "") "SHARED", "WHAT IT'S FOR", "GAIA / KHEI", (YAHasFlag(v, "VAMPIRE") ? "✓ " : "") "VAMPIRE"]
            if Mine().Length
                items.Push("YOUR OWN, AGAIN")
            items.Push("WRITE YOUR OWN...")
            deep := []
            for r in YARaces[YAKhei(v) ? "khei" : "gaia"]
                deep.Push([r, (t) => Put("Account|Race", t)])
            for nm in CLOrder
                if CLClass[nm].tier ~= "^(Base|Super|Ultra|Uber)$"
                    deep.Push([nm, (t) => Put("Account|Class", t)])
                else if CLClass[nm].tier = "Subclass"
                    deep.Push([nm, (t) => Put("Account|Sub", t)])
            for f in YAOwnFlags
                deep.Push([f, (t) => YAFlagNow(id, t)])
            return RLTDropdown(items, sx, sy, 180, Kind, , deep)
        case "flag": return YAFlagNow(id, p[2])
        case "read":
            global YARead := !YARead
            IniWrite(YARead, RLTINI, "Accounts", "Read")
            return YARefresh()
        case "readuse": return YATakeGame()
        case "flagnew": return RLTAsk("A flag of your own", "", YAFlagNew.Bind(id), sx, sy, 180)
        case "delete":
            if MsgBox("Delete " YAName(v) " from your accounts? Its kills, description and counts go with it" (YABankSays(v) = "" ? "" : ", and what's banked on it (" YABankSays(v) ")") (YAV(v, "Account|Ram") = "1" ? ", and it stays in Roblox Account Manager, so it comes back here without them" : "") ".", "Accounts", "YesNo Icon! 0x40000 Owner" RLTMenu.Hwnd) != "Yes"
                return
            try STDelete("accounts", id)
            catch as e
                return PRTip("That didn't work. " e.Message)
            YASideTo("")
            if id = YACurId
                YAPickOn(id)
            YAFresh()
    }
}
YAShowOnly(t) {
    global YAShow := t = "ALL" ? "" : t
    IniWrite(YAShow, RLTINI, "Accounts", "Show"), YARefresh()
}
YAViewNow(t) {
    global YASmall := t = "SMALL"
    IniWrite(t, RLTINI, "Accounts", "View"), RLTScroll["ACCOUNTS"] := RLTScrollGoal["ACCOUNTS"] := 0, YARefresh()
}
YAAskColor(id, sx, sy) {
    if !IsObject(a := YAGet(id))
        return
    cur := YAColor(a.v), items := ["NONE"], nm := cur ? "CUSTOM…" : "NONE"
    for p in YAColors
        items.Push(p[1]), p[2] = cur ? nm := p[1] : 0
    items.Push("CUSTOM…")
    Pick(t) {
        c := 0
        for p in YAColors
            if p[1] = t
                c := p[2]
        if t = "CUSTOM…" && !(c := OBAskColor(cur ? cur : YAColors[1][2], RLTMenu.Hwnd))
            return
        YAChange(id, (v) => YASet(v, "Account|Color", c ? Format("{:06X}", c & 0xFFFFFF) : ""))
    }
    RLTDropdown(items, sx, sy, 160, Pick, nm)
}
YASortNow(t) {
    global YASortBy := t
    IniWrite(t, RLTINI, "Accounts", "Sort"), YARefresh()
}
YAAddNames(text) {
    global YASaid
    n := 0, last := "", typed := YANames(text)
    for nm in typed
        if !IsObject(YAFind(YAAll(), nm)) {
            id := STNewId()
            try YAList.Push({id: id, v: STChange("accounts", id, YAPutIn.Bind(YANew(nm), true))}), n++, last := id
            catch as e
                return PRTip("That wasn't saved. " e.Message)
        }
    if n != 1 && typed.Length
        YASaid := n ? n " accounts added." : "They're all here already."
    YARefresh()
    if n = 1
        YAOpen(last)
}
YAWhat(i, sx, sy) {
    r := YAPlanned[i], items := ["AN ACCOUNT OF ITS OWN", "ONLY SETTINGS"], to := ["new", "none"]
    for a in YAAll()
        items.Push("THE SAME AS " StrUpper(YAName(a.v))), to.Push("have:" a.id)
    for x in YAPlanned
        if x.kind = "bank" || x != r && x.to = "new"
            items.Push("THE SAME AS " StrUpper(x.name) (x.kind = "bank" ? "" : " (PROFILE)")), to.Push(x.kind ":" x.name)
    Pick(t) {
        for k, it in items
            if it = t {
                r.to := to[k]
                break
            }
        if r.to != "new"
            for x in YAPlanned
                if x.to = "profile:" r.name
                    x.to := "new"
        YARefresh()
    }
    RLTDropdown(items, sx, sy, 304, Pick)
}
YAAskText(id, key, title, sx, sy, w := 260, rows := 1) {
    if IsObject(a := YAGet(id))
        RLTAsk(title, YAV(a.v, key), (t) => YAChange(id, (v) => YASet(v, key, rows > 1 ? RTrim(t, " `t`r`n") : YAClean(t, 120))), sx, sy, w, rows)
}
YAAskAlias(id, sx, sy, w) {
    if IsObject(a := YAGet(id))
        RLTAsk("Alias (empty: its build's name)", YAAlias(a.v), (t) => YAChange(id, (v) => YAPutAlias(v, t)), sx, sy, w)
}
YAAskNum(id, what, sx, sy) {
    static keys := Map("day", ["Life|Day", "The day this account is on"], "lives", ["Life|Lives", "Lives"], "chance", ["Life|Chance", "Death chance in %"], "deaths", ["Life|Deaths", "Deaths"]
        , "total", ["Kills|Total", "Kills in all"], "life", ["Kills|Life", "Kills this life"], "best", ["Kills|Best", "Best in one life"], "rolls", ["Roll|Count", "Gacha rolls in all"])
    k := keys[what]
    if !IsObject(a := YAGet(id))
        return
    Done(t) {
        if !YANum(StrReplace(t, "%"), &n)
            return PRTip("That has to be a number.")
        was := YAN(YAGet(id).v, "Kills|Total"), all := KCAll()
        if YAChange(id, (v) => what = "day" ? YASetDay(v, n "") : YASet(v, k[1], n)) && what = "total"
            KCSetAll(all + (n = "" ? 0 : n) - was)
    }
    RLTAsk(k[2], YAV(a.v, k[1]), Done, sx, sy, 200)
}

YAFlagNow(id, f) {
    if !IsObject(a := YAGet(id))
        return
    if f = "BANK" && YAHasFlag(a.v, f) && YABankSays(a.v) != ""
        return PRTip("It still has " YABankSays(a.v) ". On BANK, OUT OF THE BANK takes that off too.")
    YAChange(id, (v) => YAFlagFlip(v, f))
}
YATagOff(z) {
    if !IsObject(a := YAShown()) || !RegExMatch(z, ":(\d+)$", &m) || !(tags := YATagsOf(a.v)).Has(i := Integer(m[1]))
        return
    t := tags[i], keys := Map("edict", "Account|Edict", "race", "Account|Race", "class", "Account|Class", "sub", "Account|Sub")
    if keys.Has(t[3])
        return YAChange(a.id, (v) => YASet(v, keys[t[3]], ""))
    for f in YAFlags(a.v)
        if StrUpper(f) = t[1]
            return YAFlagNow(a.id, f)
}
YAFlagNew(id, text) {
    if (f := YAClean(text, 16)) != "" && IsObject(a := YAGet(id)) && !YAHasFlag(a.v, f)
        YAChange(id, (v) => YAFlagFlip(v, f))
}
YARename(id, text) {
    nm := YANames(text), nm := nm.Length ? nm[1] : ""
    if nm = "" || IsObject(a := YAFind(YAAll(), nm)) && a.id != id
        return PRTip(nm = "" ? "It needs a name." : nm " is already one of your accounts.")
    YAChange(id, (v) => v["Account|Name"] := nm)
}
YADropTo(names, own, done, cur, sx, sy, ownText := "") {
    items := names.Clone()
    if IsObject(own)
        items.Push(ownText)
    items.Push("NONE")
    RLTDropdown(items, sx, sy, 200, (t) => t = "NONE" ? done("") : t = ownText && IsObject(own) ? own(t) : done(t), cur)
}
YAClassList(tier) {
    out := []
    for nm in CLOrder
        if CLClass[nm].tier = tier
            out.Push(nm)
    return out
}
YASubs() {
    return YAClassList("Subclass")
}
YAPickClass(Put, cur, sx, sy) {
    Tier(t) {
        switch t {
            case "NONE": Put("")
            case "HYBRID":
                list := YAHybrids.Clone(), list.Push("ANOTHER PAIR...")
                RLTDropdown(list, sx, sy, 240, (h) => h = "ANOTHER PAIR..." ? First() : Put(h))
            default: RLTDropdown(YAClassList(t), sx, sy, 200, Put, cur)
        }
    }
    First() => RLTDropdown(YAClassList("Super"), sx, sy, 200, Second)
    Second(one) {
        rest := []
        for nm in YAClassList("Super")
            if nm != one
                rest.Push(nm)
        RLTDropdown(rest, sx, sy, 200, (two) => Put(one " + " two))
    }
    deep := []
    for nm in CLOrder
        if CLClass[nm].tier ~= "^(Base|Super|Ultra|Uber)$"
            deep.Push([nm, Put])
    for h in YAHybrids
        deep.Push([h, Put])
    RLTDropdown(["BASE", "SUPER", "ULTRA", "UBER", "HYBRID", "NONE"], sx, sy, 180, Tier, , deep)
}
YASnapsAsk(id, sx, sy) {
    if !IsObject(a := YAGet(id))
        return
    cur := PRSnapsOf(a.v), items := [], have := ""
    for key, sp in SWSpells
        if IsObject(sp.snap) && !sp.cls
            items.Push(sp.name), cur != "-" && PRSnapOn(cur, sp.name) ? have := sp.name : 0
    if !items.Length
        return PRTip("No spell with a snap is known yet: TEACH RLTOOLS: ITEMS (SETUP) first.")
    RLTDropdown(items, sx, sy, 220, (t) => (PRSnapToggle(t, id), SetTimer(() => YASnapsAsk(id, sx, sy), -60)), have)
}
