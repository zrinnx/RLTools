global CZ := {src: Map(), scaled: Map(), have: Map(), vals: Map()}

CZDir(id) => STDir "\companions\" id
CZId() {
    id := CPGet("Use", "GEAR")
    return id != "GEAR" && id ~= "^[\w-]+$" && FileExist(STDir "\companions\" id ".ini") ? id : "GEAR"
}
CZList() {
    out := []
    for id in STList("companions")
        out.Push({id: id, name: CZName(id)})
    loop out.Length - 1
        loop out.Length - A_Index
            if StrCompare(out[A_Index].name, out[A_Index + 1].name) > 0
                t := out[A_Index], out[A_Index] := out[A_Index + 1], out[A_Index + 1] := t
    out.InsertAt(1, {id: "GEAR", name: "GEAR"})
    return out
}
CZVals(id) {
    if !CZ.vals.Has(id) {
        v := ""
        try v := STRead("companions", id)
        CZ.vals[id] := IsObject(v) ? v : Map()
    }
    return CZ.vals[id]
}
CZName(id) => id = "GEAR" ? "GEAR" : CZVals(id).Get("Companion|Name", "COMPANION")
CZVal(id, key, def := "") => id = "GEAR" ? CPGet(key, def) : CZVals(id).Get("Companion|" key, def)
CZSetVal(id, key, v) {
    if id = "GEAR"
        return CPSet(key, v)
    STChange("companions", id, (m) => (v = "" ? (m.Has("Companion|" key) ? m.Delete("Companion|" key) : 0) : m["Companion|" key] := v))
    (CZ.vals.Has(id) && CZ.vals.Delete(id)), CZForget(id, false), CPRedraw()
}
CZHeight(id) => CPHeightOf(CZVal(id, "Height", ""), id = "GEAR" ? CPGet("Size", "") : "")
CZPct(id, slot) {
    p := CZVal(id, "Pct-" slot, 100)
    return IsNumber(p) ? Max(10, Min(400, Round(p))) : 100
}
CZHave(id) {
    if !CZ.have.Has(id) {
        m := Map()
        if id != "GEAR"
            loop files CZDir(id) "\*.png"
                m[StrLower(SubStr(A_LoopFileName, 1, -4))] := 1
        CZ.have[id] := m
    }
    return CZ.have[id]
}
CZForget(id, files := true) {
    for k, b in CZ.scaled.Clone()
        if SubStr(k, 1, StrLen(id) + 1) = id "|"
            DllCall("gdiplus\GdipDisposeImage", "ptr", b.bmp), CZ.scaled.Delete(k)
    if files {
        for k, b in CZ.src.Clone()
            if SubStr(k, 1, StrLen(id) + 1) = id "|"
                DllCall("gdiplus\GdipDisposeImage", "ptr", b.bmp), CZ.src.Delete(k)
        (CZ.have.Has(id) && CZ.have.Delete(id))
    }
}
CPRedraw() => (CP.frame := "", CPEnabled ? SetTimer(RLTP(CPTick), -1) : 0)

CZNew(name) {
    if (name := CPNameClean(name)) = ""
        return ""
    id := STNewId()
    STChange("companions", id, (m) => (m["Companion|Name"] := name, m["Companion|Height"] := CZHeight(CZId())))
    DirCreate CZDir(id)
    return id
}
CZRename(id, name) => id != "GEAR" && (name := CPNameClean(name)) != "" ? CZSetVal(id, "Name", name) : 0
CZDelete(id) {
    if id = "GEAR"
        return
    CZForget(id), (CZ.vals.Has(id) && CZ.vals.Delete(id))
    try STDelete("companions", id)
    try FileRecycle CZDir(id)
    if CPGet("Use", "GEAR") = id
        CPSet("Use", "GEAR")
}

CZImport(id, slot, file) {
    if id = "GEAR"
        return "the gear's pictures are its own"
    src := CZLoadAny(file)
    if !src
        return "that file isn't a picture RLTools can read"
    w := src.w, h := src.h
    if w > 1200 || h > 1200
        f := 1200 / Max(w, h), b := CZScale(src.bmp, w, h, Max(1, Round(w * f)), Max(1, Round(h * f))), DllCall("gdiplus\GdipDisposeImage", "ptr", src.bmp), src := b
    box := CZCrop(src.bmp, src.w, src.h)
    out := CZScale(src.bmp, box[3], box[4], box[3], box[4], box[1], box[2]), DllCall("gdiplus\GdipDisposeImage", "ptr", src.bmp)
    DirCreate CZDir(id)
    path := CZDir(id) "\" slot ".png", tmp := path ".tmp"
    clsid := Buffer(16), DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    r := DllCall("gdiplus\GdipSaveImageToFile", "ptr", out.bmp, "wstr", tmp, "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", out.bmp)
    if r != 0
        return "it couldn't be saved"
    FileMove tmp, path, 1
    CZForget(id), CPRedraw()
    return ""
}
CZClear(id, slot) {
    if id = "GEAR" || !FileExist(p := CZDir(id) "\" slot ".png")
        return
    try FileRecycle p
    CZForget(id), CPRedraw()
}
CZLoadAny(file) {
    b := 0
    if DllCall("gdiplus\GdipCreateBitmapFromFile", "wstr", file, "ptr*", &b) || !b
        return 0
    w := 0, h := 0, DllCall("gdiplus\GdipGetImageWidth", "ptr", b, "uint*", &w), DllCall("gdiplus\GdipGetImageHeight", "ptr", b, "uint*", &h)
    if !w || !h
        return (DllCall("gdiplus\GdipDisposeImage", "ptr", b), 0)
    c := CZScale(b, w, h, w, h), DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    return c
}
CZScale(bmp, sw, sh, tw, th, sx := 0, sy := 0, sharp := "") {
    out := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", tw, "int", th, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &out)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", out, "ptr*", &g)
    sharp := sharp != "" ? sharp : th >= sh * 1.5
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", sharp ? 5 : 7)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", sharp ? 2 : 4)
    DllCall("gdiplus\GdipSetCompositingMode", "ptr", g, "int", 1)
    DllCall("gdiplus\GdipDrawImageRectRectI", "ptr", g, "ptr", bmp, "int", 0, "int", 0, "int", tw, "int", th, "int", sx, "int", sy, "int", sw, "int", sh, "int", 2, "ptr", 0, "ptr", 0, "ptr", 0)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return {bmp: out, w: tw, h: th}
}
CZCrop(bmp, w, h) {
    rect := Buffer(16, 0), NumPut("int", 0, "int", 0, "int", w, "int", h, rect), bd := Buffer(16 + 2 * A_PtrSize, 0)
    if DllCall("gdiplus\GdipBitmapLockBits", "ptr", bmp, "ptr", rect, "uint", 1, "int", 0x26200A, "ptr", bd)
        return [0, 0, w, h]
    st := NumGet(bd, 8, "int"), p := NumGet(bd, 16, "ptr")
    Solid(x, y) => NumGet(p, y * st + x * 4 + 3, "uchar") > 8
    RowHas(y) {
        loop w
            if Solid(A_Index - 1, y)
                return true
        return false
    }
    ColHas(x, t, b) {
        loop b - t + 1
            if Solid(x, t + A_Index - 1)
                return true
        return false
    }
    t := 0
    while t < h && !RowHas(t)
        t++
    if t >= h
        return (DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", bmp, "ptr", bd), [0, 0, w, h])
    b := h - 1
    while b > t && !RowHas(b)
        b--
    l := 0
    while l < w - 1 && !ColHas(l, t, b)
        l++
    r := w - 1
    while r > l && !ColHas(r, t, b)
        r--
    DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", bmp, "ptr", bd)
    return [l, t, r - l + 1, b - t + 1]
}

CZSprite(id, mood, kind, hpx, look) {
    if id != "GEAR" && (slot := CPSlotOf(mood, kind, CZHave(id))) != "" {
        if !CZ.src.Has(k := id "|" slot) {
            s := CZLoadAny(CZDir(id) "\" slot ".png")
            if !s
                return CZSprite("GEAR", mood, kind, hpx, look)
            CZ.src[k] := s
        }
        s := CZ.src[k], f := CPFit(s.w, s.h, hpx, CZPct(id, slot))
        if !CZ.scaled.Has(k2 := k "|" f.w "x" f.h) {
            if CZ.scaled.Count > 24
                CZForget(id, false)
            CZ.scaled[k2] := CZScale(s.bmp, s.w, s.h, f.w, f.h)
        }
        return CZ.scaled[k2]
    }
    t := Max(4, Round(hpx * CZPct("GEAR", CPSlotName(mood, kind)) / 100)), rows := CPGearArt(mood, kind = "TALK", kind = "BLINK"), pal := CPGearPal(look, more := CPGearMore())
    if Mod(t, 32) = 0
        return {w: t, h: t, rows: rows, cell: t // 32, pal: pal}
    mk := ""
    for kk, v in more
        mk .= kk v
    if !CZ.scaled.Has(k := "GEAR|" mood kind "|" look "|" mk "|" t) {
        if CZ.scaled.Count > 40
            CZForget("GEAR", false)
        one := 0, g := 0, c := Max(1, Ceil(t / 32)), n := 32 * c
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", n, "int", n, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &one)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", one, "ptr*", &g)
        RL.plain[g] := 1, RLPixelArt(g, rows, 0, 0, c, pal, true), RL.plain.Delete(g), DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
        CZ.scaled[k] := CZScale(one, n, n, t, t), DllCall("gdiplus\GdipDisposeImage", "ptr", one)
    }
    return CZ.scaled[k]
}
CZPut(g, sp, x, y) {
    if sp.HasOwnProp("rows")
        return RLPixelArt(g, sp.rows, x, y, sp.cell, sp.pal, true)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", sp.bmp, "int", x, "int", y, "int", sp.w, "int", sp.h)
}
