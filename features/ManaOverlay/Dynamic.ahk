; ============================================================================
;  Dynamic Mana Overlay  -  part of the Mana Overlay (RLTools.ahk includes this file after it).
;  For the spell in the selected hotbar slot (Spell Watch), shows its regular range (swords from the left)
;  and snap range (swords from the right, gold spark) on the game's mana bar, the spell's icon outside each pair's
;  hilts at the pair's middle, and between each pair a spinning book, replaced by a checkmark (it draws in) when
;  the mana is in range (user, 2026-11-30)
;  or the spell's icon (not in range). Not sure = nothing shown. Look only: never sends keys.
;  Needs: Mana overlay ON, the HOTBAR and MANA BAR setups, a taught spell. Selection Watching off = it follows
;  the hotbar keys you press instead of watching the screen (spells in hotbar slots only).
;  Design: docs/superpowers/specs/2026-11-29-dynamic-mana-overlay-design.md.
; ============================================================================
#Include %A_LineFile%\..\ManaLevel.ahk
#Include %A_LineFile%\..\DynLayout.ahk

global DMLastMana := -1, DMLastManaAt := 0
global DMWin := RLTOverlayNew()
global DMDrawn := ""                                 ; {px, x, y}: what this layer last drew
global DMStates := Map("reg", {frame: 0, outCount: 0}, "snap", {frame: 0, outCount: 0})
global DMBookFrame := 1, DMBookNext := 0, DMLastKey := "", DMLastSpell := ""
; bracket pictures (user, 2026-11-30): snap top / bottom, regular top / bottom. "" = the built-in art (snaps:
; arrows, regular: swords). Saved in [ManaOverlay], so mana presets hold them. Drawn at their own size, centred
; on the range line, their inner end where the built-in bracket's tip is; mirrored when the range is drawn on
; the other side (one range alone uses the right side). GIFs play (the General Overlay's player, BOAnim).
global DMBrKeys := ["SnapTop", "SnapBottom", "RegTop", "RegBottom"]
global DMBr := Map(), DMBrGen := 0
for k in DMBrKeys
    DMBr[k] := IniRead(RLTINI, "ManaOverlay", "Bracket" k, "")
DMBrKey(it) => (it.snap ? "Snap" : "Reg") (it.top ? "Top" : "Bottom")

; {file, w, h} for this bracket's own picture, or "" (none set, missing, or unreadable)
DMBrPic(key) {
    f := DMBr[key]
    if f = "" || !FileExist(f)
        return ""
    BOPicSize(f, &w, &h)
    return w && h ? {file: f, w: w, h: h} : ""
}

; draws it at x, y (canvas coordinates), mirrored left-right when asked; GIFs at their current frame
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

; the GIF frames showing now (part of the redraw key, so animated brackets move)
DMBrFrames() {
    k := ""
    for key in DMBrKeys
        if IsObject(p := DMBrPic(key)) && (a := BOAnim(p.file)).delays.Length > 1
            k .= BOGifFrame(a.delays, A_TickCount - BOAnimT0) ","
    return k
}

; the largest picture set, so the layer's canvas has room for it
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

; moving the dynamic parts (user, 2026-11-30): snap brackets, regular brackets, spell icons, book / checkmark,
; each by an offset in pixels. [ManaOverlay] Off<key> = dx,dy. Set in the builder (DYNAMIC PARTS: drag them on the
; canvas, or MOVE X / Y). The range fills stay on the range lines.
global DMOffKeys := [["SnapBr", "SNAP BRACKETS"], ["RegBr", "REGULAR BRACKETS"], ["Icon", "SPELL ICONS"], ["Mark", "BOOK / CHECKMARK"]]
global DMOff := Map()
for k in DMOffKeys {
    v := StrSplit(IniRead(RLTINI, "ManaOverlay", "Off" k[1], "0,0"), ",")
    DMOff[k[1]] := {dx: v.Length = 2 && IsNumber(v[1]) ? Number(v[1]) : 0, dy: v.Length = 2 && IsNumber(v[2]) ? Number(v[2]) : 0}
}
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
; where a (shifted) part draws, for the builder's mouse: {x, y, w, h}
DMPartRect(it) {
    if it.kind = "sword" {
        if IsObject(pic := DMBrPic(DMBrKey(it)))
            return {x: it.side = "L" ? it.x + SISwordLen(it.bladeLen) - pic.w : it.x, y: it.y - pic.h // 2, w: pic.w, h: pic.h}
        return {x: it.x, y: it.y - 4, w: SISwordLen(it.bladeLen), h: 9}
    }
    return {x: it.x, y: it.y, w: 16, h: 16}
}

; CUSTOMIZE > BRACKETS button: your own picture, or back to the built-in one
DMBracketMenu(key, x, y) {
    snap := SubStr(key, 1, 4) = "Snap"
    RLTDropdown(["CHOOSE PICTURE", "DEFAULT (" (snap ? "ARROW" : "SWORD") ")"], x, y, 200, DMBracketPick.Bind(key), "")
}

DMBracketPick(key, item) {
    if item = "CHOOSE PICTURE" {
        MOPanel.Opt("+OwnDialogs")                   ; the file box sits above the always-on-top panel
        name := RegExReplace(RegExReplace(key, "^Reg", "Regular"), "(Top|Bottom)$", " $1")
        f := FileSelect(1, MODir "\overlays", "Choose the " StrLower(name) " bracket picture"
            , "Images (*.png; *.gif; *.jpg; *.jpeg; *.bmp)")
        if f = ""
            return
        DMSetBracket(key, OBAdopt(f))                ; a copy in the overlay's own folder
    } else
        DMSetBracket(key, "")
    if DllCall("IsWindowVisible", "ptr", MOPanel.Hwnd)
        MORenderPanel()
}

global DMStatus := ""                                ; where it stops: shown in CUSTOMIZE, written to status.txt
SetTimer RLTP(DMTick), 50

DMHide(why := "") {
    if why != ""
        DMSetStatus(why)
    global DMDrawn := "", DMLastKey := "", DMLastSpell := ""
    DMCheckReset(DMStates)                           ; shown again later: the check draws in fresh
    if DMWin.shown
        RLTOverlayHide(DMWin)
}

; the status line, written to features\SpellWatch\status.txt when it changes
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

; (also run at once when the selection changes, SWDrawNow: never twice at the same time)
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
    if !MOEnabled || !RLTOverlayNow || MOEditing          ; works with Selection Watching off too (hotbar keys)
        return DMHide(!MOEnabled ? "Mana overlay is off." : MOEditing ? "Editing the overlay." : "")
    if MBEditing
        return DMHide("Placing the mana bar lines.")
    if OBDynHidden                                   ; the builder's eye on DYNAMIC PARTS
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
    if sel.name != DMLastSpell                       ; another spell: its check draws in fresh
        DMCheckReset(DMStates), DMLastSpell := sel.name
    global DMLastMana, DMLastManaAt
    mana := DMReadMana(bar)
    if mana >= 0                                     ; one bad read doesn't blink the ranges off (user, test run 9)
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
    if A_TickCount >= DMBookNext                     ; the open book hovers up and down (user, 2026-11-30)
        DMBookFrame := Mod(DMBookFrame, 16) + 1, DMBookNext := A_TickCount + 150
    seen := Map()
    for it in items
        if it.kind = "check" || it.kind = "book"
            it.frame := DMCheckFrame(DMStates[it.key], it.kind = "check"), seen[it.key] := 1
            , it.kind := it.frame > 0 ? "check" : "book"    ; the check holds through 1-2 out-of-range reads
    for k, st in DMStates
        if !seen.Has(k)
            st.frame := 0, st.outCount := 0
    key := sel.name "|" bar.x "," bar.y "," bar.w "," bar.h "|" DMBookFrame "|" DMBrGen "|" DMBrFrames()
    for it in items
        key .= "|" it.kind (it.HasProp("frame") ? it.frame : "") "@" it.x "," (it.HasProp("y") ? it.y : it.y1)
    if key = DMLastKey                               ; nothing changed: don't redraw
        return
    DMLastKey := key
    DMBrPad(&pw, &ph)                                ; room for your own bracket pictures
    ox := bar.x - 40 - pw, oy := bar.y - 20 - ph // 2
    bmp := RLTCanvas(bar.w + 110 + 2 * pw, bar.h + 40 + ph, &g, 0)
    DMDrawItems(g, items, ox, oy, sel.name, bar)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    RLTOverlayDraw(DMWin, bmp, ox, oy, 1)
    DMDrawn := {px: RLTBitmapPixels(bmp), x: ox, y: oy}
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}

; mana % under both of our layers (the screen copy includes them, docs/GAME-HUD.md)
DMReadMana(bar) {
    scr := RLTGrab(bar.x, bar.y, bar.w, bar.h)
    seen := RLTGrabSeesOverlays()                    ; checked once (a 0.1 s magenta square top-left), then cached
    ov := seen && MOWin.shown && IsObject(MODrawn) ? MODrawn : ""
    dm := seen && DMWin.shown && IsObject(DMDrawn) ? DMDrawn : ""
    return MRReadBar(scr, ov ? ov.px : "", ov ? ov.x - bar.x : 0, ov ? ov.y - bar.y : 0
        , dm ? dm.px : "", dm ? dm.x - bar.x : 0, dm ? dm.y - bar.y : 0)
}

; draws DMLayout items, shifted by (ox, oy): spines, swords, then checkmarks / icons, then the book
DMDrawItems(g, items, ox, oy, name, bar := "") {
    OBDrawFills(g, items, bar, ox, oy)               ; the builder's dynamic range fills, under everything
    DMShift(items)                                   ; then each part where you moved it
    for it in items
        if it.kind = "spine"
            SISpine(g, it.x - ox, it.y1 - oy, it.y2 - oy, 1)
    topSnap := ""
    for it in items
        if it.kind = "sword" {
            if IsObject(pic := DMBrPic(DMBrKey(it))) {                                      ; your own picture
                px := it.side = "L" ? it.x + SISwordLen(it.bladeLen) - pic.w : it.x
                DMBrDraw(g, pic, px - ox, it.y - pic.h // 2 - oy, it.side != (it.snap ? "L" : "R"))
                continue
            }
            if it.snap                               ; snaps: arrows (user, 2026-11-30)
                SIArrow(g, it.x - ox, it.y - 4 - oy, it.bladeLen, it.side = "L", 1)
            else
                SISword(g, it.x - ox, it.y - 4 - oy, it.bladeLen, it.side = "L", 1)
            if it.snap && (!IsObject(topSnap) || it.y < topSnap.y)
                topSnap := it
        }
    if IsObject(topSnap) && topSnap.top               ; gold spark above the snap pair's top hilt (built-in art only)
        RLPixelArt(g, SISpark, topSnap.x + SISwordLen(topSnap.bladeLen) - 7 - ox, topSnap.y - 10 - oy, 1, SIPal)
    for it in items
        if it.kind = "check"
            SICheck(g, it.x + 1 - ox, it.y + 2 - oy, 1, Max(1, it.HasProp("frame") ? it.frame : 4))
        else if it.kind = "icon"
            SIDraw(g, name, it.x - ox, it.y - oy, 1, it.snap)
        else if it.kind = "book"                     ; the open book, 13 x 9 in the 16 px cell, hovering +-2 px
            SIBook(g, it.x + 1 - ox, it.y + 3 - oy + Round(2 * Sin(DMBookFrame * 3.14159 / 8)), 1, 1)
}
