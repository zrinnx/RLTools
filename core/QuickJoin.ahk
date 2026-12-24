global QJ := {zones: Map(), hz: ""}, QJW := 460, QJH := 288
global QJWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale", "RLTools quick join")
QJWin.BackColor := "2A1F14", QJWin.MarginX := 0, QJWin.MarginY := 0
global QJPic := QJWin.AddPicture("x0 y0 w" QJW " h" QJH " +0xE")
QJWin.OnEvent("Escape", (*) => QJWin.Hide())
OnMessage(0x201, RLTP(PSMsg(QJDown))), OnMessage(0x200, RLTP(PSMsg(QJMove)))

QJIllu(*) {
    world := IsObject(cur := YACur()) ? (YAKhei(cur.v) ? "khei" : "gaia") : ""
    list := QJIlluList(YAAll(), (a) => RMWindow(a.v), world)
    if !list.Length
        return PRTip(world = "" ? "No account is tagged ILLU ALT. ACCOUNTS > + TAG > WHAT IT'S FOR > ILLU ALT."
            : "No " StrUpper(world) " account is tagged ILLU ALT (you're on a " (world = "khei" ? "Khei" : "Gaia") " account).")
    Say(a) => YATitle(a.v) "  ·  " (YAV(a.v, "Life|Lives") = "" ? "lives not known" : CLMany(YAN(a.v, "Life|Lives"), "life")) (YAHasFlag(a.v, "Nightstone") ? "  ·  NIGHTSTONE" : "")
    MouseGetPos &mx, &my
    Pick() {
        items := [], ids := Map()
        for a in list
            items.Push(t := Say(a)), ids[t] := a.id
        RLTDropdown(items, mx - 160, my + 12, 340, (t) => ids.Has(t) ? RMLaunch(ids[t]) : 0)
    }
    best := "JOIN WITH THE BEST: " Say(list[1])
    RLTDropdown([best, "PICK ONE…"], mx - 160, my + 12, 340, (t) => t = best ? RMLaunch(list[1].id) : t = "PICK ONE…" ? SetTimer(Pick, -1) : 0)
}

QJOpen(x, y) {
    QJ.hz := "", QJRender(), PSReal(&x, &y)
    try {
        MonitorGetWorkArea(RLTMonitorAt(x, y), &ml, &mt, &mr, &mb)
        x := Max(ml, Min(x, mr - PSN(QJW, x, y))), y := Max(mt, Min(y, mb - PSN(QJH, x, y)))
    }
    QJWin.Show("x" x " y" y " w" QJW " h" QJH)
    PSRgn(QJWin.Hwnd, RLRgn(0, 0, QJW, QJH))
    RLTFront(QJWin, true), QJRender()
    SetTimer RLTP(QJWatch), 120
}
QJWatch() {
    if !DllCall("IsWindowVisible", "ptr", QJWin.Hwnd)
        return SetTimer(RLTP(QJWatch), 0)
    if !WinActive("ahk_id " QJWin.Hwnd)
        QJWin.Hide()
}
QJRender(*) {
    QJ.zones := Map(), lists := QJLists(YAAll())
    bmp := RLTCanvas(QJW, QJH, &g, , QJPic)
    RLFrame(g, 0, 0, QJW, QJH, false)
    RLTextFit(g, "QUICK JOIN", 14, 6, 200, 24, 15, RL.gold, 0)
    QJ.zones["close"] := [QJW - 34, 6, 24, 22], RLBox(g, QJW - 34, 6, 24, 22, QJ.hz = "close" ? "hover" : "normal"), RLText(g, "✕", QJW - 34, 6, 24, 22, 11, RL.ink)
    cw := (QJW - 36) // 2
    for j, head in ["STARRED · RECENTLY PLAYED", "NON-STARRED · RECENTLY PLAYED"] {
        x := 12 + (j - 1) * (cw + 12)
        RLTextFit(g, head, x, 34, cw, 20, 11, 0xFFC9B79C, 0)
        if !lists[j].Length
            RLTextFit(g, j = 1 ? "No starred accounts yet: star one on ACCOUNTS." : "No other accounts yet.", x, 60, cw, 22, 11, YADim, 0)
        for i, a in lists[j] {
            y := 58 + (i - 1) * 44, z := "go:" a.id, QJ.zones[z] := [x, y, cw, 40]
            RLBox(g, x, y, cw, 40, QJ.hz = z ? "hover" : RMWindow(a.v) ? "selected" : "normal")
            if c := YAColor(a.v)
                RLChamfer(g, x + 4, y + 5, 4, 30, 0, c)
            lives := YAKhei(a.v) || YAV(a.v, "Life|Lives") = "" ? "" : "♥ " YAN(a.v, "Life|Lives")
            RLTextFit(g, YATitle(a.v), x + 12, y + 2, cw - 60, 20, 12, RL.ink, 0)
            RLTextFit(g, YAAlias(a.v), x + 12, y + 20, cw - 60, 18, 10, RL.sub, 0)
            RLTextFit(g, lives, x + cw - 50, y, 42, 40, 12, 0xFFB03428, 2)
        }
    }
    RLChamfer(g, 12 + cw + 5, 36, 2, QJH - 48, 0, RL.copper)
    RLTShow(bmp, g, QJPic)
}
QJZoneAt(lParam) {
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    for k, r in QJ.zones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4]
            return k
    return ""
}
QJDown(wParam, lParam, msg, hwnd) {
    if hwnd != QJPic.Hwnd && hwnd != QJWin.Hwnd
        return
    if (z := QJZoneAt(lParam)) = ""
        return (PostMessage(0xA1, 2, , , QJWin), 0)
    QJWin.Hide()
    if z != "close"
        SetTimer(RMLaunch.Bind(SubStr(z, 4)), -1)
    return 0
}
QJMove(wParam, lParam, msg, hwnd) {
    if hwnd != QJPic.Hwnd && hwnd != QJWin.Hwnd
        return
    if (z := QJZoneAt(lParam)) != QJ.hz
        QJ.hz := z, QJRender()
}
