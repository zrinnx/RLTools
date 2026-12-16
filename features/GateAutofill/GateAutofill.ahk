; ============================================================================
;  Gate Autofill  -  a feature of RLTools (RLTools.ahk includes this file). Gaia only.
;  With the Gate box open, press "/" and type an abbreviation (sk, d1, df2 ...): as soon as it matches one
;  destination for sure, RLTools erases it and pastes the full name (gates.ini).
;  It never blocks the keyboard. Optional: press Enter by itself.
;  Optional (Settings, 2026-12-06): press "/" by itself when the Gate box opens; also works with the autofill off.
;  Setup (SET UP on its row): open the Gate box and drag a box around its white "Gate" title.
;  Facts: docs/FEATURES.md §8, docs/GAME-HUD.md.
; ============================================================================
#Include %A_LineFile%\..\GateMatch.ahk

global GADir := RegExReplace(A_LineFile, "\\[^\\]+$")
global GABase := GALoad(GADir "\gates.ini")
; the quick-selection menu (user, 2026-12-10): 3-5 numbered buttons under the Gate box, each a location; typing its number
; fills it, as a key does; clicking it does too. [GateAutofill] QuickOn, QuickN, Quick1-5 (locations), QuickColor (0 = the
; Menu-button peach). In global profiles with the rest of [GateAutofill]. Drawn by GateSlashRun.ahk (it sees the box).
GAQuickOn() => IniRead(RLTINI, "GateAutofill", "QuickOn", 0) = 1
GAQuickN() => Max(3, Min(5, Integer(IniRead(RLTINI, "GateAutofill", "QuickN", 3))))
GAQuickSlots() {
    s := []
    loop GAQuickN()
        s.Push(IniRead(RLTINI, "GateAutofill", "Quick" A_Index, ""))
    return s
}
GADictNow() => GAQuickOn() ? GAWithQuick(GABase, GAQuickSlots()) : GABase
global GADict := GADictNow()
global GATitlePng := GADir "\gate-title.png"       ; white pixels of the Gate box's title
global GAEnabled := IniRead(RLTINI, "Features", "GateAutofill", 0) = 1
global GAAutoEnter := IniRead(RLTINI, "GateAutofill", "AutoEnter", 0) = 1
global GATypeIt := IniRead(RLTINI, "GateAutofill", "TypeIt", 0) = 1      ; type instead of paste
global GAAfter := Trim(IniRead(RLTINI, "GateAutofill", "AfterText", ""))   ; added after every fill (user, 2026-11-30)
global GAHook := ""
global GASlash := IniRead(RLTINI, "GateAutofill", "AutoSlash", 0) = 1
global GATitle := "", GANextLook := 0
; where the title was last time, from the window's middle (kept between sessions: the first Gate is as quick)
global GAAt := "", GASize := ""                      ; (read for the window's size: GABoxSeen)
; how fast (user, 2026-12-08): 0 NORMAL: two looks 40 ms apart, waits until you let go of the movement keys. 1 FAST: one
; look every 20 ms. 2 INSTANT: one look every 10 ms; held keys keep you moving and stay out of the box. The looking and
; pressing is GateSlashRun.ahk, a small program of its own (2026-12-09, why: see there); this file starts it and tells it
; when to keep still (GASlashSync)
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
    SetTimer RLTP(GASlashSync), 100
}
RLTSlashFns.Push(GAOnSlash)
RLTSuspendFns.Push((on) => on ? GAStopHooks() : 0)

