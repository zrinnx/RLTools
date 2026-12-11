; ============================================================================
;  Screen - fast screen copies for readers (mana bar, hotbar).
;    gr := RLTGrab(x, y, w, h)      copy a screen area (BitBlt SRCCOPY, no CAPTUREBLT) into memory
;    RLTGrabPix(gr, x, y)           0xRRGGBB at (x, y) inside the copy
;    RLTGrabWindow(win, x, y, w, h) the same area copied from one window only (never our overlays over it)
;    RLTGrabWithout(hwnds, x, y, w, h)   a copy without those windows of ours, which stay on screen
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

; a copy of the screen as if these windows of ours weren't there. They are NOT hidden: with none of our windows left over
; it, a fullscreen Roblox seems to draw straight to the screen, and a copy then still held the drawing panel (user, 2026-12-06).
; They're marked "left out of captures" for a moment instead (Windows 10 2004+; a window that can't be is hidden).
RLTGrabWithout(hwnds, x, y, w, h) {
    marked := [], hid := []
    try {
        for hw in hwnds {
            if !DllCall("IsWindowVisible", "ptr", hw)
                continue
            was := 0
            DllCall("GetWindowDisplayAffinity", "ptr", hw, "uint*", &was)
            if was = 0x11                            ; already left out (Inventory Highlighting)
                continue
            if DllCall("SetWindowDisplayAffinity", "ptr", hw, "uint", 0x11)
                marked.Push([hw, was])
            else
                hid.Push(hw), DllCall("ShowWindow", "ptr", hw, "int", 0)
        }
        Sleep 120                                    ; a few screen frames later
        return RLTGrab(x, y, w, h)
    } finally {
        for m in marked
            DllCall("SetWindowDisplayAffinity", "ptr", m[1], "uint", m[2])
        for hw in hid
            DllCall("ShowWindow", "ptr", hw, "int", 8)           ; SW_SHOWNA: no focus change
    }
}

RLTGrabPix(gr, x, y) => NumGet(gr.buf, (y * gr.w + x) * 4, "uint") & 0xFFFFFF

; a screen area (x, y in screen pixels) copied from one window's own picture (PrintWindow, full content): our overlays on top
; aren't in it, so they can stay visible to recorders (user, 2026-12-10; their test: Roblox at 1920x1080, 15-17 ms a copy).
; The whole client area is copied each time, then the area cut out. Outside the window: black.
RLTGrabWindow(win, x, y, w, h) {
    static dc := 0, hbm := 0, bits := 0, cw := 0, ch := 0
    w := Max(1, Round(w)), h := Max(1, Round(h)), out := Buffer(w * h * 4, 0)
    try {
        hwnd := WinExist(win)
        WinGetClientPos &wx, &wy, &ww, &wh, hwnd
    } catch
        return {w: w, h: h, buf: out}
    if !hwnd || ww < 1 || wh < 1
        return {w: w, h: h, buf: out}
    if ww != cw || wh != ch || !dc {
        if dc
            DllCall("DeleteObject", "ptr", hbm), DllCall("DeleteDC", "ptr", dc)
        sdc := DllCall("GetDC", "ptr", 0, "ptr"), dc := DllCall("CreateCompatibleDC", "ptr", sdc, "ptr")
        bi := Buffer(40, 0)
        NumPut("uint", 40, bi, 0), NumPut("int", ww, bi, 4), NumPut("int", -wh, bi, 8), NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
        hbm := DllCall("CreateDIBSection", "ptr", dc, "ptr", bi, "uint", 0, "ptr*", &bits, "ptr", 0, "uint", 0, "ptr")
        DllCall("SelectObject", "ptr", dc, "ptr", hbm), DllCall("ReleaseDC", "ptr", 0, "ptr", sdc)
        cw := ww, ch := wh
    }
    DllCall("PrintWindow", "ptr", hwnd, "ptr", dc, "uint", 3)        ; PW_CLIENTONLY | PW_RENDERFULLCONTENT
    DllCall("GdiFlush")
    x -= wx, y -= wy
    loop h {
        sy := y + A_Index - 1
        if sy < 0 || sy >= ch
            continue
        x0 := Max(0, x), x1 := Min(cw, x + w)
        if x1 > x0
            DllCall("RtlMoveMemory", "ptr", out.Ptr + ((A_Index - 1) * w + x0 - x) * 4, "ptr", bits + (sy * cw + x0) * 4, "uptr", (x1 - x0) * 4)
    }
    return {w: w, h: h, buf: out}
}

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
