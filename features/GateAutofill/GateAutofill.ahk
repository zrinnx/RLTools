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
global GADict := GALoad(GADir "\gates.ini")
global GATitlePng := GADir "\gate-title.png"       ; white pixels of the Gate box's title
global GAEnabled := IniRead(RLTINI, "Features", "GateAutofill", 0) = 1
global GAAutoEnter := IniRead(RLTINI, "GateAutofill", "AutoEnter", 0) = 1
global GATypeIt := IniRead(RLTINI, "GateAutofill", "TypeIt", 0) = 1      ; type instead of paste
global GAAfter := Trim(IniRead(RLTINI, "GateAutofill", "AfterText", ""))   ; added after every fill (user, 2026-11-30)
global GAHook := ""
global GASlash := IniRead(RLTINI, "GateAutofill", "AutoSlash", 0) = 1
global GASlashSt := {seen: 0, done: false}, GATitle := "", GANextLook := 0
; where the title was last time, from the window's middle (kept between sessions: the first Gate is as quick)
global GAAt := RegExMatch(IniRead(RLTINI, "GateAutofill", "TitleSpot", ""), "^(-?\d+),(-?\d+)$", &gaM) ? [Integer(gaM[1]), Integer(gaM[2])] : ""
; how fast (user, 2026-12-08): 0 NORMAL: two looks 40 ms apart, waits until you let go of the movement keys. 1 FAST: one
; look every 20 ms. 2 INSTANT: one look every 10 ms; held keys keep you moving and stay out of the box (GAHoldBack)
global GASpeed := Max(0, Min(2, Integer(IniRead(RLTINI, "GateAutofill", "SlashSpeed", 0))))
GAGetSpeed() => GASpeed
GASetSpeed(n) {
    global GASpeed := Mod(n, 3)
    IniWrite GASpeed, RLTINI, "GateAutofill", "SlashSpeed"
    SetTimer GASlashTick, GASlash ? GATickMs() : 0
}
GATickMs() => [40, 20, 10][GASpeed + 1]
SetTimer GASlashTick, GASlash ? GATickMs() : 0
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
    SetTimer GASlashTick, on ? GATickMs() : 0
    if on && !FileExist(GATitlePng) {
        ToolTip "First teach it the Gate box: FEATURES > Gate Autofill > SET UP."
        SetTimer () => ToolTip(), -4000
    }
}
; the Gate box just opened: press "/" for the user, then listen like after their own
GASlashTick() {
    if SABusy() || RLTSuspended || !RLTRobloxActive() || RLTPickPrompt != ""
        return
    open := GABoxSeen(), mouse := false, keys := []
    if open && !GASlashSt.done {
        for k in ["w", "a", "s", "d", "q", "e", "f", "g", "Space"]
            if GetKeyState(k, "P")
                keys.Push(k)
        mouse := GetKeyState("LButton", "P") || GetKeyState("RButton", "P")
    }
    if !GASlashStep(GASlashSt, open, RLTTyping, mouse || GASpeed < 2 && keys.Length, GASpeed ? 1 : 2, 320)
        return
    if keys.Length
        GAHoldBack(keys)                             ; (first: a repeat can't slip into the box meanwhile)
    SetKeyDelay 0, 20
    SendEvent "/"
    RLTSlash()                                       ; (our own key press doesn't fire the "/" hotkey)
    global GAGate := true                            ; just seen: no need to look again
}
; INSTANT: keys still held down keep you moving, as with your own "/" (user, 2026-12-09; they were let go of before), but
; their repeats don't type into the box. Letting go of one reaches Roblox at once (you stop), and pressing it again types
; it ("s" let go of, then "sk"). Started after the autofill's own listener, so that one doesn't see the repeats either.
GAHoldBack(keys) {
    static guard := "", left := Map()
    if IsObject(guard)
        guard.Stop()
    guard := InputHook("L0 T10"), left := Map()
    guard.MinSendLevel := 1                          ; (never our own keys)
    for k in keys
        guard.KeyOpt("{" k "}", "SN"), left[GetKeyVK(k)] := k
    guard.OnKeyUp := Up
    guard.OnEnd := Ended
    guard.Start()
    Up(ih, vk, sc) {
        if !left.Has(vk)
            return
        k := left.Delete(vk)
        ih.KeyOpt("{" k "}", "-S -N")
        SendEvent "{" k " up}"                       ; its key-up was held back: Roblox gets it now
        if !left.Count
            ih.Stop()
    }
    Ended(ih) {                                      ; (10 s, or a new box): none stays held in Roblox
        for vk, k in left.Clone()
            if !GetKeyState(k, "P")
                SendEvent "{" k " up}"
        left.Clear()
    }
}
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
    try hit := ImageSearch(&fx, &fy, Max(wx, mx - half), wy + wh // 8, Min(wx + ww, mx + half), wy + wh * 5 // 8, "*60 *TransFF00FF " GATitlePng)
    if !hit || !GATitleHere(t, RLTGrab(fx, fy, t.w, t.h)) {      ; nothing, or only something white: the title may still be there
        static nextFind := 0
        if !now && (IsObject(GAAt) || A_TickCount < nextFind)      ; (slower: only until its place is known, or when you press /)
            return false
        nextFind := A_TickCount + 1500
        x0 := mx - t.w // 2 - 6, y0 := wy + wh // 8, gw := t.w + 12, gh := wh // 2          ; its text is centred
        if !IsObject(at := GATitleFind(t, {w: gw, h: gh, buf: RLTGrab(x0, y0, gw, gh).buf}))
            return false
        fx := x0 + at[1], fy := y0 + at[2]
    }
    GAAt := [fx - mx, fy - my]
    IniWrite GAAt[1] "," GAAt[2], RLTINI, "GateAutofill", "TitleSpot"              ; (TitleAt, before 2026-12-08, could be a white spot)
    return true
}

; After-Text: any text or emojis added after the name. Gate reads only the first keyword, so "Skycastle :)" still
; gates; it's for fun / taunts. Lives in [GateAutofill], so global presets keep it.
GAExtras() => [{zone: "x:GateAutofill:after", label: "AFTER TEXT"}]
GAExtra(action) {
    if action = "after"
        RLTAsk("Text added after every Gate fill (empty = none)", GAAfter, GASetAfter, , , 260)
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
; "/" as a hotkey, or pressed by GASlashTick: the listener sees it too, usually right after or before this
GAOnSlash() {
    if !GAEnabled || RLTSuspended
        return
    GAHookOn()
    if A_TickCount - GASlashAt > 250
        GABegin(true)
}
GABegin(soft) {
    global GAOpen := true, GABuf := "", GAMore := 0, GASlashAt := A_TickCount, GASoft := soft, GAGate := false
    SetTimer GACheckGate, -10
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
        GAGate ? GAStartFill() : SetTimer(GACheckGate, -1)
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
        return SetTimer(GACheckGate, -30)
    if seen {
        GAGate := true
        if GAMatchStart(GADict, GABuf) != ""
            GAStartFill()
    } else if A_TickCount - at > 1500
        GAOpen := false                              ; chat
    else
        SetTimer GACheckGate, -15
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
    global GATitle := "", GAAt := ""                 ; (read again)
    ok := RLTSaveMask(x, y, w, h, GATitlePng, GAIsWhite)
    ToolTip ok ? "Gate Autofill is set up." : "No white text in that box. Try again from SET UP.", x, y + h + 8
    SetTimer () => ToolTip(), -2500
}

GAIsWhite(r, g, b) => r > 215 && g > 215 && b > 215
