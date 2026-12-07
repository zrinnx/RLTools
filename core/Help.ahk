; ============================================================================
;  Help - the ? button next to the menu's RLTOOLS title (user, 2026-12-06): HELP opens HELP.txt, TUTORIAL is a
;  small window beside the menu that goes through setting everything up (the steps: HelpLogic.ahk).
;  Each step switches the menu to its tab, scrolls to its row and outlines it there (HLMark), and has buttons that
;  turn the feature on and run its setup. SKIP goes on to the next section, END TUTORIAL stops it, the ✕ closes it
;  and keeps the place ([Tutorial] Step in settings.ini, not in presets).
; ============================================================================
#Include %A_LineFile%\..\HelpLogic.ahk

global HLW := 400, HLH := 476, HLZones := Map(), HLHz := "", HLAt := 1, HLSpot := "", HLState := ""
global HLHeld := 0                                   ; hidden for a box setup: 1 while boxing, then counts up
global HLWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "RLTools tutorial")
HLWin.BackColor := "2A1F14", HLWin.MarginX := 0, HLWin.MarginY := 0
global HLPic := HLWin.AddPicture("x0 y0 w" HLW " h" HLH " +0xE")
OnMessage(0x201, HLClick)

HLOpen() => DllCall("IsWindowVisible", "ptr", HLWin.Hwnd)
HLSaved() => HLClamp(IniRead(RLTINI, "Tutorial", "Step", 1))

; the ? button
HLAsk() {
    WinGetPos &mx, &my, , , RLTMenu
    items := HLOpen() ? ["HELP", "TUTORIAL: START OVER"] : HLSaved() > 1 ? ["HELP", "TUTORIAL: CONTINUE", "TUTORIAL: START OVER"] : ["HELP", "TUTORIAL"]
    RLTDropdown(items, mx + RLTZones["hd:help"][1], my + 42, 210, HLPick)
}
HLPick(item) {
    if item = "HELP"
        return HLText()
    HLStart(InStr(item, "CONTINUE") ? HLSaved() : 1)
}
HLText() {
    f := A_ScriptDir "\HELP.txt"
    if !FileExist(f) {
        MsgBox "HELP.txt is missing from the RLTools folder. UPDATE puts it back.", "RLTools", "Icon! 0x40000"
        return
    }
    try Run '"' f '"'
    catch
        try Run 'notepad.exe "' f '"'
}

HLStart(n) {
    global HLHeld := 0
    if !RLTMenuOpen()
        RLTToggleMenu()
    if !HLOpen() {                                   ; left of the menu: the other panels open on its right
        WinGetPos &mx, &my, , , RLTMenu
        MonitorGetWorkArea(MonitorUnder(mx, my), &l)
        HLWin.Show("x" Max(l, mx - HLW - 8) " y" my " w" HLW " h" HLH)
        DllCall("SetWindowRgn", "ptr", HLWin.Hwnd, "ptr", RLRgn(0, 0, HLW, HLH), "int", 1)
    }
    RLTFront(HLWin)
    SetTimer HLWatch, 400
    HLGo(n)
}

; show step n: here, and its row in the menu
HLGo(n) {
    global HLAt := HLClamp(n)
    IniWrite HLAt, RLTINI, "Tutorial", "Step"
    HLShowRow()
    HLRender()
}
HLShowRow() {
    global RLTTab
    s := HLSteps[HLAt]
    if !RLTMenuOpen()
        RLTToggleMenu()
    if RLTTab != s.tab {
        RLTTab := s.tab
        IniWrite RLTTab, RLTINI, "RLTools", "Tab"
    }
    RLTRenderMenu()
    if RLTTab = "EXTERNAL" || !IsObject(HLSpot) || s.zone ~= "^(hd|tab):"
        return
    if HLSpot[2] < RLTTop + 20 || HLSpot[2] + HLSpot[4] > RLTH - 40 {      ; scroll it to about a third down
        sc := RLTScroll.Has(RLTTab) ? RLTScroll[RLTTab] : 0
        RLTScroll[RLTTab] := Max(0, sc + HLSpot[2] - (RLTTop + 140))
        RLTRenderMenu()
    }
}

