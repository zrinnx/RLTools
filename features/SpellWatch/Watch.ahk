; ============================================================================
;  Watch - Spell Watch's looking: which taught spell or potion is in a slot, where the hotbar is. Used by RLTools
;  (SpellWatch.ahk: teaching, the keys mode) and by SpellWatchRun.ahk, the program of its own that watches the selection.
;  Needs: SlotLogic.ahk, ShapeMatch.ahk, core/Screen.ahk, core/Overlay.ahk, GDI+ started, the globals RLTINI, SWDir,
;  SWSpells, SWTaught, SWPotionPics, and the window group Roblox.
; ============================================================================
global SWSeen := Map()                               ; slot looks -> what was found there (SWLook)

; what's in this slot: {cur: a taught spell's name or "", pot: a potion's name or ""}. Each picture search waits for a screen
; frame, one per taught spell: on a slower PC that took long (Windows 10, 2026-12-09). So a slot that looks the same as
; before (one copy, compared) gets the same answer; a miss is looked for again after 1 s.
SWLook(rect) {
    k := SWLookKey(rect), seen := k != "" && SWSeen.Has(k) ? SWSeen[k] : ""
    if IsObject(seen) && (seen.found || A_TickCount - seen.t < 1000)
        return seen
    cur := SWRecogniseName(rect)
    pot := cur = "" ? SWIsPotion(rect) : ""
    if cur = "" && pot = ""
        SWSaveMiss(rect)
    r := {cur: cur, pot: pot, found: cur != "" || pot != "", t: A_TickCount}
    if k != "" {
        if SWSeen.Count > 300
            SWSeen.Clear()
        SWSeen[k] := r
    }
    return r
}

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

SWClient(&cx, &cy, &cw, &ch) {
    try {
        WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
        return cw > 100 && ch > 100
    }
    return false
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
    gr := RLTGrab(r.x, r.y, r.w, r.h), bmp := 0
    if DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", gr.w, "int", gr.h, "int", gr.w * 4, "int", 0x22009, "ptr", gr.buf, "ptr*", &bmp) || !bmp
        return
    clsid := Buffer(16)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    DllCall("gdiplus\GdipSaveImageToFile", "ptr", bmp, "wstr", SWDir "\last-miss.png", "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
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

; which taught spell's picture is in this slot (the biggest one that matches): its name, or ""
SWRecogniseName(r) {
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
    return best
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
