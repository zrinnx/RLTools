; ============================================================================
;  General Overlay (Health bar, etc)  -  a GUI-tab feature of RLTools (included after the Mana Overlay).
;  Your own look over the health bar, and the hunger and tox bars (user, 2026-11-30): a stack of layers, each an
;  IMAGE (any picture, animated GIFs play) or BAR TICKS (short marks from a bar's top and bottom edges that leave
;  the middle clear, dividing it into 2, 4, 5 or 10; drawn, or your own picture). Nothing is read from the game.
;  CUSTOMIZE: ADD ASSETS (image or bar ticks), a layer list (click one to select it; drag a name or use the
;  arrows to reorder; layer 1 is drawn on top, a new layer becomes layer 1), EDIT ON SCREEN (the selected layer only: drag to move, corners
;  resize, edges stretch). No limit on layers. The HUD keeps its size at every window size, so each layer is
;  saved as a distance from the window's bottom centre and fits every size ([BarOverlay] L1=...).
;  Logic: BarLogic.ahk.
; ============================================================================
#Include %A_LineFile%\..\BarLogic.ahk

global BODefFrame := RegExReplace(A_LineFile, "\\[^\\]+$") "\health-frame.png"   ; cut from the user's screenshot
global BOEnabled := IniRead(RLTINI, "Features", "BarOverlay", 0) = 1
global BOLayers := BOLoad(), BOWins := [], BOEditing := false, BOLast := "", BOSel := 1
; BOAnims (file -> {img, dim, delays}, pictures kept loaded) and BOAnimT0 are made in core/Overlay.ahk: the mana
; overlay and its builder draw pictures (timers) before this file is reached at start (2026-11-30)
global BOAnimKey := ""
OnMessage(0x201, RLTP(BOClick))
OnMessage(0x20A, RLTP(BOWheel))
OnMessage(0x14, RLTP(BONoErase))                            ; WM_ERASEBKGND: the picture covers it all (no flicker)
BONoErase(wParam, lParam, msg, hwnd) {
    try if hwnd = BOPanel.Hwnd || hwnd = BOPanelPic.Hwnd || hwnd = BOTkPanel.Hwnd || hwnd = BOTkPic.Hwnd || hwnd = HEWin.Hwnd || hwnd = HEPic.Hwnd
        return 1
}
#Include %A_LineFile%\..\BarLive.ahk
#Include %A_LineFile%\..\HotbarEditor.ahk
#Include %A_LineFile%\..\BarName.ahk
SetTimer RLTP(BOWatch), 1000
SetTimer RLTP(BOAnimTick), 50

BOLoad() {
    try layers := BOParse(IniRead(RLTINI, "BarOverlay"))
    catch
        return []
    for l in layers
        BOWholeFrame(l, BODefFrame)
    return layers
}

BOSave() {
    try IniDelete RLTINI, "BarOverlay"
    if BOLayers.Length
        IniWrite BOIniText(BOLayers), RLTINI, "BarOverlay"
}

