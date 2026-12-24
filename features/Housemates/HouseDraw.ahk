HMOrder(all) {
    s := "", by := Map(), out := []
    for id, m in all
        s .= StrLower(m.name) "|" id "`n", by[id] := m
    loop parse Sort(RTrim(s, "`n")), "`n"
        if A_LoopField != "" && out.Length < 8
            f := StrSplit(A_LoopField, "|"), out.Push(by[f[f.Length]])
    return out
}
HMPicture(list, sc, &w, &h) {
    rw := 158, rh := 32, w := rw * sc, h := rh * sc * list.Length
    bmp := KLCanvas(w, h, &g)
    Box(x, y, ww, hh, c) => RLChamfer(g, x * sc, y * sc, ww * sc, hh * sc, 0, c)
    for i, m in list {
        y := (i - 1) * rh, low := m.hp != "" && m.hp < 30
        for d in [[-1, 0], [1, 0], [0, -1], [0, 1]]
            Words(m, y, d[1], d[2], RL.dark, RL.dark)
        Words(m, y, 0, 0, low ? 0xFFFF6A55 : 0xFFFFF3E2, 0xFFFFF3E2)
        Box(0, y + 18, rw, 11, RL.dark), Box(1, y + 19, rw - 2, 9, 0xFFE6AB71), Box(2, y + 20, rw - 4, 7, RL.dark), Box(3, y + 21, rw - 6, 5, 0xFF4A3A3C)
        if m.hp != "" && m.hp > 0
            f := Max(1, Round((rw - 6) * m.hp / 100)), Box(3, y + 21, f, 5, 0xFFC03A28), Box(3, y + 21, f, 1, 0xFFE0604A)
    }
    RL.plain.Delete(g), DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return bmp
    Words(m, y, dx, dy, c, c2) {
        RLTextFit(g, m.name, 2 * sc + dx, y * sc + dy, (rw - 46) * sc, 18 * sc, 12 * sc, c, 0, 8 * sc)
        RLText(g, m.hp = "" ? "-" : m.hp " %", (rw - 44) * sc + dx, y * sc + dy, 42 * sc, 18 * sc, 11 * sc, c2, 2)
    }
}
