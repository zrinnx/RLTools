global CPW := 340, CPH := 564, CPZones := Map(), CPHz := ""
global CPWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000000", "Cd indicators")
CPWin.BackColor := "2A1F14", CPWin.MarginX := 0, CPWin.MarginY := 0
global CPPic := CPWin.AddPicture("x0 y0 w" CPW " h" CPH " +0xE")
OnMessage(0x201, RLTP(PSMsg(CPClick)))

CPOpen() {
    if !DllCall("IsWindowVisible", "ptr", CPWin.Hwnd) {
        MouseGetPos &mx, &my
        MonitorGetWorkArea(MonitorUnder(mx, my), &l, &t, &r, &b)
        CPWin.Show("NA x" Max(l, Min(r - CPW, mx - CPW // 2)) " y" Max(t, Min(b - CPH, my + 20)) " w" CPW " h" CPH)
        PSRgn(CPWin.Hwnd, RLRgn(0, 0, CPW, CPH))
    }
    RLTFront(CPWin), CPRender()
}
CPRender() {
    global CPZones := Map()
    if !DllCall("IsWindowVisible", "ptr", CPWin.Hwnd) && RLTPreviewFile = ""
        return
    bmp := RLTCanvas(CPW, CPH, &g, , CPPic)
    RLFrame(g, 0, 0, CPW, CPH)
    RLText(g, "CD INDICATORS", 16, 10, 220, 24, 16, RL.gold, 0)
    CPZones["close"] := [CPW - 34, 10, 24, 24]
    RLText(g, "✕", CPW - 34, 10, 24, 24, 15, RL.gold)
    Btn(z, label, x, y, w, h, sel := false) {
        CPZones[z] := [x, y, w, h]
        RLBox(g, x, y, w, h, sel ? "selected" : "normal")
        RLTextFit(g, label, x, y, w, h, 11, RL.ink)
    }
    Label(s, y) => RLText(g, s, 16, y, 110, 26, 11, RL.gold, 0)
    Note(s, y) => RLText(g, s, 16, y, CPW - 32, 15, 10, 0xFFC9B79C, 0)
    y := 42
    Label("AUTOMATIC", y), Btn("auto", CSAutoOn ? "ON" : "OFF", 130, y, 62, 26, CSAutoOn)
    RLTextFit(g, "known moves on your hotbar, race, class", 198, y, CPW - 214, 26, 10, 0xFFC9B79C, 0, 8), y += 31
    Label("YOUR OWN", y), Btn("learn", "TEACH ITEMS", CPW - 16 - 130 - 110, y, 104, 26), Btn("skills", "ADD / CHANGE ▾", CPW - 16 - 130, y, 130, 26), y += 30
    list := []
    try CSSync(), list := CSSkills()
    RLBox(g, 16, y, CPW - 32, 150, "input")
    if !list.Length
        RLText(g, CSAutoOn ? "None needed: known moves work by themselves." : "None yet: ADD / CHANGE.", 16, y, CPW - 32, 150, 11, RL.sub)
    for i, k in list
        if i <= 9
            RLTextFit(g, k.name "   " CSNum(k.secs) " s   " CSWhere(k)
                , 24, y + 4 + (i - 1) * 16, CPW - 48, 16, 11, RL.ink, 0, 9)
    y += 158
    Label("ON THEIR CARD", y)
    for i, n in CSLookNames
        Btn("look:" (i - 1), n, 130 + (i - 1) * 66, y, 62, 26, CSLook = i - 1)
    y += 30, Note("SHADE: dark over the card, shrinking until ready.", y), y += 15, Note("INVERT: the card's own colours inverted instead.", y), y += 20
    Label("SHADE COLOUR", y)
    CPZones["shade"] := [130, y, 120, 26]
    RLBox(g, 130, y, 120, 26, "normal")
    RLChamfer(g, 136, y + 6, 14, 14, 0, RL.dark), RLChamfer(g, 137, y + 7, 12, 12, 0, CSShade | 0xFF000000)
    RLText(g, "CHANGE ▾", 152, y, 94, 26, 11, RL.ink), y += 36
    Label("POTIONS", y), Btn("potions", "TEACH ▾", 130, y, 120, 26), y += 32
    Label("RINGS", y), Btn("move", CDMoving ? "DONE" : "MOVE", 130, y, 62, 26, CDMoving), Btn("reset", "RESET", 196, y, 62, 26), y += 32
    Label("RING COLOUR", y), Btn("match", CDMatch ? "DEF. FRAME: ON" : "DEF. FRAME: OFF", 130, y, 128, 26, CDMatch), y += 32
    Label("CLEAR KEY", y), Btn("clearkey", (k := RLTHotkeyName("CdClear")) = "" ? "SET KEY" : "KEY: " StrUpper(k), 130, y, 128, 26), y += 30
    Note("CLEAR KEY: the card in your hand is ready again, and the", y), y += 15
    Note("wait its snap put on your other snaps goes too.", y), y += 24
    Note("A cooldown goes with its move when you put it in another", y), y += 15
    Note("slot. Moves RLTools doesn't know: add them with their slot.", y)
    RLTShow(bmp, g, CPPic)
}
CPClick(wParam, lParam, msg, hwnd) {
    if hwnd != CPWin.Hwnd && hwnd != CPPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    for k, r in CPZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4] {
            SetTimer(CPZone.Bind(k), -1)
            return 0
        }
    if y < 36
        PostMessage 0xA1, 2, , , CPWin
    return 0
}
CPZone(z) {
    if z = "close"
        return CPWin.Hide()
    if SubStr(z, 1, 5) = "look:"
        CSLookSet(Integer(SubStr(z, 6)))
    else if z = "auto" {
        global CSAutoOn := !CSAutoOn
        IniWrite CSAutoOn ? 1 : 0, RLTINI, "Cooldowns", "Auto"
        CSSync()
    } else if z = "learn"
        return SetTimer(RLTP(SWTeachItems), -1)
    else if z = "skills"
        CSMenu()
    else if z = "shade"
        CSShadeAsk()
    else if z = "match"
        CDSetMatch(!CDMatch)
    else if z = "clearkey"
        return PGKeyFor("CdClear")
    else if z = "potions" || z = "move" || z = "reset"
        CDExtra(z)
    CPRender()
}
