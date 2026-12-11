; ============================================================================
;  Overlay - always-on-top, click-through windows that show an image with real per-pixel transparency
;  (UpdateLayeredWindow). The base of every RLTools overlay (mana, health, cooldowns, ...).
;    o := RLTOverlayNew()            make one (hidden)
;    RLTOverlayDraw(o, pBmp, x, y, s) show a GDI+ bitmap at screen x, y, scaled by s (1 = its own size)
;    RLTOverlayClickThrough(o, on)   false = it can be dragged (move mode)
;    RLTOverlayHide(o)
;  Needs GDI+ started.
; ============================================================================

; dim := true: drawn at 20 % while RLTOverlayDim is on (the Menu button shows but the health bar doesn't, user
; 2026-11-30: General Overlay and Cd indicators); RLTOverlaySetDim switches every dimmable one
global RLTOverlayDim := false, RLTDimmable := []
; every overlay made, for DRAW ON SCREEN's HIDE OVERLAYS (a function: some are made before this file's own lines run)
RLTOverlays() {
    static list := []
    return list
}
; every loaded picture (and GIF frames), shared by all overlays: BOAnim / BODrawPic in BarOverlay.ahk use it
global BOAnims := Map(), BOAnimT0 := A_TickCount

RLTOverlayNew(dim := false) {
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x80000 +E0x20 -DPIScale")    ; layered + click-through
    o := {gui: g, hwnd: g.Hwnd, w: 0, h: 0, x: 0, y: 0, shown: false, dim: dim}
    if dim
        RLTDimmable.Push(o)
    RLTOverlays().Push(o)
    return o
}

; leave an overlay out of screen copies (aff 0x11) or not (0); true = done. Windows 10 refuses it (error 8) for a
; per-pixel layered window (UpdateLayeredWindow), and one turned into that after shows as BLACK in screen copies (the user's
; Win10 screenshots, 2026-12-09): RLTools then saw black where the HUD is. A plain see-through window (SetLayeredWindowAttributes)
; it truly leaves out (recolour check 1), so on Windows 10 such an overlay becomes plain (RLTOverlayPlain). Windows 11: unchanged.
RLTExclude(o, aff := 0x11, win10 := false) {         ; (win10 = the Windows 10 way, for a test on Windows 11)
    if !win10 && DllCall("SetWindowDisplayAffinity", "ptr", o.hwnd, "uint", aff)
        return true
    if !aff
        return false
    RLTOverlayPlain(o)
    return DllCall("SetWindowDisplayAffinity", "ptr", o.hwnd, "uint", aff) != 0
}
; a plain overlay: one colour (RLTKey) is see-through and the rest is solid, so soft edges become hard (pixel art: fine);
; its picture is a bitmap in a picture control, its opacity the window's own. Its old picture is gone: draw it again after.
global RLTKey := 0x030201                            ; RGB, a colour no picture of ours uses
RLTOverlayPlain(o) {
    if o.HasOwnProp("pic")
        return
    ex := DllCall("GetWindowLongPtr", "ptr", o.hwnd, "int", -20, "ptr")
    DllCall("SetWindowLongPtr", "ptr", o.hwnd, "int", -20, "ptr", ex & ~0x80000)
    DllCall("SetWindowLongPtr", "ptr", o.hwnd, "int", -20, "ptr", ex | 0x80000)
    o.gui.BackColor := Format("{:06X}", RLTKey), o.gui.MarginX := 0, o.gui.MarginY := 0
    o.pic := o.gui.Add("Text", "x0 y0 w1 h1 +0xE")   ; SS_BITMAP
    o.bmp := 0
    RLTPlainAlpha(o)
}
RLTPlainAlpha(o) => DllCall("SetLayeredWindowAttributes", "ptr", o.hwnd
    , "uint", (RLTKey & 0xFF) << 16 | (RLTKey & 0xFF00) | RLTKey >> 16, "uchar", RLTOverlayAlphaOf(o), "uint", 3)   ; COLORKEY | ALPHA

; o.alpha (0..255, optional) = its own opacity; dimmed = 20 % of that (user, test run 10)
; (o.dimTo: its own dimmed share instead of 20 %: 0 = hidden in the inventory, General Overlay option)
RLTOverlayAlphaOf(o) => Round((o.HasOwnProp("alpha") ? o.alpha : 255) * (o.dim && RLTOverlayDim ? (o.HasOwnProp("dimTo") ? o.dimTo : 0.2) : 1))

RLTOverlaySetDim(on) {
    global RLTOverlayDim
    if on = RLTOverlayDim
        return
    RLTOverlayDim := on
    for o in RLTDimmable                             ; only the blend changes (no new picture needed)
        RLTOverlayReblend(o)
}
RLTOverlayReblend(o) {
    if o.HasOwnProp("pic")
        RLTPlainAlpha(o)
    else if o.shown
        DllCall("UpdateLayeredWindow", "ptr", o.hwnd, "ptr", 0, "ptr", 0, "ptr", 0, "ptr", 0, "ptr", 0
            , "uint", 0, "uint*", 0x01000000 | (RLTOverlayAlphaOf(o) << 16), "uint", 2)
}
; every given window's dimmed share set (0 hidden, 0.2 faded) and its blend redone
RLTOverlaySetDimTo(wins, to) {
    for o in wins
        if !o.HasOwnProp("dimTo") || o.dimTo != to
            o.dimTo := to, RLTOverlayReblend(o)
}

