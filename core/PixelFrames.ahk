; ============================================================================
;  PixelFrames - pixel art with several frames, like a GIF (user, 2026-12-06). Shared by both drawing editors
;  (ManaOverlay\Builder\OBPixel.ahk, BarOverlay\ScreenDraw.ahk). One frame is saved as a PNG, more as an animated GIF
;  (which every overlay already plays).
;    GIFWrite(file, frames, w, h)     frames [{buf (ARGB cells), ms}]: see-through where alpha < 128, loops for ever.
;                                     Up to 255 colours a frame (more: the nearest shades are merged)
;    PFRead(file)                     any picture -> {w, h, list: [{d: Buffer, ms}]}, or ""
;    PFWrite(base, list, w, h)        base + ".png" / ".gif"; returns the file, "" if it failed
;    an editor's frames: fr := PFNew(list), drawn with PFBar, changed with PFAct (take / put = the frame being edited)
;    PFShade(argb, pct)               BRIGHTEN (pct > 0) / DARKEN (pct < 0): a drawn pixel that much nearer white / black
;  Tested by tests\test_pixelframes.ahk.
; ============================================================================

global PFMax := 60                                   ; frames at most
global PFStrength := 15                              ; BRIGHTEN / DARKEN, % a stroke (both editors)

; see-through pixels stay as they are, and so does a pixel's opacity
PFShade(c, pct) {
    if !(c >> 24)
        return c
    Ch(v) => pct > 0 ? Min(255, Ceil(v + (255 - v) * pct / 100)) : Max(0, Floor(v * (100 + pct) / 100))
    return (c & 0xFF000000) | Ch(c >> 16 & 255) << 16 | Ch(c >> 8 & 255) << 8 | Ch(c & 255)
}
PFShades(tool) => tool = "brighten" || tool = "darken"
PFShadeBy(tool) => tool = "brighten" ? PFStrength : -PFStrength
; the STRENGTH buttons, where the colour is for the other tools
PFStrengthBar(g, x, y, w, zones) {
    RLText(g, "STRENGTH (A STROKE)", x, y, w, 16, 11, RL.gold, 0)
    for b in [["str-", "−", 0, 30], ["str", PFStrength " %", 34, w - 68], ["str+", "+", w - 30, 30]] {
        zones[b[1]] := [x + b[3], y + 18, b[4], 26]
        RLBox(g, x + b[3], y + 18, b[4], 26, "normal")
        RLText(g, b[2], x + b[3], y + 18, b[4], 26, 11, RL.ink)
    }
}
PFStrengthAct(z, render) {
    Put(v) {
        global PFStrength := Max(1, Min(100, Round(v)))
        render.Call()
    }
    if z = "str"
        return RLTAsk("Strength % a stroke (1-100)", PFStrength, (t) => IsNumber(Trim(t)) ? Put(Trim(t)) : 0)
    Put(z = "str+" ? (PFStrength // 5 + 1) * 5 : Max(5, (Ceil(PFStrength / 5) - 1) * 5))
}

GIFWrite(file, frames, w, h) {
    n := w * h
    out := Buffer(64 + frames.Length * (900 + Ceil(n * 1.14 * 256 / 255) + 64)), p := 0
    Byte(v*) {
        for b in v
            NumPut("uchar", b, out, p++)
    }
    Word(v) => (Byte(v & 255, v >> 8 & 255))
    Text(s) {
        loop parse s
            Byte(Ord(A_LoopField))
    }
    Text("GIF89a"), Word(w), Word(h), Byte(0, 0, 0)
    Byte(0x21, 0xFF, 11), Text("NETSCAPE2.0"), Byte(3, 1, 0, 0, 0)            ; loops for ever
    for f in frames {
        idx := Buffer(n, 0), pal := "", drop := 0
        loop {                                       ; its colours, 0 = see-through; too many: merge close ones
            pal := Map(), mask := ((0xFF << drop) & 0xFF) * 0x10101, ok := true
            loop n {
                c := NumGet(f.buf, (A_Index - 1) * 4, "uint")
                if c >> 31 {
                    c &= mask
                    if !pal.Has(c) {
                        if pal.Count = 255 {
                            ok := false
                            break
                        }
                        pal[c] := pal.Count + 1
                    }
                    NumPut("uchar", pal[c], idx, A_Index - 1)
                } else
                    NumPut("uchar", 0, idx, A_Index - 1)
            }
            drop++
        } until ok
        Byte(0x21, 0xF9, 4, 0x09), Word(Max(2, Round(f.ms / 10))), Byte(0, 0)  ; cleared before the next frame, 0 = see-through
        Byte(0x2C), Word(0), Word(0), Word(w), Word(h), Byte(0x87)
        tb := p, p += 768
        DllCall("RtlZeroMemory", "ptr", out.Ptr + tb, "uptr", 768)
        for c, i in pal
            NumPut("uchar", c >> 16 & 255, "uchar", c >> 8 & 255, "uchar", c & 255, out, tb + i * 3)
        ; 9-bit codes only: the table is cleared before it would need 10 (simple, a little bigger)
        Byte(8)
        bits := 256, nb := 9, blk := p++, i := 0      ; starts with a clear code
        loop n {
            bits |= NumGet(idx, A_Index - 1, "uchar") << nb, nb += 9
            if !Mod(A_Index, 250)
                bits |= 256 << nb, nb += 9
            while nb >= 8 {
                NumPut("uchar", bits & 255, out, p++), bits >>= 8, nb -= 8
                if p - blk = 256
                    NumPut("uchar", 255, out, blk), blk := p++
            }
        }
        bits |= 257 << nb, nb += 9                   ; the end
        while nb > 0 {
            NumPut("uchar", bits & 255, out, p++), bits >>= 8, nb -= 8
            if p - blk = 256
                NumPut("uchar", 255, out, blk), blk := p++
        }
        if p - blk > 1
            NumPut("uchar", p - blk - 1, out, blk), Byte(0)
        else
            NumPut("uchar", 0, out, blk)
    }
    Byte(0x3B)
    try {
        fo := FileOpen(file, "w")
        fo.RawWrite(out, p), fo.Close()
        return true
    }
    return false
}

PFRead(file) {
    if file = "" || !FileExist(file) || !(img := RLTLoadImage(file))
        return ""
    w := 0, h := 0, nd := 0, count := 1, delays := [], list := []
    DllCall("gdiplus\GdipGetImageWidth", "ptr", img, "uint*", &w), DllCall("gdiplus\GdipGetImageHeight", "ptr", img, "uint*", &h)
    DllCall("gdiplus\GdipImageGetFrameDimensionsCount", "ptr", img, "uint*", &nd)
    if nd {
        dim := Buffer(16 * nd)
        DllCall("gdiplus\GdipImageGetFrameDimensionsList", "ptr", img, "ptr", dim, "uint", nd)
        DllCall("gdiplus\GdipImageGetFrameCount", "ptr", img, "ptr", dim, "uint*", &count)
        size := 0
        if count > 1 && !DllCall("gdiplus\GdipGetPropertyItemSize", "ptr", img, "uint", 0x5100, "uint*", &size) && size {
            it := Buffer(size)
            if !DllCall("gdiplus\GdipGetPropertyItem", "ptr", img, "uint", 0x5100, "uint", size, "ptr", it)
                loop count
                    delays.Push(NumGet(NumGet(it, 8 + A_PtrSize, "ptr"), (A_Index - 1) * 4, "int") * 10)
        }
    }
    loop Min(PFMax, Max(1, count)) {
        if count > 1
            DllCall("gdiplus\GdipImageSelectActiveFrame", "ptr", img, "ptr", dim, "uint", A_Index - 1)
        b := 0, g := 0                               ; drawn over: every kind of picture comes out as ARGB
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &b)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", b, "ptr*", &g)
        DllCall("gdiplus\GdipSetCompositingMode", "ptr", g, "int", 1), DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5)
        DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
        DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", img, "int", 0, "int", 0, "int", w, "int", h)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
        list.Push({d: RLTBitmapPixels(b).buf, ms: delays.Length >= A_Index && delays[A_Index] > 0 ? delays[A_Index] : 100})
        DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    }
    DllCall("gdiplus\GdipDisposeImage", "ptr", img)
    return {w: w, h: h, list: list}
}

