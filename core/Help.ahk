#Include %A_LineFile%\..\HelpLogic.ahk
#Include %A_LineFile%\..\HelpPanel.ahk

global HLW := 400, HLH := 476, HLZones := Map(), HLHz := "", HLAt := 1, HLSpot := "", HLState := ""
global HLHeld := 0
global HLWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "RLTools tutorial")
HLWin.BackColor := "2A1F14", HLWin.MarginX := 0, HLWin.MarginY := 0
global HLPic := HLWin.AddPicture("x0 y0 w" HLW " h" HLH " +0xE")
OnMessage(0x201, RLTP(PSMsg(HLClick)))

HLOpen() => IsSet(HLWin) && DllCall("IsWindowVisible", "ptr", HLWin.Hwnd)
HLSaved() => HLClamp(IniRead(RLTINI, "Tutorial", "Step", 1))

HLAsk() {
    WinGetPos &mx, &my, , , RLTMenu
    items := HLOpen() ? ["HELP", "TUTORIAL: START OVER"] : HLSaved() > 1 ? ["HELP", "TUTORIAL: CONTINUE", "TUTORIAL: START OVER"] : ["HELP", "TUTORIAL"]
    items.Push("SETUP GUIDES")
    RLTDropdown(items, mx + RLTZones["hd:help"][1], my + 42, 210, HLPick)
}
HLPick(item) {
    if item = "HELP"
        return HPOpen()
    if item = "SETUP GUIDES"
        return HLGuides()
    HLStart(InStr(item, "CONTINUE") ? HLSaved() : 1)
}
HLGuides() {
    WinGetPos &mx, &my, , , RLTMenu
    items := [], at := Map()
    for i, s in HLSteps
        if s.HasProp("done") || s.HasProp("on") || s.HasProp("go") {
            ok := s.HasProp("done") ? HLDoneNow(s.done) : s.HasProp("on") && HLIsOn(s.on)
            items.Push(t := (ok ? "✓  " : "     ") s.title), at[t] := i
        }
    RLTDropdown(items, mx + RLTZones["hd:help"][1], my + 42, 320, (t) => HLStart(at[t]), "")
}
HLStart(n) {
    global HLHeld := 0
    if !RLTMenuOpen()
        RLTToggleMenu()
    if !HLOpen() {
        WinGetPos &mx, &my, , , RLTMenu
        MonitorGetWorkArea(MonitorUnder(mx, my), &l, , &r)
        k := PSAt(mx + 20, my + 20), hw := Round(HLW * k)
        if mx - hw - 8 < l
            mx := Max(l, Min(r - Round(RLTWinW * k), l + hw + 8)), RLTMenu.Move(mx)
        HLWin.Show("x" Max(l, mx - hw - 8) " y" my " w" HLW " h" HLH)
        PSRgn(HLWin.Hwnd, RLRgn(0, 0, HLW, HLH))
    }
    RLTFront(HLWin)
    SetTimer RLTP(HLWatch), 400
    HLGo(n)
}

HLGo(n) {
    global HLAt := HLClamp(n)
    IniWrite HLAt, RLTINI, "Tutorial", "Step"
    HLShowRow()
    HLRender()
}
HLShowRow() {
    global RLTTab, RLTSearch := ""
    MNSearchShut()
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
    if HLSpot[2] < RLTTop + 20 || HLSpot[2] + HLSpot[4] > RLTH - 40 {
        sc := RLTScroll.Has(RLTTab) ? RLTScroll[RLTTab] : 0
        RLTScroll[RLTTab] := RLTScrollGoal[RLTTab] := Max(0, sc + HLSpot[2] - (RLTTop + 140))
        RLTRenderMenu()
    }
}

