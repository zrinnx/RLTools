; ============================================================================
;  Cooldown indicators  -  a feature of RLTools (RLTools.ahk includes this file).
;  Small pixel medallions above the right end of the HEALTH bar (Deepwoken-inspired), always shown while on.
;  On cooldown a circle turns dark and the seconds left float above it (no background); ready = peach.
;  One shared framework (CDList); each cooldown = label, pixel icon, seconds, trigger.
;    Dash (Q): 1.4 s (user, 2026-11-28). Snap: 3 s global (user, 2026-11-29), started by a right click (= snap)
;    while the selected slot holds a taught spell with a snap range (Spell Watch).
;    Potion (user, 2026-11-29): a left click (not on the hotbar) while a taught potion is ALREADY selected starts
;    a 1.5 s drink (inventory open or closed). A hotbar key or a change of the selected item during it cancels it,
;    with nothing left pending; only a finished drink starts the cooldown. Logic: CooldownLogic.ahk.
;    Potions are taught from this row's POTIONS button (the Alchemist's potions, recipes.ini).
;  MATCH FRAME (Settings, 2026-12-06): the rings take the General Overlay DEF. FRAME's colour or gradient.
;  Durations: settings.ini [Cooldowns] Dash=1.4, Snap=3, Potion=6 (seconds). MOVE (FEATURES row) drags them.
; ============================================================================
#Include %A_LineFile%\..\CooldownLogic.ahk

global CDEnabled := IniRead(RLTINI, "Features", "Cooldowns", 0) = 1
global CDW := 30, CDH := 50                         ; one indicator canvas: countdown text on top, medallion below
global CDK := 2 / 3                                 ; drawn at 2/3 of the canvas size (20 px medallion at 1080p)
; default spot at 1080p: the right-most medallion's right edge at the health bar's right end (205 px right of
; centre), its bottom just above the bar's top (y 945). In 1080p pixels: x from centre, y up from the bottom.
global CDBaseX := 205 - 30 * 2 / 3, CDBaseY := 1080 - 941 + 50 * 2 / 3
; offset of the right-most indicator from the default spot, in 1080p pixels (MOVE changes it)
global CDDX := Number(IniRead(RLTINI, "Cooldowns", "DX", 0)), CDDY := Number(IniRead(RLTINI, "Cooldowns", "DY", 0))
global CDMoving := false
global CDMatch := IniRead(RLTINI, "Cooldowns", "MatchFrame", 1) = 1        ; in the DEF. FRAME's colour (user, 2026-12-06)
global CDCircle := CDMedallionRows(15)          ; drawn at 2 px per pixel (30 px at 1080p)
; the icon: a small arrow going round in a circle (11 x 11)
; (Deepwoken's dash/roll icon is a curling arrow on a dark centre; this is the same idea, 7 x 7)
global CDArrow := [".XXXX..", "X....X.", "X...XXX", "X....X.", "X......", ".X...X.", "..XXX.."]   ; 7 x 7
; the snap icon: a little spark, like the gold one on snap swords (7 x 7)
; the potion icon: a little bottle (7 x 7)
global CDBottleIcon := ["..XXX..", "..X.X..", ".X...X.", "X.....X", "X.XXX.X", "X.....X", ".XXXXX."]
global CDPotion := CDPotionNew()                     ; the drink in progress (see CooldownLogic.ahk)
global CDSparkIcon := ["...X...", "..XXX..", ".X.X.X.", "XXX.XXX", ".X.X.X.", "..XXX..", "...X..."]
global CDList := [{key: "Dash", icon: CDArrow, secs: Number(IniRead(RLTINI, "Cooldowns", "Dash", 1.4)), until: 0
    , ov: RLTOverlayNew(true)}
    , {key: "Potion", icon: CDBottleIcon, secs: Number(IniRead(RLTINI, "Cooldowns", "Potion", 6)), until: 0
    , ov: RLTOverlayNew(true)}]
OnMessage(0x201, RLTP(CDClick))
SetTimer RLTP(CDWatch), 500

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
}

