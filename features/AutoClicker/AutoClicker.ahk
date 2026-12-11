; ============================================================================
;  Autoclicker  -  a feature of RLTools (RLTools.ahk includes this file). User's design, 2026-12-04: like
;  7Clicker, inside RLTools, in the menu look and recolourable.
;    The indicator: a button a little smaller than the RL button with a pixel-art mouse; bright while clicking is
;    ON, very dark while OFF. Click it to switch clicking on / off, drag it to move it. The little > tab on its
;    right opens the settings panel.
;    Settings (7Clicker's): TOGGLE KEY (keyboard key or mouse button 3 / 4 / 5; also in Settings > Hotkeys),
;    MODE (HOLD TO CLICK = clicks while you hold the mouse button, like 7Clicker; ALWAYS = clicks on its own),
;    BUTTON (left / right / middle), CPS range MIN-MAX (each click picks a speed in between), COLOUR (the
;    indicator's only; 7Clicker's "block hit" is a Minecraft trick and was left out, user 2026-12-04).
;    Only clicks while Roblox is the active window and you aren't typing.
;  Settings: settings.ini [AutoClicker]. Logic: AutoClickerLogic.ahk.
; ============================================================================
#Include %A_LineFile%\..\AutoClickerLogic.ahk

global ACEnabled := IniRead(RLTINI, "Features", "AutoClicker", 0) = 1
global ACActive := false                             ; clicking switched on (toggle key / the indicator)
global ACSets := Map()                               ; [AutoClicker] values, read once
ACGet(k, def) {
    if !ACSets.Has(k)
        ACSets[k] := IniRead(RLTINI, "AutoClicker", k, def)
    return ACSets[k]
}
ACPut(k, v) {
    IniWrite v, RLTINI, "AutoClicker", k
    ACSets[k] := v
}
ACColor() => IsNumber(c := ACGet("Color", "")) && c ? Integer(c) : RL.fill
ACMin() => ACCps(ACGet("Min", 9))
ACMax() => Max(ACMin(), ACCps(ACGet("Max", 13)))
ACMode() => ACGet("Mode", "hold")                    ; hold | always
ACButton() => ACGet("Button", "left")                ; left | right | middle

; ---- the indicator (38 x 38 button + the > tab)
global ACIW := 50, ACIH := 38
global ACInd := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000000 +E0x02000000", "RLTools autoclicker")
ACInd.BackColor := "2A1F14", ACInd.MarginX := 0, ACInd.MarginY := 0
global ACIndPic := ACInd.AddPicture("x0 y0 w" ACIW " h" ACIH " +0xE")
global ACMouseArt := ["....KKKKKK....", "..KKWWKKWWKK..", ".KWWWWKKWWWWK.", ".KLLLWKKWWWWK.", ".KLLLWKKWWWWK.", ".KKKKKKKKKKKK."
    , ".KWWWWWWWWWWK.", ".KWWWWWWWWWWK.", ".KWWWWWWWWWWK.", ".KWWWWWWWWWWK.", "..KWWWWWWWWK..", "...KKKKKKKK..."]

; ---- the settings panel
global ACW := 300, ACH := 300, ACZones := Map()
global ACPanel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Autoclicker")
ACPanel.BackColor := "2A1F14", ACPanel.MarginX := 0, ACPanel.MarginY := 0
global ACPic := ACPanel.AddPicture("x0 y0 w" ACW " h" ACH " +0xE +0x04000000")   ; (clips siblings: the edit stays on top)
; the CPS numbers are typed straight into their boxes (user, 2026-12-04): a tiny window of its own laid over the
; box clicked (an edit inside the composited panel lost its focus and vanished at once)
global ACEditGui := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +Owner" ACPanel.Hwnd, "Autoclicker CPS")
ACEditGui.BackColor := Format("{:06X}", RL.inFill & 0xFFFFFF), ACEditGui.MarginX := 0, ACEditGui.MarginY := 0
ACEditGui.SetFont("s11 bold c2F2912", RLFont.name != "" ? RLFont.name : "Segoe UI")
global ACEdit := ACEditGui.AddEdit("x0 y0 w30 h20 Number Center Limit2 -E0x200 Background"
    . Format("{:06X}", RL.inFill & 0xFFFFFF))
global ACEditKey := ""
ACEditGui.AddButton("Default x0 y0 w0 h0").OnEvent("Click", (*) => ACEditEnd(true))  ; Enter keeps it
ACEditGui.OnEvent("Escape", (*) => ACEditEnd(false))
OnMessage(0x201, RLTP(ACClick))
OnMessage(0x232, RLTP(ACIndMoved))                         ; WM_EXITSIZEMOVE: the indicator was dragged
OnMessage(0x3, RLTP(ACIndMoving))                           ; WM_MOVE: the open panel follows it

ACIsOn() => ACEnabled
ACEnable() {
    global ACEnabled := true
    ACShowInd(RLTShownNow)
}
ACDisable() {
    global ACEnabled := false
    ACStop()
    ACInd.Hide(), ACPanel.Hide()
}
ACView(show) => ACShowInd(show)
ACExtras() => [{zone: "x:AutoClicker:open", label: "SETTINGS"}]
ACExtra(action) {
    if action = "open"
        ACOpen()
}
ACBlurb() => "Toggle: " (RLTHotkeyName("ACToggle") = "" ? "no key yet" : StrUpper(RLTHotkeyName("ACToggle")))
    . " · " ACMin() "-" ACMax() " CPS · " (ACMode() = "hold" ? "hold to click" : "always")

ACShowInd(show) {
    if !ACEnabled || !show || RLTPreviewFile != "" {
        ACInd.Hide()
        return
    }
    if !DllCall("IsWindowVisible", "ptr", ACInd.Hwnd) {
        x := ACGet("X", ""), y := ACGet("Y", "")
        if !IsNumber(x) || !IsNumber(y) {            ; first time: just left of the RL button
            WinGetPos &bx, &by, , , RLTBtn
            x := bx - ACIW - 12, y := by + 5
        }
        ACInd.Show("NA x" x " y" y " w" ACIW " h" ACIH)
        rgn := RLRgn(0, 0, 38, 38), tab := RLRgn(35, 9, 15, 20, 2)
        DllCall("CombineRgn", "ptr", rgn, "ptr", rgn, "ptr", tab, "int", 2), DllCall("DeleteObject", "ptr", tab)
        DllCall("SetWindowRgn", "ptr", ACInd.Hwnd, "ptr", rgn, "int", 1)
    }
    ACRenderInd()
}

; a box in the chosen colour, built like RLBox
ACBox(g, x, y, w, h, lk) {
    RLChamfer(g, x, y, w, h, 4, RL.dark)
    RLChamfer(g, x + 1, y + 1, w - 2, h - 2, 3, RL.copper)
    RLChamfer(g, x + 2, y + 2, w - 4, h - 4, 2, RL.dark)
    RLChamfer(g, x + 3, y + 3, w - 6, h - 6, 1, lk.shade)
    RLChamfer(g, x + 4, y + 4, w - 7, h - 7, 0, lk.fill)
    RLChamfer(g, x + 4, y + 3, w - 8, 1, 0, lk.top)
}

ACDrawInd(g) {
    lk := ACLook(ACColor(), ACActive)
    ACBox(g, 35, 9, 15, 20, ACLook(ACColor(), true))                ; the tab, always in its bright colour
    open := DllCall("IsWindowVisible", "ptr", ACPanel.Hwnd)                  ; > closed, < open
    RLPixelArt(g, open ? ["..K", ".KK", "KKK", ".KK", "..K"] : ["K..", "KK.", "KKK", "KK.", "K.."], 41, 16, 1, Map("K", RL.ink))
    ACBox(g, 0, 0, 38, 38, lk)
    RLPixelArt(g, ACMouseArt, 5, 7, 2, Map("K", lk.ink, "W", ACActive ? 0xFFFFF8EE : ACShade(0xFFFFF8EE, 0.35)
        , "L", ACActive ? RL.green : ACShade(0xFFFFF8EE, 0.35)))
}

ACRenderInd() {
    bmp := RLTCanvas(ACIW, ACIH, &g)
    ACDrawInd(g)
    RLTShow(bmp, g, ACIndPic)
}

; ---- clicking
ACToggle(*) {
    global ACActive
    if !ACEnabled
        return
    ACActive ? ACStop() : ACStart()
}

ACStart() {
    global ACActive := true
    DllCall("winmm\timeBeginPeriod", "uint", 1)      ; timers to the millisecond while it clicks (high CPS)
    SetTimer RLTP(ACTick), -1
    ACRefresh()
}

ACStop() {
    global ACActive
    if ACActive
        DllCall("winmm\timeEndPeriod", "uint", 1)
    ACActive := false
    SetTimer RLTP(ACTick), 0
    ACRefresh()
}

ACRefresh() {
    if DllCall("IsWindowVisible", "ptr", ACInd.Hwnd)
        ACRenderInd()
    if DllCall("IsWindowVisible", "ptr", ACPanel.Hwnd)
        ACRender()
    if RLTMenuOpen()
        RLTRenderMenu()
}

ACTick() {
    if !ACActive || !ACEnabled
        return
    btn := ACButton(), key := btn = "right" ? "RButton" : btn = "middle" ? "MButton" : "LButton"
    MouseGetPos , , &under                           ; never click our own windows (the indicator, a panel)
    ours := false
    try ours := WinGetPID("ahk_id " under) = DllCall("GetCurrentProcessId")
    if !RLTCanAct() || ACMode() = "hold" && !GetKeyState(key, "P") || ours {
        SetTimer RLTP(ACTick), -10
        return
    }
    SendInput "{Click " btn "}"
    SetTimer RLTP(ACTick), -ACDelay(ACMin(), ACMax(), Random(0.0, 1.0))
}

; ---- the panel: attached to the indicator's right (its left near the screen's right edge), kept on the screen,
; following the indicator when it moves; it can't be dragged away. The > tab opens and closes it (user, 2026-12-04).
ACOpen() {
    if !ACEnabled
        ACEnable(), IniWrite(1, RLTINI, "Features", "AutoClicker")
    if !DllCall("IsWindowVisible", "ptr", ACPanel.Hwnd) {
        ACPanel.Show("NA x" ACPanelX() " y" ACPanelY() " w" ACW " h" ACH)
        DllCall("SetWindowRgn", "ptr", ACPanel.Hwnd, "ptr", RLRgn(0, 0, ACW, ACH), "int", 1)
    }
    RLTFront(ACPanel)
    ACRender(), ACRenderInd()
}
ACTogglePanel() => DllCall("IsWindowVisible", "ptr", ACPanel.Hwnd) ? (ACPanel.Hide(), ACRenderInd()) : ACOpen()

