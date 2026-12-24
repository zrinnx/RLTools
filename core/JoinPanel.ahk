global JN := {ids: [], zones: Map(), hz: "", text: ""}, JNW := 280, JNH := 324
global JNWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale", "RLTools join")
JNWin.BackColor := "2A1F14", JNWin.MarginX := 0, JNWin.MarginY := 0
JNWin.SetFont("s11 bold c2A1F14", RLFont.name != "" ? RLFont.name : "Segoe UI")
global JNEdit := JNWin.AddEdit("x10 y48 w" JNW - 20 " r1 Limit20 -E0x200 Background" Format("{:06X}", RL.fill & 0xFFFFFF))
global JNPic := JNWin.AddPicture("x0 y0 w" JNW " h" JNH " +0xE +0x04000000")
DllCall("SetWindowPos", "ptr", JNPic.Hwnd, "ptr", 1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
JNEdit.OnEvent("Change", (*) => JNRender()), ANField(JNEdit, JNRender)
JNWin.OnEvent("Escape", (*) => JNWin.Hide())
JNOk := JNWin.AddButton("Default x0 y0 w0 h0")
JNOk.OnEvent("Click", (*) => JNGo("typed"))
OnMessage(0x201, RLTP(PSMsg(JNDown))), OnMessage(0x200, RLTP(PSMsg(JNMove)))

JNPast() => RMNames(IniRead(RLTINI, "Accounts", "Joined", ""))
JNUsed(name) => IniWrite(RMUsed(IniRead(RLTINI, "Accounts", "Joined", ""), name), RLTINI, "Accounts", "Joined")
JNOpen(ids, x, y) {
    JN.ids := ids, JN.hz := "", JNEdit.Value := "", JNRender(), PSReal(&x, &y), PSKeepOn(&x, &y, JNW, JNH)
    JNWin.Show("x" x " y" y " w" JNW " h" JNH)
    PSRgn(JNWin.Hwnd, RLRgn(0, 0, JNW, JNH))
    RLTFront(JNWin, true), JNEdit.Focus(), JNRender()
    SetTimer RLTP(JNWatch), 120
}
JNWatch() {
    if !DllCall("IsWindowVisible", "ptr", JNWin.Hwnd)
        return SetTimer(RLTP(JNWatch), 0)
    if !WinActive("ahk_id " JNWin.Hwnd)
        JNWin.Hide()
}
JNRender(*) {
    JN.zones := Map(), JN.text := Trim(JNEdit.Value), past := JNPast(), n := 0
    bmp := RLTCanvas(JNW, JNH, &g, , JNPic)
    RLFrame(g, 0, 0, JNW, JNH, false)
    RLTextFit(g, "Join which player? Type a username.", 14, 6, JNW - 28, 20, 12, 0xFFDDB98A, 0)
    RLTextFit(g, JN.ids.Length > 1 ? "With " JN.ids.Length " accounts, one after the other" : JN.ids.Length && IsObject(a := YAGet(JN.ids[1])) ? "With " YATitle(a.v) : "", 14, 24, JNW - 28, 20, 12, RL.gold, 0)
    eh := PSCtlH(JNPic, JNEdit), RLChamfer(g, 9, 47, JNW - 18, eh + 2, 1, RL.fill), ANFieldDraw(g, JNPic, JNEdit, 15)
    y := 82
    Row(z, text, kind) {
        JN.zones[z] := [10, y, JNW - 20, 27]
        RLBox(g, 10, y, JNW - 20, 27, JN.hz = z ? "hover" : kind), RLTextFit(g, text, 18, y, JNW - 36, 27, 12, RL.ink, 0), y += 30
    }
    if RMIsName(JN.text)
        Row("typed", "JOIN " JN.text, "selected"), y += 2
    for nm in past
        if JN.text = "" || InStr(nm, JN.text) && nm != JN.text
            Row("past:" nm, nm, "normal"), n++
    RLTextFit(g, JN.text != "" && !RMIsName(JN.text) ? "A username has 3 to 20 letters, numbers or _." : past.Length ? n ? "The last ones you joined. Click one to join." : "" : "The last 6 you joined will be here."
        , 12, JNH - 28, JNW - 24, 22, 10, YADim, 0)
    RLTShow(bmp, g, JNPic)
}
JNGo(z) {
    name := z = "typed" ? JN.text : SubStr(z, 6)
    if !RMIsName(name)
        return
    JNWin.Hide(), JN.ids.Length > 1 ? YALaunchMany(JN.ids, name) : RMLaunch(JN.ids[1], name)
}
JNZoneAt(lParam) {
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    for k, r in JN.zones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4]
            return k
    return ""
}
JNDown(wParam, lParam, msg, hwnd) {
    if hwnd != JNPic.Hwnd && hwnd != JNWin.Hwnd
        return
    if (z := JNZoneAt(lParam)) != ""
        SetTimer(JNGo.Bind(z), -1)
    return 0
}
JNMove(wParam, lParam, msg, hwnd) {
    if hwnd != JNPic.Hwnd && hwnd != JNWin.Hwnd
        return
    if (z := JNZoneAt(lParam)) != JN.hz
        JN.hz := z, JNRender()
}
