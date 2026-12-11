; ============================================================================
;  InvHighlightLook - Inventory Highlighting's looking and drawing: finding taught items in the open inventory and the
;  frame pictures drawn round them. Used by RLTools (InvHighlight.ahk: the panel, teaching) and by InvHighlightRun.ahk,
;  the program of its own that looks and draws (2026-12-10).
;  Needs: InvHighlightLogic.ahk, core/RLStyle.ahk, core/Screen.ahk, core/Overlay.ahk, SpellWatch's Watch.ahk (the HOTBAR
;  box), GDI+ started, the globals IHDir and RLTINI.
; ============================================================================
global IHSrc := ""                                   ; this look's copy of the inventory {gr, x, y}: card checks come from it

; part of the screen: from this look's copy when it's inside it, else copied now (a copy waits for a screen frame)
IHCopy(x, y, w, h) {
    s := IHSrc, x := Round(x), y := Round(y), w := Max(1, Round(w)), h := Max(1, Round(h))
    if !IsObject(s) || x < s.x || y < s.y || x + w > s.x + s.gr.w || y + h > s.y + s.gr.h
        return RLTGrab(x, y, w, h)
    o := {w: w, h: h, buf: Buffer(w * h * 4)}
    loop h
        DllCall("RtlMoveMemory", "ptr", o.buf.Ptr + (A_Index - 1) * w * 4, "ptr", s.gr.buf.Ptr + ((y - s.y + A_Index - 1) * s.gr.w + x - s.x) * 4, "uptr", w * 4)
    return o
}

IHFile(name) => IHDir "\" name ".png"

IHCardFile(name) => IHDir "\" name ".card.png"      ; the whole boxed card: its outline for the highlight

IHArea() {
    try {
        hb := SWBox("Hotbar")
        if IsObject(hb)
            return SWInvArea(hb)
    }
    try {
        WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
        return {x: cx, y: cy, w: cw, h: ch}
    }
    return ""
}

; every copy of one picture in area a (at most 40)
IHFindAll(file, a) {
    w := 0, h := 0
    if !IsObject(sz := IHPicSize(file))
        return []
    hits := [], todo := [a]
    while todo.Length && hits.Length < 40 {
        r := todo.Pop()
        try found := ImageSearch(&fx, &fy, r.x, r.y, r.x + r.w - 1, r.y + r.h - 1, "*50 *TransFF00FF " file)
        catch
            found := false
        if !found
            continue
        hits.Push({x: fx, y: fy, w: sz.w, h: sz.h})
        for nr in IHRest(r, {x: fx, y: fy}, sz.w, sz.h)
            todo.Push(nr)
    }
    return hits
}

IHPicSize(file) {
    static cache := Map()
    if !FileExist(file)
        return ""
    key := file FileGetTime(file)
    if !cache.Has(key) {
        bmp := RLTLoadImage(file), w := 0, h := 0
        if !bmp
            return ""
        DllCall("gdiplus\GdipGetImageWidth", "ptr", bmp, "uint*", &w)
        DllCall("gdiplus\GdipGetImageHeight", "ptr", bmp, "uint*", &h)
        DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
        cache[key] := {w: w, h: h}
    }
    return cache[key]
}

