; ============================================================================
;  Gradient - the gradient editor (user, 2026-12-06: like Photoshop's gradient tool, very customizable, several
;  colours). Used for DEF. FRAME (and any picture) in the General Overlay and for DEF. FRAME in the mana builder.
;    GREdit(title, text, onChange, onEnd)   text = the gradient now ("" = a new one). onChange.Call(text) while it is
;                                           changed (shown live); onEnd.Call(text) once: DONE = the new one, CANCEL =
;                                           the old one, NO GRADIENT = ""
;  The bar: click it to add a colour, drag a marker along it, pull a marker away to remove it. Dragging uses SetCapture
;  and mouse messages (no LButton hotkey). Maths: GradientLogic.ahk.
; ============================================================================
#Include %A_LineFile%\..\GradientLogic.ahk

global GRW := 440, GRH := 452, GRBar := {x: 20, y: 52, w: 400, h: 34}
global GRWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Gradient")
GRWin.BackColor := "2A1F14", GRWin.MarginX := 0, GRWin.MarginY := 0
global GRPic := GRWin.AddPicture("x0 y0 w" GRW " h" GRH " +0xE")
global GRNow := "", GROld := "", GRTitle := "", GROnChange := "", GROnEnd := "", GRSel := 1, GRZones := Map()
global GRDrag := false, GROff := false, GRNext := 0, GRTellAt := 0
global GRReady := [["GOLD", "linear,90,100,0,0,1,0~0,FF8A5A1E~45,FFFFE29A~55,FFFFF6D8~100,FFB9781F"]
    , ["FIRE", "linear,90,100,0,0,1,0~0,FF6A0A00~40,FFE03A00~75,FFFFA51E~100,FFFFF3A0"]
    , ["ICE", "linear,90,100,0,0,1,0~0,FF15356B~50,FF4FB4E8~100,FFF2FDFF"]
    , ["BLOOD", "linear,0,100,0,0,1,0~0,FF2A0005~50,FFD01020~100,FF2A0005"]
    , ["VOID", "around,0,100,0,0,1,0~0,FF1A0B3A~25,FF9A4FE8~50,FF1A0B3A~75,FF9A4FE8~100,FF1A0B3A"]
    , ["FOREST", "linear,0,100,0,0,1,0~0,FF1F4A1A~50,FF8AD45A~100,FF1F4A1A"]
    , ["RAINBOW", "linear,0,100,0,0,1,0~0,FFFF4040~20,FFFFB030~40,FFF4F040~60,FF50D860~80,FF4A90FF~100,FFB060FF"]
    , ["STEEL", "mirror,0,100,0,0,1,0~0,FFF4F8FC~60,FF9AA6B2~100,FF4A545E"]]
OnMessage(0x201, RLTP(GRDown))
OnMessage(0x200, RLTP(GRMove))
OnMessage(0x202, RLTP(GRUp))

GREdit(title, text, onChange, onEnd) {
    global
    if GRIsOpen()
        GRClose("keep")
    GRNow := GRParse(text), GROld := text, GRTitle := title, GROnChange := onChange, GROnEnd := onEnd, GRSel := 1, GRDrag := false
    local fresh := !IsObject(GRNow)
    if fresh
        GRNow := GRParse(GRReady[1][2])
    local mx, my, l, t, r, b
    MouseGetPos &mx, &my
    MonitorGetWorkArea(MonitorUnder(mx, my), &l, &t, &r, &b)
    GRWin.Show("x" Max(l, Min(r - GRW, mx + 30)) " y" Max(t, Min(b - GRH, my - 60)) " w" GRW " h" GRH)
    DllCall("SetWindowRgn", "ptr", GRWin.Hwnd, "ptr", RLRgn(0, 0, GRW, GRH), "int", 1)
    RLTFront(GRWin, true)
    GRRender()
    if fresh
        GRTell(true)
}

GRIsOpen() => IsSet(GRWin) && DllCall("IsWindowVisible", "ptr", GRWin.Hwnd) || !!GRParkedOpen()
GRParkedOpen() {                                     ; hidden for a moment because you tabbed out
    for p in RLTParked
        if p = GRWin
            return true
    return false
}

