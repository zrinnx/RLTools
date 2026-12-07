; ============================================================================
;  GradientLogic - gradients for recolouring a picture (DEF. FRAME in both overlays; user, 2026-12-06: like
;  Photoshop's gradient tool, several colours). Pure, tested by tests\test_gradient.ahk.
;  A gradient = {type, angle, scale, shift, steps, shade, repeat, stops: [{p: 0-100, c: ARGB}, ...]}
;    type    linear | mirror (out from the middle, both ways) | radial (from the centre) | around (like a clock)
;    angle   degrees, 0 = left to right, 90 = bottom to top; around: where it starts, 0 = the top, clockwise
;    scale   % of the picture it is spread over;  shift  % it slides along;  repeat  starts again past its ends
;    steps   0 = smooth, else that many flat bands;  shade  keep the picture's own light and dark
;  As text (settings, presets): "type,angle,scale,shift,steps,shade,repeat~p,AARRGGBB~p,AARRGGBB..." (no | ; =)
;    GRNew(c1, c2) / GRParse(text) / GRText(o)     GRParse: "" when it isn't one
;    GRAt(o, t)                       its colour (ARGB) at t = 0..1
;    GRGeo(o, w, h) + GRSpot(geo, x, y)            where (0..1) a w x h picture's pixel is along it
;    GRPaint(scan, stride, w, h, o)   recolour ARGB pixels: the dark outline stays dark
;    GRAdd(o, p) / GRMoveStop(o, i, p)             a stop put in / moved; both return its number
;    GRReverse(o) / GREven(o)
; ============================================================================

GRNew(c1 := 0xFFE6AB71, c2 := 0xFFBA0000) => {type: "linear", angle: 0, scale: 100, shift: 0, steps: 0, shade: 1, repeat: 0
    , stops: [{p: 0, c: c1}, {p: 100, c: c2}]}

GRText(o) {
    s := o.type "," GRNum(o.angle) "," GRNum(o.scale) "," GRNum(o.shift) "," o.steps "," o.shade "," o.repeat
    for st in o.stops
        s .= "~" GRNum(st.p) "," Format("{:08X}", st.c)
    return s
}
GRNum(v) => Round(v, 1) = Round(v) ? Round(v) : Round(v, 1)

GRParse(text) {
    parts := StrSplit(text, "~")
    if parts.Length < 3 || !RegExMatch(parts[1], "^(linear|mirror|radial|around),(-?[\d.]+),([\d.]+),(-?[\d.]+),(\d+),([01]),([01])$", &m)
        return ""
    o := {type: m[1], angle: Number(m[2]), scale: Max(1, Number(m[3])), shift: Number(m[4]), steps: Min(64, Integer(m[5]))
        , shade: Integer(m[6]), repeat: Integer(m[7]), stops: []}
    loop parts.Length - 1 {
        if !RegExMatch(parts[A_Index + 1], "i)^([\d.]+),([0-9A-F]{8})$", &s)
            return ""
        o.stops.Push({p: Max(0, Min(100, Number(s[1]))), c: Integer("0x" s[2])})
    }
    GRSort(o)
    return o
}

GRSort(o) {                                          ; by place; ones at the same place keep their order
    loop o.stops.Length - 1 {
        i := A_Index + 1
        while i > 1 && o.stops[i - 1].p > o.stops[i].p
            t := o.stops[i], o.stops[i] := o.stops[i - 1], o.stops[i - 1] := t, i--
    }
}

GRAt(o, t) {
    t := Max(0, Min(1, t))
    if o.steps > 1
        t := Floor(Min(t, 0.99999) * o.steps) / (o.steps - 1)
    p := t * 100, st := o.stops
    if p <= st[1].p
        return st[1].c
    loop st.Length - 1 {
        a := st[A_Index], b := st[A_Index + 1]
        if p > b.p
            continue
        if b.p <= a.p
            return b.c
        f := (p - a.p) / (b.p - a.p), c := 0
        for sh in [24, 16, 8, 0]
            c |= Round((a.c >> sh & 255) * (1 - f) + (b.c >> sh & 255) * f) << sh
        return c
    }
    return st[st.Length].c
}

GRGeo(o, w, h) {
    r := o.angle * 0.017453292519943295, hw := Max(0.5, (w - 1) / 2), hh := Max(0.5, (h - 1) / 2)
    co := Cos(r), si := Sin(r)
    return {type: o.type, hw: hw, hh: hh, co: co, si: si, ext: Abs(hw * co) + Abs(hh * si), k: 100 / o.scale, shift: o.shift / 100
        , turn: o.angle / 360, wrap: o.repeat || o.type = "around"}
}

GRSpot(geo, x, y) {
    dx := x - geo.hw, dy := y - geo.hh
    switch geo.type {
        case "linear": t := (dx * geo.co - dy * geo.si) / geo.ext / 2 * geo.k + 0.5
        case "mirror": t := Abs(dx * geo.co - dy * geo.si) / geo.ext * geo.k
        case "radial": t := Sqrt((dx / geo.hw) ** 2 + (dy / geo.hh) ** 2) / 1.4142135623730951 * geo.k
        default:                                     ; around: clockwise from the top, the corners a quarter apart
            ax := dx / geo.hw, ay := dy / geo.hh
            a := ay = 0 ? (ax >= 0 ? 0.25 : 0.75) : ATan(-ax / ay) / 6.283185307179586 + (ay > 0 ? 0.5 : 0)
            t := a - geo.turn
            t := (t - Floor(t)) * geo.k
    }
    t += geo.shift
    return geo.wrap ? (t >= 0 && t <= 1 ? t : t - Floor(t)) : Max(0, Min(1, t))
}

; the dark outline (brightest channel under 70) stays; the rest takes the gradient's colour, times the pixel's own
; brightness when shade is on. A stop's opacity makes the picture see-through there.
GRPaint(scan, stride, w, h, o) {
    lut := []
    loop 256
        lut.Push(GRAt(o, (A_Index - 1) / 255))
    geo := GRGeo(o, w, h)
    loop h {
        row := scan + (A_Index - 1) * stride, y := A_Index - 1
        loop w {
            px := NumGet(row, (A_Index - 1) * 4, "uint")
            if !(al := px >> 24)
                continue
            r := px >> 16 & 255, gg := px >> 8 & 255, b := px & 255, v := Max(r, gg, b)
            if v < 70
                continue
            c := lut[Round(GRSpot(geo, A_Index - 1, y) * 255) + 1], mix := v >= 120 ? 1 : (v - 70) / 50
            f := o.shade ? Min(1, v / 230) : 1
            NumPut("uint", Round(al * (1 - mix + mix * (c >> 24) / 255)) << 24
                | Round(r * (1 - mix) + (c >> 16 & 255) * f * mix) << 16
                | Round(gg * (1 - mix) + (c >> 8 & 255) * f * mix) << 8
                | Round(b * (1 - mix) + (c & 255) * f * mix), row, (A_Index - 1) * 4)
        }
    }
}

; the same for a whole GDI+ bitmap
GRPaintBitmap(bmp, o) {
    w := 0, h := 0, rc := Buffer(16, 0), bd := Buffer(32, 0)
    DllCall("gdiplus\GdipGetImageWidth", "ptr", bmp, "uint*", &w), DllCall("gdiplus\GdipGetImageHeight", "ptr", bmp, "uint*", &h)
    NumPut("int", w, rc, 8), NumPut("int", h, rc, 12)
    if DllCall("gdiplus\GdipBitmapLockBits", "ptr", bmp, "ptr", rc, "uint", 3, "int", 0x26200A, "ptr", bd)
        return
    GRPaint(NumGet(bd, 16, "ptr"), NumGet(bd, 8, "int"), w, h, o)
    DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", bmp, "ptr", bd)
}

GRAdd(o, p) {
    s := {p: Max(0, Min(100, p)), c: 0}, keep := o.steps
    o.steps := 0, s.c := GRAt(o, s.p / 100), o.steps := keep     ; the colour already there
    i := 1
    while i <= o.stops.Length && o.stops[i].p <= s.p
        i++
    o.stops.InsertAt(i, s)
    return i
}

GRMoveStop(o, i, p) {
    s := o.stops[i], s.p := Max(0, Min(100, p))
    GRSort(o)
    for k, x in o.stops
        if x = s
            return k
    return i
}

GRReverse(o) {
    out := []
    loop o.stops.Length
        s := o.stops[o.stops.Length + 1 - A_Index], out.Push({p: 100 - s.p, c: s.c})
    o.stops := out
}

GREven(o) {
    for i, s in o.stops
        s.p := (i - 1) * 100 / Max(1, o.stops.Length - 1)
}
