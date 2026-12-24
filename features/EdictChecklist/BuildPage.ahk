global BMBuilds := "", BMSel := IniRead(RLTINI, "BuildMaker", "Sel", ""), BMTab := "build", BMBad := 0
BMLoadPrefs()

BMLoadPrefs() {
    global BMPrefsN
    try for line in StrSplit(IniRead(RLTINI, "BuildQuests"), "`n", "`r")
        if RegExMatch(line, "^(\w+)=([01])$", &m)
            BMPrefs[m[1]] := Integer(m[2])
    BMPrefsN++
}
BMPutPref(id, on) {
    global BMPrefsN
    if BMPrefs.Has(id) && id ~= "^(easy|medium|hard)$" {
        for q in BMQuests
            if q.lvl = id && BMPrefs.Has(q.id)
                BMPrefs.Delete(q.id), IniDelete(RLTINI, "BuildQuests", q.id)
    }
    BMPrefs[id] := on, IniWrite(on, RLTINI, "BuildQuests", id), BMPrefsN++
}

BMAll() {
    global BMBuilds, BMBad
    if !IsObject(BMBuilds) {
        BMBuilds := [], BMBad := 0
        for id in STList("builds")
            try BMBuilds.Push({id: id, v: STRead("builds", id)})
            catch
                BMBad++
    }
    return BMBuilds
}
BMFresh() {
    global BMBuilds := "", ECLists := []
}
BMGet(id) {
    for o in BMAll()
        if o.id = id
            return o
    return ""
}
BMCur() {
    if IsObject(o := BMGet(BMSel))
        return o
    return BMAll().Length ? BMAll()[1] : ""
}
BMSelect(id) {
    global BMSel := id
    IniWrite id, RLTINI, "BuildMaker", "Sel"
}
BMAcc(o) => (id := YAV(o.v, "Build|Account")) = "" ? "" : YAGet(id)
BMWho(o) => IsObject(a := BMAcc(o)) ? YAName(a.v) : ""
BMObj(o) {
    a := BMAcc(o), class := IsObject(a) ? YAV(a.v, "Account|Class") : "", race := IsObject(a) ? YAV(a.v, "Account|Race") : ""
    if !o.HasOwnProp("b") || o.at != class "|" race
        o.b := BMRead(o.v, class, race), o.at := class "|" race
    return o.b
}
BMShown(o) => BMTitle(BMObj(o), BMWho(o))
BMState1(o) => o.HasOwnProp("st") && o.st.build == BMObj(o) ? o.st : o.st := BMState(BMObj(o))

BMChange(id, fn) {
    if !IsObject(o := BMGet(id))
        return false
    was := YAV(o.v, "Build|Account")
    try o.v := STChange("builds", id, (v) => (fn(v), ""))
    catch as e {
        PRTip("That wasn't saved. " e.Message)
        return false
    }
    o.DeleteProp("b"), now := YAV(o.v, "Build|Account"), BMName(now)
    if was != now
        BMName(was)
    if IsObject(l := BMListOf(id))
        ECRefresh()
    BMShow()
    return true
}
BMName(acc) {
    if acc = "" || !IsObject(a := YAGet(acc))
        return
    name := ""
    for o in BMAll()
        if YAV(o.v, "Build|Account") = acc {
            name := BMTitle(BMObj(o))
            break
        }
    if YAV(a.v, "Account|Build") == name
        return
    YAChange(acc, (v) => YASet(v, "Account|Build", name))
}
BMPut(id, k, x) => BMChange(id, (v) => v[k] := x)
BMShow() {
    if RLTMenuOpen() && RLTView() = "BUILDS"
        RLTRenderMenu()
}
BMNew(acc, from := "", asIs := false) {
    id := STNewId(), now := IsObject(a := acc = "" ? "" : YAGet(acc)) ? a.v : Map()
    Fill(v) {
        if IsObject(from)
            for k, x in from
                v[k] := x
        v["Build|Account"] := acc
        if !IsObject(from) && (race := YAV(now, "Account|Race")) != ""
            v["Build|Race"] := race
        if !IsObject(from) && (sub := YAV(now, "Account|Sub")) != "" && CLClass.Has(sub)
            v["Build|Sub"] := sub
        if IsObject(from) && !asIs
            v["Build|Name"] := BMTitle(BMRead(from)) " (2)"
    }
    try v := STChange("builds", id, Fill)
    catch as e
        return PRTip("That didn't work. " e.Message)
    BMAll().Push({id: id, v: v}), BMSelect(id), BMName(acc), BMShow()
    return id
}
BMDelete(o) {
    if MsgBox("Delete the build " BMShown(o) "?" (IsObject(BMListOf(o.id)) ? " Its checklist goes too." : "") " This can't be undone.", "Builds", "YesNo Icon! 0x40000 Owner" RLTMenu.Hwnd) != "Yes"
        return
    BMDrop(o)
}
BMDrop(o) {
    global BMBuilds
    try STDelete("builds", o.id)
    catch as e
        return PRTip("That didn't work. " e.Message)
    if IsObject(l := BMListOf(o.id))
        try FileDelete l.file
    BMFresh(), BMName(YAV(o.v, "Build|Account")), ECLoad(), ECRefresh(), BMShow()
}