ACPanelX() {
    WinGetPos &ix, &iy, , , ACInd
    MonitorGetWorkArea(MonitorUnder(ix + 20, iy + 20), &l, &t, &r, &b)
    x := ix + ACIW + 2                               ; right of the indicator's tab
    if x + ACW > r                                   ; no room: on its left instead
        x := ix - ACW - 2
    return Max(l, Min(r - ACW, x))
}
ACPanelY() {
    WinGetPos &ix, &iy, , , ACInd
    MonitorGetWorkArea(MonitorUnder(ix + 20, iy + 20), &l, &t, &r, &b)
    return Max(t, Min(b - ACH, iy))
}
ACPlacePanel() {
    if DllCall("IsWindowVisible", "ptr", ACPanel.Hwnd)
        DllCall("SetWindowPos", "ptr", ACPanel.Hwnd, "ptr", 0, "int", ACPanelX(), "int", ACPanelY(), "int", 0, "int", 0, "uint", 0x15)
}

ACRender() {
    global ACZones := Map()
    if !DllCall("IsWindowVisible", "ptr", ACPanel.Hwnd) && RLTPreviewFile = ""
        return
    bmp := RLTCanvas(ACW, ACH, &g)
    RLFrame(g, 0, 0, ACW, ACH)
    RLText(g, "AUTOCLICKER", 16, 10, 200, 24, 16, RL.gold, 0)
    ACZones["close"] := [ACW - 34, 10, 24, 24]
    RLText(g, "✕", ACW - 34, 10, 24, 24, 15, RL.gold)
    Btn(z, label, x, y, w, h, sel := false, size := 11) {   ; the menu's own look: picked = cream
        ACZones[z] := [x, y, w, h]
        RLBox(g, x, y, w, h, sel ? "selected" : "normal")
        RLTextFit(g, label, x, y, w, h, size, RL.ink)
    }
    Label(s, y) => RLText(g, s, 16, y, 84, 26, 11, RL.gold, 0)
    y := 40
    Btn("active", ACActive ? "CLICKING: ON" : "CLICKING: OFF", 16, y, ACW - 32, 30, ACActive, 13), y += 38
    Label("TOGGLE KEY", y)
    key := RLTHotkeyName("ACToggle")
    ACZones["key"] := [100, y, 100, 26]
    RLBox(g, 100, y, 100, 26, "input")
    RLText(g, RLTCapturing = "ACToggle" ? "PRESS A KEY…" : key = "" ? "(none)" : StrUpper(key), 100, y, 100, 26, 11, RL.ink)
    RLText(g, "click to change", 204, y, 84, 26, 9, 0xFFC9B79C, 0), y += 32
    Label("MODE", y)
    Btn("mode:hold", "HOLD TO CLICK", 100, y, 96, 26, ACMode() = "hold")
    Btn("mode:always", "ALWAYS", 200, y, 84, 26, ACMode() = "always"), y += 32
    Label("BUTTON", y)
    for i, b in ["left", "right", "middle"]
        Btn("btn:" b, StrUpper(b), 100 + (i - 1) * 62, y, 58, 26, ACButton() = b)
    y += 32
    Label("CPS", y)
    for i, k in ["Min", "Max"] {
        x := 100 + (i - 1) * 94, v := k = "Min" ? ACMin() : ACMax()
        Btn(k "-", "−", x, y, 22, 26), Btn(k "+", "+", x + 64, y, 22, 26)
        ACZones["num:" k] := [x + 24, y, 38, 26]
        RLBox(g, x + 24, y, 38, 26, "input")
        RLText(g, v "", x + 24, y, 38, 26, 12, RL.ink)
    }
    RLText(g, "MIN", 124, y + 26, 38, 12, 9, 0xFFC9B79C), RLText(g, "MAX", 218, y + 26, 38, 12, 9, 0xFFC9B79C), y += 42
    Label("COLOUR", y)
    ACZones["color"] := [100, y, 100, 26]
    RLBox(g, 100, y, 100, 26, "normal")                         ; a swatch of the indicator's colour (only it uses it)
    RLChamfer(g, 106, y + 6, 14, 14, 0, RL.dark), RLChamfer(g, 107, y + 7, 12, 12, 0, ACColor() | 0xFF000000)
    RLText(g, "CHANGE ▾", 122, y, 74, 26, 11, RL.ink)
    RLText(g, "the button's", 204, y, 84, 26, 9, 0xFFC9B79C, 0), y += 34
    for i, s in ["HOLD: clicks while you hold the mouse button.", "ALWAYS: clicks by itself while it's ON."
        , "Roblox only, never while typing."]
        RLText(g, s, 16, y + (i - 1) * 15, ACW - 32, 15, 10, 0xFFC9B79C, 0)
    RLTShow(bmp, g, ACPic)
}