; an item's highlight picture, made from its card (IHShape) in its colour; {bmp, x, y}: where it goes from the
; found name's top-left. "" without a card picture. Kept until the colour, the fill or the picture changes.
IHTemplate(it, badge := "") {
    static cache := Map(), asset := ""
    file := IHCardFile(it.name)
    if !FileExist(file)
        return ""
    if !IsObject(asset) {                            ; the one card outline every item uses (user, 2026-12-04: an
        if !(ab := RLTLoadImage(A_LineFile "\..\card-frame.png"))   ; outline traced from each taught box leaked
            return ""                                ; into the scene behind the inventory)
        apx := RLTBitmapPixels(ab)
        DllCall("gdiplus\GdipDisposeImage", "ptr", ab)
        if !IsObject(acp := IHCardParts(apx))
            return ""
        asset := {px: apx, cp: acp}
    }
    k := it.name "|" it.color "|" it.fill "|" FileGetTime(file) "|" (IsObject(badge) ? badge.x "," badge.y "," badge.w "," badge.h : "")
    if cache.Has(k)
        return cache[k]
    if !(src := RLTLoadImage(file))
        return ""
    px := RLTBitmapPixels(src)
    DllCall("gdiplus\GdipDisposeImage", "ptr", src)
    cp := IHCardParts(px)                            ; this item's card: only where its tan inside and name are
    if !IsObject(cp)
        return cache[k] := ""
    dx := cp.inner.x - asset.cp.inner.x, dy := cp.inner.y - asset.cp.inner.y     ; this card = the asset moved by dx, dy
    ab := IsObject(badge) ? {x: badge.x - dx, y: badge.y - dy, w: badge.w, h: badge.h} : ""
    sh := IHShape(asset.px, , , ab)                  ; the asset's outline (+ the count tab when it has one)
    loop sh.cells.Length                             ; the fill: one solid box, the card's whole inside (user,
        if sh.cells[A_Index] = 5                     ; 2026-12-04: it went round the letters)
            sh.cells[A_Index] := 0
    inr := asset.cp.inner                            ; (not "in": a reserved word)
    loop inr.h {
        y := inr.y + A_Index - 1 - sh.y
        loop inr.w
            sh.cells[y * sh.w + inr.x + A_Index - 1 - sh.x + 1] := 5
    }
    return cache[k] := {bmp: IHShapeBitmap(sh, it.color, it.fill), x: sh.x + dx - cp.text.x, y: sh.y + dy - cp.text.y
        , inner: cp.inner, text: cp.text, ink: IHOtherInk(px, cp.inner, cp.text)
        , card: {x: -cp.text.x, y: -cp.text.y, w: px.w, h: px.h, sx: cp.inner.x + 3 - cp.text.x, sy: cp.inner.y + 3 - cp.text.y}}
}

; an IHShape as a picture: dark / colour / lighter colour / dark rings, the fill inside
IHSameCard(tp, hx, hy) {                             ; the name found at hx, hy: is it all the card says?
    n := tp.inner, t := tp.text
    gr := IHCopy(hx - t.x + n.x, hy - t.y + n.y, n.w, n.h)
    return IHOtherInk(gr, {x: 0, y: 0, w: n.w, h: n.h}, {x: t.x - n.x, y: t.y - n.y, w: t.w, h: t.h}) <= tp.ink + 12
}

IHShapeBitmap(sh, color, fill) {
    c := color | 0xFF000000, light := 0xFF000000
    for s in [16, 8, 0]
        light |= Round((c >> s & 255) * 0.55 + 255 * 0.45) << s
    cols := [0xFF2A1F14, c, light, 0xFF2A1F14, fill ? (c & 0xFFFFFF) | 0x38000000 : 0]       ; fill: see-through
    buf := Buffer(sh.w * sh.h * 4, 0)
    for i, v in sh.cells
        if v > 0
            NumPut("uint", cols[v], buf, (i - 1) * 4)
    bmp := 0                                         ; its own memory (a bitmap made over buf would outlive buf)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", sh.w, "int", sh.h, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bmp)
    rect := Buffer(16, 0), NumPut("int", 0, "int", 0, "int", sh.w, "int", sh.h, rect)
    bd := Buffer(16 + 2 * A_PtrSize, 0)
    DllCall("gdiplus\GdipBitmapLockBits", "ptr", bmp, "ptr", rect, "uint", 2, "int", 0x26200A, "ptr", bd)   ; write
    stride := NumGet(bd, 8, "int"), scan := NumGet(bd, 16, "ptr")
    loop sh.h
        DllCall("RtlMoveMemory", "ptr", scan + (A_Index - 1) * stride, "ptr", buf.Ptr + (A_Index - 1) * sh.w * 4, "uptr", sh.w * 4)
    DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", bmp, "ptr", bd)
    return bmp
}