BMListOf(id) {
    if !ECLists.Length
        ECLoad()
    for l in ECLists
        if l.type = "Build" && l.build = id
            return l
    return ""
}
BMFill(l) {
    if !IsObject(o := BMGet(l.build)) {
        if !l.state.HasOwnProp("build")
            l.state.build := BMRead(Map()), l.state.copies := 0
        return
    }
    l.state.build := BMObj(o), l.state.copies := 0, l.state.goals := [], l.account := YAV(o.v, "Build|Account"), l.title := BMShown(o)
    l.state.silverHave := IsObject(a := BMAcc(o)) && IsInteger(s := YAV(a.v, "Account|Silver")) ? Integer(s) : ""
}
BMMakeList(o) {
    if BMObj(o).cls = ""
        return PRTip("Pick its class first.")
    if !IsObject(l := BMListOf(o.id)) {
        ECCreate("Build", BMShown(o))
        l := ECCur(), l.build := o.id, IniWrite(o.id, l.file, "Checklist", "Build"), BMFill(l), ECSaveState(l)
    }
    for i, x in ECLists
        if x = l
            ECSelect(i)
    ECRefresh()
    return l
}

BMSub() => (n := BMAll().Length) ? n (n = 1 ? " build" : " builds") (BMBad ? "  ·  " BMBad " couldn't be read" : "") : "Plan a whole character: RLTools makes its checklist."
BMDrawHead(g) {
    BMBtn(g, "new", "+ NEW BUILD ▾", RLTWinW - 16 - 142, 56, 142, 28, , 12)
    if BMAll().Length > 1
        BMBtn(g, "all", "SEVERAL AT ONCE", RLTWinW - 22 - 142 - 140, 56, 140, 28, , 12)
}
BMBtn(g, z, label, x, y, w, h, kind := "normal", size := 11, col := 0) {
    RLTZones["bm:" z] := [x, y, w, h]
    RLBox(g, x, y, w, h, RLTHz = "bm:" z ? "hover" : kind), RLTextFit(g, label, x + 3, y, w - 6, h, size, col ? col : RL.ink, 1, 7)
}
BMRender(g, y) {
    x := YALX, w := YALW, y -= 4, all := BMAll()
    if !all.Length {
        for i, s in ["No builds yet.", "+ NEW BUILD: pick an account, then its race, class, Tomeless, snaps,", "edict and the rest. RLTools works out the quickest way there and makes", "one long checklist of it, which changes along when the build does."]
            RLText(g, s, x + 8, y + i * 20, w, 20, i = 1 ? 15 : 12, i = 1 ? RL.gold : YADim, 0)
        y += 110
    }
    cur := BMCur()
    for o in all {
        b := BMObj(o), z := "bm:o:" o.id, hot := RLTHz = z, l := BMListOf(o.id), calc := CLCalc(BMState1(o))
        RLTZones[z] := [x, y, w, 76], YACard(g, x, y, w, 76, o = cur, hot)
        RLTextFit(g, BMShown(o), x + 14, y + 6, w - 130, 24, 15, RL.fill, 0, 9)
        RLTextFit(g, b.cls = "" ? "" : CLNum(calc.silver) " silver", x + w - 124, y + 6, 110, 24, 11, RL.gold, 2, 7)
        what := b.race
        for s in [b.cls, b.super2, b.sub]
            if s != ""
                what .= (what = "" ? "" : "  ·  ") s
        RLTextFit(g, b.cls = "" ? "Pick its class on the right." : what, x + 14, y + 28, w - 28, 20, 12, YADim, 0, 9)
        if IsObject(l)
            ECBar(g, x + 14, y + 52, w - 28, 15, ECPart(l), true)
        else
            RLText(g, "no checklist yet", x + 14, y + 49, w - 28, 18, 11, 0xFF8F7F6E, 0)
        y += 82
    }
    BMDrawSide(g, cur)
    return y + 6
}
BMDrawSide(g, o) {
    x := YAPX, y := 92, w := YAPW, h := RLTH - 108
    YACard(g, x, y, w, h)
    if !IsObject(o)
        return RLText(g, "The open build shows here.", x, y, w, h, 13, YADim)
    b := BMObj(o), RLTextFit(g, BMShown(o), x + 14, y + 8, w - 28, 28, 18, RL.gold, 0, 10), yy := y + 40
    BMBtn(g, "list", IsObject(BMListOf(o.id)) ? "OPEN ITS CHECKLIST" : "MAKE ITS CHECKLIST", x + 14, yy, 230, 28, "selected", 12), BMBtn(g, "more", "MORE ▾", x + w - 82, yy, 68, 28, , 12), yy += 36
    tw := (w - 28 - 8) // 3
    for i, t in [["build", "BUILD"], ["extras", "EXTRAS"], ["route", "ROUTE"]]
        BMBtn(g, "tab:" t[1], t[2], x + 14 + (i - 1) * (tw + 4), yy, tw, 26, BMTab = t[1] ? "selected" : "normal", 12)
    yy += 34
    Row(label, z, val, on := false, vw := 190) {
        RLTextFit(g, label, x + 14, yy, w - 32 - vw, 25, 12, RL.fill, 0, 8)
        BMBtn(g, z, val, x + w - 14 - vw, yy, vw, 25, on ? "selected" : "normal", 12), yy += 29
    }
    Say(text, col := 0xFFD9C7A8) {
        m := ECLines(g, text, w - 28, 12), OBWrapText(g, text, x + 14, yy, w - 28, m.n * 17 + 4, 12, col), yy += m.n * 17 + 6
    }
    switch BMTab {
        case "build": BMDrawBuild(g, o, b, x, w, Row, Say, &yy)
        case "extras": BMDrawExtras(g, o, b, x, w, Row, Say, &yy)
        case "route": BMDrawRoute(g, o, b, x, w, Row, Say, &yy)
    }
}
BMDrawBuild(g, o, b, x, w, Row, Say, &yy) {
    Row("Account", "acc", (who := BMWho(o)) = "" ? "TYPE USERNAME ▾" : who " ▾", who != "")
    Row("Build Name", "name", b.name = "" ? BMTitle(b) : b.name, b.name != "")
    Row("Race", "race", (b.race = "" ? "ANY" : b.race) " ▾", b.race != "")
    Row("Class", "cls", (b.cls = "" ? "PICK ONE" : b.cls) " ▾", b.cls != "")
    if b.cls != "" && CLClass[b.cls].tier = "Super"
        Row("Second super (a hybrid)", "super2", (b.super2 = "" ? "NONE" : b.super2) " ▾", b.super2 != "")
    alt := []
    for c in BMPaths(b)
        if CLClass[c].alt.Length
            alt := CLClass[c].alt
    if alt.Length
        Row("By way of", "via", (b.via = "" ? alt[1] : b.via) " ▾", true)
    need := ""
    for c in BMPaths(b)
        if CLClass[c].tier = "Subclass"
            need := c
    if need = ""
        Row("Subclass", "sub", (b.sub = "" ? "NONE" : b.sub) " ▾", b.sub != "")
    plan := BMClasses(b), by := Map()
    for c in plan
        by[c.cls] := c
    yy += 2, RLHeader(g, "BASE CLASSES", x + 14, yy, w - 28, 12), yy += 24, cw := (w - 28 - 8) // 3
    for i, c in BMBases {
        on := by.Has(c), got := on && !by[c].n, bx := x + 14 + Mod(i - 1, 3) * (cw + 4), by2 := yy + (i - 1) // 3 * 30
        BMBtn(g, "base:" c, StrUpper(c) (got ? " ✓" : ""), bx, by2, cw, 26, on ? "selected" : "normal", 11, got ? RL.green : 0)
    }
    yy += 60
    if b.cls != "" {
        RLHeader(g, "SKILLS YOU BUY", x + 14, yy, w - 28, 12), yy += 24
        for c in plan
            if CLClass[c.cls].tier != "Base"
                Row(c.cls, "sk:" c.cls, (!c.n ? "GOT IT" : c.n = CLClass[c.cls].n ? "ALL " c.n : c.n " OF " CLClass[c.cls].n) " ▾", !!c.n, 110)
    }
    for s in BMWarn(b)
        if yy < RLTH - 50
            Say(s, 0xFFE88A6A)
}
BMDrawExtras(g, o, b, x, w, Row, Say, &yy) {
    Tri(label, k, names := "") {
        n := b.want[k], val := n = 2 ? "GOT IT" : n = 3 ? (k = "Tomeless" ? "CHAOTIC" : "ELDER VAMPIRE") : n ? (k = "Tomeless" ? "ORDERLY" : "YES") : "NO"
        Row(label, "w:" k, val " ▾", !!n, 150)
    }
    Tri("Sigil Helmet", "Helmet"), Tri("Tomeless", "Tomeless"), Tri("Rem's Training", "Rem")
    if b.race = "Azael"
        Row("Gate", "none", "AZAEL: HAS IT", true, 150)
    else
        Tri("Gate (a Rift Gem)", "Gate")
    s := BMSnaps(b), names := ""
    for n in b.snaps
        names .= (names = "" ? "" : ", ") n (b.got.Has(n) ? " ✓" : "")
    Row("Snaps", "snaps", (names = "" ? "NONE" : names) " ▾", names != "", 220)
    if s.soul.Length {
        t := ""
        for n in s.soul
            t .= (t = "" ? "" : ", ") n
        Say("Soul snaps: " t ". They leave you " Round(s.hp * 100) " % of your max health.")
    }
    Tri("Vampire", "Vampire"), Tri("Dragon Speech", "Dragon"), Tri("Prosthetic arm", "Arm")
    Row("Edict", "edict", (b.edict = "" ? "NONE" : b.edict) " ▾", b.edict != "", 150)
    if b.edict != "" {
        Row("GOAL: the tier you want", "tier", "TIER " b.tier " (" BMTiers[b.tier][1] (b.tier = "1" ? " WIPE" : " WIPES") ") ▾", true, 150)
        Row("NOW: its wipes so far" ((nt := BMTierNow(b)) != "" ? " (tier " nt " now)" : " (no tier yet)"), "wipes", b.wipes "", b.wipes > 0, 150)
    }
    Row(b.khei ? "Artifacts" : "Artifact", "art", (!b.arts.Length ? "NONE" : b.arts.Length > 1 ? b.arts.Length " PICKED" : b.arts[1]) " ▾", b.arts.Length > 0, 190)
    Row("Lines of your own", "own", (b.own.Length ? b.own.Length "" : "NONE") " ▾", b.own.Length > 0, 110)
}
BMDrawRoute(g, o, b, x, w, Row, Say, &yy) {
    if b.cls = ""
        return Say("Pick its class first.")
    r := BMRoute1(o), calc := CLCalc(BMState1(o)), mobs := 0
    Row("Your alignment now", "now", b.now = "" ? "GUESS FROM ITS CLASS" : b.now = 0 ? "NEUTRAL" : Abs(b.now) (b.now > 0 ? " ORDERLY" : " CHAOTIC"), b.now != "", 150)
    RLHeader(g, "THE QUICKEST WAY", x + 14, yy, w - 28, 12), yy += 24
    for s in BMWhy(b, r)
        Say(s, A_Index = 1 ? 0xFFFFF8EE : 0xFFD9C7A8)
    line := ""
    for t in r.order
        line .= (line = "" ? "" : ",  then ") t.cls
    if line != ""
        Say(line ".", 0xFF9CCB7E)
    yy += 2, RLHeader(g, "ALL OF IT TAKES", x + 14, yy, w - 28, 12), yy += 24
    for z in calc.zs
        mobs += CLKills(z, 1)
    line := CLNum(calc.silver) " silver" (calc.insight ? ", " CLNum(calc.insight) " Insight" : "")
    for n, k in calc.potions
        line .= ", " CLMany(k, n)
    for n, k in calc.items
        line .= ", " CLMany(k, n)
    Say(line "." (mobs ? " Experience: about " CLMany(mobs, "Zombie Scroom") "." : ""))
    yy += 2, RLHeader(g, "ORDERLY QUESTS YOU DO", x + 14, yy, w - 28, 12), yy += 24, cw := (w - 28 - 8) // 3
    for i, k in ["easy", "medium", "hard"] {
        n := 0, all := 0
        for q in BMQuests
            if q.lvl = k
                all++, n += BMQuestOn(q)
        BMBtn(g, "lvl:" k, StrUpper(k) "  " n " / " all, x + 14 + (i - 1) * (cw + 4), yy, cw, 26, n ? "selected" : "normal", 11)
    }
    yy += 30, BMBtn(g, "quests", "PICK QUESTS MANUALLY ▾", x + 14, yy, w - 28, 26, , 11), yy += 32
    Say("For every build. Easy, medium and hard, and how long things take, are RLTools' own guess.", YADim)
}
BMRoute1(o) {
    b := BMObj(o)
    if !b.HasOwnProp("route") || b.route.n != BMPrefsN
        b.route := {n: BMPrefsN, r: BMRoute(b)}
    return b.route.r
}

