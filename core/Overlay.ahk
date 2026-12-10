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

; leave a window out of screen copies (aff 0x11) or not (0); true = done. Windows 10 refuses it (error 8) for a
; per-pixel layered window (UpdateLayeredWindow, as every overlay draws), Windows 11 doesn't. Windows 10 takes it for a plain
; see-through one (SetLayeredWindowAttributes), and the window stays left out when it's turned back into a per-pixel one
; (user's Win10 PC, recolour check 4, 2026-12-09). Turning it back wipes its picture: draw it again after.
RLTExclude(hwnd, aff := 0x11, win10 := false) {     ; (win10 = the Windows 10 way, for a test on Windows 11)
    if !win10 && DllCall("SetWindowDisplayAffinity", "ptr", hwnd, "uint", aff)
        return true
    if !aff
        return false
    ex := DllCall("GetWindowLongPtr", "ptr", hwnd, "int", -20, "ptr")
    RLTLayeredAgain(hwnd, ex)
    ok := false
    for alpha in [0, 255]                            ; 0 first: nothing shows meanwhile
        if !ok && DllCall("SetLayeredWindowAttributes", "ptr", hwnd, "uint", 0, "uchar", alpha, "uint", 2)
            ok := DllCall("SetWindowDisplayAffinity", "ptr", hwnd, "uint", aff) != 0
    RLTLayeredAgain(hwnd, ex)                        ; per-pixel again (UpdateLayeredWindow works after this)
    return ok
}
RLTLayeredAgain(hwnd, ex) {
    DllCall("SetWindowLongPtr", "ptr", hwnd, "int", -20, "ptr", ex & ~0x80000)
    DllCall("SetWindowLongPtr", "ptr", hwnd, "int", -20, "ptr", ex | 0x80000)
}

; o.alpha (0..255, optional) = its own opacity; dimmed = 20 % of that (user, test run 10)
RLTOverlayAlphaOf(o) => Round((o.HasOwnProp("alpha") ? o.alpha : 255) * (o.dim && RLTOverlayDim ? 0.2 : 1))

RLTOverlaySetDim(on) {
    global RLTOverlayDim
    if on = RLTOverlayDim
        return
    RLTOverlayDim := on
    for o in RLTDimmable                             ; only the blend changes (no new picture needed)
        if o.shown
            DllCall("UpdateLayeredWindow", "ptr", o.hwnd, "ptr", 0, "ptr", 0, "ptr", 0, "ptr", 0, "ptr", 0
                , "uint", 0, "uint*", 0x01000000 | (RLTOverlayAlphaOf(o) << 16), "uint", 2)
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
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", pBmp, "int", 0, "int", 0, "int", w, "int", h)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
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
