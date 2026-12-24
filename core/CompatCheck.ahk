#Include %A_LineFile%\..\CompatLogic.ahk
CCFacts() {
    static was := "", at := 0
    if IsObject(was) && A_TickCount - at < 5000
        return was
    i := {build: Integer(StrSplit(A_OSVersion, ".")[3]), mons: [], roblox: {found: false, w: 0, h: 0, mon: 0, full: false, min: false}, ram: "off", sync: "", progs: 1}
    loop MonitorGetCount() {
        MonitorGet A_Index, &l, &t, &r, &b
        dpi := 96, hm := DllCall("MonitorFromPoint", "int64", (l + 1) & 0xFFFFFFFF | (t + 1) << 32, "uint", 2, "ptr")
        try DllCall("shcore\GetDpiForMonitor", "ptr", hm, "int", 0, "uint*", &dpi, "uint*", 0)
        i.mons.Push({w: r - l, h: b - t, dpi: dpi})
    }
    try if WinExist("ahk_group Roblox") {
        i.roblox.found := true, i.roblox.min := WinGetMinMax("ahk_group Roblox") = -1
        WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
        i.roblox.w := cw, i.roblox.h := ch, i.roblox.mon := MonitorUnder(cx + cw // 2, cy + ch // 2)
        MonitorGet i.roblox.mon, &l, &t, &r, &b
        i.roblox.full := cw >= r - l && ch >= b - t
    }
    i.ram := !RMOn() ? "off" : RMRunning() ? "running" : "on"
    i.sync := SYOn ? SYStatus() : ""
    try for p in ComObjGet("winmgmts:").ExecQuery("SELECT Name FROM Win32_Process WHERE Name LIKE 'RLTools %'")
        i.progs++
    at := A_TickCount
    return was := i
}
CCRender(g, y) {
    x := 22, w := RLTW - 44
    RLHeader(g, "COMPAT CHECK", x, y, w), y += 26
    RLText(g, "Does RLTools fit this PC? Screenshot this when you ask for help.", x + 2, y, w, 20, 12, 0xFFC9B79C, 0), y += 26
    for l in CCJudge(CCFacts()) {
        lines := RLTWrap(g, [l.text], w - 190, 11), h := Max(30, 10 + 16 * lines.Length)
        RLChamfer(g, x, y, w, h, 3, l.warn ? 0xFF8A6A30 : 0xFF5C4530), RLChamfer(g, x + 1, y + 1, w - 2, h - 2, 2, 0xFF2A1F14)
        RLText(g, l.label, x + 12, y + 5, 160, 20, 11, l.warn ? RL.gold : 0xFFC9B79C, 0)
        ly := y + 6
        for line in lines
            RLText(g, line, x + 176, ly, w - 190, 16, 11, l.warn ? RL.gold : 0xFFD9C7A8, 0), ly += 16
        y += h + 4
    }
    return y + 10
}
