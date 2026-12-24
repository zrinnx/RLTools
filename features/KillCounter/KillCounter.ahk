
global KCEnabled := IniRead(RLTINI, "Features", "KillCounter", 0) = 1
global KCW := 360, KCH := 664, KCZones := Map(), KCDragging := false
global KCPanel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Kill Counter")
KCPanel.BackColor := "2A1F14", KCPanel.MarginX := 0, KCPanel.MarginY := 0
global KCPic := KCPanel.AddPicture("x0 y0 w" KCW " h" KCH " +0xE")
global KCBox := RLTOverlayNew()
WinSetExStyle "+0x08000000", KCBox.hwnd
OnMessage(0x232, RLTP(KCBoxMoved))
global KCLast := "", KCBoxBtns := []
OnMessage(0x201, RLTP(PSMsg(KCClick)))
RLTRun("KillCounter", KCWatch, 400, () => KCEnabled || DllCall("IsWindowVisible", "ptr", KCPanel.Hwnd), true)
RLTRun("KillCounter saving", KCSaveToPreset, 300000, () => KCEnabled)
OnExit((*) => KCSaveToPreset())
KCSaveToPreset() {
    if PRLeaving
        return
    if KCEnabled || KCCache.Count
        try PRSaveSection("global", "KillCounter")
}

