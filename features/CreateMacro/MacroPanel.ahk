; ============================================================================
;  MacroPanel - Create Macro's windows (included by CreateMacro.ahk).
;    CMPanel   the MACRO PANEL: every EXTERNAL macro in a small list (name, edit, run), drag it anywhere; the arrow closes
;              it into CMTab, a tab at the nearer side of the screen (click: open again, drag: move)
;    CMEWin    a recorded macro's settings
;    CMAWin    LINE UP: the instructions and START; CMGhost = the start picture over the game
;    CMSign    the RECORDING sign at the top of the game
; ============================================================================

global CMPW := 236, CMPRow := 27, CMPMax := 9, CMPZones := Map(), CMPHz := "", CMPTop := 0, CMPSeen := ""
global CMPanel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x0A000000", "Macro panel")       ; never takes the focus from Roblox
CMPanel.BackColor := "2A1F14", CMPanel.MarginX := 0, CMPanel.MarginY := 0
global CMPPic := CMPanel.AddPicture("x0 y0 w" CMPW " h" (48 + 9 * 27) " +0xE")
global CMTab := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000000", "Macro tab")
CMTab.BackColor := "2A1F14", CMTab.MarginX := 0, CMTab.MarginY := 0
global CMTabPic := CMTab.AddPicture("x0 y0 w24 h92 +0xE")
global CMEW := 400, CMEH := 528, CMEZones := Map(), CMEHz := ""
global CMEdit := {stored: "", set: Map(), len: 0, n: 0, pics: 0, shot: false}
global CMEWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Macro settings")
CMEWin.BackColor := "2A1F14", CMEWin.MarginX := 0, CMEWin.MarginY := 0
global CMEPic := CMEWin.AddPicture("x0 y0 w" CMEW " h" CMEH " +0xE")
global CMAW := 380, CMAZones := Map()
global CMAWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000000", "Line up")
CMAWin.BackColor := "2A1F14", CMAWin.MarginX := 0, CMAWin.MarginY := 0
global CMAPic := CMAWin.AddPicture("x0 y0 w" CMAW " h400 +0xE")
global CMGhost := RLTOverlayNew(), CMSign := RLTOverlayNew()
OnMessage(0x201, RLTP(CMClick))
OnMessage(0x20A, RLTP(CMWheel))
OnMessage(0x232, RLTP(CMTabMoved))

global CMIcoPencil := ["......KK.", ".....KWWK", "....KWWKK", "...KWWKK.", "..KWWKK..", ".KWWKK...", "KPWKK....", "KPPK.....", "KKK......"]
global CMIcoPlay := ["G......", "GGG....", "GGGGG..", "GGGGGGG", "GGGGG..", "GGG....", "G......"]
global CMIcoStop := ["RRRRRRR", "RRRRRRR", "RRRRRRR", "RRRRRRR", "RRRRRRR", "RRRRRRR", "RRRRRRR"]
global CMIcoRec := ["..RRR..", ".RRRRR.", "RRRRRRR", "RRRRRRR", "RRRRRRR", ".RRRRR.", "..RRR.."]
global CMIcoSide := ["K...", "KK..", "KKK.", "KKKK", "KKK.", "KK..", "K..."]
global CMIcoPal := Map("K", RL.ink, "W", 0xFFFFF1D8, "P", 0xFFC98A4A, "G", 0xFF3E7A2E, "R", 0xFFBA2A1A)

; from CMWatch, every 100 ms: the mouse over buttons, and macros that started or ended
CMWinWatch() {
    global CMPHz, CMEHz
    static n := 0
    if DllCall("IsWindowVisible", "ptr", CMPanel.Hwnd) {
        if (z := CMZoneAt(CMPanel, CMPZones)) != CMPHz
            CMPHz := z, CMPRender()
        if !Mod(++n, 10) && CMPState() != CMPSeen
            CMPRender()
    }
    if DllCall("IsWindowVisible", "ptr", CMEWin.Hwnd) && (z := CMZoneAt(CMEWin, CMEZones)) != CMEHz
        CMEHz := z, CMERender()
}
CMZoneAt(win, zones) {
    MouseGetPos &mx, &my, &h
    if h != win.Hwnd
        return ""
    WinGetPos &px, &py, , , win
    return CMZoneIn(zones, mx - px, my - py)
}
CMZoneIn(zones, x, y) {
    for k, r in zones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4]
            return k
    return ""
}

