#Include %A_LineFile%\..\CooldownLogic.ahk
#Include %A_LineFile%\..\Skills.ahk
#Include %A_LineFile%\..\SlotShade.ahk
#Include %A_LineFile%\..\BerserkLook.ahk
#Include %A_LineFile%\..\Dodges.ahk
#Include %A_LineFile%\..\CooldownRun.ahk
#Include %A_LineFile%\..\CdPanel.ahk

global CDEnabled := IniRead(RLTINI, "Features", "Cooldowns", 0) = 1
global CDW := 30, CDH := 50
global CDK := 2 / 3
global CDBaseX := 205 - 30 * 2 / 3, CDBaseY := 1080 - 941 + 50 * 2 / 3
global CDDX := Number(IniRead(RLTINI, "Cooldowns", "DX", 0)), CDDY := Number(IniRead(RLTINI, "Cooldowns", "DY", 0))
global CDMoving := false
global CDMatch := IniRead(RLTINI, "Cooldowns", "MatchFrame", 1) = 1
global CDCircle := CDMedallionRows(15)
global CDArrow := [".XXXX..", "X....X.", "X...XXX", "X....X.", "X......", ".X...X.", "..XXX.."]
global CDBottleIcon := ["..XXX..", "..X.X..", ".X...X.", "X.....X", "X.XXX.X", "X.....X", ".XXXXX."]
global CDPotion := CDPotionNew()
global CDSparkIcon := ["...X...", "..XXX..", ".X.X.X.", "XXX.XXX", ".X.X.X.", "..XXX..", "...X..."]
global CDList := [{key: "Dash", icon: CDArrow, secs: Number(IniRead(RLTINI, "Cooldowns", "Dash", 1.4)), until: 0
    , ov: RLTOverlayNew(true)}
    , {key: "Potion", icon: CDBottleIcon, secs: Number(IniRead(RLTINI, "Cooldowns", "Potion", 6)), until: 0
    , ov: RLTOverlayNew(true)}]
OnMessage(0x201, RLTP(PSMsg(CDClick)))
RLTRun("Cooldowns", CDWatch, 500, () => CDEnabled || CDMoving, true)

CDIsOn() => CDEnabled
CDOn() {
    global CDEnabled := true
    CDRefresh()
}
CDOff() {
    global CDEnabled := false
    if CDMoving
        CDStopMoving()
    CDHideAll()
}
CDView(show) {
    show ? CDRefresh() : CDHideAll()
    if show && CDCooling()
        SetTimer RLTP(CDTick), 33
}

CDHI(*) => CDEnabled && RLTCanAct()
CDInit() {
    RLTRunKeys("Cooldowns key", CDHI, ["~*q"], (*) => CDStart("Dash"), () => CDEnabled)
    RLTRun("Cooldowns clicks", CDClickPoll, 30, () => CDEnabled)
}

global CDClickState := {down: false}
CDClickPoll() {
    was := CDClickState.down, down := GetKeyState("LButton")
    clicked := CDPressEdge(CDClickState, down)
    if !clicked && !was && !down && DllCall("GetAsyncKeyState", "int", 1, "short") & 1
        clicked := true
    if clicked && CDEnabled && RLTCanAct()
        CDPotionClicked()
}

CDPotionClicked() {
    global CDPotion
    slot := 0, isPotion := false, onBar := false
    try slot := SWCurSlot(), isPotion := SWSelectedIsPotion()
    MouseGetPos &mx, &my
    try if IsObject(hb := SWBox("Hotbar"))
        onBar := mx >= hb.x && mx < hb.x + hb.w && my >= hb.y && my < hb.y + hb.h
    if onBar && CDPotion.pending {
        CDPotionCancel(CDPotion), SetTimer(RLTP(CDPotionWatch), 0)
        return
    }
    if CDPotionClick(CDPotion, A_TickCount, isPotion, slot, onBar, !CDCanStart(CDFind("Potion").until, A_TickCount))
        SetTimer RLTP(CDPotionWatch), 50
}

CDPotionWatch() {
    global CDPotion
    if !CDPotion.pending
        return SetTimer(RLTP(CDPotionWatch), 0)
    slot := 0
    try slot := SWCurSlot()
    if CDPotionSelection(CDPotion, slot)
        return SetTimer(RLTP(CDPotionWatch), 0)
    if CDPotionTick(CDPotion, A_TickCount) {
        SetTimer RLTP(CDPotionWatch), 0
        CDStart("Potion")
    }
}

CDPotionKeyPressed() {
    global CDPotion
    if CDPotionKey(CDPotion)
        SetTimer RLTP(CDPotionWatch), 0
}

CDSnapClick() {
    sel := ""
    try sel := SWSelected()
    if CDSnapTrigger(sel)
        CDStart("Snap")
}

