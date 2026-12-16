; ============================================================================
;  Menu Macro  -  a feature of RLTools (RLTools.ahk includes this file).
;  Its hotkey (Settings > Hotkeys) opens the Roblox menu: "\" then Enter.
;  Wait Mode: while the "IN DANGER" combat text shows, the press starts waiting;
;  when the text has been gone for MMGoneMs, the menu opens once. Press again to cancel.
;  Setup (SET UP on its row): get into combat, press F1, box the IN DANGER text.
;  Facts: docs/FEATURES.md §1, docs/GAME-HUD.md.
; ============================================================================

global MMDir := RegExReplace(A_LineFile, "\\[^\\]+$")
global MMCombatPng := MMDir "\combat.png"           ; yellow pixels of "IN DANGER", the rest magenta
global MMEnabled := IniRead(RLTINI, "Features", "MenuMacro", 0) = 1
global MMWaiting := false, MMGoneSince := 0, MMDots := 0
global MMGoneMs := 120                              ; combat text must be gone this long (it can flicker; pressed too early, MMCheck waits again)
global MMAt := ""                                   ; where the text was, from the window's corner: looked at first (quick)

; the game's Menu button: its centre 224 + 0.051 x width px left of the window's right edge, 78 px down, never
; scaled (measured at 4 widths, core/HealthBar.ahk RLTMenuLookBox; user, 2026-12-04: the "..." must stay above it
; at every size). Only used to place the "..." above it.
global MMBtnY := 78
; animated "..." above the Menu button: just dots, no background, click-through
global MMDot := RLTOverlayNew()

MMIsOn() => MMEnabled
MMOn() {
    global MMEnabled := true
}
MMOff() {
    global MMEnabled := false
    MMStopWaiting()
}

; the hotkey
MMPress() {
    if !MMEnabled
        return
    if MMWaiting                                    ; second press cancels
        return MMStopWaiting()
    if MMInCombat()
        return MMStartWaiting()
    MMOpenMenu()
}

MMOpenMenu(retry := true) {
    if !RLTCanAct()
        return
    Send "{vkDC}"                                   ; "\" : Roblox UI navigation, Menu button selected first
    Sleep retry ? 35 : 90                           ; quick (2 frames); the second try gives a slow PC more time
    Send "{Enter}"
    Sleep retry ? 60 : 120
    Send "{vkDC}"                                   ; "\" again: leave UI navigation
    if retry                                        ; check it worked: the game's Menu button goes away
        MMCheckStart()
}

; after a press: if the game's Menu button is still on screen 1.5 s later (and no combat started), the keys
; were probably lost, so press once more. Only one retry.
global MMCheckUntil := 0
MMCheckStart() {
    global MMCheckUntil := A_TickCount + 1500
    SetTimer RLTP(MMCheck), 200
}

MMCheck() {
    if !MMEnabled || !RLTMenuButtonSeen() {         ; gone: the menu opened
        SetTimer RLTP(MMCheck), 0
        return
    }
    if A_TickCount < MMCheckUntil
        return
    SetTimer RLTP(MMCheck), 0
    if MMInCombat()
        return MMStartWaiting()
    MMOpenMenu(false)
}

MMStartWaiting() {
    global MMWaiting := true, MMGoneSince := 0
    SetTimer RLTP(MMWatch), 30
    SetTimer RLTP(MMAnimate), 300
    MMAnimate()
}

MMStopWaiting() {
    global MMWaiting := false
    SetTimer RLTP(MMWatch), 0
    SetTimer RLTP(MMAnimate), 0
    RLTOverlayHide(MMDot)
}

MMWatch() {
    global MMGoneSince
    if !MMWaiting
        return
    if MMInCombat() {
        MMGoneSince := 0
        return
    }
    if !MMGoneSince
        MMGoneSince := A_TickCount
    if A_TickCount - MMGoneSince >= MMGoneMs {
        MMStopWaiting()                              ; stop first, so the menu opens only once
        MMOpenMenu()
    }
}

; true while the IN DANGER text is on screen (top-centre of the Roblox window)
MMInCombat() {
    if !FileExist(MMCombatPng)
        return false
    try WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
    catch
        return false
    global MMAt
    try {
        if IsObject(MMAt) && ImageSearch(&fx, &fy, wx + MMAt[1] - 3, wy + MMAt[2] - 3, wx + MMAt[1] + MMAt[3] + 3, wy + MMAt[2] + MMAt[4] + 3, "*60 *TransFF00FF " MMCombatPng)
            return true
        if !ImageSearch(&fx, &fy, wx + ww // 5, wy, wx + ww * 4 // 5, wy + wh * 3 // 10, "*60 *TransFF00FF " MMCombatPng)
            return false
        if b := RLTLoadImage(MMCombatPng) {
            iw := ih := 0
            DllCall("gdiplus\GdipGetImageWidth", "ptr", b, "uint*", &iw), DllCall("gdiplus\GdipGetImageHeight", "ptr", b, "uint*", &ih)
            DllCall("gdiplus\GdipDisposeImage", "ptr", b), MMAt := [fx - wx, fy - wy, iw, ih]
        }
        return true
    } catch
        return false
}

; ------------------------------------------------------------------ indicator
MMAnimate() {
    global MMDots := Mod(MMDots, 3) + 1
    if !RLTOverlayNow {                             ; RLTools hidden, or the game's Menu button isn't showing
        RLTOverlayHide(MMDot)
        return
    }
    try WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
    catch
        return
    bmp := RLTCanvas(30, 10, &g, 0)
    MMDrawDots(g, MMDots)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    RLTOverlayDraw(MMDot, bmp, wx + ww - Round(224 + 0.051 * ww) - 15, wy + MMBtnY - 26, 1)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}

; 1-3 dots in the Menu-button look: dark outline, copper ring, peach fill with its top shade
MMDrawDots(g, n) {
    loop n {
        x := 1 + (A_Index - 1) * 10
        RLChamfer(g, x, 1, 8, 8, 2, RL.dark)
        RLChamfer(g, x + 1, 2, 6, 6, 1, RL.copper)
        RLChamfer(g, x + 2, 3, 4, 4, 0, RL.fill)
        RLChamfer(g, x + 2, 3, 4, 1, 0, RL.shadeTop)
    }
}

; ------------------------------------------------------------------ setup
MMSetup() {
    RLTPickBox("Menu Macro: get into combat so IN DANGER shows, then box the yellow IN DANGER text", MMSetCombat)
}

MMSetCombat(x, y, w, h) {
    global MMAt := ""
    if MMSaveYellow(x, y, w, h, MMCombatPng)
        ToolTip "Menu Macro is set up.", x, y + h + 8
    else
        ToolTip "No yellow text in that box. Try again from SET UP.", x, y + h + 8
    SetTimer () => ToolTip(), -2500
}

MMSaveYellow(x, y, w, h, file) => RLTSaveMask(x, y, w, h, file, MMIsYellow)

; the combat text is a warm yellow: high red and green, much less blue
MMIsYellow(r, g, b) => r > 170 && g > 150 && b < 150 && r - b > 70 && Abs(r - g) < 60