BMOpen() {
    global RLTTab := "BUILDS", RLTSearch := ""
    MNSearchShut(), IniWrite(RLTTab, RLTINI, "RLTools", "Tab")
    if RLTMenuOpen()
        RLTRenderMenu()
    else
        RLTToggleMenu()
}
BMOpenOf(l) => (BMSelect(l.build), BMOpen())
BMOfAccount(acc) {
    for o in BMAll()
        if YAV(o.v, "Build|Account") = acc
            return (BMSelect(o.id), BMOpen())
    BMNew(acc), BMOpen()
}

BMZone(z) {
    global BMTab
    WinGetPos &wx, &wy, , , RLTMenu
    r := RLTZones.Has("bm:" z) ? RLTZones["bm:" z] : [0, 0, 0, 0], sx := wx + r[1], sy := wy + r[2] + r[4]
    p := StrSplit(z, ":", , 2), v := p.Length > 1 ? p[2] : "", o := BMCur()
    if p[1] = "new"
        return BMNewAsk(sx - 60, sy)
    if p[1] = "all"
        return BMAtOnce(sx - 120, sy)
    if p[1] = "o"
        return (BMSelect(v), RLTRenderMenu())
    if !IsObject(o)
        return
    b := BMObj(o), id := o.id
    switch p[1] {
        case "tab": BMTab := v, RLTRenderMenu()
        case "list":
            if IsObject(BMMakeList(o))
                LPOpen()
        case "more": return BMMore(o, sx - 90, sy)
        case "acc": return BMAccounts(sx, sy, (acc) => BMPut(id, "Build|Account", acc), BMWho(o))
        case "name": return RLTAsk("Build Name (empty: Edict Race Class Artifact)", b.name, (t) => BMPut(id, "Build|Name", SubStr(Trim(RegExReplace(t, "[\r\n]+", " ")), 1, 40)), sx, sy, 220)
        case "race": return RLTDropdown(["ANY", YARaces["gaia"]*], sx, sy, 200, (t) => BMPut(id, "Build|Race", t = "ANY" ? "" : t), b.race = "" ? "ANY" : b.race)
        case "cls": return ECPickClass(sx - 40, sy, (t) => BMChange(id, BMPutClass.Bind(t)))
        case "super2": return RLTDropdown(["NONE", BMSupers(b.cls)*], sx, sy, 200, (t) => BMPut(id, "Build|Super2", t = "NONE" ? "" : t), b.super2 = "" ? "NONE" : b.super2)
        case "via":
            alt := []
            for c in BMPaths(b)
                if CLClass[c].alt.Length
                    alt := CLClass[c].alt
            return RLTDropdown(alt, sx, sy, 200, (t) => BMPut(id, "Build|Via", t), b.via)
        case "sub": return RLTDropdown(["NONE", YAClassList("Subclass")*], sx, sy, 200, (t) => BMPut(id, "Build|Sub", t = "NONE" ? "" : t), b.sub = "" ? "NONE" : b.sub)
        case "base": return RLTDropdown(["YES, ALL OF IT", "GOT IT", "NO"], sx, sy, 150, (t) => BMChange(id, BMPutBase.Bind(v, t)), "")
        case "sk":
            names := []
            loop CLClass[v].n
                names.InsertAt(1, A_Index = CLClass[v].n ? "ALL " A_Index : A_Index " OF " CLClass[v].n)
            names.Push("GOT IT", "WHAT IT NEEDS")
            return RLTDropdown(names, sx, sy, 150, (t) => BMChange(id, (m) => YASet(m, "Skills|" v, t = "WHAT IT NEEDS" ? "" : t = "GOT IT" ? "0" : RegExReplace(t, "^ALL | OF .*$"))), "")
        case "w":
            names := v = "Tomeless" ? ["ORDERLY", "CHAOTIC", "GOT IT", "NO"] : v = "Vampire" ? ["YES", "ELDER VAMPIRE", "GOT IT", "NO"] : ["YES", "GOT IT", "NO"]
            return RLTDropdown(names, sx, sy, 150, (t) => BMPut(id, "Want|" v, t = "NO" ? "0" : t = "GOT IT" ? "2" : t ~= "^(CHAOTIC|ELDER)" ? "3" : "1"), "")
        case "snaps": return BMSnapsAsk(id, sx, sy)
        case "edict": return RLTDropdown(["NONE", "Seer", "Healer", "Blademaster"], sx, sy, 150, (t) => BMChange(id, BMPutEdict.Bind(t, IsObject(a := BMAcc(o)) ? YAV(a.v, "Account|Edict") : "")), b.edict = "" ? "NONE" : b.edict)
        case "tier":
            names := []
            for t in b.edict = "Blademaster" ? ["1", "1.5", "2", "3"] : ["1", "2", "3"]
                names.Push("TIER " t ": " CLMany(BMTiers[t][1], "wipe"))
            return RLTDropdown(names, sx, sy, 170, (t) => BMPut(id, "Edict|Tier", RegExReplace(t, "^TIER |:.*$")), "")
        case "wipes": return RLTAsk("How many wipes does the edict have already? (0 - 10)", b.wipes, (t) => IsInteger(t := Trim(t)) && t >= 0 && t <= 10 ? BMPut(id, "Edict|Wipes", Integer(t) "") : 0, sx, sy)
        case "art":
            names := ["NONE", (b.khei ? CLKheiArtifacts : CLArtifacts)*]
            return RLTDropdown(names, sx, sy, 200, (t) => BMPut(id, "Art|List", t = "NONE" ? "" : b.khei ? ECInOut(b.arts, t) : t), b.arts.Length ? b.arts[1] : "NONE")
        case "own":
            names := ["+ ADD ONE..."]
            for s in b.own
                names.Push("✕ " s)
            return RLTDropdown(names, sx - 150, sy, 260, (t) => t = names[1] ? RLTAsk("A line for its checklist", "", (s) => Trim(s := StrReplace(RegExReplace(s, "[\r\n]+", " "), ";", ",")) = "" ? 0 : BMPut(id, "Own|List", ECInOut(b.own, Trim(s))), sx - 150, sy, 260)
                : BMPut(id, "Own|List", ECInOut(b.own, SubStr(t, 3))), "")
        case "now": return RLTAsk("Its Orderly when you start: 10 = 10 Orderly, -20 = 20 Chaotic, empty = from its class", b.now, (t) => (t := Trim(t)) = "" || IsInteger(t) && Abs(t) <= 300 ? BMPut(id, "Build|Now", t) : 0, sx, sy, 300)
        case "lvl":
            on := 0
            for q in BMQuests
                if q.lvl = v && BMQuestOn(q)
                    on := 1
            BMPutPref(v, !on), ECRefresh(), RLTRenderMenu()
        case "quests": return BMQuestsAsk(sx, sy)
    }
}
BMAtOnce(sx, sy, picked := "") {
    have := []
    for o in BMAll()
        if IsObject(l := BMListOf(o.id)) && ECPart(l) < 1
            have.Push({o: o, l: l})
    if have.Length < 2
        return PRTip("Make the checklists of two or more builds first (MAKE ITS CHECKLIST on each build).")
    if have.Length = 2 && !IsObject(picked)
        return BMAtOnceMake([have[1].l, have[2].l])
    if !IsObject(picked)
        picked := Map()
    items := [], n := 0
    for h in have
        items.Push((picked.Has(h.l.id) ? "✓ " : "") A_Index ". " BMShown(h.o)), n += picked.Has(h.l.id)
    items.Push(n >= 2 ? "MAKE ONE LIST OF THESE " n : "TICK TWO OR MORE")
    Pick(t) {
        if InStr(t, "MAKE ONE LIST") = 1 {
            ls := []
            for h in have
                picked.Has(h.l.id) ? ls.Push(h.l) : 0
            return BMAtOnceMake(ls)
        }
        if RegExMatch(t, "^(?:✓ )?(\d+)\. ", &m) && have.Has(i := Integer(m[1]))
            id := have[i].l.id, picked.Has(id) ? picked.Delete(id) : picked[id] := 1
        SetTimer(() => BMAtOnce(sx, sy, picked), -1)
    }
    RLTDropdown(items, sx, sy, 300, Pick, "")
}
BMAtOnceMake(ls) {
    ids := [], title := ""
    for l in ls
        ids.Push(l.id), title .= (title = "" ? "" : " + ") l.title
    Key(refs) {
        s := []
        for r in refs
            s.Push(r "")
        t := ""
        for r in s
            t .= r ","
        return Sort(t, "D,")
    }
    want := Key(ids)
    for i, l in ECLists
        if l.type = "Together" && l.HasOwnProp("refs") && Key(l.refs) = want
            return (ECSelect(i), LPOpen())
    ECCreate("Together", SubStr(title, 1, 60)), l := ECCur(), l.refs := ids, l.build := "all", IniWrite("all", l.file, "Checklist", "Build"), ECSaveState(l), ECSelect(ECSel), LPOpen()
}
BMPutClass(t, v) {
    v["Build|Class"] := t
    for k in ["Build|Via", "Build|Super2"]
        YASet(v, k, "")
    for k in v.Clone()
        if SubStr(k, 1, 7) = "Skills|" && !BMHas(BMBases, SubStr(k, 8)) && v[k] != "0"
            v.Delete(k)
}
BMPutEdict(t, now, v) {
    v["Edict|Name"] := t = "NONE" ? "" : t
    if now != "" && InStr(t, now) = 1 && !v.Has("Edict|Wipes")
        v["Edict|Wipes"] := "1"
}
BMPutBase(c, t, v) {
    YASet(v, "Skills|" c, ""), v["Base|" c] := t = "NO" ? "0" : t = "GOT IT" ? "2" : "1"
}
BMSupers(but) {
    out := []
    for c in CLOrder
        if CLClass[c].tier = "Super" && c != but
            out.Push(c)
    return out
}
BMAccounts(sx, sy, then, cur, first := "") {
    at := Map(), s := ""
    for a in YAAll()
        at[n := YAName(a.v)] := a.id, s .= (s = "" ? "" : "`n") n
    names := ["NO ACCOUNT"]
    if first != ""
        names.InsertAt(1, first)
    if s != ""
        names.Push(StrSplit(Sort(s), "`n")*)
    RLTDropdown(names, sx, sy, 220, (t) => then(first != "" && t = first ? first : at.Has(t) ? at[t] : ""), cur = "" ? "NO ACCOUNT" : cur)
}
BMNewAsk(sx, sy) => BMAccounts(sx, sy, (acc) => acc = "FROM A COPIED CODE" ? BMPaste() : BMNew(acc), "", "FROM A COPIED CODE")
BMPaste() {
    if !IsObject(v := BMFromCode(A_Clipboard))
        return PRTip("There's no whole build code copied. It starts with RLB1- : copy all of it, then try again.")
    if id := BMNew("", v, true)
        PRTip("Added. Pick its account on the right if it's for one of yours.")
}
BMCopyCode(o) {
    A_Clipboard := code := BMCode(o.v)
    PRTip("The build's code is copied (" StrLen(code) " characters): paste it anywhere. + NEW BUILD > FROM A COPIED CODE reads it. It says nothing about your account.")
}
BMMore(o, sx, sy) {
    names := ["COPY IT (TO COMPARE)", "SHARE IT AS A CODE", "DELETE IT..."]
    if IsObject(BMListOf(o.id))
        names.InsertAt(2, "SHOW ITS CHECKLIST AT THE EDGE")
    RLTDropdown(names, sx, sy, 240, (t) => InStr(t, "SHARE") ? BMCopyCode(o) : InStr(t, "COPY") ? BMNew(YAV(o.v, "Build|Account"), o.v) : InStr(t, "SHOW") ? (BMMakeList(o), ECOpen()) : BMDelete(o), "")
}
BMSnapsAsk(id, sx, sy) {
    b := BMObj(BMGet(id)), names := []
    for s in BMSnapList
        names.Push((BMHas(b.snaps, s) ? b.got.Has(s) ? "GOT IT: " : "YES: " : "") s)
    RLTDropdown(names, sx, sy, 200, Picked, "")
    Picked(t) {
        s := RegExReplace(t, "^(GOT IT|YES): "), list := ""
        for n in b.snaps
            if n != s
                list .= (list = "" ? "" : ";") n (b.got.Has(n) ? "=2" : "")
            else if !b.got.Has(n)
                list .= (list = "" ? "" : ";") n "=2"
        if !BMHas(b.snaps, s)
            list .= (list = "" ? "" : ";") s
        BMPut(id, "Snaps|List", list = "" ? "NONE" : list)
    }
}
BMQuestsAsk(sx, sy) {
    names := [], at := Map()
    for lvl in ["easy", "medium", "hard"]
        for q in BMQuests
            if q.lvl = lvl
                names.Push(n := (BMQuestOn(q) ? "YES: " : "NO: ") q.name " (" q.o ", " q.lvl ")"), at[n] := q
    RLTDropdown(names, sx, sy, 290, (t) => (BMPutPref(at[t].id, !BMQuestOn(at[t])), ECRefresh(), BMShow()), "")
}
