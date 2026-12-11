; ============================================================================
;  Kill Counter  -  a feature of RLTools (RLTools.ahk includes this file). User's design, 2026-12-01.
;  OPEN on its FEATURES row opens the panel:
;    TOTAL KILLS (-1 / +1 / RESET). A hotkey adds a kill (Settings > Hotkeys, default F6; works in Roblox only,
;    not while typing).
;    SESSION: START SESSION adds a session count that every kill also adds to, until END SESSION. A session
;    never ends by itself, not even when RLTools is closed.
;    LIVES (can be turned off): kills THIS LIFE and the BEST IN ONE LIFE; I DIED (a button, and a hotkey you can
;    set) checks whether this life beat the best, saves it if so, and starts a new life at 0.
;    SHOW ON SCREEN: a kill box over the game; drag it anywhere (user, 2026-12-01: rows like the ingredient rows),
;    optionally with this life's kills. RESET SPOT puts it back.
;  Per global profile (the counts are in settings.ini [KillCounter], which every global profile saves and loads).
;  2026-12-04 (user): a SESSION TIMER (time since START SESSION, [KillCounter] SessionStart = A_Now; it keeps
;  running over restarts like the session), and a second LOOK for the kill box: ICONS (pixel art: TOTAL = a skull
;  with a sword through it and a T on its forehead, SESSION = an hourglass, LIFE = a heart with horns).
; ============================================================================

global KCEnabled := IniRead(RLTINI, "Features", "KillCounter", 0) = 1
global KCW := 360, KCH := 512, KCZones := Map(), KCDragging := false
global KCPanel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Kill Counter")
KCPanel.BackColor := "2A1F14", KCPanel.MarginX := 0, KCPanel.MarginY := 0
global KCPic := KCPanel.AddPicture("x0 y0 w" KCW " h" KCH " +0xE")
global KCBox := RLTOverlayNew()
WinSetExStyle "+0x08000000", KCBox.hwnd              ; dragging it never takes the focus from Roblox
OnMessage(0x232, RLTP(KCBoxMoved))                         ; WM_EXITSIZEMOVE: the drag ended
global KCLast := ""
OnMessage(0x201, RLTP(KCClick))
SetTimer RLTP(KCWatch), 400
SetTimer RLTP(KCSaveToPreset), 300000                      ; the counts into the open global preset every 5 minutes,
OnExit((*) => KCSaveToPreset())                      ;   when RLTools closes, and when it's turned off (user)
KCSaveToPreset() {
    if PRLeaving                                     ; a preset is being loaded (or one was imported over the open one)
        return
    if KCEnabled || KCCache.Count
        try PRSaveSection("global", "KillCounter")
}

; the [KillCounter] values, read from settings.ini once and kept here (the kill box looks 2-3 times a second)
global KCCache := Map()
KCGet(k, def := 0) {
    if !KCCache.Has(k)
        KCCache[k] := IniRead(RLTINI, "KillCounter", k, "`n")    ; "`n" = not in the file
    return KCCache[k] = "`n" ? def : KCCache[k]
}
KCNum(k) => Integer(KCGet(k, 0))
KCSet(k, v) {
    IniWrite v, RLTINI, "KillCounter", k
    KCCache[k] := v
}
KCOn(k, def := 0) => KCGet(k, def) = 1