HLFind() {
    global HLSpot := ""
    if HLOpen() && (z := HLSpotZone()) != "" && RLTZones.Has(z)
        HLSpot := RLTZones[z]
}
HLSpotZone() => (z := HLSteps[HLAt].zone, !RLTZones.Has(z) && RLTFoldedIn.Has(z) ? RLTFoldedIn[z] : z)
HLMark(g) {
    if !IsObject(HLSpot) || !RLTZones.Has(HLSpotZone())
        return
    if !(HLSteps[HLAt].zone ~= "^(hd|tab):") && (HLSpot[2] < RLTTop + 5 || HLSpot[2] + HLSpot[4] > RLTH - 11)
        return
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
        case "ram": return RMOn() && RM.at && !RM.bad
        case "accounts": return YAAll().Length > 0
        case "skills": return CSSkills().Length > 0
    }
    return false
}
HLNow() {
    s := HLSteps[HLAt]
    return (s.HasProp("on") && HLIsOn(s.on)) "|" (s.HasProp("done") && HLDoneNow(s.done)) "|" HLHz
}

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
    if HLHeld {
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
        return SetTimer(RLTP(HLWatch), RLTParkedHas(HLWin) ? 400 : 0)
    PSMouse &mx, &my, &win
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
    bmp := RLTCanvas(HLW, HLH, &g, , HLPic)
    RLFrame(g, 0, 0, HLW, HLH)
    RLText(g, "TUTORIAL", 18, 12, 120, 26, 18, RL.gold, 0)
    RLText(g, s.sec "  ·  STEP " HLAt " / " HLSteps.Length, 130, 12, HLW - 180, 26, 11, 0xFFC9B79C, 0)
    HLZones["close"] := [HLW - 40, 12, 26, 26]
    RLText(g, "✕", HLW - 40, 12, 26, 26, 16, HLHz = "close" ? 0xFFFFFFFF : RL.gold)
    RLChamfer(g, 18, 42, HLW - 36, 4, 0, 0x40E6AB71)
    RLChamfer(g, 18, 42, (HLW - 36) * HLAt // HLSteps.Length, 4, 0, RL.copper)
    RLTextFit(g, s.title, 18, 54, HLW - 36, 28, 18, RL.fill, 0, 13)
    OBWrapText(g, s.text, 18, 88, HLW - 34, 262, 14, 0xFFE8D9C0)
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
        case "back": (n := HLStep(HLAt, -1, RLTBasicsOn)) ? HLGo(n) : 0
        case "next": (n := HLStep(HLAt, 1, RLTBasicsOn)) ? HLGo(n) : HLClose(true)
        case "skip":
            if n := HLSkip(HLAt)
                HLGo(n)
        case "on", "go":
            if RLTCapturing != ""
                return
            HLShowRow()
            if z = "go"
                RLTDoZone(s.go)
            else if !HLIsOn(s.on)
                RLTDoZone("sw:" s.on)
            HLRender()
    }
}

HLClose(ended := false) {
    global HLHeld := 0
    if ended
        try IniDelete RLTINI, "Tutorial"
    HLWin.Hide()
    SetTimer RLTP(HLWatch), 0
    if RLTMenuOpen()
        RLTRenderMenu()
}

global HLNews := ""
HLBigNews() {
    global HLNews
    k := PSAt(A_ScreenWidth // 2, A_ScreenHeight // 2), w := Round(400 * k), bw := Round(124 * k), bh := Round(30 * k)
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +Border -DPIScale", "RLTools")
    g.BackColor := "2A1F14", g.MarginX := Round(16 * k), g.MarginY := Round(12 * k)
    font := RLFont.name != "" ? RLFont.name : "Segoe UI"
    g.SetFont("s" Round(14 * k) " bold cDDB98A", font)
    g.AddText("w" w, "RLTOOLS 3.0.0")
    g.SetFont("s" Round(10 * k) " norm cC9B79C", font)
    g.AddText("w" w, "A lot has changed: a new main window with pages, accounts, the bank, checklists, a companion, and much more."
        . "`n`nThe tutorial walks you through all of it, one step at a time, with the SETUP page early on (what RLTools has to be"
        . " shown once). You need both to use RLTools well.`n`nStart it now? (It's under the ? button any time.)")
    g.SetFont("s" Round(10 * k) " bold c2A1F14", font)
    fill := Format("{:06X}", RL.fill & 0xFFFFFF)
    for i, b in [["START THE TUTORIAL AND SETUP", () => HLStart(1)], ["LATER", () => 0]] {
        t := g.AddText((i = 1 ? "xm y+" Round(14 * k) : "x+" Round(8 * k) " yp") " w" (i = 1 ? w - bw - Round(8 * k) : bw) " h" bh " Center +0x200 +Border Background" fill, b[1])
        t.OnEvent("Click", HLNewsPick.Bind(b[2]))
    }
    g.OnEvent("Escape", (*) => HLNewsPick(() => 0))
    g.Show("Hide AutoSize"), g.GetPos(, , &gw, &gh)
    MonitorGetWorkArea(MonitorGetPrimary(), &l, &t_, &r, &b_)
    g.Show("x" (l + (r - l - gw) // 2) " y" (t_ + (b_ - t_ - gh) // 2)), HLNews := g
}
HLNewsPick(fn, *) {
    global HLNews
    try HLNews.Destroy()
    HLNews := "", fn.Call()
}
