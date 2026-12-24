global THUndo := []
THNow() => TMRead(IniRead(RLTINI, "Theme", "Colours", ""))
THSet(text, undo := true) {
    was := IniRead(RLTINI, "Theme", "Colours", "")
    if undo && text != was
        THUndo.Push(was), THUndo.Length > 30 ? THUndo.RemoveAt(1) : 0
    IniWrite text, RLTINI, "Theme", "Colours"
    THApply()
}
THApply() {
    RLThemeLoad(RLTINI), THBacks()
    ANRedraw(), RLTRenderBtn()
    try EDRender()
    for f in [[HEWin, HERender], [HPWin, HPRender], [GRWin, GRRender], [IHPanel, IHRender]]
        if DllCall("IsWindowVisible", "ptr", f[1].Hwnd)
            try f[2].Call()
}
THBacks() {
    static was := "2A1F14"
    now := Format("{:06X}", RLCol(0xFF2A1F14) & 0xFFFFFF)
    if now = was
        return
    dhw := A_DetectHiddenWindows
    DetectHiddenWindows true
    for h in WinGetList("ahk_pid " DllCall("GetCurrentProcessId"))
        try if IsObject(gg := GuiFromHwnd(h)) && gg.BackColor = was
            gg.BackColor := now
    DetectHiddenWindows dhw
    was := now
}
THRender(g, y, w, hz) {
    h := 250, roles := THNow(), text := TMText(roles)
    RLBox(g, 16, y, w - 32, h)
    RLText(g, "Ready ones", 30, y + 8, 200, 22, 13, RL.ink, 0)
    cw := (w - 60 - 5 * 8) // 6
    for i, t in TMReady {
        bx := 30 + Mod(i - 1, 6) * (cw + 8), by := y + 32 + (i - 1) // 6 * 40, z := "th:r" i, r := TMRead(t[2]), RLTZones[z] := [bx, by, cw, 34]
        THTile(g, bx, by, cw, 34, r, t[1], TMText(r) = text || hz = z)
    }
    bx := 30 + 5 * (cw + 8), by := y + 72, RLTZones["th:undo"] := [bx, by, cw, 34]
    RLBox(g, bx, by, cw, 34, !THUndo.Length ? "disabled" : hz = "th:undo" ? "hover" : "normal"), RLText(g, "UNDO", bx, by, cw, 34, 12, THUndo.Length ? RL.ink : RL.disText)
    RLText(g, "Or each colour", 30, y + 114, 200, 22, 13, RL.ink, 0)
    if (warn := TMWarn(roles)) != ""
        RLTextFit(g, warn, 240, y + 114, w - 280, 22, 12, 0xFFB02A1E, 2)
    cw := (w - 60 - 3 * 8) // 4
    for i, r in TMRoles {
        bx := 30 + Mod(i - 1, 4) * (cw + 8), by := y + 138 + (i - 1) // 4 * 40, z := "th:c" i, RLTZones[z] := [bx, by, cw, 34]
        RLBox(g, bx, by, cw, 34, hz = z ? "hover" : "normal")
        RLChamfer(g, bx + 8, by + 8, 18, 18, 1, 0xFF000000, true), RLChamfer(g, bx + 9, by + 9, 16, 16, 1, 0xFF000000 | roles[r[1]], true)
        RLTextFit(g, r[2], bx + 32, by, cw - 38, 34, 12, RL.ink, 0)
    }
    bx := 30 + 3 * (cw + 8), by := y + 178, RLTZones["th:vines"] := [bx, by, cw, 34]
    RLBox(g, bx, by, cw, 34, hz = "th:vines" ? "hover" : "normal"), RLTextFit(g, "VINES: " (RL.vines = 0 ? "NONE" : RL.vines = 1 ? "GREEN" : "THEME"), bx, by, cw, 34, 12, RL.ink)
    RLTextFit(g, "RLTools' own panels and buttons. The game's bars, hotbar and inventory: OVERLAYS > General Overlay > RECOLOUR.", 30, y + 218, w - 60, 22, 11, RL.sub, 0)
    return h + 12
}
THTile(g, x, y, w, h, r, name, lit) {
    C(c, v) => RLChamfer(g, c[1], c[2], c[3], c[4], c[5], 0xFF000000 | v, true)
    C([x, y, w, h, 3], lit ? RLCol(RL.ink) & 0xFFFFFF : TMMix(r["panel"], 0, 0.3)), C([x + 2, y + 2, w - 4, h - 4, 2], r["border"]), C([x + 3, y + 3, w - 6, h - 6, 2], r["panel"])
    C([x + 8, y + 11, 18, 12, 1], r["border"]), C([x + 9, y + 12, 16, 10, 0], r["button"]), C([x + 12, y + 16, 10, 2, 0], r["ink"])
    RLTextFit(g, name, x + 30, y, w - 36, h, 11, 0xFF000000 | r["head"], 0, 7, true)
}
THZone(z) {
    if z = "undo"
        return THUndo.Length ? THSet(THUndo.Pop(), false) : 0
    if z = "vines" {
        IniWrite Mod(RL.vines + 1, 3), RLTINI, "Theme", "Vines"
        return THApply()
    }
    n := Integer(SubStr(z, 2))
    if SubStr(z, 1, 1) = "r"
        return THSet(TMReady[n][2])
    names := []
    for c in OBPalette
        names.Push(c[1])
    names.Push("PICK FROM SCREEN", "CUSTOM…", "THE GAME'S OWN"), PSMouse(&mx, &my)
    RLTDropdown(names, mx, my, 200, THPicked.Bind(TMRoles[n]))
}
THPicked(role, item) {
    Put(c) {
        r := THNow(), r[role[1]] := c & 0xFFFFFF, THSet(TMText(r))
    }
    switch item {
        case "PICK FROM SCREEN": return OBScreenPick(Put)
        case "THE GAME'S OWN": return Put(role[3])
        case "CUSTOM…": return (c := OBAskColor(0xFF000000 | THNow()[role[1]], RLTMenu.Hwnd)) ? Put(c) : 0
    }
    for c in OBPalette
        if c[1] = item
            Put(c[2])
}
