DRScaled(bmp, w, h) {
    out := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", 0, "int", 0x22009, "ptr", 0, "ptr*", &out)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", out, "ptr*", &g)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 2)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", bmp, "int", 0, "int", 0, "int", w, "int", h)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return out
}
DRSaveJpg(bmp, file, q) {
    static clsid := 0
    if !clsid
        clsid := Buffer(16), DllCall("ole32\CLSIDFromString", "wstr", "{557CF401-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    p := Buffer(8 + 16 + 4 + 4 + A_PtrSize, 0), qv := Buffer(4), NumPut("uint", q, qv)
    NumPut("uint", 1, p, 0)
    DllCall("ole32\CLSIDFromString", "wstr", "{1D5BE4B5-FA4A-452D-9CDD-5DB35105E7EB}", "ptr", p.Ptr + 8)
    NumPut("uint", 1, p, 24), NumPut("uint", 4, p, 28), NumPut("ptr", qv.Ptr, p, 32)
    return DllCall("gdiplus\GdipSaveImageToFile", "ptr", bmp, "wstr", file, "ptr", clsid, "ptr", p) = 0
}


DRGuid(s) => (b := Buffer(16), DllCall("ole32\CLSIDFromString", "wstr", s, "ptr", b), b)
DRWriteMp4(frames, file, fps := 30, pcm := "") {
    first := DRLoadImg(frames[1].file)
    if !first
        return false
    DllCall("gdiplus\GdipGetImageWidth", "ptr", first, "uint*", &w := 0), DllCall("gdiplus\GdipGetImageHeight", "ptr", first, "uint*", &h := 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", first)
    w := w & ~1, h := h & ~1
    if w < 16 || h < 16
        return false
    try FileDelete file
    aOut := 0, aIn := 0, ai := 0, aPos := 0
    attrs := 0, writer := 0, outT := 0, inT := 0, ok := false, canvas := 0, g := 0, buf := 0, sample := 0, locked := false, bd := Buffer(16 + 2 * A_PtrSize, 0)
    try {
        DllCall("mfplat\MFCreateAttributes", "ptr*", &attrs, "uint", 1)
        ComCall(21, attrs, "ptr", DRGuid("{a634a91c-822b-41b9-a494-4de4643612b0}"), "uint", 1)
        if DllCall("mfreadwrite\MFCreateSinkWriterFromURL", "wstr", file, "ptr", 0, "ptr", attrs, "ptr*", &writer) || !writer
            throw Error("no writer")
        frame := (w << 32) | h, rate := (fps << 32) | 1
        Type(&t, sub) {
            t := 0
            DllCall("mfplat\MFCreateMediaType", "ptr*", &t)
            ComCall(24, t, "ptr", DRGuid("{48eba18e-f8c9-4687-bf11-0a74c9f96a8f}"), "ptr", DRGuid("{73646976-0000-0010-8000-00AA00389B71}"))
            ComCall(24, t, "ptr", DRGuid("{f7e34c9a-42e8-4714-b74b-cb29d72c35e5}"), "ptr", DRGuid(sub))
            ComCall(21, t, "ptr", DRGuid("{e2724bb8-e676-4806-b4b2-a8d6efb44ccd}"), "uint", 2)
            ComCall(22, t, "ptr", DRGuid("{1652c33d-d6b2-4012-b834-72030849a37d}"), "uint64", frame)
            ComCall(22, t, "ptr", DRGuid("{c459a2e8-3d2c-4e44-b132-fee5156c7bb0}"), "uint64", rate)
            ComCall(22, t, "ptr", DRGuid("{c6376a1e-8d0a-4027-be45-6d9a0ad39bb6}"), "uint64", (1 << 32) | 1)
        }
        Type(&outT, "{34363248-0000-0010-8000-00AA00389B71}")
        ComCall(21, outT, "ptr", DRGuid("{20332624-fb0d-4d9e-bd0d-cbf6786c102e}"), "uint", Max(1000000, Min(12000000, Round(w * h * fps * 0.18))))
        Type(&inT, "{00000016-0000-0010-8000-00AA00389B71}")
        ComCall(21, inT, "ptr", DRGuid("{644b4e48-1e02-4516-b0eb-c01ca9d49ac6}"), "uint", w * 4)
        ComCall(3, writer, "ptr", outT, "uint*", &si := 0)
        ComCall(4, writer, "uint", si, "ptr", inT, "ptr", 0)
        if IsObject(pcm) {
            ATy(&t, sub, bytes) {
                t := 0
                DllCall("mfplat\MFCreateMediaType", "ptr*", &t)
                ComCall(24, t, "ptr", DRGuid("{48eba18e-f8c9-4687-bf11-0a74c9f96a8f}"), "ptr", DRGuid("{73647561-0000-0010-8000-00AA00389B71}"))
                ComCall(24, t, "ptr", DRGuid("{f7e34c9a-42e8-4714-b74b-cb29d72c35e5}"), "ptr", DRGuid(sub))
                ComCall(21, t, "ptr", DRGuid("{37e48bf5-645e-4c5b-89de-ada9e29b696a}"), "uint", 2)
                ComCall(21, t, "ptr", DRGuid("{5faeeae7-0290-4c31-9e8a-c534f68d9dba}"), "uint", 48000)
                ComCall(21, t, "ptr", DRGuid("{f2deb57f-40fa-4764-aa33-ed4f2d1ff669}"), "uint", 16)
                ComCall(21, t, "ptr", DRGuid("{1aab75c8-cfef-451c-ab95-ac034b8e1731}"), "uint", bytes)
            }
            ATy(&aOut, "{00001610-0000-0010-8000-00AA00389B71}", 24000)
            ATy(&aIn, "{00000001-0000-0010-8000-00AA00389B71}", 192000)
            ComCall(21, aIn, "ptr", DRGuid("{322de230-9eeb-43bd-ab7a-ff412251541d}"), "uint", 4)
            ComCall(3, writer, "ptr", aOut, "uint*", &ai)
            ComCall(4, writer, "uint", ai, "ptr", aIn, "ptr", 0)
        }
        ComCall(5, writer)
        t0 := frames[1].t, canvas := 0, g := 0
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", 0, "int", 0x22009, "ptr", 0, "ptr*", &canvas)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", canvas, "ptr*", &g)
        rect := Buffer(16, 0), NumPut("int", w, rect, 8), NumPut("int", h, rect, 12)
        for k, fr in frames {
            if !(img := DRLoadImg(fr.file))
                continue
            DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", img, "int", 0, "int", 0, "int", w, "int", h)
            DllCall("gdiplus\GdipDisposeImage", "ptr", img)
            locked := !DllCall("gdiplus\GdipBitmapLockBits", "ptr", canvas, "ptr", rect, "uint", 1, "int", 0x22009, "ptr", bd)
            buf := 0, sample := 0, p := 0
            DllCall("mfplat\MFCreateMemoryBuffer", "uint", w * h * 4, "ptr*", &buf)
            ComCall(3, buf, "ptr*", &p, "ptr", 0, "ptr", 0)
            stride := NumGet(bd, 8, "int"), src := NumGet(bd, 16, "ptr")
            if stride = w * 4
                DllCall("RtlMoveMemory", "ptr", p, "ptr", src, "uptr", w * h * 4)
            else
                loop h
                    DllCall("RtlMoveMemory", "ptr", p + (A_Index - 1) * w * 4, "ptr", src + (A_Index - 1) * stride, "uptr", w * 4)
            ComCall(4, buf), ComCall(6, buf, "uint", w * h * 4)
            DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", canvas, "ptr", bd), locked := false
            DllCall("mfplat\MFCreateSample", "ptr*", &sample)
            ComCall(42, sample, "ptr", buf)
            nextT := k < frames.Length ? frames[k + 1].t : fr.t + 1000 // fps
            ComCall(36, sample, "int64", (fr.t - t0) * 10000)
            ComCall(38, sample, "int64", Max(1, nextT - fr.t) * 10000)
            ComCall(6, writer, "uint", si, "ptr", sample)
            ObjRelease(sample), ObjRelease(buf), sample := 0, buf := 0
            if IsObject(pcm)
                DSWrite(writer, ai, pcm, &aPos, (nextT - t0) * 48)
        }
        if IsObject(pcm)
            DSWrite(writer, ai, pcm, &aPos, pcm.n)
        ComCall(11, writer)
        ok := FileExist(file) != ""
    } catch as e {
        ok := false
        if A_Args.Length > 1 && A_Args[1] = "--test"
            FileAppend "mp4: " e.Message " " e.What " line " e.Line "`n", "*"
    }
    if locked
        DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", canvas, "ptr", bd)
    for o in [sample, buf, aIn, aOut, inT, outT, writer, attrs]
        if o
            ObjRelease(o)
    if g
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    if canvas
        DllCall("gdiplus\GdipDisposeImage", "ptr", canvas)
    if !ok
        try FileDelete file
    return ok
}
#Include %A_LineFile%\..\DeathLogSound.ahk
DRLoadImg(file) {
    b := 0
    DllCall("gdiplus\GdipCreateBitmapFromFile", "wstr", file, "ptr*", &b)
    return b
}
