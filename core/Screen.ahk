; ============================================================================
;  Screen - fast screen copies for readers (mana bar, hotbar).
;    gr := RLTGrab(x, y, w, h)      copy a screen area (BitBlt SRCCOPY, no CAPTUREBLT) into memory
;    RLTGrabPix(gr, x, y)           0xRRGGBB at (x, y) inside the copy
;    RLTGrabSeesOverlays()          does a copy include RLTools' own layered overlays? Checked once, cached.
;  Needs GDI+ started and core/Overlay.ahk (for the check).
; ============================================================================

RLTGrab(x, y, w, h) {
    w := Max(1, Round(w)), h := Max(1, Round(h))
    hdc := DllCall("GetDC", "ptr", 0, "ptr")
    mdc := DllCall("CreateCompatibleDC", "ptr", hdc, "ptr")
    bi := Buffer(40, 0)
    NumPut("uint", 40, bi, 0), NumPut("int", w, bi, 4), NumPut("int", -h, bi, 8)   ; top-down
    NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
    bits := 0
    hbm := DllCall("CreateDIBSection", "ptr", mdc, "ptr", bi, "uint", 0, "ptr*", &bits, "ptr", 0, "uint", 0, "ptr")
    obm := DllCall("SelectObject", "ptr", mdc, "ptr", hbm, "ptr")
    DllCall("BitBlt", "ptr", mdc, "int", 0, "int", 0, "int", w, "int", h, "ptr", hdc, "int", Round(x), "int", Round(y), "uint", 0x00CC0020)
    buf := Buffer(w * h * 4)
    DllCall("RtlMoveMemory", "ptr", buf, "ptr", bits, "uptr", w * h * 4)
    DllCall("SelectObject", "ptr", mdc, "ptr", obm)
    DllCall("DeleteObject", "ptr", hbm)
    DllCall("DeleteDC", "ptr", mdc)
    DllCall("ReleaseDC", "ptr", 0, "ptr", hdc)
    return {w: w, h: h, buf: buf}
}

RLTGrabPix(gr, x, y) => NumGet(gr.buf, (y * gr.w + x) * 4, "uint") & 0xFFFFFF

; draws a 40x40 magenta overlay at the screen's top-left for a moment and copies that spot
RLTGrabSeesOverlays() {
    static result := -1
    if result != -1
        return result
    bmp := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", 40, "int", 40, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g)
    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", 0xFFFF00FF)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    o := RLTOverlayNew()
    RLTOverlayDraw(o, bmp, 0, 0, 1)
    Sleep 100
    cap := RLTGrab(10, 10, 20, 20)
    RLTOverlayHide(o)
    o.gui.Destroy()
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    hits := 0
    loop 20 {
        yy := A_Index - 1
        loop 20
            hits += RLTGrabPix(cap, A_Index - 1, yy) = 0xFF00FF
    }
    return result := hits > 200 ? 1 : 0
}

; a GDI+ bitmap's pixels as 0xAARRGGBB, for reading back what an overlay drew: {w, h, buf}
RLTBitmapPixels(pBmp) {
    w := 0, h := 0
    DllCall("gdiplus\GdipGetImageWidth", "ptr", pBmp, "uint*", &w)
    DllCall("gdiplus\GdipGetImageHeight", "ptr", pBmp, "uint*", &h)
    rect := Buffer(16, 0), NumPut("int", 0, "int", 0, "int", w, "int", h, rect)
    bd := Buffer(16 + 2 * A_PtrSize, 0)                 ; BitmapData
    DllCall("gdiplus\GdipBitmapLockBits", "ptr", pBmp, "ptr", rect, "uint", 1, "int", 0x26200A, "ptr", bd)   ; read, ARGB
    stride := NumGet(bd, 8, "int"), scan := NumGet(bd, 16, "ptr")
    buf := Buffer(w * h * 4)
    loop h
        DllCall("RtlMoveMemory", "ptr", buf.Ptr + (A_Index - 1) * w * 4, "ptr", scan + (A_Index - 1) * stride, "uptr", w * 4)
    DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", pBmp, "ptr", bd)
    return {w: w, h: h, buf: buf}
}

RLTPixARGB(px, x, y) => x < 0 || y < 0 || x >= px.w || y >= px.h ? 0 : NumGet(px.buf, (y * px.w + x) * 4, "uint")
