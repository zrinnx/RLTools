global CSLook := Integer(IniRead(RLTINI, "Cooldowns", "SlotLook", 1))
global CSShade := Integer(IniRead(RLTINI, "Cooldowns", "ShadeColor", 0xB0000000))
global CSLookNames := ["RINGS", "SHADE", "INVERT"]

CSLookSet(n) {
    global CSLook := Mod(n, 3)
    IniWrite CSLook, RLTINI, "Cooldowns", "SlotLook"
    CDRefresh()
}
CSShadeAsk() {
    c := OBAskColor(CSShade | 0xFF000000, A_ScriptHwnd)
    if !c
        return
    global CSShade := (CSShade & 0xFF000000 ? CSShade & 0xFF000000 : 0xB0000000) | (c & 0xFFFFFF)
    IniWrite CSShade, RLTINI, "Cooldowns", "ShadeColor"
}
CSNoRing(c, secsLeft) => CSLook != 0 && c.HasOwnProp("skill") && !CDMoving && (SubStr(c.skill.by, 1, 2) != "k:" || secsLeft <= 0)

global CSRune := {ov: 0, f: 0, at: 0, sure: true, ready: 0, ov2: 0}, CSBerserkTill := 0
global CSRn := RNNew(), CSRnWho := ""
CSRuneFree() => IsObject(a := YACur()) && InStr(YAV(a.v, "Account|Class"), "Reaper")
CSRuneWant() {
    if !CDEnabled || !IsObject(a := YACur()) || CSRuneFree()
        return 0
    for o in CSOwners(a.v)
        if o = "Dinakeri" || o = "Wraith Knight"
            return 1
    return 0
}
CSRuneSaw(wParam, *) {
    global CSRn, CSRnWho, CSBerserkTill
    if CSRnWho != YACurId
        CSRn := RNNew(), CSRnWho := YACurId
    if !RNSaw(CSRn, wParam - 1) || !CSRuneWant() || A_TickCount - YANewAt < 120000
        return 0
    if CSBerserkTill > A_TickCount && A_TickCount - CSRune.at < 7000
        return (CSRune.sure := true, 0)
    CSBerserkTill := A_TickCount + 25000 - 1500
    CSRune.ready := A_TickCount + 60000 - 1500, CSRune.at := A_TickCount, CSRune.sure := true
    SetTimer RLTP(CDTick), 33
    return 0
}
CSBerserkClick(till, secs) {
    global CSBerserkTill
    if !CSRuneWant() || CSRn.cur = 0 || A_TickCount - YANewAt < 120000
        return
    secs := secs > 25 ? secs : 60, till := till ? till : A_TickCount + secs * 1000
    CSBerserkTill := till - Round((secs - 25) * 1000), CSRune.ready := till, CSRune.at := A_TickCount, CSRune.sure := false
}
CSBerserkLeft(c, secsLeft) {
    if !c.HasOwnProp("skill") || c.skill.name != "Berserk Mode" || secsLeft <= 0
        return 0
    return Max(0, secsLeft - (c.secs - 25))
}
CSBerserkOn() => CSBerserkBurn() || CSRune.ready > A_TickCount
CSBerserkBurn() {
    if CSBerserkTill > A_TickCount
        return true
    for c in CDList
        if CSBerserkLeft(c, (c.until - A_TickCount) / 1000) > 0
            return true
    return false
}
CSBerserkDraw() {
    left := Max(0, (CSBerserkTill - A_TickCount) / 1000)
    for c in CDList
        left := Max(left, CSBerserkLeft(c, (c.until - A_TickCount) / 1000))
    global CSBerserkTill
    if !CSRune.sure && A_TickCount - CSRune.at > 5000 && CSRn.cur >= 0
        CSBerserkTill := 0, CSRune.ready := 0, CSRune.sure := true, left := 0
    if !CSRune.ov
        CSRune.ov := RLTOverlayNew(true), CSRune.ov2 := RLTOverlayNew(true)
    rest := left <= 0 && CSRune.ready > A_TickCount ? (CSRune.ready - A_TickCount) / 1000 : 0
    if left <= 0 && CSRune.ov.shown || !RLTOverlayNow
        RLTOverlayHide(CSRune.ov)
    if rest <= 0 && CSRune.ov2.shown || !RLTOverlayNow
        RLTOverlayHide(CSRune.ov2)
    if left <= 0 && rest <= 0 || !RLTOverlayNow
        return
    try WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
    catch
        return
    mx := cx + Integer(IniRead(RLTINI, "Cooldowns", "RuneX", 0)) + 20, my := cy + ch - Integer(IniRead(RLTINI, "Cooldowns", "RuneY", 35)) - 16
    if rest > 0 {
        bmp := BKReadyBmp(rest), RLTOverlayDraw(CSRune.ov2, bmp, mx - 12, my - 8, 1), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
        return
    }
    bmp := BKBerserkBmp(left), RLTOverlayDraw(CSRune.ov, bmp, mx - BK.cx, my - BK.cy, 1), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    return
}
