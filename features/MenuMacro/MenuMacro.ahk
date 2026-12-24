
global MMDir := RegExReplace(A_LineFile, "\\[^\\]+$")
global MMCombatPng := MMDir "\combat.png"
global MMEnabled := IniRead(RLTINI, "Features", "MenuMacro", 0) = 1
global MMWaiting := false, MMGoneSince := 0, MMDots := 0
global MMGoneMs := 120
global MMAt := MMAtLoad()
MMAtLoad() => (p := StrSplit(IniRead(RLTINI, "MenuMacro", "At", ""), ",")).Length = 4 ? [Integer(p[1]), Integer(p[2]), Integer(p[3]), Integer(p[4])] : ""

global MMBtnY := 78
global MMDot := RLTOverlayNew()

MMIsOn() => MMEnabled
MMOn() {
    global MMEnabled := true
}
MMOff() {
    global MMEnabled := false
    MMStopWaiting()
}

MMPress() {
    if !MMEnabled || RLTSuspended
        return
    if MMWaiting
        return MMStopWaiting()
    if MMInCombat()
        return MMStartWaiting()
    MMOpenMenu()
}

MMOpenMenu(retry := true) {
    if !RLTCanAct()
        return
    Send "{vkDC}"
    Sleep retry ? 35 : 90
    Send "{Enter}"
    Sleep retry ? 60 : 120
    Send "{vkDC}"
    if retry
        MMCheckStart()
}

global MMCheckUntil := 0
MMCheckStart() {
    global MMCheckUntil := A_TickCount + 1500
    SetTimer RLTP(MMCheck), 200
}

MMCheck() {
    if !MMEnabled || !RLTMenuButtonSeen() {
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
        MMStopWaiting()
        MMOpenMenu()
    }
}

MMInCombatNow() {
    static at := -10000, was := false
    if A_TickCount - at > 800
        at := A_TickCount, was := MMInCombat()
    return was
}
MMInCombat() {
    static wideAt := -10000
    if !FileExist(MMCombatPng)
        return false
    try WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
    catch
        return false
    global MMAt
    try {
        if IsObject(MMAt) && ImageSearch(&fx, &fy, wx + MMAt[1] - 3, wy + MMAt[2] - 3, wx + MMAt[1] + MMAt[3] + 3, wy + MMAt[2] + MMAt[4] + 3, "*60 *TransFF00FF " MMCombatPng)
            return MMReally(fx, fy)
        if IsObject(MMAt) && A_TickCount - wideAt < 5000
            return false
        wideAt := A_TickCount
        if !ImageSearch(&fx, &fy, wx + ww // 5, wy, wx + ww * 4 // 5, wy + wh * 3 // 10, "*60 *TransFF00FF " MMCombatPng)
            return false
        if !MMReally(fx, fy)
            return false
        if b := RLTLoadImage(MMCombatPng) {
            iw := ih := 0
            DllCall("gdiplus\GdipGetImageWidth", "ptr", b, "uint*", &iw), DllCall("gdiplus\GdipGetImageHeight", "ptr", b, "uint*", &ih)
            DllCall("gdiplus\GdipDisposeImage", "ptr", b), MMAt := [fx - wx, fy - wy, iw, ih]
            IniWrite(MMAt[1] "," MMAt[2] "," MMAt[3] "," MMAt[4], RLTINI, "MenuMacro", "At")
        }
        return true
    } catch
        return false
}

MMReally(fx, fy) {
    if !IsObject(c := MMCore())
        return true
    try return ImageSearch(&cx, &cy, fx - 1, fy - 1, fx + c.w + 1, fy + c.h + 1, "*16 *TransFF00FF " c.file)
    return true
}
MMCore() {
    static at := "", core := ""
    try key := FileGetTime(MMCombatPng) FileGetSize(MMCombatPng)
    catch
        return ""
    if key == at
        return core
    at := key, core := "", file := A_Temp "\rltools-combat-core.png"
    if !(b := RLTLoadImage(MMCombatPng))
        return ""
    iw := ih := 0, n := Map()
    DllCall("gdiplus\GdipGetImageWidth", "ptr", b, "uint*", &iw), DllCall("gdiplus\GdipGetImageHeight", "ptr", b, "uint*", &ih)
    px := []
    loop ih {
        yy := A_Index - 1
        loop iw {
            c := 0, DllCall("gdiplus\GdipBitmapGetPixel", "ptr", b, "int", A_Index - 1, "int", yy, "uint*", &c), c &= 0xFFFFFF, px.Push(c)
            if c != 0xFF00FF
                n[c] := n.Get(c, 0) + 1
        }
    }
    top := MMMost(n), kept := 0
    for i, c in px {
        if top != "" && MMNear(c, top, 10) {
            kept++
            continue
        }
        DllCall("gdiplus\GdipBitmapSetPixel", "ptr", b, "int", Mod(i - 1, iw), "int", (i - 1) // iw, "uint", 0xFFFF00FF)
    }
    clsid := Buffer(16), DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    ok := kept >= 20 && !DllCall("gdiplus\GdipSaveImageToFile", "ptr", b, "wstr", file, "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    return core := ok ? {file: file, w: iw, h: ih} : ""
}
MMMost(n) {
    top := "", most := 0
    for c, k in n
        if k > most
            top := c, most := k
    return top
}
MMNear(a, b, d) => Abs((a >> 16 & 255) - (b >> 16 & 255)) <= d && Abs((a >> 8 & 255) - (b >> 8 & 255)) <= d && Abs((a & 255) - (b & 255)) <= d

MMAnimate() {
    global MMDots := Mod(MMDots, 3) + 1
    if !RLTOverlayNow {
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

MMDrawDots(g, n) {
    loop n {
        x := 1 + (A_Index - 1) * 10
        RLChamfer(g, x, 1, 8, 8, 2, RL.dark)
        RLChamfer(g, x + 1, 2, 6, 6, 1, RL.copper)
        RLChamfer(g, x + 2, 3, 4, 4, 0, RL.fill)
        RLChamfer(g, x + 2, 3, 4, 1, 0, RL.shadeTop)
    }
}

MMSetup() {
    RLTPickBox("Menu Macro: get into combat so IN DANGER shows, then box the yellow IN DANGER text", MMSetCombat)
}

MMSetCombat(x, y, w, h) {
    global MMAt := ""
    IniDelete RLTINI, "MenuMacro", "At"
    if MMSaveYellow(x, y, w, h, MMCombatPng)
        IniWrite(1, RLTINI, "MenuMacro", "Taught"), ToolTip("Menu Macro is set up.", x, y + h + 8)
    else
        ToolTip "No yellow text in that box. Try again from SET UP.", x, y + h + 8
    SetTimer () => ToolTip(), -2500
}

MMTaught() => IniRead(RLTINI, "MenuMacro", "Taught", 0) = 1
MMSaveYellow(x, y, w, h, file) => RLTSaveMask(x, y, w, h, file, MMIsYellow)

MMIsYellow(r, g, b) => r > 170 && g > 150 && b < 150 && r - b > 70 && Abs(r - g) < 60