KCIsOn() => KCEnabled
KCEnable() {
    global KCEnabled := true, KCLast := ""
}
KCDisable() {
    KCSaveToPreset()
    global KCEnabled := false
    KCPanel.Hide()
    RLTOverlayHide(KCBox)
}
KCExtras() => [{zone: "x:KillCounter:open", label: "OPEN"}]
KCExtra(action) {
    if action = "open"
        KCOpen()
}
; the session's time so far, "0:00" style (h:mm:ss once over an hour)
KCSessionSecs() {
    st := KCGet("SessionStart", "")
    if !KCOn("SessionOn") || !(st ~= "^\d{14}$")
        return 0
    try return Max(0, DateDiff(A_Now, st, "Seconds"))
    return 0
}
KCTime(s) => s >= 3600 ? Format("{}:{:02}:{:02}", s // 3600, Mod(s, 3600) // 60, Mod(s, 60)) : Format("{}:{:02}", s // 60, Mod(s, 60))

; the icons (user, 2026-12-04; redrawn 20 x 20 the same day, "slightly bigger and better"): TOTAL = a skull with
; a sword through it and a T on its forehead, SESSION = an hourglass, LIFE = a horned demon heart
global KCIcons := Map(
    "total", ["..................H.", ".......KKKKKK....H.H", ".....KKWWWWWWKK.HBH.", "....KWWTTTTTTWWbB...", "...KWWWWWTTWWWbBK..."
        , "...KWWWWWTTWWbBWK...", "..KWWWWWWTTWbBWWSK..", "..KWWWWWWWWbBWWSSK..", "..KWWWEEWWbBEEWSSK..", "..KWWWEEEbBEEESSSK.."
        , "..KWWWEEbBWWEESSSK..", "...KWWWbBEEWWSSSK...", "...KWWbBWEEWSSSSK...", "....KbBWWWWWSSSK....", "....bBWWWWWSSSK....."
        , "...bBKWEWESESSK.....", "..bB.KWWWWSSSSK.....", "..B...KKKKKKKK......", ".B..................", "B..................."],
    "session", ["....................", "...HHHHHHHHHHHHHH...", "..DDDDDDDDDDDDDDDD..", "..PKggggggggggggKP..", "..PKgGGGGGGGGGGgKP.."
        , "..P.KgGGGGGGGGgK.P..", "..P..KgGGGGGGgK..P..", "..P..KgGGGGGGgK..P..", "..P...KggggggK...P..", "..P....KgGggK....P.."
        , "..P....KggGgK....P..", "..P...KggGgggK...P..", "..P..KgggGGgggK..P..", "..P..KggGGGGggK..P..", "..P.KggGGGGGGggK.P.."
        , "..PKggGGGGGGGGggKP..", "..PKggggggggggggKP..", "..DDDDDDDDDDDDDDDD..", "...HHHHHHHHHHHHHH...", "...................."],
    "life", [".h................h.", ".hH..............Hh.", ".hHH............HHh.", "..hHHH........HHHh..", "..hHHHH......HHHHh.."
        , "...hHKKK....KKKHh...", "...KKRRRK..KRRRKK...", "..KRLLRRRKKRRRRRRK..", ".KRLLRRRRRRRRRRRrrK.", ".KRLRRRRRRRRRRRrrrK."
        , ".KRRRRRRRRRRRRrrrrK.", ".KRRRRRRRRRRRrrrrrK.", "..KRRRRRRRRRrrrrrK..", "...KRRRRRRRrrrrrK...", "....KRRRRRrrrrrK...."
        , ".....KRRRrrrrrK.....", "......KRRrrrrK......", ".......KRrrrK.......", "........KrrK........", ".........KK........."])
global KCIconPals := Map(
    "total", Map("K", 0xFF1A130C, "W", 0xFFF1E6CF, "S", 0xFFC9B89A, "E", 0xFF2A1F14, "T", 0xFF6B1E1E, "B", 0xFFDCE2E8
        , "b", 0xFF8E98A3, "H", 0xFFD9A441),
    "session", Map("K", 0xFF1A130C, "H", 0xFF9A6A35, "D", 0xFF5E3B1C, "P", 0xFF7A5230, "g", 0xFF3A4A58, "G", 0xFFF0C25A),
    "life", Map("K", 0xFF1A130C, "R", 0xFFA548D8, "r", 0xFF6E2A99, "L", 0xFFE6B8FF, "H", 0xFF0A090C, "h", 0xFF6A6470))   ; black horns with a grey edge (user, 2026-12-06)
KCIcon(g, kind, x, y, scale := 1) => RLPixelArt(g, KCIcons[kind], x, y, scale, KCIconPals[kind])

KCBlurb() => "Kills: " KCNum("Total") (KCOn("SessionOn") ? " · session " KCNum("Session") : "")
    . (KCOn("LifeOn", 1) ? " · best life " KCNum("BestLife") : "")

KCOpen() {
    if !KCEnabled
        KCEnable(), IniWrite(1, RLTINI, "Features", "KillCounter")
    WinGetPos &mx, &my, &mw, , RLTMenu
    KCPanel.Show("x" (mx + mw + 8) " y" my " w" KCW " h" KCH)
    DllCall("SetWindowRgn", "ptr", KCPanel.Hwnd, "ptr", RLRgn(0, 0, KCW, KCH), "int", 1)
    RLTFront(KCPanel)
    KCRender()
}

KCRefresh() {
    global KCLast := ""
    if DllCall("IsWindowVisible", "ptr", KCPanel.Hwnd)
        KCRender()
    if RLTMenuOpen()
        RLTRenderMenu()
    KCWatch()
}

; ---- counting (the hotkeys call these)
KCAdd(n := 1) {
    if !KCEnabled
        return
    KCSet("Total", Max(0, KCNum("Total") + n))
    if KCOn("SessionOn")
        KCSet("Session", Max(0, KCNum("Session") + n))
    if KCOn("LifeOn", 1)
        KCSet("Life", Max(0, KCNum("Life") + n))
    if !KCOn("Show") && n > 0 {                       ; no box on screen: say it briefly
        ToolTip "Kills: " KCNum("Total"), , , 9
        SetTimer () => ToolTip(, , , 9), -1200
    }
    KCRefresh()
}

KCDied() {
    if !KCEnabled || !KCOn("LifeOn", 1)
        return
    life := KCNum("Life"), best := KCNum("BestLife")
    if life > best
        KCSet("BestLife", life)
    KCSet("Life", 0)
    ToolTip life > best ? "New best in one life: " life " kills!" : "Died with " life " kill" (life = 1 ? "" : "s")
        . " (best: " Max(best, life) ").", , , 9
    SetTimer () => ToolTip(, , , 9), -2500
    KCRefresh()
}

; ---- the panel
KCRender() {
    global KCZones := Map()
    if !DllCall("IsWindowVisible", "ptr", KCPanel.Hwnd) && RLTPreviewFile = ""
        return
    bmp := RLTCanvas(KCW, KCH, &g)
    RLFrame(g, 0, 0, KCW, KCH)
    RLText(g, "KILL COUNTER", 18, 12, 240, 26, 18, RL.gold, 0)
    KCZones["close"] := [KCW - 40, 12, 26, 26]
    RLText(g, "✕", KCW - 40, 12, 26, 26, 16, RL.gold)
    pre := ""
    try pre := PRActive("global")
    RLText(g, "Counts are per global profile: " (pre = "" ? "Default" : pre), 20, 40, KCW - 40, 18, 11, 0xFFC9B79C, 0)
    Btn(z, label, x, y, w, h, kind := "normal", size := 12) {
        KCZones[z] := [x, y, w, h]
        RLBox(g, x, y, w, h, kind)
        RLText(g, label, x, y, w, h, size, RL.ink)
    }
    Big(label, n, y) {
        RLText(g, label, 20, y, 160, 34, 13, RL.gold, 0)
        RLBox(g, 150, y, 80, 34, "input")
        RLText(g, n "", 150, y, 80, 34, 16, RL.ink)
    }
    y := 66
    Big("TOTAL KILLS", KCNum("Total"), y)
    Btn("t-", "−1", 236, y + 2, 34, 30), Btn("t+", "+1", 274, y + 2, 34, 30), Btn("treset", "RESET", 20, y + 40, 90, 26, "normal", 11)
    key := RLTHotkeyName("KillAdd")
    RLText(g, "Add a kill: " (key = "" ? "(no key set)" : StrUpper(key)) "  ·  SETTINGS > HOTKEYS", 116, y + 40, KCW - 136, 26, 11, 0xFFC9B79C, 0)
    y += 80
    RLChamfer(g, 20, y, KCW - 40, 1, 0, 0x80E6AB71), y += 10
    if KCOn("SessionOn") {
        Big("SESSION KILLS", KCNum("Session"), y)
        Btn("session", "END SESSION", 236, y + 2, 104, 30, "selected", 11)
        RLText(g, "SESSION TIME  " KCTime(KCSessionSecs()), 20, y + 38, KCW - 40, 20, 12, RL.fill, 0)
        y += 24
    } else
        Btn("session", "START SESSION", 20, y, KCW - 40, 34, "normal", 13)
    y += 46
    RLChamfer(g, 20, y, KCW - 40, 1, 0, 0x80E6AB71), y += 10
    Btn("lifeon", "TRACK KILLS PER LIFE: " (KCOn("LifeOn", 1) ? "ON" : "OFF"), 20, y, KCW - 40, 28, KCOn("LifeOn", 1) ? "selected" : "normal", 11)
    y += 36
    if KCOn("LifeOn", 1) {
        Big("THIS LIFE", KCNum("Life"), y)
        Btn("died", "I DIED", 236, y + 2, 104, 30, "normal", 12)
        y += 40
        Big("BEST IN 1 LIFE", KCNum("BestLife"), y)
        Btn("breset", "RESET", 236, y + 2, 104, 30, "normal", 11)
        y += 40
        dk := RLTHotkeyName("KillDied")
        RLText(g, "I DIED key: " (dk = "" ? "none (set one in SETTINGS > HOTKEYS)" : StrUpper(dk)), 20, y, KCW - 40, 18, 11, 0xFFC9B79C, 0)
        y += 22
    }
    RLChamfer(g, 20, y, KCW - 40, 1, 0, 0x80E6AB71), y += 10
    Btn("show", "SHOW ON SCREEN: " (KCOn("Show") ? "ON" : "OFF"), 20, y, 210, 30, KCOn("Show") ? "selected" : "normal", 11)
    Btn("spot", "RESET SPOT", 236, y, 104, 30, "normal", 11)
    y += 36
    if KCOn("LifeOn", 1)
        Btn("showlife", "SHOW THIS LIFE ON SCREEN: " (KCOn("ShowLife", 1) ? "ON" : "OFF"), 20, y, KCW - 40, 28, KCOn("ShowLife", 1) ? "selected" : "normal", 11)
        , y += 34
    icons := KCGet("Look", "text") = "icons"
    Btn("look", "BOX LOOK: " (icons ? "ICONS" : "TEXT"), 20, y, 210, 28, "normal", 11)
    if icons
        for i, k in ["total", "session", "life"]
            KCIcon(g, k, 240 + (i - 1) * 28, y + 4)
    RLTShow(bmp, g, KCPic)
}

KCClick(wParam, lParam, msg, hwnd) {
    if hwnd = KCBox.hwnd {                           ; the kill box: drag it anywhere
        global KCDragging := true
        PostMessage 0xA1, 2, , , "ahk_id " KCBox.hwnd
        return 0
    }
    if hwnd != KCPanel.Hwnd && hwnd != KCPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    for k, r in KCZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4] {
            SetTimer(KCZone.Bind(k), -1)
            return 0
        }
    PostMessage 0xA1, 2, , , KCPanel
    return 0
}