; how: keep | cancel | none
GRClose(how) {
    global GRDrag := false, GROnEnd, GROnChange
    DllCall("ReleaseCapture")
    SetTimer RLTP(GRTellLate), 0
    GRWin.Hide()
    fn := GROnEnd, GROnEnd := "", GROnChange := ""
    if IsObject(fn)
        fn.Call(how = "keep" ? GRText(GRNow) : how = "none" ? "" : GROld)
}

; tell the overlay: at once, or (while dragging) at most ~12 times a second, less when recolouring takes long
GRTell(now := false) {
    global GRTellAt
    if !now && A_TickCount < GRTellAt
        return SetTimer(RLTP(GRTellLate), -Max(80, GRTellAt - A_TickCount))
    t0 := A_TickCount
    if IsObject(GROnChange)
        GROnChange.Call(GRText(GRNow))
    GRTellAt := A_TickCount + Max(80, 3 * (A_TickCount - t0))
}
GRTellLate() => GRTell(true)

; a gradient drawn left to right into a box (over a checkerboard: see-through colours show)
GRDrawStrip(g, o, x, y, w, h) {
    hb := 0
    DllCall("gdiplus\GdipCreateHatchBrush", "int", 50, "uint", 0xFF8A7A66, "uint", 0xFF5A4C3C, "ptr*", &hb)
    DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", hb, "int", x, "int", y, "int", w, "int", h)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", hb)
    cw := w > 200 ? 2 : 1
    loop Ceil(w / cw)
        RLChamfer(g, x + (A_Index - 1) * cw, y, Min(cw, w - (A_Index - 1) * cw), h, 0, GRAt(o, ((A_Index - 0.5) * cw) / w))
}

GRStopX(s) => GRBar.x + Round(GRBar.w * s.p / 100)

