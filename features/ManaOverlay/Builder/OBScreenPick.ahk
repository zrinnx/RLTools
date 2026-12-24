
global OBEyeDone := "", OBEyeOn := false
global OBEyeCover := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x80000")
OBEyeCover.BackColor := "000000"
OBEyeCover.Show("NA x-100 y-100 w1 h1")
DllCall("SetLayeredWindowAttributes", "ptr", OBEyeCover.Hwnd, "uint", 0, "uchar", 1, "uint", 2)
OBEyeCover.Hide()
global OBEyeSwatch := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x20 +Border")
OBEyeSwatch.BackColor := "000000"
OBEyeSwatch.MarginX := 0, OBEyeSwatch.MarginY := 0
RLTStayOnTop.Push(OBEyeCover.Hwnd)
OnMessage(0x201, RLTP(OBEyeClick))
OnMessage(0x204, RLTP(OBEyeCancelMsg))
OnMessage(0x20, RLTP(OBEyeCursor))

OBScreenPick(onPick) {
    global OBEyeDone := onPick, OBEyeOn := true
    x := SysGet(76), y := SysGet(77), w := SysGet(78), h := SysGet(79)
    OBEyeCover.Show("NA x" x " y" y " w" w " h" h)
    DllCall("SetWindowPos", "ptr", OBEyeCover.Hwnd, "ptr", -1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
    SetTimer RLTP(OBEyeTick), 30
}

OBEyeColor(&rgb) {
    CoordMode "Mouse", "Screen"
    CoordMode "Pixel", "Screen"
    MouseGetPos &mx, &my
    rgb := PixelGetColor(mx, my)
    return [mx, my]
}

OBEyeTick() {
    Critical
    if !OBEyeOn
        return SetTimer(RLTP(OBEyeTick), 0)
    if GetKeyState("Esc", "P")
        return OBEyeEnd()
    p := OBEyeColor(&rgb)
    OBEyeSwatch.BackColor := Format("{:06X}", rgb & 0xFFFFFF)
    OBEyeSwatch.Show("NA x" (p[1] + 18) " y" (p[2] + 18) " w26 h26")
    if !OBEyeOn
        return OBEyeEnd()
    ToolTip Format("#{:06X}", rgb & 0xFFFFFF) "  ·  click to take it  ·  Esc cancels", p[1] + 50, p[2] + 20
    if !OBEyeOn
        OBEyeEnd()
}

OBEyeClick(wParam, lParam, msg, hwnd) {
    global OBEyeOn
    if !OBEyeOn || hwnd != OBEyeCover.Hwnd
        return
    OBEyeOn := false
    SetTimer RLTP(OBEyeTick), 0
    OBEyeCover.Hide(), OBEyeSwatch.Hide()
    Sleep 30
    OBEyeColor(&rgb)
    done := OBEyeDone
    OBEyeEnd()
    if IsObject(done)
        SetTimer(() => done.Call(0xFF000000 | (rgb & 0xFFFFFF)), -1)
    return 0
}

OBEyeCancelMsg(wParam, lParam, msg, hwnd) {
    if !OBEyeOn || hwnd != OBEyeCover.Hwnd
        return
    OBEyeEnd()
    return 0
}

OBEyeCursor(wParam, lParam, msg, hwnd) {
    if !OBEyeOn || wParam != OBEyeCover.Hwnd
        return
    DllCall("SetCursor", "ptr", DllCall("LoadCursor", "ptr", 0, "ptr", 32515, "ptr"))
    return true
}

OBEyeEnd() {
    global OBEyeOn := false, OBEyeDone := ""
    SetTimer RLTP(OBEyeTick), 0
    OBEyeCover.Hide()
    OBEyeSwatch.Hide()
    ToolTip
    SetTimer RLTP(OBEyeSweep), -80
}
OBEyeSweep() {
    if !OBEyeOn
        ToolTip(), OBEyeSwatch.Hide()
}