global KCCache := Map(), KCOfAccount := Map("Total", "Kills|Total", "Life", "Kills|Life", "BestLife", "Kills|Best")
KCGet(k, def := 0) {
    if KCOfAccount.Has(k) && IsObject(a := YACur())
        return YAV(a.v, KCOfAccount[k]) = "" ? def : YAV(a.v, KCOfAccount[k])
    if !KCCache.Has(k)
        KCCache[k] := IniRead(RLTINI, "KillCounter", k, "`n")
    return KCCache[k] = "`n" ? def : KCCache[k]
}
KCNum(k) => Integer(KCGet(k, 0))
KCSet(k, v) {
    if KCOfAccount.Has(k) && IsObject(a := YACur())
        return YAChange(a.id, (x) => x[KCOfAccount[k]] := v)
    IniWrite v, RLTINI, "KillCounter", k
    KCCache[k] := v
}
KCOn(k, def := 0) => KCGet(k, def) = 1
global KCAllN := ""
KCAll() {
    global KCAllN
    if KCAllN = "" {
        KCAllN := IniRead(RLTINI, "KillsAll", "Total", "")
        if !IsInteger(KCAllN) {
            sum := KCNum("Total"), cur := PRActive("global")
            loop files PRDir "\global\*.ini"
                if SubStr(A_LoopFileName, 1, -4) != cur && IsInteger(n := IniRead(A_LoopFileFullPath, "KillCounter", "Total", 0))
                    sum += n
            KCAllN := sum, IniWrite(sum, RLTINI, "KillsAll", "Total")
        }
    }
    return Integer(KCAllN)
}
KCSetAll(n) {
    global KCAllN := Max(0, n)
    IniWrite KCAllN, RLTINI, "KillsAll", "Total"
}
KCFresh() {
    global KCCache := Map(), KCAllN := ""
    KCRefresh()
}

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
KCSessionSecs() {
    st := KCGet("SessionStart", "")
    if !KCOn("SessionOn") || !(st ~= "^\d{14}$")
        return 0
    try return Max(0, DateDiff(A_Now, st, "Seconds"))
    return 0
}
KCTime(s) => s >= 3600 ? Format("{}:{:02}:{:02}", s // 3600, Mod(s, 3600) // 60, Mod(s, 60)) : Format("{}:{:02}", s // 60, Mod(s, 60))

global KCIcons := Map(
    "temp", ["....................", "....................", "..KKK.KKK.KKK.KKK...", "..KWK.KWK.KWK.KWK.R.", "..KWK.KWK.KWK.KWKRR.", "..KWK.KWK.KWK.KWRRR."
        , "..KWK.KWK.KWK.KRRR..", "..KWK.KWK.KWK.RRRK..", "..KWK.KWK.KWKRRRWK..", "..KWK.KWK.KWRRRKWK..", "..KWK.KWK.KRRRWKWK..", "..KWK.KWK.RRRKWKWK.."
        , "..KWK.KWKRRRWK.KWK..", "..KWK.KWRRRKWK.KWK..", "..KWK.KRRR.KWK.KWK..", "..KWK.RRRK.KWK.KWK..", "..KWKRRRWK.KWK.KWK..", "..KKKRRKKK.KKK.KKK..", "....................", "...................."],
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
    "temp", Map("K", 0xFF1A130C, "W", 0xFFF1E6CF, "R", 0xFFC0392B),
    "life", Map("K", 0xFF1A130C, "R", 0xFFA548D8, "r", 0xFF6E2A99, "L", 0xFFE6B8FF, "H", 0xFF0A090C, "h", 0xFF6A6470))
KCIcon(g, kind, x, y, scale := 1) => RLPixelArt(g, KCIcons[kind], x, y, scale, KCIconPals[kind])

KCBlurb() => "Kills: " KCNum("Total") " · all accounts " KCAll() (KCOn("TempOn") ? " · temporary " KCNum("Temp") : "") (KCOn("SessionOn") ? " · session " KCNum("Session") : "")
    . (KCOn("LifeOn", 1) ? " · best life " KCNum("BestLife") : "") . KCKDLine()
KCKDLine() => (t := YAKDTotal(YAAll())).kills || t.deaths ? " · K/D " YAKD(t.kills, t.deaths) (t.deaths ? "" : " (no ULTRA, UBER or MAIN deaths yet)") : ""

KCOpen() {
    if !KCEnabled
        KCEnable(), IniWrite(1, RLTINI, "Features", "KillCounter")
    WinGetPos &mx, &my, &mw, , RLTMenu
    KCPanel.Show("x" (mx + mw + 8) " y" my " w" KCW " h" KCH)
    PSRgn(KCPanel.Hwnd, RLRgn(0, 0, KCW, KCH))
    RLTFront(KCPanel)
    KCRender()
}

KCRefreshSoon() => SetTimer(KCRefresh, -10)
KCRefresh() {
    global KCLast := ""
    if DllCall("IsWindowVisible", "ptr", KCPanel.Hwnd)
        KCRender()
    if RLTMenuOpen()
        RLTRenderMenu()
    KCWatch()
}

KCTypeTotal(n) {
    all := KCAll(), was := KCNum("Total"), n := Max(0, n)
    KCSet("Total", n), KCSetAll(all + n - was)
}
KCAdd(n := 1) {
    if !KCEnabled
        return
    lifeWas := KCNum("Life"), best := KCNum("BestLife")
    all := KCAll(), was := KCNum("Total"), life := KCOn("LifeOn", 1)
    if IsObject(a := YACur()) {
        if !YAChange(a.id, (v) => (v["Kills|Total"] := Max(0, YAN(v, "Kills|Total") + n), life ? v["Kills|Life"] := Max(0, YAN(v, "Kills|Life") + n) : 0))
            return
    } else {
        KCSet("Total", Max(0, was + n))
        if life
            KCSet("Life", Max(0, KCNum("Life") + n))
    }
    KCSetAll(all + KCNum("Total") - was)
    if KCOn("SessionOn")
        KCSet("Session", Max(0, KCNum("Session") + n))
    if n > 0 && KCOn("LifeOn", 1) && best > 0 && lifeWas <= best && KCNum("Life") > best
        CPSay("best")
    else if n > 0
        CPSay("kill")
    if !KCOn("Show") && n > 0 {
        ToolTip "Kills: " KCNum("Total"), , , 9
        SetTimer () => ToolTip(, , , 9), -1200
    }
    KCRefresh()
}

KCKey() {
    if KCEnabled && KCOn("TempOn") && KCTempKey()
        return KCTemp(1)
    KCAdd(1)
}
KCTempKey() => KCGet("TempMode", "key") = "key"
KCTemp(n) {
    if !KCEnabled || !KCOn("TempOn")
        return
    KCSet("Temp", Max(0, KCNum("Temp") + n)), what := "Temporary: "
    if (tag := KCGet("TempFor", "")) != "" {
        r := ECGripCount(tag, KCNum("Temp")), what := "Grips: "
        if !IsObject(r)
            KCSet("TempFor", "")
        else {
            KCSet("Temp", r.n)
            if r.n >= r.max {
                KCLinkEnd()
                ToolTip "That's all " r.max " grips (" r.title "). The kill key counts kills again.", , , 9
                SetTimer () => ToolTip(, , , 9), -4000
                return
            }
        }
    }
    if !KCBox.shown {
        ToolTip what KCNum("Temp"), , , 9
        SetTimer () => ToolTip(, , , 9), -1200
    }
    KCRefresh()
}

KCLink(tag, n) {
    if !KCEnabled
        KCEnable(), IniWrite(1, RLTINI, "Features", "KillCounter")
    KCSet("TempOn", 1), KCSet("Temp", n), KCSet("TempFor", tag)
    key := RLTHotkeyName("KillAdd")
    PRTip(KCTempKey() ? (key = "" ? "The kill key has no key yet: SETTINGS > HOTKEYS." : "Press " StrUpper(key) " after every grip. It stops by itself when you have them all.") : "Press the ✓ on the kill box after every grip.")
    KCRefresh()
}
KCLinkSet(tag, n) {
    if KCOn("TempOn") && KCGet("TempFor", "") = tag
        KCSet("Temp", n), KCRefresh()
}
KCLinkEnd() {
    KCSet("TempOn", 0), KCSet("TempFor", "")
    KCRefresh()
}

KCDied() {
    if KCEnabled && IsObject(a := YACur())
        return YADied(a.id)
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

KCRender() {
    global KCZones := Map()
    if !DllCall("IsWindowVisible", "ptr", KCPanel.Hwnd) && RLTPreviewFile = ""
        return
    bmp := RLTCanvas(KCW, KCH, &g, , KCPic)
    RLFrame(g, 0, 0, KCW, KCH)
    RLText(g, "KILL COUNTER", 18, 12, 240, 26, 18, RL.gold, 0)
    KCZones["close"] := [KCW - 40, 12, 26, 26]
    RLText(g, "✕", KCW - 40, 12, 26, 26, 16, RL.gold)
    pre := ""
    try pre := PRActive("global")
    RLTextFit(g, IsObject(a := YACur()) ? "Counting for the account " YAName(a.v) : "No account picked. Counting for the profile " (pre = "" ? "Default" : pre), 20, 40, KCW - 40, 18, 11, 0xFFC9B79C, 0)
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
    Big("TOTAL KILLS", KCNum("Total"), y), KCZones["totn"] := [150, y, 80, 34]
    Btn("t-", "−1", 236, y + 2, 34, 30), Btn("t+", "+1", 274, y + 2, 34, 30), Btn("treset", "RESET", 20, y + 40, 90, 26, "normal", 11)
    key := RLTHotkeyName("KillAdd")
    RLText(g, "Add a kill: " (key = "" ? "(no key set)" : StrUpper(key)) "  ·  SETTINGS > HOTKEYS", 116, y + 40, KCW - 136, 26, 11, 0xFFC9B79C, 0)
    y += 76
    Big("ALL ACCOUNTS", KCAll(), y)
    Btn("showall", "ON SCREEN: " (KCOn("ShowAll") ? "ON" : "OFF"), 236, y + 2, 104, 30, KCOn("ShowAll") ? "selected" : "normal", 10), y += 36
    RLText(g, "Every kill on any account. It counts along by itself.", 20, y, KCW - 40, 18, 10, 0xFFC9B79C, 0), y += 22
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
    if KCOn("TempOn") {
        Big(KCGet("TempFor", "") = "" ? "TEMPORARY" : "GRIPS (CHECKLIST)", KCNum("Temp"), y)
        Btn("temp-", "−1", 236, y + 2, 34, 30), Btn("temp+", "+1", 274, y + 2, 34, 30)
        y += 40
        tk := KCTempKey()
        Btn("tempkey", "THE KILL KEY", 20, y, 104, 26, tk ? "selected" : "normal", 10), Btn("tempbtn", "BUTTON IN GAME", 128, y, 104, 26, tk ? "normal" : "selected", 10)
        Btn("tempend", "END", 236, y, 104, 26, "normal", 11), y += 28
        RLText(g, tk ? "The kill key only adds here now, not to your kills." : "Press the ✓ on the kill box. The kill key still counts kills.", 20, y, KCW - 40, 18, 10, 0xFFC9B79C, 0), y += 26
    } else {
        Btn("tempstart", "START A TEMPORARY COUNT", 20, y, KCW - 40, 28, "normal", 11), y += 30
        RLText(g, "Counts only itself: not the total, the session or this life.", 20, y, KCW - 40, 18, 10, 0xFFC9B79C, 0), y += 24
    }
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
    if hwnd = KCBox.hwnd {
        bx := lParam << 48 >> 48, by := lParam << 32 >> 48
        for r in KCBoxBtns
            if bx >= r[1] && bx < r[1] + r[3] && by >= r[2] && by < r[2] + r[4] {
                SetTimer(KCTemp.Bind(r[5]), -1)
                return 0
            }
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
        case "totn":
            return RLTAsk("Total kills on this account", KCNum("Total"), (t) => IsInteger(t := Trim(StrReplace(t, ","))) ? (KCTypeTotal(Integer(t)), KCRefresh()) : 0)
        case "showall": KCSet("ShowAll", KCOn("ShowAll") ? 0 : 1)
        case "tempstart": KCSet("TempOn", 1), KCSet("Temp", 0), KCSet("TempFor", "")
        case "tempend":
            n := KCNum("Temp"), KCSet("TempOn", 0), KCSet("TempFor", "")
            ToolTip "Temporary count ended: " n ".", , , 9
            SetTimer () => ToolTip(, , , 9), -3000
        case "temp-": return KCTemp(-1)
        case "temp+": return KCTemp(1)
        case "tempkey": KCSet("TempMode", "key")
        case "tempbtn": KCSet("TempMode", "button")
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
            KCCache["BoxX"] := "`n", KCCache["BoxY"] := "`n"
    }
    KCRefresh()
}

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

KCWatch() {
    global KCLast
    static panelSec := -1
    if KCDragging
        return
    if KCOn("SessionOn") && DllCall("IsWindowVisible", "ptr", KCPanel.Hwnd) && (s := KCSessionSecs()) != panelSec
        panelSec := s, KCRender()
    tempBtn := KCOn("TempOn") && !KCTempKey()
    if !KCEnabled || !(KCOn("Show") || tempBtn) || !RLTOverlayNow {
        if KCBox.shown
            RLTOverlayHide(KCBox)
        KCLast := ""
        return
    }
    c := KCClient()
    lines := [["KILLS", KCNum("Total"), "total", ""]]
    if KCOn("ShowAll")
        lines.Push(["ALL KILLS", KCAll(), "total", ""])
    if KCOn("SessionOn")
        lines.Push(["SESSION", KCNum("Session"), "session", KCTime(KCSessionSecs())])
    if KCOn("LifeOn", 1) && KCOn("ShowLife", 1)
        lines.Push(["THIS LIFE", KCNum("Life"), "life", ""])
    if !KCOn("Show")
        lines := []
    if KCOn("TempOn")
        lines.Push([KCGet("TempFor", "") = "" ? "TEMP" : "GRIPS", KCNum("Temp"), "temp", "", tempBtn])
    icons := KCGet("Look", "text") = "icons"
    key := c.x "," c.y "," KCGet("BoxX", "") "," KCGet("BoxY", "") "," icons
    for l in lines
        key .= "|" l[1] l[2] l[4] (l.Length > 4 ? l[5] : "")
    if key = KCLast
        return
    KCLast := key
    bmp := KCDrawBox(lines, icons, &w, &h)
    bx := KCGet("BoxX", ""), by := KCGet("BoxY", "")
    x := c.x + (bx = "" ? c.w - w - 24 : Integer(bx)), y := c.y + (by = "" ? 120 : Integer(by))
    RLTOverlayDraw(KCBox, bmp, x, y, 1)
    RLTOverlayClickThrough(KCBox, false)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}

KCDrawBox(lines, icons, &w, &h) {
    global KCBoxBtns := []
    extra := lines[lines.Length].Length > 4 && lines[lines.Length][5] ? 56 : 0
    Btns(g, bx, by) {
        for i, t in [["−", -1], ["✓", 1]]
            RLBox(g, bx + (i - 1) * 28, by, 26, 26, i = 2 ? "selected" : "normal"), RLText(g, t[1], bx + (i - 1) * 28, by, 26, 26, 14, RL.ink)
            , KCBoxBtns.Push([bx + (i - 1) * 28, by, 26, 26, t[2]])
    }
    if icons {
        h := 8 + lines.Length * 30, tw := 0, mb := RLTCanvas(4, 4, &mg)
        tw := RLTextWidth(mg, "0000", 16)
        for l in lines
            tw := Max(tw, RLTextWidth(mg, RegExReplace(l[2], "\d", "0"), l[4] != "" ? 14 : 16), RLTextWidth(mg, RegExReplace(l[4], "\d", "0"), 9))
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", mg), DllCall("gdiplus\GdipDisposeImage", "ptr", mb)
        tw := Ceil(tw) + 2, w := 33 + tw + 5 + extra
        bmp := RLTCanvas(w, h, &g, 0)
        RLChamfer(g, 0, 0, w, h, 3, RL.dark)
        RLChamfer(g, 1, 1, w - 2, h - 2, 2, RL.copper)
        RLChamfer(g, 3, 3, w - 6, h - 6, 1, 0xF0231A11)
        for i, l in lines {
            y := 5 + (i - 1) * 30
            RLChamfer(g, 6, y, 26, 26, 1, RL.copper)
            RLChamfer(g, 7, y + 1, 24, 24, 1, 0xFF3A2D22)
            KCIcon(g, l[3], 9, y + 3)
            if l[4] != ""
                RLText(g, l[4], 33, y - 1, tw, 12, 9, 0xFFC9B79C, 0), RLText(g, l[2] "", 33, y + 9, tw, 18, 14, RL.gold, 0)
            else
                RLText(g, l[2] "", 33, y, tw, 26, 16, RL.gold, 0)
            if i = lines.Length && extra
                Btns(g, 33 + tw + 2, y)
        }
    } else {
        w := 156 + extra, h := 10 + lines.Length * 32, rw := 144
        bmp := RLTCanvas(w, h, &g, 0)
        RLChamfer(g, 0, 0, w, h, 3, RL.dark)
        RLChamfer(g, 1, 1, w - 2, h - 2, 2, RL.copper)
        RLChamfer(g, 3, 3, w - 6, h - 6, 1, 0xF02A1F14)
        for i, l in lines {
            y := 6 + (i - 1) * 32
            RLBox(g, 6, y, rw, 30, "normal")
            RLText(g, l[1] (l[4] != "" ? " " l[4] : ""), 14, y, 96, 30, i = 1 ? 12 : 11, RL.ink, 0)
            RLText(g, l[2] "", 70, y, 70, 30, i = 1 ? 18 : 14, RL.ink, 2)
            if i = lines.Length && extra
                Btns(g, 153, y + 2)
        }
    }
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return bmp
}
