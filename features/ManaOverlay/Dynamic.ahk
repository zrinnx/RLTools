#Include %A_LineFile%\..\ManaLevel.ahk
#Include %A_LineFile%\..\DynLayout.ahk

global DMLastMana := -1, DMLastManaAt := 0
global DMWin := RLTOverlayNew()
global DMDrawn := ""
global DMStates := Map("reg", {frame: 0, outCount: 0}, "snap", {frame: 0, outCount: 0})
global DMBookFrame := 1, DMBookNext := 0, DMLastKey := "", DMLastSpell := ""
global DMBrKeys := ["SnapTop", "SnapBottom", "RegTop", "RegBottom"]
global DMBr := Map(), DMBrGen := 0
global DMOff := Map()
DMReread()
DMReread() {
    global DMBrGen, DMLastKey := ""
    for k in DMBrKeys
        DMBr[k] := IniRead(RLTINI, "ManaOverlay", "Bracket" k, "")
    for k in ["SnapBr", "RegBr", "Icon", "Mark"] {
        v := StrSplit(IniRead(RLTINI, "ManaOverlay", "Off" k, "0,0"), ",")
        DMOff[k] := {dx: v.Length = 2 && IsNumber(v[1]) ? Number(v[1]) : 0, dy: v.Length = 2 && IsNumber(v[2]) ? Number(v[2]) : 0}
    }
    DMBrGen += 1
}
DMBrKey(it) => (it.snap ? "Snap" : "Reg") (it.top ? "Top" : "Bottom")

DMBrPic(key) {
    f := DMBr[key]
    if f = "" || !FileExist(f)
        return ""
    BOPicSize(f, &w, &h)
    return w && h ? {file: f, w: w, h: h} : ""
}

DMBrDraw(g, pic, x, y, mirror) {
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5)
    if !mirror
        return BODrawPic(g, pic.file, x, y, pic.w, pic.h)
    st := 0
    DllCall("gdiplus\GdipSaveGraphics", "ptr", g, "uint*", &st)
    DllCall("gdiplus\GdipTranslateWorldTransform", "ptr", g, "float", x + pic.w, "float", 0, "int", 0)
    DllCall("gdiplus\GdipScaleWorldTransform", "ptr", g, "float", -1, "float", 1, "int", 0)
    BODrawPic(g, pic.file, 0, y, pic.w, pic.h)
    DllCall("gdiplus\GdipRestoreGraphics", "ptr", g, "uint", st)
}

DMBrFrames() {
    k := ""
    for key in DMBrKeys
        if IsObject(p := DMBrPic(key)) && (a := BOAnim(p.file)).delays.Length > 1
            k .= BOGifFrame(a.delays, A_TickCount - BOAnimT0) ","
    return k
}

DMBrPad(&pw, &ph) {
    pw := 0, ph := 0
    for k in DMBrKeys
        if IsObject(p := DMBrPic(k))
            pw := Max(pw, p.w), ph := Max(ph, p.h)
}

DMSetBracket(key, file) {
    global DMBrGen, DMLastKey := ""
    DMBr[key] := file
    IniWrite file, RLTINI, "ManaOverlay", "Bracket" key
    DMBrGen += 1
}

global DMOffKeys := [["SnapBr", "SNAP BRACKETS"], ["RegBr", "REGULAR BRACKETS"], ["Icon", "SPELL ICONS"], ["Mark", "BOOK / CHECKMARK"]]

DMPartKey(it) => it.kind = "sword" ? (it.snap ? "SnapBr" : "RegBr") : it.kind = "icon" ? "Icon"
    : it.kind = "check" || it.kind = "book" ? "Mark" : ""