GRRender() {
    global GRZones := Map(), GRNext := A_TickCount + 15
    if !DllCall("IsWindowVisible", "ptr", GRWin.Hwnd) && RLTPreviewFile = ""
        return
    bmp := RLTCanvas(GRW, GRH, &g)
    RLFrame(g, 0, 0, GRW, GRH)
    RLTextFit(g, "GRADIENT" (GRTitle = "" ? "" : ": " GRTitle), 18, 12, GRW - 60, 26, 17, RL.gold, 0)
    GRZones["x"] := [GRW - 36, 12, 26, 26]
    RLText(g, "✕", GRW - 36, 12, 26, 26, 15, RL.gold)
    S := GRBar, o := GRNow
    RLChamfer(g, S.x - 2, S.y - 2, S.w + 4, S.h + 4, 0, RL.copper), RLChamfer(g, S.x - 1, S.y - 1, S.w + 2, S.h + 2, 0, RL.dark)
    GRDrawStrip(g, o, S.x, S.y, S.w, S.h)
    for i, st in o.stops {                           ; the markers: little houses pointing at their place
        if i = GRSel && GROff
            continue
        cx := GRStopX(st), my := S.y + S.h + 2
        RLPixelArt(g, ["......K......", ".....KKK.....", "....KKKKK....", "...KKKKKKK...", "..KKKKKKKKK..", ".KKKKKKKKKKK."], cx - 6, my, 1
            , Map("K", i = GRSel ? RL.gold : RL.copper))
        RLChamfer(g, cx - 7, my + 6, 15, 15, 0, i = GRSel ? RL.gold : RL.copper)
        RLChamfer(g, cx - 5, my + 8, 11, 11, 0, st.c | 0xFF000000)
    }
    RLText(g, "Click the bar: a new colour. Drag a marker, or pull it away to remove it.", 20, 112, GRW - 40, 16, 11, 0xFFC9B79C, 0)
    Btn(z, label, x, y, w, sel := false, size := 11, h := 28) {
        GRZones[z] := [x, y, w, h]
        RLBox(g, x, y, w, h, sel ? "selected" : "normal")
        RLTextFit(g, label, x, y, w, h, size, RL.ink)
    }
    Val(z, label, v, x, y, w) {                      ; a label over a number you click to type
        RLText(g, label, x, y, w, 14, 10, RL.gold, 0)
        GRZones[z] := [x, y + 15, w, 26]
        RLBox(g, x, y + 15, w, 26, "input")
        RLTextFit(g, v "", x, y + 15, w, 26, 12, RL.ink)
    }
    st := o.stops[GRSel]
    RLHeader(g, "COLOUR " GRSel " OF " o.stops.Length, 20, 132, GRW - 40)
    RLText(g, "COLOUR", 20, 156, 120, 14, 10, RL.gold, 0)
    GRZones["color"] := [20, 171, 120, 26]
    RLBox(g, 20, 171, 120, 26, "normal")
    RLChamfer(g, 27, 177, 14, 14, 0, RL.dark), RLChamfer(g, 28, 178, 12, 12, 0, st.c | 0xFF000000)
    RLText(g, "CHANGE ▾", 44, 171, 92, 26, 11, RL.ink)
    Val("place", "PLACE %", GRNum(st.p), 150, 156, 80), Val("alpha", "OPACITY %", Round((st.c >> 24) / 2.55), 240, 156, 80)
    Btn("del", "REMOVE", 330, 171, 90, , , 26)
    RLHeader(g, "HOW IT RUNS", 20, 206, GRW - 40)
    for i, t in [["linear", "LINEAR"], ["mirror", "MIRROR"], ["radial", "RADIAL"], ["around", "AROUND"]]
        Btn("type:" t[1], t[2], 20 + (i - 1) * 101, 230, 97, o.type = t[1])
    Val("angle", o.type = "around" ? "STARTS AT °" : "ANGLE °", GRNum(o.angle), 20, 264, 62)
    Btn("ang-", "−15", 86, 279, 34, , 10, 26), Btn("ang+", "+15", 124, 279, 34, , 10, 26)
    Val("scale", "SPREAD %", GRNum(o.scale), 170, 264, 74), Val("shift", "SLIDE %", GRNum(o.shift), 254, 264, 74)
    Val("steps", "BANDS", o.steps > 1 ? o.steps : "SMOOTH", 338, 264, 82)
    Btn("shade", "SHADING: " (o.shade ? "ON" : "OFF"), 20, 314, 112, o.shade), Btn("repeat", "REPEAT: " (o.repeat ? "ON" : "OFF"), 138, 314, 104, o.repeat)
    Btn("rev", "REVERSE", 248, 314, 80), Btn("even", "EVEN OUT", 334, 314, 86)
    for i, r in GRReady {                            ; ready-made ones
        x := 20 + (i - 1) * 50
        GRZones["ready:" i] := [x, 352, 47, 36]
        RLChamfer(g, x, 352, 47, 20, 0, RL.copper), GRDrawStrip(g, GRParse(r[2]), x + 1, 353, 45, 18)
        RLTextFit(g, r[1], x - 1, 373, 49, 14, 9, 0xFFC9B79C, 1, 7)
    }
    Btn("none", "NO GRADIENT", 20, GRH - 50, 124, , 12, 34), Btn("cancel", "CANCEL", 152, GRH - 50, 124, , 12, 34)
    Btn("done", "DONE", 284, GRH - 50, 136, true, 13, 34)
    RLTShow(bmp, g, GRPic)
}

GRDown(wParam, lParam, msg, hwnd) {
    global GRSel, GRDrag, GROff := false
    if hwnd != GRWin.Hwnd && hwnd != GRPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48, S := GRBar
    if x >= S.x - 8 && x <= S.x + S.w + 8 && y >= S.y && y <= S.y + S.h + 24 {
        hit := 0
        if y > S.y + S.h - 2                         ; on a marker (the picked one first)
            for i, st in GRNow.stops
                if Abs(x - GRStopX(st)) <= 8 && (!hit || i = GRSel)
                    hit := i
        GRSel := hit ? hit : GRAdd(GRNow, (x - S.x) * 100 / S.w), GRDrag := true
        DllCall("SetCapture", "ptr", GRWin.Hwnd)
        GRRender()
        return 0
    }
    for k, r in GRZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4] {
            SetTimer(GRZone.Bind(k), -1)
            return 0
        }
    PostMessage 0xA1, 2, , , GRWin                   ; drag the window by empty space
    return 0
}