KCZone(z) {
    switch z {
        case "close": return (KCPanel.Hide(), KCSaveToPreset())
        case "t-": return KCAdd(-1)
        case "t+": return KCAdd(1)
        case "treset":
            if MsgBox("Reset the total kills to 0?", "Kill Counter", "YesNo Icon? 0x40000 Owner" KCPanel.Hwnd) = "Yes"
                KCSet("Total", 0)
        case "session":
            if KCOn("SessionOn") {
                n := KCNum("Session")
                KCSet("SessionOn", 0)
                ToolTip "Session ended: " n " kill" (n = 1 ? "" : "s") ".", , , 9
                SetTimer () => ToolTip(, , , 9), -3000
            } else
                KCSet("SessionOn", 1), KCSet("Session", 0), KCSet("SessionStart", A_Now)
        case "lifeon": KCSet("LifeOn", KCOn("LifeOn", 1) ? 0 : 1)
        case "died": return KCDied()
        case "breset":
            if MsgBox("Reset the best kills in one life to 0?", "Kill Counter", "YesNo Icon? 0x40000 Owner" KCPanel.Hwnd) = "Yes"
                KCSet("BestLife", 0)
        case "show": KCSet("Show", KCOn("Show") ? 0 : 1)
        case "showlife": KCSet("ShowLife", KCOn("ShowLife", 1) ? 0 : 1)
        case "look": KCSet("Look", KCGet("Look", "text") = "icons" ? "text" : "icons")
        case "spot":
            try IniDelete RLTINI, "KillCounter", "BoxX"
            try IniDelete RLTINI, "KillCounter", "BoxY"
            KCCache["BoxX"] := "`n", KCCache["BoxY"] := "`n"    ; = not in the file
    }
    KCRefresh()
}

