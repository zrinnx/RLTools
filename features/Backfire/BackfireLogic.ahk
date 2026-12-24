BFShouldBlock(btn, mode, mana, reg, snap) {
    if mana < 0 || mode < 1 || mode > 3 || btn = "L" && mode = 2 || btn = "R" && mode = 3
        return false
    r := btn = "L" ? reg : snap
    return IsObject(r) && (mana < r[1] || mana > r[2])
}
BFAllowed(list, name) {
    for s in StrSplit(list, ";")
        if Trim(s) != "" && Trim(s) = name
            return true
    return false
}
BFRange(r) => IsObject(r) ? r[1] "-" r[2] : ""
BFState(mode, reg, snap, bar, hb, inv) => mode "|" BFRange(reg) "|" BFRange(snap) "|" bar.x "," bar.y "," bar.w "," bar.h
    . "|" hb.x "," hb.y "," hb.w "," hb.h "|" (inv ? 1 : 0)
BFParse(text) {
    f := StrSplit(text, "|")
    if f.Length < 6
        return ""
    rng(s) => RegExMatch(s, "^(\d+)-(\d+)$", &m) ? [Integer(m[1]), Integer(m[2])] : ""
    box(s) => (p := StrSplit(s, ",")).Length = 4 ? {x: Integer(p[1]), y: Integer(p[2]), w: Integer(p[3]), h: Integer(p[4])} : ""
    return {mode: Integer(f[1]), reg: rng(f[2]), snap: rng(f[3]), bar: box(f[4]), hb: box(f[5]), inv: f[6] = "1"}
}
BFOnUi(s, mx, my) {
    hb := s.hb
    if mx >= hb.x - 10 && mx < hb.x + hb.w + 10 && my >= hb.y - 10 && my < hb.y + hb.h + 10
        return true
    return s.inv && mx >= hb.x - 80 && mx < hb.x + hb.w + 80 && my >= hb.y - 560 && my < hb.y
}
