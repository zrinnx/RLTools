#Include %A_LineFile%\..\GateMatch.ahk

global GADir := RegExReplace(A_LineFile, "\\[^\\]+$")
global GABase := GALoad(GADir "\gates.ini"), GAKheiBase := GALoad(GADir "\gates-khei.ini")
GABaseNow() {
    try if IsObject(a := YACur()) && YAKhei(a.v)
        return GAKheiBase
    return GABase
}
GAQuickOwner() {
    try if IsObject(a := YACur()) && YAV(a.v, "Gate|Own") = "1"
        return a
    return ""
}
GAQuickPut(n, dest) {
    if !IsObject(a := GAQuickOwner())
        return IniWrite(dest, RLTINI, "GateAutofill", "Quick" n)
    f := StrSplit(YAV(a.v, "Gate|Quick"), "|"), s := ""
    loop 5
        s .= (A_Index = 1 ? "" : "|") (A_Index = n ? StrReplace(dest, "|") : A_Index <= f.Length ? f[A_Index] : "")
    YAChange(a.id, (v) => v["Gate|Quick"] := s)
}
GAQuickFor(*) {
    if !IsObject(a := YACur())
        return PRTip("No account: add yours on the ACCOUNTS page.")
    own := IsObject(GAQuickOwner()), s := ""
    for d in GAQuickSlots()
        s .= (A_Index = 1 ? "" : "|") d
    YAChange(a.id, (v) => (v["Gate|Own"] := own ? "0" : "1", own || YAV(v, "Gate|Quick") != "" ? 0 : v["Gate|Quick"] := s))
}
GAAccountLook() {
    static was := "?"
    now := ""
    try if IsObject(a := YACur())
        now := a.id "|" YAKhei(a.v) "|" YAV(a.v, "Gate|Own") "|" YAV(a.v, "Gate|Quick")
    if now != was
        was := now, GAQuickChanged()
}
GAQuickOn() => IniRead(RLTINI, "GateAutofill", "QuickOn", 0) = 1
GAQuickNow() {
    static was := false, at := 0
    if !at || A_TickCount - at > 1000
        was := GAQuickOn(), at := A_TickCount
    return was
}
GAQuickN() => Max(3, Min(5, Integer(IniRead(RLTINI, "GateAutofill", "QuickN", 3))))
GAQuickSlots() {
    s := [], a := GAQuickOwner(), f := IsObject(a) ? StrSplit(YAV(a.v, "Gate|Quick"), "|") : []
    loop GAQuickN()
        s.Push(IsObject(a) ? (A_Index <= f.Length ? f[A_Index] : "") : IniRead(RLTINI, "GateAutofill", "Quick" A_Index, ""))
    return s
}
GADictNow() => GAQuickOn() ? GAWithQuick(GABaseNow(), GAQuickSlots()) : GABaseNow()
global GADict := GADictNow()
global GATitlePng := GADir "\gate-title.png"
global GAEnabled := IniRead(RLTINI, "Features", "GateAutofill", 0) = 1
global GAAutoEnter := IniRead(RLTINI, "GateAutofill", "AutoEnter", 0) = 1
global GATypeIt := IniRead(RLTINI, "GateAutofill", "TypeIt", 0) = 1
global GAAfter := Trim(IniRead(RLTINI, "GateAutofill", "AfterText", ""))
global GAHook := ""
global GASlash := IniRead(RLTINI, "GateAutofill", "AutoSlash", 0) = 1
global GATitle := "", GANextLook := 0
global GAAt := "", GASize := ""
global GASpeed := Max(0, Min(2, Integer(IniRead(RLTINI, "GateAutofill", "SlashSpeed", 0))))
GAGetSpeed() => GASpeed
GASetSpeed(n) {
    global GASpeed := Mod(n, 3)
    IniWrite GASpeed, RLTINI, "GateAutofill", "SlashSpeed"
    GASlashSync()
}
global GASlashRunFile := GADir "\GateSlashRun.ahk", GSRun := {hwnd: 0, sent: "", at: 0}
if !(A_Args.Length && A_Args[1] = "--preview") {
    OnMessage(0x8041, RLTP(GASlashHello)), OnMessage(0x8045, RLTP(GASlashPressed)), OnMessage(0x8046, RLTP(GAQuickClick))
    RLTTypingFns.Push((on) => GASlashSync()), RLTSuspendFns.Push((on) => GASlashSync())
    RLTRun("Gate slash", GASlashSync, 100, GASlashNeed, true)
    RLTRun("Gate account", GAAccountLook, 1000, () => GAEnabled)
}
RLTSlashFns.Push(GAOnSlash)
RLTSuspendFns.Push((on) => on ? GAStopHooks() : 0)

