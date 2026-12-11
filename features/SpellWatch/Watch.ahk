; ============================================================================
;  Watch - Spell Watch's looking: which taught spell or potion is in a slot, where the hotbar is. Used by RLTools
;  (SpellWatch.ahk: teaching, the keys mode) and by SpellWatchRun.ahk, the program of its own that watches the selection.
;  Needs: SlotLogic.ahk, ShapeMatch.ahk, core/Screen.ahk, core/Overlay.ahk, GDI+ started, the globals RLTINI, SWDir,
;  SWSpells, SWTaught, SWPotionPics, and the window group Roblox.
; ============================================================================
global SWSeen := Map()                               ; slot looks -> what was found there (SWLook)
global SWSrc := ""                                   ; this look's screen copy {gr, x, y} (SpellWatchRun): parts come from it (SWCopy)
global SWLearned := []                              ; how recognised slots looked (SWLearn), newest last
global SWQuickAt := Map()                            ; "<spell>|<h or i>" -> [dx, dy]: where its picture was last found in a slot

; what's in this slot: {cur: a taught spell's name or "", pot: a potion's name or ""}. Each picture search waits for a screen
; frame, one per taught spell: on a slower PC that took long (Windows 10, 2026-12-09). So a slot that looks the same as
; before (one copy, compared) gets the same answer; a miss is looked for again after 1 s.
; kind: "h" a hotbar slot, "i" an inventory slot
SWLook(rect, kind := "h") {
    k := SWLookKey(rect), seen := k != "" && SWSeen.Has(k) ? SWSeen[k] : ""
    if IsObject(seen) && (seen.found || A_TickCount - seen.t < 1000)
        return seen
    if IsObject(q := SWLearnedFind(rect, kind))       ; it looks (nearly) like a slot recognised before
        cur := q.cur, pot := q.pot
    else {
        cur := SWRecogniseName(rect, kind)
        pot := cur = "" ? SWIsPotion(rect) : ""
        if cur = "" && pot = ""
            SWSaveMiss(rect)
        else
            SWLearn(rect, kind, cur, pot)
    }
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

; Learned looks (2026-12-10): the exact look (SWLookKey) changes with the smallest thing, and on the user's Windows 10 PC
; the picture searches often miss, so the slower text-shape match was what found the spell. So a recognised slot's
; middle is remembered: ~120 of its text pixels and ~40 others. A slot whose middle matches one (a pixel off at most,
; nearly every pixel within 50) is that spell or potion at once.
SWLearnArea(r) => {x: r.x + 9, y: r.y + 19, w: r.w - 18, h: r.h - 33}
SWLearn(r, kind, cur, pot) {
    if r.w < 30 || r.h < 40
        return
    a := SWLearnArea(r), gr := SWCopy(a.x, a.y, a.w, a.h)
    if !IsObject(pts := SWLearnPts(gr))              ; no name to tell it by
        return
    if SWLearned.Length >= 60
        SWLearned.RemoveAt(1)
    SWLearned.Push({kind: kind, cur: cur, pot: pot, w: gr.w, h: gr.h, pts: pts})
}
; part of the screen: from this look's copy when it's inside it (a new copy waits for a screen frame: ~16 ms each), else copied now
SWCopy(x, y, w, h) {
    s := SWSrc, x := Round(x), y := Round(y), w := Max(1, Round(w)), h := Max(1, Round(h))
    if !IsObject(s) || x < s.x || y < s.y || x + w > s.x + s.gr.w || y + h > s.y + s.gr.h
        return RLTGrab(x, y, w, h)
    o := {w: w, h: h, buf: Buffer(w * h * 4)}
    loop h
        DllCall("RtlMoveMemory", "ptr", o.buf.Ptr + (A_Index - 1) * w * 4, "ptr", s.gr.buf.Ptr + ((y - s.y + A_Index - 1) * s.gr.w + x - s.x) * 4, "uptr", w * 4)
    return o
}

; a copy's points to remember (inside a 1 px border, so a look a pixel off still fits): [[x, y, colour], ...], or ""
SWLearnPts(gr) {
    ink := [], other := []
    loop gr.h - 2 {
        y := A_Index
        loop gr.w - 2 {
            c := RLTGrabPix(gr, A_Index, y)
            if SMIsInk(c)
                ink.Push([A_Index - 1, y - 1, c])
            else
                other.Push([A_Index - 1, y - 1, c])
        }
    }
    if ink.Length < 15
        return ""
    pts := []
    for list in [[ink, 120], [other, 40]]
        loop n := Min(list[2], list[1].Length)
            pts.Push(list[1][1 + (A_Index - 1) * list[1].Length // n])
    return pts
}
; the learned look this slot matches best, or ""
SWLearnedFind(r, kind) {
    if !SWLearned.Length || r.w < 30 || r.h < 40
        return ""
    a := SWLearnArea(r), gr := SWCopy(a.x, a.y, a.w, a.h), best := "", fewest := 0
    for e in SWLearned {
        if e.kind != kind || Abs(e.w - gr.w) > 2 || Abs(e.h - gr.h) > 2
            continue
        n := SWLookMisses(gr, e.pts, e.pts.Length // 25)
        if n >= 0 && (!IsObject(best) || n < fewest)
            best := e, fewest := n
    }
    return best
}
; how many of the points are off (more than 50 in a colour) at the best of 9 spots a pixel apart; -1 = more than most
SWLookMisses(gr, pts, most) {
    low := -1
    for d in [[1, 1], [0, 1], [2, 1], [1, 0], [1, 2], [0, 0], [2, 2], [0, 2], [2, 0]] {
        n := 0
        for p in pts {
            x := p[1] + d[1], y := p[2] + d[2]
            if x >= gr.w || y >= gr.h {
                n := most + 1
                break
            }
            c := RLTGrabPix(gr, x, y), e := p[3]
            if Abs((c >> 16) - (e >> 16)) > 50 || Abs((c >> 8 & 255) - (e >> 8 & 255)) > 50 || Abs((c & 255) - (e & 255)) > 50
                if ++n > most
                    break
        }
        if n <= most && (low < 0 || n < low)
            low := n
        if low = 0
            break
    }
    return low
}

; what the middle of a slot looks like (its card and name: no scenery), as a number, with what's taught; "" = can't tell
SWLookKey(r) {
    if r.w < 30 || r.h < 40
        return ""
    gr := SWCopy(r.x + 10, r.y + 20, r.w - 20, r.h - 35)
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
    global SWSrc := {gr: gr, x: gx, y: gy}           ; (the slot's looks come from this copy)
    cb := SWCreamBox(gr.w, gr.h, (px, py) => RLTGrabPix(gr, px, py))
    if !IsObject(cb) || cb.w < 30 || cb.h < 30 || cb.w > 80 || cb.h > 80
        return false
    rect := {x: gx + cb.x - 6, y: gy + cb.y - 6, w: cb.w + 12, h: cb.h + 12}
    return true
}

; which taught spell's picture is in this slot (the biggest one that matches): its name, or ""
; Quick first (2026-12-10, the Windows 10 PC was still slow): each picture search waits for a screen frame, one per taught
; spell. A spell found before is checked where it was found (its spot in the slot): one screen copy for all of them, a few
; of its pixels compared. Only what that can't settle is searched for: every spell when none was found, else only bigger
; ones not yet seen in this kind of slot (a picture inside a bigger one's: the bigger wins, as before).
SWRecogniseName(r, kind := "h") {
    best := "", bestA := 0, m := r.w // 3           ; a taught picture is nearly a whole slot wide: allow for the
    gr := ""                                         ; slots not being exact twelfths of the HOTBAR box
    for name in SWTaught {
        if !SWSpells.Has(StrLower(name)) || !SWQuickAt.Has(name "|" kind)
            continue
        if !IsObject(gr)
            gr := SWCopy(r.x - m, r.y - m, r.w + 2 * m, r.h + 2 * m)
        file := SWDir "\taught\" name ".png", at := SWQuickAt[name "|" kind]
        if SWPicAt(gr, SWPicSamples(file), at[1] + m, at[2] + m) && (sz := SWImgArea(file)) > bestA
            best := name, bestA := sz
    }
    for name, hasSnap in SWTaught {
        if !SWSpells.Has(StrLower(name)) || SWQuickAt.Has(name "|" kind) && best != ""
            continue
        file := SWDir "\taught\" name ".png"
        if best != "" && SWImgArea(file) <= bestA
            continue
        try found := ImageSearch(&fx, &fy, r.x - m, r.y - m, r.x + r.w + m, r.y + r.h + m, "*60 *TransFF00FF " file)
        catch
            found := false
        if found {
            SWQuickAt[name "|" kind] := [fx - r.x, fy - r.y]
            sz := SWImgArea(file)
            if sz > bestA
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
    gr := SWCopy(r.x, r.y, r.w, r.h)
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

; a picture's pixels to compare (SWPicAt): up to 160 of its non-transparent ones, spread evenly; kept until the file changes
SWPicSamples(file) {
    static cache := Map()
    if !FileExist(file)
        return ""
    key := file FileGetTime(file)
    if cache.Has(key)
        return cache[key]
    if !(b := RLTLoadImage(file))
        return ""
    px := RLTBitmapPixels(b)
    DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    all := []
    loop px.h {
        y := A_Index - 1
        loop px.w {
            c := NumGet(px.buf, (y * px.w + A_Index - 1) * 4, "uint") & 0xFFFFFF
            if c != 0xFF00FF
                all.Push([A_Index - 1, y, c])
        }
    }
    pts := [], n := Min(160, all.Length)
    loop n
        pts.Push(all[1 + (A_Index - 1) * all.Length // n])
    return cache[key] := pts
}
; is the picture (SWPicSamples) in the copy with its top-left at (ox, oy), or a pixel off? Like ImageSearch's *60 (tol).
SWPicAt(gr, pts, ox, oy, tol := 60) {
    if !IsObject(pts) || !pts.Length
        return false
    for d in [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [-1, -1], [1, -1], [-1, 1]] {
        x0 := ox + d[1], y0 := oy + d[2], ok := true
        for p in pts {
            x := x0 + p[1], y := y0 + p[2]
            if x < 0 || y < 0 || x >= gr.w || y >= gr.h {
                ok := false
                break
            }
            c := RLTGrabPix(gr, x, y), e := p[3]
            if Abs((c >> 16) - (e >> 16)) > tol || Abs((c >> 8 & 255) - (e >> 8 & 255)) > tol || Abs((c & 255) - (e & 255)) > tol {
                ok := false
                break
            }
        }
        if ok
            return true
    }
    return false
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