; ------------------------------ the macro panel --------------------------------
CMPanelIsOn() => IniRead(RLTINI, "MacroPanel", "On", 0) = 1
CMPanelSwitch() {
    on := !CMPanelIsOn()
    IniWrite on ? 1 : 0, RLTINI, "MacroPanel", "On"
    if on
        CMPanelShow()
    else
        CMPanel.Hide(), CMTab.Hide()
}
CMPanelH() => 46 + Max(1, Min(CMPMax, EXList().Length)) * CMPRow
CMPanelShow() {
    IniWrite 0, RLTINI, "MacroPanel", "Tab"
    CMTab.Hide()
    c := KCClient()
    CMPanel.Show("NA x" (c.x + c.w - CMPW - 16) " y" (c.y + c.h // 3) " w" CMPW " h" CMPanelH())   ; (or where you left it: RLTPanelShown)
    RLTFront(CMPanel)
    CMPRender()
}
CMPState() {
    s := "", titles := EXTitles()
    for e in EXList()
        s .= e "`n" (EXRunning(EXPathOf(e), titles) ? 1 : 0)
    return s
}

CMPRender() {
    global CMPZones, CMPTop, CMPSeen
    static shownH := 0
    if RLTPreviewFile = "" && !DllCall("IsWindowVisible", "ptr", CMPanel.Hwnd)
        return
    list := EXList(), titles := EXTitles(), CMPSeen := CMPState(), h := CMPanelH(), CMPZones := Map()
    CMPTop := Max(0, Min(CMPTop, list.Length - CMPMax))
    bmp := RLTCanvas(CMPW, h, &g)
    RLFrame(g, 0, 0, CMPW, h, false)
    RLText(g, "MACROS", 14, 8, 90, 24, 14, RL.gold, 0)
    Ico(z, art, x, y, w, kind := "normal") {
        CMPZones[z] := [x, y, w, 22]
        RLBox(g, x, y, w, 22, CMPHz = z ? "hover" : kind)
        RLPixelArt(g, art, x + (w - StrLen(art[1])) // 2, y + (22 - art.Length) // 2, 1, CMIcoPal)
    }
    Ico("rec", CMRec.on ? CMIcoStop : CMIcoRec, CMPW - 92, 9, 26, CMRec.on ? "selected" : "normal")
    Ico("tab", CMIcoSide, CMPW - 63, 9, 26)
    CMPZones["close"] := [CMPW - 34, 9, 24, 22], RLText(g, "✕", CMPW - 34, 9, 24, 22, 14, CMPHz = "close" ? 0xFFFFFFFF : RL.gold)
    bar := list.Length > CMPMax, rw := CMPW - 16 - (bar ? 12 : 0), y := 38
    loop Min(CMPMax, list.Length) {
        i := CMPTop + A_Index, path := EXPathOf(list[i])
        there := FileExist(path) != "", on := there && EXRunning(path, titles)
        RLBox(g, 8, y, rw, CMPRow - 3, on ? "selected" : "normal")
        RLText(g, EXName(path), 16, y, rw - 66, CMPRow - 3, 12, there ? RL.ink : RL.disText, 0)
        Ico("edit:" i, CMIcoPencil, 8 + rw - 54, y + 1, 25)
        if there
            Ico("run:" i, on ? CMIcoStop : CMIcoPlay, 8 + rw - 27, y + 1, 25)
        y += CMPRow
    }
    if !list.Length
        RLText(g, "The red dot records one.", 14, y, CMPW - 28, 24, 12, 0xFFC9B79C, 0)
    if bar {
        th := CMPMax * CMPRow - 3, bh := Max(20, th * CMPMax // list.Length), by := 38 + (th - bh) * CMPTop // (list.Length - CMPMax)
        CMPZones["bar"] := [CMPW - 20, 38, 14, th]
        RLChamfer(g, CMPW - 17, 38, 8, th, 1, 0xFF1A130C), RLChamfer(g, CMPW - 17, by, 8, bh, 1, RL.copper), RLChamfer(g, CMPW - 16, by + 1, 6, bh - 2, 1, RL.fill)
    }
    if RLTPreviewFile = "" && shownH != h {
        shownH := h
        CMPanel.Move(, , CMPW, h)
        DllCall("SetWindowRgn", "ptr", CMPanel.Hwnd, "ptr", RLRgn(0, 0, CMPW, h), "int", 1)
    }
    RLTShow(bmp, g, CMPPic)
}

; closed into a tab at the nearer side of the screen
CMTabShow() {
    IniWrite 1, RLTINI, "MacroPanel", "Tab"
    if DllCall("IsWindowVisible", "ptr", CMPanel.Hwnd) {
        WinGetPos &x, &y, , , CMPanel
        x += CMPW // 2
    } else {
        c := KCClient(), x := c.x + c.w - 12, y := c.y + c.h // 3
        if RegExMatch(IniRead(RLTINI, "MacroPanel", "TabAt", ""), "^(-?\d+),(-?\d+)$", &m)
            x := Integer(m[1]), y := Integer(m[2])
    }
    CMPanel.Hide()
    CMTabPlace(x, y)
}
CMTabPlace(x, y) {
    MonitorGet(MonitorUnder(x, y), &l, &t, &r, &b)
    left := x < (l + r) // 2, y := Max(t, Min(b - 92, y))
    CMTabDraw(left)
    CMTab.Show("NA x" (left ? l : r - 24) " y" y " w24 h92")
    RLTFront(CMTab)
    IniWrite (left ? l + 12 : r - 12) "," y, RLTINI, "MacroPanel", "TabAt"
}
CMTabDraw(left) {
    bmp := RLTCanvas(24, 92, &g)
    RLFrame(g, 0, 0, 24, 92, false)
    for i, c in StrSplit("MACRO")
        RLText(g, c, 0, 6 + (i - 1) * 13, 24, 14, 11, RL.gold)
    RLPixelArt(g, left ? ["K..", "KK.", "KKK", "KK.", "K.."] : ["..K", ".KK", "KKK", ".KK", "..K"], 9, 75, 2, Map("K", RL.copper))
    RLTShow(bmp, g, CMTabPic)
}
CMTabMoved(wParam, lParam, msg, hwnd) {              ; dragged: it snaps to the nearer side
    if hwnd != CMTab.Hwnd
        return
    WinGetPos &x, &y, , , CMTab
    CMTabPlace(x + 12, y)
}
CMTabPress() {                                       ; click = open the panel, drag = move the tab
    MouseGetPos &sx, &sy
    while GetKeyState("LButton", "P") {
        MouseGetPos &cx, &cy
        if Abs(cx - sx) > 4 || Abs(cy - sy) > 4
            return PostMessage(0xA1, 2, , , CMTab)
        Sleep 10
    }
    CMPanelShow()
}

CMWheel(wParam, lParam, msg, hwnd) {
    global CMPTop
    if hwnd != CMPanel.Hwnd && hwnd != CMPPic.Hwnd
        return
    CMPTop += (wParam << 32 >> 48) > 0 ? -1 : 1
    SetTimer RLTP(CMPRender), -1
    return 0
}
CMBarSlide() {                                       ; (on a timer, so it never holds up a click handler)
    global CMPTop
    n := EXList().Length - CMPMax, th := CMPMax * CMPRow - 3
    while GetKeyState("LButton", "P") && n > 0 {
        MouseGetPos , &my
        WinGetPos , &py, , , CMPanel
        to := Round(Max(0, Min(1, (my - py - 48) / Max(1, th - 20))) * n)
        if to != CMPTop
            CMPTop := to, CMPRender()
        Sleep 15
    }
}

CMClick(wParam, lParam, msg, hwnd) {
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    if hwnd = CMTab.Hwnd || hwnd = CMTabPic.Hwnd {
        SetTimer RLTP(CMTabPress), -1
        return 0
    }
    for p in [[CMPanel, CMPPic, CMPZones, CMPZone], [CMEWin, CMEPic, CMEZones, CMEZone], [CMAWin, CMAPic, CMAZones, CMAZone]]
        if hwnd = p[1].Hwnd || hwnd = p[2].Hwnd {
            if (z := CMZoneIn(p[3], x, y)) != ""
                SetTimer p[4].Bind(z), -1
            else
                PostMessage 0xA1, 2, , , p[1]        ; drag it by an empty spot
            return 0
        }
}
CMPZone(z) {
    switch z {
        case "close":
            CMPanelSwitch()
            return RLTMenuOpen() ? RLTRenderMenu() : 0
        case "tab": return CMTabShow()
        case "rec": return CMRec.on ? CMRecStop(true) : CMRecord()
        case "bar": return CMBarSlide()
    }
    list := EXList()
    if !RegExMatch(z, "^(edit|run):(\d+)$", &m) || m[2] > list.Length
        return
    st := EXStored(list[Integer(m[2])])
    if m[1] = "run"
        return CMPlay(st)
    MouseGetPos &mx, &my
    RLTDropdown(CMMenu(st), mx - 200, my + 8, 220, CMPick.Bind(st))
}

; ------------------------------ a recorded macro's settings ---------------------
CMEditLoad(st) {
    try m := MLParse(FileRead(CMStoredPath(st), "UTF-8"))
    catch
        m := ""
    if !IsObject(m)
        return false
    CMEdit.stored := st, CMEdit.len := MLLength(m.events), CMEdit.n := m.events.Length, CMEdit.pics := m.pics.Count
    CMEdit.set := m.set, CMEdit.shot := m.shot != ""
    return true
}
CMOpenEdit(st) {
    if !CMEditLoad(st)
        return EXTip("This macro's steps can't be read.")
    c := KCClient()
    if !DllCall("IsWindowVisible", "ptr", CMEWin.Hwnd)
        CMEWin.Show("x" (c.x + (c.w - CMEW) // 2) " y" (c.y + Max(0, (c.h - CMEH) // 2)) " w" CMEW " h" CMEH)
    DllCall("SetWindowRgn", "ptr", CMEWin.Hwnd, "ptr", RLRgn(0, 0, CMEW, CMEH), "int", 1)
    RLTFront(CMEWin)
    CMERender()
}
CMERender() {
    global CMEZones := Map()
    s := CMEdit.set, st := CMEdit.stored, key := CMKeyOf(st)
    bmp := RLTCanvas(CMEW, CMEH, &g)
    RLFrame(g, 0, 0, CMEW, CMEH)
    RLText(g, "MACRO SETTINGS", 18, 12, 240, 26, 18, RL.gold, 0)
    CMEZones["close"] := [CMEW - 40, 12, 26, 26]
    RLText(g, "✕", CMEW - 40, 12, 26, 26, 16, CMEHz = "close" ? 0xFFFFFFFF : RL.gold)
    Btn(z, label, x, y, w, kind := "normal", ink := "") {
        CMEZones[z] := [x, y, w, 28]
        RLBox(g, x, y, w, 28, CMEHz = z ? "hover" : kind)
        RLTextFit(g, label, x + 2, y, w - 4, 28, 12, ink = "" ? RL.ink : ink)
    }
    Row(label, note, y, z, val, on := false) {
        RLText(g, label, 20, y - 2, 226, 20, 13, RL.fill, 0)
        RLTextFit(g, note, 20, y + 15, 226, 16, 11, 0xFFC9B79C, 0, 9)
        Btn(z, val, 252, y, CMEW - 272, on ? "selected" : "normal", on ? RL.green : "")
    }
    RLTextFit(g, EXName(st), 20, 44, 226, 24, 16, RL.fill, 0, 10)
    Btn("name", "RENAME", 252, 42, CMEW - 272)
    RLText(g, MLTime(CMEdit.len) " long · " CMEdit.n " steps" (CMEdit.pics ? " · " CMEdit.pics " waits" : "") (s["size"] != "" ? " · recorded at " s["size"] : "")
        , 20, 70, CMEW - 40, 18, 11, 0xFFC9B79C, 0)
    y := 98, cam := s["camera"]
    Row("HOTKEY", "Starts it, and stops it again.", y, "key", key = "" ? "NONE" : StrUpper(key)), y += 38
    Row("CAMERA", cam = "locked" ? "Plays your turns; your mouse can't turn it." : cam = "off" ? "The macro never turns the camera." : "Plays your turns; your mouse stays free."
        , y, "cam", cam = "locked" ? "LOCKED TO ROUTE" : cam = "off" ? "OFF" : "RECORDED"), y += 38
    Row("MOUSE CLICKS", "Plays your clicks and where the mouse was.", y, "clicks", s["clicks"] ? "ON" : "OFF", s["clicks"]), y += 38
    Row("LINE UP FIRST", "Shows the start picture before it runs.", y, "align", !CMEdit.shot ? "NO PICTURE" : s["align"] ? "ON" : "OFF", s["align"] && CMEdit.shot), y += 38
    Row("INSTRUCTIONS", s["note"] = "" ? "Your text, shown while lining up." : s["note"], y, "note", s["note"] = "" ? "WRITE" : "CHANGE"), y += 38
    Row("WASD STOPS IT", "Press W, A, S or D to take over.", y, "wasd", s["wasd"] ? "ON" : "OFF", s["wasd"]), y += 38
    Row("EXTRA WAIT FOR PING", "After pauses, never while a key is held.", y, "ping", s["ping"] ? s["ping"] " MS" : "NONE"), y += 38
    Row("REPEAT", "How many times in a row.", y, "repeat", s["repeat"] = 0 ? "UNTIL STOPPED" : s["repeat"] = 1 ? "ONCE" : s["repeat"] " TIMES"), y += 40
    RLChamfer(g, 20, y, CMEW - 40, 1, 0, 0x80E6AB71), y += 9
    stop := RLTHotkeyName("MacroStop"), w := (CMEW - 52) // 3
    on := EXRunning(CMStoredPath(st), EXTitles())
    Btn("run", on ? "STOP" : "RUN", 20, y, w, "selected"), Btn("again", "RECORD AGAIN", 26 + w, y, w), Btn("shot", "NEW PICTURE", 32 + 2 * w, y, w), y += 33
    Btn("steps", "EDIT THE STEPS", 20, y, w), Btn("del", "DELETE", 26 + w, y, w), y += 31
    RLTextFit(g, (stop = "" ? "" : StrUpper(stop) " stops a playing macro. ") "Its file has the picture in it: look at it before you share it."
        , 20, y, CMEW - 40, 16, 11, 0xFFC9B79C, 0, 9)
    RLTShow(bmp, g, CMEPic)
}
CMEZone(z) {
    st := CMEdit.stored, s := CMEdit.set
    switch z {
        case "close": return CMEWin.Hide()
        case "name": return CMPick(st, "RENAME")
        case "key": return CMAskKey(st)
        case "cam": CMSet(st, "camera", s["camera"] = "locked" ? "recorded" : s["camera"] = "recorded" ? "off" : "locked")
        case "clicks", "wasd": CMSet(st, z, s[z] ? 0 : 1)
        case "align":
            if CMEdit.shot
                CMSet(st, z, s[z] ? 0 : 1)
            else
                EXTip("Click NEW PICTURE first.")
        case "ping": CMSet(st, "ping", s["ping"] < 50 ? 50 : s["ping"] < 100 ? 100 : s["ping"] < 150 ? 150 : s["ping"] < 250 ? 250 : 0)
        case "note": return RLTAsk("What to do before it starts", s["note"], (t) => (CMSet(st, "note", Trim(t)), CMERender()), , , 340)
        case "repeat": return RLTAsk("How many times? 0 = until stopped", s["repeat"], CMSetRepeat.Bind(st))
        case "run":
            CMEWin.Hide()
            return CMPlay(st)
        case "again": return CMRecord(st)
        case "shot": return CMNewShot(st)
        case "steps": return CMPick(st, "EDIT THE STEPS")
        case "del": return CMDelete(st)
    }
    CMERender()
}
CMSetRepeat(st, t) {
    if IsInteger(t := Trim(t)) && t >= 0
        CMSet(st, "repeat", Integer(t)), CMERender()
}
CMNewShot(st) {
    path := CMStoredPath(st), shot := ""
    try shot := CMTakeShot()
    if shot = ""
        return EXTip("Open Roblox first: the picture is what the game shows now.")
    try CMWrite(path, MLSetText(MLSetShot(FileRead(path, "UTF-8"), MLFold(shot)), "align", 1))
    catch
        return EXTip("Couldn't change the macro's file.")
    CMEditLoad(st), CMERender(), EXTip("The start picture is now what the game shows.")
}

; ------------------------------ lining up: the picture and the box --------------
CMAlignDraw() {
    global CMAZones := Map()
    c := KCClient()
    if CMAl.bmp && CMAl.view != "OFF" && RLTPreviewFile = "" {
        iw := 0, ih := 0
        DllCall("gdiplus\GdipGetImageWidth", "ptr", CMAl.bmp, "uint*", &iw), DllCall("gdiplus\GdipGetImageHeight", "ptr", CMAl.bmp, "uint*", &ih)
        ghost := CMAl.view = "GHOST", CMGhost.alpha := ghost ? 120 : 255
        s := ghost ? Min(c.w / Max(1, iw), c.h / Max(1, ih)) : c.w * 0.3 / Max(1, iw)
        RLTOverlayDraw(CMGhost, CMAl.bmp, ghost ? c.x + (c.w - iw * s) / 2 : c.x + c.w - iw * s - 12, ghost ? c.y + (c.h - ih * s) / 2 : c.y + c.h * 0.3, s)
    } else if CMGhost.shown
        RLTOverlayHide(CMGhost)
    tmp := RLTCanvas(4, 4, &mg)
    lines := RLTWrap(mg, [CMAl.note != "" ? CMAl.note : "Stand and look exactly like the picture, then start."], CMAW - 46, 13)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", mg), DllCall("gdiplus\GdipDisposeImage", "ptr", tmp)
    other := CMAl.size != "" && CMAl.size != c.w "x" c.h
    h := 90 + lines.Length * 18 + (other ? 34 : 0)
    bmp := RLTCanvas(CMAW, h, &g)
    RLFrame(g, 0, 0, CMAW, h, false)
    RLTextFit(g, "LINE UP: " StrUpper(EXName(CMAl.path)), 20, 10, CMAW - 40, 24, 15, RL.gold, 0, 10)
    y := 38
    for line in lines
        RLText(g, line, 20, y, CMAW - 40, 18, 13, 0xFFF1E6CF, 0), y += 18
    if other {
        for line in ["Recorded with the game at " CMAl.size ", it's " c.w "x" c.h " now:", "clicks on the screen can be off."]
            RLText(g, line, 20, y + 2, CMAW - 40, 16, 11, 0xFFE8846A, 0), y += 16
        y += 2
    }
    key := RLTHotkeyName("MacroRecord")
    for b in [["go", "START" (key = "" ? "" : " (" StrUpper(key) ")"), 20, 126, "selected"], ["view", "PICTURE: " CMAl.view, 152, 124, "normal"], ["no", "CANCEL", 282, 78, "normal"]] {
        CMAZones[b[1]] := [b[3], y + 8, b[4], 30]
        RLBox(g, b[3], y + 8, b[4], 30, b[5]), RLTextFit(g, b[2], b[3], y + 8, b[4], 30, 12, RL.ink)
    }
    RLTShow(bmp, g, CMAPic)
    if RLTPreviewFile != ""
        return
    CMAWin.Show("NA x" (c.x + (c.w - CMAW) // 2) " y" (c.y + 90) " w" CMAW " h" h)
    DllCall("SetWindowRgn", "ptr", CMAWin.Hwnd, "ptr", RLRgn(0, 0, CMAW, h), "int", 1)
    RLTFront(CMAWin)
}
CMAZone(z) {
    if z = "go"
        return CMAlignGo()
    if z = "no"
        return CMAlignEnd()
    CMAl.view := CMAl.view = "GHOST" ? "CORNER" : CMAl.view = "CORNER" ? "OFF" : "GHOST"
    CMAlignDraw()
}

; ------------------------------ the RECORDING sign at the top of the game --------
CMSignDraw() {
    if RLTPreviewFile = "" && (!CMRec.on || !CMRec.hwnd || CMRec.saving)
        return
    key := RLTHotkeyName("MacroRecord"), mk := RLTHotkeyName("MacroMark")
    l1 := "RECORDING  " MLTime(A_TickCount - CMRec.at) (key = "" ? "" : "     " StrUpper(key) " stops")
    l2 := mk = "" ? "" : StrUpper(mk) ": wait here for what's under the mouse" (CMRec.marks ? "  (" CMRec.marks ")" : "")
    h := l2 = "" ? 30 : 48, bmp := RLTCanvas(330, h, &g, 0)
    RLChamfer(g, 0, 0, 330, h, 3, RL.dark), RLChamfer(g, 1, 1, 328, h - 2, 2, RL.copper), RLChamfer(g, 3, 3, 324, h - 6, 1, 0xF02A1F14)
    RLPixelArt(g, [".RRR.", "RRRRR", "RRRRR", "RRRRR", ".RRR."], 14, 10, 2, Map("R", 0xFFE04030))
    RLText(g, l1, 32, 3, 290, 24, 14, RL.gold, 0)
    if l2 != ""
        RLText(g, l2, 14, 25, 308, 18, 11, 0xFFC9B79C, 0)
    if RLTPreviewFile != ""
        return RLTShow(bmp, g, CMTabPic)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    c := KCClient()
    RLTOverlayDraw(CMSign, bmp, c.x + (c.w - 330) // 2, c.y + 44)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}