ACClick(wParam, lParam, msg, hwnd) {
    if hwnd = ACInd.Hwnd || hwnd = ACIndPic.Hwnd {
        x := lParam << 48 >> 48
        SetTimer(x >= 36 ? ACTogglePanel : ACIndPress, -1)
        return 0
    }
    if hwnd != ACPanel.Hwnd && hwnd != ACPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    for k, r in ACZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4] {
            SetTimer(ACZone.Bind(k), -1)
            return 0
        }
    return 0                                         ; (it stays attached to the indicator: no dragging)
}

; the indicator: a click switches clicking, holding and moving drags it (like the RL button)
ACIndPress() {
    MouseGetPos &sx, &sy
    while GetKeyState("LButton", "P") {
        MouseGetPos &cx, &cy
        if Abs(cx - sx) > 4 || Abs(cy - sy) > 4 {
            PostMessage 0xA1, 2, , , ACInd
            return
        }
        Sleep 10
    }
    ACToggle()
}

ACIndMoving(wParam, lParam, msg, hwnd) {
    if hwnd = ACInd.Hwnd
        ACPlacePanel()
}

ACIndMoved(wParam, lParam, msg, hwnd) {
    if hwnd != ACInd.Hwnd
        return
    WinGetPos &x, &y, , , ACInd
    ACPut("X", x), ACPut("Y", y)
}

