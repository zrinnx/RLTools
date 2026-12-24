#Include %A_LineFile%\..\SkillLogic.ahk
global CSWho := "?", CSWas := "", CSPool := [], CSUntil := Map()

CSSaved() => IsObject(a := YACur()) ? YAV(a.v, "Cds|List") : IniRead(RLTINI, "Cooldowns", "Skills", "")
CSSkills() {
    out := []
    for c in CDList
        if c.HasOwnProp("skill") && !c.HasOwnProp("auto")
            out.Push(c.skill)
    return out
}
CSSync() {
    global CSWho, CSWas
    who := YACurId, text := ""
    try text := CSSaved()
    own := CSRead(text), more := [], key := text
    for p in CSPassives(IsObject(a := YACur()) ? a.v : "") {
        has := false
        for k in own
            has := has || k.name = p.name
        if !has
            more.Push(p), key .= "|" p.name
    }
    if who = CSWho && key = CSWas
        return
    for c in CDList
        if c.HasOwnProp("skill")
            CSUntil[CSWho "|" c.skill.name] := c.until
    CSWho := who, CSWas := key
    while CDList.Length > 2 {
        c := CDList.Pop(), RLTOverlayHide(c.ov)
    }
    all := own.Clone(), all.Push(more*)
    for i, k in all {
        if CSPool.Length < i
            CSPool.Push(RLTOverlayNew(true))
        CDList.Push({key: "Skill" i, skill: k, icon: "", letters: CSInitials(k.name), secs: k.secs, ov: CSPool[i]
            , until: CSUntil.Has(who "|" k.name) ? CSUntil[who "|" k.name] : 0})
        if i > own.Length
            CDList[CDList.Length].auto := true
    }
    for c in CDList
        if CDMoving
            RLTOverlayClickThrough(c.ov, false)
    if CDCooling()
        SetTimer RLTP(CDTick), 33
}
CSSave(list) {
    text := CSText(list)
    if IsObject(a := YACur())
        YAChange(a.id, (v) => v["Cds|List"] := text)
    else
        IniWrite text, RLTINI, "Cooldowns", "Skills"
    CSSync(), CDRefresh()
}

