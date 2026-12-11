; ============================================================================
;  HelpPanel - ? > HELP: HELP.txt in a window to read (user, 2026-12-08; it used to open in Notepad). Its topics on the left,
;  the text on the right; the wheel and the bar scroll. HPParse (HelpLogic.ahk) splits the text up. Included by Help.ahk.
; ============================================================================
global HPW := 820, HPH := 640, HPZones := Map(), HPTopics := [], HPAt := 1, HPScroll := 0, HPMax := 0, HPHz := "", HPSliding := false
global HPBox := {x: 236, y: 56, w: 548, h: 566}      ; where the text goes
global HPWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "RLTools help")
HPWin.BackColor := "2A1F14", HPWin.MarginX := 0, HPWin.MarginY := 0
global HPPic := HPWin.AddPicture("x0 y0 w" HPW " h" HPH " +0xE")
OnMessage(0x201, RLTP(HPClick)), OnMessage(0x20A, RLTP(HPWheel))

HPOpen() {
    global HPTopics
    f := A_ScriptDir "\HELP.txt"
    HPTopics := FileExist(f) ? HPParse(FileRead(f, "UTF-8")) : []
    if !HPTopics.Length {
        MsgBox "HELP.txt is missing from the RLTools folder, or empty. UPDATE puts it back.", "RLTools", "Icon! 0x40000"
        return
    }
    if !DllCall("IsWindowVisible", "ptr", HPWin.Hwnd) {
        WinGetPos &mx, &my, &mw, , RLTMenu
        MonitorGetWorkArea(MonitorUnder(mx, my), &l, &t, &r, &b)
        x := mx + mw + 8 + HPW <= r ? mx + mw + 8 : mx - HPW - 8 >= l ? mx - HPW - 8 : l + (r - l - HPW) // 2
        HPWin.Show("x" x " y" Max(t, Min(my, b - HPH)) " w" HPW " h" HPH)
        DllCall("SetWindowRgn", "ptr", HPWin.Hwnd, "ptr", RLRgn(0, 0, HPW, HPH), "int", 1)
    }
    RLTFront(HPWin)
    SetTimer RLTP(HPHover), 60
    HPGo(Min(HPAt, HPTopics.Length))
}
HPGo(i) {
    global HPAt := i, HPScroll := 0
    if !HPTopics[i].blocks.Length && i < HPTopics.Length         ; only a heading: its first topic
        HPAt := i + 1
    HPRender()
}

; text that wraps to w: draws it (argb = "" only measures) and returns its height
HPText(g, s, x, y, w, size, argb := "") {
    font := 0, fmt := 0, br := 0, rc := Buffer(16), bb := Buffer(16, 0)
    NumPut("float", x, "float", y, "float", w, "float", 4000, rc)
    DllCall("gdiplus\GdipCreateFont", "ptr", RLFont.fam, "float", size, "int", 1, "int", 2, "ptr*", &font)
    DllCall("gdiplus\GdipCreateStringFormat", "int", 0, "int", 0, "ptr*", &fmt)
    DllCall("gdiplus\GdipMeasureString", "ptr", g, "wstr", s, "int", -1, "ptr", font, "ptr", rc, "ptr", fmt, "ptr", bb, "ptr", 0, "ptr", 0)
    if argb != "" {
        DllCall("gdiplus\GdipCreateSolidFill", "uint", argb, "ptr*", &br)
        DllCall("gdiplus\GdipDrawString", "ptr", g, "wstr", s, "int", -1, "ptr", font, "ptr", rc, "ptr", fmt, "ptr", br)
        DllCall("gdiplus\GdipDeleteBrush", "ptr", br)
    }
    DllCall("gdiplus\GdipDeleteStringFormat", "ptr", fmt), DllCall("gdiplus\GdipDeleteFont", "ptr", font)
    return Ceil(NumGet(bb, 12, "float"))
}

HPRender() {
    global HPZones := Map(), HPMax, HPScroll
    if !HPTopics.Length || !DllCall("IsWindowVisible", "ptr", HPWin.Hwnd) && RLTPreviewFile = ""
        return
    bmp := RLTCanvas(HPW, HPH, &g)
    RLFrame(g, 0, 0, HPW, HPH)
    RLText(g, "HELP", 18, 12, 120, 26, 18, RL.gold, 0)
    HPZones["close"] := [HPW - 40, 12, 26, 26], RLText(g, "✕", HPW - 40, 12, 26, 26, 16, HPHz = "close" ? 0xFFFFFFFF : RL.gold)
    y := 48
    for i, t in HPTopics {                           ; the topics
        head := !t.blocks.Length
        if head {
            RLTextFit(g, t.title, 18, y, 196, 24, 12, RL.gold, 0)
        } else {
            HPZones["t:" i] := [16, y, 200, 23], on := i = HPAt, hov := HPHz = "t:" i
            if on || hov
                RLBox(g, 16, y, 200, 23, on ? "selected" : "hover")
            RLTextFit(g, t.title, t.sub ? 34 : 24, y, t.sub ? 178 : 188, 23, 12, on || hov ? RL.ink : RL.fill, 0)
        }
        y += 25
    }
    RLChamfer(g, 224, 48, 1, HPH - 66, 0, 0x80E6AB71)
    t := HPTopics[HPAt], b := HPBox
    RLTextFit(g, t.title, b.x + 2, 12, HPW - b.x - 60, 28, 18, RL.fill, 0)
    total := HPDraw(g, t, b, 0, false)
    HPMax := Max(0, total - b.h), HPScroll := Max(0, Min(HPMax, HPScroll))
    DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", b.x, "int", b.y, "int", b.w, "int", b.h, "int", 0)
    HPDraw(g, t, b, HPScroll, true)
    DllCall("gdiplus\GdipResetClip", "ptr", g)
    if HPMax {
        s := HPBar()
        HPZones["bar"] := [s.x - 4, s.y, 20, s.h]
        RLChamfer(g, s.x, s.y, 12, s.h, 1, 0xFF1A130C)
        RLChamfer(g, s.x, s.ty, 12, s.th, 1, RL.copper), RLChamfer(g, s.x + 1, s.ty + 1, 10, s.th - 2, 1, RL.fill)
    }
    RLTShow(bmp, g, HPPic)
}

