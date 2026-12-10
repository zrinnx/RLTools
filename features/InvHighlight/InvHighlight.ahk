; ============================================================================
;  Inventory Highlighting  -  a GUI-tab feature of RLTools (RLTools.ahk includes this file). User's design,
;  2026-12-04: teach items (box one in the open inventory, name it); RLTools looks for each taught item's
;  picture in the inventory and draws a frame round every copy, in that item's colour, with an optional
;  see-through fill in the same colour.
;    Panel (OPEN on its row): ADD ITEM (name it, then box it), and per item: its colour, FILL, ON / OFF, TEACH
;    again, ✕ (forget it).
;    Where it looks: the inventory's area above the hotbar (Spell Watch's HOTBAR box), else the whole window.
;    The frames' window is left out of screen copies (SetWindowDisplayAffinity), so a fill never hides an item
;    from the next search; it also doesn't show in screenshots or recordings.
;  2026-12-04 (user: "it sucks right now"): teaching keeps only the item's NAME from the card (the tan / cream is
;  see-through, the scene round the card is gone), and remembers where the card's own frame is; the highlight is a
;  frame drawn just OUTSIDE the card's frame in the same style (dark / colour / dark, knots on the corners and sides).
;  Pictures taught before that are converted once at start (IHMigrate). IHCardParts (InvHighlightLogic) finds the parts.
;  Settings: [InvHighlight] Item<n>=name|colour|fill|on|frame. Pictures: features\InvHighlight\items\<name>.png.
; ============================================================================
#Include %A_LineFile%\..\InvHighlightLogic.ahk

global IHDir := RegExReplace(A_LineFile, "\\[^\\]+$") "\items"
global IHEnabled := IniRead(RLTINI, "Features", "InvHighlight", 0) = 1
global IHItems := IHLoad()
for it in IHItems
    if !IsObject(it.frame)
        IHMigrate(it)