CDStart(key) {
    for c in CDList
        if c.key = key && c.HasOwnProp("skill") && c.skill.name = "Awakened"
            CSDodgeRing(), CSDodgeClick(c)
        else if c.key = key && CDCanStart(c.until, A_TickCount) {
            c.until := A_TickCount + c.secs * 1000
            SetTimer RLTP(CDTick), 33
            CDTick()
        }
}

CDFind(key) {
    for c in CDList
        if c.key = key
            return c
}

CDCooling() {
    if CSDodgeOn() || CSBerserkOn()
        return true
    for c in CDList
        if c.until > A_TickCount
            return true
    return false
}

CDTick() {
    if CDMoving
        return
    CDRefresh()
    soon := false
    for c in CDList
        if c.until > A_TickCount && c.until - A_TickCount < 10500
            soon := true
    CSBerserkDraw()
    SetTimer RLTP(CDTick), !CDCooling() ? 0 : soon ? 33 : CSBerserkBurn() ? 90 : 250
}

CDWatch() {
    CSSync()
    if !CDMoving && !(CDEnabled && RLTOverlayNow)
        for c in CDList {
            if c.ov.shown
                RLTOverlayHide(c.ov)
        }
    if !CDMoving && !(CDEnabled && RLTOverlayNow)
        DOBHide()
    if !CDMoving && !(CDEnabled && RLTOverlayNow) && CSRune.ov && CSRune.ov.shown
        RLTOverlayHide(CSRune.ov), RLTOverlayHide(CSRune.ov2)
    if CDEnabled && RLTOverlayNow && !CDMoving && !CDCooling()
        CDRefresh()
}

CDRefresh() {
    was := Critical("On")
    try {
        if CDEnabled && (RLTOverlayNow || CDMoving && RLTShownNow) {
            slot := 0, dodges := false
            for c in CDList {
                left := Max(0, c.until - A_TickCount)
                if CSDodgeShow(c) {
                    RLTOverlayHide(c.ov), dodges := true
                    continue
                }
                if CSNoRing(c, left / 1000)
                    RLTOverlayHide(c.ov)
                else
                    CDDrawAt(c, ++slot, left / 1000)
            }
            if !dodges
                DOBHide()
        }
    } finally
        Critical(was)
}

CDHideAll() {
    SetTimer RLTP(CDTick), 0
    DOBHide()
    if CSRune.ov
        RLTOverlayHide(CSRune.ov), RLTOverlayHide(CSRune.ov2)
    SetTimer RLTP(CDPotionWatch), 0
    CDPotionCancel(CDPotion)
    for c in CDList {
        if !c.HasOwnProp("skill")
            c.until := 0
        RLTOverlayHide(c.ov)
    }
}

CDDrawAt(c, slot, secsLeft) {
    try WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
    catch
        return
    s := 1
    x := cx + cw / 2 + (CDBaseX + CDDX - (slot - 1) * (CDW + 4) * CDK) * s
    y := cy + ch - (CDBaseY - CDDY) * s
    bmp := RLTCanvas(CDW, CDH, &g, 0)
    CDDraw(g, c, secsLeft)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    RLTOverlayDraw(c.ov, bmp, x, y, s * CDK)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}

CDDraw(g, c, secsLeft) {
    static kept := Map()
    cool := secsLeft > 0, how := CDFrameColor(), key := (c.icon = "" ? "=" c.letters : c.key) "|" cool "|" how
    if !kept.Has(key) {
        if kept.Count > 40 {
            for k, b in kept
                DllCall("gdiplus\GdipDisposeImage", "ptr", b)
            kept.Clear()
        }
        bmp := RLTCanvas(CDW, CDH, &mg, 0)
        CDDrawMedal(mg, c, cool, how)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", mg)
        kept[key] := bmp
    }
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", kept[key], "int", 0, "int", 0, "int", CDW, "int", CDH)
    if secsLeft > 0 {
        t := CSSays(secsLeft)
        for d in [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, 1], [-1, 1], [1, -1]]
            RLText(g, t, d[1], 1 + d[2], CDW, 19, 16, RL.dark)
        RLText(g, t, 0, 1, CDW, 19, 16, 0xFFFFF8EE)
    }
}
CDDrawMedal(g, c, cool, how) {
    pal := cool ? Map("D", 0xFF2A1F14, "C", 0xFF8D7A63, "P", 0xFF6B5A47, "B", 0xFF3A2D22)
                : Map("D", RL.dark, "C", RL.copper, "P", RL.fill, "B", 0xFF564236)
    if how != "" {
        for p in CDCells(how, cool)
            RLChamfer(g, p[1] * 2, 20 + p[2] * 2, 2, 2, 0, p[3])
    } else
        RLPixelArt(g, CDCircle, 0, 20, 2, pal)
    if c.icon = ""
        return CSLetters(g, c.letters, cool ? 0xFF9A8B78 : 0xFFFFF8EE)
    RLPixelArt(g, c.icon, 8, 28, 2, Map("X", cool ? 0xFF9A8B78 : 0xFFFFF8EE))
}

