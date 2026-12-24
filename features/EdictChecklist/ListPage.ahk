LPSub() => ECLists.Length ? ECLists.Length (ECLists.Length = 1 ? " checklist" : " checklists") : "Edicts, classes and your own, with the maths."
LPDrawHead(g) {
    x := RLTWinW - 16
    for b in [["new", "+ NEW CHECKLIST ▾", 142, "normal"], ["edge", "TAB AT THE EDGE: " (EL.on && ECEnabled ? "ON" : "OFF"), 158, EL.on && ECEnabled ? "selected" : "normal"]]
        x -= b[3], LPBtn(g, b[1], b[2], x, 56, b[3], 28, b[4], 12), x -= 6
}
LPBtn(g, z, label, x, y, w, h, kind := "normal", size := 11) {
    RLTZones["li:" z] := [x, y, w, h]
    RLBox(g, x, y, w, h, RLTHz = "li:" z ? "hover" : kind), RLTextFit(g, label, x + 3, y, w - 6, h, size, RL.ink, 1, 8)
}
LPType(l) => l.type = "Custom" ? "CLASSES AND MORE" : l.type = "Together" ? l.refs.Length " LISTS AT ONCE" : l.type = "Build" ? "BUILD" : StrUpper(l.type) " EDICT"
LPNext(l, most) {
    out := []
    for it in ECRows(l) {
        if out.Length >= most
            break
        if it.kind ~= "^(check|tally|spells)$" && (!it.HasOwnProp("page") || it.page = "steps") && !ECIsDone(it, l.state)
            out.Push(it)
    }
    return out
}
LPNeeds(l, most) {
    have := [], rest := []
    for it in ECRows(l)
        if it.kind = "tally" && it.HasOwnProp("page") && it.page = "need" && !it.HasOwnProp("sub") && !ECIsDone(it, l.state)
            (it.HasOwnProp("bank") && it.bank != "" && ABHas(it.bank) ? have : rest).Push(it)
    have.Push(rest*)
    while have.Length > most
        have.Pop()
    return have
}
LPRender(g, y) {
    if !ECLists.Length
        ECLoad()
    x := YALX, w := YALW, y -= 4
    if !ECLists.Length {
        for i, s in ["No checklists yet.", "+ NEW CHECKLIST: the Seer, Healer and Blademaster edicts, the way to", "any class, two Necromancers, or one of your own."]
            RLText(g, s, x + 8, y + i * 20, w, 20, i = 1 ? 15 : 12, i = 1 ? RL.gold : YADim, 0)
        y += 90
    }
    for i, l in ECLists {
        z := "li:o:" i, hot := RLTHz = z, share := ECPart(l), who := ECWhose(l), next := LPNext(l, 1)
        RLTZones[z] := [x, y, w, 76], YACard(g, x, y, w, 76, i = ECSel, hot)
        RLTextFit(g, l.title, x + 14, y + 6, w - 130, 24, 15, RL.fill, 0, 9)
        RLTextFit(g, LPType(l), x + w - 124, y + 6, 110, 24, 10, RL.gold, 2, 7)
        RLTextFit(g, (who = "" ? "" : who "  ·  ") (next.Length ? "Next: " CLSplit(next[1].text).head : share >= 1 ? "All done" : ""), x + 14, y + 28, w - 28, 20, 12, YADim, 0, 9)
        ECBar(g, x + 14, y + 52, w - 28, 15, share, true), y += 82
    }
    LPDrawSide(g)
    return y + 6
}
LPDrawSide(g) {
    x := YAPX, y := 92, w := YAPW, h := RLTH - 108
    YACard(g, x, y, w, h)
    if !IsObject(l := ECCur())
        return RLText(g, "The open checklist shows here.", x, y, w, h, 13, YADim)
    RLTextFit(g, l.title, x + 14, y + 8, w - 28, 28, 18, RL.gold, 0, 10), yy := y + 40
    LPBtn(g, "show", EL.on ? "SHOW IT AT THE EDGE" : "OPEN ITS WINDOW", x + 14, yy, 176, 28, "selected", 12), LPBtn(g, "ec:more", "MORE ▾", x + w - 82, yy, 68, 28, , 12), yy += 36
    RLText(g, "FOR", x + 14, yy, 40, 26, 11, RL.gold, 0), who := ECWhose(l)
    LPBtn(g, "who", who = "" ? "no account: click to pick one" : who, x + 54, yy, w - 68, 26, "input", 12), yy += 34
    ECBar(g, x + 14, yy, w - 28, 17, ECPart(l), true), yy += 28
    left := y + h - 12 - yy, needs := LPNeeds(l, 4), steps := LPNext(l, Max(1, (left - (needs.Length ? needs.Length * 30 + 34 : 0) - 34) // 48))
    RLHeader(g, "NEXT", x + 14, yy, w - 28, 12), yy += 26
    if !steps.Length
        RLText(g, ECPart(l) >= 1 ? "All done." : "No steps left.", x + 14, yy, w - 28, 24, 13, RL.green, 0), yy += 28
    for it in steps {
        p := CLSplit(it.text), z := "ec:ck:" it.id, sub := it.HasOwnProp("names") ? it.names : p.more
        two := sub != "" && RLTextWidth(g, sub, 10) > w - 66, rh := two ? 60 : 44
        RLTZones["li:" z] := [x + 12, yy, w - 24, rh], hot := RLTHz = "li:" z
        if hot
            RLBox(g, x + 12, yy, w - 24, rh, "hover")
        RLBox(g, x + 18, yy + 12, 19, 19, "input")
        col := hot ? RL.ink : 0xFFFFF8EE, lines := ECLines(g, p.head, w - 70, 13)
        count := it.max ? "  (" CLNum(it.kind = "spells" ? l.state.spells.Length : CLT(l.state, it.id)) " / " CLNum(it.max) ")" : ""
        RLTextFit(g, p.head count, x + 46, yy + (sub = "" ? 10 : 3), w - 62, 22, 13, col, 0, 9)
        if sub != ""
            RLText(g, sub, x + 46, yy + 23, w - 62, two ? 34 : 18, two ? 10 : 11, hot ? RL.ink : it.HasOwnProp("names") ? 0xFF9CCB7E : YADim, 0)
        yy += rh + 4
    }
    if needs.Length {
        RLHeader(g, "STILL TO GET", x + 14, yy + 4, w - 28, 12), yy += 30
        for it in needs {
            n := it.HasOwnProp("bank") && it.bank != "" ? ABHas(it.bank) : 0
            RLTextFit(g, it.text, x + 14, yy, w - 204, 26, 12, 0xFFFFF8EE, 0, 8)
            RLTextFit(g, CLNum(ECHave(it, l.state)) " / " CLNum(it.max), x + w - 186, yy, 70, 26, 12, RL.gold, 2, 8)
            if n
                LPBtn(g, "ec:bk:" it.id, "IN BANK: " CLNum(n), x + w - 108, yy + 1, 94, 24, "selected", 11)
            yy += 30
        }
    }
}
LPOpen() {
    global RLTTab := "LISTS", RLTSearch := ""
    MNSearchShut(), IniWrite(RLTTab, RLTINI, "RLTools", "Tab")
    if RLTMenuOpen()
        RLTRenderMenu()
    else
        RLTToggleMenu()
}
LPZone(z) {
    WinGetPos &wx, &wy, , , RLTMenu
    r := RLTZones.Has("li:" z) ? RLTZones["li:" z] : [0, 0, 0, 0], sx := wx + r[1], sy := wy + r[2] + r[4]
    p := StrSplit(z, ":", , 2), v := p.Length > 1 ? p[2] : ""
    switch p[1] {
        case "new": return ECNew(sx - 50, sy)
        case "edge":
            on := !(EL.on && ECEnabled)
            if on && !ECEnabled
                ECEnable(), IniWrite(1, RLTINI, "Features", "EdictChecklist")
            ELSetOn(on)
        case "o": ECSelect(Integer(v)), ECRefresh()
        case "show": return ECOpen()
        case "who": return IsObject(l := ECCur()) ? ECWhoseAsk(l, sx, sy) : 0
        case "ec": ECZone(v, sx, sy)
    }
    RLTRenderMenu()
}

