global CZW := 880, CZH := 790, CZZones := Map(), CZPrev := 0, CZDrag := {on: false, px: 0, at: 0}
global CZWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Companion")
CZWin.BackColor := "2A1F14", CZWin.MarginX := 0, CZWin.MarginY := 0
global CZPic := CZWin.AddPicture("x0 y0 w" CZW " h" CZH " +0xE")
OnMessage(0x201, RLTP(PSMsg(CZClick)))
OnMessage(0x204, RLTP(PSMsg(CZRight)))
global CZMoveFn := RLTP(PSMsg(CZMove))
OnMessage(0x202, RLTP(PSMsg(CZUp)))
global CZStates := [["NORMAL", "STILL"], ["NORMAL", "BLINK"], ["NORMAL", "TALK"], ["HAPPY", "STILL"], ["HAPPY", "TALK"], ["SAD", "STILL"], ["SAD", "TALK"], ["ALARMED", "STILL"], ["ALARMED", "TALK"]]

CZShown() => DllCall("IsWindowVisible", "ptr", CZWin.Hwnd)
CZOpen() {
    if RLTMenuOpen() {
        WinGetPos &mx, &my, &mw, , RLTMenu
        x := mx + mw + 8, y := my
        MonitorGetWorkArea(MonitorUnder(mx, my), &l, &t, &r, &b), k := PSAt(mx, my)
        if x + CZW * k > r
            x := mx - 8 - CZW * k >= l ? mx - 8 - Round(CZW * k) : r - Round(CZW * k)
    } else
        MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b), k := PSAt(l, t), x := (l + r - Round(CZW * k)) // 2, y := (t + b - Round(CZH * k)) // 2
    x := Max(l, Min(x, r - Round(CZW * k))), y := Max(t, Min(y, b - Round(CZH * k)))
    CZWin.Show("x" x " y" y " w" CZW " h" CZH)
    PSRgn(CZWin.Hwnd, RLRgn(0, 0, CZW, CZH))
    RLTFront(CZWin)
    CZRender()
    SetTimer RLTP(CZTick), 700
}
CZTick() {
    global CZPrev
    if !CZShown()
        return SetTimer(RLTP(CZTick), 0)
    if !CZDrag.on
        CZPrev += 1, CZRender()
}
CZRender() {
    global CZZones := Map()
    if !CZShown() && RLTPreviewFile = ""
        return
    cur := CZId(), adv := CPGet("Advanced", 0) = 1, look := CPLookColour(CPGet("Look", "THEME"), RLCol(0xFFE6AB71))
    bmp := RLTCanvas(CZW, CZH, &g, , CZPic)
    RLFrame(g, 0, 0, CZW, CZH)
    RLText(g, "COMPANION", 18, 12, 300, 26, 18, RL.gold, 0)
    CZZones["close"] := [CZW - 40, 12, 26, 26], RLText(g, "✕", CZW - 40, 12, 26, 26, 16, RL.gold)
    Btn(z, label, x, y, w, h, kind := "normal", size := 11) {
        CZZones[z] := [x, y, w, h]
        RLBox(g, x, y, w, h, kind)
        RLTextFit(g, label, x + 4, y, w - 8, h, size, RL.ink, 1, 7)
    }
    RLText(g, "PICK ONE, OR MAKE YOUR OWN FROM YOUR PICTURES", 20, 44, CZW - 40, 18, 10, 0xFFC9B79C, 0)
    x := 20, y := 64
    for c in CZList() {
        w := Min(170, Max(80, 24 + 8 * StrLen(c.name)))
        if x + w > CZW - 20
            x := 20, y += 34
        Btn("use:" c.id, StrUpper(c.name), x, y, w, 28, c.id = cur ? "selected" : "normal"), x += w + 6
    }
    if x + 80 > CZW - 20
        x := 20, y += 34
    Btn("new", "+ NEW", x, y, 80, 28), y += 38
    if cur != "GEAR"
        Btn("rename", "RENAME", 20, y, 100, 26, , 10), Btn("delete", "DELETE", 126, y, 100, 26, , 10)
    y += 36
    py := y, h := CZHeight(cur), st := CZStates[Mod(CZPrev, CZStates.Length) + 1]
    RLChamfer(g, 20, py, 190, 190, 3, RL.copper), RLChamfer(g, 21, py + 1, 188, 188, 2, 0xFF1E1610)
    sp := CZSprite(cur, st[1], st[2], Min(150, CZDrag.on ? CZDrag.px : h), look)
    CZPut(g, sp, 20 + (190 - sp.w) // 2, py + 170 - sp.h)
    RLText(g, st[1] " · " st[2], 20, py + 194, 190, 18, 10, 0xFFC9B79C)
    sx := 236, sw := 330, now := CZDrag.on ? CZDrag.px : h
    RLText(g, "SIZE", 230, py, 120, 22, 13, RL.gold, 0)
    RLText(g, "TINY", sx - 6, py + 54, 60, 16, 9, 0xFFC9B79C, 0), RLText(g, "SCREEN", sx + sw - 54, py + 54, 60, 16, 9, 0xFFC9B79C, 2)
    f := CPSliderF(now), kx := sx + Round(f * sw)
    RLChamfer(g, sx, py + 38, sw, 6, 2, RL.dark), RLChamfer(g, sx + 1, py + 39, Max(1, kx - sx - 1), 4, 1, RL.copper)
    RLBox(g, kx - 7, py + 28, 14, 26, "selected")
    CZZones["slider"] := [sx - 10, py + 24, sw + 20, 34]
    Btn("px", now " PX", 230, py + 76, 110, 28, "input", 12), Btn("reset", "AS AT FIRST (60)", 346, py + 76, 140, 28, , 10)
    simple := RLTSimple && cur = "GEAR" && !adv
    if !simple {
        Btn("adv", "ADVANCED: " (adv ? "ON" : "OFF"), 230, py + 112, 160, 28, adv ? "selected" : "normal", 10)
        OBWrapText(g, "Every picture is sized to this height by itself (on 1440p and 4K a little bigger, like every panel). The number box goes"
            . " smaller or bigger than the slider. ADVANCED: a size for each picture, in %.", 230, py + 148, 350, 50, 9, 0xFFB8A488)
    }
    if simple {
        OBWrapText(g, "Your own companion from your own pictures: + NEW at the top.", 230, py + 120, 350, 40, 10, 0xFFB8A488)
        CZSettings(g, Btn)
        return RLTShow(bmp, g, CZPic)
    }
    gy := py + 222, cols := [130, 280, 430], have := CZHave(cur), rowH := adv ? 94 : 76
    for i, k in CPKinds
        RLText(g, k, cols[i], gy, 150, 18, 11, RL.gold)
    gy += 22
    for m in CPMoods {
        RLText(g, m, 20, gy + 22, 110, 24, 11, RL.gold, 0)
        for i, k in CPKinds {
            slot := CPSlotName(m, k), bx := cols[i] + 41
            RLChamfer(g, bx, gy, 68, 68, 3, RL.copper), RLChamfer(g, bx + 1, gy + 1, 66, 66, 2, 0xFF1E1610)
            if cur = "GEAR"
                RLPixelArt(g, CPGearArt(m, k = "TALK", k = "BLINK"), bx + 2, gy + 2, 2, CPGearPal(look), true)
            else {
                CZZones["slot:" slot] := [bx, gy, 68, 68]
                if have.Has(slot) && IsObject(s := CZSrc(cur, slot)) {
                    fw := s.w >= s.h ? 60 : Max(1, Round(60 * s.w / s.h)), fh := s.h >= s.w ? 60 : Max(1, Round(60 * s.h / s.w))
                    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", s.bmp, "int", bx + 34 - fw // 2, "int", gy + 34 - fh // 2, "int", fw, "int", fh)
                } else
                    RLText(g, slot = "normal-still" ? "PICK`n(needed)" : "PICK", bx, gy, 68, 68, 10, slot = "normal-still" ? 0xFFFFC24A : 0xFFC9B79C)
            }
            if adv
                Btn("pct:" slot, CZPct(cur, slot) "%", bx + 4, gy + 71, 60, 20, "input", 10)
        }
        gy += rowH
    }
    CZSettings(g, Btn)
    OBWrapText(g, cur = "GEAR" ? "The gear's own faces. + NEW makes a companion from your own pictures (PNG with a see-through background is best)."
        : "Click a box: pick a picture. Right click: take it out. Only NORMAL STILL is needed: a missing TALK or BLINK uses that mood's STILL, a missing mood uses NORMAL.",
        20, gy + 4, 560, 40, 9, 0xFFB8A488)
    RLTShow(bmp, g, CZPic)
}
global CZChoices := Map("pers", ["Personality", "FRIENDLY"], "chat", ["Chatter", "RARELY"], "side", ["Side", "LEFT"], "bubble", ["Bubble", "AUTO"], "look", ["Look", "THEME"])
CZSettings(g, Btn) {
    x := 612, w := CZW - x - 20
    RLChamfer(g, x - 12, 44, 1, CZH - 64, 0, RL.copper)
    Row(z, title, why, &y) {
        RLText(g, title, x, y, w, 18, 11, RL.gold, 0)
        Btn("ch:" z, z = "pers" ? CPPers() : CPGet(CZChoices[z][1], CZChoices[z][2]), x, y + 20, z = "pers" ? w - 92 : w, 28, , 11)
        if z = "pers"
            Btn("lines", "LINES…", x + w - 86, y + 20, 86, 28, , 11)
        OBWrapText(g, why, x, y + 51, w, 28, 9, 0xFFB8A488)
        y += 80
    }
    y := 44
    RLText(g, "HOW IT ACTS", x, y, w, 22, 13, RL.gold, 0), y += 30
    Row("pers", "PERSONALITY", "How it talks. LINES…: change what it says. Your own personality: + NEW in the list.", &y)
    Row("chat", "RANDOM LINES", "Something now and then, when nothing happens.", &y)
    RLText(g, "WHERE IT IS", x, y, w, 22, 13, RL.gold, 0), y += 30
    Row("side", "SIDE", "MOVED: where you dragged it in the game (drag it to move it).", &y)
    Row("bubble", "SPEECH BUBBLE", "Its left, right, above or below it (AUTO: the side away from the screen's edge). No room there: the other way.", &y)
    Row("look", "GEAR'S COLOUR", "THEME: your RLTools theme's colour. CUSTOM: any colour.", &y)
    pal := CPGearPal(CPBody(), CPGearMore()), sw := (w - 12) // 3
    for i, s in [["FACE", "ColFace", "F"], ["EYES", "ColEyes", "E"], ["CHEEKS", "ColCheeks", "P"]] {
        sx := x + (i - 1) * (sw + 6), own := CPCol(s[2]) != ""
        RLText(g, s[1], sx, y - 6, sw, 16, 10, RL.gold)
        CZZones["col:" s[2]] := [sx, y + 10, sw, 26]
        RLChamfer(g, sx, y + 10, sw, 26, 2, RL.copper), RLChamfer(g, sx + 2, y + 12, sw - 4, 22, 1, pal[s[3]])
        if !own
            RLText(g, "AS MADE", sx, y + 10, sw, 26, 9, (pal[s[3]] >> 8 & 0xFF) > 140 ? RL.ink : 0xFFF4D4AC)
    }
    y += 44
    RLText(g, "WITH A GENERAL OVERLAY PRESET", x, y, w, 18, 11, RL.gold, 0)
    if (pn := PRActive("general")) = ""
        OBWrapText(g, "Open or make a GENERAL OVERLAY preset first (PRESETS page).", x, y + 20, w, 28, 9, 0xFFB8A488), y += 52
    else {
        if CPInPreset(pn)
            Btn("preset", "KEEP THIS ONE WITH " StrUpper(pn), x, y + 20, w - 76, 28, , 10), Btn("unpreset", "✕ STOP", x + w - 70, y + 20, 70, 28, , 10)
            , OBWrapText(g, "✓ " pn " has a companion: opening it puts that one and its colours in. KEEP THIS ONE: what you have now instead.", x, y + 51, w, 28, 9, 0xFFB8A488)
        else
            Btn("preset", "KEEP THIS ONE WITH " StrUpper(pn), x, y + 20, w, 28, , 10)
            , OBWrapText(g, "Opening that preset will put this companion and its colours in (you can still change it after).", x, y + 51, w, 28, 9, 0xFFB8A488)
        y += 82
    }
    Btn("test", "TEST: SAY SOMETHING", x, y + 2, w, 30, , 11), y += 40
    if !FileExist(MMCombatPng)
        OBWrapText(g, "Fights need Menu Macro's SET UP (MACROS page): until then it can't see a fight.", x, y, w, 40, 9, 0xFFFFC24A), y += 44
}
CZPickFrom(z) {
    switch z {
        case "pers":
            list := []
            for p, _ in CPLines()
                list.Push(p)
            list.Push("+ NEW PERSONALITY…"), cur := CPPers()
        case "chat": list := ["OFF", "RARELY", "SOMETIMES"]
        case "side": list := ["LEFT", "RIGHT", "MOVED"]
        case "bubble": list := ["AUTO", "LEFT", "RIGHT", "UP", "DOWN"]
        case "look": list := ["THEME", "SILVER", "GOLD", "IRON", "CUSTOM…"]
        default: return
    }
    if z != "pers"
        cur := CPGet(CZChoices[z][1], CZChoices[z][2])
    r := CZZones["ch:" z], PSMouse(&mx, &my)
    RLTDropdown(list, mx, my, 200, (t) => t = "CUSTOM…" ? CZColour("ColBody") : t = "+ NEW PERSONALITY…" ? CZPersNew() : (CPSet(CZChoices[z][1], t), CPRedraw(), CZRender()), cur)
}
CZPersNew() {
    MouseGetPos &mx, &my
    RLTAsk("NAME OF THE NEW PERSONALITY`nIt starts as a copy of " CPPers() ": then change its lines.", "", CZPersMade, mx, my, 300)
}
CZPersMade(s) {
    if (n := CPNameOk(s)) = ""
        return
    if CPLines().Has(n)
        return PRTip("There's already one called " n)
    own := CPOwn(), m := Map()
    for k, list in CPLines()[CPPers()]
        m[k] := list.Clone()
    own[n] := m, CPOwnSave(own), CPSet("Personality", n), CZRender(), CZLines()
}
CZLines() {
    p := CPPers(), lines := CPLines().Get(p, Map()), made := CPMade().Has(p), own := CPOwn(), items := [], act := Map()
    for k in CPMoments
        t := CPMomentNames[k] "  (" (lines.Has(k) ? lines[k].Length : 0) ")" (made && own.Has(p) && own[p].Has(k) ? "  ✎" : ""), items.Push(t), act[t] := k
    if !made
        items.Push(t := "RENAME " p "…"), act[t] := "!rename", items.Push(t := "DELETE " p), act[t] := "!delete"
    else if own.Has(p) && own[p].Count
        items.Push(t := "AS MADE: UNDO YOUR CHANGES TO " p), act[t] := "!undo"
    PSMouse(&mx, &my)
    RLTDropdown(items, mx, my, 340, (t) => act.Has(t) ? CZLineDo(p, act[t]) : 0)
}
CZLineDo(p, a) {
    MouseGetPos &mx, &my
    own := CPOwn()
    switch a {
        case "!rename": return RLTAsk("NEW NAME FOR " p, p, (s) => CZPersRename(p, s), mx, my, 300)
        case "!delete":
            if MsgBox("Delete the personality " p "? Its lines are gone for good.", "Companion", "YesNo Icon? 0x40000 Owner" CZWin.Hwnd) = "Yes"
                own.Delete(p), CPOwnSave(own), CPSet("Personality", "FRIENDLY"), CPRedraw()
            return CZRender()
        case "!undo": return (own.Delete(p), CPOwnSave(own), CZRender())
    }
    txt := ""
    for s in CPLines().Get(p, Map()).Get(a, [])
        txt .= (A_Index > 1 ? "`n" : "") s
    RLTAsk(p ": " CPMomentNames[a] "`nOne line each: it picks one at random. {day} = the day in game, {kills} = kills this life."
        . (CPMade().Has(p) ? " Empty: its own lines again." : " Empty: it says nothing then."), txt, (s) => CZLinesKept(p, a, s), mx, my, 440, 10)
}
CZLinesKept(p, k, s) {
    own := CPOwn(), list := CPOwnLines(s)
    if !own.Has(p)
        own[p] := Map()
    if list.Length
        own[p][k] := list
    else if own[p].Has(k)
        own[p].Delete(k)
    if CPMade().Has(p) && !own[p].Count
        own.Delete(p)
    CPOwnSave(own), CZRender()
}
CZPersRename(p, s) {
    if (n := CPNameOk(s)) = "" || n = p
        return
    if CPLines().Has(n)
        return PRTip("There's already one called " n)
    own := CPOwn(), own[n] := own.Get(p, Map()), own.Delete(p), CPOwnSave(own)
    if CPGet("Personality", "") = p
        CPSet("Personality", n)
    CZRender()
}
CZColour(key) {
    cur := key = "ColBody" ? CPBody() : (c := CPCol(key)) != "" ? c : CPGearPal(CPBody())[key = "ColFace" ? "F" : key = "ColEyes" ? "E" : "P"]
    if !(c := OBAskColor(cur, CZWin.Hwnd))
        return
    CPSet(key, c & 0xFFFFFF)
    if key = "ColBody"
        CPSet("Look", "CUSTOM")
    CPRedraw(), CZRender()
}
CZSrc(id, slot) {
    if !CZ.src.Has(k := id "|" slot)
        if IsObject(s := CZLoadAny(CZDir(id) "\" slot ".png"))
            CZ.src[k] := s
    return CZ.src.Get(k, 0)
}
CZHit(lParam) {
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    for k, r in CZZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4]
            return k
    return ""
}
CZClick(wParam, lParam, msg, hwnd) {
    if hwnd != CZWin.Hwnd && hwnd != CZPic.Hwnd
        return
    z := CZHit(lParam)
    if z = "slider" {
        CZDrag.on := true, CZDrag.px := CZSliderAt(lParam << 48 >> 48), DllCall("SetCapture", "ptr", hwnd), OnMessage(0x200, CZMoveFn)
        return (CZRender(), 0)
    }
    if z != ""
        return (SetTimer(CZZone.Bind(z), -1), 0)
    PostMessage 0xA1, 2, , , CZWin
    return 0
}
CZSliderAt(x) => CPSliderPx((x - 236) / 330)
CZMove(wParam, lParam, msg, hwnd) {
    if !CZDrag.on
        return
    CZDrag.px := CZSliderAt(lParam << 48 >> 48)
    if A_TickCount - CZDrag.at > 40
        CZDrag.at := A_TickCount, CZRender()
    return 0
}
CZUp(wParam, lParam, msg, hwnd) {
    if !CZDrag.on
        return
    CZDrag.on := false, DllCall("ReleaseCapture"), OnMessage(0x200, CZMoveFn, 0)
    CZSetVal(CZId(), "Height", CZDrag.px), CZRender()
    return 0
}
CZRight(wParam, lParam, msg, hwnd) {
    if hwnd != CZWin.Hwnd && hwnd != CZPic.Hwnd
        return
    if SubStr(z := CZHit(lParam), 1, 5) = "slot:"
        SetTimer(() => (CZClear(CZId(), SubStr(z, 6)), CZRender()), -1)
    else if SubStr(z, 1, 4) = "col:"
        SetTimer(() => (IniDelete(RLTINI, "Companion", SubStr(z, 5)), CPSet("Look", CPGet("Look", "THEME")), CPRedraw(), CZRender()), -1)
    return 0
}
CZZone(z) {
    cur := CZId()
    MouseGetPos &mx, &my
    if z = "close"
        return CZWin.Hide()
    if SubStr(z, 1, 4) = "use:"
        return (CPSet("Use", SubStr(z, 5)), CPRedraw(), CZRender())
    if z = "new"
        return RLTAsk("NAME OF YOUR COMPANION", "", (s) => (id := CZNew(s)) != "" ? (CPSet("Use", id), CPRedraw(), CZRender()) : 0, mx, my, 260)
    if z = "rename"
        return RLTAsk("ITS NEW NAME", CZName(cur), (s) => (CZRename(cur, s), CZRender()), mx, my, 260)
    if z = "delete" {
        if MsgBox("Delete the companion " CZName(cur) "? Its pictures go to the Recycle Bin.", "Companion", "YesNo Icon? 0x40000 Owner" CZWin.Hwnd) = "Yes"
            CZDelete(cur), CPRedraw()
        return CZRender()
    }
    if z = "px"
        return RLTAsk("ITS HEIGHT IN PIXELS (4 TO 5000)", CZHeight(cur), (s) => IsNumber(s := Trim(s)) ? (CZSetVal(cur, "Height", CPHeightOf(s)), CZRender()) : 0, mx, my, 260)
    if z = "reset"
        return (CZSetVal(cur, "Height", 60), CZRender())
    if SubStr(z, 1, 3) = "ch:"
        return CZPickFrom(SubStr(z, 4))
    if z = "test"
        return CPSay("chatter", , true)
    if z = "lines"
        return CZLines()
    if SubStr(z, 1, 4) = "col:"
        return CZColour(SubStr(z, 5))
    if z = "preset" {
        CPToPreset(PRActive("general")), PRTip("Kept with " PRActive("general"))
        return CZRender()
    }
    if z = "unpreset"
        return (CPOffPreset(PRActive("general")), CZRender())
    if z = "adv"
        return (CPSet("Advanced", CPGet("Advanced", 0) = 1 ? 0 : 1), CZRender())
    if SubStr(z, 1, 4) = "pct:"
        return RLTAsk("THIS PICTURE'S SIZE (%, 10 TO 400)", CZPct(cur, slot := SubStr(z, 5)), (s) => IsNumber(s := Trim(s)) ? (CZSetVal(cur, "Pct-" slot, Max(10, Min(400, Round(s)))), CZRender()) : 0, mx, my, 260)
    if SubStr(z, 1, 5) = "slot:" {
        slot := SubStr(z, 6), p := StrSplit(slot, "-")
        CZWin.Opt("+OwnDialogs")
        f := FileSelect(1, , "A picture for " StrUpper(p[1]) " " StrUpper(p[2]), "Pictures (*.png; *.jpg; *.jpeg; *.bmp; *.gif)")
        if f != "" && (why := CZImport(cur, slot, f)) != ""
            PRTip("Not taken: " why)
        return CZRender()
    }
}
