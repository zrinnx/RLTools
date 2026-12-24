#Include %A_LineFile%\..\SnapLogic.ahk
global STFile := RegExReplace(A_LineFile, "[^\\]+$") "SnapTrainRun.ahk", STT := {hwnd: 0, on: false, at: 0, casts: 0, spell: "", now: -1}
global STW := 300, STH := 178, STZones := Map(), STHz := ""
global STPanel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Snap Trainer")
STPanel.BackColor := "2A1F14", STPanel.MarginX := 0, STPanel.MarginY := 0
global STPic := STPanel.AddPicture("x0 y0 w" STW " h" STH " +0xE")
OnMessage(0x201, RLTP(PSMsg(STClick))), OnMessage(0x80C0, STHello), OnMessage(0x80C3, STCasts)
RLTRun("Snap Trainer", STTick, 100, () => STT.on || STOpen())
STOpen() => DllCall("IsWindowVisible", "ptr", STPanel.Hwnd)
STExtras() => [{zone: "x:SnapTrainer:open", label: "OPEN"}]
STExtra(action) => STShow()
STShow() {
    if STOpen()
        return STPanel.Hide()
    sel := SWSpellInfo(CRSel.name != "" ? CRSel.name : IsObject(SWSelected()) ? SWSelected().name : "")
    if IsObject(sel) && STT.spell = "" && STSpell(sel.name, sel.sp.reg, sel.sp.snap) = ""
        STT.spell := sel.name
    WinGetPos &mx, &my, &mw, , RLTMenu
    MonitorGetWorkArea(MonitorUnder(mx, my), &l, &t, &r, &b)
    k := PSAt(mx + 20, my + 20), x := mx + mw + 8 + Round(STW * k) <= r ? mx + mw + 8 : Max(l, mx - Round(STW * k) - 8)
    STPanel.Show("NA x" x " y" Max(t, Min(my + 40, b - Round(STH * k))) " w" STW " h" STH)
    PSRgn(STPanel.Hwnd, RLRgn(0, 0, STW, STH))
    RLTFront(STPanel), RLTRunSync(), STRender()
}
STSays() {
    if STT.spell = ""
        return "Pick a spell, or take it in your hand."
    if !STT.on
        return "It has to be on your hotbar. Stand somewhere safe."
    switch STT.now {
        case 1: return "Casting."
        case 0: return "Taking it in your hand."
        case 2: return "Waiting: something else is in your hand."
        case 4: return STT.spell " isn't on your hotbar: put it there (1 to =)."
        case 5: return "Can't read your mana bar (SETUP > MANA BAR)."
    }
    return "Waiting for the game."
}
STRender() {
    global STZones := Map()
    if !STOpen() && RLTPreviewFile = ""
        return
    bmp := RLTCanvas(STW, STH, &g, , STPic)
    RLFrame(g, 0, 0, STW, STH), RLText(g, "SNAP TRAINER", 16, 10, 200, 24, 16, RL.gold, 0)
    STZones["close"] := [STW - 34, 10, 24, 24], RLText(g, "✕", STW - 34, 10, 24, 24, 15, RL.gold)
    RLTextFit(g, "SPELL", 16, 42, 60, 28, 12, RL.gold, 0)
    STZones["spell"] := [78, 42, STW - 94, 28], RLBox(g, 78, 42, STW - 94, 28, STT.on ? "disabled" : "normal")
    if STT.spell != ""
        SIDraw(g, STT.spell, 86, 48, 1)
    RLTextFit(g, STT.spell = "" ? "PICK ▾" : StrUpper(STT.spell) " ▾", 106, 42, STW - 132, 28, 12, STT.on ? RL.disText : RL.ink, 1, 8)
    RLTextFit(g, STSays(), 16, 74, STW - 32, 20, 11, 0xFFD9C7A8, 0, 8)
    STZones["go"] := [16, 98, STW - 32, 34], RLBox(g, 16, 98, STW - 32, 34, STT.on ? "selected" : "normal"), RLText(g, STT.on ? "STOP (F8)" : "START", 16, 98, STW - 32, 34, 14, RL.ink)
    RLTextFit(g, STT.casts " casts", 16, 138, 100, 24, 12, RL.gold, 0, 8)
    RLTextFit(g, "Any slot, also - and =. A backfire costs health.", 112, 138, STW - 128, 24, 9, 0xFFB8A488, 2, 7)
    RLTShow(bmp, g, STPic)
}
STClick(wParam, lParam, msg, hwnd) {
    if hwnd != STPanel.Hwnd && hwnd != STPic.Hwnd
        return
    PSMouse &mx, &my
    WinGetPos &wx, &wy, , , STPanel
    for z, r in STZones
        if mx - wx >= r[1] && mx - wx < r[1] + r[3] && my - wy >= r[2] && my - wy < r[2] + r[4] {
            switch z {
                case "close": STPanel.Hide()
                case "go": STKey()
                case "spell":
                    if STT.on
                        return 0
                    RLTDropdown(SnapNames(SWSpells), wx + r[1], wy + r[2] + r[4], r[3], (n) => (STT.spell := n, STT.casts := 0, STRender()), STT.spell)
            }
            return 0
        }
    PostMessage 0xA1, 2, , , STPanel
    return 0
}
STNow() {
    return RLTTyping || !RLTRobloxActive() || RLTPickPrompt != "" || AA.busy ? 3 : 1
}
STKey(*) {
    if STT.on
        return STStop()
    if RLTSuspended
        return PRTip("PAUSE ALL is on: press it again first.")
    i := SWSpellInfo(STT.spell)
    if !IsObject(i) || (why := STSpell(i.name, i.sp.reg, i.sp.snap)) != ""
        return PRTip(IsObject(i) ? why : "Pick a spell first.")
    try WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
    catch
        return PRTip("Open Roblox first.")
    b := SWManaBarAt(cw, ch), names := ""
    for k, s in SWSpells
        names .= (names = "" ? "" : "|") s.name
    STT.on := true, STT.at := A_TickCount, STT.hwnd := 0, STT.now := -1
    RLTryRun('"' RLTAhk("Snap Trainer") '" "' STFile '" ' A_ScriptHwnd ' "' i.name '" ' i.sp.reg[1] ' ' i.sp.reg[2] ' ' KLSpells.Get(StrLower(i.name), 0) * 1000 ' ' Round(b.x) "," Round(b.y) "," Round(b.w) "," Round(b.h) ' "' names '"')
    RLTRunSync(), STRender()
}
STStop(*) {
    if STT.hwnd
        DllCall("PostMessage", "ptr", STT.hwnd, "uint", 0x80C2, "ptr", 0, "ptr", 0)
    STT.on := false, STT.hwnd := 0, RLTRunSync(), STRender()
}
STHello(wParam, *) {
    STT.hwnd := wParam
    if !STT.on
        STStop(), DllCall("PostMessage", "ptr", wParam, "uint", 0x80C2, "ptr", 0, "ptr", 0)
    return 0
}
STCasts(wParam, lParam, *) {
    if wParam >= 0 && wParam < 1000000
        STT.casts := wParam, STT.now := lParam
    SetTimer STRender, -1
    return 0
}
STTick() {
    if STT.on {
        if GetKeyState("F8", "P") || (STT.hwnd && !DllCall("IsWindow", "ptr", STT.hwnd)) || !STT.hwnd && A_TickCount - STT.at > 5000
            return STStop()
        if STT.hwnd
            DllCall("PostMessage", "ptr", STT.hwnd, "uint", 0x80C1, "ptr", STNow(), "ptr", 0)
    }
    static was := ""
    if (s := STSays() STT.casts) != was
        was := s, STRender()
}
