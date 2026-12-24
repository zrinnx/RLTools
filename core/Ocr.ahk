global OCREngine := 0
OCRFactory(cls, iid) {
    DllCall("combase\WindowsCreateString", "wstr", cls, "uint", StrLen(cls), "ptr*", &hs := 0)
    g := Buffer(16), DllCall("ole32\CLSIDFromString", "wstr", iid, "ptr", g)
    f := 0, hr := DllCall("combase\RoGetActivationFactory", "ptr", hs, "ptr", g, "ptr*", &f)
    DllCall("combase\WindowsDeleteString", "ptr", hs)
    return hr ? 0 : f
}
OCRStr(hs) {
    if !hs
        return ""
    p := DllCall("combase\WindowsGetStringRawBuffer", "ptr", hs, "uint*", &n := 0, "ptr"), s := StrGet(p, n, "UTF-16")
    DllCall("combase\WindowsDeleteString", "ptr", hs)
    return s
}
OCRRel(p) => p ? ObjRelease(p) : 0
OCRWait(op, ms := 3000) {
    info := ComObjQuery(op, "{00000036-0000-0000-C000-000000000046}"), t := A_TickCount
    loop {
        ComCall(7, info, "uint*", &st := 0)
        if st
            break
        if A_TickCount - t > ms
            return 0
        Sleep 5
    }
    if st != 1
        return 0
    ComCall(8, op, "ptr*", &res := 0)
    return res
}
OCRRead(gr, scale := 3, lead := "") {
    global OCREngine
    if !OCREngine {
        st := OCRFactory("Windows.Media.Ocr.OcrEngine", "{5BFFA85A-3384-3540-9940-699120D428A8}")
        if !st
            return ""
        ComCall(10, st, "ptr*", &eng := 0), ObjRelease(st)
        if !eng
            return ""
        OCREngine := eng
    }
    lw := lead = "" ? 0 : gr.h * scale * StrLen(lead) // 2 + gr.h * scale
    w := gr.w * scale + lw, h := gr.h * scale, src := 0, big := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", gr.w, "int", gr.h, "int", gr.w * 4, "int", 0x26200A, "ptr", gr.buf, "ptr*", &src)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &big)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", big, "ptr*", &g)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 7)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", src, "int", lw, "int", 0, "int", w - lw, "int", h)
    if lw {
        br := 0, ff := 0, f := 0, rf := Buffer(16, 0), sf := 0
        DllCall("gdiplus\GdipCreateSolidFill", "uint", NumGet(gr.buf, 0, "uint") | 0xFF000000, "ptr*", &br)
        DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", br, "int", 0, "int", 0, "int", lw, "int", h), DllCall("gdiplus\GdipDeleteBrush", "ptr", br)
        DllCall("gdiplus\GdipCreateSolidFill", "uint", 0xFFFFFFFF, "ptr*", &br)
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Arial", "ptr", 0, "ptr*", &ff)
        DllCall("gdiplus\GdipCreateFont", "ptr", ff, "float", h * 0.5, "int", 1, "int", 2, "ptr*", &f)
        DllCall("gdiplus\GdipCreateStringFormat", "int", 0x1000, "int", 0, "ptr*", &sf)
        DllCall("gdiplus\GdipSetStringFormatLineAlign", "ptr", sf, "int", 1)
        NumPut("float", 0, "float", 0, "float", lw, "float", h, rf)
        DllCall("gdiplus\GdipDrawString", "ptr", g, "wstr", lead, "int", -1, "ptr", f, "ptr", rf, "ptr", sf, "ptr", br)
        DllCall("gdiplus\GdipDeleteStringFormat", "ptr", sf), DllCall("gdiplus\GdipDeleteFont", "ptr", f)
        DllCall("gdiplus\GdipDeleteFontFamily", "ptr", ff), DllCall("gdiplus\GdipDeleteBrush", "ptr", br)
    }
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), DllCall("gdiplus\GdipDisposeImage", "ptr", src)
    rc := Buffer(16, 0), NumPut("int", w, rc, 8), NumPut("int", h, rc, 12), bd := Buffer(16 + 2 * A_PtrSize, 0)
    DllCall("gdiplus\GdipBitmapLockBits", "ptr", big, "ptr", rc, "uint", 1, "int", 0x26200A, "ptr", bd)
    px := NumGet(bd, 16, "ptr"), stride := NumGet(bd, 8, "int"), bytes := Buffer(w * h * 4)
    loop h
        DllCall("RtlMoveMemory", "ptr", bytes.Ptr + (A_Index - 1) * w * 4, "ptr", px + (A_Index - 1) * stride, "uptr", w * 4)
    DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", big, "ptr", bd), DllCall("gdiplus\GdipDisposeImage", "ptr", big)
    loop w * h
        NumPut("uchar", 255, bytes, (A_Index - 1) * 4 + 3)
    out := "", ibuf := 0, sbmp := 0, op := 0, res := 0
    try {
        cb := OCRFactory("Windows.Security.Cryptography.CryptographicBuffer", "{320B7E22-3CB0-4CDF-8663-1D28910065EB}")
        ComCall(9, cb, "uint", bytes.Size, "ptr", bytes, "ptr*", &ibuf), ObjRelease(cb)
        sb := OCRFactory("Windows.Graphics.Imaging.SoftwareBitmap", "{DF0385DB-672F-4A9D-806E-C2442F343E86}")
        ComCall(9, sb, "ptr", ibuf, "int", 87, "int", w, "int", h, "ptr*", &sbmp), ObjRelease(sb)
        ComCall(6, OCREngine, "ptr", sbmp, "ptr*", &op)
        if !(res := OCRWait(op))
            return ""
        ComCall(8, res, "ptr*", &hs := 0), out := {text: OCRStr(hs), lines: [], words: []}
        if lead != "" {
            if !(p := InStr(out.text, lead))
                return ""
            out.text := Trim(SubStr(out.text, p + StrLen(lead)))
        }
        ComCall(6, res, "ptr*", &lines := 0), ComCall(7, lines, "uint*", &n := 0)
        loop n {
            ComCall(6, lines, "uint", A_Index - 1, "ptr*", &ln := 0)
            ComCall(7, ln, "ptr*", &hs := 0), lt := OCRStr(hs)
            ComCall(6, ln, "ptr*", &words := 0), ComCall(7, words, "uint*", &wn := 0)
            x1 := 1e9, y1 := 1e9, x2 := -1e9, y2 := -1e9, r := Buffer(16)
            loop wn {
                ComCall(6, words, "uint", A_Index - 1, "ptr*", &wd := 0), ComCall(6, wd, "ptr", r), ComCall(7, wd, "ptr*", &hs := 0), ObjRelease(wd)
                x := NumGet(r, 0, "float"), y := NumGet(r, 4, "float")
                out.words.Push({text: OCRStr(hs), x: Round((x - lw) / scale), y: Round(y / scale), w: Round(NumGet(r, 8, "float") / scale), h: Round(NumGet(r, 12, "float") / scale)})
                x1 := Min(x1, x), y1 := Min(y1, y), x2 := Max(x2, x + NumGet(r, 8, "float")), y2 := Max(y2, y + NumGet(r, 12, "float"))
            }
            ObjRelease(words), ObjRelease(ln)
            out.lines.Push({text: lt, x: Round((x1 - lw) / scale), y: Round(y1 / scale), w: Round((x2 - x1) / scale), h: Round((y2 - y1) / scale)})
        }
        ObjRelease(lines)
    } catch
        out := ""
    finally {
        OCRRel(res), OCRRel(op), OCRRel(sbmp), OCRRel(ibuf)
    }
    return out
}