BOIsOn() => BOEnabled
BOOn() {
    global BOEnabled := true
    BODraw()
}
BOOff() {
    global BOEnabled := false
    if BOEditing
        BOStopEditing()
    BOHideAll()
}
; KEEP ON SCREEN (a layer's ⋮ menu; user, 2026-12-04): that layer shows whenever Roblox is the active window,
; even when the in-game check doesn't see the HUD, and never fades to 20 %
BOKeepAny() {
    for l in BOLayers
        if l.HasProp("keep") && l.keep
            return true
    return false
}
BOView(show) {
    if BOEnabled && (show || (BOEditing || BOKeepAny()) && RLTShownNow)
        BODraw()
    else
        BOHideAll()
}

; a picture over the health frame's middle: the in-game check then only trusts the counters and the Menu button. From the
; layout, shown or not: cleared while hidden, the game's frame showed them, they covered it, they hid... over and over while
; loading (a friend of the user's, 2026-12-10)
BOFrameCover() {
    global RLTFrameCovered := false
    if BOEnabled
        for l in BOLayers
            if l.kind = "image" && !(l.HasProp("hidden") && l.hidden) && l.dx < 30 && l.dx + l.w > -30 && l.yb > 104 && l.yb - l.h < 132
                RLTFrameCovered := true
}
BOHideAll() {
    global BOLast := ""
    BOFrameCover()
    for w in BOWins
        if w.shown
            RLTOverlayHide(w)
    BLSync()
}

BOClient(&cx, &cy, &cw, &ch) {
    try {
        WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
        return true
    }
    cx := 0, cy := 0, cw := A_ScreenWidth, ch := A_ScreenHeight
    return false
}

; ------------------------------------------------------------------ pictures (animated GIFs play)
; a picture kept loaded, with its frames: {img, dim (frame GUID buffer), delays: [ms, ...]}
BOAnim(file) {
    if BOAnims.Has(file)
        return BOAnims[file]
    a := {img: RLTLoadImage(file), dim: "", delays: [0]}
    if a.img {
        n := 0
        DllCall("gdiplus\GdipImageGetFrameDimensionsCount", "ptr", a.img, "uint*", &n)
        if n {
            dim := Buffer(16 * n)
            DllCall("gdiplus\GdipImageGetFrameDimensionsList", "ptr", a.img, "ptr", dim, "uint", n)
            frames := 0
            DllCall("gdiplus\GdipImageGetFrameCount", "ptr", a.img, "ptr", dim, "uint*", &frames)
            if frames > 1 {
                a.dim := dim, a.delays := []
                size := 0
                DllCall("gdiplus\GdipGetPropertyItemSize", "ptr", a.img, "uint", 0x5100, "uint*", &size)   ; frame delays
                item := size ? Buffer(size) : ""
                ok := size && !DllCall("gdiplus\GdipGetPropertyItem", "ptr", a.img, "uint", 0x5100, "uint", size, "ptr", item)
                vals := ok ? NumGet(item, 8 + A_PtrSize, "ptr") : 0      ; PropertyItem: id, length, type, value
                loop frames
                    a.delays.Push(vals ? NumGet(vals, (A_Index - 1) * 4, "int") * 10 : 100)
            }
        }
    }
    return BOAnims[file] := a
}

; draw a picture (its frame for now) into g at x, y, w x h; alpha = opacity %
BODrawPic(g, file, x, y, w, h, alpha := 100) {
    a := BOAnim(file)
    if !a.img
        return
    if a.delays.Length > 1
        DllCall("gdiplus\GdipImageSelectActiveFrame", "ptr", a.img, "ptr", a.dim
            , "uint", BOGifFrame(a.delays, A_TickCount - BOAnimT0) - 1)
    if alpha >= 100
        return DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", a.img, "int", x, "int", y, "int", w, "int", h)
    iw := 0, ih := 0, ia := 0
    DllCall("gdiplus\GdipGetImageWidth", "ptr", a.img, "uint*", &iw)
    DllCall("gdiplus\GdipGetImageHeight", "ptr", a.img, "uint*", &ih)
    cm := Buffer(100, 0)                             ; a 5x5 colour matrix: alpha times alpha / 100
    for k in [0, 6, 12, 24]
        NumPut("float", 1.0, cm, k * 4)
    NumPut("float", Max(0, alpha) / 100, cm, 18 * 4)
    DllCall("gdiplus\GdipCreateImageAttributes", "ptr*", &ia)
    DllCall("gdiplus\GdipSetImageAttributesColorMatrix", "ptr", ia, "int", 0, "int", 1, "ptr", cm, "ptr", 0, "int", 0)
    DllCall("gdiplus\GdipDrawImageRectRectI", "ptr", g, "ptr", a.img, "int", x, "int", y, "int", w, "int", h
        , "int", 0, "int", 0, "int", iw, "int", ih, "int", 2, "ptr", ia, "ptr", 0, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImageAttributes", "ptr", ia)
}

; a colour at an opacity %
BOFade(argb, alpha) => alpha >= 100 ? argb : (Round((argb >> 24 & 0xFF) * Max(0, alpha) / 100) << 24) | (argb & 0xFFFFFF)

BOLayerAlpha(l) => l.HasProp("alpha") ? l.alpha : 100
BOTickAlpha(tk) => tk.HasProp("alpha") ? tk.alpha : 100

; tick i of a bar ticks layer: {file, w, h}; an older layer-wide picture counts for every tick
BOTickOf(l, i) {
    if l.HasProp("ticks") && i <= l.ticks.Length
        return l.ticks[i]
    return {file: l.file, w: 0, h: 0}
}

BOPicSize(file, &w, &h) {
    w := 0, h := 0
    if (a := BOAnim(file)).img {
        DllCall("gdiplus\GdipGetImageWidth", "ptr", a.img, "uint*", &w)
        DllCall("gdiplus\GdipGetImageHeight", "ptr", a.img, "uint*", &h)
    }
}

; how a picture or ticks layer is recoloured: a gradient's text, a solid colour, or "" (as it is)
BOHow(l) => l.kind != "image" && l.kind != "ticks" ? "" : l.HasProp("grad") && l.grad != "" && IsObject(GRParse(l.grad)) ? l.grad : l.HasProp("tint") && l.tint ? l.tint : ""

; a picture recoloured to one solid colour or a gradient (its dark outline stays dark), made once and kept (user,
; 2026-12-01: the DEF. FRAME's colour should be solid; 2026-12-06: gradients). An animated one: its frame for now.
global BOTintCache := Map(), BOTintSize := 0
BOTinted(file, tint) {
    a := BOAnim(file), fr := a.delays.Length > 1 ? BOGifFrame(a.delays, A_TickCount - BOAnimT0) : 0
    key := file "|" tint "|" fr
    if BOTintCache.Has(key)
        return BOTintCache[key]
    BOPicSize(file, &pw, &ph)                        ; kept up to ~8 million pixels (32 MB) or 120 pictures
    global BOTintSize
    if BOTintCache.Count >= 120 || BOTintCache.Count && BOTintSize + pw * ph > 8000000 {
        BOTintSize := 0
        for k, b in BOTintCache
            DllCall("gdiplus\GdipDisposeImage", "ptr", b)
        BOTintCache.Clear()
    }
    BOTintSize += pw * ph
    if fr {                                          ; this frame on its own
        BOPicSize(file, &w, &h)
        bmp := RLTCanvas(Max(1, w), Max(1, h), &g, 0)
        BODrawPic(g, file, 0, 0, w, h), DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    } else
        bmp := RLTLoadImage(file)
    if !bmp
        return 0
    BOPaintHow(bmp, tint)
    return BOTintCache[key] := bmp
}
; recolours a bitmap: a gradient's text or a colour
BOPaintHow(bmp, tint) {
    if !IsNumber(tint) {
        if IsObject(grad := GRParse(tint))
            GRPaintBitmap(bmp, grad)
        return
    }
    w := 0, h := 0
    DllCall("gdiplus\GdipGetImageWidth", "ptr", bmp, "uint*", &w)
    DllCall("gdiplus\GdipGetImageHeight", "ptr", bmp, "uint*", &h)
    rc := Buffer(16, 0), NumPut("int", w, rc, 8), NumPut("int", h, rc, 12)
    bd := Buffer(32, 0)
    if DllCall("gdiplus\GdipBitmapLockBits", "ptr", bmp, "ptr", rc, "uint", 3, "int", 0x26200A, "ptr", bd)  ; read + write, ARGB
        return                                       ; (couldn't: as it is)
    stride := NumGet(bd, 8, "int"), scan := NumGet(bd, 16, "ptr"), rgb := tint & 0xFFFFFF
    loop h {
        row := scan + (A_Index - 1) * stride
        loop w {
            px := NumGet(row, (A_Index - 1) * 4, "uint")
            if px >> 24 = 0
                continue
            r := px >> 16 & 255, gg := px >> 8 & 255, b := px & 255
            if Max(r, gg, b) >= 70                   ; not the dark outline: the colour, solid
                NumPut("uint", (px & 0xFF000000) | rgb, row, (A_Index - 1) * 4)
        }
    }
    DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", bmp, "ptr", bd)
}

BOIsArt(file) => InStr(file, MODir "\art\") = 1      ; drawn in RLTools
BOSharp(l) {
    if l.kind != "image"
        return false
    BOPicSize(l.file, &iw, &ih)
    return iw && l.w >= iw && l.h >= ih && (BOIsArt(l.file) || !Mod(l.w, iw) && !Mod(l.h, ih))
}

; a picture made in RLTools into the list: a new layer (l = ""), or l's new picture; place {dx, yb, w, h}
BOPutPicture(l, file, place, name) {
    global BOSel
    at := 0
    for i, x in BOLayers
        if x = l
            at := i
    if !at {
        base := name, n := 2
        while BOHasName(name)
            name := base " " n++
        l := {kind: "image", file: "", div: 0, name: name, alpha: 100, hidden: false, tint: 0, keep: false, grad: "", ticks: []}
        BOPutOnTop(l), at := 1
    }
    l.file := file, l.dx := place.dx, l.yb := place.yb, l.w := place.w, l.h := place.h, BOSel := at
    BOAdded(), BOResizePanel()
    if DllCall("IsWindowVisible", "ptr", BOPanel.Hwnd)
        BORenderPanel()
}
; a new layer: layer 1, over the others, and selected
BOPutOnTop(l) {
    global BOSel := 1, BOScroll := 0, BOTkLayer
    BOLayers.InsertAt(1, l)
    if BOTkLayer                                     ; the ticks being edited moved down one
        BOTkLayer++
}
BOHasName(name) {
    for l in BOLayers
        if l.HasProp("name") && l.name = name
            return true
    return false
}

; PIXEL ART (the builder's grid editor) for this overlay: l = a picture layer, "" = a new one
global BOPxLayer := ""                               ; the layer open in the grid editor ("" = a new one)
BOPixelEdit(l := "") {
    global BOPxLayer := l
    OBPixelOpen({file: IsObject(l) ? l.file : "", name: IsObject(l) ? BOLayerName(l) : "Pixel Art"}, BOPixelDone.Bind(l), BOPanel)
}
; the grid editor's DRAW ON SCREEN: what's drawn becomes / changes its layer, and goes on there
BOPixelToScreen() {
    l := BOPxLayer, n := BOLayers.Length
    OBPixelClose(OBPxAny())
    if BOLayers.Length > n
        l := BOLayers[1]
    SDOpen(l)
}
BOPixelDone(l, file, cols, rows) {
    if IsObject(l) {                                 ; as big a pixel as before, from the same top-left
        BOPicSize(l.file, &iw, &ih)
        place := {dx: l.dx, yb: l.yb, w: iw ? Max(1, Round(cols * l.w / iw)) : cols, h: ih ? Max(1, Round(rows * l.h / ih)) : rows}
    } else {                                         ; over the health bar's middle
        k := cols <= 64 && rows <= 64 ? 2 : 1
        place := {dx: -cols * k // 2, yb: 118 + rows * k // 2, w: cols * k, h: rows * k}
    }
    BOPutPicture(l, file, place, "Pixel Art")
}

; a layer's gradient: shown live, saved when it's done
BOGradient(l) {
    Live(text) => (l.grad := text, BODraw())
    Ended(text) {
        l.grad := text
        BOSave(), BODraw(), BORenderPanel()
    }
    GREdit(BOLayerName(l), l.HasProp("grad") ? l.grad : "", Live, Ended)
}

; redraw while an animated GIF is showing, when its frame changes
BOAnimTick() {
    global BOAnimKey
    if !BOEnabled || !BOLayers.Length || !(RLTOverlayNow || BOEditing && RLTShownNow)
        return
    key := ""
    for l in BOLayers {                              ; a layer's picture, and each tick's own (user, test run 10)
        files := l.file != "" && !BLIsLive(l) && l.kind != "name" ? [l.file] : []
        if l.HasProp("ticks")
            for tk in l.ticks
                if tk.file != ""
                    files.Push(tk.file)
        for f in files
            if (a := BOAnim(f)).delays.Length > 1
                key .= BOGifFrame(a.delays, A_TickCount - BOAnimT0) ","
    }
    if key != "" && key != BOAnimKey
        BOAnimKey := key, BODraw()
}


; ------------------------------------------------------------------ drawing
; a picture, ticks or range layer into g, w x h (not its opacity)
BOPaintLayer(g, l, w, h) {
    if l.kind = "range"
        return BLPaintRange(g, l, w, h)
    if l.kind = "name"
        return DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", BNArt(l, w, h), "int", 0, "int", 0, "int", w, "int", h)
    if BOSharp(l)                                                 ; pixel art made bigger stays sharp
        DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5)
    how := BOHow(l)
    if l.kind = "image" {
        if how != "" && (tb := BOTinted(l.file, how))             ; recoloured (DEF. FRAME)
            DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", tb, "int", 0, "int", 0, "int", w, "int", h)
        else
            BODrawPic(g, l.file, 0, 0, w, h)
        return
    }
    ; bar ticks: each its own picture or drawn; in the layer's colour, or where each is along its gradient (2026-12-08)
    stubs := BOTicks(w, h, l.div), o := how = "" || IsNumber(how) ? "" : GRParse(how), geo := IsObject(o) ? GRGeo(o, w, h) : ""
    loop l.div - 1 {
        tk := BOTickOf(l, A_Index)
        c := IsObject(o) ? GRAt(o, GRSpot(geo, w * A_Index / l.div, h / 2)) : how
        if tk.file != "" {                                        ; one picture per tick (user, 2026-11-30)
            BOPicSize(tk.file, &iw, &ih)
            pr := BOTickPicRect(w, h, l.div, A_Index, tk, iw, ih)
            if c != "" && (tb := BOTinted(tk.file, c))
                OBDrawSlice(g, tb, pr.x, pr.y, pr.w, pr.h, 0, 0, iw, ih, BOTickAlpha(tk))
            else
                BODrawPic(g, tk.file, pr.x, pr.y, pr.w, pr.h, BOTickAlpha(tk))
        } else if stubs.Length >= 2 * A_Index
            for t in [stubs[2 * A_Index - 1], stubs[2 * A_Index]] {   ; a dark tick with a copper line
                RLChamfer(g, t.x, t.y, t.w, t.h, 0, BOFade(RL.dark, BOTickAlpha(tk)))
                RLChamfer(g, t.x, t.y, 1, t.h, 0, BOFade(c = "" ? RL.copper : c, BOTickAlpha(tk)))
            }
    }
}

BODraw() {
    global BOLast
    if !BOEnabled || !(RLTOverlayNow || (BOEditing || BOKeepAny()) && RLTShownNow)
        return BOHideAll()
    BOClient(&cx, &cy, &cw, &ch)
    BOFrameCover()
    while BOWins.Length < BOLayers.Length
        BOWins.Push(RLTOverlayNew(true))
    barOn := BLAny("bar"), cover := barOn ? BLCoverStart() : ""
    for i, l in BOLayers {
        if BLIsLive(l) {                                          ; a live recolour: BarLiveRun.ahk draws it
            if BOWins[i].shown
                RLTOverlayHide(BOWins[i])
            continue
        }
        BLExclude(BOWins[i], l.kind = "range" && barOn)
        r := BOPlace(l, cx, cy, cw, ch, BLOff)
        bmp := RLTCanvas(Max(4, r.w), Max(4, r.h), &g, 0)
        DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 7)
        DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
        keep := l.HasProp("keep") && l.keep
        BOWins[i].dim := !keep, BOWins[i].dimTo := BLInvHide ? 0 : 0.2
        if l.HasProp("hidden") && l.hidden || !keep && !RLTOverlayNow && !BOEditing {   ; eye shut (user, 2026-12-01)
            DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
            if i <= BOWins.Length && BOWins[i].shown
                RLTOverlayHide(BOWins[i])
            continue
        }
        BOPaintLayer(g, l, r.w, r.h)
        if IsObject(cover) && l.kind != "range"                   ; what it hides of the bars being recoloured
            BLCoverAdd(cover, bmp, r, cx, cy, cw, ch)
        editing := BOEditing && i = BOSel                         ; only the selected layer is edited
        if editing {
            RLChamfer(g, 0, 0, r.w, r.h, 0, 0x30E6AB71)
            MODrawHandles(g, r.w, r.h)
        }
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
        BOWins[i].alpha := Round(255 * BOLayerAlpha(l) / 100)      ; the layer's opacity (user, 2026-11-30)
        RLTOverlayDraw(BOWins[i], bmp, r.x, r.y, 1)
        RLTOverlayClickThrough(BOWins[i], !editing)
        DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    }
    if IsObject(cover)
        BLCoverEnd(cover)
    BLSync(), BOStack()
    loop BOWins.Length - BOLayers.Length                          ; layers that were removed
        if BOWins[BOLayers.Length + A_Index].shown
            RLTOverlayHide(BOWins[BOLayers.Length + A_Index])
    RLTKeepPanelsOnTop()                                          ; the layers never cover an open panel
    BOLast := cx "," cy "," cw "," ch "," RLTOverlayNow
}

; a layer higher on the list is drawn over the ones below it (user, test run 10): put each on top, the last one first
BOStack() {
    if !BOEnabled
        return
    Top(hwnd) => hwnd ? DllCall("SetWindowPos", "ptr", hwnd, "ptr", -1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13) : 0
    loop Min(BOLayers.Length, BOWins.Length) {
        i := BOLayers.Length + 1 - A_Index
        if i <= BOWins.Length
            Top(BLIsLive(BOLayers[i]) ? BLWinOf(i) : BOWins[i].shown ? BOWins[i].hwnd : 0)
    }
    if BOEditing && BOSel >= 1 && BOSel <= BOWins.Length          ; the edited layer on top of the others
        Top(BOWins[BOSel].hwnd)
    RLTKeepPanelsOnTop()
}

; keep the layers on the window if it moves or changes size
BOWatch() {
    if !BOEnabled || !(RLTOverlayNow || BOKeepAny() && RLTShownNow) || BOEditing || !BOLayers.Length
        return
    BOClient(&cx, &cy, &cw, &ch)
    if RLTOverlayNow && BLLookShift(cx, cy, cw, ch)
        return BODraw()
    if cx "," cy "," cw "," ch "," RLTOverlayNow != BOLast
        BODraw()
}

; ------------------------------------------------------------------ edit on screen (the selected layer)
BOStartEditing() {
    if BOSel >= 1 && BOSel <= BOLayers.Length && BLIsLive(BOLayers[BOSel]) {
        ToolTip "This one sits on the game's own bar by itself. Pick another layer to move."
        return SetTimer(() => ToolTip(), -3000)
    }
    global BOEditing := true
    if !BOEnabled
        BOOn(), IniWrite(1, RLTINI, "Features", "BarOverlay")
    BODraw()
}

BOStopEditing() {
    global BOEditing := false
    BOSave()
    BODraw()
}

BOClick(wParam, lParam, msg, hwnd) {
    if hwnd = BOPanel.Hwnd || hwnd = BOPanelPic.Hwnd
        return BOPanelClick()
    if !BOEditing || BOSel < 1 || BOSel > BOWins.Length || BOSel > BOLayers.Length || BLIsLive(BOLayers[BOSel])
        return
    if hwnd = BOWins[BOSel].hwnd {
        SetTimer BODragLoop.Bind(BOSel), -1
        return 0
    }
}

; drag the body = move; a corner = resize keeping the shape; an edge = stretch that way (like the mana overlay)
BODragLoop(i) {
    l := BOLayers[i], w := BOWins[i]
    MouseGetPos &sx, &sy
    x0 := w.x, y0 := w.y, w0 := l.w, h0 := l.h, moved := false
    lx := sx - x0, ly := sy - y0, grab := 0
    for k, p in MOHandlePoints(w0, h0)
        if Abs(lx - p[1]) <= 9 && Abs(ly - p[2]) <= 9
            grab := k
    BOClient(&cx, &cy, &cw, &ch)
    while GetKeyState("LButton", "P") {
        MouseGetPos &mx, &my
        dx := mx - sx, dy := my - sy
        if !moved && !dx && !dy {                                 ; (only a click: it stays as it is)
            Sleep 16
            continue
        }
        moved := true, nx := x0, ny := y0, nw := w0, nh := h0
        if grab = 0
            nx += dx, ny += dy
        else if grab <= 4 {
            left := grab = 1 || grab = 3, top := grab <= 2
            f := Max((w0 + (left ? -dx : dx)) / w0, (h0 + (top ? -dy : dy)) / h0, 0.05)
            nw := w0 * f, nh := h0 * f
            nx := left ? x0 + w0 - nw : x0, ny := top ? y0 + h0 - nh : y0
        } else if grab <= 6 {
            nh := Max(6, grab = 5 ? h0 - dy : h0 + dy), ny := grab = 5 ? y0 + h0 - nh : y0
        } else {
            nw := Max(8, grab = 7 ? w0 - dx : w0 + dx), nx := grab = 7 ? x0 + w0 - nw : x0
        }
        l.dx := Round(nx - cx - cw // 2), l.yb := Round(cy + ch - ny), l.w := Round(nw), l.h := Round(nh)
        BODraw()
        Sleep 16
    }
    BOSave()
}

; ------------------------------------------------------------------ CUSTOMIZE panel
global BOPW := 520, BOPH := 300, BOPZones := Map(), BOAdding := false, BOScroll := 0
global BORowsTop := 116, BORowH := 38
global BOPanel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "General overlay")
BOPanel.BackColor := "2A1F14"
BOPanel.MarginX := 0, BOPanel.MarginY := 0
global BOPanelPic := BOPanel.AddPicture("x0 y0 w1600 h1600 +0xE")

BOExtras() => [{zone: "x:BarOverlay:custom", label: "CUSTOMIZE"}]
BOExtra(action) {
    if action = "custom"
        BOOpenPanel()
}

; as tall as the layers need, up to the screen; more than that scrolls with the mouse wheel
BOPanelHeight() {
    try {
        WinGetPos , &my, , , RLTMenu
        MonitorGetWorkArea(MonitorUnder(0, my), , &t, , &b)
        room := b - t - 40
    } catch
        room := 900
    return Min(BORowsTop + Max(1, Min(10, BOLayers.Length)) * BORowH + 64, Max(300, room))   ; 10 rows, then scroll
}

BOOpenPanel() {
    global BOPH := BOPanelHeight()
    WinGetPos &mx, &my, &mw, &mh, RLTMenu
    BOPanel.Show("x" (mx + mw + 8) " y" my " w" BOPW " h" BOPH)
    RLTFront(BOPanel)
    DllCall("SetWindowRgn", "ptr", BOPanel.Hwnd, "ptr", RLRgn(0, 0, BOPW, BOPH), "int", 1)
    BORenderPanel()
}

; the panel's height follows the number of layers
BOResizePanel() {
    global BOPH
    if !DllCall("IsWindowVisible", "ptr", BOPanel.Hwnd)
        return
    h := BOPanelHeight()
    if h != BOPH {
        BOPH := h
        WinGetPos &px, &py, , , BOPanel
        BOPanel.Move(px, py, BOPW, BOPH)
        DllCall("SetWindowRgn", "ptr", BOPanel.Hwnd, "ptr", RLRgn(0, 0, BOPW, BOPH), "int", 1)
    }
}

BOClosePanel() {
    if BOEditing
        BOStopEditing()
    BOPanel.Hide()
}

BOLayerName(l) => l.HasProp("name") && l.name != "" ? l.name : l.kind = "ticks" ? "Bar Ticks" (l.file != "" ? ": " RegExReplace(l.file, "^.*\\") : "")
    : "Image: " RegExReplace(l.file, "^.*\\")

BOMaxScroll() => Max(0, BOLayers.Length * BORowH - (BOPH - 64 - BORowsTop))

BORenderPanel() {
    global BOPZones := Map(), BOSel, BOScroll
    BOSel := Max(1, Min(BOSel, BOLayers.Length)), BOScroll := Max(0, Min(BOScroll, BOMaxScroll()))
    bmp := RLTCanvas(BOPW, BOPH, &g)
    RLFrame(g, 0, 0, BOPW, BOPH)
    RLText(g, "GENERAL OVERLAY", 18, 12, 300, 26, 18, RL.gold, 0)
    BOPZones["close"] := [BOPW - 40, 12, 26, 26]
    RLText(g, "✕", BOPW - 40, 12, 26, 26, 16, RL.gold)
    for b in [["add", "ADD ASSETS ▾", 20, 140], ["edit", BOEditing ? "DONE" : "EDIT ON SCREEN", BOPW - 20 - 140, 140]] {
        BOPZones[b[1]] := [b[3], 50, b[4], 30]
        RLBox(g, b[3], 50, b[4], 30, b[1] = "edit" && BOEditing ? "selected" : "normal")
        RLText(g, b[2], b[3], 50, b[4], 30, 12, RL.ink)
    }
    RLText(g, "LAYERS (top = in front): click, triple-click renames, drag or ▲▼", 20, 90, BOPW - 40, 20, 12, RL.gold, 0)
    if !BOLayers.Length
        RLText(g, "None yet. ADD ASSETS > BAR TICKS puts 5 parts on the health bar.", 20, BORowsTop, BOPW - 40, 24, 12, RL.fill, 0)
    bottom := BOPH - 64
    RW := BOPW - 18                                  ; the rows; the scroll bar goes on their right
    for i, l in BOLayers {
        y := BORowsTop + (i - 1) * BORowH - BOScroll
        if y < BORowsTop - 2 || y + 32 > bottom
            continue
        RLBox(g, 16, y, RW - 32, 32, i = BOSel ? "selected" : "normal")
        hid := l.HasProp("hidden") && l.hidden                       ; the eye: show / hide this layer
        BOPZones["vis:" i] := [20, y + 5, 24, 22], RLBox(g, 20, y + 5, 24, 22, "input")
        RLPixelArt(g, hid ? OBEyeShut : OBEyeOpen, 25, y + 13, 1, Map("K", RL.ink))
        BOPZones["row:" i] := [46, y, 166, 32]
        RLText(g, i ". " BOLayerName(l), 50, y, 162, 32, 12, hid ? RL.disText : RL.ink, 0)
        x := 214
        if l.kind = "ticks" {
            BOPZones["div:" i] := [x, y + 3, 70, 26], RLBox(g, x, y + 3, 70, 26, "normal")
            RLText(g, l.div " PARTS", x, y + 3, 70, 26, 11, RL.ink), x += 74
        }
        ; image: ASSET swaps its picture; bar ticks: EDIT opens the tick editor (user, 2026-11-30); range: its from - to;
        ; lives / days: the tile's colour; temperature: its tick's; health: the numbers on it
        if l.kind != "bar" || l.file = "temp" || l.file = "health" {
            BOPZones["pic:" i] := [x, y + 3, 66, 26], RLBox(g, x, y + 3, 66, 26, "normal")
            rg := l.kind = "range" ? BLRange(l.div) : ""
            RLText(g, l.kind = "ticks" ? "EDIT" : l.kind = "range" ? rg.a "-" rg.b " %" : l.kind = "count" ? "TILE" : l.kind = "bar" ? (l.file = "health" ? "TEXT" : "TICK") : l.kind = "hotbar" ? "EDIT" : l.kind = "name" ? "TEXT" : BOIsArt(l.file) ? "DRAW ▾" : "ASSET"
                , x, y + 3, 66, 26, 11, RL.ink), x += 70
        }
        BOPZones["op:" i] := [x, y + 3, 16, 26], RLBox(g, x, y + 3, 16, 26, "normal"), RLTOpacityIcon(g, x + 4, y + 12)
        {                                                            ; its colour (ORIGINAL = as it is)
            x += 20, tn := l.HasProp("tint") ? l.tint : 0, ca := l.kind = "hotbar" && (hm := HBRead(l.grad)).Has("card") ? hm["card"] : ""
            if ca is Integer                                         ; the hotbar: its cards' colour
                tn := ca
            BOPZones["col:" i] := [x, y + 3, 26, 26], RLBox(g, x, y + 3, 26, 26, "normal")
            if l.HasProp("grad") && IsObject(gr := GRParse(ca is Integer || ca = "" ? l.grad : ca))
                GRDrawStrip(g, gr, x + 6, y + 9, 14, 14)
            else if tn
                RLChamfer(g, x + 6, y + 9, 14, 14, 0, tn)
            else
                RLText(g, "C", x, y + 3, 26, 26, 11, RL.ink)
        }
        ax := RW - 32 - 62                         ; ▲ over ▼, narrow
        BOPZones["up:" i] := [ax, y + 2, 22, 14], RLBox(g, ax, y + 2, 22, 14, "normal")
        RLPixelArt(g, ["...K...", "..KKK..", ".KKKKK."], ax + 7, y + 7, 1, Map("K", RL.ink))
        BOPZones["dn:" i] := [ax, y + 16, 22, 14], RLBox(g, ax, y + 16, 22, 14, "normal")
        RLPixelArt(g, [".KKKKK.", "..KKK..", "...K..."], ax + 7, y + 21, 1, Map("K", RL.ink))
        BOPZones["rm:" i] := [RW - 32 - 34, y + 3, 28, 26], RLBox(g, RW - 32 - 34, y + 3, 28, 26, "normal")
        RLText(g, "✕", RW - 32 - 34, y + 3, 28, 26, 12, RL.ink)
        if BLIsLive(l)                                                ; (nothing more for a live recolour)
            continue
        kp := l.HasProp("keep") && l.keep                             ; ⋮ : more for this layer
        BOPZones["more:" i] := [RW - 32 - 4, y + 3, 16, 26], RLBox(g, RW - 32 - 4, y + 3, 16, 26, kp ? "selected" : "normal")
        RLPixelArt(g, ["KK", "KK", "..", "KK", "KK", "..", "KK", "KK"], RW - 32 + 3, y + 8, 1, Map("K", RL.ink))
    }
    if BOMaxScroll() {                               ; the scroll bar (user, test run 9)
        tr := BOScrollTrack(), th := BOScrollThumb(tr)
        BOPZones["sbar"] := [tr.x - 2, tr.y, tr.w + 4, tr.h]
        RLChamfer(g, tr.x, tr.y, tr.w, tr.h, 1, 0xFF1A130C)
        RLChamfer(g, tr.x, th.y, tr.w, th.h, 1, RL.copper)
        RLChamfer(g, tr.x + 1, th.y + 1, tr.w - 2, th.h - 2, 1, RL.fill)
    }
    if BOMaxScroll()
        RLText(g, "Mouse wheel scrolls the list.", 20, bottom - 2, BOPW - 40, 16, 10, 0xFFC9B79C, 0)
    RLText(g, "Edit on screen: the selected layer. Drag to move, corners resize, edges stretch.", 20, bottom + 14
        , BOPW - 40, 18, 11, 0xFFC9B79C, 0)
    RLText(g, "Bar ticks and ranges: put the box over the health, hunger or tox bar. GIFs play.", 20, bottom + 30
        , BOPW - 40, 18, 11, 0xFFC9B79C, 0)
    RLText(g, "RECOLOUR follows the game by itself (it isn't in screenshots or recordings).", 20, bottom + 46, BOPW - 40, 18, 11, 0xFFC9B79C, 0)
    RLTShow(bmp, g, BOPanelPic)
}

BOPanelZoneAt() {
    MouseGetPos &mx, &my
    WinGetPos &px, &py, , , BOPanel
    for k, r in BOPZones
        if mx - px >= r[1] && mx - px < r[1] + r[3] && my - py >= r[2] && my - py < r[2] + r[4]
            return k
    return ""
}

BOPanelClick() {
    if (k := BOPanelZoneAt()) != "" {
        SetTimer(BODoZone.Bind(k), -1)
        return 0
    }
    PostMessage 0xA1, 2, , , BOPanel                 ; drag the panel by empty space
    return 0
}

; the scroll bar: its track beside the rows, and the thumb's place on it
BOScrollTrack() => {x: BOPW - 24, y: BORowsTop, w: 10, h: BOPH - 64 - BORowsTop - 4}
BOScrollThumb(tr) {
    vis := BOPH - 64 - BORowsTop, total := Max(1, BOLayers.Length * BORowH)
    h := Max(20, Min(tr.h, Round(tr.h * vis / total))), m := BOMaxScroll()
    return {y: tr.y + (m ? Round((tr.h - h) * BOScroll / m) : 0), h: h}
}

; click or drag on the scroll bar: the list follows, a whole row at a time (no half rows)
BOScrollDrag() {
    global BOScroll
    WinGetPos , &py, , , BOPanel
    tr := BOScrollTrack(), th := BOScrollThumb(tr), last := -1
    loop {
        MouseGetPos , &my
        f := Max(0, Min(1, (my - py - tr.y - th.h / 2) / Max(1, tr.h - th.h)))
        BOScroll := Round(f * BOMaxScroll() / BORowH) * BORowH
        if BOScroll != last
            last := BOScroll, BORenderPanel()
        if !GetKeyState("LButton", "P")
            break
        Sleep 20
    }
}

BOWheel(wParam, lParam, msg, hwnd) {
    global BOScroll
    if hwnd != BOPanel.Hwnd && hwnd != BOPanelPic.Hwnd || !BOMaxScroll()
        return
    BOScroll += (wParam << 32 >> 48) > 0 ? -BORowH : BORowH            ; the signed high word: + = away
    BORenderPanel()
    return 0
}

BODoZone(z) {
    static lastRow := 0, lastAt := 0                 ; a double-click on a layer's name renames it
    global BOSel, BOAdding
    if z = "close"
        return BOClosePanel()
    if z = "edit"
        BOEditing ? BOStopEditing() : BOStartEditing()
    else if z = "add"
        return BOAddMenuShow()
    else if z = "sbar"
        return BOScrollDrag()
    else if z = "newticks"
        BOPutOnTop(BONewTicks()), BOAdded()
    else if z = "newrange"
        BOPutOnTop(BLNewRange()), BOAdded()
    else if z = "newname"
        return RLTAsk("The name to write (in the game's letters)", "", BNAdd, , , 260)
    else if z = "newbar" {
        WinGetPos &wx, &wy, , , BOPanel
        return RLTDropdown(["HEALTH BAR", "HUNGER BAR", "TOXICITY BAR", "TEMPERATURE", "LIVES NUMBER", "DAYS NUMBER", "HOTBAR", "% OVER HUNGER / TOX"], wx + 20, wy + 82, 180, BOAddLive)
    }
    else if z = "newimg" {
        if (f := BOPickImage()) != "" {
            BOPicSize(f, &iw, &ih)
            iw := Max(8, iw), ih := Max(6, ih)                      ; actual size, centred on the health bar
            BOPutOnTop({kind: "image", file: f, div: 0, dx: -iw // 2, yb: 118 + ih // 2, w: iw, h: ih})
            BOAdded()
        }
    } else if z = "newframe" {                       ; the game's own frame round the health bar group (user, 2026-12-01)
        BOPutOnTop({kind: "image", file: BODefFrame, div: 0, dx: -208, yb: 139, w: 416, h: 56, name: "Def. Frame"
            , alpha: 100, hidden: false, tint: 0, grad: ""})
        BOAdded()
    } else if z = "newpixel" {
        WinGetPos &wx, &wy, , , BOPanel              ; on a grid, or right on the screen (user, 2026-12-06: both are pixel art)
        return RLTDropdown(["DRAW ON A GRID", "DRAW ON SCREEN"], wx + 20, wy + 82, 180, (it) => it = "DRAW ON SCREEN" ? SDOpen() : BOPixelEdit())
    } else if RegExMatch(z, "^(row|div|pic|up|dn|rm|op|vis|col|more):(\d+)$", &m) && m[2] <= BOLayers.Length {
        i := Integer(m[2]), l := BOLayers[i]
        switch m[1] {
            case "op":
                return RLTAsk("Layer " i " opacity % (0-100)", BOLayerAlpha(l), BOSetLayerAlpha.Bind(l))
            case "vis":
                l.hidden := !(l.HasProp("hidden") && l.hidden)
            case "more":
                kp := l.HasProp("keep") && l.keep
                MouseGetPos &mx, &my
                items := [(kp ? "✓ " : "") "KEEP ON SCREEN", "(always shows, never fades)"]
                if l.kind = "image"
                    items.Push("EDIT ITS PIXELS")
                if l.kind = "image" && BOIsArt(l.file)   ; only pixel art (user, 2026-12-08)
                    items.Push("DRAW ON SCREEN")
                if l.kind = "name"
                    items.Push("OUTLINE COLOUR")
                return RLTDropdown(items, mx, my, 240, BOMore.Bind(l))
            case "col":
                if l.kind = "hotbar"
                    return HEOpen(l)
                return BOColorMenu(l, "tint")
            case "row":
                if lastRow = i && A_TickCount - lastAt < DllCall("GetDoubleClickTime") {   ; double-click: rename
                    lastRow := 0
                    return RLTAsk("Rename layer " i, BOLayerName(l), BORename.Bind(l))
                }
                lastRow := i, lastAt := A_TickCount
                BOSel := i
                BORenderPanel()
                BODraw()
                return BORowDrag(i)                  ; hold and drag the name to reorder
            case "rm":
                BOTkPanel.Hide()                         ; the tick editor follows a layer number
                BOLayers.RemoveAt(i), BOSel := Min(BOSel, BOLayers.Length), HERender()      ; (its editor closes)
            case "up":
                BOTkPanel.Hide()                         ; the tick editor follows a layer number
                BOMove(BOLayers, i, i - 1), BOSel := Max(1, i - 1)
            case "dn":
                BOTkPanel.Hide()                         ; the tick editor follows a layer number
                BOMove(BOLayers, i, i + 1), BOSel := Min(BOLayers.Length, i + 1)
            case "div":
                l.div := BONextDiv(l.div)
            case "pic":
                if l.kind = "ticks"
                    return BOTicksOpen(i)            ; the tick editor
                if l.kind = "hotbar"
                    return HEOpen(l)
                if l.kind = "count" || l.kind = "bar"
                    return BOColorMenu(l, "div")     ; the tile behind the number, the temperature's tick
                if l.kind = "name"
                    return RLTAsk("The name", l.file, BNSetText.Bind(l), , , 260)
                if l.kind = "range" {
                    rg := BLRange(l.div)
                    return RLTAsk("Range: from - to % (like 30-50)", rg.a "-" rg.b, BLSetRange.Bind(l))
                }
                if BOIsArt(l.file) {                 ; drawn here: draw on, or swap it for another picture
                    MouseGetPos &mx, &my
                    return RLTDropdown(["EDIT ITS PIXELS", "DRAW ON SCREEN", "CHOOSE A PICTURE"], mx, my, 200, BOMore.Bind(l))
                }
                if (f := BOPickImage()) != ""
                    l.file := f
        }
        BOSave()
        BODraw()
    }
    BOResizePanel()
    BORenderPanel()
}

BOAddLive(item) {
    if item = "HOTBAR" {
        for i, l in BOLayers
            if l.kind = "hotbar" {                   ; one is enough: it has every slot
                global BOSel := i
                BORenderPanel()
                ToolTip "The hotbar is already in the list."
                SetTimer(() => ToolTip(), -3000)
                return HEOpen(l)
            }
        if BOEditing
            BOStopEditing()
        return (BOPutOnTop(HBNew()), BOAdded(), BOResizePanel(), BORenderPanel(), HEOpen(BOLayers[1]))
    }
    for p in [["HEALTH", "bar", "health"], ["HUNGER", "bar", "hunger"], ["TOX", "bar", "tox"], ["TEMP", "bar", "temp"], ["LIVES", "count", "lives"], ["DAYS", "count", "days"], ["%", "bar", "pct"]]
        if InStr(item, p[1]) = 1 {
            if BOEditing
                BOStopEditing()
            BOPutOnTop(BLNew(p[2], p[3])), BOAdded(), BOResizePanel(), BORenderPanel()
        }
}

; a layer's ⋮ / DRAW ▾ choices
BOMore(l, item) {
    if InStr(item, "KEEP")
        l.keep := !(l.HasProp("keep") && l.keep)
    else if item = "OUTLINE COLOUR"
        return BOColorMenu(l, "div")
    else if item = "EDIT ITS PIXELS"
        return BOPixelEdit(l)
    else if item = "DRAW ON SCREEN"
        return SDOpen(l)
    else if item = "CHOOSE A PICTURE" && (f := BOPickImage()) != ""
        l.file := f
    else
        return
    BOSave(), BODraw(), BORenderPanel()
}

; the colour list for a layer: which = "tint" (its colour), "div" (a counter's tile, a name's outline; no gradient there)
BOColorMenu(l, which) {
    names := which = "tint" ? ["ORIGINAL", "GRADIENT…"] : l.file = "temp" ? ["LIKE DEF. FRAME", "ORIGINAL"] : ["ORIGINAL"]
    if l.file = "pct"
        names := ["ORIGINAL"]                        ; (its text is one colour)
    for p in OBPalette
        names.Push(p[1])
    names.Push("PICK FROM SCREEN", "CUSTOM…")
    MouseGetPos &mx, &my
    RLTDropdown(names, mx, my, 180, which = "tint" ? BOTintPick.Bind(l) : BOTilePick.Bind(l), "")
}
BOTilePick(l, item) {
    Put(c) => (l.div := c, BOSave(), BODraw(), BORenderPanel())
    if item = "PICK FROM SCREEN"
        return OBScreenPick(Put)
    if item = "CUSTOM…" {
        BOPanel.Opt("+OwnDialogs")
        if c := OBAskColor(l.div ? l.div : l.kind = "name" ? 0xFF423529 : l.file = "temp" ? 0xFFE5B779 : l.file = "health" ? 0xFFFFFFFF : 0xFFFFF3E2)
            Put(c)
        return
    }
    if item = "ORIGINAL" && l.file = "temp"          ; the game's own copper (0 = DEF. FRAME's colour)
        return Put(0xFFE5B779)
    if item = "ORIGINAL" || item = "LIKE DEF. FRAME"
        return Put(0)
    for p in OBPalette
        if p[1] = item
            return Put(p[2])
}

BOTintPick(l, item) {
    c := -1
    if item = "GRADIENT…"
        return BOGradient(l)
    if item = "ORIGINAL"
        c := 0
    else if item = "PICK FROM SCREEN"
        return OBScreenPick((v) => (l.tint := v, l.grad := "", BOSave(), BODraw(), BORenderPanel()))
    else if item = "CUSTOM…" {
        BOPanel.Opt("+OwnDialogs")
        c := OBAskColor(l.HasProp("tint") && l.tint ? l.tint : 0xFFE6AB71)
        if !c
            return
    } else
        for p in OBPalette
            if p[1] = item
                c := p[2]
    if c >= 0
        l.tint := c, l.grad := "", BOSave(), BODraw(), BORenderPanel()     ; a plain colour replaces a gradient
}

BORename(l, text) {
    l.name := Trim(StrReplace(StrReplace(text, "|"), ";"))
    BOSave(), BORenderPanel()
}
BOSetLayerAlpha(l, text) {
    l.alpha := BOAlphaPct(text)
    BOSave(), BODraw(), BORenderPanel()
}
BOSetTickAlpha(tk, text) {
    tk.alpha := BOAlphaPct(text)
    BOSave(), BODraw(), BOTkRender()
}

; while the button is held on a layer's name: drop it where the mouse is let go
BORowDrag(i) {
    WinGetPos , &py, , , BOPanel
    while GetKeyState("LButton", "P") {
        Sleep 20
        MouseGetPos , &my
        to := Max(1, Min(BOLayers.Length, (my - py - BORowsTop + BOScroll) // BORowH + 1))
        if to != i {
            BOTkPanel.Hide()                         ; the tick editor follows a layer number
            BOMove(BOLayers, i, to)
            global BOSel := to
            i := to
            BORenderPanel()
            BODraw()
        }
    }
    BOSave()
}

BOAdded() {
    BOSave()
    if !BOEnabled
        BOOn(), IniWrite(1, RLTINI, "Features", "BarOverlay")
    BODraw()
}

BOPickImage() {
    BOPanel.Opt("+OwnDialogs")
    return FileSelect(1, MODir "\overlays", "Choose a picture for the general overlay", "Images (*.png; *.gif; *.jpg; *.jpeg)")
}

; ------------------------------------------------------------------ the ADD ASSETS dropdown
; a small menu-styled list right under the button, on top of everything (user, 2026-11-30); it closes when
; something else is clicked
global BOAddMenu := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +Owner" BOPanel.Hwnd, "Add assets")
BOAddMenu.BackColor := "2A1F14"
BOAddMenu.MarginX := 0, BOAddMenu.MarginY := 0
global BOAddMenuPic := BOAddMenu.AddPicture("x0 y0 w140 h300 +0xE")
global BOAddMenuItems := [["newimg", "IMAGE"], ["newticks", "BAR TICKS"], ["newrange", "BAR RANGE"], ["newbar", "RECOLOUR ▾"], ["newname", "NAME"], ["newframe", "DEF. FRAME"], ["newpixel", "PIXEL ART"]]

BOAddMenuShow() {
    WinGetPos &px, &py, , , BOPanel
    mh := 8 + BOAddMenuItems.Length * 34
    BOAddMenu.Show("x" (px + 20) " y" (py + 82) " w140 h" mh)
    RLTFront(BOAddMenu)
    bmp := RLTCanvas(140, mh, &g)
    RLFrame(g, 0, 0, 140, mh)
    for i, it in BOAddMenuItems {
        RLBox(g, 6, 6 + (i - 1) * 34, 128, 30, "normal")
        RLTextFit(g, it[2], 6, 6 + (i - 1) * 34, 128, 30, 12, RL.ink)
    }
    RLTShow(bmp, g, BOAddMenuPic)
    SetTimer RLTP(BOAddMenuWatch), 100
}

BOAddMenuWatch() {
    if !DllCall("IsWindowVisible", "ptr", BOAddMenu.Hwnd)
        return SetTimer(RLTP(BOAddMenuWatch), 0)
    if WinExist("A") != BOAddMenu.Hwnd                ; clicked elsewhere: close
        BOAddMenu.Hide(), SetTimer(RLTP(BOAddMenuWatch), 0)
}

BOAddMenuClick(wParam, lParam, msg, hwnd) {
    if hwnd != BOAddMenu.Hwnd && hwnd != BOAddMenuPic.Hwnd
        return
    MouseGetPos , &my
    WinGetPos , &wy, , , BOAddMenu
    i := (my - wy - 6) // 34 + 1
    BOAddMenu.Hide()
    if i >= 1 && i <= BOAddMenuItems.Length
        SetTimer(BODoZone.Bind(BOAddMenuItems[i][1]), -1)
    return 0
}
OnMessage(0x201, RLTP(BOAddMenuClick))

; ------------------------------------------------------------------ the tick editor (a bar ticks layer's EDIT)
; one row per tick: ASSET (its own picture, GIFs play), W and H (- / +; AUTO = as tall as the bar, as wide as keeps
; the picture's shape), DEFAULT (back to the drawn tick)
global BOTkLayer := 0, BOTkZones := Map(), BOTkW := 478, BOTkH := 300, BOTkScroll := 0
global BOTkPanel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Bar ticks")
BOTkPanel.BackColor := "2A1F14"
BOTkPanel.MarginX := 0, BOTkPanel.MarginY := 0
global BOTkPic := BOTkPanel.AddPicture("x0 y0 w1600 h1600 +0xE")
OnMessage(0x201, RLTP(BOTkClick))

BOTicksOpen(i) {
    global BOTkLayer := i, BOTkScroll := 0
    l := BOLayers[i]
    if !l.HasProp("ticks")
        l.ticks := []
    while l.ticks.Length < l.div - 1                 ; one entry per tick (an older layer-wide picture fills them)
        l.ticks.Push({file: l.file, w: 0, h: 0})
    l.file := ""
    global BOTkH := 70 + Min(10, l.div - 1) * 38 + 30
    WinGetPos &px, &py, &pw, &ph, BOPanel            ; under the General Overlay panel (user, test run 9)
    MonitorGetWorkArea(MonitorUnder(px + 10, py + 10), , , , &wb)
    ty := py + ph + 8 + BOTkH > wb ? Max(0, wb - BOTkH) : py + ph + 8
    BOTkPanel.Show("x" px " y" ty " w" BOTkW " h" BOTkH)
    RLTFront(BOTkPanel)
    DllCall("SetWindowRgn", "ptr", BOTkPanel.Hwnd, "ptr", RLRgn(0, 0, BOTkW, BOTkH), "int", 1)
    BOTkRender()
}

BOTkRender() {
    global BOTkZones := Map()
    if BOTkLayer < 1 || BOTkLayer > BOLayers.Length || BOLayers[BOTkLayer].kind != "ticks"
        || !BOLayers[BOTkLayer].HasProp("ticks")     ; its layer was moved or removed
        return BOTkPanel.Hide()
    l := BOLayers[BOTkLayer]
    bmp := RLTCanvas(BOTkW, BOTkH, &g)
    RLFrame(g, 0, 0, BOTkW, BOTkH)
    RLText(g, "BAR TICKS (layer " BOTkLayer ")", 18, 12, 300, 26, 18, RL.gold, 0)
    BOTkZones["close"] := [BOTkW - 40, 12, 26, 26]
    RLText(g, "✕", BOTkW - 40, 12, 26, 26, 16, RL.gold)
    loop l.div - 1 {
        k := A_Index, y := 50 + (k - 1) * 38 - BOTkScroll * 38
        if y < 48 || y + 32 > BOTkH - 28
            continue
        tk := l.ticks[k]
        RLBox(g, 16, y, BOTkW - 32, 32, tk.file != "" ? "selected" : "normal")
        RLText(g, "Tick " k " (" Round(100 * k / l.div) " %)", 26, y + 1, 150, 16, 11, RL.ink, 0)
        RLText(g, (tk.file != "" ? RegExReplace(tk.file, "^.*\\") : "drawn") "  " (tk.w ? tk.w : "auto") "×" (tk.h ? tk.h : "auto")
            . (BOTickAlpha(tk) < 100 ? "  " BOTickAlpha(tk) "%" : "")
            , 26, y + 15, 150, 16, 10, RL.disText, 0)
        x := 178
        for b in [["asset:", "ASSET", 56], ["w-:", "W-", 26], ["w+:", "W+", 26], ["h-:", "H-", 26], ["h+:", "H+", 26]
            , ["def:", "DEFAULT", 68]] {
            BOTkZones[b[1] k] := [x, y + 3, b[3], 26], RLBox(g, x, y + 3, b[3], 26, "normal")
            RLText(g, b[2], x, y + 3, b[3], 26, 10, RL.ink), x += b[3] + 3
        }
        BOTkZones["op:" k] := [x, y + 3, 16, 26], RLBox(g, x, y + 3, 16, 26, "normal"), RLTOpacityIcon(g, x + 4, y + 12)
    }
    RLText(g, "W / H: auto = as tall as the bar, keeping the picture's shape.", 20, BOTkH - 26, BOTkW - 40, 18, 11
        , 0xFFC9B79C, 0)
    RLTShow(bmp, g, BOTkPic)
}

BOTkClick(wParam, lParam, msg, hwnd) {
    if hwnd != BOTkPanel.Hwnd && hwnd != BOTkPic.Hwnd
        return
    MouseGetPos &mx, &my
    WinGetPos &px, &py, , , BOTkPanel
    for k, r in BOTkZones
        if mx - px >= r[1] && mx - px < r[1] + r[3] && my - py >= r[2] && my - py < r[2] + r[4] {
            SetTimer(BOTkZone.Bind(k), -1)
            return 0
        }
    PostMessage 0xA1, 2, , , BOTkPanel
    return 0
}

BOTkZone(z) {
    if z = "close"
        return BOTkPanel.Hide()
    if !RegExMatch(z, "^(asset|w-|w\+|h-|h\+|def|op):(\d+)$", &m) || BOTkLayer > BOLayers.Length
        return
    l := BOLayers[BOTkLayer], k := Integer(m[2])
    if k > l.ticks.Length
        return
    tk := l.ticks[k], r := BOPlace(l, 0, 0, 0, 0)
    switch m[1] {
        case "asset":
            BOTkPanel.Opt("+OwnDialogs")
            if (f := FileSelect(1, MODir "\overlays", "Choose a picture for tick " k, "Images (*.png; *.gif; *.jpg; *.jpeg)")) != ""
                tk.file := f
        case "w-": tk.w := Max(1, (tk.w ? tk.w : 8) - 1)
        case "w+": tk.w := (tk.w ? tk.w : 8) + 1
        case "h-": tk.h := Max(1, (tk.h ? tk.h : l.h) - 1)
        case "h+": tk.h := (tk.h ? tk.h : l.h) + 1
        case "def": tk.file := "", tk.w := 0, tk.h := 0, tk.alpha := 100
        case "op":
            return RLTAsk("Tick " k " opacity % (0-100)", BOTickAlpha(tk), BOSetTickAlpha.Bind(tk))
    }
    BOSave()
    BODraw()
    BOTkRender()
    BORenderPanel()
}
