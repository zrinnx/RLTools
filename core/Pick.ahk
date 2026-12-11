; ============================================================================
;  Pick - "drag a box around X on the screen" for setups (Menu button, combat text, taught spells, ...).
;  RLTPickBox(prompt, done): shows the prompt next to the mouse. The user first gets ready in game (cast
;  Gate, get into combat, select the spell, ...) and presses F1; then drags a box with the left button (Esc or a
;  right-click cancels any time); then done(x, y, w, h) runs (screen coordinates). Other RLTools hotkeys are off
;  meanwhile.
;  How the drag works (rewritten 2026-11-30): after F1 an almost invisible window covers every screen and gets
;  the mouse itself (press, move, release, with SetCapture). There is NO LButton hotkey and no loop waiting on
;  the button: twice that design locked the user's whole mouse. It also gives up by itself after 60 s.
; ============================================================================
#Include %A_LineFile%\..\PickLogic.ahk

global RLTPickDone := "", RLTPickPrompt := "", RLTPickArmed := false, RLTPickStart := "", RLTPickArmedAt := 0
global RLTPickSel := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x80020 -DPIScale")
RLTPickSel.BackColor := "E6AB71"
RLTPickSel.Show("NA x-100 y-100 w1 h1")
DllCall("SetLayeredWindowAttributes", "ptr", RLTPickSel.Hwnd, "uint", 0, "uchar", 90, "uint", 2)
RLTPickSel.Hide()
; the cover: catches the drag. Alpha 1 = invisible, but it still gets the mouse.
global RLTPickCover := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x80000")
RLTPickCover.BackColor := "000000"
RLTPickCover.Show("NA x-100 y-100 w1 h1")
DllCall("SetLayeredWindowAttributes", "ptr", RLTPickCover.Hwnd, "uint", 0, "uchar", 1, "uint", 2)
RLTPickCover.Hide()
OnMessage(0x201, RLTP(RLTPickMsgDown))                    ; WM_LBUTTONDOWN
OnMessage(0x200, RLTP(RLTPickMsgMove))                    ; WM_MOUSEMOVE
OnMessage(0x202, RLTP(RLTPickMsgUp))                      ; WM_LBUTTONUP
OnMessage(0x204, RLTP(RLTPickMsgCancel))                  ; WM_RBUTTONDOWN: right-click cancels
OnMessage(0x20, RLTP(RLTPickMsgCursor))                   ; WM_SETCURSOR: a crosshair over the cover

