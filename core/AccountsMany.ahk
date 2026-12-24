global YASel := Map(), YASelAt := "", YAQuiet := false
global RMQ := {list: [], user: "", n: 0, at: 0, seen: 0, id: "", said: ""}

YAPicked() {
    out := []
    if YASel.Count < 2
        return out
    for grp in YAGroups(YAAll(), YAShow, YASortBy, YAMade(), YAOrder())
        for a in grp.items
            if YASel.Has(a.id)
                out.Push(a.id)
    return out.Length > 1 ? out : []
}
YASelClick(id, ctrl := false, shift := false) {
    global YASel, YASelAt, YAId, YASide
    if RLTView() != "ACCOUNTS" || !ctrl && !shift {
        YASel := Map(), YASelAt := id
        return false
    }
    from := YASelAt != "" ? YASelAt : YAId
    if !YASel.Count && from != ""
        YASel[from] := 1
    if shift && from != "" {
        ids := [], i1 := i2 := 0
        for s in YASpots
            if s.kind = "card" {
                ids.Push(s.key)
                if s.key = from
                    i1 := ids.Length
                if s.key = id
                    i2 := ids.Length
            }
        if !ctrl
            YASel := Map()
        if i1 && i2
            loop Abs(i2 - i1) + 1
                YASel[ids[Min(i1, i2) + A_Index - 1]] := 1
        else
            YASel[id] := 1
        YASelAt := from
    } else
        YASel.Has(id) ? YASel.Delete(id) : YASel[id] := 1, YASelAt := id
    if YASel.Count = 1
        for one in YASel.Clone()
            YAId := one, YASel := Map()
    YASide := "", YARefresh()
    return true
}
YAEach(ids, fn) {
    global YAQuiet := true
    try
        for id in ids
            fn(id)
    finally
        YAQuiet := false
    YARefresh()
}
YAManyFolder(sx, sy) {
    ids := YAPicked()
    To(f) => YAEach(ids, (id) => YAChange(id, (v) => YASet(v, "Account|Folder", f)))
    YADropTo(YAFolders(YAAll(), YAMade()), (t) => RLTAsk("Name the folder", "", (s) => (f := YAFolderNew(s)) = "" ? 0 : To(f), sx, sy, 220), To, "", sx, sy, "NEW FOLDER...")
}
YAManyTag(sx, sy) {
    ids := YAPicked(), gaia := khei := 0
    if !ids.Length
        return
    for id in ids
        YAKhei(YAGet(id).v) ? khei++ : gaia++
    Put(key, x) => YAEach(ids, (id) => YAChange(id, (v) => YASet(v, key, x)))
    All(f) {
        for id in ids
            if !YAHasFlag(YAGet(id).v, f)
                return false
        return true
    }
    Flag(f) {
        had := All(f)
        YAEach(ids, (id) => YAHasFlag(YAGet(id).v, f) = had ? YAFlagNow(id, f) : 0)
    }
    Flags(names) {
        items := []
        for f in names
            items.Push((All(f) ? "✓ " : "") f)
        RLTDropdown(items, sx, sy, 210, (t) => Flag(StrReplace(t, "✓ ")))
    }
    mine := []
    for f in YAAllFlags(YAAll())
        if YAFlagKind(f) = "own"
            mine.Push(f)
    Races() {
        out := gaia ? YARaces["gaia"].Clone() : []
        if khei
            out.Push(YARaces["khei"]*)
        return out
    }
    Arts() {
        out := gaia ? YAArts["gaia"].Clone() : []
        if khei
            for f in YAArts["khei"]
                YAIsOneOf(out, f) ? 0 : out.Push(f)
        return out
    }
    Kind(t) {
        switch t := StrReplace(t, "✓ ") {
            case "EDICT": YADropTo(YAEdicts, "", (x) => Put("Account|Edict", x), "", sx, sy)
            case "RACE": YADropTo(Races(), "", (x) => Put("Account|Race", x), "", sx, sy)
            case "CLASS": YAPickClass((x) => Put("Account|Class", x), "", sx, sy)
            case "SUBCLASS": YADropTo(YASubs(), "", (x) => Put("Account|Sub", x), "", sx, sy)
            case "ARTIFACT": Flags(Arts())
            case "SHARED", "VAMPIRE": Flag(t)
            case "WHAT IT'S FOR": Flags(YAOwnFlags)
            case "GAIA / KHEI": RLTDropdown(["GAIA", "KHEI"], sx, sy, 180, (w) => Put("Account|World", StrLower(w)))
            case "YOUR OWN, AGAIN": Flags(mine)
            case "WRITE YOUR OWN...": RLTAsk("A tag for all of them", "", (s) => YAEach(ids, (id) => YAFlagNew(id, s)), sx, sy, 180)
        }
    }
    items := ["EDICT", "RACE", "CLASS", "SUBCLASS", "ARTIFACT", (All("SHARED") ? "✓ " : "") "SHARED", "WHAT IT'S FOR", "GAIA / KHEI", (All("VAMPIRE") ? "✓ " : "") "VAMPIRE"]
    if mine.Length
        items.Push("YOUR OWN, AGAIN")
    items.Push("WRITE YOUR OWN...")
    RLTDropdown(items, sx, sy, 210, Kind)
}

