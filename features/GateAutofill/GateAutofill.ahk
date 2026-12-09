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
global GASlashSt := {seen: 0, gone: 8, done: false}, GATitle := "", GANextLook := 0
; where the title was last time, from the window's middle (kept between sessions: the first Gate is as quick)
global GAAt := RegExMatch(IniRead(RLTINI, "GateAutofill", "TitleSpot", ""), "^(-?\d+),(-?\d+)$", &gaM) ? [Integer(gaM[1]), Integer(gaM[2])] : ""
; how fast (user, 2026-12-08): 0 NORMAL: two looks 40 ms apart, waits until you let go of the movement keys. 1 FAST: one
; look every 20 ms. 2 INSTANT: one look every 10 ms, and held keys are let go of for you (kept out of the box)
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
}
GAOff() {
    global GAEnabled := false
    GAStopHooks()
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
    if !GASlashStep(GASlashSt, open, RLTTyping, mouse || GASpeed < 2 && keys.Length, GASpeed ? 1 : 2, 320 // GATickMs())
        return
    SetKeyDelay 0, 20
    for k in keys
        SendEvent "{" k " up}"
    SendEvent "/"
    RLTSlash()                                       ; (our own key press doesn't fire the "/" hotkey)
    if keys.Length
        GAHoldBack(keys)
}
; INSTANT: keys still held down don't type into the box (each works again once you let go of it). Started after the
; autofill's own listener, so that one doesn't see them either.
GAHoldBack(keys) {
    static guard := "", left := []
    if IsObject(guard)
        guard.Stop()
    guard := InputHook("L0 T3"), left := keys
    guard.MinSendLevel := 1                          ; (never our own keys)
    for k in keys
        guard.KeyOpt("{" k "}", "S")
    guard.Start()
    SetTimer Watch, 10
    Watch() {
        i := left.Length
        while i > 0 {
            if !GetKeyState(left[i], "P")
                guard.KeyOpt("{" left[i] "}", "-S"), left.RemoveAt(i)
            i--
        }
        if !left.Length || !guard.InProgress
            guard.Stop(), SetTimer(Watch, 0)
    }
}
; is the Gate box on screen? Looks where it was last time (quick); now and then in the middle of the window
GABoxSeen(now := false) {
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
    if IsObject(GAAt) && GATitleHere(t, RLTGrab(mx + GAAt[1], my + GAAt[2], t.w, t.h))
        return true
    if !now && A_TickCount < GANextLook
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

; "/" was pressed in Roblox: start listening at once (fast typers' first letters come before any check),
; then make sure it's the Gate box; if it isn't (chat), stop without touching anything.
global GAGate := ""                                 ; "" = not checked yet, else true / false
GAOnSlash() {
    global GAHook, GAGate := ""
    if !GAEnabled || RLTSuspended
        return
    GAStopHooks()
    GAHook := InputHook("V L40")                    ; V: keys still reach Roblox; we only watch
    GAHook.KeyOpt("{Enter}{NumpadEnter}{Escape}", "E")
    GAHook.OnChar := GAOnChar
    GAHook.Start()
    SetTimer GACheckGate, -120                      ; the box needs a moment to focus
}

GACheckGate() {
    global GAGate
    if GAGate != "" || !IsObject(GAHook) || !GAHook.InProgress
        return
    GAGate := GAGateOpen()
    if !GAGate
        GAHook.Stop()
    else
        GAOnChar(GAHook, "")                        ; letters typed before the check may already match
}

GAOnChar(ih, ch) {
    global GAGate
    if !ih.InProgress
        return
    dest := GAMatch(GADict, ih.Input)
    if dest = ""
        return
    if GAGate = ""                                  ; a match before the timed check: check now
        GAGate := GAGateOpen()
    if !GAGate {
        ih.Stop()
        return
    }
    n := StrLen(ih.Input)
    ih.Stop()
    ; fill from a timer, out of the hook's callback, once the user's last key is released
    text := GAFillText(dest)
    SetTimer () => GAFill(n, text), -1
}

; Fill: erase the abbreviation, then paste the name (instant; your clipboard is put back afterwards).
; Settings > Options can switch to typing it instead (SendEvent with a key delay: Roblox drops or reorders fast
; typed input). While it fills, the user's own keys are held back so they can't land in the middle; the guard
; is always removed afterwards, and nothing is blocked once the name is in.
; An Enter the user presses meanwhile isn't lost: it's sent right after the name (user, 2026-12-04: the guard
; swallowed it). Auto Enter goes straight after the paste, before the wait to restore the clipboard (quicker).
GAFill(n, dest) {
    userEnter := false
    guard := InputHook("L0 T3")
    guard.MinSendLevel := 1                         ; ignore our own SendEvent (level 0)
    guard.KeyOpt("{All}", "S")
    guard.KeyOpt("{Enter}{NumpadEnter}", "N")       ; (still held back, but noticed)
    guard.OnKeyDown := (ih, vk, sc) => (userEnter := true)
    guard.Start()
    try {
        Sleep 25                                    ; let the user's last key-up reach Roblox first
        SetKeyDelay 20, 15
        SendEvent "{Backspace " n "}"
        enter := GAAutoEnter                        ; (the user's Enter so far counts too)
        if GATypeIt {
            SetKeyDelay 30, 20
            SendEvent "{Text}" dest
            GAEnterNow(enter || userEnter)
        } else
            GAPaste(dest, () => GAEnterNow(GAAutoEnter || userEnter))
    } finally
        guard.Stop()
    if userEnter && !GAAutoEnter && !GAEntered      ; pressed while the clipboard was being put back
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

GAStopHooks() {
    if IsObject(GAHook) && GAHook.InProgress
        GAHook.Stop()
}

; the same careful look as for the "/" (a plain picture search also found the title in anything white)
GAGateOpen() => GABoxSeen(true)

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