GRMove(wParam, lParam, msg, hwnd) {
    global GRSel, GROff
    if !GRDrag || hwnd != GRWin.Hwnd && hwnd != GRPic.Hwnd
        return
    if !(wParam & 1)                                 ; let go while the window was hidden (tabbed out)
        return GRUp(wParam, lParam, msg, hwnd)
    x := lParam << 48 >> 48, y := lParam << 32 >> 48, S := GRBar
    GROff := GRNow.stops.Length > 2 && (y < S.y - 45 || y > S.y + S.h + 60)
    GRSel := GRMoveStop(GRNow, GRSel, Round((x - S.x) * 100 / S.w, 1))
    if A_TickCount >= GRNext
        GRRender()
    GRTell()
    return 0
}

GRUp(wParam, lParam, msg, hwnd) {
    global GRDrag, GROff, GRSel
    if !GRDrag
        return
    GRDrag := false
    DllCall("ReleaseCapture")
    if GROff
        GRNow.stops.RemoveAt(GRSel), GRSel := Max(1, GRSel - 1)
    GROff := false
    GRRender(), GRTell(true)
    return 0
}

GRZone(z) {
    global GRSel, GRNow
    o := GRNow, st := o.stops[GRSel], p := StrSplit(z, ":")
    Ask(label, v, fn) => RLTAsk(label, v, (t) => IsNumber(Trim(t)) ? (fn.Call(Number(Trim(t))), GRRender(), GRTell(true)) : 0)
    switch p[1] {
        case "x", "done": return GRClose("keep")
        case "cancel": return GRClose("cancel")
        case "none": return GRClose("none")
        case "color":
            names := []
            for c in OBPalette
                names.Push(c[1])
            names.Push("PICK FROM SCREEN", "CUSTOM…")
            WinGetPos &wx, &wy, , , GRWin
            return RLTDropdown(names, wx + 20, wy + 198, 180, GRColorPicked)
        case "place": return Ask("Place % (0 = the start, 100 = the end)", GRNum(st.p), (n) => GRPlace(n))
        case "alpha": return Ask("Opacity % of this colour", Round((st.c >> 24) / 2.55), (n) => st.c := Round(Max(0, Min(100, n)) * 2.55) << 24 | (st.c & 0xFFFFFF))
        case "del":
            if o.stops.Length > 2
                o.stops.RemoveAt(GRSel), GRSel := Max(1, GRSel - 1)
            else
                return (ToolTip("A gradient needs at least two colours."), SetTimer(() => ToolTip(), -2000))
        case "type": o.type := p[2]
        case "angle": return Ask("Angle ° (0 = left to right, 90 = bottom to top)", GRNum(o.angle), (n) => o.angle := Mod(n, 360))
        case "ang-": o.angle := Mod(o.angle - 15, 360)
        case "ang+": o.angle := Mod(o.angle + 15, 360)
        case "scale": return Ask("Spread % (100 = over the whole picture)", GRNum(o.scale), (n) => o.scale := Max(1, Min(1000, n)))
        case "shift": return Ask("Slide it along by %", GRNum(o.shift), (n) => o.shift := Max(-1000, Min(1000, n)))
        case "steps": return Ask("Flat bands (0 = smooth, else 2-64)", o.steps, (n) => o.steps := n < 2 ? 0 : Min(64, Round(n)))
        case "shade": o.shade := !o.shade ? 1 : 0
        case "repeat": o.repeat := !o.repeat ? 1 : 0
        case "rev": GRReverse(o), GRSel := o.stops.Length + 1 - GRSel
        case "even": GREven(o)
        case "ready": GRNow := GRParse(GRReady[Integer(p[2])][2]), GRSel := 1
    }
    GRRender(), GRTell(true)
}

GRPlace(n) {
    global GRSel := GRMoveStop(GRNow, GRSel, n)
}

GRColorPicked(item) {
    Put(c) {
        st := GRNow.stops[Min(GRSel, GRNow.stops.Length)]
        st.c := (st.c & 0xFF000000) | (c & 0xFFFFFF)
        GRRender(), GRTell(true)
    }
    if item = "PICK FROM SCREEN"
        return OBScreenPick(Put)
    if item = "CUSTOM…"
        return (c := OBAskColor(GRNow.stops[GRSel].c, GRWin.Hwnd)) ? Put(c) : 0
    for c in OBPalette
        if c[1] = item
            Put(c[2])
}
