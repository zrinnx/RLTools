#Include %A_LineFile%\..\InvSearchLogic.ahk
global ISEnabled := IniRead(RLTINI, "Features", "InvSearch", 0) = 1
global IQ := {on: false, gui: "", edit: "", pic: "", say: "", look: "", typed: "", names: Map(), cards: [], drawn: "", miss: 0, at: "", win: RLTOverlayNew()}
global ISW := 250, ISH := 33, ISUp := 22
RLTRun("InvSearch bar", ISBarTick, 40, () => ISEnabled, true)
RLTRun("InvSearch", ISTick, 150, () => IQ.on)
ISIsOn() => ISEnabled
ISOn() {
    global ISEnabled := true
}
ISOff() {
    global ISEnabled := false
    ISClose(false)
}
ISView(show) => show ? 0 : ISClose(false)
ISBlurb() => "A search bar in the inventory's border" ((k := RLTHotkeyName("InvSearch")) = "" ? "." : ", or " StrUpper(k) ".")

ISBarTick() {
    static was := 0
    if !ISEnabled
        return IQ.on ? ISClose(false) : 0
    mine := false
    try mine := IQ.on && WinActive("ahk_id " IQ.gui.Hwnd)
    if SABusy() || SWLearning || !RLTOverlayNow || !(hwnd := WinExist("ahk_group Roblox")) || !mine && !WinActive("ahk_group Roblox") && !RLTOursActive()
        return IQ.on && ++IQ.miss >= 3 ? ISClose(false) : 0
    if mine && A_TickCount - was < 150
        return
    was := A_TickCount
    try WinGetClientPos &cx, &cy, &cw, &ch, hwnd
    catch
        return
    b := RLTInvFrameBox(cx, cy, cw, ch)
    if cw < 400 || ch < 300 || !RLTInvFrameIn(RLTGrabWindow(hwnd, b.x, b.y, b.w, b.h))
        return IQ.on && ++IQ.miss >= 2 ? ISClose() : 0
    IQ.miss := 0, at := cx "," cy "," cw "," ch
    if IQ.on
        ISUnderPanels()
    if !IQ.on
        ISShow()
    if IQ.at != at {
        IQ.at := at, g := IRGrid(cx, cy, cw, ch), w := Min(ISW, cw // 2 - 60)
        IQ.gui.Show("NA x" (cx + cw // 2 - w // 2) " y" (g.y - 13 - ISUp) " w" w " h" ISH)
        IQ.edit.Move(30, 7, w - 42, 20), ISBarLook(w)
    }
}
ISInvSaid(wParam, *) {
    if !ISEnabled
        return 0
    if !wParam && IQ.on
        SetTimer(() => ISClose(false), -1)
    else if wParam && !IQ.on
        SetTimer(ISBarTick, -1)
    return 0
}
ISUnderPanels() {
    static me := DllCall("GetCurrentProcessId")
    try {
        IQ.gui.GetPos(&bx, &by, &bw, &bh)
        if 1 {
            h := IQ.gui.Hwnd
            while h := DllCall("GetWindow", "ptr", h, "uint", 2, "ptr") {
                if !(DllCall("GetWindowLongPtr", "ptr", h, "int", -20, "ptr") & 8)
                    break
                if !DllCall("IsWindowVisible", "ptr", h) || WinGetPID("ahk_id " h) != me || DllCall("GetWindowLongPtr", "ptr", h, "int", -20, "ptr") & 0x20
                    continue
                WinGetPos &x, &y, &w, &hh, "ahk_id " h
                if x < bx + bw && x + w > bx && y < by + bh && y + hh > by && w > 2 && hh > 2
                    DllCall("SetWindowPos", "ptr", IQ.gui.Hwnd, "ptr", h, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
            }
        }
    }
}
ISShow() {
    IQ.gui := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale", "RLTools"), IQ.gui.BackColor := Format("{:06X}", RLCol(RL.fill) & 0xFFFFFF), IQ.gui.MarginX := 0, IQ.gui.MarginY := 0
    IQ.gui.SetFont("s11 norm c" Format("{:06X}", RLCol(RL.ink) & 0xFFFFFF), RLFont.name != "" ? RLFont.name : "Segoe UI")
    IQ.pic := IQ.gui.AddPicture("x0 y0 w" ISW " h" ISH)
    IQ.edit := IQ.gui.AddEdit("x30 y7 w" (ISW - 42) " r1 -E0x200 -VScroll Background" Format("{:06X}", RLCol(RL.fill) & 0xFFFFFF))
    DllCall("SendMessageW", "ptr", IQ.edit.Hwnd, "uint", 0x1501, "ptr", 1, "wstr", "Search the inventory")
    IQ.edit.OnEvent("Change", (*) => (IQ.typed := IQ.edit.Value, ISDraw()))
    IQ.gui.AddButton("Default x0 y-40 w1 h1").OnEvent("Click", (*) => ISToGame())
    IQ.gui.OnEvent("Escape", (*) => (IQ.edit.Value := "", IQ.typed := "", ISDraw(), ISToGame())), IQ.gui.OnEvent("Close", (*) => ISClose())
    IQ.typed := "", IQ.cards := [], IQ.drawn := "", IQ.say := "", IQ.miss := 0, IQ.at := "", IQ.look := "", IQ.on := true
    if IQ.names.Count > 600
        IQ.names.Clear()
}
ISBarPicture(w, h, line, say := "") {
    bmp := RLTCanvas(w, h, &g, 0)
    dark := RLCol(0xFF423529)
    for i, c in [dark, line, dark, RLCol(RL.fill)]
        RLChamfer(g, i - 1, i - 1, w - 2 * (i - 1), h - 2 * (i - 1), Max(1, 4 - i), c, true)
    for y, row in [".XXX...", "X...X..", "X...X..", "X...X..", ".XXXX..", "....XX.", ".....XX"]
        loop parse row
            if A_LoopField = "X"
                RLChamfer(g, 10 + (A_Index - 1) * 2, 9 + (y - 1) * 2, 2, 2, 0, RLCol(RL.ink), true)
    if say != ""
        RLText(g, say, 0, 0, w - 10, h, 11, RLCol(RL.sub), 2, true)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return bmp
}
ISLine() {
    for l in BOLayers
        if l.kind = "inventory" && BOEnabled && BLShows(l) {
            m := HBRead(HBSynced(l.grad, BLHotGrad()))
            for k in ["frame", "border"]
                if m.Has(k)
                    return HBAt(HBInk(m[k], 400, 4), 200, 2) | 0xFF000000
        }
    return RLCol(0xFFE6AB71)
}
ISBarLook(w) {
    key := w "|" ISLine() "|" RL.gen
    if key = IQ.look
        return
    IQ.look := key, bmp := ISBarPicture(w, ISH, ISLine()), hbm := 0
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "ptr", bmp, "ptr*", &hbm, "uint", 0xFF000000 | RLCol(RL.dark)), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    IQ.pic.Move(0, 0, w, ISH), IQ.pic.Value := "HBITMAP:" hbm
    try WinSetRegion "2-0 " (w - 2) "-0 " w "-2 " w "-" (ISH - 2) " " (w - 2) "-" ISH " 2-" ISH " 0-" (ISH - 2) " 0-2", IQ.gui.Hwnd
}
ISKey() => !ISEnabled ? 0 : IQ.on && WinActive("ahk_id " IQ.gui.Hwnd) ? ISToGame() : RLTRobloxActive() ? ISOpen() : 0

ISOpen() {
    if !(hwnd := WinExist("ahk_group Roblox"))
        return
    if !IQ.on {
        WinGetClientPos &cx, &cy, &cw, &ch, hwnd
        if !SWInvShown(cx, cy, cw, ch)
            Send "{vkC0}"
        loop 12 {
            ISBarTick()
            if IQ.on
                break
            Sleep 60
        }
        if !IQ.on
            return PRTip("The inventory didn't open.")
    }
    try WinActivate("ahk_id " IQ.gui.Hwnd), IQ.edit.Focus(), DllCall("SendMessageW", "ptr", IQ.edit.Hwnd, "uint", 0xB1, "ptr", 0, "ptr", -1)
}
ISToGame() {
    try WinActivate "ahk_group Roblox"
}
ISClose(back := true) {
    if !IQ.on
        return
    had := false
    try had := WinActive("ahk_id " IQ.gui.Hwnd)
    IQ.on := false, IQ.typed := "", RLTOverlayHide(IQ.win)
    try IQ.gui.Destroy()
    if back && had
        ISToGame()
}
ISTick() {
    static busy := false
    if busy || !IQ.on
        return
    if LNClean(IQ.typed) = "" {
        if IQ.win.shown
            RLTOverlayHide(IQ.win), IQ.drawn := ""
        return
    }
    if !(hwnd := WinExist("ahk_group Roblox"))
        return ISClose(false)
    busy := true
    try {
        WinGetClientPos &cx, &cy, &cw, &ch, hwnd
        b := IVBox(cx, cy, cw, ch), gr := RLTGrabWindow(hwnd, b.x, b.y, b.w, b.h), r := IVLook(gr, ""), cards := [], todo := 0
        if !r.open
            return
        for c in r.cards {
            if c.y <= r.t || c.y + 62 >= r.b {
                continue
            }
            sig := ISSig(gr, c.x, c.y)
            if !IQ.names.Has(sig) {
                if todo >= 6 {
                    todo++
                    continue
                }
                todo++, got := IRRead(gr, b.x, b.y, [{x: b.x + c.x, y: b.y + c.y, w: 66, h: 66, sure: true}]), (got.Length && got[1].name != "") ? IQ.names[sig] := got[1].name : 0
                if !IQ.on
                    return
            }
            cards.Push({x: b.x + c.x, y: b.y + c.y, name: IQ.names.Get(sig, "")})
        }
        IQ.cards := cards, IQ.g := b
        ISDraw(todo > 6)
    } finally
        busy := false
}
ISSig(gr, px, py) {
    crc := 0
    loop 54
        crc := DllCall("ntdll\RtlComputeCrc32", "uint", crc, "ptr", gr.buf.Ptr + ((py + 3 + A_Index) * gr.w + px + 4) * 4, "uint", 216, "uint")
    return crc
}
ISDraw(more := false) {
    if !IQ.on || !IQ.HasOwnProp("g")
        return
    key := IQ.g.x "," IQ.g.y "|" LNClean(IQ.typed)
    for c in IQ.cards
        key .= "|" c.x "," c.y "," c.name
    if key = IQ.drawn
        return
    IQ.drawn := key
    if LNClean(IQ.typed) = ""
        return RLTOverlayHide(IQ.win)
    bmp := ISPicture(IQ.cards, IQ.typed, IQ.g)
    RLTOverlayDraw(IQ.win, bmp, IQ.g.x - 4, IQ.g.y - 4, 1)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    try DllCall("SetWindowPos", "ptr", IQ.gui.Hwnd, "ptr", -1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
    ISUnderPanels()
}
ISPicture(cards, typed, g) {
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", g.w + 8, "int", g.h + 8, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bmp := 0)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &gx := 0)
    Fill(x, y, w, h, col) {
        DllCall("gdiplus\GdipCreateSolidFill", "uint", col, "ptr*", &br := 0)
        DllCall("gdiplus\GdipFillRectangleI", "ptr", gx, "ptr", br, "int", x, "int", y, "int", w, "int", h), DllCall("gdiplus\GdipDeleteBrush", "ptr", br)
    }
    for c in cards {
        x := c.x - g.x + 4, y := c.y - g.y + 4
        if !ISHit(c.name, typed) {
            Fill(x, y, 62, 62, 0xB8140E08)
            continue
        }
        for i, col in [0xFF1A130C, 0xFFFFC24A, 0xFFFFC24A] {
            o := 3 - i
            Fill(x - o, y - o, 62 + 2 * o, 1, col), Fill(x - o, y + 61 + o, 62 + 2 * o, 1, col), Fill(x - o, y - o, 1, 62 + 2 * o, col), Fill(x + 61 + o, y - o, 1, 62 + 2 * o, col)
        }
    }
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", gx)
    return bmp
}
