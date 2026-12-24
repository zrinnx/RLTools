KLShadeDraw(g, gr, x, y, sel, side, f, say, look, shade) {
    e := sel ? 2 : 0, x += 6 - e, y += 14 - e, w := 59 + 2 * e, h := 55 + 2 * e
    if side != ""
        w := (w - 1) // 2, x += side = "R" ? w + 1 : 0
    sh := Max(1, Round(h * f)), top := y + h - sh
    if look = 2 && x >= 0 && x + w <= gr.w && y + h <= gr.h {
        buf := Buffer(w * sh * 4), px := 0
        loop sh {
            r := A_Index - 1
            loop w
                NumPut("uint", 0xFF000000 | ~NumGet(gr.buf, ((top + r) * gr.w + x + A_Index - 1) * 4, "uint") & 0xFFFFFF, buf, (r * w + A_Index - 1) * 4)
        }
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", sh, "int", w * 4, "int", 0x26200A, "ptr", buf, "ptr*", &px)
        DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", px, "int", x, "int", top, "int", w, "int", sh), DllCall("gdiplus\GdipDisposeImage", "ptr", px)
    } else
        RLChamfer(g, x, top, w, sh, 0, shade)
    tw := Min(30, w - 2)
    for d in [[-1, 0], [1, 0], [0, -1], [0, 1]]
        RLText(g, say, x + w - tw - 1 + d[1], y + 1 + d[2], tw, 13, 10, RL.dark, 2)
    RLText(g, say, x + w - tw - 1, y + 1, tw, 13, 10, 0xFFFFF8EE, 2)
}
KLCanvas(w, h, &g) {
    bmp := g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g), RL.plain[g] := 1
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 3), DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", g, "int", 5)
    return bmp
}
