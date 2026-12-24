global TALevels := [100, 90, 75, 50, 25], TANames := ["SOLID", "90 %", "75 %", "50 %", "25 %"], TASaid := Map(), TAPct := Map()
TAGet(k) {
    if k = "RLTools"
        return RLTBtnAlpha
    if !TAPct.Has(k)
        TAPct[k] := Integer(IniRead(RLTINI, "TabAlpha", k, 100))
    return TAPct[k]
}
TALevel(k) {
    p := TAGet(k)
    for i, v in TALevels
        if p >= v
            return i - 1
    return TALevels.Length - 1
}
TASet(k, lv) {
    pct := TALevels[Mod(lv, TALevels.Length) + 1]
    if k = "RLTools"
        RLTSetBtnAlpha(pct), ED.lit := -1, EDAlpha()
    else
        IniWrite(pct, RLTINI, "TabAlpha", k), TAPct[k] := pct
    TATick()
}
global TAMore := Map()
TAAdd(k, win, open, redraw) => TAMore[k] := {win: win, open: open, redraw: redraw}
TAAny() {
    for k in ["Macros", "Lists", "Clicker"]
        if TAGet(k) < 100
            return true
    for k in TAMore
        if TAGet(k) < 100
            return true
    return TASaid.Count > 0
}
TATick() {
    CoordMode "Mouse", "Screen"
    MouseGetPos , , &under
    try TAOne("Macros", CMPanel, under, CMP.s > 0, CMPJoin, true)
    try TAOne("Lists", ECWin, under, EL.side = "" || EL.open || EL.s > 0, ECRender)
    try TAOne("Clicker", ACInd, under, DllCall("IsWindowVisible", "ptr", ACPanel.Hwnd), ACRenderInd)
    for name, e in TAMore
        try TAOne(name, e.win, under, e.open.Call(), e.redraw)
}
TAOne(k, w, under, open, redraw, apart := false) {
    if !DllCall("IsWindowVisible", "ptr", w.Hwnd)
        return
    pct := TAGet(k)
    lit := pct >= 100 || open || under = w.Hwnd ? 100 : pct
    if ANGhosts.Has(w.Hwnd) {
        if TASaid.Has(w.Hwnd)
            TASaid.Delete(w.Hwnd)
        if TALit.Get(k, 100) != lit
            TALit[k] := lit, redraw.Call()
        return
    }
    if apart && TALit.Get(k, 100) != lit
        TALit[k] := lit, redraw.Call()
    else if !apart
        TALit[k] := 100
    a := lit >= 100 ? "Off" : Round(lit * 255 / 100)
    if TASaid.Get(w.Hwnd, "Off") == a
        return
    WinSetTransparent a, w
    a = "Off" ? TASaid.Delete(w.Hwnd) : TASaid[w.Hwnd] := a
}
global TALit := Map()
TAFade(&bmp, &g, pic, k, w, h) {
    if TALit.Get(k, 100) < 100 && ANBig(pic)
        ANFade(&bmp, &g, pic, TALit[k], w, h)
}
TAOption(k, label, note) => {label: label, mode: {get: TALevel.Bind(k), set: TASet.Bind(k), names: TANames}, note: [note]}