; the menu, before it drops what's scrolled out of sight: where the step's button is
HLFind() {
    global HLSpot := ""
    if HLOpen() && HLSteps[HLAt].zone != "" && RLTZones.Has(HLSteps[HLAt].zone)
        HLSpot := RLTZones[HLSteps[HLAt].zone]
}
; and the outline round it, last
HLMark(g) {
    if !IsObject(HLSpot) || !RLTZones.Has(HLSteps[HLAt].zone)
        return
    if !(HLSteps[HLAt].zone ~= "^(hd|tab):") && (HLSpot[2] < RLTTop + 5 || HLSpot[2] + HLSpot[4] > RLTH - 11)
        return                                       ; half scrolled away
    x := HLSpot[1] - 5, y := HLSpot[2] - 5, w := HLSpot[3] + 10, h := HLSpot[4] + 10
    for b in [[0, 0xFF2A1F14, 5], [1, 0xFFFFD34D, 3]] {
        o := b[1], t := b[3]
        for r in [[x + o, y + o, w - 2 * o, t], [x + o, y + h - o - t, w - 2 * o, t], [x + o, y + o, t, h - 2 * o], [x + w - o - t, y + o, t, h - 2 * o]]
            RLChamfer(g, r[1], r[2], r[3], r[4], 0, b[2])
    }
}

HLFeature(key) {
    for f in RLTAllRows()
        if f.key = key
            return f
    return ""
}
HLIsOn(key) => IsObject(f := HLFeature(key)) && f.isOn.Call()
HLDoneNow(k) {
    switch k {
        case "menukey": return RLTHotkeyName("MenuMacro") != ""
        case "gate": return FileExist(GATitlePng) != ""
        case "potions": return SWPotionPics.Count > 0
        case "bars": return IsObject(SWBox("Hotbar")) && IsObject(SWBox("ManaBar"))
        case "spells": return SWTaught.Count > 0
        case "inv": return IHItems.Length > 0
    }
    return false
}
HLNow() {
    s := HLSteps[HLAt]
    return (s.HasProp("on") && HLIsOn(s.on)) "|" (s.HasProp("done") && HLDoneNow(s.done)) "|" HLHz
}

; redraws when a feature was switched on, something was taught or the mouse moved to another button
; While you box something (any F1 setup) the menu and this window go away: they could be over it.
HLWatch() {
    global HLHz, HLHeld
    if RLTPickPrompt != "" {
        if !HLHeld && HLOpen()
            HLWin.Hide(), RLTMenu.Hide(), RLTRenderBtn()
            , HLHeld := 1
        else if HLHeld
            HLHeld := 1
        return
    }
    if HLHeld {                                      ; back a moment later: the box's picture is taken first
        if ++HLHeld < 4 || !RLTShownNow
            return
        HLHeld := 0
        if !RLTMenuOpen()
            RLTMenu.Show("NA")
        HLWin.Show("NA")
        RLTRenderMenu(), RLTRenderBtn(), HLRender()
        return
    }
    if !HLOpen()
        return SetTimer(HLWatch, RLTParkedHas(HLWin) ? 400 : 0)
    MouseGetPos &mx, &my, &win
    HLHz := ""
    if win = HLWin.Hwnd {
        WinGetPos &px, &py, , , HLWin
        HLHz := HLZoneAt(mx - px, my - py)
    }
    if HLNow() != HLState
        HLRender()
}
RLTParkedHas(win) {
    for p in RLTParked
        if p = win
            return true
    return false
}