; triggers: Q = Dash, right click with a snap spell selected = Snap (both still go to the game)
CDHI(*) => CDEnabled && RLTCanAct()
CDInit() {
    HotIf CDHI
    Hotkey "~*q", (*) => CDStart("Dash")
    ; snap: off for now. Snap cooldowns depend on the spell snapped (user, 2026-11-30): an update after the first
    ; version. To bring it back, put the Snap entry back in CDList and this line back:
    ; Hotkey "~*RButton", (*) => CDSnapClick()
    HotIf
    SetTimer RLTP(CDClickPoll), 30
}

; potion clicks: the left button is watched, not hooked. A ~*LButton hotkey here next to the teach box's
; *LButton one made AutoHotkey lose the button's up, and the box locked every click outside Roblox (user,
; 2026-11-30). Polling can't block or swallow anything.
global CDClickState := {down: false}
CDClickPoll() {
    if CDPressEdge(CDClickState, GetKeyState("LButton")) && CDEnabled && RLTCanAct()
        CDPotionClicked()
}

; ---- potion drinking
CDPotionClicked() {
    global CDPotion
    slot := 0, isPotion := false, onBar := false
    try slot := SWCurSlot(), isPotion := SWSelectedIsPotion()
    MouseGetPos &mx, &my
    try if IsObject(hb := SWBox("Hotbar"))
        onBar := mx >= hb.x && mx < hb.x + hb.w && my >= hb.y && my < hb.y + hb.h
    ; a click in the open inventory counts too (user, test run 9); if it picks another item, the change of
    ; selection cancels the drink (CDPotionWatch)
    if onBar && CDPotion.pending {                   ; a hotbar click while drinking selects / puts it away
        CDPotionCancel(CDPotion), SetTimer(RLTP(CDPotionWatch), 0)
        return
    }
    if CDPotionClick(CDPotion, A_TickCount, isPotion, slot, onBar, !CDCanStart(CDFind("Potion").until, A_TickCount))
        SetTimer RLTP(CDPotionWatch), 50
}

; while drinking: a change of the selected item cancels; 1.5 s without one = drunk, start the cooldown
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

; Spell Watch calls this on every hotbar key (1-0, -, =), inventory open or closed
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
        if c.key = key && CDCanStart(c.until, A_TickCount) {   ; pressing again during the cooldown doesn't restart it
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
    for c in CDList
        if c.until > A_TickCount
            return true
    return false
}

; while something is cooling: redraw ~30 times a second; then draw everything "ready" once and stop
CDTick() {
    if CDMoving
        return
    CDRefresh()
    if !CDCooling()
        SetTimer RLTP(CDTick), 0
}

; the indicators are always there while the feature is on; this keeps them placed if the window changes
CDWatch() {
    if !CDMoving && !(CDEnabled && RLTOverlayNow)    ; none may be left behind
        for c in CDList
            if c.ov.shown
                RLTOverlayHide(c.ov)
    if CDEnabled && RLTOverlayNow && !CDMoving && !CDCooling()
        CDRefresh()
}

CDRefresh() {
    was := Critical("On")                            ; all of them in one go: hidden in between, the potion one was drawn
    try {                                            ; again and stayed (user, 2026-12-08)
        if CDEnabled && (RLTOverlayNow || CDMoving && RLTShownNow)
            for slot, c in CDList {
                left := Max(0, c.until - A_TickCount)
                CDDrawAt(c, slot, left / 1000)
            }
    } finally
        Critical(was)
}

CDHideAll() {
    SetTimer RLTP(CDTick), 0
    SetTimer RLTP(CDPotionWatch), 0
    CDPotionCancel(CDPotion)
    for c in CDList {
        c.until := 0
        RLTOverlayHide(c.ov)
    }
}

; slot 1 = right-most; just above the health bar's right end. The HUD keeps its size at every window size (the
; user's screenshots, 2026-11-30), so the medallions do too: same size, same distance from the bottom centre.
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

