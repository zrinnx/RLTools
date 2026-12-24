#Include %A_LineFile%\..\CompanionLogic.ahk
#Include %A_LineFile%\..\CompanionArt.ahk
#Include %A_LineFile%\..\CompanionPanel.ahk
global CPEnabled := IniRead(RLTINI, "Features", "Companion", 0) = 1
global CP := {ov: RLTOverlayNew(), lines: "", said: "", sayUntil: 0, moment: "", st: {fight: false, lastAt: 0, lastFightAt: 0}
    , fightLost: false, nextChat: 0, castle: -1, blinkAt: 0, frame: "", n: 0, mouth: false, mouthAt: 0, roblox: false, text: "", afkAt: -600000}
RLTRun("Companion", CPTick, 250, () => CPEnabled, true)
global CPLeave := {step: 0, at: 0, ih: ""}
CPLeaveWatch(on) {
    if on && !IsObject(CPLeave.ih) {
        CPLeave.ih := InputHook("V L0 I0"), CPLeave.ih.KeyOpt("{Escape}{l}{Enter}{NumpadEnter}", "N")
        CPLeave.ih.OnKeyDown := CPLeaveKeys, CPLeave.ih.Start()
    } else if !on && IsObject(CPLeave.ih)
        CPLeave.ih.Stop(), CPLeave.ih := ""
}
CPLeaveKeys(ih, vk, sc) {
    if !WinActive("ahk_group Roblox")
        return
    k := GetKeyName(Format("vk{:x}", vk)), k := k = "NumpadEnter" ? "Enter" : k = "l" ? "L" : k
    if CPLeaveKey(CPLeave, k, A_TickCount) && CP.st.fight
        CP.st.fight := false, CPSay("clog", , true)
}
CPLeaveWatch(CPEnabled)
OnMessage(0x201, RLTP(CPTap))

CPIsOn() => CPEnabled
CPOn() {
    global CPEnabled := true
    CP.nextChat := 0, CP.lines := "", CPLeaveWatch(true)
    CPWho()
}
CPOff() {
    global CPEnabled := false
    CPHide(), CPLeaveWatch(false)
}
CPView(show) => show ? 0 : CPHide()
CPHide() {
    if CP.ov.shown
        RLTOverlayHide(CP.ov)
    CP.frame := ""
}
global CPKept := Map(), CPKeptAt := 0
CPGet(k, def) {
    global CPKept, CPKeptAt
    if A_TickCount - CPKeptAt > 5000
        CPKept := Map(), CPKeptAt := A_TickCount
    return CPKept.Has(k) ? CPKept[k] : CPKept[k] := IniRead(RLTINI, "Companion", k, def)
}
CPPers() => (p := CPGet("Personality", "FRIENDLY"), CPLines().Has(p) ? p : "FRIENDLY")
CPBlurb() => !CPEnabled ? "" : CPPers() " · " CZName(CZId()) " " CZHeight(CZId()) " px · random lines " CPGet("Chatter", "RARELY") . (FileExist(MMCombatPng) ? "" : " · fights need Menu Macro's SET UP")
CPExtras() => [{zone: "x:Companion:custom", label: "CUSTOMIZE"}]
CPExtra(action) => CZOpen()
CPCol(k) => IsInteger(v := CPGet(k, "")) ? Integer(v) : ""
CPBody() => CPLookColour(CPGet("Look", "THEME"), RLCol(0xFFE6AB71), (c := CPCol("ColBody")) != "" ? c : 0xFFE6AB71)
CPGearMore() {
    m := Map()
    for k, key in Map("F", "ColFace", "E", "ColEyes", "P", "ColCheeks")
        if (c := CPCol(key)) != ""
            m[k] := c
    return m
}
CPLookKeys() => ["Use", "Look", "ColBody", "ColFace", "ColEyes", "ColCheeks"]
CPToPreset(name) {
    f := PRFile("general", name), body := "Use=" IniRead(RLTINI, "Companion", "Use", "GEAR")
    for k in CPLookKeys()
        if k != "Use" && (v := IniRead(RLTINI, "Companion", k, "")) != ""
            body .= "`n" k "=" v
    try IniDelete f, "Companion"
    IniWrite body, f, "Companion"
}
CPOffPreset(name) {
    try IniDelete PRFile("general", name), "Companion"
}
CPInPreset(name) => name != "" && FileExist(f := PRFile("general", name)) && IniRead(f, "Companion", "Use", "") != ""
CPFromPreset(f) {
    if IniRead(f, "Companion", "Use", "") = ""
        return
    for k in CPLookKeys()
        if (v := IniRead(f, "Companion", k, "")) != ""
            IniWrite v, RLTINI, "Companion", k
        else
            try IniDelete RLTINI, "Companion", k
    try {
        global CPKept := Map()
        CPRedraw(), CZShown() ? CZRender() : 0
    }
}
CPSet(k, v) {
    global CPKept
    IniWrite v, RLTINI, "Companion", k
    CPKept := Map(), CP.nextChat := 0, CP.frame := ""
    RLTMenuOpen() ? RLTRenderMenu() : 0
}

