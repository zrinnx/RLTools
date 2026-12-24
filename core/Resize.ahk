global RZ := Map()
RZSaved(name, w, h, least := 0, low := 0) {
    v := StrSplit(IniRead(RLTINI, "PanelSize", name, ""), ",")
    if v.Length = 2 && IsInteger(v[1]) && IsInteger(v[2])
        w := Max(least ? least : w, Integer(v[1])), h := Max(low ? low : h, Integer(v[2]))
    return RZFit(w, h)
}
RZFit(w, h, at := "") {
    MonitorGetWorkArea(at = "" ? MonitorGetPrimary() : at, &l, &t, &r, &b)
    k := PSAt((l + r) // 2, (t + b) // 2)
    return k = 1 ? [Min(w, r - l), Min(h, b - t)] : [Min(w, Floor((r - l) / k)), Min(h, Floor((b - t) / k))]
}
RZGrip(g, w, h) {
    for i, n in [3, 7, 11]
        loop n // 2
            RLChamfer(g, w - 6 - A_Index * 2, h - 8 - n + A_Index * 2, 2, 2, 0, 0xB0E6AB71)
}
RZHit(name) {
    if !RZ.Has(name) || !RZ[name].on.Call()
        return false
    CoordMode "Mouse", "Screen"
    PSMouse &mx, &my
    WinGetPos &x, &y, , , RZ[name].win
    s := RZ[name].get.Call()
    if RZ[name].HasProp("off")
        o := RZ[name].off.Call(), x += o[1], y += o[2]
    return mx >= x + s[1] - 18 && my >= y + s[2] - 18 && mx < x + s[1] && my < y + s[2]
}
RZDrag(name) {
    p := RZ[name], CoordMode("Mouse", "Screen")
    MouseGetPos &sx, &sy
    WinGetPos &x, &y, , , p.win
    was := last := p.get.Call(), k := PSk(p.win.Hwnd)
    RL.sizing := true
    try while GetKeyState("LButton", "P") {
        MouseGetPos &mx, &my
        now := RZStep(was, (mx - sx) / k, (my - sy) / k, p.least, RZFit(9999, 9999, MonitorUnder(x, y)))
        if now[1] != last[1] || now[2] != last[2]
            RZSize(name, (last := now)*)
        Sleep 15
    }
    RL.sizing := false
    if last[1] != was[1] || last[2] != was[2]
        IniWrite last[1] "," last[2], RLTINI, "PanelSize", name
    RZSize(name, last*)
}
RZStep(was, dx, dy, least, most) => [Max(least[1], Min(most[1], was[1] + Round(dx / 4) * 4)), Max(least[2], Min(most[2], was[2] + Round(dy / 4) * 4))]
RZSize(name, w, h) {
    win := RZ[name].win
    RZ[name].put.Call(w, h)
    if RZ[name].HasProp("place") && RZ[name].place.Call()
        return
    WinGetPos &x, &y, , , win
    win.Show("NA x" x " y" y " w" w " h" h)
    PSRgn(win.Hwnd, RLRgn(0, 0, w, h))
    RZ[name].draw.Call()
}
