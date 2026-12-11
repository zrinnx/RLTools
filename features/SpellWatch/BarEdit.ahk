; ============================================================================
;  BarEdit - the MANA BAR setup as two lines on the screen (user's idea, 2026-11-29: boxing the thin bar was
;  too hard). A TOP line and a BOTTOM line over the game's mana bar: drag a line up/down for the bar's top or
;  bottom, drag a line's end for the width, drag between them to move both; DONE (the MANA BAR button in
;  CUSTOMIZE) saves it for this window size. The lines start where the bar was saved, or where it usually is.
;  Maths: BarEditLogic.ahk (tested). Included by SpellWatch.ahk.
; ============================================================================
#Include %A_LineFile%\..\BarEditLogic.ahk

global MBWin := RLTOverlayNew()
global MBBox := "", MBEditing := false
global MBChanged := false                            ; saved only when the lines were moved or FIND placed them
                                                     ; (user, 2026-12-04: opening it at a new size and closing
                                                     ; CUSTOMIZE saved the guess as if it were set up)
global MBMargin := 40                                ; room around the lines so their ends can be grabbed
OnMessage(0x201, RLTP(MBClick))

; MANA BAR: FIND IT puts the lines where the bar is (RLTManaBarRule) for a look and DONE; BY HAND starts from the
; saved box (2026-12-04)
MBAsk() {
    MouseGetPos &mx, &my
    RLTDropdown(["FIND IT (AUTOMATIC)", "PLACE THE LINES BY HAND"], mx, my, 240, (it) => MBStart(InStr(it, "FIND")))
}

MBStart(find := false) {
    global MBBox, MBEditing
    if !SWClient(&cx, &cy, &cw, &ch) {
        ToolTip "Open Roblox first, then MANA BAR again."
        SetTimer () => ToolTip(), -2500
        return
    }
    b := SWBox("ManaBar")
    MBBox := IsObject(b) && !find ? b : MBDefault(cx, cy, cw, ch)
    MBEditing := true
    global MBChanged := find ? true : false
    try MODraw()                                     ; hides the mana overlay image while placing the lines
    RLTOverlayClickThrough(MBWin, false)
    MBDraw()
    ToolTip "Put the TOP and BOTTOM lines on the mana bar's top and bottom. Drag a line's end for the width,"
        . "`nthe space between them to move both. Then click DONE in the panel.", MBBox.x + MBBox.w + 70, MBBox.y
    SetTimer () => ToolTip(), -6000
    try MORenderPanel()
}

MBDone(save := true) {
    global MBEditing
    if !MBEditing
        return
    if save && MBChanged && IsObject(MBBox)
        SWSaveBox("ManaBar", MBBox.x, MBBox.y, MBBox.w, MBBox.h)
    MBEditing := false
    RLTOverlayHide(MBWin)
    try MODraw()                                     ; the overlay image back (unless HIDE is on)
    RLTOverlayClickThrough(MBWin, true)
    ToolTip
    try MORenderPanel()
}

; the lines on a nearly invisible layer (it has to take the mouse clicks around them)
MBRender(&g, &ox, &oy) {
    m := MBMargin, w := MBBox.w, h := MBBox.h
    bmp := RLTCanvas(w + 2 * m + 70, h + 2 * m, &g, 0x08000000)
    ox := MBBox.x - m, oy := MBBox.y - m
    for y in [m, m + h] {
        RLChamfer(g, m, y - 2, w, 5, 0, RL.dark)
        RLChamfer(g, m, y - 1, w, 3, 0, RL.copper)
        for ex in [m, m + w] {                       ; end handles: drag them for the width
            RLChamfer(g, ex - 4, y - 7, 9, 15, 1, RL.dark)
            RLChamfer(g, ex - 3, y - 6, 7, 13, 1, RL.fill)
        }
    }
    RLText(g, "TOP", m + w + 10, m - 10, 64, 20, 12, RL.gold, 0)
    RLText(g, "BOTTOM", m + w + 10, m + h - 10, 64, 20, 12, RL.gold, 0)
    return bmp
}

MBDraw() {
    bmp := MBRender(&g, &ox, &oy)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    RLTOverlayDraw(MBWin, bmp, ox, oy, 1)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}

MBClick(wParam, lParam, msg, hwnd) {
    if hwnd != MBWin.hwnd || !MBEditing
        return
    SetTimer RLTP(MBDragLoop), -1
    return 0
}

MBDragLoop() {
    global MBBox, MBChanged
    MouseGetPos &sx, &sy
    part := MBHit(MBBox, sx, sy)
    if part = ""
        return
    start := MBBox
    while GetKeyState("LButton", "P") {
        MouseGetPos &mx, &my
        nb := MBApply(start, part, mx - sx, my - sy)
        if nb.x != MBBox.x || nb.y != MBBox.y || nb.w != MBBox.w || nb.h != MBBox.h
            MBBox := nb, MBDraw(), MBChanged := true
        Sleep 16
    }
}
