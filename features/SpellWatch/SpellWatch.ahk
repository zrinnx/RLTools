; ============================================================================
;  Spell Watch  -  Selection Watching for RLTools (RLTools.ahk includes this file). Gaia only.
;  Knows which hotbar slot is selected and which taught spell is in it, for the Dynamic Mana Overlay (and,
;  later, the potion and snap spell cooldowns). Settings > Options "Selection Watching":
;    ON   watches the screen for the cream selected slot (keys, clicks, scrolling all count). Cooldowns use it.
;    OFF  no screen watching of the selection: follows the hotbar keys you press (1-0, -, =; the same key again
;         puts it away). The spell ranges still work, only for spells in hotbar slots (user, 2026-11-29).
;  Setups (in the mana overlay's CUSTOMIZE panel, each F1-armed like the others):
;    HOTBAR       box the 12 hotbar slots. Saved per Roblox window size.
;    MANA BAR     drag a TOP and a BOTTOM line onto the game's mana bar, DONE (BarEdit.ahk). Per window size.
;    TEACH SPELL  the spell list (taught ones checked): click the spell, select its slot (it turns cream),
;                 F1, box that slot. Its picture is found in whichever slot you select later. Spells with a
;                 snap show both ranges. Right-click a checked spell to forget it.
;  POTIONS (Cd indicators row, not here): the same picker with the Alchemist's potions (recipes.ini), for
;  the potion cooldown. Pictures in taught\potions\<Name>.png.
;  Files: spells.ini (ranges), taught\<Name>.png, [SpellWatch] in RLTools' settings.ini (On, Taught_<Name>,
;  Hotbar_WxH, ManaBar_WxH). Design: docs/superpowers/specs/2026-11-29-dynamic-mana-overlay-design.md.
; ============================================================================
#Include %A_LineFile%\..\SlotLogic.ahk
#Include %A_LineFile%\..\ShapeMatch.ahk
#Include %A_LineFile%\..\BarEdit.ahk

global SWDir := RegExReplace(A_LineFile, "\\[^\\]+$")
global SWSpells := SPLoad(SWDir "\spells.ini")
global SWEnabled := IniRead(RLTINI, "SpellWatch", "On", 1) = 1
SWTrimAllTaught()
global SWTaught := SWLoadTaught()                    ; Name -> has snap (true/false)
global SWCur := "", SWSlot := 0, SWNextLook := 0, SWSeen := Map()           ; SWSeen: slot looks -> spell (SWLookKey)
global SWSelId := "", SWKeyCleared := false, SWInvSeenAt := 0   ; the selection's id ("3" or "i<x>,<y>"); see SWTick
global SWKeySel := 0                                 ; Selection Watching off: the slot from the keys pressed
global SWNewPic := SWDir "\taught\_new.png"
DirCreate SWDir "\taught\potions"
global SWPotionPics := SWLoadPotions(), SWPotionSel := ""      ; potion pictures; the selected slot's potion
; LOW (as before): look 10x a second, check the selected slot again every 1 s. HIGH (user, 2026-11-30): 20x a
; second, and a selected slot with no taught spell found is checked again every 150 ms (500 ms once found), so a
; spell caught mid-animation or under the cursor shows up without re-selecting it.
; ULTRA (user, 2026-12-04): as fast as AutoHotkey's timers go (~60x a second), the selected slot checked again
; every 30 ms (100 ms once found): nearly instant, for dynamic ranges. SWSpeed: 0 LOW, 1 HIGH, 2 ULTRA.
global SWSpeed := Integer(IniRead(RLTINI, "SpellWatch", "Speed", IniRead(RLTINI, "SpellWatch", "High", 0)))
SWSpeed := SWSpeed >= 0 && SWSpeed <= 2 ? SWSpeed : 0
global SWHigh := SWSpeed >= 1
SWGetSpeed() => SWSpeed
SWSetSpeed(n) {
    global SWSpeed := Mod(n, 3), SWHigh := SWSpeed >= 1, SWNextLook := 0
    IniWrite SWSpeed, RLTINI, "SpellWatch", "Speed"
    SetTimer SWTick, SWTickMs()
}
SWTickMs() => [100, 50, 16][SWSpeed + 1]
SWLookAgainMs(found) => SWSpeed = 0 ? 1000 : SWSpeed = 1 ? (found ? 500 : 150) : (found ? 100 : 30)
SetTimer SWTick, SWTickMs()
SWKeysInit()

; the hotbar keys, only while Roblox is active and you're not typing; the key still goes to the game
SWKeysInit() {
    HotIf RLTHIAct
    for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "="]
        Hotkey "~" k, SWKeyPressed
    HotIf
}
SWKeyPressed(hk) {
    global SWKeySel := SWKeyNext(SWKeySel, SWKeySlot(SubStr(hk, 2))), SWKeyCleared := true
    try CDPotionKeyPressed()                         ; a hotbar key during a potion drink cancels it
}