RLTPickBox(prompt, done) {
    global RLTPickDone := done, RLTPickPrompt := prompt, RLTPickArmed := false, RLTPickStart := ""
    ; keyboard only: F1 arms, Esc cancels (own #HotIf contexts)
    HotIf RLTPickArmHI
    Hotkey "F1", RLTPickArm, "On"
    HotIf RLTPicking
    Hotkey "*Esc", RLTPickCancel, "On"
    HotIf
    SetTimer RLTP(RLTPickTip), 50
}

RLTPickTip() {
    if RLTPickArmed && A_TickCount - RLTPickArmedAt > 60000 && !IsObject(RLTPickStart) {
        RLTPickEnd()                                 ; never dragged: give the mouse back
        ToolTip "Box setup cancelled (nothing was dragged for a minute)."
        SetTimer () => ToolTip(), -2500
        return
    }
    if IsObject(RLTPickStart)
        return ToolTip()
    MouseGetPos &mx, &my
    ToolTip RLTPickPrompt (RLTPickArmed ? "`nNow drag a box with the left mouse button.  Esc or right-click cancels."
        : "`nGet ready in game first, then press F1.  Esc cancels."), mx + 18, my + 18
}

RLTPicking(*) => RLTPickPrompt != ""
RLTPickArmHI(*) => RLTPickPrompt != "" && !RLTPickArmed

; F1: cover every screen so the next left press, the drag and the release come to us
RLTPickArm(*) {
    global RLTPickArmed := true, RLTPickArmedAt := A_TickCount, RLTPickStart := ""
    vx := SysGet(76), vy := SysGet(77), vw := SysGet(78), vh := SysGet(79)
    RLTPickCover.Show("NA x" vx " y" vy " w" vw " h" vh)
}

RLTPickEnd() {
    global RLTPickPrompt := "", RLTPickArmed := false, RLTPickStart := ""
    DllCall("ReleaseCapture")
    SetTimer RLTP(RLTPickTip), 0
    ToolTip
    RLTPickSel.Hide()
    RLTPickCover.Hide()
}

RLTPickCancel(*) {
    RLTPickEnd()
}

RLTPickIsCover(hwnd) => RLTPickArmed && hwnd = RLTPickCover.Hwnd

RLTPickMsgDown(wParam, lParam, msg, hwnd) {
    global RLTPickStart
    if !RLTPickIsCover(hwnd)
        return
    MouseGetPos &sx, &sy
    RLTPickStart := {x: sx, y: sy}
    DllCall("SetCapture", "ptr", RLTPickCover.Hwnd)
    ToolTip
    RLTPickSel.Show("NA x" sx " y" sy " w1 h1")
    return 0
}

RLTPickMsgMove(wParam, lParam, msg, hwnd) {
    if !RLTPickIsCover(hwnd) || !IsObject(RLTPickStart)
        return
    MouseGetPos &cx, &cy
    r := RLTPickRect(RLTPickStart.x, RLTPickStart.y, cx, cy)
    RLTPickSel.Move(r.x, r.y, r.w, r.h)
    return 0
}

RLTPickMsgUp(wParam, lParam, msg, hwnd) {
    if !RLTPickIsCover(hwnd) || !IsObject(RLTPickStart)
        return
    MouseGetPos &cx, &cy
    r := RLTPickRect(RLTPickStart.x, RLTPickStart.y, cx, cy), done := RLTPickDone
    RLTPickEnd()                                     ; cover and box gone, mouse released
    try WinActivate "ahk_group Roblox"
    if RLTPickBigEnough(r)                           ; outside this message, once the box has disappeared
        SetTimer () => done.Call(r.x, r.y, r.w, r.h), -120
    return 0
}

RLTPickMsgCancel(wParam, lParam, msg, hwnd) {
    if !RLTPickIsCover(hwnd)
        return
    RLTPickEnd()
    return 0
}

RLTPickMsgCursor(wParam, lParam, msg, hwnd) {
    if wParam != RLTPickCover.Hwnd || !RLTPickArmed
        return
    DllCall("SetCursor", "ptr", DllCall("LoadCursor", "ptr", 0, "ptr", 32515, "ptr"))   ; IDC_CROSS
    return 1
}

; screen box -> PNG of only the pixels keep(r, g, b) accepts (magenta elsewhere), cropped to them.
; Search it with ImageSearch "*60 *TransFF00FF" so the background behind the text doesn't matter.
; solid (optional): solid(kept, cropW, cropH) must say yes, or nothing is saved (false is returned).
RLTSaveMask(x, y, w, h, file, keep, solid := "") {
    pBmp := CaptureBitmap(x, y, w, h)
    minX := w, minY := h, maxX := -1, maxY := -1, kept := 0
    loop h {
        yy := A_Index - 1
        loop w {
            xx := A_Index - 1, c := 0
            DllCall("gdiplus\GdipBitmapGetPixel", "ptr", pBmp, "int", xx, "int", yy, "uint*", &c)
            r := (c >> 16) & 255, gg := (c >> 8) & 255, b := c & 255
            if keep.Call(r, gg, b)
                kept++, minX := Min(minX, xx), minY := Min(minY, yy), maxX := Max(maxX, xx), maxY := Max(maxY, yy)
            else
                DllCall("gdiplus\GdipBitmapSetPixel", "ptr", pBmp, "int", xx, "int", yy, "uint", 0xFFFF00FF)
        }
    }
    ok := maxX >= 0 && maxX - minX >= 10 && maxY - minY >= 4
        && (solid = "" || solid.Call(kept, maxX - minX + 1, maxY - minY + 1))
    if ok {
        crop := 0
        DllCall("gdiplus\GdipCloneBitmapAreaI", "int", minX, "int", minY, "int", maxX - minX + 1, "int", maxY - minY + 1
            , "int", 0x26200A, "ptr", pBmp, "ptr*", &crop)
        clsid := Buffer(16)
        DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
        ok := !DllCall("gdiplus\GdipSaveImageToFile", "ptr", crop, "wstr", file, "ptr", clsid, "ptr", 0)
        DllCall("gdiplus\GdipDisposeImage", "ptr", crop)
    }
    DllCall("gdiplus\GdipDisposeImage", "ptr", pBmp)
    return ok
}
