global FBEnabled := IniRead(RLTINI, "Features", "Frostbite", 0) = 1
global FBCells := 2
global FBSign := ["......D......", ".....DWD.....", "....DWLBD....", "....DLNBD....", "...DWLNLBD...", "...DLLNLBD...", "..DWLLNLLBD.."
    , "..DLLLLLLBD..", ".DWLLLNLLLBD.", ".DLWLLLLLWBD.", "DWWLWWLWWLWWD", "DDBDDDBDDDBDD", "..D...B...D..", "......D......"]
global FBPal := Map("D", 0xFF14304F, "W", 0xFFFFFFFF, "L", 0xFFB5E8FF, "B", 0xFF63B7EE, "N", 0xFF14304F)
global FBOv := RLTOverlayNew(), FBIs := false, FBMiss := 0, FBTest := 0
RLTRun("Frostbite", FBTick, 250, FBNeed, true)
FBNeed() => FBEnabled || A_TickCount < FBTest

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
    if RLTHud.hwnd && RLTHud.fbOn != FBEnabled
        RLTHud.fbOn := FBEnabled, DllCall("PostMessage", "ptr", RLTHud.hwnd, "uint", 0x8074, "ptr", FBEnabled, "ptr", 0)
    if !(FBEnabled || A_TickCount < FBTest) || !RLTOverlayNow
        return FBHide()
    try WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
    catch
        return FBHide()
    s := BLSpots()["temp"]
    if FBEnabled {
        if RLTHudFresh() && A_TickCount - RLTHud.fbAt < 1500
            v := RLTHud.fb, at := v ? [] : ""
        else
            at := BLTempTick(RLTGrab(cx + cw // 2 + s.dx, cy + ch - s.yb + 3, s.w, 1).buf, s.w, 1), v := -1
        cold := FBIs
        if IsObject(at)
            FBIs := v >= 0 ? v = 2 : FBCold(at, FBIs), FBMiss := 0
        else if ++FBMiss > 4
            FBIs := false
        if FBIs && !cold
            CPSay("frost")
    }
    if !RLTOverlayNow || !FBIs && A_TickCount >= FBTest {
        if FBOv.shown
            RLTOverlayHide(FBOv)
        return
    }
    n := Mod(n + 1, 4), FBOv.alpha := n < 2 ? 255 : 50
    if n = 0 || n = 2 || !FBOv.shown {
        w := StrLen(FBSign[1]) * FBCells, h := FBSign.Length * FBCells
        bmp := RLTCanvas(w, h, &g, 0), RLPixelArt(g, FBSign, 0, 0, FBCells, FBPal)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
        RLTOverlayDraw(FBOv, bmp, cx + cw // 2 + s.dx + s.w // 2 - w // 2, cy + ch - 135 - h, 1)
        DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    }
}