global IHWin := RLTOverlayNew()
SetTimer(() => RLTExclude(IHWin.hwnd), -1)          ; WDA_EXCLUDEFROMCAPTURE, once RLTools has loaded (on Windows 10 it shows the window for a moment)
global IHLast := ""
global IHW := 420, IHH := 200, IHZones := Map()
global IHPanel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Inventory Highlighting")
IHPanel.BackColor := "2A1F14", IHPanel.MarginX := 0, IHPanel.MarginY := 0
global IHPic := IHPanel.AddPicture("x0 y0 w" IHW " h600 +0xE")
OnMessage(0x201, IHClick)
SetTimer IHTick, 400
; the inventory key (`, vkC0) shows / hides it at once (user, 2026-12-04: it took half a second each way). I1: it
; also hears a ` sent by another script or a rebind (another AutoHotkey script's keys come in at level 0).
global IHBurst := 0, IHHoldUntil := 0
HotIf IHKeyHI
Hotkey "~*vkC0", IHInvKey, "I1"
HotIf
IHKeyHI(*) => IHEnabled && RLTRobloxActive()
IHInvKey(*) {
    global IHBurst, IHHoldUntil, IHLast
    if IHWin.shown {                                 ; it's showing, so the inventory is open: this closes it
        RLTOverlayHide(IHWin), IHLast := ""
        IHHoldUntil := A_TickCount + 500             ; (while it closes, the items are still on screen)
        return
    }
    IHHoldUntil := 0, IHBurst := 10                  ; opening: look every 50 ms until it's there (half a second)
    SetTimer IHBurstTick, 50
}
IHBurstTick() {
    global IHBurst
    IHTick()
    if --IHBurst <= 0 || IHWin.shown
        SetTimer IHBurstTick, 0
}

IHLoad() {
    try return IHParse(IniRead(RLTINI, "InvHighlight"))
    return []
}
IHSave() {
    try IniDelete RLTINI, "InvHighlight"
    if IHItems.Length
        IniWrite IHIniText(IHItems), RLTINI, "InvHighlight"
}
IHFile(name) => IHDir "\" name ".png"
IHCardFile(name) => IHDir "\" name ".card.png"      ; the whole boxed card: its outline for the highlight

IHIsOn() => IHEnabled
IHOn() {
    global IHEnabled := true, IHLast := ""
}
IHOff() {
    global IHEnabled := false
    RLTOverlayHide(IHWin), IHPanel.Hide()
}
IHView(show) {
    global IHLast := ""
    if !show
        RLTOverlayHide(IHWin)
}
IHExtras() => [{zone: "x:InvHighlight:open", label: "OPEN"}]
IHExtra(action) {
    if action = "open"
        IHOpen()
}
IHBlurb() => IHItems.Length ? IHItems.Length " item" (IHItems.Length = 1 ? "" : "s") " taught" : "Teach items to frame them in the inventory."

; ---- looking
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

IHTick() {
    global IHLast
    if SABusy() || !IHEnabled || !RLTOverlayNow || !IHItems.Length || A_TickCount < IHHoldUntil || !IsObject(a := IHArea()) {
        if IHWin.shown
            RLTOverlayHide(IHWin)
        return
    }
    boxes := [], key := ""
    for it in IHItems
        if it.on && (IsObject(tp := IHTemplate(it)) || IsObject(it.frame))
            for h in IHFindAll(IHFile(it.name), a) {
                if IsObject(tp) && !IHSameCard(tp, h.x, h.y)
                    continue
                bd := IsObject(tp) ? IHBadgeAt(tp, h.x, h.y) : ""
                if IsObject(bd)                      ; with a count tab: the outline that goes round it
                    tp := IHTemplate(it, bd)
                boxes.Push({x: h.x, y: h.y, it: it, tp: tp})
                key .= h.x "," h.y "," it.color it.fill (IsObject(bd) ? "b" bd.w : "") ";"
                tp := IHTemplate(it)
            }
    if !boxes.Length {
        if IHWin.shown
            RLTOverlayHide(IHWin)
        IHLast := ""
        return
    }
    if key = IHLast && IHWin.shown
        return
    IHLast := key
    m := 16                                          ; room round the area for frames outside its cards
    bmp := RLTCanvas(a.w + 2 * m, a.h + 2 * m, &g, 0)
    for b in boxes
        if IsObject(b.tp)                            ; the outline of the taught card (+ its count tab)
            DllCall("gdiplus\GdipDrawImageI", "ptr", g, "ptr", b.tp.bmp, "int", b.x + b.tp.x - a.x + m, "int", b.y + b.tp.y - a.y + m)
        else                                         ; no card picture: a plain frame round its frame box
            f := b.it.frame, IHDrawFrame(g, b.x + f.x - a.x + m, b.y + f.y - a.y + m, f.w, f.h, b.it.color | 0xFF000000, b.it.fill)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    RLTOverlayDraw(IHWin, bmp, a.x - m, a.y - m, 1)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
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
    gr := RLTGrab(hx - t.x + n.x, hy - t.y + n.y, n.w, n.h)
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
    gr := RLTGrab(gx, gy, gw, gh)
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

; a picture taught before 2026-12-04 (the whole boxed card): cut down to the name, and its frame remembered
IHMigrate(it) {
    file := IHFile(it.name)
    if !FileExist(file) || !(src := RLTLoadImage(file))
        return
    cp := IHCardParts(RLTBitmapPixels(src))
    if IsObject(cp) && !FileExist(IHCardFile(it.name))
        try FileCopy file, IHCardFile(it.name)       ; (the old picture was the whole card)
    if IsObject(cp) && IHWriteName(src, cp.text, file)
        it.frame := {x: cp.frame.x - cp.text.x, y: cp.frame.y - cp.text.y, w: cp.frame.w, h: cp.frame.h}, IHSave()
    DllCall("gdiplus\GdipDisposeImage", "ptr", src)
}

; the name's rect t of picture src into file: the card's tan / cream and the frame see-through (magenta)
IHWriteName(src, t, file) {
    crop := 0
    DllCall("gdiplus\GdipCloneBitmapAreaI", "int", t.x, "int", t.y, "int", t.w, "int", t.h, "int", 0x26200A, "ptr", src, "ptr*", &crop)
    if !crop
        return false
    loop t.h {
        yy := A_Index - 1
        loop t.w {
            c := 0, xx := A_Index - 1
            DllCall("gdiplus\GdipBitmapGetPixel", "ptr", crop, "int", xx, "int", yy, "uint*", &c)
            if IHCardBg(c & 0xFFFFFF) || IHFrameish(c & 0xFFFFFF)
                DllCall("gdiplus\GdipBitmapSetPixel", "ptr", crop, "int", xx, "int", yy, "uint", 0xFFFF00FF)
        }
    }
    clsid := Buffer(16)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    ok := !DllCall("gdiplus\GdipSaveImageToFile", "ptr", crop, "wstr", file, "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", crop)
    return ok
}

; ---- teaching
IHAdd() => RLTAsk("Name the item", "", IHNamed)
IHNamed(text) {
    nm := IHSafeName(text)
    if nm = ""
        return IHTip("That name can't be used.")
    for it in IHItems
        if it.name = nm
            return IHTeach(nm)                       ; already there: teach it again
    IHTeach(nm, true)
}

IHTeach(name, isNew := false) {
    IHPanel.Hide()
    RLTPickBox("Inventory Highlighting: open your inventory, press F1, then box the whole " name " card (its frame too)"
        , IHBoxed.Bind(name, isNew))
}

IHBoxed(name, isNew, x, y, w, h) {
    DirCreate IHDir
    cp := w >= 20 && h >= 20 ? IHCardParts(RLTGrab(x, y, w, h)) : ""
    if !IsObject(cp) {
        IHTip("Box one whole inventory card: its frame and its name. Try again from ADD ITEM / TEACH.")
        return IHOpen()
    }
    if !(src := CaptureBitmap(x, y, w, h)) || !IHWriteName(src, cp.text, IHFile(name)) {
        IHTip("Couldn't save it. Try again.")
        return IHOpen()
    }
    clsid := Buffer(16)                              ; the whole card too: the highlight's shape is made from it
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    DllCall("gdiplus\GdipSaveImageToFile", "ptr", src, "wstr", IHCardFile(name), "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", src)
    fr := {x: cp.frame.x - cp.text.x, y: cp.frame.y - cp.text.y, w: cp.frame.w, h: cp.frame.h}
    if isNew
        IHItems.Push({name: name, color: 0xFFFFDD55, fill: false, on: true, frame: fr})
    else
        for it in IHItems
            if it.name = name
                it.frame := fr
    IHSave()
    global IHLast := ""
    IHTip(name " taught.")
    IHOpen()
}

IHTip(msg) {
    ToolTip msg
    SetTimer () => ToolTip(), -2500
}

; ---- the panel
IHOpen() {
    global IHH := 150 + Max(1, IHItems.Length) * 40
    if !IHEnabled
        IHOn(), IniWrite(1, RLTINI, "Features", "InvHighlight")
    if !DllCall("IsWindowVisible", "ptr", IHPanel.Hwnd) {
        WinGetPos &mx, &my, &mw, , RLTMenu
        IHPanel.Show("x" (mx + mw + 8) " y" my " w" IHW " h" IHH)
    } else
        IHPanel.Move(, , IHW, IHH)
    DllCall("SetWindowRgn", "ptr", IHPanel.Hwnd, "ptr", RLRgn(0, 0, IHW, IHH), "int", 1)
    RLTFront(IHPanel)
    IHRender()
}

IHRender() {
    global IHZones := Map()
    if !DllCall("IsWindowVisible", "ptr", IHPanel.Hwnd) && RLTPreviewFile = ""
        return
    bmp := RLTCanvas(IHW, IHH, &g)
    RLFrame(g, 0, 0, IHW, IHH)
    RLText(g, "INVENTORY HIGHLIGHTING", 18, 12, 300, 26, 18, RL.gold, 0)
    IHZones["close"] := [IHW - 40, 12, 26, 26]
    RLText(g, "✕", IHW - 40, 12, 26, 26, 16, RL.gold)
    IHZones["add"] := [20, 48, 120, 30]
    RLBox(g, 20, 48, 120, 30, "normal")
    RLText(g, "ADD ITEM", 20, 48, 120, 30, 12, RL.ink)
    RLText(g, "Name it, then box its whole card in the inventory.", 148, 48, IHW - 168, 30, 11, 0xFFC9B79C, 0)
    y := 90
    if !IHItems.Length
        RLText(g, "No items yet.", 20, y, IHW - 40, 30, 12, RL.fill, 0)
    for i, it in IHItems {
        RLBox(g, 16, y, IHW - 32, 34, it.on ? "normal" : "disabled")
        RLTextFit(g, it.name, 26, y, 150, 34, 13, it.on ? RL.ink : RL.disText, 0)
        x := 180
        IHZones["col:" i] := [x, y + 5, 26, 24], RLBox(g, x, y + 5, 26, 24, "input")
        RLChamfer(g, x + 6, y + 10, 14, 14, 0, it.color | 0xFF000000), x += 30
        for b in [["fill", it.fill ? "FILL ✓" : "FILL", 56, it.fill], ["on", it.on ? "ON" : "OFF", 44, it.on]
                , ["teach", "TEACH", 58, false], ["rm", "✕", 28, false]] {
            IHZones[b[1] ":" i] := [x, y + 5, b[3], 24]
            RLBox(g, x, y + 5, b[3], 24, b[4] ? "selected" : "normal")
            RLText(g, b[2], x, y + 5, b[3], 24, 11, RL.ink), x += b[3] + 4
        }
        y += 40
    }
    RLText(g, "Frames show while the inventory is open.", 20, IHH - 52, IHW - 40, 16, 11, 0xFFC9B79C, 0)
    RLText(g, "Not in screenshots or recordings (keeps items findable).", 20, IHH - 36, IHW - 40, 16, 11, 0xFFC9B79C, 0)
    RLTShow(bmp, g, IHPic)
}

IHClick(wParam, lParam, msg, hwnd) {
    if hwnd != IHPanel.Hwnd && hwnd != IHPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    for k, r in IHZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4] {
            SetTimer(IHZone.Bind(k), -1)
            return 0
        }
    PostMessage 0xA1, 2, , , IHPanel
    return 0
}

IHZone(z) {
    global IHLast := ""
    if z = "close"
        return IHPanel.Hide()
    if z = "add"
        return IHAdd()
    if !RegExMatch(z, "^(col|fill|on|teach|rm):(\d+)$", &m) || m[2] > IHItems.Length
        return
    it := IHItems[m[2]]
    switch m[1] {
        case "fill": it.fill := !it.fill
        case "on": it.on := !it.on
        case "teach": return IHTeach(it.name)
        case "rm":
            if MsgBox("Forget " it.name "?", "Inventory Highlighting", "YesNo Icon? 0x40000 Owner" IHPanel.Hwnd) != "Yes"
                return
            try FileDelete IHFile(it.name)
            try FileDelete IHCardFile(it.name)
            IHItems.RemoveAt(m[2])
        case "col":
            names := []
            for p in OBPalette
                names.Push(p[1])
            names.Push("PICK FROM SCREEN", "CUSTOM…")
            MouseGetPos &mx, &my
            return RLTDropdown(names, mx, my, 180, IHColorPicked.Bind(it))
    }
    IHSave()
    IHOpen()
}

IHColorPicked(it, item) {
    c := -1
    if item = "PICK FROM SCREEN"
        return OBScreenPick((v) => (it.color := v, IHSave(), IHOpen()))
    if item = "CUSTOM…" {
        IHPanel.Opt("+OwnDialogs")
        if !(c := OBAskColor(it.color))
            return
    } else
        for p in OBPalette
            if p[1] = item
                c := p[2]
    if c >= 0
        it.color := c, IHSave(), IHOpen()
}