ACZone(z) {
    switch {
        case z = "close": return (ACPanel.Hide(), ACRenderInd())
        case z = "active": return ACToggle()
        case z = "key":
            global RLTCapturing := "ACToggle"
            ACRender()
            key := ACCaptureKey()
            RLTCapturing := ""
            if key != -1 {
                IniWrite key, RLTINI, "Hotkeys", "ACToggle"
                RLTBindHotkey("ACToggle", ACToggle, "")
            }
        case SubStr(z, 1, 5) = "mode:": ACPut("Mode", SubStr(z, 6))
        case SubStr(z, 1, 4) = "btn:": ACPut("Button", SubStr(z, 5))
        case z = "Min-" || z = "Min+":
            ACPut("Min", ACCps(Max(1, ACMin() + (z = "Min+" ? 1 : -1)))), ACPut("Max", Max(ACMin(), ACMax()))
        case z = "Max-" || z = "Max+":
            ACPut("Max", Max(ACMin(), ACCps(Max(1, ACMax() + (z = "Max+" ? 1 : -1)))))
        case SubStr(z, 1, 4) = "num:":
            k := SubStr(z, 5)
            return ACEditStart(k)
        case z = "color":
            names := ["MENU PEACH (DEFAULT)"]
            for p in OBPalette
                names.Push(p[1])
            names.Push("CUSTOM…")
            MouseGetPos &mx, &my
            return RLTDropdown(names, mx, my, 200, ACColorPicked)
    }
    ACRefresh()
}