CSMenu() {
    PSMouse &x, &y
    CSSync(), a := YACur(), items := [], list := CSSkills()
    for i, k in list
        items.Push(i ". " StrUpper(k.name) "   " CSNum(k.secs) " s   " StrUpper(CSWhere(k)))
    own := list.Length
    for o in CSOwners(IsObject(a) ? a.v : "")
        items.Push("+ " StrUpper(o))
    items.Push("+ OTHER CLASS OR RACE", "+ MY OWN")
    deep := []
    for k in CSAll()
        deep.Push([StrUpper(k.name) "   " CSNum(k.secs) " s   (" StrUpper(k.owner) ")", CSAddNamed.Bind(k.name, k.secs, x, y)])
    RLTDropdown(items, x, y, 360, (t) => CSPick(t, x, y), , deep)
}
CSWhere(k) => CSAuto(k.name) || k.by = "" ? "by its name" : (k.by ~= "^k:" ? "key " : "slot ") CSSlotName(k.by)
CSAddNamed(name, secs, x, y, *) {
    if CSSkills().Length >= CSMax
        return PRTip("Ten skills are the most.")
    CSAdd(name, secs, x, y)
}
CSOwners(v) {
    out := []
    if !IsObject(v)
        return out
    cls := []
    for part in StrSplit(YAV(v, "Account|Class"), "+")
        if CLClass.Has(Trim(part))
            CLPath(Trim(part), "", cls)
    all := [YAV(v, "Account|Race")], i := cls.Length
    while i > 0
        all.Push(cls[i]), i--
    for o in all
        if CSData.Has(o) && !CSIn(out, o)
            out.Push(o)
    return out
}
CSIn(list, x) {
    for y in list
        if y = x
            return true
    return false
}
CSPick(t, x, y) {

    if RegExMatch(t, "^(\d+)\. ", &m)
        return CSOne(Integer(m[1]), x, y)
    if CSSkills().Length >= CSMax
        return PRTip("Ten skills are the most.")
    if t = "+ MY OWN"
        return RLTAsk("ITS NAME", "", (s) => CSClean(s) = "" ? "" : CSAdd(CSClean(s), 10, x, y, true), x, y, 220)
    if t = "+ OTHER CLASS OR RACE" {
        names := []
        for nm in CLOrder
            if CSData.Has(nm)
                names.Push(nm)
        for w in ["gaia", "khei"]
            for nm in YARaces[w]
                if CSData.Has(nm)
                    names.Push(nm)
        names.Push("Other moves")
        return RLTDropdown(names, x, y, 240, (o) => CSFrom(o, x, y))
    }
    for o in CSData
        if "+ " StrUpper(o) = t
            return CSFrom(o, x, y)
}
CSFrom(owner, x, y) {
    items := [], of := CSOf(owner)
    for k in of
        items.Push(StrUpper(k.name) "   " (k.about ? "ABOUT " : "") CSNum(k.secs) " s" (k.note = "" ? "" : "  (" k.note ")"))
    RLTDropdown(items, x, y, 420, (t) => CSChosen(of, items, t, x, y))
}
CSChosen(of, items, t, x, y) {
    for i, s in items
        if s = t
            return CSAdd(of[i].name, of[i].secs, x, y)
}
CSAdd(name, secs, x, y, ask := false) {
    list := CSSkills()
    for i, k in list
        if k.name = name
            return CSOne(i, x, y)
    list.Push({name: name, secs: secs, by: ""}), CSSave(list)
    if ask
        CSSecs(list.Length, x, y, true)
    else if !CSAutoOn || !CSKnown(name)
        CSBy(list.Length, x, y)
}
CSKnown(name) {
    for k in CSAll()
        if k.name = name
            return true
    return false
}
CSOne(i, x, y) {
    list := CSSkills()
    if i > list.Length
        return
    k := list[i], whose := YACurId
    RLTDropdown(["SLOT OR KEY: " StrUpper(CSSlotName(k.by)), "SECONDS: " CSNum(k.secs), "MOVE ONE TO THE RIGHT", "TAKE IT OFF"], x, y, 260, Do)
    Do(t) {
        if YACurId != whose
            return
        if t ~= "^SLOT"
            return CSBy(i, x, y)
        if t ~= "^SECONDS"
            return CSSecs(i, x, y)
        if t = "TAKE IT OFF"
            list.RemoveAt(i), CSSave(list)
        else if i > 1
            list.RemoveAt(i), list.InsertAt(i - 1, k), CSSave(list)
    }
}
CSSecs(i, x, y, thenBy := false) {
    RLTAsk("COOLDOWN IN SECONDS", CSNum(CSSkills()[i].secs), Done, x, y, 220)
    Done(s) {
        s := StrReplace(Trim(s), ",", "."), list := CSSkills()
        if i > list.Length
            return
        if IsNumber(s) && s > 0 && s <= 36000
            list[i].secs := Number(s), CSSave(list)
        else
            PRTip("That's not a number of seconds.")
        if thenBy
            CSBy(i, x, y)
    }
}
CSBy(i, x, y) {
    items := []
    for n in CSSlots()
        items.Push("SLOT " n)
    for n in CSSlots()
        items.Push("SLOT " n " RIGHT CLICK")
    items.Push("A KEY (LIKE DOUBLE JUMP)"), k := CSSkills()[i]
    if CSAuto(k.name)
        return PRTip(k.name " shows by itself: RLTools reads the game's DODGES.")
    PRTip("Which hotbar slot is " k.name " in?")
    RLTDropdown(items, x, y, 260, Do, k.by = "" || k.by ~= "^k:" ? "" : "SLOT " StrUpper(CSSlotName(k.by)))
    Do(t) {
        by := ""
        for j, n in CSSlots()
            by := t = "SLOT " n ? j "" : t = "SLOT " n " RIGHT CLICK" ? j "R" : by
        if by = "" {
            ToolTip "Press the key for " k.name ". Esc: none."
            key := RLTCaptureKey()
            ToolTip()
            if key = -1 || key = ""
                return
            if key ~= "[;~]"
                return PRTip("That key can't be used here.")
            by := "k:" RegExReplace(key, "^[\^!+#~*]+(?=.)")
        }
        list := CSSkills()
        if i <= list.Length
            list[i].by := by, CSSave(list)
    }
}

CSLetters(g, two, argb) {
    static f := Map("A", "010101111101101", "B", "110101110101110", "C", "011100100100011", "D", "110101101101110", "E", "111100110100111", "F", "111100110100100"
        , "G", "011100101101011", "H", "101101111101101", "I", "111010010010111", "J", "001001001101010", "K", "101101110101101", "L", "100100100100111"
        , "M", "101111111101101", "N", "110101101101101", "O", "010101101101010", "P", "110101110100100", "Q", "010101101110011", "R", "110101110101101"
        , "S", "011100010001110", "T", "111010010010010", "U", "101101101101111", "V", "101101101101010", "W", "101101111111101", "X", "101101010101101"
        , "0", "111101101101111", "1", "010110010010111", "2", "111001111100111", "3", "111001111001111", "4", "101101111001001", "5", "111100111001111", "6", "111100111101111", "7", "111001001001001"
        , "8", "111101111101111", "9", "111101111001111"
        , "Y", "101101010010010", "Z", "111001010100111", "?", "110001010000010")
    loop parse StrUpper(two) {
        x0 := StrLen(two) = 1 ? 12 : A_Index = 1 ? 8 : 16, bits := f.Has(A_LoopField) ? f[A_LoopField] : f["?"]
        loop parse bits
            if A_LoopField = "1"
                RLChamfer(g, x0 + Mod(A_Index - 1, 3) * 2, 30 + ((A_Index - 1) // 3) * 2, 2, 2, 0, argb)
    }
}