CPLines() {
    if IsObject(CP.lines)
        return CP.lines
    m := Map()
    try m := CPParse(FileRead(A_LineFile "\..\lines.txt", "UTF-8"))
    if FileExist(f := A_ScriptDir "\data\companion-lines.txt")
        try m := CPParse(FileRead(f, "UTF-8"), m, true)
    return CP.lines := m
}
CPMade() {
    if !CP.HasOwnProp("made") || !IsObject(CP.made)
        try CP.made := CPParse(FileRead(A_LineFile "\..\lines.txt", "UTF-8"))
    return CP.HasOwnProp("made") && IsObject(CP.made) ? CP.made : Map()
}
CPOwnFile() => A_ScriptDir "\data\companion-lines.txt"
CPOwn() {
    m := Map()
    if FileExist(f := CPOwnFile())
        try m := CPParse(FileRead(f, "UTF-8"))
    return m
}
CPOwnSave(own) {
    DirCreate A_ScriptDir "\data"
    f := CPOwnFile(), tmp := f "." DllCall("GetCurrentProcessId") ".tmp"
    h := FileOpen(tmp, "w", "UTF-8"), h.Write(CPOwnText(own)), h.Close()
    if !DllCall("MoveFileExW", "wstr", tmp, "wstr", f, "uint", 9)
        throw OSError()
    CP.lines := ""
}

CPSay(moment, vars := "", force := false) {
    if !CPEnabled
        return
    if moment = "life" || moment = "last" || moment = "wiped"
        CP.fightLost := true
    now := A_TickCount
    if !force && !CPMay(CP.st, moment, now)
        return
    if moment = "afk" && now - CP.afkAt < 600000
        return
    if moment = "afk"
        CP.afkAt := now
    p := CPLines().Has(CPPers()) ? CPLines()[CPPers()] : Map()
    if (s := CPPick(p.Has(moment = "click" ? "chatter" : moment) ? p[moment = "click" ? "chatter" : moment] : "", CP.said)) = ""
        return
    v := IsObject(vars) ? vars : Map()
    if !v.Has("kills")
        try v["kills"] := KCNum("Life")
    CP.said := s, CP.sayUntil := now + CPSecs(s), CP.moment := moment, CP.st.lastAt := now
    if CP.st.fight
        CP.st.lastFightAt := now
    CP.frame := ""
    CP.text := CPFill(s, v)
}
CPWho() {
    try CP.castle := IsObject(a := YACur()) && YAV(a.v, "Castle|At") != "" ? YACastle(a.v, A_NowUTC) : -1
}