; typing into the MIN / MAX box: Enter or clicking away keeps it, Esc puts the number back
ACEditStart(k) {
    global ACEditKey := k
    r := ACZones["num:" k]
    WinGetPos &px, &py, , , ACPanel
    ACEdit.Move(0, 0, r[3] - 8, r[4] - 8)
    ACEdit.Value := k = "Min" ? ACMin() : ACMax()
    ACEditGui.Show("x" (px + r[1] + 4) " y" (py + r[2] + 4) " w" (r[3] - 8) " h" (r[4] - 8))
    WinActivate ACEditGui
    ACEdit.Focus()
    SendMessage 0xB1, 0, -1, ACEdit                  ; EM_SETSEL: all selected, so typing replaces it
    SetTimer RLTP(ACEditWatch), 100
}

; clicking anywhere else keeps what was typed
ACEditWatch() {
    if ACEditKey = ""
        return SetTimer(RLTP(ACEditWatch), 0)
    if !WinActive("ahk_id " ACEditGui.Hwnd)
        ACEditEnd(true)
}

ACEditEnd(keep) {
    global ACEditKey
    if ACEditKey = ""
        return
    k := ACEditKey, ACEditKey := "", v := ACEdit.Value
    SetTimer RLTP(ACEditWatch), 0
    ACEditGui.Hide()
    if keep && v != ""
        ACTyped(k, v)
    else
        ACRefresh()
    try WinActivate "ahk_group Roblox"
}

ACTyped(k, text) {
    ACPut(k, ACCps(text))
    if ACCps(ACGet("Max", 13)) < ACMin()             ; keep min <= max (the one just typed wins)
        ACPut(k = "Min" ? "Max" : "Min", ACGet(k, 10))
    ACRefresh()
}

ACColorPicked(item) {
    c := -1
    if InStr(item, "DEFAULT")
        c := 0
    else if item = "CUSTOM…" {
        ACPanel.Opt("+OwnDialogs")
        if !(c := OBAskColor(ACColor()))
            return
    } else
        for p in OBPalette
            if p[1] = item
                c := p[2]
    if c >= 0
        ACPut("Color", c), ACRefresh()
}

; the toggle key: a keyboard key (RLTCaptureKey), or mouse button 3 / 4 / 5 pressed while it waits
ACCaptureKey() => RLTCaptureKey(true)