; the topic's text from sc down; returns how high all of it is
HPDraw(g, t, b, sc, show) {
    y := b.y - sc, col := 0xFFE8D9C0
    tw := 0                                          ; the widest term: the descriptions of a topic line up
    for k in t.blocks
        if k.kind = "row"
            tw := Max(tw, Min(170, Ceil(RLTextWidth(g, k.term, 14)) + 12))
    for k in t.blocks {
        x := b.x + k.ind * 14, w := b.w - k.ind * 14
        if k.kind = "gap" {
            y += 10
            continue
        }
        off := k.kind = "row" ? tw : k.kind = "li" ? 20 : 0
        h := HPText(g, k.text, x + off, y, w - off, 14)
        if off
            h := Max(h, HPText(g, k.term, x, y, off, 14))
        if show && y + h > b.y && y < b.y + b.h {
            url := RegExMatch(k.text, "https?://[^\s)]+", &m) ? RTrim(m[], ".,") : ""
            if off
                HPText(g, k.term, x, y, off, 14, RL.gold)
            HPText(g, k.text, x + off, y, w - off, 14, k.kind = "q" ? RL.gold : url != "" ? (HPHz = "u:" url ? 0xFFFFFFFF : 0xFF9FC4FF) : col)
            if url != ""
                HPZones["u:" url] := [x, Max(b.y, y), w, Min(y + h, b.y + b.h) - Max(b.y, y)]
        }
        y += h + (k.kind = "q" ? 1 : 5)
    }
    return y - (b.y - sc)
}

HPBar() {
    b := HPBox, th := Max(30, b.h * b.h // (b.h + HPMax))
    return {x: HPW - 28, y: b.y, h: b.h, th: th, ty: b.y + (HPMax ? (b.h - th) * HPScroll // HPMax : 0)}
}
HPZoneAt(x, y) {
    for k, r in HPZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4]
            return k
    return ""
}
HPHover() {
    global HPHz
    if !DllCall("IsWindowVisible", "ptr", HPWin.Hwnd)
        return SetTimer(RLTP(HPHover), RLTParkedHas(HPWin) ? 60 : 0)
    MouseGetPos &mx, &my, &win
    z := ""
    if win = HPWin.Hwnd {
        WinGetPos &px, &py, , , HPWin
        z := HPZoneAt(mx - px, my - py)
    }
    if z != HPHz
        HPHz := z, HPRender()
}
HPClick(wParam, lParam, msg, hwnd) {
    if hwnd != HPWin.Hwnd && hwnd != HPPic.Hwnd
        return
    z := HPZoneAt(lParam << 48 >> 48, lParam << 32 >> 48)
    if z = ""
        PostMessage 0xA1, 2, , , HPWin
    else
        SetTimer(HPZone.Bind(z), -1)
    return 0
}
HPZone(z) {
    if z = "close"
        HPWin.Hide()
    else if z = "bar"
        HPSlide()
    else if SubStr(z, 1, 2) = "t:"
        HPGo(Integer(SubStr(z, 3)))
    else if SubStr(z, 1, 2) = "u:"
        try Run SubStr(z, 3)
}
HPSlide() {                                          ; click or drag the bar (on a timer, not in the click)
    global HPScroll, HPSliding
    if HPSliding
        return
    HPSliding := true
    try {
        WinGetPos , &py, , , HPWin
        while GetKeyState("LButton", "P") && DllCall("IsWindowVisible", "ptr", HPWin.Hwnd) {
            MouseGetPos , &my
            s := HPBar(), to := Round(Max(0, Min(1, (my - py - s.y - s.th / 2) / Max(1, s.h - s.th))) * HPMax)
            if to != HPScroll
                HPScroll := to, HPRender()
            Sleep 15
        }
    } finally
        HPSliding := false
}
HPWheel(wParam, lParam, msg, hwnd) {
    global HPScroll
    if hwnd != HPWin.Hwnd && hwnd != HPPic.Hwnd
        return
    to := Max(0, Min(HPMax, HPScroll + ((wParam << 32 >> 48) > 0 ? -60 : 60)))
    if to != HPScroll
        HPScroll := to, HPRender()
    return 0
}
