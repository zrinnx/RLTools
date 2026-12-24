#Include %A_LineFile%\..\EdictLogic.ahk
#Include %A_LineFile%\..\TogetherLogic.ahk
#Include %A_LineFile%\..\ListEdge.ahk
#Include %A_LineFile%\..\ListPage.ahk
#Include %A_LineFile%\..\BuildPage.ahk

global ECDirBase := RegExReplace(A_LineFile, "\\[^\\]+$")
global ECDir := ECDirBase "\checklists", ECIcon := ECDirBase "\blademaster.png"
global ECEnabled := IniRead(RLTINI, "Features", "EdictChecklist", 0) = 1
global ECShown := IniRead(RLTINI, "EdictChecklist", "Shown", 1) = 1
global ECSz := RZSaved("List", 440, 600, 440, 380), ECW := ECSz[1], ECH := ECSz[2], ECSmall := 56, ECTop := 100
global ECWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x0A000000", "Checklists")
ECWin.BackColor := "2A1F14", ECWin.MarginX := 0, ECWin.MarginY := 0
global ECPic := ECWin.AddPicture("x0 y0 w" ECW " h" ECH " +0xE")
global ECBarAt := "", ECZones := Map(), ECHz := "", ECLists := [], ECSel := 1, ECRowScroll := 0, ECOpenSpells := false
global ECMsg := "", ECContentH := 0, ECListTop := 176
global ECPage := IniRead(RLTINI, "EdictChecklist", "Page", "steps"), ECWho := "", ECOpenStep := "", ECShowDone := true
OnMessage(0x201, RLTP(PSMsg(ECDown)))
OnMessage(0x200, RLTP(PSMsg(ECMove)))
OnMessage(0x20A, RLTP(PSMsg(ECWheel)))
OnMessage(0x232, RLTP(ECMoved))

ECIsOn() => ECEnabled
ECEnable() {
    global ECEnabled := true
    SetTimer(RLTP(ELBack), -1000)
}
ECDisable() {
    global ECEnabled := false
    ECWin.Hide()
}
ECExtras() => [{zone: "x:EdictChecklist:open", label: "OPEN"}]
ECExtra(action) {
    if action = "open"
        ECOpen()
}
ECBlurb() {
    if !ECLists.Length
        ECLoad()
    if !ECLists.Length
        return "Edicts, classes and your own, with the maths."
    l := ECCur()
    return ECLists.Length " checklist" (ECLists.Length = 1 ? "" : "s") " · " l.title ": " Floor(ECPart(l) * 100 + 0.0001) " %"
}

ECLoad() {
    global ECLists := [], ECSel
    names := ""
    loop files ECDir "\*.ini"
        names .= A_LoopFileFullPath "`n"
    for f in StrSplit(Sort(RTrim(names, "`n")), "`n") {
        if f = ""
            continue
        st := {checked: Map(), tally: Map(), spells: [], goals: []}
        try for line in StrSplit(IniRead(f, "Checked"), "`n", "`r")
            if RegExMatch(line, "^(\w+)=1$", &m)
                st.checked[StrReplace(m[1], "_Florist_", "_Druid_")] := 1
        try for line in StrSplit(IniRead(f, "Tally"), "`n", "`r")
            if RegExMatch(line, "^(\w+)=(\d+)$", &m)
                st.tally[StrReplace(m[1], "_Florist_", "_Druid_")] := Integer(m[2])
        try for line in StrSplit(IniRead(f, "Spells"), "`n", "`r")
            if RegExMatch(line, "^\d+=(.+)$", &m)
                st.spells.Push(m[1])
        try for line in StrSplit(IniRead(f, "Goals"), "`n", "`r")
            if RegExMatch(line, "^(\d+)=(.+)$", &m) && IsObject(goal := CLUnpack(Integer(m[1]), StrReplace(m[2], "Florist", "Druid")))
                st.goals.Push(goal)
        if (type := IniRead(f, "Checklist", "Type", "")) = ""
            continue
        if (id := IniRead(f, "Checklist", "ID", "")) = ""
            IniWrite id := ECOldId(f), f, "Checklist", "ID"
        refs := []
        try for line in StrSplit(IniRead(f, "Refs"), "`n", "`r")
            refs.Push(RegExReplace(line, "^\d+="))
        ECLists.Push({id: id, file: f, title: IniRead(f, "Checklist", "Title", type), type: type, state: st, account: IniRead(f, "Checklist", "Account", ""), build: IniRead(f, "Checklist", "Build", ""), refs: refs})
    }
    for l in ECLists
        if l.type = "Build"
            BMFill(l)
    sel := IniRead(RLTINI, "EdictChecklist", "Sel", "")
    ECSel := 1
    for i, l in ECLists
        if l.file = sel
            ECSel := i
}

ECOldId(f) => "checklist-" RegExReplace(f, "i)^.*\\|\.ini$")