CPTick() {
    now := A_TickCount, CP.n += 1
    if Mod(CP.n, 4) = 0
        CPLook(now)
    if CP.HasOwnProp("drag") && CP.drag
        return
    hw := CPEnabled ? WinActive("ahk_group Roblox") || WinExist("ahk_group Roblox") : 0
    stay := !hw && CPEnabled && CP.moment = "clog" && now < CP.sayUntil && CP.HasOwnProp("scr")
    if !hw && !stay
        return CPHide()
    talk := now < CP.sayUntil
    if !talk && now > CP.blinkAt + 4000 + Random(0, 3000)
        CP.blinkAt := now
    blink := now - CP.blinkAt < 180
    if talk && now - CP.mouthAt >= 150
        CP.mouth := !CP.mouth, CP.mouthAt := now
    open := talk && CP.mouth
    frame := (talk ? "t" open : "q") (blink ? "b" : "") "|" (talk ? CP.text : "")
    if stay
        l := CP.scr[1], t := CP.scr[2], r := CP.scr[3], b := CP.scr[4]
    else if !CPScreen(hw, &l, &t, &r, &b)
        return CPHide()
    CP.scr := [l, t, r, b]
    frame .= "|" l "," t "," r "," b "|" RL.gen
    if hw
        CPInvDim(hw)
    if frame == CP.frame && CP.ov.shown
        return
    CP.frame := frame
    CPDraw(talk ? CP.text : "", open, blink, l, t, r, b)
}
CPInvDim(hw) {
    static joined := false
    if !joined
        joined := true, RLTDimmable.Push(CP.ov)
    over := false
    if RLTOverlayDim && CP.ov.shown {
        try {
            WinGetClientPos &cx, &cy, &cw, &ch, hw
            b := IVBox(cx, cy, cw, ch), WinGetPos(&ox, &oy, &ow, &oh, CP.ov.hwnd)
            over := ox < b.x + b.w && ox + ow > b.x && oy < b.y + b.h && oy + oh > b.y
        }
    }
    to := BLGetInvHide() ? 0 : 0.2
    if over != CP.ov.dim || !CP.ov.HasOwnProp("dimTo") || CP.ov.dimTo != to
        CP.ov.dim := over, CP.ov.dimTo := to, RLTOverlayReblend(CP.ov)
}
CPScreen(hw, &l, &t, &r, &b) {
    if CPGet("Side", "LEFT") = "MOVED" && IsInteger(dx := CPGet("DeskX", "")) && IsInteger(dy := CPGet("DeskY", "")) {
        MonitorGet RLTMonitorAt(Integer(dx), Integer(dy)), &l, &t, &r, &b
        return true
    } else {
        try WinGetPos &wx, &wy, &ww, &wh, hw
        catch
            return false
        m := RLTMonitorAt(wx + ww // 2, wy + wh // 2)
    }
    MonitorGetWorkArea m, &l, &t, &r, &b
    return true
}
CPLook(now) {
    if !CPEnabled
        return
    rob := WinExist("ahk_group Roblox") != 0
    if CP.st.fight && !rob
        CP.st.fight := false, CPSay("clog")
    CP.roblox := rob
    if rob && WinActive("ahk_group Roblox") && FileExist(MMCombatPng) {
        f := MMInCombatNow()
        if f && !CP.st.fight
            CP.st.fight := true, CP.fightLost := false, CP.st.lastFightAt := 0, CPSay("fight")
        else if !f && CP.st.fight
            CP.st.fight := false, CP.fightLost ? 0 : CPSay("lived")
    }
    if Mod(CP.n, 20) = 0 {
        try {
            if IsObject(a := YACur()) && YAV(a.v, "Castle|At") != "" {
                s := YACastle(a.v, A_NowUTC)
                if CP.castle > 0 && s = 0
                    CPSay("castle")
                CP.castle := s
            } else
                CP.castle := -1
        }
    }
    every := CPChatEvery(CPGet("Chatter", "RARELY"))
    if !every || !rob
        return
    if !CP.nextChat
        CP.nextChat := now + Round(every * Random(0.7, 1.3))
    else if now >= CP.nextChat && !CP.st.fight && WinActive("ahk_group Roblox") {
        CP.nextChat := now + Round(every * Random(0.7, 1.3))
        CPSay("chatter")
    }
}

CPDraw(text, talk, blink, l, t, r, b) {
    k := PSAt((l + r) // 2, (t + b) // 2), id := CZId(), hpx := Max(4, Round(CZHeight(id) * k))
    mood := A_TickCount < CP.sayUntil ? CPMood(CP.moment) : "NORMAL", look := CPBody()
    base := CZSprite(id, "NORMAL", "STILL", hpx, look), sp := CZSprite(id, mood, blink ? "BLINK" : talk ? "TALK" : "STILL", hpx, look)
    gw := base.w, gh := base.h, cell := Max(1, gh // 32)
    side := CPGet("Side", "LEFT"), moved := side = "MOVED" && IsInteger(mx := CPGet("DeskX", "")) && IsInteger(my := CPGet("DeskY", ""))
    if moved {
        p := CPPlaced(Integer(mx), Integer(my), l, t, r, b, gw, gh, gw, gh + cell), gx0 := p.x, gy0 := p.y, right := p.right
    } else {
        right := side = "RIGHT", gx0 := right ? r - gw - 8 : l + 8, gy0 := (t + b) // 2 - gh // 2
        if !right {
            top := t + Round((b - t) * 0.51)
            try if IsObject(mb := SWBox("ManaBar")) && mb.x < l + 150 && mb.y > t
                top := mb.y
            gy0 := Max(t, Min(gy0, top - 8 - gh - cell))
        }
    }
    fs := Round(11 * k), pad := Round(6 * k), tl := Round(6 * k), lines := [], bw := 0, bh := 0, lh := 0
    if text != "" && CP.HasOwnProp("wrap") && CP.wrap.key == text "|" fs "|" RL.gen
        lines := CP.wrap.lines, bw := CP.wrap.bw, lh := CP.wrap.lh, bh := CP.wrap.bh
    else if text != "" {
        mb := RLTCanvas(1, 1, &mg, 0), RL.plain.Delete(mg), RLFont.fam || RLFontInit(A_LineFile "\..\..\..\core\fonts")
        lines := CPWrap(text, Round(165 * k), (s) => RLTextWidth(mg, s, fs))
        for ln in lines
            bw := Max(bw, Ceil(RLTextWidth(mg, ln, fs)))
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", mg), DllCall("gdiplus\GdipDisposeImage", "ptr", mb), RL.cv.Delete(mg)
        lh := Round(fs * 1.3), bw += 2 * pad + 4, bh := lines.Length * lh + 2 * pad
        CP.wrap := {key: text "|" fs "|" RL.gen, lines: lines, bw: bw, lh: lh, bh: bh}
    }
    eye := gh * 2 // 5, how := CPBubbleWay(CPGet("Bubble", "AUTO"), gy0, gh + cell, eye, bh, tl, t, b)
    if how = "UP" || how = "DOWN" {
        bx := gw // 2 - bw // 2, bx := Max(l - gx0, Min(bx, r - gx0 - bw))
        by := how = "UP" ? -tl - bh : gh + cell + tl, tail := how = "UP" ? "B" : "T"
    } else
        bl := CPBubbleLeft(CPGet("Bubble", "AUTO"), right, gx0, gw, bw, tl, l, r)
        , bx := bl ? -tl - bw : gw + tl, by := how = "SIDE UP" ? eye - bh : gh * 3 // 10, tail := bl ? "R" : "L"
    if !bw
        bx := 0, by := 0
    sx := (gw - sp.w) // 2, sy := gh - sp.h
    x0 := Min(0, bx, sx), y0 := Min(0, by, sy), w := Max(gw, bx + bw, sx + sp.w) - x0, h := Max(gh + cell, by + bh) - y0, ox := -x0, oy := -y0
    bmp := RLTCanvas(w, h, &g, 0)
    bob := talk ? 0 : cell
    CZPut(g, sp, ox + sx, oy + sy + bob)
    if bw {
        RL.plain.Delete(g)
        tx := ox + gw // 2, tx := Max(ox + bx + tl + 4, Min(tx, ox + bx + bw - tl - 4))
        CPBubble(g, ox + bx, oy + by, bw, bh, tl, tail, tx, how != "SIDE DOWN", Max(1, Round(k)))
        for i, ln in lines
            RLText(g, ln, ox + bx + pad, oy + by + pad + (i - 1) * lh, bw - 2 * pad, lh, fs, RL.ink, 0)
    }
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    RLTOverlayDraw(CP.ov, bmp, gx0 - ox, gy0 - oy, 1)
    CP.gear := {dx: ox + gw // 2, dy: oy + gh // 2}
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    if !CP.HasOwnProp("set") {
        CP.set := true
        WinSetExStyle "-0x20", CP.ov.hwnd
        WinSetExStyle "+0x08000000", CP.ov.hwnd
        try RLTExclude(CP.ov)
    }
}
CPBubble(g, x, y, w, h, tl, tail, tx, low := true, u := 1) {
    RLChamfer(g, x, y, w, h, 3 * u, RL.dark)
    RLChamfer(g, x + u, y + u, w - 2 * u, h - 2 * u, 2 * u, RL.fill)
    RLChamfer(g, x + 3 * u, y + u, w - 6 * u, u, 0, RL.gold)
    if tail = "L" || tail = "R" {
        Span(a, yy, n, c) => RLChamfer(g, tail = "R" ? 2 * x + w - a - n : a, low ? yy : 2 * y + h - 1 - yy, n, 1, 0, c)
        ty := y + h - 3 * u - tl
        loop tl {
            i := A_Index
            Span(x - i, ty + i - 1, u, RL.dark)
            Span(x - i + u, ty + i - 1, i + u, RL.fill)
        }
        loop u
            Span(x - tl, ty + tl + A_Index - 1, tl + u, RL.dark)
        return
    }
    Row(a, yy, n, c) => RLChamfer(g, a, tail = "B" ? yy : 2 * y + h - 1 - yy, n, 1, 0, c)
    loop tl {
        i := A_Index, half := tl - i + 1 + u, yy := y + h - u + i - 1
        Row(tx - half, yy, u, RL.dark), Row(tx + half - u, yy, u, RL.dark)
        Row(tx - half + u, yy, 2 * half - 2 * u, RL.fill)
    }
    loop u
        Row(tx - u, y + h - u + tl + A_Index - 1, 2 * u, RL.dark)
}
CPTap(w, l, msg, hwnd) {
    if hwnd != CP.ov.hwnd || !CPEnabled
        return
    WinGetPos &x0, &y0, , , CP.ov.hwnd
    CP.drag := true
    try SendMessage 0xA1, 2, 0, , CP.ov.hwnd
    CP.drag := false
    WinGetPos &x1, &y1, , , CP.ov.hwnd
    if Abs(x1 - x0) + Abs(y1 - y0) >= 4 && CP.HasOwnProp("gear") {
        IniWrite x1 + CP.gear.dx, RLTINI, "Companion", "DeskX"
        IniWrite y1 + CP.gear.dy, RLTINI, "Companion", "DeskY"
        CPSet("Side", "MOVED")
        return 0
    }
    CPSay("click")
    CPTick()
    return 0
}
CPGame(wasL, wasD, lives, day, race) {
    if !CPEnabled
        return
    kind := DLDeathKind(wasL, wasD, lives, day, race)
    if kind = "wiped"
        return CPSay("wiped")
    if kind = "life"
        return CPSay(lives = 1 ? "last" : "life")
    if IsInteger(wasL) && IsInteger(lives) && lives > Integer(wasL)
        return CPSay("pd")
    if IsInteger(wasD) && IsInteger(day) && day > Integer(wasD) && day <= Integer(wasD) + 3
        return CPSay("day", Map("day", day))
}
