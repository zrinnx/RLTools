global SWSeen := Map()
global SWSrc := ""
global SWLearned := []
global SWQuickAt := Map()

SWLook(rect, kind := "h") {
    k := SWLookKey(rect), seen := k != "" && SWSeen.Has(k) ? SWSeen[k] : ""
    if IsObject(seen) && (seen.found || A_TickCount - seen.t < 1000)
        return seen
    if IsObject(q := SWLearnedFind(rect, kind))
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

SWLoadPotions() {
    pics := Map()
    pics.CaseSense := "Off"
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

SWBox(prefix) {
    if !SWClient(&cx, &cy, &cw, &ch)
        return ""
    b := RLTBoxFromIni(SWIniText(), prefix, cw, ch, prefix = "Hotbar" ? "bottom" : prefix = "ManaBar" ? "manabar" : "scale")
    if IsObject(b) && prefix = "ManaBar" && RegExMatch(SWIniText(), "m)^ManaBarXW=(-?\d+),(\d+)", &m)
        b.x := Integer(m[1]), b.w := Integer(m[2])
    return IsObject(b) ? {x: cx + b.x, y: cy + b.y, w: b.w, h: b.h} : ""
}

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

SWLearnArea(r) => {x: r.x + 9, y: r.y + 19, w: r.w - 18, h: r.h - 33}
SWLearn(r, kind, cur, pot) {
    if r.w < 30 || r.h < 40
        return
    a := SWLearnArea(r), gr := SWCopy(a.x, a.y, a.w, a.h)
    if !IsObject(pts := SWLearnPts(gr))
        return
    if SWLearned.Length >= 60
        SWLearned.RemoveAt(1)
    SWLearned.Push({kind: kind, cur: cur, pot: pot, w: gr.w, h: gr.h, pts: pts})
}
SWCopy(x, y, w, h) {
    s := SWSrc, x := Round(x), y := Round(y), w := Max(1, Round(w)), h := Max(1, Round(h))
    if !IsObject(s) || x < s.x || y < s.y || x + w > s.x + s.gr.w || y + h > s.y + s.gr.h
        return RLTGrab(x, y, w, h)
    o := {w: w, h: h, buf: Buffer(w * h * 4)}
    loop h
        DllCall("RtlMoveMemory", "ptr", o.buf.Ptr + (A_Index - 1) * w * 4, "ptr", s.gr.buf.Ptr + ((y - s.y + A_Index - 1) * s.gr.w + x - s.x) * 4, "uptr", w * 4)
    return o
}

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

SWLookKey(r) {
    if r.w < 30 || r.h < 40
        return ""
    gr := SWCopy(r.x + 10, r.y + 20, r.w - 20, r.h - 35)
    return SWTaught.Count "|" SWPotionPics.Count "|" SWSnapsText() "|" DllCall("ntdll\RtlComputeCrc32", "uint", 0, "ptr", gr.buf, "uint", gr.buf.Size, "uint")
}

SWSnapsText() => RegExMatch(SWIniText(), "m)^Snaps=(.*)$", &m) ? m[1] : ""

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

SWFindInvSlot(hb, &rect) {
    a := SWInvArea(hb)
    try found := PixelSearch(&fx, &fy, a.x, a.y, a.x + a.w - 1, a.y + a.h - 1, 0xFFF8EE, 6)
    catch
        return false
    if !found
        return false
    gx := fx - 20, gy := fy - 10, gr := RLTGrab(gx, gy, 100, 100)
    global SWSrc := {gr: gr, x: gx, y: gy}
    cb := SWCreamBox(gr.w, gr.h, (px, py) => RLTGrabPix(gr, px, py))
    if !IsObject(cb) || cb.w < 30 || cb.h < 30 || cb.w > 80 || cb.h > 80
        return false
    rect := {x: gx + cb.x - 6, y: gy + cb.y - 6, w: cb.w + 12, h: cb.h + 12}
    return true
}

SWRecogniseName(r, kind := "h") {
    best := "", bestA := 0, m := r.w // 3
    gr := ""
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
    if best = "" {
        files := Map()
        for name in SWTaught
            if SWSpells.Has(StrLower(name))
                files[name] := [SWDir "\taught\" name ".png"]
        best := SWShapeFind(r, files)
    }
    return best
}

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
    key := file FileGetTime(file)
    if cache.Has(key)
        return cache[key]
    w := 0, h := 0, bmp := 0
    DllCall("gdiplus\GdipCreateBitmapFromFile", "wstr", file, "ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageWidth", "ptr", bmp, "uint*", &w)
    DllCall("gdiplus\GdipGetImageHeight", "ptr", bmp, "uint*", &h)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    return cache[key] := w * h
}