YAInFolder(f) {
    ids := []
    for grp in YAGroups(YAAll(), YAShow, YASortBy, YAMade(), YAOrder())
        if grp.folder = f
            for a in grp.items
                ids.Push(a.id)
    return ids
}
YALaunchMany(ids, user := "", ask := true) {
    if RMQ.list.Length || RMQ.id != ""
        return YALaunchStop("Stopped. What's started already stays open.")
    todo := [], open := away := 0
    for id in ids
        if IsObject(a := YAGet(id))
            RMWindow(a.v) ? open++ : YAV(a.v, "Account|Ram") = "1" ? todo.Push(id) : away++
    if !RMOn()
        return YASideTo("ram")
    if !todo.Length
        return PRTip(open ? "They're all open already." : "None of them is in Roblox Account Manager.")
    if !RMRunning()
        return RMLaunch(todo[1], user)
    if ask && todo.Length > 3 && MsgBox("Launch " todo.Length " accounts, one after the other?", "Accounts", "YesNo Icon? 0x40000 Owner" RLTMenu.Hwnd) != "Yes"
        return
    RMQ.list := todo, RMQ.user := user, RMQ.n := todo.Length, RMQ.id := ""
    YALaunchNext()
    SetTimer YALaunchStep, YALaunchDelay() = "off" ? 500 : 1000
}
YALaunchNext() {
    if !RMQ.list.Length
        return YALaunchStop("")
    RMQ.id := RMQ.list.RemoveAt(1), RMQ.at := A_TickCount, RMQ.seen := 0, a := YAGet(RMQ.id)
    if IsObject(a) && !RMWindow(a.v)
        RMLaunch(RMQ.id, RMQ.user)
    YARefresh()
}
YALaunchDelay() {
    d := IniRead(RLTINI, "Accounts", "LaunchDelay", "")
    return d = "off" || IsInteger(d) && d > 0 && d <= 300 ? d : ""
}
YALaunchDelayName() => (d := YALaunchDelay()) = "" ? "AUTO" : d = "off" ? "OFF" : d " S"
YALaunchDelayAsk(x, y) {
    items := ["AUTO (WHEN THE LAST ONE'S WINDOW IS THERE)", "OFF (ALL AT ONCE)", "+ 5 S AFTER ITS WINDOW", "+ 10 S AFTER ITS WINDOW", "+ 20 S AFTER ITS WINDOW", "+ 30 S AFTER ITS WINDOW", "MY OWN..."]
    RLTDropdown(items, x, y, 330, Pick)
    Put(v) => (IniWrite(v, RLTINI, "Accounts", "LaunchDelay"), RLTMenuOpen() ? RLTRenderMenu() : 0)
    Pick(t) {
        if t = "MY OWN..."
            return RLTAsk("Seconds after its window is there (1 to 300)", IsInteger(YALaunchDelay()) ? YALaunchDelay() : "15"
                , (s) => IsInteger(Trim(s)) && Trim(s) > 0 && Trim(s) <= 300 ? Put(Integer(Trim(s))) : PRTip("That's not 1 to 300 seconds."), x, y, 300)
        Put(t ~= "^AUTO" ? "" : t ~= "^OFF" ? "off" : RegExReplace(t, "\D"))
    }
}
YALaunchStep() {
    if RMQ.id = ""
        return SetTimer(YALaunchStep, 0)
    if !RMRunning()
        return YALaunchStop("Account Manager was closed: stopped.")
    a := YAGet(RMQ.id), t := A_TickCount - RMQ.at
    if !(d := YALaunchDelay()) || !IsObject(a) || !RM.asked.Has(RMQ.id) && !RMWindow(a.v)
        d := 0
    if d = "off"
        return YALaunchNext()
    if IsObject(a) && RMWindow(a.v) && d && !RMQ.seen
        RMQ.seen := A_TickCount
    if !IsObject(a) || RMWindow(a.v) && (!d || A_TickCount - RMQ.seen >= d * 1000) || !RM.asked.Has(RMQ.id) && !RMQ.seen || t > 30000 + d * 1000
        YALaunchNext()
}
YALaunchStop(why) {
    RMQ.list := [], RMQ.id := "", RMQ.n := 0
    SetTimer YALaunchStep, 0
    if why != ""
        PRTip(why)
    YARefresh()
}
YALaunching() => RMQ.id != ""
YALaunchBtn(g, z, how, x, y, w, h, size, label := "LAUNCH", kind := "selected") {
    if YALaunching() && z ~= "^(mlaunch|flaunch:)"
        return YABtn(g, z, "STOP " RMQ.n - RMQ.list.Length " / " RMQ.n, x, y, w, h, , size)
    z := "ya:" z, how := "ya:" how, aw := h > 26 ? 20 : 17, RLTZones[z] := [x, y, w - aw, h], RLTZones[how] := [x + w - aw, y, aw, h]
    RLBox(g, x, y, w, h, RLTHz = z ? "hover" : kind), RLTextFit(g, label, x + 3, y, w - aw - 4, h, size, RL.ink, 1, 8)
    if RLTHz = how
        RLChamfer(g, x + w - aw, y + 3, aw - 3, h - 6, 1, RL.fill)
    RLChamfer(g, x + w - aw - 1, y + 5, 1, h - 10, 0, RL.ink), px := h > 26 ? 2 : 1
    RLPixelArt(g, ["KKKKK", ".KKK.", "..K.."], x + w - aw + (aw - 2 - 5 * px) // 2, y + (h - 3 * px) // 2, px, Map("K", RL.ink))
}

YADrawMany(g, ids, x, y, w, h) {
    YACard(g, x, y, w, h), yy := y + 10
    RLTextFit(g, ids.Length " ACCOUNTS SELECTED", x + 14, yy, w - 28, 28, 18, RL.gold, 0, 11), yy += 36
    most := Min(ids.Length, ids.Length > 10 ? 9 : 10)
    loop most {
        v := YAGet(ids[A_Index]).v
        YADot(g, x + 16, yy + 6, RMWindow(v)), RLTextFit(g, YATitle(v), x + 34, yy, 170, 22, 13, RL.fill, 0, 9), RLTextFit(g, YAUnder(v), x + 206, yy, w - 220, 22, 11, YADim, 0, 8), yy += 23
    }
    if ids.Length > most
        RLText(g, "and " ids.Length - most " more", x + 34, yy, w - 50, 22, 12, YADim, 0), yy += 23
    yy += 12
    YALaunchBtn(g, "mlaunch", "mhow", x + 14, yy, w - 28, 36, 15, "LAUNCH SELECTED"), yy += 44
    YABtn(g, "mfolder", "MOVE TO FOLDER ▾", x + 14, yy, w - 28, 32, , 13), yy += 40
    YABtn(g, "mtag", "APPLY TAG TO ALL ▾", x + 14, yy, w - 28, 32, , 13), yy += 44
    for s in ["Ctrl+click adds one or takes it off.", "Shift+click takes everything in between.", "A plain click: one account again."]
        RLTextFit(g, s, x + 14, yy, w - 28, 18, 11, YADim, 0, 8), yy += 18
}