DMShift(items) {
    for it in items
        if (k := DMPartKey(it)) != "" && DMOff.Has(k)
            it.x += DMOff[k].dx, it.y += DMOff[k].dy
}
DMSetOff(k, dx, dy, save := true) {
    global DMLastKey := ""
    DMOff[k] := {dx: Round(dx), dy: Round(dy)}
    if save
        IniWrite Round(dx) "," Round(dy), RLTINI, "ManaOverlay", "Off" k
}
DMPartRect(it) {
    if it.kind = "sword" {
        if IsObject(pic := DMBrPic(DMBrKey(it)))
            return {x: it.side = "L" ? it.x + SISwordLen(it.bladeLen) - pic.w : it.x, y: it.y - pic.h // 2, w: pic.w, h: pic.h}
        return {x: it.x, y: it.y - 4, w: SISwordLen(it.bladeLen), h: 9}
    }
    return {x: it.x, y: it.y, w: 16, h: 16}
}

DMBracketMenu(key, x, y) {
    snap := SubStr(key, 1, 4) = "Snap"
    RLTDropdown(["CHOOSE PICTURE", "DEFAULT (" (snap ? "ARROW" : "SWORD") ")"], x, y, 200, DMBracketPick.Bind(key), "")
}

DMBracketPick(key, item) {
    if item = "CHOOSE PICTURE" {
        MOPanel.Opt("+OwnDialogs")
        name := RegExReplace(RegExReplace(key, "^Reg", "Regular"), "(Top|Bottom)$", " $1")
        f := FileSelect(1, MODir "\overlays", "Choose the " StrLower(name) " bracket picture"
            , "Images (*.png; *.gif; *.jpg; *.jpeg; *.bmp)")
        if f = ""
            return
        DMSetBracket(key, OBAdopt(f))
    } else
        DMSetBracket(key, "")
    if DllCall("IsWindowVisible", "ptr", MOPanel.Hwnd)
        MORenderPanel()
}

global DMStatus := MOEnabled ? "" : "Mana overlay is off."
RLTRun("ManaOverlay ranges", DMTick, 50, () => MOEnabled, true)

DMHide(why := "") {
    if why != ""
        DMSetStatus(why)
    global DMDrawn := "", DMLastKey := "", DMLastSpell := ""
    DMCheckReset(DMStates)
    if DMWin.shown
        RLTOverlayHide(DMWin)
}

DMSetStatus(s) {
    global DMStatus
    if s = DMStatus
        return
    DMStatus := s
    try {
        f := FileOpen(SWDir "\status.txt", "w", "UTF-8")
        f.Write(FormatTime(, "HH:mm:ss") "  " s)
        f.Close()
    }
    if DllCall("IsWindowVisible", "ptr", MOPanel.Hwnd)
        SetTimer RLTP(MORenderPanel), -1
}

DMTick() {
    static busy := false
    if busy
        return
    busy := true
    try DMTickNow()
    finally busy := false
}
DMTickNow() {
    global DMBookFrame, DMBookNext, DMLastKey, DMDrawn, DMLastSpell
    if !MOEnabled || !RLTOverlayNow || MOEditing
        return DMHide(!MOEnabled ? "Mana overlay is off." : MOEditing ? "Editing the overlay." : "")
    if MBEditing
        return DMHide("Placing the mana bar lines.")
    if OBDynHidden
        return DMHide("Dynamic parts are hidden (Mana Overlay Builder).")
    bar := SWBox("ManaBar")
    if !IsObject(SWBox("Hotbar"))
        return DMHide("HOTBAR isn't set up for this window size.")
    if !IsObject(bar)
        return DMHide("MANA BAR isn't set up for this window size.")
    if !SWTaught.Count
        return DMHide("No spells taught yet.")
    sel := SWSelected()
    if !IsObject(sel)
        return DMHide((SWCurSlot() = "" ? (SWOn() ? "No selected (cream) slot found (hotbar or inventory)." : "Press a hotbar key to pick a slot.")
            : SWSelectedIsPotion() ? SWSelectedPotion() " (potion) in " SWWhere() "."
            : "In " SWWhere() ": no taught spell or potion recognised there.") SWTimingText())
    if sel.name != DMLastSpell
        DMCheckReset(DMStates), DMLastSpell := sel.name
    global DMLastMana, DMLastManaAt
    mana := DMReadMana(bar)
    if mana >= 0
        DMLastMana := mana, DMLastManaAt := A_TickCount
    else if A_TickCount - DMLastManaAt < 400
        mana := DMLastMana
    if mana < 0
        return DMHide(sel.name " in " SWWhere() ": the mana bar can't be read.")
    DMSetStatus(sel.name " in " SWWhere() " · mana " mana " %" SWTimingText())
    try WinGetClientPos &wcx, , , , "ahk_group Roblox"
    catch
        wcx := -100000
    items := DMLayout(bar, mana, sel.sp, sel.hasSnap, wcx)
    if !items.Length
        return DMHide(sel.name " has no range to show.")
    if A_TickCount >= DMBookNext
        DMBookFrame := Mod(DMBookFrame, 16) + 1, DMBookNext := A_TickCount + 150
    seen := Map()
    for it in items
        if it.kind = "check" || it.kind = "book"
            it.frame := DMCheckFrame(DMStates[it.key], it.kind = "check"), seen[it.key] := 1
            , it.kind := it.frame > 0 ? "check" : "book"
    for k, st in DMStates
        if !seen.Has(k)
            st.frame := 0, st.outCount := 0
    key := sel.name "|" bar.x "," bar.y "," bar.w "," bar.h "|" DMBookFrame "|" DMBrGen "|" DMBrFrames()
    for it in items
        key .= "|" it.kind (it.HasProp("frame") ? it.frame : "") "@" it.x "," (it.HasProp("y") ? it.y : it.y1)
    if key = DMLastKey
        return
    DMLastKey := key
    DMBrPad(&pw, &ph)
    ox := bar.x - 40 - pw, oy := bar.y - 20 - ph // 2
    bmp := RLTCanvas(bar.w + 110 + 2 * pw, bar.h + 40 + ph, &g, 0)
    DMDrawItems(g, items, ox, oy, sel.name, bar)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    RLTOverlayDraw(DMWin, bmp, ox, oy, 1)
    DMDrawn := {px: RLTBitmapPixels(bmp), x: ox, y: oy}
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}

DMReadMana(bar) {
    if IsObject(scr := EYGrab(bar.x, bar.y, bar.w, bar.h))
        return MRReadBar(scr, "", 0, 0, "", 0, 0)
    scr := RLTGrabScreen(bar.x, bar.y, bar.w, bar.h)
    seen := RLTGrabSeesOverlays()
    ov := seen && MOWin.shown && IsObject(MODrawn) ? MODrawn : ""
    dm := seen && DMWin.shown && IsObject(DMDrawn) ? DMDrawn : ""
    return MRReadBar(scr, ov ? ov.px : "", ov ? ov.x - bar.x : 0, ov ? ov.y - bar.y : 0
        , dm ? dm.px : "", dm ? dm.x - bar.x : 0, dm ? dm.y - bar.y : 0)
}

DMDrawItems(g, items, ox, oy, name, bar := "") {
    OBDrawFills(g, items, bar, ox, oy)
    DMShift(items)
    for it in items
        if it.kind = "spine"
            SISpine(g, it.x - ox, it.y1 - oy, it.y2 - oy, 1)
    topSnap := ""
    for it in items
        if it.kind = "sword" {
            if IsObject(pic := DMBrPic(DMBrKey(it))) {
                px := it.side = "L" ? it.x + SISwordLen(it.bladeLen) - pic.w : it.x
                DMBrDraw(g, pic, px - ox, it.y - pic.h // 2 - oy, it.side != (it.snap ? "L" : "R"))
                continue
            }
            if it.snap
                SIArrow(g, it.x - ox, it.y - 4 - oy, it.bladeLen, it.side = "L", 1)
            else
                SISword(g, it.x - ox, it.y - 4 - oy, it.bladeLen, it.side = "L", 1)
            if it.snap && (!IsObject(topSnap) || it.y < topSnap.y)
                topSnap := it
        }
    if IsObject(topSnap) && topSnap.top
        RLPixelArt(g, SISpark, topSnap.x + SISwordLen(topSnap.bladeLen) - 7 - ox, topSnap.y - 10 - oy, 1, SIPal)
    for it in items
        if it.kind = "check"
            SICheck(g, it.x + 1 - ox, it.y + 2 - oy, 1, Max(1, it.HasProp("frame") ? it.frame : 4))
        else if it.kind = "icon"
            SIDraw(g, name, it.x - ox, it.y - oy, 1, it.snap)
        else if it.kind = "book"
            SIBook(g, it.x + 1 - ox, it.y + 3 - oy + Round(2 * Sin(DMBookFrame * 3.14159 / 8)), 1, 1)
}
