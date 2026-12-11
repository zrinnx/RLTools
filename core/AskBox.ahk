; ============================================================================
;  AskBox - one small RL-styled box that asks for a line of text or a number (user, 2026-11-30: rename a
;  layer, type an asset's opacity %). Enter or clicking away keeps it; Esc cancels.
;    RLTAsk(title, value, onDone, x := "", y := "", w := 200)   onDone.Call(text) when kept; x, y = screen
;                                                              position (default: by the mouse)
;  Needs core/RLStyle.ahk.
; ============================================================================

global RLTAskGui := "", RLTAskEdit := "", RLTAskDone := "", RLTAskOpen := false

RLTAsk(title, value, onDone, x := "", y := "", w := 200) {
    global RLTAskGui, RLTAskEdit, RLTAskDone, RLTAskOpen
    if RLTAskOpen                                    ; one is still open: what was typed there counts
        RLTAskEnd(true)
    RLTAskDone := onDone, RLTAskOpen := true
    if IsObject(RLTAskGui)
        RLTAskGui.Destroy()
    RLTAskGui := Gui("+AlwaysOnTop -Caption +ToolWindow +Border -DPIScale", "RLTools")
    RLTAskGui.BackColor := "2A1F14"
    RLTAskGui.MarginX := 10, RLTAskGui.MarginY := 8
    RLTAskGui.SetFont("s10 bold cDDB98A", RLFont.name != "" ? RLFont.name : "Segoe UI")
    RLTAskGui.AddText("w" w, title)
    RLTAskGui.SetFont("s11 norm c2A1F14")
    RLTAskEdit := RLTAskGui.AddEdit("w" w " r1 -E0x200 Background" Format("{:06X}", RL.fill & 0xFFFFFF), value)
    RLTAskGui.SetFont("s9 norm cC9B79C")
    RLTAskGui.AddText("w" w, "Enter keeps it · Esc cancels")
    ok := RLTAskGui.AddButton("Default x0 y0 w0 h0")                  ; Enter
    ok.OnEvent("Click", (*) => RLTAskEnd(true))
    RLTAskGui.OnEvent("Escape", (*) => RLTAskEnd(false))
    RLTAskGui.OnEvent("Close", (*) => RLTAskEnd(false))
    if x = ""
        MouseGetPos &x, &y
    RLTAskGui.Show("x" x " y" y " AutoSize")
    RLTFront(RLTAskGui, true)
    RLTAskEdit.Focus()
    SendMessage 0xB1, 0, -1, RLTAskEdit                                ; EM_SETSEL: all selected
    SetTimer RLTP(RLTAskWatch), 100
}

; clicking away keeps what was typed
RLTAskWatch() {
    if !RLTAskOpen
        return SetTimer(RLTP(RLTAskWatch), 0)
    try if !WinActive("ahk_id " RLTAskGui.Hwnd)
        RLTAskEnd(true)
}

RLTAskEnd(keep) {
    global RLTAskOpen
    if !RLTAskOpen
        return
    RLTAskOpen := false
    SetTimer RLTP(RLTAskWatch), 0
    text := RLTAskEdit.Value
    RLTAskGui.Hide()
    if keep && IsObject(RLTAskDone)
        RLTAskDone.Call(text)
}

; a panel that just opened goes in front of every other one (user, test run 11: the rename box once opened under
; the panel). activate: also give it the keyboard (a box you type in)
RLTFront(gui, activate := false) {
    DllCall("SetWindowPos", "ptr", gui.Hwnd, "ptr", -1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
    DllCall("BringWindowToTop", "ptr", gui.Hwnd)
    if activate
        try WinActivate "ahk_id " gui.Hwnd
}

; the slim opacity button's icon: a half-filled circle, 8x8
global RLTOpacityArt := ["..KKKK..", ".KWWKKK.", "KWWWKKKK", "KWWWKKKK", "KWWWKKKK", "KWWWKKKK", ".KWWKKK.", "..KKKK.."]
RLTOpacityIcon(g, x, y) => RLPixelArt(g, RLTOpacityArt, x, y, 1, Map("K", RL.ink, "W", 0xFFFFF8EE))

; ---- a dropdown list (RL-styled): RLTDropdown(items, x, y, w, onPick, cur := "") shows the names under x, y;
; clicking one calls onPick.Call(name); clicking away closes it. No limit: more than 12 scroll, with the wheel or
; the bar on the right (user, 2026-12-08).
global RLTDrop := "", RLTDropPic := "", RLTDropItems := [], RLTDropPick := "", RLTDropCur := "", RLTDropTop := 0
global RLTDropW := 200, RLTDropArmed := false, RLTDropDrag := false
; (user, 2026-12-04) a click anywhere outside closes it at once (no flicker), and the click that closed it doesn't
; open the same list again: clicking its arrow again just closes it
global RLTDropShutAt := 0, RLTDropShutKey := ""
RLTDropKey(items) {
    k := ""
    for it in items
        k .= it "`n"
    return k
}

RLTDropdown(items, x, y, w, onPick, cur := "") {
    global RLTDrop, RLTDropPic, RLTDropItems := items, RLTDropPick := onPick, RLTDropCur := cur, RLTDropTop := 0
    global RLTDropW := w, RLTDropArmed := false
    if A_TickCount - RLTDropShutAt < 400 && RLTDropShutKey = RLTDropKey(items)
        return                                       ; this click just closed this same list
    if !IsObject(RLTDrop) {
        RLTDrop := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale", "RLTools list")
        RLTDrop.BackColor := "2A1F14", RLTDrop.MarginX := 0, RLTDrop.MarginY := 0
        RLTDropPic := RLTDrop.AddPicture("x0 y0 w1600 h1600 +0xE")
        OnMessage(0x201, RLTP(RLTDropClick), -1)           ; first, before the panels' own click handlers
        OnMessage(0x204, RLTP(RLTDropClick), -1)
        OnMessage(0x20A, RLTP(RLTDropWheel))
    }
    h := Min(12, items.Length) * 26 + 8
    RLTDrop.Show("x" x " y" y " w" w " h" h)
    RLTFront(RLTDrop)
    RLTDropRender()
    SetTimer RLTP(RLTDropWatch), 100
}

RLTDropRender() {
    h := Min(12, RLTDropItems.Length) * 26 + 8
    bmp := RLTCanvas(RLTDropW, h, &g)
    RLFrame(g, 0, 0, RLTDropW, h, false)
    bar := RLTDropBar(), iw := RLTDropW - 8 - (IsObject(bar) ? 16 : 0)
    loop Min(12, RLTDropItems.Length) {
        nm := RLTDropItems[RLTDropTop + A_Index], y := 4 + (A_Index - 1) * 26
        RLBox(g, 4, y, iw, 24, nm = RLTDropCur ? "selected" : "normal")
        RLText(g, nm, 12, y, iw - 16, 24, 12, RL.ink, 0)
    }
    if IsObject(bar) {
        RLChamfer(g, bar.x, bar.y, 12, bar.h, 1, 0xFF1A130C)
        RLChamfer(g, bar.x, bar.ty, 12, bar.th, 1, RL.copper), RLChamfer(g, bar.x + 1, bar.ty + 1, 10, bar.th - 2, 1, RL.fill)
    }
    RLTShow(bmp, g, RLTDropPic)
}

; the scroll bar: its track and its thumb (ty, th), "" = everything fits
RLTDropBar() {
    n := RLTDropItems.Length
    if n <= 12
        return ""
    h := 12 * 26 - 2, th := Max(24, Round(h * 12 / n))
    return {x: RLTDropW - 17, y: 4, h: h, th: th, ty: 4 + Round((h - th) * RLTDropTop / (n - 12))}
}
; click or drag it; on a timer, so it never holds up a click handler
RLTDropSlide() {
    global RLTDropTop, RLTDropArmed, RLTDropDrag := true
    try {
        WinGetPos , &py, , , RLTDrop
        while GetKeyState("LButton", "P") && DllCall("IsWindowVisible", "ptr", RLTDrop.Hwnd) && IsObject(b := RLTDropBar()) {
            MouseGetPos , &my
            to := Round(Max(0, Min(1, (my - py - b.y - b.th / 2) / Max(1, b.h - b.th))) * (RLTDropItems.Length - 12))
            if to != RLTDropTop
                RLTDropTop := to, RLTDropRender()
            Sleep 15
        }
    } finally
        RLTDropDrag := false, RLTDropArmed := false
}

RLTDropShut() {
    global RLTDropShutAt := A_TickCount, RLTDropShutKey := RLTDropKey(RLTDropItems)
    RLTDrop.Hide()
}

RLTDropClick(wParam, lParam, msg, hwnd) {
    if !IsObject(RLTDrop) || !DllCall("IsWindowVisible", "ptr", RLTDrop.Hwnd)
        return
    if hwnd != RLTDrop.Hwnd && hwnd != RLTDropPic.Hwnd {     ; a click on another window of ours: just close
        RLTDropShut()
        return                                       ; (the click still does what it does there)
    }
    if msg = 0x204
        return 0
    MouseGetPos &mx, &my
    WinGetPos &px, &py, , , RLTDrop
    if IsObject(b := RLTDropBar()) && mx - px >= b.x - 3 {
        SetTimer RLTP(RLTDropSlide), -1
        return 0
    }
    i := RLTDropTop + (my - py - 4) // 26 + 1
    RLTDrop.Hide()
    if i >= 1 && i <= RLTDropItems.Length
        SetTimer(RLTDropPick.Bind(RLTDropItems[i]), -1)
    return 0
}

RLTDropWheel(wParam, lParam, msg, hwnd) {
    global RLTDropTop
    if !IsObject(RLTDrop) || hwnd != RLTDrop.Hwnd && hwnd != RLTDropPic.Hwnd || RLTDropItems.Length <= 12
        return
    RLTDropTop := Max(0, Min(RLTDropItems.Length - 12, RLTDropTop + ((wParam << 32 >> 48) > 0 ? -1 : 1)))
    RLTDropRender()
    return 0
}

; a click anywhere else closes it
RLTDropWatch() {
    if !IsObject(RLTDrop) || !DllCall("IsWindowVisible", "ptr", RLTDrop.Hwnd)
        return SetTimer(RLTP(RLTDropWatch), 0)
    global RLTDropArmed
    if RLTDropDrag                                   ; sliding its bar: the mouse can leave the list
        return
    if !GetKeyState("LButton")
        return RLTDropArmed := true                  ; the click that opened it has been let go
    if RLTDropArmed {
        MouseGetPos , , &win
        if win != RLTDrop.Hwnd
            RLTDropShut()
    }
}