GAIsOn() => GAEnabled
GAOn() {
    global GAEnabled := true
    GAHookOn()
}
GAOff() {
    global GAEnabled := false
    GAStopHooks()
    if IsObject(GAHook)
        GAHook.Stop()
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
        ToolTip "First teach it the Gate box: FEATURES > Gate Autofill > SET UP."
        SetTimer () => ToolTip(), -4000
    }
}
; the auto "/" program (GateSlashRun.ahk): started while the option is on, told when to keep still, ended when it's off
GASlashSync() {
    if GSRun.hwnd && !DllCall("IsWindow", "ptr", GSRun.hwnd)
        GSRun.hwnd := 0
    if !GASlash && !(GAEnabled && GAQuickOn()) {     ; (it also draws the quick menu)
        if GSRun.hwnd
            DllCall("PostMessage", "ptr", GSRun.hwnd, "uint", 0x8043, "ptr", 0, "ptr", 0), GSRun.hwnd := 0
        return
    }
    if !GSRun.hwnd {
        if A_TickCount - GSRun.at > 5000 || !GSRun.at {
            GSRun.at := A_TickCount
            try Run '"' A_AhkPath '" "' GASlashRunFile '" ' A_ScriptHwnd ' "' RLTINI '"'
        }
        return
    }
    st := (SABusy() || RLTSuspended || RLTPickPrompt != "" ? 1 : 0) | (RLTTyping ? 2 : 0) | (GASlash ? 4 : 0)
        | (GAEnabled && GAQuickOn() && RLTOverlayNow ? 8 : 0)
    if st "|" GASpeed != GSRun.sent
        GSRun.sent := st "|" GASpeed, DllCall("PostMessage", "ptr", GSRun.hwnd, "uint", 0x8042, "ptr", st, "ptr", GASpeed)
}
GASlashHello(wParam, *) {
    GSRun.hwnd := wParam, GSRun.sent := ""
    GASlashSync()
    return 0
}
; it pressed "/": listen like after your own (our own and its key presses don't fire the "/" hotkey)
GASlashPressed(*) {
    SetTimer(() => (RLTSlash(), GSRun.sent := "", GASlashSync()), -1)     ; (not inside the message)
    global GAGate := true                            ; just seen: no need to look again
    return 0
}
; the title or its spot changed: the auto "/" reads them again
GASlashReload() => GSRun.hwnd && DllCall("PostMessage", "ptr", GSRun.hwnd, "uint", 0x8044, "ptr", 0, "ptr", 0)
; is the Gate box on screen? Looks where it was last time (quick); now and then in the middle of the window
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
    if GASize != ww "x" wh                           ; another window size: the box sits elsewhere
        GASize := ww "x" wh, GAAt := GASpotGet(IniRead(RLTINI, "GateAutofill", "TitleSpots", ""), GASize)
    if IsObject(GAAt) {                              ; where it was, give or take 2 px (the auto "/" missed a box 1 px off, Win10 PC 2026-12-09)
        gw := t.w + 4, gh := t.h + 4
        if IsObject(at := GATitleFind(t, {w: gw, h: gh, buf: RLTGrab(mx + GAAt[1] - 2, my + GAAt[2] - 2, gw, gh).buf})) {
            if at[1] != 2 || at[2] != 2
                GAAt := [GAAt[1] + at[1] - 2, GAAt[2] + at[2] - 2]
            return true
        }
    }
    if quick && IsObject(GAAt) || !now && A_TickCount < GANextLook
        return false
    GANextLook := A_TickCount + (IsObject(GAAt) ? [1000, 600, 300][GASpeed + 1] : 600)
    half := t.w // 2 + 80                            ; its text is centred
    hit := false
    try hit := ImageSearch(&fx, &fy, Max(wx, mx - half), wy, Min(wx + ww, mx + half), wy + wh * 5 // 8, "*60 *TransFF00FF " GATitlePng)
    if !hit || !GATitleHere(t, RLTGrab(fx, fy, t.w, t.h)) {      ; nothing, or only something white: the title may still be there
        static nextFind := 0
        if !now && (IsObject(GAAt) || A_TickCount < nextFind)      ; (slower: only until its place is known, or when you press /)
            return false
        nextFind := A_TickCount + 1500
        x0 := mx - t.w // 2 - 6, y0 := wy, gw := t.w + 12, gh := wh * 5 // 8          ; its text is centred
        if !IsObject(at := GATitleFind(t, {w: gw, h: gh, buf: RLTGrab(x0, y0, gw, gh).buf}))
            return false
        fx := x0 + at[1], fy := y0 + at[2]
    }
    GAAt := [fx - mx, fy - my]
    IniWrite GASpotPut(IniRead(RLTINI, "GateAutofill", "TitleSpots", ""), GASize, GAAt), RLTINI, "GateAutofill", "TitleSpots"
    GASlashReload()
    return true
}

; After-Text: any text or emojis added after the name. Gate reads only the first keyword, so "Skycastle :)" still
; gates; it's for fun / taunts. Lives in [GateAutofill], so global presets keep it.
GAExtras() => [{zone: "x:GateAutofill:after", label: "AFTER TEXT"}, {zone: "x:GateAutofill:quick", label: "QUICK MENU"}]
GAExtra(action) {
    if action = "after"
        RLTAsk("Text added after every Gate fill (empty = none)", GAAfter, GASetAfter, , , 260)
    if action = "quick"
        MouseGetPos(&mx, &my), GAQuickMenu(mx, my)
}

; QUICK MENU: on / off, how many buttons, each slot's location, the colour. The list opens again after each change.
GAQuickMenu(x, y) {
    items := ["MENU: " (GAQuickOn() ? "ON" : "OFF"), "BUTTONS: " GAQuickN() " (3-5)"]
    for i, d in GAQuickSlots()
        items.Push(i ". " (d = "" ? "(empty: click to set)" : GAQuickLabel(d)))
    items.Push("COLOUR: " GAQuickColourName())
    RLTDropdown(items, x, y, 260, GAQuickPicked.Bind(x, y))
}
GAQuickPicked(x, y, item) {
    if item ~= "^MENU: "
        IniWrite(GAQuickOn() ? 0 : 1, RLTINI, "GateAutofill", "QuickOn")
    else if item ~= "^BUTTONS: "
        IniWrite(Mod(GAQuickN() - 2, 3) + 3, RLTINI, "GateAutofill", "QuickN")
    else if RegExMatch(item, "^(\d)\. ", &m) {
        n := Integer(m[1])
        return RLTAsk("Quick slot " n ": a location or its key (sk, d3 ...); empty = none", GAQuickSlots()[n]
            , (t) => (IniWrite(t = "" ? "" : GAQuickDest(GABase, t), RLTINI, "GateAutofill", "Quick" n), GAQuickChanged(), GAQuickMenu(x, y)), , , 300)
    } else if item ~= "^COLOUR: " {                  ; (one entry: it opens the colours, the default among them)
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
; the slots or the menu changed: the keys ("1", "2" ...) and the buttons follow
GAQuickChanged() {
    global GADict := GADictNow()
    GASlashReload(), GASlashSync()
    if RLTMenuOpen()
        RLTRenderMenu()
}
; a button was clicked (GateSlashRun saw it): its location goes in, as if its number was typed
GAQuickClick(wParam, *) {
    SetTimer(GAQuickFill.Bind(wParam), -1)           ; (not inside the message)
    return 0
}
GAQuickFill(n) {
    global GAFilling, GAOpen
    slots := GAQuickSlots()
    if !GAEnabled || GAFilling || n < 1 || n > slots.Length || slots[n] = "" || !RLTRobloxActive()
        return
    GAFilling := true
    try {
        SetKeyDelay 20, 15
        if GAOpen {                                  ; typing in the box already: what's typed goes
            if (k := StrLen(GABuf) + GAMore)
                SendEvent "{Backspace " k "}"
        } else {                            ; not typing in the box yet: "/" first, as you would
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
}
GASetAfter(text) {
    global GAAfter := Trim(text)
    IniWrite GAAfter, RLTINI, "GateAutofill", "AfterText"
    if RLTMenuOpen()
        RLTRenderMenu()
}
GABlurb() => GAAfter = "" ? "" : "After the name: " GAAfter
GAFillText(dest) => GAAfter = "" ? dest : dest " " GAAfter

; Listening (user, 2026-12-08: typing super fast was sometimes missed). One listener runs all the time while the feature is on,
; and keeps what is typed after a "/" in Roblox. Before, it was started by the "/": with RLTools busy for a moment, the first
; letters were gone. Windows hands it every key in order, so none is missed, however late RLTools gets to them.
; Is it the Gate box (or chat)? Quick looks where it was last time until it's there, for 1.5 s. The slow search through the
; window only once, after 0.4 s: it came right after the first miss, with the box still opening.
global GAOpen := false, GABuf := "", GAMore := 0, GASlashAt := 0, GASoft := false, GAFilling := false
global GAGate := false                              ; it's the Gate box
if GAEnabled && !(A_Args.Length && A_Args[1] = "--preview")
    GAHookOn()

GAHookOn() {
    global GAHook
    if IsObject(GAHook) && GAHook.InProgress
        return
    GAHook := InputHook("V L0")                     ; V: keys still reach Roblox; we only watch. L0: no end
    GAHook.KeyOpt("{Enter}{NumpadEnter}{Escape}{Backspace}", "N")
    GAHook.OnChar := GAOnChar, GAHook.OnKeyDown := GAOnKey
    GAHook.Start()
}
; "/" as a hotkey, or pressed by GateSlashRun.ahk: the listener sees it too, usually right after or before this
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
        if GAOpen && GASoft && GABuf = "" {          ; the one GAOnSlash already knows
            GASoft := false
            return
        }
        more := GAOpen && A_TickCount - GASlashAt < 1500 ? GAMore + StrLen(GABuf) + 1 : 0
        GABegin(false), GAMore := more               ; (a second "/", yours and RLTools': it's in the box, erased too)
        return
    }
    if !GAOpen || Ord(ch) < 32
        return
    GABuf .= ch
    if GAFilling                                     ; (only counted: it's erased with the rest)
        return
    if StrLen(GABuf) > 40
        GAOpen := false
    else if GAMatchStart(GADict, GABuf) != ""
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
    if at != GASlashAt                               ; a new "/" meanwhile
        return SetTimer(RLTP(GACheckGate), -30)
    if seen {
        GAGate := true
        if GAMatchStart(GADict, GABuf) != ""
            GAStartFill()
    } else if A_TickCount - at > 1500
        GAOpen := false                              ; chat
    else
        SetTimer RLTP(GACheckGate), -15
}
; a match in the Gate box: from here on your keys are held back; the rest from a timer, out of the listener's callback
GAStartFill() {
    global GAFilling
    Critical
    if GAFilling
        return
    GAFilling := true, text := GAFillText(GAMatchStart(GADict, GABuf)), st := {enter: false}
    guard := InputHook("L0 T3")
    guard.MinSendLevel := 1                         ; ignore our own SendEvent (level 0)
    guard.KeyOpt("{All}", "S")
    guard.KeyOpt("{Enter}{NumpadEnter}", "N")       ; (still held back, but noticed)
    guard.OnKeyDown := (ih, vk, sc) => (st.enter := true)
    guard.Start()
    SetTimer () => GAFill(text, guard, st), -1
}

; Fill: erase the abbreviation, then paste the name (instant; your clipboard is put back afterwards).
; Settings > Options can switch to typing it instead (SendEvent with a key delay: Roblox drops or reorders fast
; typed input). While it fills, the user's own keys are held back so they can't land in the middle; the guard
; is always removed afterwards, and nothing is blocked once the name is in.
; An Enter the user presses meanwhile isn't lost: it's sent right after the name (user, 2026-12-04: the guard
; swallowed it). Auto Enter goes straight after the paste, before the wait to restore the clipboard (quicker).
GAFill(dest, guard, st) {
    Thread "NoTimers"                               ; nothing else of RLTools in between (the typed letters sat there meanwhile)
    global GAFilling, GAOpen
    held := []
    for k in GAMoveKeys                             ; the keys you hold now (not another macro's)
        if GetKeyState(k, "P")
            held.Push(k)
    try {
        Sleep 25                                    ; let the user's last key-up reach Roblox first
        n := StrLen(GABuf) + GAMore, GAOpen := false    ; everything typed until your keys were held back
        SetKeyDelay 20, 15
        SendEvent "{Backspace " n "}"
        enter := GAAutoEnter                        ; (the user's Enter so far counts too)
        if GATypeIt {
            SetKeyDelay 30, 20
            SendEvent "{Text}" dest
            GAEnterNow(enter || st.enter)
        } else
            GAPaste(dest, () => GAEnterNow(GAAutoEnter || st.enter))
    } finally
        guard.Stop(), GAFilling := false, GAOpen := false
    for k in held                                    ; let go of while your keys were held back: Roblox never saw it (it kept walking)
        if GetKeyState(k) && !GetKeyState(k, "P")
            SendEvent "{Blind}{" k " up}"
    if st.enter && !GAAutoEnter && !GAEntered      ; pressed while the clipboard was being put back
        GAEnterNow(true)
}

global GAEntered := false
GAEnterNow(go) {
    global GAEntered := go
    if !go
        return
    SendEvent "{Enter}"
    RLTSetTyping(false)
}

; afterPaste: called right after Ctrl+V (Enter goes in order behind the paste), before the clipboard wait
GAPaste(text, afterPaste := "") {
    saved := ClipboardAll()
    A_Clipboard := text
    if !ClipWait(0.5) {                              ; clipboard busy: type it instead
        SetKeyDelay 30, 20
        SendEvent "{Text}" text
        if IsObject(afterPaste)
            afterPaste.Call()
    } else {
        SendEvent "^v"
        if IsObject(afterPaste)
            afterPaste.Call()
        Sleep 150                                   ; Roblox reads the clipboard before it's restored
    }
    A_Clipboard := saved
}

GAStopHooks() {                                     ; (a fill that's running ends by itself)
    global GAOpen := false
}

GASetup() {
    RLTPickBox("Gate Autofill: cast Gate so its box shows, then box its white 'Gate' title", GASetTitle)
}

GASetTitle(x, y, w, h) {
    global GATitle := "", GAAt := "", GASize := ""   ; (read again)
    ok := RLTSaveMask(x, y, w, h, GATitlePng, GAIsWhite)
    try IniDelete RLTINI, "GateAutofill", "TitleSpots"
    GASlashReload()
    ToolTip ok ? "Gate Autofill is set up." : "No white text in that box. Try again from SET UP.", x, y + h + 8
    SetTimer () => ToolTip(), -2500
}

GAIsWhite(r, g, b) => r > 215 && g > 215 && b > 215
