; ============================================================================
;  Frostbite Alert  -  a feature of RLTools (user, 2026-12-08). A frozen hazard sign flashes above the health bar, centred
;  on the temperature gauge, while the temperature is very low.
;  It looks at one row of the gauge 4 times a second (BLTempTick, BarLiveLogic.ahk: how much of each column is the tick).
;  The look runs in core/HudRun.ahk (2026-12-10: 57 ms each inside RLTools on the user's PC); RLTools looks itself only
;  when that program says nothing.
;  The tick's middle is at 4 of 30 px in the user's "very low" screenshot, at 9 in a snowy place that's still fine: the alert
;  starts at 4 and ends above 5 (FBCold; a little less sensitive, user 2026-12-10: was 5 / 6). TEST on its row flashes it for 4 seconds.
; ============================================================================
global FBEnabled := IniRead(RLTINI, "Features", "Frostbite", 0) = 1
global FBCells := 2                                  ; px per cell: 26 x 28, a cd indicator is 20
global FBSign := ["......D......", ".....DWD.....", "....DWLBD....", "....DLNBD....", "...DWLNLBD...", "...DLLNLBD...", "..DWLLNLLBD.."
    , "..DLLLLLLBD..", ".DWLLLNLLLBD.", ".DLWLLLLLWBD.", "DWWLWWLWWLWWD", "DDBDDDBDDDBDD", "..D...B...D..", "......D......"]
global FBPal := Map("D", 0xFF14304F, "W", 0xFFFFFFFF, "L", 0xFFB5E8FF, "B", 0xFF63B7EE, "N", 0xFF14304F)
global FBOv := RLTOverlayNew(), FBIs := false, FBMiss := 0, FBTest := 0
SetTimer RLTP(FBTick), 250

FBIsOn() => FBEnabled
FBOn() {
    global FBEnabled := true
}
FBOff() {
    global FBEnabled := false, FBTest := 0
    FBHide()
}
FBView(show) => show ? 0 : FBHide()
FBHide() {
    global FBIs := false, FBMiss := 0
    if FBOv.shown
        RLTOverlayHide(FBOv)
}
FBExtras() => [{zone: "x:Frostbite:test", label: "TEST"}]
FBExtra(action) {
    global FBTest := A_TickCount + 4000
}

FBTick() {
    global FBIs, FBMiss
    static n := 0
    if !(FBEnabled || A_TickCount < FBTest) || !RLTOverlayNow
        return FBHide()
    try WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
    catch
        return FBHide()
    s := BLSpots()["temp"]
    if RLTHud.hwnd && RLTHud.fbOn != FBEnabled       ; the look is done by core/HudRun.ahk
        RLTHud.fbOn := FBEnabled, DllCall("PostMessage", "ptr", RLTHud.hwnd, "uint", 0x8074, "ptr", FBEnabled, "ptr", 0)
    if FBEnabled {
        if A_TickCount - RLTHud.fbAt < 1500 && RLTHudFresh()
            v := RLTHud.fb, at := v ? [] : ""        ; (0: the gauge wasn't seen)
        else
            at := BLTempTick(RLTGrab(cx + cw // 2 + s.dx, cy + ch - s.yb + 3, s.w, 1).buf, s.w, 1), v := -1
        if IsObject(at)
            FBIs := v >= 0 ? v = 2 : FBCold(at, FBIs), FBMiss := 0
        else if ++FBMiss > 4                         ; not seen for a second: no alert
            FBIs := false
    }
    if !RLTOverlayNow || !FBIs && A_TickCount >= FBTest {        ; (it can be hidden while the screen copy waits)
        if FBOv.shown
            RLTOverlayHide(FBOv)
        return
    }
    n := Mod(n + 1, 4), FBOv.alpha := n < 2 ? 255 : 50           ; half a second bright, half a second faint
    if n = 0 || n = 2 || !FBOv.shown {
        w := StrLen(FBSign[1]) * FBCells, h := FBSign.Length * FBCells
        bmp := RLTCanvas(w, h, &g, 0), RLPixelArt(g, FBSign, 0, 0, FBCells, FBPal)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
        RLTOverlayDraw(FBOv, bmp, cx + cw // 2 + s.dx + s.w // 2 - w // 2, cy + ch - 141 - h, 1)      ; the frame's top is 139 up
        DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    }
}