SWOn() => SWEnabled
SWGetOn() => SWEnabled
SWSetOn(on) {
    global SWEnabled := on, SWCur := "", SWKeySel := 0
    IniWrite on ? 1 : 0, RLTINI, "SpellWatch", "On"
}

; the selected spell: {name, sp, hasSnap}, or "" when not known (works with Selection Watching on or off)
SWSelected() => SWCur
SWSnapHave(name) => (s := IniRead(RLTINI, "SpellWatch", "Snaps", "")) != "-" && PRSnapOn(s, name)
SWCurSlot() => SWSelId                          ; "" = nothing selected (or not known); else an id for it
SWWhere() => SubStr(SWSelId, 1, 1) = "i" ? "the inventory" : "slot " SWSlot
SWInvOpen() => A_TickCount - SWInvSeenAt < 400          ; a cream inventory slot was just seen
SWInvAreaNow() {
    hb := SWBox("Hotbar")
    return IsObject(hb) ? SWInvArea(hb) : ""
}
SWSelectedIsPotion() => SWPotionSel != ""
SWSelectedPotion() => SWPotionSel                    ; its name, or ""

; taught potion pictures: Map(name -> file), case-insensitive
SWLoadPotions() {
    pics := Map()
    pics.CaseSense := "Off"
    ; a potion can have several pictures: <Name>.png, <Name>~2.png, ... (one per place it was taught from: the
    ; hotbar and the inventory can look a little different; user, test run 10: a hotbar potion wasn't seen)
    loop files SWDir "\taught\potions\*.png" {
        nm := RegExReplace(SubStr(A_LoopFileName, 1, -4), "~\d+$")
        if !pics.Has(nm)
            pics[nm] := []
        pics[nm].Push(A_LoopFileFullPath)
    }
    return pics
}

SWLoadTaught() {
    t := Map()
    try body := IniRead(RLTINI, "SpellWatch")
    catch
        return t
    for line in StrSplit(body, "`n", "`r")
        if RegExMatch(line, "^Taught_(.+)=([01])$", &m) && FileExist(SWDir "\taught\" m[1] ".png")
            t[m[1]] := SWSpells.Has(StrLower(m[1])) && IsObject(SWSpells[StrLower(m[1])].snap)
    return t
}

; ------------------------------------------------------------------ boxes (per window size)
SWClient(&cx, &cy, &cw, &ch) {
    try {
        WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
        return cw > 100 && ch > 100
    }
    return false
}

; the game's mana bar in a cw x ch client (client coordinates): as saved, else worked out (RLTManaBarRule)
SWManaBarAt(cw, ch) {
    b := RLTBoxFromIni(SWIniText(), "ManaBar", cw, ch, "manabar")
    if !IsObject(b)
        return RLTManaBarRule(ch)
    if RegExMatch(SWIniText(), "m)^ManaBarXW=(-?\d+),(\d+)", &m)
        b.x := Integer(m[1]), b.w := Integer(m[2])
    return b
}

; the saved box on screen right now ({x, y, w, h}), or ""
SWBox(prefix) {
    if !SWClient(&cx, &cy, &cw, &ch)
        return ""
    b := RLTBoxFromIni(SWIniText(), prefix, cw, ch, prefix = "Hotbar" ? "bottom" : prefix = "ManaBar" ? "manabar" : "scale")
    ; the mana bar never changes width (user, 2026-12-04): one left edge and width for every window size
    if IsObject(b) && prefix = "ManaBar" && RegExMatch(SWIniText(), "m)^ManaBarXW=(-?\d+),(\d+)", &m)
        b.x := Integer(m[1]), b.w := Integer(m[2])
    return IsObject(b) ? {x: cx + b.x, y: cy + b.y, w: b.w, h: b.h} : ""
}

; [SpellWatch] section text, read from disk at most once a second (the timers ask 30 times a second)
SWIniText(refresh := false) {
    static text := "", next := 0
    if refresh || A_TickCount >= next {
        try text := IniRead(RLTINI, "SpellWatch")
        catch
            text := ""
        next := A_TickCount + 1000
    }
    return text
}

SWSaveBox(prefix, x, y, w, h) {
    if !SWClient(&cx, &cy, &cw, &ch)
        return false
    IniWrite (x - cx) "," (y - cy) "," w "," h, RLTINI, "SpellWatch", prefix "_" cw "x" ch
    if prefix = "ManaBar"                            ; the bar's left edge and width are the same at every size
        IniWrite (x - cx) "," w, RLTINI, "SpellWatch", "ManaBarXW"
    SWIniText(true)
    return true
}

; HOTBAR: FIND IT (the hotbar never scales: bottom centre, RLTHotbarRule) or BOX IT BY HAND (2026-12-04)
SWHotbarAsk() {
    MouseGetPos &mx, &my
    RLTDropdown(["FIND IT (AUTOMATIC)", "BOX IT BY HAND"], mx, my, 220, (it) => InStr(it, "FIND") ? SWFindHotbar() : (SWPicker.Hide(), SWSetupHotbar()))
}
SWFindHotbar() {
    if !SWClient(&cx, &cy, &cw, &ch)
        return SWSaved(false, "", 0, 0)
    b := RLTHotbarRule(cw, ch)
    SWSaved(SWSaveBox("Hotbar", cx + b.x, cy + b.y, b.w, b.h), "Hotbar found and saved for " cw "x" ch ".", cx + b.x, cy + b.y - 40)
}
SWSetupHotbar() => RLTPickBox("Hotbar: box all 12 slots, from slot 1's left edge to slot 12's right edge"
    , (x, y, w, h) => SWSaved(SWSaveBox("Hotbar", x, y, w, h), "Hotbar set up.", x, y + h))

SWSaved(ok, msg, x, y) {
    ToolTip ok ? msg : "Roblox isn't open. Try again from CUSTOMIZE.", x, y + 8
    SetTimer () => ToolTip(), -2500
    try MORenderPanel()
}

; ------------------------------------------------------------------ watching
SWTick() {
    global SWCur, SWSlot, SWNextLook
    global SWPotionSel
    global SWSelId, SWKeyCleared, SWInvSeenAt
    if IsSet(RLTScrolledAt) && A_TickCount - RLTScrolledAt < 250        ; the menu is being scrolled
        return
    if SABusy() || !RLTOverlayNow || !SWTaught.Count && !SWPotionPics.Count {
        SWCur := "", SWSlot := 0, SWPotionSel := "", SWSelId := ""
        return
    }
    hb := SWBox("Hotbar")
    if !IsObject(hb) {
        SWCur := ""
        return
    }
    rects := SWSlotRects(hb.x, hb.y, hb.w, hb.h)
    if !SWEnabled {                                  ; off: the slot from the keys, no screen watching
        if SWKeySel != SWSlot || A_TickCount >= SWNextLook
            SWSlot := SWKeySel, SWNextLook := A_TickCount + 1000, SWCur := SWKeySel ? SWRecognise(rects[SWKeySel]) : ""
            , SWPotionSel := SWKeySel && SWCur = "" ? SWIsPotion(rects[SWKeySel]) : "", SWSelId := SWKeySel ? SWKeySel "" : ""
        return
    }
    gr := RLTGrab(hb.x, hb.y, hb.w, hb.h)
    Shares(list) {
        s := []
        for r in list {                              ; a 6x6 grid inside each slot
            pts := []
            loop 6 {
                px := r.x - hb.x + Round(r.w * A_Index / 7)
                loop 6
                    pts.Push(RLTGrabPix(gr, Max(0, Min(gr.w - 1, px)), Min(gr.h - 1, Round(r.h * A_Index / 7))))
            }
            s.Push(SWCreamShare(pts))
        }
        return s
    }
    odd := SWSlotRects(hb.x, hb.y, hb.w, hb.h, true)
    pick := SWPickGrid(Shares(rects), Shares(odd)), slot := pick[2]
    if pick[1]                                       ; an odd number of items: the slots are half a slot over
        rects := odd
    ; no hotbar slot: a cream slot in the open inventory (the same look, user's screenshot 2026-11-30)
    invKey := "", invRect := ""
    if !slot && SWFindInvSlot(hb, &invRect)
        invKey := "i" invRect.x // 8 "," invRect.y // 8, SWInvSeenAt := A_TickCount
    switch SWWhich(slot, invKey, SWKeyCleared) {
        case "hot":
            id := (pick[1] ? "h" : "") slot, rect := rects[slot], SWKeyCleared := false
        case "inv":
            id := invKey, rect := invRect, SWKeyCleared := false
        case "keep":                                 ; inventory closed: the last item is still equipped
            return
        default:
            SWSlot := 0, SWSelId := "", SWCur := "", SWPotionSel := ""
            return
    }
    if id != SWSelId || A_TickCount >= SWNextLook {
        SWSlot := slot, SWSelId := id
        ; each picture search waits for a screen frame, one per taught spell: on a slower PC that kept RLTools busy all the
        ; time (Windows 10, 2026-12-09: spells seen late, unselecting seen late, the menu slow). So a slot that looks the
        ; same as before (one copy, compared) gets the same answer; a miss is looked for again after 1 s.
        k := SWLookKey(rect), seen := k != "" && SWSeen.Has(k) ? SWSeen[k] : ""
        if IsObject(seen) && (seen.found || A_TickCount - seen.t < 1000)
            SWCur := seen.cur, SWPotionSel := seen.pot
        else {
            SWCur := SWRecognise(rect)
            SWPotionSel := SWCur = "" ? SWIsPotion(rect) : ""
            if SWCur = "" && SWPotionSel = ""
                SWSaveMiss(rect)
            if k != "" {
                if SWSeen.Count > 300
                    SWSeen.Clear()
                SWSeen[k] := {cur: SWCur, pot: SWPotionSel, found: SWCur != "" || SWPotionSel != "", t: A_TickCount}
            }
        }
        SWNextLook := A_TickCount + SWLookAgainMs(SWCur != "" || SWPotionSel != "")
    }
}

; what the middle of a slot looks like (its card and name: no scenery), as a number, with what's taught; "" = can't tell
SWLookKey(r) {
    if r.w < 30 || r.h < 40
        return ""
    gr := RLTGrab(r.x + 10, r.y + 20, r.w - 20, r.h - 35)
    return SWTaught.Count "|" SWPotionPics.Count "|" SWSnapsText() "|" DllCall("ntdll\RtlComputeCrc32", "uint", 0, "ptr", gr.buf, "uint", gr.buf.Size, "uint")
}
SWSnapsText() => RegExMatch(SWIniText(), "m)^Snaps=(.*)$", &m) ? m[1] : ""      ; (read from disk at most once a second)

; a selected slot nothing taught matched: what was there is saved as SpellWatch\last-miss.png (at most every 3 s),
; to compare with the taught picture (user, 2026-12-04: dynamic ranges said "no taught spell recognised")
SWSaveMiss(r) {
    static last := 0
    if A_TickCount - last < 3000
        return
    last := A_TickCount
    try RLTSaveMask(r.x, r.y, r.w, r.h, SWDir "\last-miss.png", (r, g, b) => true)
}

; a selected (cream) slot in the open inventory: its rect on screen. A cream pixel only counts if it belongs to
; a slot-sized cream area (so a white thing in the world doesn't).
SWFindInvSlot(hb, &rect) {
    a := SWInvArea(hb)
    try found := PixelSearch(&fx, &fy, a.x, a.y, a.x + a.w - 1, a.y + a.h - 1, 0xFFF8EE, 6)
    catch
        return false
    if !found
        return false
    gx := fx - 20, gy := fy - 10, gr := RLTGrab(gx, gy, 100, 100)
    cb := SWCreamBox(gr.w, gr.h, (px, py) => RLTGrabPix(gr, px, py))
    if !IsObject(cb) || cb.w < 30 || cb.h < 30 || cb.w > 80 || cb.h > 80
        return false
    rect := {x: gx + cb.x - 6, y: gy + cb.y - 6, w: cb.w + 12, h: cb.h + 12}
    return true
}

; which taught spell's picture is in this slot (the biggest one that matches), or ""
SWRecognise(r) {
    best := "", bestA := 0, m := r.w // 3           ; a taught picture is nearly a whole slot wide: allow for the
    for name, hasSnap in SWTaught {                  ; slots not being exact twelfths of the HOTBAR box
        file := SWDir "\taught\" name ".png"
        try found := ImageSearch(&fx, &fy, r.x - m, r.y - m, r.x + r.w + m, r.y + r.h + m, "*60 *TransFF00FF " file)
        catch
            found := false
        if found {
            sz := SWImgArea(file)
            if sz > bestA && SWSpells.Has(StrLower(name))
                best := name, bestA := sz
        }
    }
    if best = "" {                                   ; no exact match: by the text's shape (ShapeMatch.ahk)
        files := Map()
        for name in SWTaught
            if SWSpells.Has(StrLower(name))
                files[name] := [SWDir "\taught\" name ".png"]
        best := SWShapeFind(r, files)
    }
    ; only the snaps you have show (EDIT: SNAPS on the global preset; user, 2026-11-30)
    return best = "" ? "" : {name: best, sp: SWSpells[StrLower(best)], hasSnap: SWTaught[best] && SWSnapHave(best)}
}

; which taught potion's picture is in this slot (the biggest that matches), or ""
SWIsPotion(r) {
    best := "", bestA := 0, m := r.w // 3
    for name, files in SWPotionPics
        for file in files {
            found := false
            try found := ImageSearch(&fx, &fy, r.x - m, r.y - m, r.x + r.w + m, r.y + r.h + m, "*60 *TransFF00FF " file)
            if found && (a := SWImgArea(file)) > bestA
                best := name, bestA := a
        }
    return best != "" ? best : SWShapeFind(r, SWPotionPics)
}

; which picture's text shape the slot's cream box shows best (names -> [files]); "" if none clearly. At most every
; 400 ms for the same slot (Selection Watching asks again and again while nothing is found).
SWShapeFind(r, files) {
    static last := Map()
    k := r.x "," r.y "|" files.Count
    if last.Has(k) && A_TickCount - last[k].t < 400
        return last[k].v
    gr := RLTGrab(r.x, r.y, r.w, r.h)
    cb := SWCreamBox(gr.w, gr.h, (px, py) => RLTGrabPix(gr, px, py))
    best := "", top := 0, second := 0
    if IsObject(cb) {
        cap := SMInk(gr)
        for name, list in files
            for file in list {
                if !IsObject(pic := SWPicInk(file))
                    continue
                s := SMBest(cap, pic, cb.x, cb.y + 6, 3)
                if s > top
                    second := Max(second, top), top := s, best := name
                else if name != best
                    second := Max(second, s)
            }
    }
    v := top >= 0.55 && top - second >= 0.15 ? best : ""
    last[k] := {t: A_TickCount, v: v}
    return v
}

; a taught picture's text pixels (ShapeMatch), kept until the file changes
SWPicInk(file) {
    static cache := Map()
    if !FileExist(file)
        return ""
    key := file FileGetTime(file)
    if !cache.Has(key) {
        if !(b := RLTLoadImage(file))
            return ""
        cache[key] := SMPoints(RLTBitmapPixels(b))
        DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    }
    return cache[key]
}

; crop a taught picture's top and bottom rows (SWCropRows); keep: a copy of the original goes to keepDir
SWTrimPic(file, keepDir := "") {
    bmp := 0, w := 0, h := 0, cut := 0
    if DllCall("gdiplus\GdipCreateBitmapFromFile", "wstr", file, "ptr*", &bmp) || !bmp
        return
    DllCall("gdiplus\GdipGetImageWidth", "ptr", bmp, "uint*", &w)
    DllCall("gdiplus\GdipGetImageHeight", "ptr", bmp, "uint*", &h)
    if IsObject(cr := SWCropRows(h))
        DllCall("gdiplus\GdipCloneBitmapAreaI", "int", 0, "int", cr.top, "int", w, "int", cr.h, "int", 0x26200A
            , "ptr", bmp, "ptr*", &cut)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)  ; let go of the file before writing it
    if !cut
        return
    if keepDir != "" {
        DirCreate keepDir
        try FileCopy file, keepDir "\" RegExReplace(file, "^.*\\"), 0
    }
    clsid := Buffer(16)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    DllCall("gdiplus\GdipSaveImageToFile", "ptr", cut, "wstr", file, "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", cut)
}

; pictures taught before 2026-11-30 still have the marker / emblem rows: crop them once (the originals are kept
; in taught\_before-crop\)
SWTrimAllTaught() {
    for sub in ["", "\potions"]
        loop files SWDir "\taught" sub "\*.png"
            if A_LoopFileName != "_new.png"
                SWTrimPic(A_LoopFileFullPath, SWDir "\taught\_before-crop" sub)
}

SWImgArea(file) {
    static cache := Map()
    key := file FileGetTime(file)                    ; a picture taught again is measured again
    if cache.Has(key)
        return cache[key]
    w := 0, h := 0, bmp := 0
    DllCall("gdiplus\GdipCreateBitmapFromFile", "wstr", file, "ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageWidth", "ptr", bmp, "uint*", &w)
    DllCall("gdiplus\GdipGetImageHeight", "ptr", bmp, "uint*", &h)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    return cache[key] := w * h
}

; ------------------------------------------------------------------ teach
; One picker panel, two lists (user, 2026-11-29). TEACH SPELL (mana overlay CUSTOMIZE) opens the spells; POTIONS
; (Cd indicators row) opens the potions: the Alchemist's (recipes.ini). Both have the SET UP HOTBAR side tab. Taught entries are cream with a checkmark that draws in; ✕ closes. Click one, then box its slot, which
; must be SELECTED (cream): the picture is what's left once the cream is cut out ("make it very obvious").
; Clicking a taught one teaches it again; right-click forgets it.
global SWTeachName := "", SWTeachKind := "spell"
SWTeach() => SWPickerOpen("spell")
SWTeachPotions() => SWPickerOpen("potion")

; STAY OPEN (next to the title; user, 2026-12-04): the picker comes back where it was after each teach (or a
; cancelled box), to teach several in a row
global SWPickPin := IniRead(RLTINI, "SpellWatch", "PickerStayOpen", 0) = 1, SWPinPos := ""
SWTeachStart(name, kind := "spell") {
    global SWTeachName := name, SWTeachKind := kind, SWPinPos
    WinGetPos &px, &py, , , SWPicker
    SWPinPos := {x: px, y: py}
    SWPicker.Hide()
    if SWPickPin
        SetTimer SWPinWatch, 200
    RLTPickBox("Teaching " name ". FIRST SELECT IT: press its hotbar key so its slot turns CREAM.`n"
        . "Then box that cream slot. (A slot that isn't cream can't be taught.)", SWTeachBoxed)
}

SWPinWatch() {
    global SWPickFrame
    if RLTPickPrompt != ""                           ; still boxing
        return
    SetTimer SWPinWatch, 0
    if !SWPickPin || !IsObject(SWPinPos) || DllCall("IsWindowVisible", "ptr", SWPicker.Hwnd)
        return
    SWPickFrame := 4
    SWPickerResize(SWPinPos.x, SWPinPos.y)
}

SWTeachBoxed(x, y, w, h) {
    again := SWTeachKind = "potion" ? "POTIONS" : "TEACH SPELL"
    if !SWBoxIsCream(x, y, w, h) {
        ToolTip "That slot isn't selected (it isn't cream).`nPress its hotbar key first so its slot turns "
            . "CREAM, then " again " again.", x, y - 50
        SetTimer () => ToolTip(), -5000
        return
    }
    ; text = anything in the cream box that isn't the cream fill or its shade
    IsInk(c) => !(Abs((c >> 16) - 0xFF) <= 24 && Abs(((c >> 8) & 0xFF) - 0xF8) <= 24 && Abs((c & 0xFF) - 0xEE) <= 24)
        && !(Abs((c >> 16) - 0xD2) <= 16 && Abs(((c >> 8) & 0xFF) - 0xCC) <= 16 && Abs((c & 0xFF) - 0xC4) <= 16)
    keepAll(r, g, b) => true                         ; the whole cream box: the cream is the slot itself, so it
                                                     ; looks the same on any background and makes the match exact
    ; only the slot's own cream area: no border, number tab, gem, or scene showing through round the slot
    ; (that broke recognition on bright backgrounds, 2026-11-30)
    gr := RLTGrab(x, y, w, h)
    cb := SWCreamBox(gr.w, gr.h, (px, py) => RLTGrabPix(gr, px, py))
    if !IsObject(cb)
        cb := {x: 4, y: h * 3 // 10, w: w - 8, h: h - h * 3 // 10 - 4}
    ix := x + cb.x, iy := y + cb.y, iw := cb.w, ih := cb.h
    ink := 0
    loop ih {
        py := cb.y + A_Index - 1
        loop iw
            ink += IsInk(RLTGrabPix(gr, cb.x + A_Index - 1, py))
    }
    if SWTeachName = "" || iw < 12 || ih < 8 || !SWHasInk(ink) || !RLTSaveMask(ix, iy, iw, ih, SWNewPic, keepAll) {
        ToolTip "Not enough of a picture in that box (is the slot empty?). Try again from " again ".", x, y + h + 8
        SetTimer () => ToolTip(), -2500
        return
    }
    if SWTeachKind = "potion"
        SWPotionSave(SWTeachName)
    else
        SWTeachSave(SWTeachName, IsObject(SWSpells[StrLower(SWTeachName)].snap))
    ToolTip SWTeachName " taught.", x, y + h + 8
    SetTimer () => ToolTip(), -2500
}

; is the boxed slot the selected (cream) one? A 6x6 grid inside it, like the slot watcher
SWBoxIsCream(x, y, w, h) {
    gr := RLTGrab(x, y, w, h), pts := []
    loop 6 {
        px := Min(gr.w - 1, Round(w * A_Index / 7))
        loop 6
            pts.Push(RLTGrabPix(gr, px, Min(gr.h - 1, Round(h * A_Index / 7))))
    }
    return SWCreamShare(pts) >= 0.25
}

; save the new picture under the spell's name (replacing an older one)
SWTeachSave(name, hasSnap) {
    if !FileExist(SWNewPic)
        return
    FileMove SWNewPic, SWDir "\taught\" name ".png", 1
    SWTrimPic(SWDir "\taught\" name ".png")
    IniWrite hasSnap ? 1 : 0, RLTINI, "SpellWatch", "Taught_" name
    SWTaught[name] := hasSnap, SWSeen.Clear()                 ; a new picture: everything looked at again
    global SWNextLook := 0
    try MORenderPanel()
}

SWForget(name) {
    try FileDelete SWDir "\taught\" name ".png"
    try IniDelete RLTINI, "SpellWatch", "Taught_" name
    if SWTaught.Has(name)
        SWTaught.Delete(name), SWSeen.Clear()                 ; a new picture: everything looked at again
    global SWCur := "", SWNextLook := 0
    try MORenderPanel()
}

; ---- potions: taught\potions\<Name>.png
; the Alchemist's potions (recipes.ini: the only potions in the game, user 2026-11-30), alphabetically, plus any
; taught picture whose name isn't listed
SWPotionNames() {
    seen := Map()
    seen.CaseSense := "Off"
    try for nm in StrSplit(IniRead(SWDir "\..\SubclassAutomation\recipes.ini"), "`n")
        if nm != "---"
            seen[nm] := nm
    for nm in SWPotionPics
        if !seen.Has(nm)
            seen[nm] := nm
    list := ""
    for k, nm in seen
        list .= nm "`n"
    return StrSplit(Sort(RTrim(list, "`n"), "CL"), "`n")
}

SWPotionSave(name) {
    if !FileExist(SWNewPic)
        return
    ; taught again = replaced (one picture per potion: the crop made hotbar and inventory match; user, test run 11)
    if SWPotionPics.Has(name)
        for old in SWPotionPics[name]
            try FileDelete old
    FileMove SWNewPic, SWDir "\taught\potions\" name ".png", 1
    SWTrimPic(SWDir "\taught\potions\" name ".png")
    global SWPotionPics := SWLoadPotions(), SWNextLook := 0
}

SWForgetPotion(name) {
    if SWPotionPics.Has(name)
        for f in SWPotionPics[name]
            try FileDelete f
    global SWPotionPics := SWLoadPotions(), SWPotionSel := "", SWNextLook := 0
}

; ------------------------------------------------------------------ the picker panel (RL-styled)
; Spells come in three tabs (user, 2026-11-30): REGULAR, MAGE, EVENT (EVENT split by a line into FEED SPELLS and
; OTHER); the tab is spells.ini's 3rd field. SET UP HOTBAR is a tab sticking out of the panel's right side.
global SWPickMode := "spell", SWPickTab := "regular", SWPW := 538, SWPH := 300, SWPZones := Map(), SWPickFrame := 4
global SWSideW := 84                                   ; the SET UP HOTBAR tab sticks out this far
global SWPicker := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale", "Teach")
SWPicker.BackColor := "2A1F14"
SWPicker.MarginX := 0, SWPicker.MarginY := 0
global SWPickerPic := SWPicker.AddPicture("x0 y0 w" (SWPW + SWSideW) " h" SWPH " +0xE")
OnMessage(0x201, SWPickerClick)
OnMessage(0x204, SWPickerRClick)

; the buttons of the open list: [{zone, label, taught}] (all tabs' spells in spell mode)
SWPickerItems() {
    items := []
    if SWPickMode = "spell" {
        for key, sp in SWSpells
            items.Push({zone: "sp:" sp.name, label: sp.name, taught: SWTaught.Has(sp.name), group: sp.group})
    } else {
        for nm in SWPotionNames()
            items.Push({zone: "po:" nm, label: nm, taught: SWPotionPics.Has(nm), group: ""})
    }
    return items
}

; where everything of the open list / tab goes: {items: [{..., x, y}], heads: [{text, y}], lines: [y], h}
SWPickerLayout() {
    lay := {items: [], heads: [], lines: []}
    y := 48 + SWPickTop()
    sections := SWPickMode != "spell" ? [["", ""]]
        : SWPickTab = "event" ? [["feed", "FEED SPELLS"], ["event", "OTHER"]] : [[SWPickTab, ""]]
    all := SWPickerItems()
    for si, sec in sections {
        if si > 1
            lay.lines.Push(y + 2), y += 10
        if sec[2] != ""
            lay.heads.Push({text: sec[2], y: y}), y += 24
        n := 0
        for it in all
            if SWPickMode != "spell" || it.group = sec[1] {
                it.x := 16 + Mod(n, 4) * 128, it.y := y + (n // 4) * 34
                lay.items.Push(it), n++
            }
        y += Ceil(n / 4) * 34 + (n = 0 ? 4 : 0)
    }
    lay.h := Max(y + 34, SWPickTop() + 56 + 60 + 8)     ; room for the side tab
    return lay
}

SWPickerOpen(mode := "spell") {
    global SWPickFrame := 1, SWPickMode := mode
    MouseGetPos &mx, &my
    MonitorGetWorkArea(MonitorUnder(mx, my), &l, &t, &r, &b)
    SWPickerResize(l + (r - l - SWPW) // 2, t + (b - t - SWPickerLayout().h) // 2)
    SetTimer SWPickerAnim, 70
}

; the spell list's tabs stick up out of the panel's top (user, 2026-11-30): the panel starts this far down
SWPickTop() => SWPickMode = "spell" ? 34 : 0
SWPickTabs() => [["regular", "REGULAR", 16, 118], ["mage", "MAGE", 138, 96], ["event", "EVENT", 238, 96]]

; show the panel at x, y with the open tab's height; its shape = the panel plus the side tab
SWPickerResize(x := "", y := "") {
    global SWPH := SWPickerLayout().h
    if x = ""
        WinGetPos &x, &y, , , SWPicker
    SWPickerPic.Move(0, 0, SWPW + SWSideW, SWPH)
    SWPicker.Show("x" x " y" y " w" (SWPW + SWSideW) " h" SWPH)
    RLTFront(SWPicker)
    top := SWPickTop(), rgn := RLRgn(0, top, SWPW, SWPH - top), parts := [RLRgn(SWPW - 6, top + 56, SWSideW + 6, 60)]
    if top
        for tb in SWPickTabs()
            parts.Push(RLRgn(tb[3], 0, tb[4], top + 6))
    for part in parts {
        DllCall("CombineRgn", "ptr", rgn, "ptr", rgn, "ptr", part, "int", 2)      ; RGN_OR
        DllCall("DeleteObject", "ptr", part)
    }
    DllCall("SetWindowRgn", "ptr", SWPicker.Hwnd, "ptr", rgn, "int", 1)
    SWRenderPicker()
}

; the taught ones' checkmarks draw in (4 frames), then hold
SWPickerAnim() {
    global SWPickFrame
    if SWPickFrame >= 4 || !DllCall("IsWindowVisible", "ptr", SWPicker.Hwnd)
        return SetTimer(SWPickerAnim, 0)
    SWPickFrame++
    SWRenderPicker()
}

; a grid of buttons; a taught one has a checkmark on its right. A spell with a snap version always shows both
; ranges (the user doesn't want to be asked, 2026-11-29).
SWRenderPicker() {
    global SWPZones := Map()
    lay := SWPickerLayout()
    bmp := RLTCanvas(SWPW + SWSideW, SWPH, &g)
    top := SWPickTop()
    ; the side tab and the tabs on top first, so the panel's frame covers their inner ends; the open tab is
    ; drawn again after the frame so it joins the panel
    SWPZones["hotbar"] := [SWPW, top + 56, SWSideW, 60]
    RLBox(g, SWPW - 6, top + 56, SWSideW + 6, 60, IsObject(SWBox("Hotbar")) ? "selected" : "normal")
    RLText(g, IsObject(SWBox("Hotbar")) ? "HOTBAR`nSET ✓" : "SET UP`nHOTBAR", SWPW, top + 56, SWSideW - 4, 60, 12, RL.ink)
    if top
        for tb in SWPickTabs() {
            SWPZones["tab:" tb[1]] := [tb[3], 0, tb[4], top]
            RLBox(g, tb[3], 0, tb[4], top + 6, "normal")
            RLText(g, tb[2], tb[3], 0, tb[4], top, 13, RL.ink)
        }
    RLFrame(g, 0, top, SWPW, SWPH - top)
    if top
        for tb in SWPickTabs()
            if SWPickTab = tb[1] {
                RLBox(g, tb[3], 0, tb[4], top + 4, "selected")
                RLChamfer(g, tb[3] + 3, top - 1, tb[4] - 6, 6, 0, RL.selFill)
                RLText(g, tb[2], tb[3], 0, tb[4], top, 13, RL.ink)
            }
    SWPZones["close"] := [SWPW - 40, top + 12, 26, 26]
    SWPZones["pin"] := [SWPW - 150, top + 12, 102, 26]
    RLBox(g, SWPW - 150, top + 12, 102, 26, SWPickPin ? "selected" : "normal")
    RLText(g, (SWPickPin ? "✓ " : "") "STAY OPEN", SWPW - 150, top + 12, 102, 26, 11, RL.ink)
    RLText(g, "✕", SWPW - 40, top + 12, 26, 26, 16, RL.gold)
    RLText(g, SWPickMode = "spell" ? "WHICH SPELL IS IT?" : "WHICH POTION IS IT?", 18, top + 12, 360, 26, 18, RL.gold, 0)
    for hd in lay.heads
        RLText(g, hd.text, 18, hd.y, 300, 22, 13, RL.gold, 0)
    for ly in lay.lines
        RLChamfer(g, 16, ly, SWPW - 32, 2, 0, RL.copper)
    for it in lay.items {
        SWPZones[it.zone] := [it.x, it.y, 122, 28]
        RLBox(g, it.x, it.y, 122, 28, it.taught ? "selected" : "normal")
        RLText(g, it.label, it.x + 2, it.y, it.taught ? 98 : 118, 28, 11, RL.ink)
        if it.taught
            SICheck(g, it.x + 100, it.y + 6, 1, SWPickFrame)
    }
    RLText(g, SWPickMode = "spell" ? "Click one, then box its CREAM (selected) slot. ✓ = taught: click to teach again, right-click to forget."
        : "Click one, then box its CREAM (selected) slot. ✓ = taught: click to teach again, right-click to forget."
        , 16, SWPH - 32, SWPW - 32, 20, 11, 0xFFC9B79C, 0)
    RLTShow(bmp, g, SWPickerPic)
}

SWRangeText(r) => IsObject(r) ? r[1] "–" r[2] " %" : "none"

SWPickerZoneAt() {
    MouseGetPos &mx, &my
    WinGetPos &px, &py, , , SWPicker
    for k, r in SWPZones
        if mx - px >= r[1] && mx - px < r[1] + r[3] && my - py >= r[2] && my - py < r[2] + r[4]
            return k
    return ""
}

SWPickerClick(wParam, lParam, msg, hwnd) {
    if hwnd != SWPicker.Hwnd && hwnd != SWPickerPic.Hwnd
        return
    if (k := SWPickerZoneAt()) != "" {
        SetTimer(SWPickerZone.Bind(k), -1)
        return 0
    }
    PostMessage 0xA1, 2, , , SWPicker                ; drag the panel by empty space
    return 0
}

; right-click a taught one: forget it
SWPickerRClick(wParam, lParam, msg, hwnd) {
    if hwnd != SWPicker.Hwnd && hwnd != SWPickerPic.Hwnd
        return
    k := SWPickerZoneAt(), nm := SubStr(k, 4)
    if SubStr(k, 1, 3) = "sp:" && SWTaught.Has(nm)
        SWForget(nm), SWRenderPicker()
    else if SubStr(k, 1, 3) = "po:" && SWPotionPics.Has(nm)
        SWForgetPotion(nm), SWRenderPicker()
    return 0
}

SWPickerZone(z) {
    if z = "close"
        return SWPicker.Hide()
    if z = "pin" {
        global SWPickPin := !SWPickPin
        IniWrite SWPickPin ? 1 : 0, RLTINI, "SpellWatch", "PickerStayOpen"
        return SWRenderPicker()
    }
    if SubStr(z, 1, 3) = "sp:"
        SWTeachStart(SubStr(z, 4))
    else if SubStr(z, 1, 3) = "po:"
        SWTeachStart(SubStr(z, 4), "potion")
    else if z = "hotbar"
        SWHotbarAsk()
    else if SubStr(z, 1, 4) = "tab:" {
        global SWPickTab := SubStr(z, 5), SWPickFrame := 1
        SWPickerResize()
        SetTimer SWPickerAnim, 70
    }
}