; does the card found at (hx, hy) (its name's top-left) have a count tab ("x4")? Subclass Automation's check: its
; light orange under the name (user, 2026-12-04: tracing the card from the screen leaked into the scene behind the
; inventory). Returns the tab's rect in the taught card picture's pixels (1 px more all round: its border), or "".
IHBadgeAt(tp, hx, hy) {
    cd := tp.card
    gx := hx + cd.x, gy := hy + cd.y + cd.h // 2, gw := cd.w, gh := cd.h // 2 + 20     ; the card's lower half and below
    gr := IHCopy(gx, gy, gw, gh)
    x1 := gw, y1 := gh, x2 := -1, y2 := -1, n := 0
    loop gh {
        y := A_Index - 1
        loop gw
            if IHBadgeFill(RLTGrabPix(gr, A_Index - 1, y))
                n++, x1 := Min(x1, A_Index - 1), x2 := Max(x2, A_Index - 1), y1 := Min(y1, y), y2 := Max(y2, y)
    }
    if n < 40 || x2 - x1 < 8 || x2 - x1 > 50 || y2 - y1 < 5 || y2 - y1 > 24
        return ""
    return {x: x1 - 1, y: y1 + cd.h // 2 - 1, w: x2 - x1 + 3, h: y2 - y1 + 3}
}

; a frame round a card's frame (x, y, w, h), 1 px away: dark / 2 px colour / dark, with knots on the corners and
; the middle of each side like the game's card frames; fill: the card's inside tinted
global IHKnot := [".KKKKKKK.", "KCCCCCCCK", "KCLLLLLCK", "KCLKKKLCK", "KCLKCKLCK", "KCLKKKLCK", "KCLLLLLCK", "KCCCCCCCK", ".KKKKKKK."]
global IHBump := ["..K..", ".KCK.", "KCLCK", ".KCK.", "..K.."]
IHDrawFrame(g, x, y, w, h, c, fill) {
    light := 0xFF000000
    for sh in [16, 8, 0]                             ; the colour, lighter (mixed with white)
        light |= Round((c >> sh & 255) * 0.55 + 255 * 0.45) << sh
    if fill                                          ; the card's inside, inside its own frame
        RLChamfer(g, x + 7, y + 7, w - 14, h - 14, 2, (c & 0xFFFFFF) | 0x50000000)
    Ring(rx, ry, rw, rh, col) {                      ; a 1 px outline (four strips: never over the card)
        for s in [[rx, ry, rw, 1], [rx, ry + rh - 1, rw, 1], [rx, ry, 1, rh], [rx + rw - 1, ry, 1, rh]]
            RLChamfer(g, s[1], s[2], s[3], s[4], 0, col)
    }
    ox := x - 5, oy := y - 5, ow := w + 10, oh := h + 10  ; the ring's outside
    Ring(ox, oy, ow, oh, 0xFF2A1F14), Ring(ox + 1, oy + 1, ow - 2, oh - 2, c), Ring(ox + 2, oy + 2, ow - 4, oh - 4, c)
    Ring(ox + 3, oy + 3, ow - 6, oh - 6, 0xFF2A1F14)
    pal := Map("K", 0xFF2A1F14, "C", c, "L", light)
    for p in [[ox - 2, oy - 2], [ox + ow - 7, oy - 2], [ox - 2, oy + oh - 7], [ox + ow - 7, oy + oh - 7]]
        RLPixelArt(g, IHKnot, p[1], p[2], 1, pal)
    for p in [[ox + ow // 2 - 2, oy - 1], [ox + ow // 2 - 2, oy + oh - 4], [ox - 1, oy + oh // 2 - 2], [ox + ow - 4, oy + oh // 2 - 2]]
        RLPixelArt(g, IHBump, p[1], p[2], 1, pal)
}