; list [{d: Buffer, ms}], all w x h
; (always a new file name, so no redraw can load it half-written)
PFWrite(base, list, w, h) {
    if list.Length > 1 {
        fr := []
        for f in list
            fr.Push({buf: f.d, ms: f.ms})
        return GIFWrite(base ".gif", fr, w, h) ? base ".gif" : ""
    }
    b := 0, clsid := Buffer(16)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", w * 4, "int", 0x26200A, "ptr", list[1].d.Ptr, "ptr*", &b)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)      ; PNG
    bad := DllCall("gdiplus\GdipSaveImageToFile", "ptr", b, "wstr", base ".png", "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    return bad ? "" : base ".png"
}

; ---- an editor's frames. list [{d, ms}]: d is whatever the editor calls a frame; list[cur].d is only up to date after
; PFKeep (the editor draws on its own copy)
PFNew(list) => {list: list, cur: 1, onion: false, play: false, back: 1, at: 0}
PFKeep(fr, take) => (fr.play ? 0 : fr.list[fr.cur].d := take.Call())

PFGo(fr, i, take, put) {
    PFKeep(fr, take)
    fr.cur := i
    put.Call(fr.list[i].d)
}

; act: prev next copy new del onion play ms. blank() / copy(d) make a frame; done() = redraw. true = something changed
PFAct(fr, act, take, put, blank, copy, done) {
    if act != "play"
        PFStop(fr, put)
    n := fr.list.Length
    switch act {
        case "prev": PFGo(fr, fr.cur > 1 ? fr.cur - 1 : n, take, put)
        case "next": PFGo(fr, fr.cur < n ? fr.cur + 1 : 1, take, put)
        case "copy", "new":
            if n >= PFMax {
                ToolTip "At most " PFMax " frames."
                return (SetTimer(() => ToolTip(), -2000), false)
            }
            PFKeep(fr, take)
            fr.list.InsertAt(fr.cur + 1, {d: act = "copy" ? copy.Call(fr.list[fr.cur].d) : blank.Call(), ms: fr.list[fr.cur].ms})
            put.Call(fr.list[++fr.cur].d)
            return true
        case "del":
            if n < 2
                return false
            fr.list.RemoveAt(fr.cur), fr.cur := Min(fr.cur, n - 1)
            put.Call(fr.list[fr.cur].d)
            return true
        case "onion": fr.onion := !fr.onion
        case "ms":
            RLTAsk("How long this frame shows, in ms (all 100 = every frame)", fr.list[fr.cur].ms, PFTyped.Bind(fr, done), , , 300)
        case "play":
            if fr.play
                PFStop(fr, put)
            else if n > 1
                PFKeep(fr, take), fr.back := fr.cur, fr.play := true, fr.at := A_TickCount + fr.list[fr.cur].ms
    }
    return false
}
PFTyped(fr, done, text) {
    if !RegExMatch(text, "i)^\s*(all)?\s*(\d+)\s*(ms)?\s*$", &m)
        return
    ms := Max(20, Min(10000, Integer(m[2])))
    if m[1] = ""
        fr.list[fr.cur].ms := ms
    else
        for f in fr.list
            f.ms := ms
    done.Call()
}
PFStop(fr, put) {
    if fr.play
        fr.play := false, fr.cur := fr.back, put.Call(fr.list[fr.cur].d)
}
; while playing: true when the next frame was put up
PFStep(fr, put) {
    if !fr.play || A_TickCount < fr.at
        return false
    fr.cur := Mod(fr.cur, fr.list.Length) + 1, fr.at := A_TickCount + fr.list[fr.cur].ms
    put.Call(fr.list[fr.cur].d)
    return true
}

; the frame controls in a row (528 wide), zones "pf:<act>"
PFBar(g, x, y, fr, zones) {
    n := fr.list.Length
    for b in [["prev", "◀", 28, false], ["", "FRAME " fr.cur " / " n, 92, false], ["next", "▶", 28, false], ["play", fr.play ? "STOP" : "PLAY", 52, fr.play]
        , ["copy", "+ COPY", 60, false], ["new", "+ EMPTY", 64, false], ["del", "DELETE", 58, false], ["ms", fr.list[fr.cur].ms " ms", 62, false]
        , ["onion", "GHOST", 56, fr.onion]] {
        if b[1] = ""
            RLText(g, b[2], x, y, b[3], 26, 11, RL.gold)
        else {
            zones["pf:" b[1]] := [x, y, b[3], 26]
            RLBox(g, x, y, b[3], 26, b[4] ? "selected" : n < 2 && (b[1] = "prev" || b[1] = "next" || b[1] = "del" || b[1] = "play") ? "disabled" : "normal")
            RLTextFit(g, b[2], x, y, b[3], 26, 11, RL.ink)
        }
        x += b[3] + 3
    }
}