CDGetMatch() => CDMatch
CDSetMatch(on) {
    global CDMatch := on
    IniWrite on ? 1 : 0, RLTINI, "Cooldowns", "MatchFrame"
    CDRefresh()
}
CDFrameColor() {
    if !CDMatch || !IsSet(BOLayers) || !BOEnabled
        return ""
    for l in BOLayers
        if l.file = BODefFrame && !(l.HasProp("hidden") && l.hidden)
            return BOHow(l)
    return ""
}
CDCells(how, cool) {
    o := IsNumber(how) ? "" : GRParse(how), geo := IsObject(o) ? GRGeo(o, 15, 15) : "", cells := []
    for ri, row in CDCircle
        loop parse row {
            if A_LoopField = "."
                continue
            c := IsObject(o) ? GRAt(o, GRSpot(geo, A_Index - 1, ri - 1)) : how
            cells.Push([A_Index - 1, ri - 1, A_LoopField = "D" ? (cool ? 0xFF2A1F14 : RL.dark) : CDShade(c, A_LoopField, cool)])
        }
    return cells
}

CDMedallionRows(n) {
    rows := [], h := n / 2
    loop n {
        y := A_Index - 1, row := ""
        loop n {
            x := A_Index - 1, dx := x + 0.5 - h, dy := y + 0.5 - h, r := Sqrt(dx * dx + dy * dy)
            notch := (Abs(dx) < 1.6 || Abs(dy) < 1.6) && r <= h
            row .= r > h - 0.5 && !notch ? "." : r > h - 1.3 ? "D" : r > h - 2.1 ? "C" : r > h - 2.9 ? "P" : "B"
        }
        rows.Push(row)
    }
    return rows
}

CDExtras() => [{zone: "x:Cooldowns:open", label: "SETTINGS"}, {zone: "x:Cooldowns:move", label: CDMoving ? "DONE" : "MOVE"}]
CDExtra(action) {
    global CDDX, CDDY
    if action = "open"
        CPOpen()
    else if action = "skills"
        CSMenu()
    else if action = "potions"
        SWTeachPotions()
    else if action = "move"
        CDMoving ? CDStopMoving() : CDStartMoving()
    else if action = "reset" {
        if CDMoving
            CDStopMoving()
        CDDX := 0, CDDY := 0
        global DOBX := 0, DOBY := 0
        IniWrite 0, RLTINI, "Cooldowns", "DodgeX"
        IniWrite 0, RLTINI, "Cooldowns", "DodgeY"
        IniWrite 0, RLTINI, "Cooldowns", "DX"
        IniWrite 0, RLTINI, "Cooldowns", "DY"
        CDRefresh()
    }
}

CDStartMoving() {
    CSSync()
    global CDMoving := true
    SetTimer RLTP(CDTick), 0
    for slot, c in CDList {
        if IsObject(d := CSDodgeRing()) && d = c {
            RLTOverlayHide(c.ov)
            continue
        }
        CDDrawAt(c, slot, c.secs)
        RLTOverlayClickThrough(c.ov, false)
    }
    DOBMove(true)
    SetTimer RLTP(CDFollow), 15
    ToolTip "Drag the cooldowns where you want them, then click DONE in the menu."
    SetTimer () => ToolTip(), -3000
}

global CDLead := 1
CDFollow() {
    if !CDMoving
        return SetTimer(RLTP(CDFollow), 0)
    try {
        WinGetPos &x, &y, , , CDList[CDLead].ov.hwnd
        for slot, c in CDList
            if slot != CDLead
                DllCall("SetWindowPos", "ptr", c.ov.hwnd, "ptr", 0, "int", Round(x + (CDLead - slot) * (CDW + 4) * CDK), "int", y
                    , "int", 0, "int", 0, "uint", 0x15)
    }
}

CDStopMoving() {
    global CDMoving := false, CDDX, CDDY
    CDMoving := true, CDFollow(), CDMoving := false
    c := CDList[1]
    try {
        WinGetPos &x, &y, , , c.ov.hwnd
        WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
        s := 1
        CDDX := (x - cx - cw / 2) / s - CDBaseX
        CDDY := CDBaseY - (cy + ch - y) / s
        IniWrite CDDX, RLTINI, "Cooldowns", "DX"
        IniWrite CDDY, RLTINI, "Cooldowns", "DY"
    }
    DOBMove(false)
    for c in CDList
        RLTOverlayClickThrough(c.ov, true)
    CDRefresh()
}

CDClick(wParam, lParam, msg, hwnd) {
    if !CDMoving
        return
    global CDLead
    if hwnd = DOBOv.hwnd
        return (PostMessage(0xA1, 2, , , hwnd), 0)
    for slot, c in CDList
        if hwnd = c.ov.hwnd {
            CDLead := slot
            PostMessage 0xA1, 2, , , hwnd
            return 0
        }
}