HLRender() {
    global HLZones := Map(), HLState := HLNow()
    if !HLOpen() && RLTPreviewFile = ""
        return
    s := HLSteps[HLAt]
    bmp := RLTCanvas(HLW, HLH, &g)
    RLFrame(g, 0, 0, HLW, HLH)
    RLText(g, "TUTORIAL", 18, 12, 120, 26, 18, RL.gold, 0)
    RLText(g, s.sec "  ·  STEP " HLAt " / " HLSteps.Length, 130, 12, HLW - 180, 26, 11, 0xFFC9B79C, 0)
    HLZones["close"] := [HLW - 40, 12, 26, 26]
    RLText(g, "✕", HLW - 40, 12, 26, 26, 16, HLHz = "close" ? 0xFFFFFFFF : RL.gold)
    RLChamfer(g, 18, 42, HLW - 36, 4, 0, 0x40E6AB71)                        ; how far you are
    RLChamfer(g, 18, 42, (HLW - 36) * HLAt // HLSteps.Length, 4, 0, RL.copper)
    RLTextFit(g, s.title, 18, 54, HLW - 36, 28, 18, RL.fill, 0, 13)
    OBWrapText(g, s.text, 18, 88, HLW - 34, 258, 14, 0xFFE8D9C0)
    Btn(z, label, x, y, w, h, kind := "normal", size := 12) {
        HLZones[z] := [x, y, w, h]
        RLBox(g, x, y, w, h, HLHz = z ? "hover" : kind)
        RLText(g, label, x, y, w, h, size, RL.ink)
    }
    x := 18, y := 350
    if s.HasProp("on") {
        on := HLIsOn(s.on)
        if on
            RLBox(g, x, y, 112, 32, "selected"), RLText(g, "IT'S ON ✓", x, y, 112, 32, 12, RL.green)
        else
            Btn("on", "TURN IT ON", x, y, 112, 32)
        x += 120
    }
    if s.HasProp("go")
        Btn("go", s.label, x, y, 124, 32), x += 132
    if s.HasProp("done") && HLDoneNow(s.done)
        RLText(g, "SET ✓", x + 2, y, 100, 32, 13, RL.gold, 0)
    RLChamfer(g, 18, 392, HLW - 36, 1, 0, 0x80E6AB71)
    last := HLAt = HLSteps.Length, sk := HLSkip(HLAt)
    if HLAt > 1
        Btn("back", "BACK", 18, 402, 88, 30)
    if sk
        Btn("skip", "SKIP TO " HLSteps[sk].sec, 114, 402, 172, 30, "normal", 11)
    Btn("next", last ? "FINISH" : "NEXT", HLW - 18 - 88, 402, 88, 30, "selected")
    if !last
        Btn("end", "END TUTORIAL", 18, 438, HLW - 36, 24, "normal", 11)
    RLTShow(bmp, g, HLPic)
}

HLZoneAt(x, y) {
    for k, r in HLZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4]
            return k
    return ""
}
HLClick(wParam, lParam, msg, hwnd) {
    if hwnd != HLWin.Hwnd && hwnd != HLPic.Hwnd
        return
    z := HLZoneAt(lParam << 48 >> 48, lParam << 32 >> 48)
    if z = ""
        PostMessage 0xA1, 2, , , HLWin
    else
        SetTimer(HLZone.Bind(z), -1)
    return 0
}

HLZone(z) {
    s := HLSteps[HLAt]
    switch z {
        case "close": HLClose()
        case "end": HLClose(true)
        case "back": HLGo(HLAt - 1)
        case "next": HLAt = HLSteps.Length ? HLClose(true) : HLGo(HLAt + 1)
        case "skip":
            if n := HLSkip(HLAt)
                HLGo(n)
        case "on", "go":
            if RLTCapturing != ""                    ; already waiting for a key
                return
            HLShowRow()
            if z = "go"
                RLTDoZone(s.go)
            else if !HLIsOn(s.on)
                RLTDoZone("sw:" s.on)
            HLRender()
    }
}

; ended = start from the first step next time; else it keeps the place
HLClose(ended := false) {
    global HLHeld := 0
    if ended
        try IniDelete RLTINI, "Tutorial"
    HLWin.Hide()
    SetTimer HLWatch, 0
    if RLTMenuOpen()
        RLTRenderMenu()                              ; without the outline
}