; the drag ended: remember where, from the Roblox window's top-left
KCBoxMoved(wParam, lParam, msg, hwnd) {
    global KCDragging, KCLast
    if hwnd != KCBox.hwnd
        return
    WinGetPos &bx, &by, , , "ahk_id " KCBox.hwnd
    c := KCClient()
    KCSet("BoxX", bx - c.x), KCSet("BoxY", by - c.y)
    KCBox.x := bx, KCBox.y := by
    KCDragging := false, KCLast := ""
}

KCClient() {
    try {
        WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
        return {x: cx, y: cy, w: cw, h: ch}
    }
    return {x: 0, y: 0, w: A_ScreenWidth, h: A_ScreenHeight}
}

; ---- the kill box on screen (shown in game); each row has the ingredient rows' highlighted background
KCWatch() {
    global KCLast
    static panelSec := -1
    if KCDragging                                    ; being dragged: leave it alone
        return
    if KCOn("SessionOn") && DllCall("IsWindowVisible", "ptr", KCPanel.Hwnd) && (s := KCSessionSecs()) != panelSec
        panelSec := s, KCRender()                    ; the session time ticks in the panel
    if !KCEnabled || !KCOn("Show") || !RLTOverlayNow {
        if KCBox.shown
            RLTOverlayHide(KCBox)
        KCLast := ""
        return
    }
    c := KCClient()
    lines := [["KILLS", KCNum("Total"), "total", ""]]
    if KCOn("SessionOn")
        lines.Push(["SESSION", KCNum("Session"), "session", KCTime(KCSessionSecs())])
    if KCOn("LifeOn", 1) && KCOn("ShowLife", 1)
        lines.Push(["THIS LIFE", KCNum("Life"), "life", ""])
    icons := KCGet("Look", "text") = "icons"
    key := c.x "," c.y "," KCGet("BoxX", "") "," KCGet("BoxY", "") "," icons
    for l in lines
        key .= "|" l[1] l[2] l[4]
    if key = KCLast
        return
    KCLast := key
    bmp := KCDrawBox(lines, icons, &w, &h)
    bx := KCGet("BoxX", ""), by := KCGet("BoxY", "")
    x := c.x + (bx = "" ? c.w - w - 24 : Integer(bx)), y := c.y + (by = "" ? 120 : Integer(by))
    RLTOverlayDraw(KCBox, bmp, x, y, 1)
    RLTOverlayClickThrough(KCBox, false)            ; it takes the mouse: drag it
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}