GAIsOn() => GAEnabled
GAOn() {
    global GAEnabled := true
    GAHookOn(), GASlashSync()
}
GAOff() {
    global GAEnabled := false
    GAStopHooks()
    if IsObject(GAHook)
        GAHook.Stop()
    GASlashSync()
}

GAGetTypeIt() => GATypeIt
GASetTypeIt(on) {
    global GATypeIt := on
    IniWrite on ? 1 : 0, RLTINI, "GateAutofill", "TypeIt"
}

GAGetAutoEnter() => GAAutoEnter
GASetAutoEnter(on) {
    global GAAutoEnter := on
    IniWrite on ? 1 : 0, RLTINI, "GateAutofill", "AutoEnter"
}

GAGetSlash() => GASlash
GASetSlash(on) {
    global GASlash := on
    IniWrite on ? 1 : 0, RLTINI, "GateAutofill", "AutoSlash"
    GASlashSync()
    if on && !FileExist(GATitlePng) {
        ToolTip "First teach it the Gate box: COMBAT > Gate Autofill > SET UP."
        SetTimer () => ToolTip(), -4000
    }
}
GASlashNeed() => GAEnabled && (GASlash || GAQuickNow())
GASlashSync() {
    if GSRun.hwnd && !DllCall("IsWindow", "ptr", GSRun.hwnd)
        GSRun.hwnd := 0
    if !GASlashNeed() {
        if GSRun.hwnd
            DllCall("PostMessage", "ptr", GSRun.hwnd, "uint", 0x8043, "ptr", 0, "ptr", 0), GSRun.hwnd := 0
        return
    }
    if !GSRun.hwnd {
        if A_TickCount - GSRun.at > 5000 || !GSRun.at {
            GSRun.at := A_TickCount
            try Run '"' RLTAhk("Gate Slash") '" "' GASlashRunFile '" ' A_ScriptHwnd ' "' RLTINI '"'
        }
        return
    }
    st := (SABusy() || RLTSuspended || RLTPickPrompt != "" ? 1 : 0) | (RLTTyping ? 2 : 0) | (GASlash ? 4 : 0)
        | (GAEnabled && GAQuickNow() && RLTOverlayNow ? 8 : 0)
    if st "|" GASpeed != GSRun.sent
        GSRun.sent := st "|" GASpeed, DllCall("PostMessage", "ptr", GSRun.hwnd, "uint", 0x8042, "ptr", st, "ptr", GASpeed)
}
GASlashHello(wParam, *) {
    GSRun.hwnd := wParam, GSRun.sent := ""
    GASlashSync()
    return 0
}
GASlashPressed(*) {
    SetTimer(() => (RLTSlash(), GSRun.sent := "", GASlashSync()), -1)
    global GAGate := true
    return 0
}
GASlashReload() => GSRun.hwnd && DllCall("PostMessage", "ptr", GSRun.hwnd, "uint", 0x8044, "ptr", 0, "ptr", 0)
GABoxSeen(now := false, quick := false) {
    global GATitle, GAAt, GANextLook
    if !IsObject(GATitle) {
        if !FileExist(GATitlePng) || !(b := RLTLoadImage(GATitlePng))
            return false
        GATitle := GATitleCells(RLTBitmapPixels(b))
        DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    }
    try WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
    catch
        return false
    t := GATitle, mx := wx + ww // 2, my := wy + wh // 2
    global GASize
    if GASize != ww "x" wh
        GASize := ww "x" wh, GAAt := GASpotGet(IniRead(RLTINI, "GateAutofill", "TitleSpots", ""), GASize)
    if IsObject(GAAt) {
        gw := t.w + 4, gh := t.h + 4
        if IsObject(at := GATitleFind(t, {w: gw, h: gh, buf: RLTGrab(mx + GAAt[1] - 2, my + GAAt[2] - 2, gw, gh).buf})) {
            if at[1] != 2 || at[2] != 2
                GAAt := [GAAt[1] + at[1] - 2, GAAt[2] + at[2] - 2]
            return true
        }
    }
    gu := GASpotGuess(t.w, wh)
    if !(IsObject(GAAt) && Abs(GAAt[1] - gu[1]) < 3 && Abs(GAAt[2] - gu[2]) < 3) && IsObject(at := GATitleNear(t, mx + gu[1], my + gu[2], 5)) {
        GAAt := [at[1] - mx, at[2] - my]
        IniWrite GASpotPut(IniRead(RLTINI, "GateAutofill", "TitleSpots", ""), GASize, GAAt), RLTINI, "GateAutofill", "TitleSpots"
        return true
    }
    if quick && IsObject(GAAt) || !now && A_TickCount < GANextLook
        return false
    GANextLook := A_TickCount + (IsObject(GAAt) ? [1000, 600, 300][GASpeed + 1] : 600)
    half := t.w // 2 + 80
    hit := false
    try hit := ImageSearch(&fx, &fy, Max(wx, mx - half), wy, Min(wx + ww, mx + half), wy + wh * 5 // 8, "*60 *TransFF00FF " GATitlePng)
    if !hit || !GATitleHere(t, RLTGrab(fx, fy, t.w, t.h)) {
        static nextFind := 0
        if !now && (IsObject(GAAt) || A_TickCount < nextFind)
            return false
        nextFind := A_TickCount + 1500
        x0 := mx - half, gw := 2 * half, gh := wh * 5 // 8
        if !IsObject(at := GATitleFind(t, {w: gw, h: gh, buf: RLTGrab(x0, wy, gw, gh).buf}))
            return false
        fx := x0 + at[1], fy := wy + at[2]
    }
    GAAt := [fx - mx, fy - my]
    IniWrite GASpotPut(IniRead(RLTINI, "GateAutofill", "TitleSpots", ""), GASize, GAAt), RLTINI, "GateAutofill", "TitleSpots"
    GASlashReload()
    return true
}

GAExtras() => [{zone: "x:GateAutofill:after", label: "AFTER TEXT"}, {zone: "x:GateAutofill:quick", label: "QUICK MENU"}]
GAExtra(action) {
    if action = "after"
        RLTAsk("Text added after every Gate fill (empty = none)", GAAfter, GASetAfter, , , 260)
    if action = "quick"
        PSMouse(&mx, &my), GAQuickMenu(mx, my)
}

GAQuickMenu(x, y) {
    items := ["MENU: " (GAQuickOn() ? "ON" : "OFF"), "BUTTONS: " GAQuickN() " (3-5)"]
    for i, d in GAQuickSlots()
        items.Push(i ". " (d = "" ? "(empty: click to set)" : GAQuickLabel(d)))
    items.Push("COLOUR: " GAQuickColourName())
    if IsObject(a := YACur())
        items.Push("LOCATIONS FOR: " (IsObject(GAQuickOwner()) ? StrUpper(YATitle(a.v)) " ONLY" : "ALL ACCOUNTS"))
    RLTDropdown(items, x, y, 260, GAQuickPicked.Bind(x, y))
}
GAQuickPicked(x, y, item) {
    if item ~= "^MENU: "
        IniWrite(GAQuickOn() ? 0 : 1, RLTINI, "GateAutofill", "QuickOn")
    else if item ~= "^LOCATIONS FOR: "
        GAQuickFor()
    else if item ~= "^BUTTONS: "
        IniWrite(Mod(GAQuickN() - 2, 3) + 3, RLTINI, "GateAutofill", "QuickN")
    else if RegExMatch(item, "^(\d)\. ", &m) {
        n := Integer(m[1])
        return RLTAsk("Quick slot " n ": a location or its key (sk, d3 ...); empty = none", GAQuickSlots()[n]
            , (t) => (GAQuickPut(n, t = "" ? "" : GAQuickDest(GABaseNow(), t)), GAQuickChanged(), GAQuickMenu(x, y)), , , 300)
    } else if item ~= "^COLOUR: " {
        names := ["MENU PEACH (DEFAULT)"]
        for p in OBPalette
            names.Push(p[1])
        names.Push("CUSTOM…")
        return SetTimer(() => RLTDropdown(names, x, y, 200, GAQuickColour.Bind(x, y)), -150)
    }
    GAQuickChanged(), GAQuickMenu(x, y)
}
GAQuickColourName() {
    c := Integer(IniRead(RLTINI, "GateAutofill", "QuickColor", 0))
    if !c
        return "MENU PEACH (DEFAULT)"
    for p in OBPalette
        if (p[2] & 0xFFFFFF) = (c & 0xFFFFFF)
            return p[1]
    return Format("#{:06X}", c & 0xFFFFFF)
}
GAQuickColour(x, y, item) {
    c := -1
    if item ~= "DEFAULT"
        c := 0
    else if item = "CUSTOM…" {
        cur := Integer(IniRead(RLTINI, "GateAutofill", "QuickColor", 0))
        if !(c := OBAskColor(cur ? cur : RL.fill))
            return
    } else
        for p in OBPalette
            if p[1] = item
                c := p[2]
    if c >= 0
        IniWrite(c ? Format("0x{:08X}", c | 0xFF000000) : 0, RLTINI, "GateAutofill", "QuickColor"), GAQuickChanged()
    SetTimer(() => GAQuickMenu(x, y), -150)
}
GAQuickChanged() {
    global GADict := GADictNow()
    s := ""
    for d in GAQuickSlots()
        s .= "|" d
    if IniRead(RLTINI, "GateAutofill", "QuickNow", "") != s
        IniWrite s, RLTINI, "GateAutofill", "QuickNow"
    GASlashReload(), GASlashSync()
    if RLTMenuOpen()
        RLTRenderMenu()
}
GAQuickClick(wParam, *) {
    SetTimer(GAQuickFill.Bind(wParam), -1)
    return 0
}
GAQuickFill(n) {
    global GAFilling, GAOpen
    slots := GAQuickSlots()
    if !GAEnabled || GAFilling || n < 1 || n > slots.Length || slots[n] = "" || !RLTRobloxActive()
        return
    GAFilling := true
    global GADest := slots[n], GAEntered := false
    try {
        SetKeyDelay 20, 15
        if GAOpen {
            if (k := StrLen(GABuf) + GAMore)
                SendEvent "{Backspace " k "}"
        } else {
            SendEvent "/"
            RLTSlash()
            Sleep 60
        }
        GAOpen := false
        if GATypeIt {
            SetKeyDelay 30, 20
            SendEvent "{Text}" GAFillText(slots[n])
            GAEnterNow(GAAutoEnter)
        } else
            GAPaste(GAFillText(slots[n]), () => GAEnterNow(GAAutoEnter))
    } finally
        GAFilling := false, GAOpen := false
    GAWatchEnter()
}
GASetAfter(text) {
    global GAAfter := Trim(text)
    IniWrite GAAfter, RLTINI, "GateAutofill", "AfterText"
    if RLTMenuOpen()
        RLTRenderMenu()
}
GABlurb() => GAAfter = "" ? "" : "After the name: " GAAfter
GAFillText(dest) => GAAfter = "" || dest = "cancel" ? dest : dest " " GAAfter
RLTGateKeys() {
    static list := []
    return list
}
GAWhere(typed) {
    for k in RLTGateKeys()
        if (key := k.key.Call()) != "" && typed = key && (d := k.dest.Call()) != ""
            return d
    return GAMatchStart(GADict, typed)
}

global GAOpen := false, GABuf := "", GAMore := 0, GASlashAt := 0, GASoft := false, GAFilling := false
global GAGate := false
if GAEnabled && !(A_Args.Length && A_Args[1] = "--preview")
    GAHookOn()

GAHookOn() {
    global GAHook
    if IsObject(GAHook) && GAHook.InProgress
        return
    GAHook := InputHook("V L0")
    GAHook.KeyOpt("{Enter}{NumpadEnter}{Escape}{Backspace}", "N")
    GAHook.OnChar := GAOnChar, GAHook.OnKeyDown := GAOnKey
    GAHook.Start()
}
GAOnSlash() {
    if !GAEnabled || RLTSuspended
        return
    GAHookOn()
    if A_TickCount - GASlashAt > 250
        GABegin(true)
}
GABegin(soft) {
    global GAOpen := true, GABuf := "", GAMore := 0, GASlashAt := A_TickCount, GASoft := soft, GAGate := false
    SetTimer RLTP(GACheckGate), -10
}
GAOnChar(ih, ch) {
    Critical
    global GABuf, GAMore, GASoft, GAOpen
    if ch = "/" && !GAFilling {
        if !GAEnabled || RLTSuspended || !RLTRobloxActive()
            return
        if GAOpen && GASoft && GABuf = "" {
            GASoft := false
            return
        }
        more := GAOpen && A_TickCount - GASlashAt < 1500 ? GAMore + StrLen(GABuf) + 1 : 0
        GABegin(false), GAMore := more
        return
    }
    if !GAOpen || Ord(ch) < 32
        return
    GABuf .= ch
    if GAFilling
        return
    if StrLen(GABuf) > 40
        GAOpen := false
    else if GAWhere(GABuf) != ""
        GAGate ? GAStartFill() : SetTimer(RLTP(GACheckGate), -1)
}
GAOnKey(ih, vk, sc) {
    Critical
    global GAOpen, GABuf
    if vk = 8
        GABuf := SubStr(GABuf, 1, -1)
    else if !GAFilling
        GAOpen := false
}
GACheckGate() {
    global GAGate, GAOpen
    static busy := false, searched := 0
    if busy || !GAOpen || GAGate || GAFilling
        return
    busy := true, at := GASlashAt, seen := false
    try {
        if slow := searched != at && (!IsObject(GAAt) || A_TickCount - at > 400)
            searched := at
        seen := GABoxSeen(slow, !slow)
    } finally
        busy := false
    if !GAOpen || GAFilling
        return
    if at != GASlashAt
        return SetTimer(RLTP(GACheckGate), -30)
    if seen {
        GAGate := true
        if GAWhere(GABuf) != ""
            GAStartFill()
    } else if A_TickCount - at > 1500
        GAOpen := false
    else
        SetTimer RLTP(GACheckGate), -15
}
GAStartFill() {
    global GAFilling
    Critical
    if GAFilling
        return
    global GADest := GAWhere(GABuf)
    GAFilling := true, text := GAFillText(GADest), st := {enter: false}
    guard := InputHook("L0 T3")
    guard.MinSendLevel := 1
    guard.KeyOpt("{All}", "S")
    guard.KeyOpt("{Enter}{NumpadEnter}", "N")
    guard.OnKeyDown := (ih, vk, sc) => (st.enter := true)
    guard.Start()
    SetTimer () => GAFill(text, guard, st), -1
}

GAFill(dest, guard, st) {
    Thread "NoTimers"
    global GAFilling, GAOpen
    held := []
    for k in GAMoveKeys
        if GetKeyState(k, "P")
            held.Push(k)
    try {
        Sleep 25
        n := StrLen(GABuf) + GAMore, GAOpen := false
        SetKeyDelay 20, 15
        SendEvent "{Backspace " n "}"
        enter := GAAutoEnter
        if GATypeIt {
            SetKeyDelay 30, 20
            SendEvent "{Text}" dest
            GAEnterNow(enter || st.enter)
        } else
            GAPaste(dest, () => GAEnterNow(GAAutoEnter || st.enter))
    } finally
        guard.Stop(), GAFilling := false, GAOpen := false
    for k in held
        if GetKeyState(k) && !GetKeyState(k, "P")
            SendEvent "{Blind}{" k " up}"
    if st.enter && !GAAutoEnter && !GAEntered
        GAEnterNow(true)
    GAWatchEnter()
}

global GAEntered := false, GADest := ""
GAEnterNow(go) {
    global GAEntered := go
    if !go
        return
    SendEvent "{Enter}"
    RLTSetTyping(false)
    GAGated()
}
RLTGateHooks() {
    static list := []
    return list
}
GAGated() {
    if CRRun.hwnd
        DllCall("PostMessage", "ptr", CRRun.hwnd, "uint", 0x80E3, "ptr", 0, "ptr", 0)
    for fn in RLTGateHooks()
        try fn.Call(GADest)
}
GAWatchEnter() {
    static since := 0
    if GAEntered || GADest = "" || !RLTGateHooks().Length
        return
    since := A_TickCount
    Look() {
        if GetKeyState("Enter", "P") || GetKeyState("NumpadEnter", "P")
            return (SetTimer(Look, 0), GAGated())
        if GetKeyState("Escape", "P") || A_TickCount - since > 20000 || !RLTRobloxActive()
            SetTimer(Look, 0)
    }
    SetTimer Look, 30
}

GAPaste(text, afterPaste := "") {
    saved := ClipboardAll()
    A_Clipboard := text
    if !ClipWait(0.5) {
        SetKeyDelay 30, 20
        SendEvent "{Text}" text
        if IsObject(afterPaste)
            afterPaste.Call()
    } else {
        SendEvent "^v"
        if IsObject(afterPaste)
            afterPaste.Call()
        Sleep 150
    }
    A_Clipboard := saved
}

GAStopHooks() {
    global GAOpen := false
}

GASetup() {
    RLTPickBox("Gate Autofill: cast Gate so its box shows, then box its white 'Gate' title", GASetTitle)
}

GASetTitle(x, y, w, h) {
    global GATitle := "", GAAt := "", GASize := ""
    ok := RLTSaveMask(x, y, w, h, GATitlePng, GAIsWhite)
    try IniDelete RLTINI, "GateAutofill", "TitleSpots"
    GASlashReload()
    ToolTip ok ? "Gate Autofill is set up." : "No white text in that box. Try again from SET UP.", x, y + h + 8
    SetTimer () => ToolTip(), -2500
}

GAIsWhite(r, g, b) => r > 215 && g > 215 && b > 215