RLTOverlayDraw(o, pBmp, x, y, s := 1) {
    iw := 0, ih := 0
    DllCall("gdiplus\GdipGetImageWidth", "ptr", pBmp, "uint*", &iw)
    DllCall("gdiplus\GdipGetImageHeight", "ptr", pBmp, "uint*", &ih)
    if !iw || !ih
        return
    w := Max(1, Round(iw * s)), h := Max(1, Round(ih * s)), x := Round(x), y := Round(y)
    hdc := DllCall("GetDC", "ptr", 0, "ptr")
    mdc := DllCall("CreateCompatibleDC", "ptr", hdc, "ptr")
    bi := Buffer(40, 0)
    NumPut("uint", 40, bi, 0), NumPut("int", w, bi, 4), NumPut("int", -h, bi, 8)
    NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
    bits := 0
    hbm := DllCall("CreateDIBSection", "ptr", mdc, "ptr", bi, "uint", 0, "ptr*", &bits, "ptr", 0, "uint", 0, "ptr")
    obm := DllCall("SelectObject", "ptr", mdc, "ptr", hbm, "ptr")
    g := 0
    DllCall("gdiplus\GdipCreateFromHDC", "ptr", mdc, "ptr*", &g)
    ; 1:1 = nearest neighbour (pixel-exact); scaled = high-quality bicubic so it stays smooth
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", w = iw && h = ih ? 5 : 7)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    if plain := o.HasOwnProp("pic")
        DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", 0xFF000000 | RLTKey)   ; see-through = the key colour
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", pBmp, "int", 0, "int", 0, "int", w, "int", h)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    if plain {
        ; a screen-format copy: the control blends a 32-bit one by its alpha, which GDI+ left at 0 (all see-through)
        ddb := DllCall("CreateCompatibleBitmap", "ptr", hdc, "int", w, "int", h, "ptr"), cdc := DllCall("CreateCompatibleDC", "ptr", hdc, "ptr")
        cob := DllCall("SelectObject", "ptr", cdc, "ptr", ddb, "ptr")
        DllCall("BitBlt", "ptr", cdc, "int", 0, "int", 0, "int", w, "int", h, "ptr", mdc, "int", 0, "int", 0, "uint", 0x00CC0020)
        DllCall("SelectObject", "ptr", cdc, "ptr", cob), DllCall("DeleteDC", "ptr", cdc)
        DllCall("SelectObject", "ptr", mdc, "ptr", obm), DllCall("DeleteObject", "ptr", hbm), hbm := ddb
        DllCall("DeleteDC", "ptr", mdc), DllCall("ReleaseDC", "ptr", 0, "ptr", hdc)
        if !o.shown {
            o.gui.Show("NA x" x " y" y " w" w " h" h)
            o.shown := true
            try %"RLTKeepPanelsOnTop"%()
        } else if x != o.x || y != o.y || w != o.w || h != o.h
            DllCall("SetWindowPos", "ptr", o.hwnd, "ptr", 0, "int", x, "int", y, "int", w, "int", h, "uint", 0x14)   ; NOZORDER | NOACTIVATE
        o.pic.Move(0, 0, w, h)
        old := DllCall("SendMessage", "ptr", o.pic.Hwnd, "uint", 0x172, "ptr", 0, "ptr", hbm, "ptr")   ; STM_SETIMAGE
        if old
            DllCall("DeleteObject", "ptr", old)
        if o.bmp && o.bmp != old
            DllCall("DeleteObject", "ptr", o.bmp)
        o.bmp := hbm
        RLTPlainAlpha(o)
        o.x := x, o.y := y, o.w := w, o.h := h
        return
    }
    if !o.shown {
        o.gui.Show("NA x" x " y" y " w" w " h" h)
        o.shown := true
        try %"RLTKeepPanelsOnTop"%()                 ; a newly shown overlay never covers an open panel (RLTools.ahk)
    }
    pt := Buffer(8), sz := Buffer(8), src := Buffer(8, 0)
    NumPut("int", x, "int", y, pt), NumPut("int", w, "int", h, sz)
    ; BLENDFUNCTION {AC_SRC_OVER, 0, 255, AC_SRC_ALPHA}, ULW_ALPHA
    DllCall("UpdateLayeredWindow", "ptr", o.hwnd, "ptr", hdc, "ptr", pt, "ptr", sz, "ptr", mdc, "ptr", src
        , "uint", 0, "uint*", 0x01000000 | (RLTOverlayAlphaOf(o) << 16), "uint", 2)
    DllCall("SelectObject", "ptr", mdc, "ptr", obm)
    DllCall("DeleteObject", "ptr", hbm)
    DllCall("DeleteDC", "ptr", mdc)
    DllCall("ReleaseDC", "ptr", 0, "ptr", hdc)
    o.x := x, o.y := y, o.w := w, o.h := h
}

RLTOverlayHide(o) {
    o.gui.Hide()
    o.shown := false
}

RLTOverlayClickThrough(o, on) {
    WinSetExStyle(on ? "+0x20" : "-0x20", o.hwnd)
}

; loads an image file as a GDI+ bitmap (caller disposes); 0 if it can't be read
; read into memory, so the file isn't held open (it can be replaced or deleted while RLTools runs, e.g. by UPDATE)
RLTLoadImage(file) {
    pBmp := 0
    if !FileExist(file)
        return 0
    try buf := FileRead(file, "RAW")
    catch
        return 0
    if !buf.Size || !(stm := DllCall("shlwapi\SHCreateMemStream", "ptr", buf, "uint", buf.Size, "ptr"))
        return 0
    DllCall("gdiplus\GdipCreateBitmapFromStream", "ptr", stm, "ptr*", &pBmp)
    ObjRelease(stm)                                  ; (GDI+ keeps its own reference while the picture lives)
    return pBmp
}