; the kill box picture: lines [label, number, icon, extra text]; icons = the ICONS look
KCDrawBox(lines, icons, &w, &h) {
    if icons {                                       ; ICONS: small and dark, each picture in its own little frame
        ; the numbers start right beside the icons; as wide as the widest needs, at least 4 digits (user, 2026-12-06)
        h := 8 + lines.Length * 30, tw := 0, mb := RLTCanvas(4, 4, &mg)
        tw := RLTextWidth(mg, "0000", 16)
        for l in lines                               ; (digits measured as 0s: the box doesn't twitch as time ticks)
            tw := Max(tw, RLTextWidth(mg, RegExReplace(l[2], "\d", "0"), l[4] != "" ? 14 : 16), RLTextWidth(mg, RegExReplace(l[4], "\d", "0"), 9))
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", mg), DllCall("gdiplus\GdipDisposeImage", "ptr", mb)
        tw := Ceil(tw) + 2, w := 33 + tw + 5
        bmp := RLTCanvas(w, h, &g, 0)
        RLChamfer(g, 0, 0, w, h, 3, RL.dark)
        RLChamfer(g, 1, 1, w - 2, h - 2, 2, RL.copper)
        RLChamfer(g, 3, 3, w - 6, h - 6, 1, 0xF0231A11)
        for i, l in lines {
            y := 5 + (i - 1) * 30
            RLChamfer(g, 6, y, 26, 26, 1, RL.copper)
            RLChamfer(g, 7, y + 1, 24, 24, 1, 0xFF3A2D22)
            KCIcon(g, l[3], 9, y + 3)
            if l[4] != ""                            ; the session's time, small, over the number
                RLText(g, l[4], 33, y - 1, tw, 12, 9, 0xFFC9B79C, 0), RLText(g, l[2] "", 33, y + 9, tw, 18, 14, RL.gold, 0)
            else
                RLText(g, l[2] "", 33, y, tw, 26, 16, RL.gold, 0)
        }
    } else {
        w := 156, h := 10 + lines.Length * 32
        bmp := RLTCanvas(w, h, &g, 0)
        RLChamfer(g, 0, 0, w, h, 3, RL.dark)
        RLChamfer(g, 1, 1, w - 2, h - 2, 2, RL.copper)
        RLChamfer(g, 3, 3, w - 6, h - 6, 1, 0xF02A1F14)
        for i, l in lines {
            y := 6 + (i - 1) * 32
            RLBox(g, 6, y, w - 12, 30, "normal")    ; the menu's peach (user, 2026-12-01: a little brighter)
            RLText(g, l[1] (l[4] != "" ? " " l[4] : ""), 14, y, 96, 30, i = 1 ? 12 : 11, RL.ink, 0)
            RLText(g, l[2] "", 70, y, w - 86, 30, i = 1 ? 18 : 14, RL.ink, 2)
        }
    }
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return bmp
}