; Deepwoken-style medallion in Rogue Lineage colours: notched dark rim, copper ring, peach ring, brown centre
; with a cream icon. Cooling: everything dims and the seconds left float above it (no background).
CDDraw(g, c, secsLeft) {
    static kept := Map()
    cool := secsLeft > 0, how := CDFrameColor(), key := c.key "|" cool "|" how
    if !kept.Has(key) {
        if kept.Count > 20 {                         ; a gradient being edited makes many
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
    if cool {
        t := Format("{:.1f}", secsLeft)
        for d in [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, 1], [-1, 1], [1, -1]]
            RLText(g, t, d[1], 1 + d[2], CDW, 19, 16, RL.dark)          ; outline so it reads over the game (16 px x 2/3)
        RLText(g, t, 0, 1, CDW, 19, 16, 0xFFFFF8EE)
    }
}
CDDrawMedal(g, c, cool, how) {
    pal := cool ? Map("D", 0xFF2A1F14, "C", 0xFF8D7A63, "P", 0xFF6B5A47, "B", 0xFF3A2D22)
                : Map("D", RL.dark, "C", RL.copper, "P", RL.fill, "B", 0xFF564236)
    if how != "" {               ; the General Overlay frame's colour or gradient
        for p in CDCells(how, cool)
            RLChamfer(g, p[1] * 2, 20 + p[2] * 2, 2, 2, 0, p[3])
    } else
        RLPixelArt(g, CDCircle, 0, 20, 2, pal)
    RLPixelArt(g, c.icon, 8, 28, 2, Map("X", cool ? 0xFF9A8B78 : 0xFFFFF8EE))      ; cells 4-10: centred in 15 x 15
}

CDGetMatch() => CDMatch
CDSetMatch(on) {
    global CDMatch := on
    IniWrite on ? 1 : 0, RLTINI, "Cooldowns", "MatchFrame"
    CDRefresh()
}
; how the General Overlay's frame is recoloured (BOHow), "" = the indicators' own colours
CDFrameColor() {
    if !CDMatch || !IsSet(BOLayers) || !BOEnabled
        return ""
    for l in BOLayers
        if l.file = BODefFrame && !(l.HasProp("hidden") && l.hidden)
            return BOHow(l)
    return ""
}
; the medallion's cells [x, y, ARGB] in a colour or a gradient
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

; an n x n medallion (n = 15): D notched dark rim, C copper ring, P peach ring, B brown centre (about 9 wide,
; room for a 7 x 7 icon), "." outside. Notches stick out at the top, bottom and sides, like Deepwoken's.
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

; ------------------------------------------------------------------ MOVE
CDExtras() => [{zone: "x:Cooldowns:potions", label: "POTIONS"}, {zone: "x:Cooldowns:reset", label: "RESET"}
    , {zone: "x:Cooldowns:move", label: CDMoving ? "DONE" : "MOVE"}]
CDExtra(action) {
    global CDDX, CDDY
    if action = "potions"                            ; teach potions for the potion cooldown (Spell Watch's picker)
        SWTeachPotions()
    else if action = "move"
        CDMoving ? CDStopMoving() : CDStartMoving()
    else if action = "reset" {                       ; back to the default spot above the health bar
        if CDMoving
            CDStopMoving()
        CDDX := 0, CDDY := 0
        IniWrite 0, RLTINI, "Cooldowns", "DX"
        IniWrite 0, RLTINI, "Cooldowns", "DY"
        CDRefresh()
    }
}

CDStartMoving() {
    global CDMoving := true
    SetTimer RLTP(CDTick), 0
    for slot, c in CDList {                           ; draw them once where they are now, then let them be dragged
        CDDrawAt(c, slot, c.secs)
        RLTOverlayClickThrough(c.ov, false)
    }
    SetTimer RLTP(CDFollow), 15
    ToolTip "Drag the cooldowns where you want them, then click DONE in the menu."
    SetTimer () => ToolTip(), -3000
}

; while moving: the others keep their place beside the one being dragged (user, 2026-12-08: the potion one stayed)
global CDLead := 1
CDFollow() {
    if !CDMoving
        return SetTimer(RLTP(CDFollow), 0)
    try {
        WinGetPos &x, &y, , , CDList[CDLead].ov.hwnd
        for slot, c in CDList
            if slot != CDLead
                DllCall("SetWindowPos", "ptr", c.ov.hwnd, "ptr", 0, "int", Round(x + (CDLead - slot) * (CDW + 4) * CDK), "int", y
                    , "int", 0, "int", 0, "uint", 0x15)      ; no size, no order, no focus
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
    for c in CDList
        RLTOverlayClickThrough(c.ov, true)
    CDRefresh()
}

CDClick(wParam, lParam, msg, hwnd) {
    if !CDMoving
        return
    global CDLead
    for slot, c in CDList
        if hwnd = c.ov.hwnd {
            CDLead := slot
            PostMessage 0xA1, 2, , , hwnd
            return 0
        }
}
