
#Include %A_LineFile%\..\HideAll.ahk
global RLTOverlayDim := false, RLTDimmable := []
RLTOverlays() {
    static list := []
    return list
}
global BOAnims := Map(), BOAnimT0 := A_TickCount

RLTSquare(hwnd) => DllCall("dwmapi\DwmSetWindowAttribute", "ptr", hwnd, "uint", 33, "int*", 1, "uint", 4, "int")
RLTOverlayNew(dim := false) {
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x80000 +E0x20 -DPIScale")
    RLTSquare(g.Hwnd)
    o := {gui: g, hwnd: g.Hwnd, w: 0, h: 0, x: 0, y: 0, shown: false, dim: dim}
    if dim
        RLTDimmable.Push(o)
    RLTOverlays().Push(o)
    return o
}

RLTExclude(o, aff := 0x11, win10 := false) {
    if !win10 && DllCall("SetWindowDisplayAffinity", "ptr", o.hwnd, "uint", aff)
        return true
    if !aff
        return false
    RLTOverlayPlain(o)
    return DllCall("SetWindowDisplayAffinity", "ptr", o.hwnd, "uint", aff) != 0
}
global RLTKey := 0x030201
RLTOverlayPlain(o) {
    if o.HasOwnProp("pic")
        return
    ex := DllCall("GetWindowLongPtr", "ptr", o.hwnd, "int", -20, "ptr")
    DllCall("SetWindowLongPtr", "ptr", o.hwnd, "int", -20, "ptr", ex & ~0x80000)
    DllCall("SetWindowLongPtr", "ptr", o.hwnd, "int", -20, "ptr", ex | 0x80000)
    o.gui.BackColor := Format("{:06X}", RLTKey), o.gui.MarginX := 0, o.gui.MarginY := 0
    o.pic := o.gui.Add("Text", "x0 y0 w1 h1 +0xE")
    o.bmp := 0
    RLTPlainAlpha(o)
}
RLTPlainAlpha(o) => DllCall("SetLayeredWindowAttributes", "ptr", o.hwnd
    , "uint", (RLTKey & 0xFF) << 16 | (RLTKey & 0xFF00) | RLTKey >> 16, "uchar", RLTOverlayAlphaOf(o), "uint", 3)

RLTOverlayAlphaOf(o) => Round((o.HasOwnProp("alpha") ? o.alpha : 255) * (o.dim && RLTOverlayDim ? (o.HasOwnProp("dimTo") ? o.dimTo : 0.2) : 1))

RLTOverlaySetDim(on) {
    global RLTOverlayDim
    if on = RLTOverlayDim
        return
    RLTOverlayDim := on
    for o in RLTDimmable
        RLTOverlayReblend(o)
}
RLTOverlayReblend(o) {
    if o.HasOwnProp("pic")
        RLTPlainAlpha(o)
    else if o.shown
        DllCall("UpdateLayeredWindow", "ptr", o.hwnd, "ptr", 0, "ptr", 0, "ptr", 0, "ptr", 0, "ptr", 0
            , "uint", 0, "uint*", 0x01000000 | (RLTOverlayAlphaOf(o) << 16), "uint", 2)
}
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
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", w = iw && h = ih ? 5 : 7)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    if plain := o.HasOwnProp("pic")
        DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", 0xFF000000 | RLTKey)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", pBmp, "int", 0, "int", 0, "int", w, "int", h)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    if plain {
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
            DllCall("SetWindowPos", "ptr", o.hwnd, "ptr", 0, "int", x, "int", y, "int", w, "int", h, "uint", 0x14)
        o.pic.Move(0, 0, w, h)
        old := DllCall("SendMessage", "ptr", o.pic.Hwnd, "uint", 0x172, "ptr", 0, "ptr", hbm, "ptr")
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
        try %"RLTKeepPanelsOnTop"%()
    }
    pt := Buffer(8), sz := Buffer(8), src := Buffer(8, 0)
    NumPut("int", x, "int", y, pt), NumPut("int", w, "int", h, sz)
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
    ObjRelease(stm)
    return pBmp
}