ECImport(src, oldName := "") {
    text := ""
    try text := SHRead(src)
    if SHValue(text, "Checklist", "Type") = ""
        return ""
    id := SHValue(text, "Checklist", "ID"), title := SHValue(text, "Checklist", "Title"), ECLoad()
    if id = ""
        id := oldName ~= "^\d{14,}" ? ECOldId(oldName) : RLTNewId("checklist"), text := SHPut(text, "Checklist", "ID", id)
    for l in ECLists
        if l.id = id {
            if SHSame(mine := SHRead(l.file), text)
                return "same"
            if !SHAskSame("checklist", l.title, SHValue(mine, "Checklist", "Changed"), SHValue(text, "Checklist", "Changed"))
                return "kept"
            SHWrite(l.file, text), ECLoad(), ECRefresh()
            return "updated"
        }
    DirCreate ECDir
    f := ECDir "\" (oldName ~= "^\d{14,}" ? RegExReplace(oldName, "i)\.ini$") : A_Now A_MSec) ".ini"
    while FileExist(f)
        f := ECDir "\" A_Now A_MSec Random(10, 99) ".ini"
    SHWrite(f, text), ECLoad(), ECRefresh()
    return "new"
}
ECImportPick() {
    f := FileSelect(1, A_Desktop, "Import a checklist", "RLTools checklist (*.ini; *.zip)")
    if f != ""
        SHImportAny(f)
}
ECExport(l) {
    f := FileSelect("S16", A_Desktop "\" PRSafeName(l.title) ".ini", "Export " l.title, "RLTools checklist (*.ini)")
    if f = ""
        return
    f := f ~= "i)\.ini$" ? f : f ".ini"
    try FileCopy(l.file, f, 1), PRTip("Exported " l.title ".")
    catch
        PRTip("Export failed.")
}

ECGripTag(l, id) => RegExReplace(l.file, "^.*\\") "|" id
ECGripTagOf(l, it) => it.HasOwnProp("hits") ? ECGripTag(ECRefs(l)[it.hits[1].l].l, it.hits[1].id) : ECGripTag(l, it.id)
ECGripLink(l, it) {
    if KCGet("TempFor", "") = ECGripTag(l, it.id) && KCOn("TempOn")
        return KCLinkEnd()
    if ECAutoTag = ECGripTag(l, it.id)
        ECAutoSet("")
    KCLink(ECGripTag(l, it.id), CLT(l.state, it.id))
}
ECGripCount(tag, n) {
    if !ECLists.Length
        ECLoad()
    p := StrSplit(tag, "|")
    for l in ECLists
        if RegExReplace(l.file, "^.*\\") = p[1]
            for it in ECItems(l.type, l.state)
                if it.id = p[2] && it.max {
                    CLPut(l.state, it.id, n), ECSaveState(l), ECRefresh()
                    return {n: CLT(l.state, it.id), max: it.max, title: l.title}
                }
    return ""
}

ECCur() => ECLists.Length ? ECLists[Min(ECSel, ECLists.Length)] : ""
ECById(id) {
    for l in ECLists
        if l.HasOwnProp("id") && l.id = id
            return l
    return ""
}
ECCustom(l) => l.type = "Custom" || l.type = "Build"
ECRefs(l) {
    out := []
    for id in l.refs
        if IsObject(o := ECById(id)) && o.type != "Together"
            out.Push({title: ECWhose(o) = "" ? o.title : ECWhose(o), type: o.type, state: o.state, l: o})
    return out
}
ECWhose(l) => l.HasOwnProp("account") && l.account != "" && IsObject(a := YAGet(l.account)) ? YAName(a.v) : ""
ECRows(l) {
    if l.type = "Build"
        BMFill(l)
    if l.type != "Together"
        return TGListRows(l)
    refs := ECRefs(l), rows := TGRows(refs), l.state := TGState(refs, rows)
    return rows
}
ECPart(l) {
    if l.type != "Together"
        return ECShare(ECCustom(l) ? "Custom" : l.type, l.state)
    sum := 0, refs := ECRefs(l)
    for r in refs
        sum += ECPart(r.l)
    return refs.Length ? sum / refs.Length : 0
}
ECRow(l, id) {
    for it in ECRows(l)
        if it.id = id
            return it
    return ""
}

ECSaveState(l) {
    if l.type = "Together" {
        try IniDelete l.file, "Refs"
        for i, id in l.refs
            IniWrite id, l.file, "Refs", i
        return IniWrite(A_NowUTC, l.file, "Checklist", "Changed")
    }
    for sec in ["Checked", "Tally", "Spells", "Goals"]
        try IniDelete l.file, sec
    for id in l.state.checked
        IniWrite 1, l.file, "Checked", id
    for id, n in l.state.tally
        IniWrite n, l.file, "Tally", id
    for i, n in l.state.spells
        IniWrite n, l.file, "Spells", i
    if l.type != "Build"
        for goal in l.state.goals
            IniWrite CLPack(goal), l.file, "Goals", goal.gid
    else
        IniWrite l.title, l.file, "Checklist", "Title"
    IniWrite A_NowUTC, l.file, "Checklist", "Changed"
}

ECSelect(i) {
    global ECSel := Max(1, Min(i, ECLists.Length)), ECRowScroll := 0, ECOpenSpells := false
    if ECLists.Length
        IniWrite ECLists[ECSel].file, RLTINI, "EdictChecklist", "Sel"
}

ECNew(x, y) => RLTDropdown(["Seer", "Healer", "Blademaster", "GET A CLASS", "A HYBRID (TWO SUPERS)", "GRIP ACCOUNTS", "TWO NECROMANCERS", "MY OWN", (ECLists.Length > 1 ? ["SEVERAL LISTS AT ONCE", "IMPORT ONE..."] : ["IMPORT ONE..."])*], x, y, 200, ECNewPicked.Bind(x, y), "")
ECMore(x, y) => RLTDropdown(["WHOSE IT IS...", "RENAME...", "COPY IT", "EXPORT IT...", "DELETE IT..."], x, y, 160, ECMorePicked.Bind(x, y), "")
ECMorePicked(x, y, t) {
    if !IsObject(l := ECCur())
        return
    if l.type = "Build" && t ~= "^(WHOSE|RENAME|COPY)"
        return BMOpenOf(l)
    switch t {
        case "WHOSE IT IS...": return ECWhoseAsk(l, x, y)
        case "RENAME...": return RLTAsk("Its name", l.title, (s) => Trim(s) = "" ? 0 : (IniWrite(l.title := Trim(s), l.file, "Checklist", "Title"), ECRefresh()), x, y, 220)
        case "COPY IT":
            f := ECDir "\" A_Now Format("{:03}", A_MSec) ".ini", FileCopy(l.file, f)
            IniWrite RLTNewId("checklist"), f, "Checklist", "ID"
            IniWrite l.title " (2)", f, "Checklist", "Title"
            ECLoad(), ECSelect(ECLists.Length), ECRefresh()
        case "EXPORT IT...": return ECExport(l)
        case "DELETE IT...": return ECDelete()
    }
}
ECWhoseAsk(l, x, y) {
    at := Map(), names := ["NOBODY'S"], s := ""
    for a in YAAll()
        at[n := YAName(a.v)] := a.id, s .= (s = "" ? "" : "`n") n
    if s = ""
        return PRTip("You have no accounts yet: + ADD on ACCOUNTS.")
    names.Push(StrSplit(Sort(s), "`n")*)
    Put(t) {
        l.account := at.Has(t) ? at[t] : "", IniWrite(l.account, l.file, "Checklist", "Account")
        if l.type = "Custom" && l.account != "" && (got := ECGot(l, YAV(YAGet(l.account).v, "Account|Class"))) != ""
            PRTip(t " has " got " already: that counts as done here.")
        ECSaveState(l), ECRefresh()
    }
    RLTDropdown(names, x, y, 220, Put, ECWhose(l) = "" ? "NOBODY'S" : ECWhose(l))
}
ECGot(l, class) {
    said := ""
    for goal in l.state.goals
        if goal.kind = "class"
            for cls in CLPath(goal.cls, goal.via)
                if cls != goal.cls && goal.sk.Has(cls) && goal.sk[cls]
                    for c in StrSplit(class, " + ")
                        if c = cls
                            CLSetSkills(goal, cls, 0), said := cls
    return said
}
ECGripNew(x, y, n := 10) {
    names := [], at := Map()
    for way in CLGripWays()
        names.Push(s := CLGripText(way)), at[s] := way
    RLTDropdown(names, x, y, 460, (t) => RLTAsk("For how many accounts?", n, (k) => IsInteger(k := Trim(k)) && k > 0 ? ECCreate("Custom", "Grip accounts", at[t][3], Min(999, Integer(k))) : 0, x, y), "")
}
ECHybrid(x, y) {
    names := YAHybrids.Clone(), names.Push("ANOTHER PAIR...")
    RLTDropdown(names, x, y, 280, Pick, "")
    Pick(t) {
        if t = "ANOTHER PAIR..."
            return RLTDropdown(BMSupers(""), x, y, 240, (a) => RLTDropdown(BMSupers(a), x, y, 240, (b) => Make(a, b), ""), "")
        two := StrSplit(t, " + "), Make(two[1], two[2])
    }
    Make(a, b) {
        id := BMNew("")
        if !IsObject(BMGet(id))
            return
        BMChange(id, BMPutClass.Bind(a)), BMPut(id, "Build|Super2", b), BMMakeList(BMGet(id))
        PRTip("Its base classes, Tomeless and the rest: BUILDS.")
    }
}
ECNewPicked(x, y, t) {
    if t = "A HYBRID (TWO SUPERS)"
        return ECHybrid(x, y)
    if t = "GRIP ACCOUNTS"
        return ECGripNew(x, y)
    if t = "IMPORT ONE..."
        return ECImportPick()
    if t = "SEVERAL LISTS AT ONCE"
        return RLTAsk("Name the new checklist", "All at once", (title) => (ECCreate("Together", title), ECPagePut("setup")))
    if t = "GET A CLASS"
        return ECPickClass(x, y, (cls) => RLTAsk("Name the new checklist", cls, (title) => ECCreate("Custom", title, [CLNewGoal(cls)])))
    if t = "TWO NECROMANCERS"
        return RLTAsk("Name the new checklist", "Two necromancers", (title) => ECCreate("Custom", title, ECNecroGoals()))
    if t = "MY OWN"
        return RLTAsk("Name the new checklist", "My checklist", ECCreate.Bind("Custom"))
    RLTAsk("Name the new " t " checklist", t " edict", ECCreate.Bind(t))
}
ECPickClass(x, y, then) {
    deep := []
    for w in CLWeapons()
        for t in CLList(w)
            deep.Push([t, (t) => then(RegExReplace(t, "  \(\w+\)$"))])
    RLTDropdown(CLWeapons(), x, y, 260, (w) => RLTDropdown(CLList(w), x, y, 260, (t) => then(RegExReplace(t, "  \(\w+\)$")), ""), "", deep)
}

ECInOut(list, t) {
    s := "", had := false
    for v in list
        v = t ? had := true : s .= (s = "" ? "" : ";") v
    return had ? s : s (s = "" ? "" : ";") t
}
ECNecroGoals() {
    a := CLNewGoal("Master Necromancer"), a.keep := 50, a.who := "Blacksmith necro"
    b := CLNewGoal("Blacksmith"), b.who := a.who
    c := CLNewGoal("Worm Prophet"), c.keep := 50, c.who := "Worm Prophet"
    return [a, b, c]
}

ECPagePut(page) {
    global ECPage := page, ECRowScroll := 0
    ECRefresh()
}
ECCreate(type, title, goals := "", accounts := 0) {
    DirCreate ECDir
    f := ECDir "\" A_Now Format("{:03}", A_MSec) ".ini"
    FileAppend "", f, "UTF-16"
    IniWrite Trim(title) = "" ? (type ~= "^(Custom|Build|Together)$" ? "My checklist" : type " edict") : Trim(title), f, "Checklist", "Title"
    IniWrite type, f, "Checklist", "Type"
    IniWrite RLTNewId("checklist"), f, "Checklist", "ID"
    IniWrite A_NowUTC, f, "Checklist", "Changed"
    ECLoad()
    for i, l in ECLists
        if l.file = f {
            ECSelect(i)
            if IsObject(goals) {
                for goal in goals
                    CLAddGoal(l.state, goal)
                if accounts
                    l.state.tally["ac"] := accounts, l.state.tally["gear"] := 0
                ECSaveState(l)
            }
        }
    ECRefresh()
}

ECDelete() {
    l := ECCur()
    if !IsObject(l)
        return
    if MsgBox("Delete the checklist " l.title "? This can't be undone.", "Checklists", "YesNo Icon! 0x40000 Owner" ECWin.Hwnd) != "Yes"
        return
    try FileDelete l.file
    i := ECSel
    ECLoad()
    ECSelect(i)
    ECRefresh()
}

ECOpen() {
    if !ECEnabled
        ECEnable(), IniWrite(1, RLTINI, "Features", "EdictChecklist")
    ECLoad(), ELStart()
    if EL.side != ""
        return DllCall("IsWindowVisible", "ptr", ECWin.Hwnd) ? (EL.open ? ECRender() : ELSlide(true)) : ELShow(true)
    x := IniRead(RLTINI, "EdictChecklist", "X", ""), y := IniRead(RLTINI, "EdictChecklist", "Y", "")
    if x = "" {
        WinGetPos &mx, &my, &mw, , RLTMenu
        x := mx + mw + 8, y := my
    }
    ECPlace(x, y), RLTKeepIn(ECWin.Hwnd)
    RLTFront(ECWin)
}

ECSized(w, h) {
    global ECW := w, ECH := h
}
ECPlace(x, y) {
    w := ECShown ? ECW : ECSmall, h := ECShown ? ECH : ECSmall
    ECWin.Show("x" x " y" y " w" w " h" h)
    PSRgn(ECWin.Hwnd, RLRgn(0, 0, w, h))
    SetTimer RLTP(ECHoverWatch), 120
    ECRender()
}

ECToggle() {
    if EL.side != "" && EL.open && DllCall("IsWindowVisible", "ptr", ECWin.Hwnd)
        ELSlide(false)
    else if EL.side = "" && DllCall("IsWindowVisible", "ptr", ECWin.Hwnd)
        ECWin.Hide()
    else
        ECOpen()
}
ECDock() {
    if EL.side != "" || !EL.on
        return
    global ECShown := true
    IniWrite 1, RLTINI, "EdictChecklist", "Shown"
    WinGetPos &x, &y, &w, &h, ECWin
    EDArea(x + w // 2, y + h // 2, &l, &t, &r, &b)
    side := x + w // 2 - l < r - x - w // 2 ? "L" : "R"
    IniWrite (side = "L" ? l + 10 : r - 10) "," (y + h // 2) "," side, RLTINI, "EdictChecklist", "EdgeAt"
    EL.side := side, EL.x := side = "L" ? l + 10 : r - 10, EL.y := y + h // 2, EL.open := false, EL.s := 0.0
    ELShow()
}
ECToggleShown() {
    global ECShown := !ECShown
    IniWrite ECShown ? 1 : 0, RLTINI, "EdictChecklist", "Shown"
    WinGetPos &x, &y, , , ECWin
    ECPlace(x, y)
}

ECRefresh() {
    if DllCall("IsWindowVisible", "ptr", ECWin.Hwnd)
        ECRender()
    if RLTMenuOpen()
        RLTRenderMenu()
}

ECIconBtn(g, x, y) {
    ECZones["toggle"] := [x, y, 40, 40]
    RLBox(g, x, y, 40, 40, ECHz = "toggle" ? "hover" : "normal")
    BOPicSize(ECIcon, &iw, &ih)
    if iw {
        h := 32, w := Round(iw * h / ih)
        DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 7)
        BODrawPic(g, ECIcon, x + (40 - w) // 2, y + 4, w, h, ECShown ? 100 : 35)
        DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5)
    }
    if !ECShown {
        pen := 0
        DllCall("gdiplus\GdipCreatePen1", "uint", RLCol(RL.ink), "float", 3, "int", 2, "ptr*", &pen)
        DllCall("gdiplus\GdipDrawLine", "ptr", g, "ptr", pen, "float", x + 6, "float", y + 34, "float", x + 34, "float", y + 6)
        DllCall("gdiplus\GdipDeletePen", "ptr", pen)
    }
}

ECLines(g, s, w, size) {
    font := 0, fmt := 0, rc := Buffer(16), bb := Buffer(16), cp := 0, lines := 0
    NumPut("float", 0, "float", 0, "float", w, "float", 1000, rc)
    DllCall("gdiplus\GdipCreateFont", "ptr", RLFont.fam, "float", size, "int", 1, "int", 2, "ptr*", &font)
    DllCall("gdiplus\GdipCreateStringFormat", "int", 0, "int", 0, "ptr*", &fmt)
    DllCall("gdiplus\GdipMeasureString", "ptr", g, "wstr", s, "int", -1, "ptr", font, "ptr", rc, "ptr", fmt, "ptr", bb, "int*", &cp, "int*", &lines)
    DllCall("gdiplus\GdipDeleteStringFormat", "ptr", fmt)
    DllCall("gdiplus\GdipDeleteFont", "ptr", font)
    return {n: Max(1, lines), w: NumGet(bb, 8, "float")}
}

ECRender() {
    Critical "On"
    static tried := 0
    if !ECLists.Length && A_TickCount - tried > 1500
        tried := A_TickCount, ECLoad()
    global ECZones := Map()
    if !DllCall("IsWindowVisible", "ptr", ECWin.Hwnd) && RLTPreviewFile = "" && EL.side = ""
        return
    if EL.side != "" && IsObject(EL.fit) {
        flat := ELFlat(), bmp := RLTCanvas(ECW + (flat ? 0 : ELTabW - ELLap), ECH + (flat ? ELTabW - ELLap : 0), &g, 0, ECPic), p := EL.fit.body, q := EL.fit.tab, again := ""
        if EL.open || EL.s > 0 {
            if flat
                RLChamfer(g, q[1], q[2], q[3], q[4] + 8, 4, RL.panel)
            else
                RLChamfer(g, q[1] - (EL.side = "L" ? 8 : 0), q[2], q[3] + 8, q[4], 4, RL.panel)
            DllCall("gdiplus\GdipTranslateWorldTransform", "ptr", g, "float", p[1], "float", p[2], "int", 0)
            RLFrame(g, 0, 0, ECW, ECH), again := ECBody(g), RZGrip(g, ECW, ECH)
            DllCall("gdiplus\GdipTranslateWorldTransform", "ptr", g, "float", -p[1], "float", -p[2], "int", 0)
        }
        if again = "again"
            return (ECDrop(bmp, g), ECRender())
        ELDrawTab(g, IsObject(l := ECCur()) ? ECPart(l) : 0)
        TAFade(&bmp, &g, ECPic, "Lists", ECW + (flat ? 0 : ELTabW - ELLap), ECH + (flat ? ELTabW - ELLap : 0))
        return RLTShow(bmp, g, ECPic)
    }
    if !ECShown {
        bmp := RLTCanvas(ECSmall, ECSmall, &g, , ECPic)
        RLFrame(g, 0, 0, ECSmall, ECSmall)
        ECIconBtn(g, 8, 8)
        return RLTShow(bmp, g, ECPic)
    }
    bmp := RLTCanvas(ECW, ECH, &g, , ECPic)
    RLFrame(g, 0, 0, ECW, ECH)
    if ECBody(g) = "again"
        return (ECDrop(bmp, g), ECRender())
    RZGrip(g, ECW, ECH)
    RLTShow(bmp, g, ECPic)
}
ECDrop(bmp, g) {
    RL.big.Has(g) && RL.big.Delete(g)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}
ECBody(g) {
    global ECContentH, ECRowScroll
    ECIconBtn(g, 12, 10)
    RLText(g, "CHECKLISTS", 62, 14, 300, 30, 18, RL.gold, 0)
    ECZones["close"] := [ECW - 40, 14, 26, 26]
    RLText(g, "✕", ECW - 40, 14, 26, 26, 16, ECHz = "close" ? 0xFFFFFFFF : RL.gold)
    if !ECLists.Length {
        ECZones["new"] := [40, ECH // 2 - 30, ECW - 80, 60]
        if ECHz = "new"
            RLBox(g, 40, ECH // 2 - 30, ECW - 80, 60, "hover")
        RLText(g, "Click here to create a new checklist", 40, ECH // 2 - 30, ECW - 80, 60, 15, ECHz = "new" ? RL.ink : RL.fill)
        return
    }
    l := ECCur(), rows := ECRows(l), ty := 58
    for b in [["pick", 12, 262], ["more", 280, 70], ["plus", 356, 72]]
        ECZones[b[1]] := [b[2], ty, b[3], 28], RLBox(g, b[2], ty, b[3], 28, ECHz = b[1] ? "hover" : b[1] = "pick" ? "selected" : "normal")
    RLTextFit(g, l.title, 22, ty, 226, 28, 13, RL.ink, 0, 9), RLText(g, "▾", 248, ty, 20, 28, 14, RL.ink)
    RLText(g, "MORE ▾", 280, ty, 70, 28, 11, RL.ink), RLText(g, "+ NEW", 356, ty, 72, 28, 12, RL.ink)
    if (who := ECWhose(l)) != ""
        RLTextFit(g, who, 190, 14, 200, 30, 12, 0xFFC9B79C, 2)
    custom := ECCustom(l) || l.type = "Together", p := custom ? "" : ECProgress(l.type, l.state), share := ECPart(l)
    RLText(g, custom ? "PROGRESS" : StrUpper(l.type) " EDICT  ·  " p.done " / " p.total " done", 16, ECTop - 4, ECW - 32, 20, 13, share >= 1 ? RL.green : RL.gold, 0)
    ECBar(g, 16, ECTop + 17, ECW - 32, 16, share, true)
    cy0 := ECTop + 40, page := ""
    if custom {
        page := ECPageOf(rows), pw := (ECW - 32 - 8) // 3
        for i, b in [["steps", "TO DO"], ["need", "NEEDED RESOURCES"], ["setup", "CHANGE IT"]] {
            bx := 16 + (i - 1) * (pw + 4), ECZones["page:" b[1]] := [bx, cy0, pw, 28]
            RLBox(g, bx, cy0, pw, 28, page = b[1] ? "selected" : ECHz = "page:" b[1] ? "hover" : "normal"), RLText(g, b[2], bx, cy0, pw, 28, 11, RL.ink)
        }
        cy0 += 36
    }
    global ECListTop := cy0
    ch := ECH - cy0 - (ECMsg != "" ? 46 : 22)
    DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", 0, "int", cy0, "int", ECW, "int", ch, "int", 0)
    y := cy0 - ECRowScroll, x := 16, w := ECW - 32
    if page = "steps"
        y += ECStepsPage(g, rows, l, x, y, w, cy0, ch), rows := ECOwnRows(rows)
    for it in rows {
        if custom && page != "steps" && it.page != page
            continue
        if !(it.kind ~= "^(check|tally|spells)$") {
            y += ECCustomRow(g, it, x, y, w)
            continue
        }
        if sub := it.HasOwnProp("sub")
            x += 24, w -= 24
        done := ECIsDone(it, l.state), text := it.text, banked := !done && it.HasOwnProp("bank") && it.bank != "" ? ABHas(it.bank) : 0
        right := it.HasOwnProp("own") && it.kind = "check" ? 30 : it.HasOwnProp("own") ? 154 : it.kind = "tally" ? 124 : it.kind = "spells" ? 76 : 0, right += banked ? 98 : 0
        m := ECLines(g, text, w - 16 - right, 12)
        bar := !sub && (it.kind = "tally" || it.kind = "spells")
        th := Max(sub ? 30 : 34, m.n * 17 + (sub ? 12 : 14)), h := th + (bar ? 20 : 0), z := "ck:" it.id
        if y + h > cy0 && y < cy0 + ch
            ECZones[z] := [x, Max(y, cy0), w - right, Min(y + h, cy0 + ch) - Max(y, cy0)]
        if ECHz = z
            RLBox(g, x, y + 2, w, h - 4, "hover")
        if done
            RLChamfer(g, x, y + 1, w, h - 2, 0, 0x70000000)
        col := done ? 0xFF8F7F6E : ECHz = z ? RL.ink : 0xFFFFF8EE
        OBWrapText(g, text, x + 8, y + 7, w - 16 - right, h - 8, 12, col)
        if done
            loop m.n
                RLChamfer(g, x + 8, y + 7 + (A_Index - 1) * 17 + 9, Round(Min(m.w, w - 16 - right)), 1, 0, col)
        if bar
            ECBar(g, x + 8, y + th - 2, w - 16, 15, done ? 1 : it.kind = "tally" ? ECHave(it, l.state) / it.max : l.state.spells.Length / it.max, true), hh := h, h := th
        if banked {
            bz := "bk:" it.id, right -= 98, ECZones[bz] := [x + w - right - 96, y + (h - 24) // 2, 92, 24]
            RLBox(g, x + w - right - 96, y + (h - 24) // 2, 92, 24, ECHz = bz ? "hover" : "selected"), RLTextFit(g, "IN BANK: " CLNum(banked), x + w - right - 94, y + (h - 24) // 2, 88, 24, 11, RL.ink, 1, 7)
        }
        if it.kind = "tally" {
            n := ECHave(it, l.state)
            bx := x + w - right
            ECZones["tm:" it.id] := [bx, y + (h - 24) // 2, 24, 24], RLBox(g, bx, y + (h - 24) // 2, 24, 24, ECHz = "tm:" it.id ? "hover" : "normal")
            RLText(g, "−", bx, y + (h - 24) // 2, 24, 24, 13, RL.ink)
            ECZones["tn:" it.id] := [bx + 26, y + (h - 24) // 2, 70, 24]
            RLTextFit(g, CLNum(n) " / " CLNum(it.max), bx + 25, y, 72, h, 12, ECHz = "tn:" it.id ? 0xFFFFFFFF : n >= it.max ? RL.green : RL.fill, 1, 7)
            ECZones["tp:" it.id] := [bx + 98, y + (h - 24) // 2, 24, 24], RLBox(g, bx + 98, y + (h - 24) // 2, 24, 24, ECHz = "tp:" it.id ? "hover" : "normal")
            RLText(g, "+", bx + 98, y + (h - 24) // 2, 24, 24, 13, RL.ink)
        } else if it.kind = "spells" {
            bx := x + w - right
            RLText(g, l.state.spells.Length " / " it.max, bx, y, 50, h, 12, l.state.spells.Length >= it.max ? RL.green : RL.fill)
            ECZones["sx"] := [bx + 52, y + (h - 24) // 2, 24, 24], RLBox(g, bx + 52, y + (h - 24) // 2, 24, 24, ECHz = "sx" ? "hover" : "normal")
            RLText(g, ECOpenSpells ? "▴" : "▾", bx + 52, y + (h - 24) // 2, 24, 24, 12, RL.ink)
        }
        if it.HasOwnProp("own") {
            ECZones["gx:" it.own] := [x + w - 22, y + (h - 20) // 2, 20, 20]
            RLText(g, "✕", x + w - 22, y + (h - 20) // 2, 20, 20, 11, ECHz = "gx:" it.own ? 0xFFFFFFFF : 0xFFC9B79C)
        }
        if sub
            RLChamfer(g, x - 14, y, 1, it.last ? h // 2 : h, 0, 0xFFE6AB71), RLChamfer(g, x - 14, y + h // 2, 12, 1, 0, 0xFFE6AB71)
        y += bar ? hh : h
        RLChamfer(g, x, y, w, 1, 0, sub && !it.last ? 0x28E6AB71 : 0x60E6AB71)
        if sub
            x -= 24, w += 24
        if it.id = "b2" && !done {
            pf := CLT(l.state, "pf"), x4 := 1, ac := CLT(l.state, "ac"), ext := CLT(l.state, "ext")
            b := ECBoost(CLT(l.state, "b2"), pf, x4, ac, it.max - ext), bx := x + w - 124
            RLChamfer(g, x, y + 1, w, ac ? 260 : 238, 0, 0x30E6AB71)
            for r in [["wp", "Wipes: how many times you do all of it", ECWipes(l.state)], ["ext", "Kills from before, or on real players", ext], ["ac", "Accounts you've used up so far", ac], ["pf", "Phoenix Flowers you have (1 grip each)", pf]] {
                RLText(g, r[2], x + 14, y + 4, w - 150, 26, 12, RL.fill, 0)
                for k, z in [r[1] "-", r[1] "+"] {
                    zx := bx + (k - 1) * 98, ECZones[z] := [zx, y + 5, 24, 24]
                    RLBox(g, zx, y + 5, 24, 24, ECHz = z ? "hover" : "normal"), RLText(g, k = 1 ? "−" : "+", zx, y + 5, 24, 24, 13, RL.ink)
                }
                ECZones[r[1] "n"] := [bx + 26, y + 5, 70, 24]
                RLText(g, r[3] "", bx + 26, y + 4, 70, 26, 12, ECHz = r[1] "n" ? 0xFFFFFFFF : RL.fill), y += 28
            }
            ECZones["flower"] := [x + 14, y + 2, w - 28, 24], RLBox(g, x + 14, y + 2, w - 28, 24, ECHz = "flower" ? "hover" : "normal")
            RLTextFit(g, "I USE A PHOENIX FLOWER NOW" ((n := ABHas(ABFlower)) ? "  (" CLNum(n) " in your bank)" : ""), x + 18, y + 2, w - 36, 24, 11, RL.ink), y += 28
            RLTextFit(g, "TIP: let each account grip you once first: +1 grip from every account (counted below).", x + 14, y + 4, w - 28, 26, 12, RL.gold, 0, 10)
            RLTextFit(g, b.left " to go: " b.sure " accounts for sure (" b.per " each), about " b.avg " on average.", x + 14, y + 36, w - 24, 26, 13, RL.gold, 0, 10)
            if ac
                RLTextFit(g, "So far " b.pace " grips an account: at your pace about " b.mine " more.", x + 14, y + 58, w - 24, 26, 13, 0xFF9CCB7E, 0, 10), y += 22
            ECZones["grip"] := [x + 14, y + 64, w - 28, 24], RLBox(g, x + 14, y + 64, w - 28, 24, ECHz = "grip" ? "hover" : "normal")
            RLTextFit(g, "MAKE A CHECKLIST FOR THESE ACCOUNTS", x + 18, y + 64, w - 36, 24, 11, RL.ink)
            y += 100
            RLChamfer(g, x, y, w, 1, 0, 0x60E6AB71)
        }
        if it.kind = "spells" && ECOpenSpells {
            for i, n in l.state.spells {
                RLText(g, i ". " n, x + 24, y, w - 60, 24, 12, RL.fill, 0)
                ECZones["sdel:" i] := [x + w - 30, y + 2, 20, 20]
                RLText(g, "✕", x + w - 30, y + 2, 20, 20, 11, ECHz = "sdel:" i ? 0xFFFFFFFF : 0xFFC9B79C)
                y += 24
            }
            ECZones["sadd"] := [x + 20, y + 2, 140, 24], RLBox(g, x + 20, y + 2, 140, 24, ECHz = "sadd" ? "hover" : "normal")
            RLText(g, "+ ADD SPELL", x + 20, y + 2, 140, 24, 11, RL.ink)
            y += 30
            RLChamfer(g, x, y, w, 1, 0, 0x60E6AB71)
        }
    }
    for z, r in ECZones.Clone()
        if !(z ~= "^(toggle|close|new|plus|pick|more|page:.*)$") {
            t := Max(r[2], cy0), b := Min(r[2] + r[4], cy0 + ch)
            if b > t
                ECZones[z] := [r[1], t, r[3], b - t]
            else if ECZones.Has(z)
                ECZones.Delete(z)
        }
    ECContentH := y + ECRowScroll - cy0
    if ECRowScroll > Max(0, ECContentH - ch) {
        ECRowScroll := Max(0, ECContentH - ch)
        return "again"
    }
    DllCall("gdiplus\GdipResetClip", "ptr", g)
    if ECContentH > ch {
        most := ECContentH - ch, th := Max(24, Round(ch * ch / ECContentH)), ty := cy0 + Round((ch - th) * ECRowScroll / most)
        global ECBarAt := {y: cy0, h: ch, ty: ty, th: th, most: most}
        ECZones["bar"] := [ECW - 15, cy0, 12, ch]
        RLChamfer(g, ECW - 11, cy0, 4, ch, 1, 0x40E6AB71), RLChamfer(g, ECW - 11, ty, 4, th, 1, ECHz = "bar" ? RL.gold : RL.copper)
        RLText(g, "the wheel or the bar scrolls the list", 16, cy0 + ch + 3, ECW - 32, 12, 9, 0xFFC9B79C, 0)
    }
    if ECMsg != ""
        OBWrapText(g, ECMsg, 16, ECH - 44, ECW - 32, 40, 11, 0xFFC9B79C)
}

ECBar(g, x, y, w, h, share, pct := false) {
    share := Max(0, Min(1, share)), full := share >= 1
    RLChamfer(g, x, y, w, h, 2, RL.dark), RLChamfer(g, x + 1, y + 1, w - 2, h - 2, 1, RL.copper), RLChamfer(g, x + 2, y + 2, w - 4, h - 4, 0, 0xFF1B130B)
    fw := Round((w - 4) * share), ih := h - 4
    if share > 0
        fw := Max(2, fw)
    if fw {
        RLChamfer(g, x + 2, y + 2, fw, ih, 0, full ? 0xFF3E8E3E : 0xFFB9782F)
        RLChamfer(g, x + 2, y + 2, fw, Max(1, ih // 3), 0, full ? 0xFF6BBF59 : 0xFFE9B45C)
        RLChamfer(g, x + 2, y + h - 3, fw, 1, 0, full ? 0xFF2C6A2C : 0xFF8A5520)
        if !full
            RLChamfer(g, x + 1 + fw, y + 2, 1, ih, 0, 0xFFFFE9BE)
    }
    if pct {
        t := (full ? 100 : Min(99, Floor(share * 100 + 0.0001))) " %", fs := h >= 16 ? 12 : 11
        for d in [[-1, 0], [1, 0], [0, -1], [0, 1]]
            RLText(g, t, x + d[1], y + d[2], w, h, fs, 0xC01B130B)
        RLText(g, t, x, y, w, h, fs, 0xFFFFF8EE)
    }
}

ECPageOf(rows) {
    has := Map()
    for it in rows
        if it.page != "setup"
            has[it.page] := 1
    return ECPage != "setup" && !has.Has(ECPage) ? (has.Has("steps") ? "steps" : has.Has("need") ? "need" : "setup") : ECPage
}
ECOwnRows(rows) {
    out := [], own := false
    for it in rows
        if it.page = "steps" && (own := own || it.kind = "sec" && it.text = "YOUR OWN LINES")
            out.Push(it)
    return out
}

ECStepsPage(g, rows, l, x, y, w, cy0, ch) {
    global ECWho
    y0 := y, whos := [], steps := [], cls := "", next := "", ac := CLAccounts(l.state), dn := CLT(l.state, "dn")
    for it in rows
        if it.page = "steps" && it.who != "" && !(whos.Length && whos[whos.Length] = it.who)
            whos.Push(it.who)
    if whos.Length && !(ECWho != "" && InStr("|" Join2(whos) "|", "|" ECWho "|"))
        ECWho := whos[1]
    for it in rows {
        if it.page != "steps" || it.who != "" && it.who != ECWho
            continue
        if it.kind = "cls"
            cls := it.text
        else if (it.kind = "check" || it.kind = "info") && cls != "" && SubStr(it.id, 1, 2) != "l_"
            steps.Push({it: it, cls: cls, done: it.kind = "check" && CLDone(it, l.state)})
        else if it.kind = "btn"
            next := it
        else if it.kind = "sec" && it.text = "YOUR OWN LINES"
            break
    }
    if whos.Length > 1 {
        bw := (w - 4 * (whos.Length - 1)) // whos.Length
        for i, n in whos {
            bx := x + (i - 1) * (bw + 4), ECZones["who:" n] := [bx, y, bw, 26]
            RLBox(g, bx, y, bw, 26, n = ECWho ? "selected" : ECHz = "who:" n ? "hover" : "normal"), RLTextFit(g, StrUpper(n), bx + 4, y, bw - 8, 26, 11, RL.ink)
        }
        y += 32
    }
    if ac > 1 {
        RLText(g, dn < ac ? "ACCOUNT " dn + 1 " OF " ac : "ALL " ac " ACCOUNTS DONE", x, y, w, 20, 13, dn < ac ? RL.gold : RL.green, 0), y += 24
    }
    total := 0, done := 0, now := 0
    for i, s in steps
        if s.it.kind = "check" {
            total++, done += s.done
            if !s.done && !now
                now := i
        }
    if done {
        ECZones["sd"] := [x, y, w, 24]
        RLText(g, "✓  " done " of " total " steps done", x + 4, y, w - 90, 24, 12, 0xFF9CCB7E, 0)
        RLText(g, ECShowDone ? "HIDE ▴" : "SHOW ▾", x + w - 80, y, 76, 24, 10, ECHz = "sd" ? 0xFFFFFFFF : 0xFFC9B79C, 2)
        y += 28
    }
    n := 0, head := ""
    for i, s in steps {
        it := s.it, p := CLSplit(it.text), grips := it.kind = "check" ? it.max : 0, have := grips ? CLT(l.state, it.id) : 0
        if it.kind = "check"
            n++
        if s.done && !ECShowDone
            continue
        if s.cls != head && !(steps.Length && steps[1].cls = steps[steps.Length].cls)
            head := s.cls, RLText(g, head, x + 2, y + 2, w, 16, 10, RL.copper, 0), y += 20
        if it.kind = "info" {
            m := ECLines(g, it.text, w - 48, 11)
            OBWrapText(g, it.text, x + 36, y + 2, w - 48, m.n * 16 + 4, 11, 0xFFC9B79C), y += m.n * 16 + 10
            continue
        }
        if i = now {
            mh := ECLines(g, p.head, w - 64, 15), md := p.more = "" ? {n: 0} : ECLines(g, p.more, w - 28, 13)
            sg := grips && (!it.HasOwnProp("unit") || it.unit = "grips") ? 34 : 0
            nm := it.HasOwnProp("names") ? 18 : 0, h := 14 + mh.n * 20 + (md.n ? md.n * 18 + 6 : 0) + 44 + (grips ? 62 : 0) + nm + sg
            RLChamfer(g, x, y, w, h, 4, RL.dark), RLChamfer(g, x + 1, y + 1, w - 2, h - 2, 3, RL.copper), RLChamfer(g, x + 2, y + 2, w - 4, h - 4, 2, 0xFF4A3522)
            RLChamfer(g, x + 3, y + 3, w - 6, 1, 0, 0x50FFE9BE)
            RLBox(g, x + 12, y + 11, 26, 26, "selected"), RLText(g, n "", x + 12, y + 11, 26, 26, 13, RL.ink)
            OBWrapText(g, p.head, x + 48, y + 14, w - 60, mh.n * 20 + 4, 15, RL.gold)
            yy := y + 18 + Max(mh.n * 20, 22)
            if nm
                RLTextFit(g, it.names, x + 14, yy - 2, w - 28, 18, 12, 0xFF9CCB7E, 0), yy += nm
            if md.n
                OBWrapText(g, p.more, x + 14, yy, w - 28, md.n * 18 + 6, 13, 0xFFFFF8EE)
            if grips {
                gy := y + h - 98 - sg, cnt := KCOn("TempOn") && KCGet("TempFor", "") = ECGripTagOf(l, it)
                for b in [["tm:", "−", 14, 28], ["tp:", "+", 144, 28]]
                    bz := b[1] it.id, ECZones[bz] := [x + b[3], gy, b[4], 28], RLBox(g, x + b[3], gy, b[4], 28, ECHz = bz ? "hover" : "normal"), RLText(g, b[2], x + b[3], gy, b[4], 28, 15, RL.ink)
                bz := "tn:" it.id, ECZones[bz] := [x + 44, gy, 98, 28]
                RLTextFit(g, have " / " grips " " (it.HasOwnProp("unit") ? it.unit : "grips"), x + 44, gy, 98, 28, 13, ECHz = bz ? 0xFFFFFFFF : RL.gold)
                if !it.HasOwnProp("unit") || it.unit = "grips" {
                    bz := "kc:" it.id, ECZones[bz] := [x + 180, gy, w - 192, 28]
                    RLBox(g, x + 180, gy, w - 192, 28, ECHz = bz ? "hover" : cnt ? "selected" : "normal")
                    RLTextFit(g, cnt ? "COUNTING KILLS: STOP" : "COUNT WITH THE KILL KEY", x + 184, gy, w - 200, 28, 11, cnt ? RL.green : RL.ink)
                }
                ECBar(g, x + 14, gy + 34, w - 28, 16, have / grips, true)
                if sg {
                    n2 := ECScroomAccs().Length, bz := "sg:" it.id, hw := (w - 34) // 2, ECZones[bz] := [x + 14, gy + 56, hw, 28]
                    RLBox(g, x + 14, gy + 56, hw, 28, ECHz = bz ? "hover" : "normal")
                    RLTextFit(g, n2 > 1 ? "LAUNCH SCROOM GRIP ACCS (" n2 ")" : "LAUNCH SCROOM GRIP ACC", x + 18, gy + 56, hw - 8, 28, 11, RL.ink)
                    bz := "sa:" it.id, au := ECAutoTag != "" && ECAutoTag = ECGripTagOf(l, it), ECZones[bz] := [x + 20 + hw, gy + 56, hw, 28]
                    RLBox(g, x + 20 + hw, gy + 56, hw, 28, ECHz = bz ? "hover" : au ? "selected" : "normal")
                    RLTextFit(g, au ? "COUNTING ITS DEATHS: STOP" : "COUNT ITS DEATHS", x + 24 + hw, gy + 56, hw - 8, 28, 11, au ? RL.green : RL.ink)
                }
            }
            by := y + h - 38, z := "ck:" it.id, ECZones[z] := [x + 12, by, w - 24, 28]
            RLBox(g, x + 12, by, w - 24, 28, ECHz = z ? "hover" : "selected"), RLText(g, "✓  DONE, NEXT STEP", x + 12, by, w - 24, 28, 12, RL.ink)
            y += h + 8
            continue
        }
        z := "ck:" it.id, zo := "so:" it.id, open := ECOpenStep = it.id, more := p.more != ""
        ECZones[z] := [x, y, 28, 26], ECZones[zo] := [x + 28, y, w - 28, 26]
        RLBox(g, x + 4, y + 4, 18, 18, ECHz = z ? "hover" : "input")
        if s.done
            RLText(g, "✓", x + 4, y + 3, 18, 18, 12, RL.ink)
        full := more ? "" : ECLines(g, p.head, w - 70, 12).n > 1
        sgw := grips && !s.done && (!it.HasOwnProp("unit") || it.unit = "grips") ? 74 : 0
        if sgw {
            bz := "sg:" it.id, ECZones[bz] := [x + w - 28 - sgw, y + 3, sgw, 20]
            RLBox(g, x + w - 28 - sgw, y + 3, sgw, 20, ECHz = bz ? "hover" : "normal"), RLTextFit(g, "▶ SCROOM", x + w - 26 - sgw, y + 3, sgw - 4, 20, 10, RL.ink, 1, 7)
        }
        if pm := grips && !s.done ? 48 : 0 {
            for b in [["tm:", "−", 0], ["tp:", "+", 24]]
                bz := b[1] it.id, bx := x + w - 30 - sgw - pm + b[3], ECZones[bz] := [bx, y + 3, 22, 20], RLBox(g, bx, y + 3, 22, 20, ECHz = bz ? "hover" : "normal"), RLText(g, b[2], bx, y + 3, 22, 20, 13, RL.ink)
        }
        sgw += pm, ECZones[zo] := [x + 28, y, w - 28 - (sgw ? sgw + 32 : 0), 26]
        if it.HasOwnProp("names") && !s.done
            RLTextFit(g, it.names, x + w - 124 - sgw, y, 98, 26, 10, 0xFF9CCB7E, 2, 7)
        RLText(g, n ".  " p.head (grips ? "  (" (s.done ? grips : have) " / " grips ")" : ""), x + 32, y, w - (it.HasOwnProp("names") && !s.done ? 160 : 56) - sgw, 26, 12, s.done ? 0xFF8F7F6E : ECHz = zo ? 0xFFFFFFFF : RL.fill, 0)
        if more || full
            RLText(g, open ? "▴" : "▾", x + w - 24, y - 1, 22, 26, 20, ECHz = zo ? 0xFFFFFFFF : 0xFFC9B79C)
        y += 26
        if open && (more || full) {
            t := more ? p.more : p.head, m := ECLines(g, t, w - 60, 12)
            OBWrapText(g, t, x + 50, y, w - 60, m.n * 17 + 4, 12, 0xFFD9C7A8), y += m.n * 17 + 8
        }
        RLChamfer(g, x, y, w, 1, 0, 0x30E6AB71), y += 2
    }
    if total && !now && (ac < 2 || dn < ac)
        RLText(g, "Every step is done.", x, y + 4, w, 24, 14, RL.green), y += 30
    if IsObject(next)
        y += ECCustomRow(g, next, x, y, w)
    return y - y0
}
Join2(a) {
    s := ""
    for v in a
        s .= (A_Index > 1 ? "|" : "") v
    return s
}

ECCustomRow(g, it, x, y, w) {
    Btn(z, bx, by, bw, bh, text, kind := "normal", size := 11, col := 0) {
        ECZones[z] := [bx, by, bw, bh]
        RLBox(g, bx, by, bw, bh, ECHz = z ? "hover" : kind), RLTextFit(g, text, bx + 2, by, bw - 4, bh, size, col ? col : RL.ink)
    }
    switch it.kind {
        case "sec":
            RLTextFit(g, it.text, x, y + 8, w, 20, 13, RL.gold, 0)
            return 32
        case "cls":
            RLText(g, it.text, x + 2, y + 4, w, 18, 11, RL.copper, 0)
            return 24
        case "goal":
            RLChamfer(g, x, y, w, 26, 0, 0x40E6AB71)
            RLTextFit(g, it.text, x + 8, y, w - 180, 26, 13, RL.fill, 0)
            if it.via != ""
                Btn("gv:" it.id, x + w - 160, y + 2, 132, 22, it.via " ▾", , 10)
            ECZones["gx:" it.id] := [x + w - 24, y + 3, 20, 20]
            RLText(g, "✕", x + w - 24, y + 3, 20, 20, 11, ECHz = "gx:" it.id ? 0xFFFFFFFF : 0xFFC9B79C)
            return 28
        case "opt":
            bx := x + w - 124
            RLTextFit(g, it.text (it.low ? "  (needs " it.low ")" : ""), x + 14, y + 1, w - 146, 26, 12, it.low ? 0xFFE88A6A : RL.fill, 0)
            Btn("om:" it.id, bx, y + 2, 24, 24, "−", , 13), Btn("op:" it.id, bx + 98, y + 2, 24, 24, "+", , 13)
            ECZones["on:" it.id] := [bx + 26, y + 2, 70, 24]
            RLTextFit(g, it.val, bx + 26, y + 1, 70, 26, 12, ECHz = "on:" it.id ? 0xFFFFFFFF : it.val = "GOT IT" ? RL.green : RL.fill)
            return 28
        case "tog":
            RLTextFit(g, it.text, x + 14, y + 1, w - 150, 26, 12, RL.fill, 0)
            Btn("og:" it.id, x + w - 124, y + 2, 122, 24, it.val, it.on ? "selected" : "normal", 12, it.on ? RL.green : 0)
            return 28
        case "pick":
            RLTextFit(g, it.text, x + 14, y + 1, w - 200, 26, 12, RL.fill, 0)
            Btn("ap:" it.id, x + w - 174, y + 2, 172, 24, it.val " ▾", it.val = "NONE" ? "normal" : "selected")
            return 28
        case "craft":
            Btn("cr:" it.id, x + 14, y + 2, w - 28, 26, "CRAFT ALL POTIONS (Subclass Automation)", , 11)
            return 32
        case "info":
            m := ECLines(g, it.text, w - 16, 12)
            OBWrapText(g, it.text, x + 8, y + 5, w - 16, m.n * 17 + 4, 12, 0xFFD9C7A8)
            return m.n * 17 + 12
        case "add":
            for i, b in [["ga:class", "+ CLASS"], ["ga:potion", "+ POTION"], ["ga:line", "+ OWN LINE"]]
                Btn(b[1], x + (i - 1) * 138, y + 5, 132, 24, b[2], , 10)
            return 34
        case "bmo":
            Btn("bmo", x, y + 5, 160, 24, "OPEN THE BUILD", "selected")
            return 36
        case "addl":
            Btn("ga:list", x, y + 5, 160, 24, "+ ADD A CHECKLIST", "selected")
            return 36
        case "btn":
            if it.text != ""
                Btn("nx", x, y + 6, w - (it.back ? 84 : 0), 26, it.text, "selected")
            if it.back
                Btn("nb", it.text = "" ? x : x + w - 78, y + 6, 78, 26, "UNDO")
            return 38
    }
    return 0
}

ECZoneAt(x, y) {
    if EL.side != "" {
        if EL.s < 1 || !IsObject(EL.fit)
            return ""
        x -= EL.fit.body[1], y -= EL.fit.body[2]
    }
    for k, r in ECZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4]
            return k
    return ""
}

ECDown(wParam, lParam, msg, hwnd) {
    if hwnd != ECWin.Hwnd && hwnd != ECPic.Hwnd
        return
    if RZHit("List")
        return (SetTimer(RLTP(RZDrag.Bind("List")), -1), 0)
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    if EL.side != "" {
        CoordMode "Mouse", "Screen"
        MouseGetPos &mx, &my
        if ELAt(mx, my) = "tab" || (z := ECZoneAt(x, y)) = "toggle"
            return (SetTimer(RLTP(ELGrab.Bind(true)), -1), 0)
        if z = ""
            return (EL.s = 1 ? SetTimer(RLTP(ELGrab.Bind(false)), -1) : 0, 0)
    } else
        z := ECZoneAt(x, y)
    if z = "toggle" || z = "" {
        pt := Buffer(8)
        DllCall("GetCursorPos", "ptr", pt)
        if DllCall("DragDetect", "ptr", ECWin.Hwnd, "int64", NumGet(pt, 0, "int64")) {
            PostMessage 0xA1, 2, , , ECWin
            return 0
        }
        if z = ""
            return 0
    }
    WinGetPos &wx, &wy, , , ECWin
    r := ECZones[z], wx += EL.side != "" ? EL.fit.body[1] : 0, wy += EL.side != "" ? EL.fit.body[2] : 0
    SetTimer(ECZone.Bind(z, wx + r[1], wy + r[2] + r[4]), -1)
    return 0
}

ECMoved(wParam, lParam, msg, hwnd) {
    if hwnd = ECWin.Hwnd && EL.side = ""
        ECSavePos(), SetTimer(RLTP(ELDropped), -1)
}

ECSavePos() {
    WinGetPos &x, &y, , , ECWin
    IniWrite x, RLTINI, "EdictChecklist", "X"
    IniWrite y, RLTINI, "EdictChecklist", "Y"
}

ECMove(wParam, lParam, msg, hwnd) {
    global ECHz
    if hwnd != ECWin.Hwnd && hwnd != ECPic.Hwnd
        return
    z := ECZoneAt(lParam << 48 >> 48, lParam << 32 >> 48), hot := false
    if EL.side != "" {
        CoordMode "Mouse", "Screen"
        MouseGetPos &mx, &my
        if hot := ELAt(mx, my) = "tab"
            z := ""
    }
    if z != ECHz || hot != EL.hot
        ECHz := z, EL.hot := hot, ECRender()
}

ECHoverWatch() {
    global ECHz
    if !DllCall("IsWindowVisible", "ptr", ECWin.Hwnd)
        return SetTimer(RLTP(ECHoverWatch), 0)
    MouseGetPos , , &win
    if win != ECWin.Hwnd && (ECHz != "" || EL.hot)
        ECHz := "", EL.hot := false, ECRender()
}

ECWheel(wParam, lParam, msg, hwnd) {
    global ECRowScroll
    if hwnd != ECWin.Hwnd && hwnd != ECPic.Hwnd || !ECShown
        return
    up := (wParam << 32 >> 48) > 0
    if EL.side = "" || EL.s = 1
        ECRowScroll := Max(0, Min(Max(0, ECContentH - (ECH - ECListTop - (ECMsg != "" ? 46 : 22))), ECRowScroll + (up ? -40 : 40)))
    ECRender()
    return 0
}

ECSlideTo(to) {
    global ECRowScroll := to
    ECRender()
}
ECZone(z, sx, sy) {
    global ECOpenSpells, ECMsg, ECPage, ECWho, ECOpenStep, ECShowDone, ECRowScroll
    p := StrSplit(z, ":", , 2)
    l := ECCur()
    if IsObject(l) && l.type = "Together" && TGZone(l, p[1], p.Length > 1 ? p[2] : "", sx, sy)
        return ECRefresh()
    switch p[1] {
        case "close": return EL.side != "" ? ELSlide(false) : EL.on ? (IniWrite("", RLTINI, "EdictChecklist", "EdgeAt"), ECWin.Hide(), ELStart(), ELShow(false)) : ECWin.Hide()
        case "pick": return ECPickList(sx, sy)
        case "more": return ECMore(sx, sy)
        case "bk": return ECBank(l, ECRow(l, p[2]), sx, sy)
        case "flower": return RLTDropdown(["IT'S USED ALREADY", "TAKE ONE FROM THE BANK..."], sx, sy, 240, (t) => InStr(t, "BANK") ? ECFlower(l, sx, sy) : ECFlowerUsed(l))
        case "bar": return RLTBarDrag(ECWin, ECBarAt, ECSlideTo)
        case "toggle": return EL.on ? ECDock() : ECToggleShown()
        case "new", "plus": return ECNew(sx, sy)

        case "bmo": return BMOpenOf(l)
        case "page": ECPage := p[2], ECRowScroll := 0, IniWrite(ECPage, RLTINI, "EdictChecklist", "Page")
        case "who": ECWho := p[2], ECRowScroll := 0
        case "so": ECOpenStep := ECOpenStep = p[2] ? "" : p[2]
        case "sd": ECShowDone := !ECShowDone
        case "ck":
            if l.state.checked.Has(p[2]) || SubStr(p[2], 1, 2) = "s_" && ECStepDone(l, p[2])
                l.state.checked.Has(p[2]) && l.state.checked.Delete(p[2]), SubStr(p[2], 1, 2) = "s_" && l.state.tally.Has(p[2]) && l.state.tally.Delete(p[2])
            else
                l.state.checked[p[2]] := 1
            ECSaveState(l)
            if ECAutoTag = ECGripTag(l, p[2])
                ECAutoSet("")
            if KCGet("TempFor", "") = ECGripTag(l, p[2]) && KCOn("TempOn")
                KCLinkEnd()
        case "tm", "tp":
            for it in ECItems(l.type, l.state)
                if it.id = p[2]
                    ECPut(l, it, ECHave(it, l.state) + (p[1] = "tp" ? 1 : -1) * (it.HasOwnProp("step") ? it.step : 1))
        case "sg":
            ECScroomLaunch()
        case "kc", "sa":
            for it in ECItems(l.type, l.state)
                if it.id = p[2]
                    p[1] = "sa" ? ECAutoGrips(l, it) : ECGripLink(l, it)
        case "cr":
            for it in (l.type = "Custom" ? CLRows(l.state) : [])
                if it.id = p[2] && it.HasOwnProp("jobs")
                    return SACraftAll(it.jobs)
        case "ap":
            goal := ECGoal(l, SubStr(p[2], 4)), names := (CLKhei(goal) ? CLKheiArtifacts : CLArtifacts).Clone(), names.InsertAt(1, "NONE")
            if CLKhei(goal)
                return RLTDropdown(names, sx, sy, 200, (t) => (goal.arti := t = "NONE" ? "" : ECInOut(CLArtis(goal), t), ECSaveState(l), ECRefresh()), CLArtis(goal).Length ? CLArtis(goal)[1] : "NONE")
            return RLTDropdown(names, sx, sy, 200, (t) => (goal.arti := t = "NONE" ? "" : t, ECSaveState(l), ECRefresh()), CLGoalVal(goal, "arti") = "" ? "NONE" : goal.arti)
        case "tn":
            for it in ECItems(l.type, l.state)
                if it.id = p[2]
                    return RLTAsk("How many so far? (0 - " it.max ")", ECHave(it, l.state)
                        , (t) => IsInteger(t := Trim(StrReplace(t, ","))) ? (ECPut(l, it, Integer(t)), ECRefresh()) : 0)
            return
        case "om", "op": ECStep(l, p[2], p[1] = "op" ? 1 : -1)
        case "on":
            if SubStr(p[2], 1, 3) = "sk_"
                return
            return RLTAsk(p[2] = "ac" ? "How many accounts?" : "How many?", p[2] = "ac" ? CLAccounts(l.state) : ECOptVal(l, p[2])
                , (t) => IsInteger(t := Trim(StrReplace(t, ","))) ? (ECStep(l, p[2], 0, Integer(t)), ECRefresh()) : 0)
        case "og":
            if RegExMatch(p[2], "^(hl|gt|az|kh)_(\d+)$", &m) {
                goal := ECGoal(l, m[2])
                switch m[1] {
                    case "hl": goal.helm := CLHelm(goal) ? 0 : 1
                    case "az":
                        was := CLAzael(goal), goal.azael := was ? 0 : 1
                        if was && InStr(CLGoalVal(goal, "arti"), "Azael Horns")
                            goal.arti := ECInOut(CLArtis(goal), "Azael Horns")
                    case "kh": goal.khei := CLKhei(goal) ? 0 : 1, goal.arti := InStr(CLGoalVal(goal, "arti"), "Fairfrozen") ? "Fairfrozen" : ""
                    case "gt": goal.gate := CLGoalVal(goal, "gate", 0) ? 0 : 1
                }
                return (ECSaveState(l), ECRefresh())
            }
            l.state.tally[p[2]] := p[2] = "mob" ? Mod(CLT(l.state, "mob", 1), CLMobs.Length) + 1 : CLT(l.state, p[2], p[2] = "gear" || p[2] = "x2") ? 0 : 1
            ECSaveState(l)
        case "gx":
            for i, goal in l.state.goals.Clone()
                if goal.gid = p[2] {
                    if goal.kind = "class" && MsgBox("Take " goal.cls " off this checklist?", "Checklists", "YesNo 0x40000 Owner" ECWin.Hwnd) != "Yes"
                        return
                    l.state.goals.RemoveAt(i), ECForget(l.state, goal)
                }
            ECSaveState(l)
        case "gv":
            goal := ECGoal(l, p[2]), alt := []
            for cls in CLPath(goal.cls, goal.via)
                if CLClass[cls].alt.Length
                    alt := CLClass[cls].alt
            return RLTDropdown(alt, sx, sy, 160, (t) => (CLSetVia(goal, t), ECForget(l.state, goal), ECSaveState(l), ECRefresh()), goal.via = "" ? alt[1] : goal.via)
        case "ga":
            switch p[2] {
                case "class": return ECPickClass(sx, sy, (cls) => ECAddGoal(l, CLNewGoal(cls)))
                case "potion":
                    names := []
                    for name in CLPotions
                        names.Push(name)
                    return RLTDropdown(names, sx, sy, 200, (name) => RLTAsk(name ": how many?", 10
                        , (t) => IsInteger(t := Trim(t)) && t > 0 ? ECAddGoal(l, {kind: "potion", name: name, n: Min(99999, Integer(t))}) : 0), "")
                case "line": return RLTAsk("Your line (50 Scrooms = counts to 50)", "", (t) => Trim(t) = "" ? 0 : ECAddGoal(l, CLOwnLine(t)), , , 300)
            }
        case "nx":
            CLNext(l.state), ECSaveState(l)
            if InStr(ECAutoTag, ECGripTag(l, "")) = 1
                ECAutoSet("")
            if InStr(KCGet("TempFor", ""), ECGripTag(l, "")) = 1 && KCOn("TempOn")
                KCLinkEnd()
        case "nb": CLBack(l.state), ECSaveState(l)
        case "grip":
            b := ECBoost(CLT(l.state, "b2"), CLT(l.state, "pf"), 1, CLT(l.state, "ac"), 150 * ECWipes(l.state) - CLT(l.state, "ext"))
            return ECGripNew(sx, sy, Max(1, b.mine = "" ? b.avg : b.mine))
        case "ext-", "ext+", "ac-", "ac+", "pf-", "pf+", "wp-", "wp+":
            k := SubStr(z, 1, -1), l.state.tally[k] := Max(k = "wp" ? 1 : 0, (k = "wp" ? ECWipes(l.state) : CLT(l.state, k)) + (SubStr(z, -1) = "+" ? 1 : -1)), ECSaveState(l)
        case "extn", "acn", "pfn", "wpn":
            k := SubStr(z, 1, -1)
            return RLTAsk(k = "ac" ? "How many accounts so far?" : k = "pf" ? "How many Phoenix Flowers?" : k = "wp" ? "How many wipes (times you do it all)?" : "How many kills from elsewhere?", k = "wp" ? ECWipes(l.state) : CLT(l.state, k)
                , (t) => IsInteger(t := Trim(t)) ? (l.state.tally[k] := Max(k = "wp" ? 1 : 0, Min(9999, Integer(t))), ECSaveState(l), ECRefresh()) : 0)
        case "x4": l.state.tally["x4"] := l.state.tally.Has("x4") && l.state.tally["x4"] ? 0 : 1, ECSaveState(l)
        case "sx": ECOpenSpells := !ECOpenSpells
        case "sdel": l.state.spells.RemoveAt(Integer(p[2])), ECSaveState(l)
        case "sadd":
            names := ["TYPE A NAME…"]
            for key, sp in SWSpells
                names.Push(sp.name)
            return RLTDropdown(names, sx, sy, 200, ECAddPicked.Bind(l), "")
    }
    ECRefresh()
}

ECSaveRefs(refs, it) {
    for h in it.hits
        ECSaveState(refs[h.l].l)
}
TGZone(l, what, v, sx, sy) {
    refs := ECRefs(l)
    switch what {
        case "ck":
            it := ECRow(l, v)
            if !IsObject(it) || !it.HasOwnProp("hits") || it.kind != "check"
                return true
            off := l.state.checked.Has(v)
            for h in it.hits {
                one := TGOne(refs[h.l], h.id), st := refs[h.l].state, d := ECIsDone(one, st)
                if off
                    st.checked.Has(h.id) && st.checked.Delete(h.id), one.max && st.tally.Has(h.id) && st.tally.Delete(h.id)
                else if !d
                    st.checked[h.id] := 1
            }
            ECSaveRefs(refs, it)
        case "tm", "tp", "tn":
            it := ECRow(l, v)
            if !IsObject(it)
                return true
            if it.kind = "check" {
                h := it.hits[1], own := refs[h.l].l, one := TGOne(refs[h.l], h.id), now := CLT(own.state, h.id)
                if what = "tn"
                    return (RLTAsk("How many so far? (0 - " it.max ")", now, (t) => IsInteger(t := Trim(t)) ? (ECPut(own, one, Integer(t)), ECRefresh()) : 0), true)
                return (ECPut(own, one, now + (what = "tp" ? 1 : -1)), true)
            }
            if what = "tn"
                return (RLTAsk("How many so far? (0 - " it.max ")", ECHave(it, l.state), (t) => IsInteger(t := Trim(StrReplace(t, ","))) ? (ECPut(l, it, Integer(t)), ECRefresh()) : 0), true)
            ECPut(l, it, ECHave(it, l.state) + (what = "tp" ? 1 : -1) * it.step)
        case "sg":
            ECScroomLaunch()
        case "kc", "sa":
            it := ECRow(l, v), h := it.hits[1], own := refs[h.l].l, one := TGOne(refs[h.l], h.id), what = "sa" ? ECAutoGrips(own, one) : ECGripLink(own, one)
        case "gx":
            id := refs[Integer(v)].l.id
            for i, x in l.refs.Clone()
                if x = id {
                    l.refs.RemoveAt(i)
                    break
                }
            ECSaveState(l)
        case "ga":
            names := [], at := Map()
            for o in ECLists
                if o.type != "Together" && !ECHasRef(l, o.id)
                    names.Push(s := o.title (ECWhose(o) = "" ? "" : "  (" ECWhose(o) ")")), at[s] := o.id
            if !names.Length
                return (PRTip("Every list is in it already. + NEW makes another one."), true)
            RLTDropdown(names, sx, sy, 260, (t) => (l.refs.Push(at[t]), ECSaveState(l), ECRefresh()), "")
        default: return false
    }
    return true
}
ECHasRef(l, id) {
    for x in l.refs
        if x = id
            return true
    return false
}
ECPickList(x, y) {
    names := [], at := Map()
    for i, o in ECLists
        names.Push(s := o.title "  ·  " Floor(ECPart(o) * 100 + 0.0001) " %"), at[s] := i
    if names.Length
        RLTDropdown(names, x, y, 262, (t) => (ECSelect(at[t]), ECRefresh()), names[Min(ECSel, names.Length)])
}
ECBank(l, it, sx, sy) {
    if !IsObject(it) || !it.HasOwnProp("bank")
        return
    item := it.bank = "Valu" ? ABSilver : it.bank, left := it.max - ECHave(it, l.state)
    Take(id, n) {
        if n && ABDo("used for " l.title, [{id: id, item: item, n: -n}])
            ECPut(l, it, ECHave(it, l.state) + n, false), ECRefresh()
    }
    Picked(id) {
        most := Min(left, ABHas1(ABOne(id), item))
        if most <= 1
            return Take(id, most)
        RLTAsk("How many do you take? (" CLNum(most) " at most)", most, (t) => (n := ABNumber(t)) = "" ? 0 : Take(id, Min(n, most)), sx - 60, sy, 200)
    }
    ABPick("Which account do you take it from?", item, false, Picked, sx - 120, sy, , it.bank = "Valu" ? true : item = ABSilver ? false : "")
}
ECFlower(l, sx, sy) => ABPick("Which account has the Phoenix Flower?", ABFlower, false, (id) => ABDo("used for " l.title, [{id: id, item: ABFlower, n: -1}]) ? ECFlowerUsed(l) : 0, sx, sy, , "")
ECFlowerUsed(l) {
    l.state.tally["pf"] := Max(0, CLT(l.state, "pf") - 1), ECSaveState(l), ECRefresh()
    PRTip("One Phoenix Flower less. Count the grip it gives you as always.")
}
ECPut(l, it, n, made := true) {
    if l.type = "Together"
        refs := ECRefs(l), TGPut(refs, it, n), ECSaveRefs(refs, it)
    else if ECCustom(l)
        CLPut(l.state, it.id, n, made)
    else
        l.state.tally[it.id] := Max(0, Min(it.max, n) - (ECHave(it, l.state) - CLT(l.state, it.id)))
    ECSaveState(l)
    if ECCustom(l) && SubStr(it.id, 1, 2) = "s_"
        KCLinkSet(ECGripTag(l, it.id), CLT(l.state, it.id))
}
ECStepDone(l, id) {
    for it in ECItems(l.type, l.state)
        if it.id = id
            return CLDone(it, l.state)
    return false
}
ECGoal(l, gid) {
    for goal in l.state.goals
        if goal.gid = gid
            return goal
    return {n: 0}
}
ECOptVal(l, id) => SubStr(id, 1, 3) = "kb_" ? CLGoalVal(ECGoal(l, SubStr(id, 4)), "keep", 0) : SubStr(id, 1, 3) = "ro_" ? ECGoal(l, SubStr(id, 4)).one : SubStr(id, 1, 3) = "rd_" ? CLGoalVal(ECGoal(l, SubStr(id, 4)), "done", 0) : ECGoal(l, SubStr(id, 3)).n
ECAddGoal(l, goal) => (CLAddGoal(l.state, goal), ECSaveState(l), ECRefresh())
ECForget(state, goal) {
    for id in state.checked.Clone()
        if InStr(id, "s_" goal.gid "_") = 1 || id = "l_" goal.gid
            state.checked.Delete(id)
    for id in state.tally.Clone()
        if InStr(id, "s_" goal.gid "_") = 1 || id = "l_" goal.gid
            state.tally.Delete(id)
}
ECStep(l, id, by, to := "") {
    if id = "ac"
        l.state.tally["ac"] := Max(1, Min(999, to = "" ? CLAccounts(l.state) + by : to)), l.state.tally["dn"] := Min(CLT(l.state, "dn"), l.state.tally["ac"])
    else if SubStr(id, 1, 2) = "n_"
        goal := ECGoal(l, SubStr(id, 3)), goal.n := Max(1, Min(99999, to = "" ? goal.n + by : to))
    else if SubStr(id, 1, 3) = "kb_"
        goal := ECGoal(l, SubStr(id, 4)), goal.keep := Max(0, Min(CLBoundsMax, to = "" ? CLGoalVal(goal, "keep", 0) + 10 * by : to))
    else if RegExMatch(id, "^sk_(\d+)_(\w+)$", &m) {
        goal := ECGoal(l, m[1])
        for cls in CLPath(goal.cls, goal.via)
            if CLId(cls) = m[2]
                CLSetSkills(goal, cls, goal.sk[cls] + by)
    }
    ECSaveState(l)
}

ECAddPicked(l, item) {
    if item = "TYPE A NAME…"
        return RLTAsk("Spell name", "", (t) => (ECAddSpell(l.state.spells, t), ECSaveState(l), ECRefresh()))
    ECAddSpell(l.state.spells, item)
    ECSaveState(l)
    ECRefresh()
}

ECScroomAccs() {
    out := [], open := []
    for a in YAAll()
        for f in YAFlags(a.v)
            if RegExReplace(StrUpper(f), "[^A-Z]") ~= "^SCROOMGRIPACC(OUNT)?S?$" {
                (RMWindow(a.v) ? open : out).Push(a.id)
                break
            }
    for id in out
        open.Push(id)
    return open
}
global ECAutoTag := IniRead(RLTINI, "EdictChecklist", "ScroomGrips", "")
ECAutoSet(tag) {
    global ECAutoTag := tag
    IniWrite tag, RLTINI, "EdictChecklist", "ScroomGrips"
    ECRefresh()
}
ECAutoGrips(l, it) {
    tag := ECGripTag(l, it.id)
    if ECAutoTag = tag
        return ECAutoSet("")
    if !ECScroomAccs().Length
        return ECScroomLaunch()
    if !YARead
        return PRTip("Turn on FROM THE GAME first (ACCOUNTS: click an account, by DAY): its lost lives come from there.")
    if KCGet("TempFor", "") = tag && KCOn("TempOn")
        KCLinkEnd()
    ECAutoSet(tag)
    PRTip("Every life your Scroom grip account loses counts here now. Keep its window open, not minimized.")
}
ECScroomDied(id, was, lives, kind) {
    if ECAutoTag = ""
        return
    ok := false
    for a in ECScroomAccs()
        ok := ok || a = id
    if !ok
        return
    p := StrSplit(ECAutoTag, "|"), grips := 0
    if !ECLists.Length
        ECLoad()
    for l in ECLists
        if RegExReplace(l.file, "^.*\\") = p[1] {
            who := l.HasOwnProp("account") && l.account != "" ? YAGet(l.account) : YACur()
            for it in ECItems(l.type, l.state)
                if it.id = p[2] && it.max
                    grips := CLT(l.state, it.id) + CLDeathGrips(was, lives, kind, IsObject(who) && who.id != id ? YAV(who.v, "Account|Race") : "", it.text)
        }
    if !grips || !IsObject(r := ECGripCount(ECAutoTag, grips))
        return ECAutoSet("")
    KCLinkSet(ECAutoTag, r.n)
    ToolTip r.n >= r.max ? "That's all " r.max " grips (" r.title ")." : "Grips: " r.n " / " r.max, , , 9
    SetTimer () => ToolTip(, , , 9), r.n >= r.max ? -4000 : -1500
    if r.n >= r.max
        ECAutoSet("")
}
ECScroomLaunch() {
    ids := ECScroomAccs()
    if !ids.Length
        return PRTip("No Scroom grip account yet: on the ACCOUNTS page, give your Scroom account the tag `"Scroom Grip Acc`".")
    if ids.Length = 1
        return YALaunchMany(ids, , false)
    items := []
    loop ids.Length
        items.Push(A_Index = ids.Length ? "ALL " ids.Length : A_Index " OF " ids.Length)
    Pick(t) {
        n := InStr(t, "ALL") ? ids.Length : Integer(StrSplit(t, " ")[1]), some := []
        loop n
            some.Push(ids[A_Index])
        YALaunchMany(some, , false)
    }
    CoordMode "Mouse", "Screen"
    PSMouse &mx, &my
    RLTDropdown(items, mx - 60, my + 14, 160, Pick, "")
}
