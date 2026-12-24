
global OBCap := 70
global OBTickPs := [10, 20, 30, 40, 50, 60, 70, 80, 90, 100]
global OBNumPs := [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100]
OBPsOf(l) => l.kind = "numbers" ? OBNumPs : OBTickPs
global OBFonts := ["RL", "Segoe UI", "Arial", "Arial Black", "Impact", "Bahnschrift", "Trebuchet MS", "Verdana", "Georgia"
    , "Times New Roman", "Palatino Linotype", "Book Antiqua", "Courier New", "Consolas", "Comic Sans MS", "Gabriola"]
global OBKinds := [["image", "IMAGE"], ["ticks", "TICKS"], ["numbers", "NUMBERS"], ["top", "TOP"], ["bottom", "BOTTOM"]
    , ["left", "LEFT SIDE"], ["right", "RIGHT SIDE"], ["range", "RANGE"], ["pixel", "PIXEL ART"], ["text", "TEXT"]
    , ["shape", "SHAPE"], ["deframe", "DEF. FRAME"]]
global OBDefImg := {w: 261, h: 2237}, OBDefIn := {x: 51, y: 58, w: 160, h: 2121}

OBCarryAdj(a, hS, hT) => {dx: a.dx, dy: a.dy, sx: a.sx, sy: Max(5, Round((hT + hS * a.sy / 100 - hS) * 100 / hT, 1))}

OBScaleAdj(a0, bar, fx, fy, pinR, pinB) {
    Size(full, pct) => Max(4, Round(full * pct / 100))
    sx := Max(5, Round(a0.sx * fx, 1)), sy := Max(5, Round(a0.sy * fy, 1))
    dx := Round(a0.dx), dy := Round(a0.dy)
    if pinR
        dx += Size(bar.w, a0.sx) - Size(bar.w, sx)
    if pinB
        dy += Size(bar.h, a0.sy) - Size(bar.h, sy)
    return {dx: dx, dy: dy, sx: sx, sy: sy}
}

OBInner(bar) {
    s := bar.w / OBDefIn.w
    l := Round(bar.x - 11 * s), r := Round(bar.x + bar.w + 11 * s)
    return {x: l, w: r - l}
}

OBFree(kind) => kind = "image" || kind = "pixel" || kind = "text" || kind = "shape"
OBMaskable(kind) => OBFree(kind) || kind = "top" || kind = "bottom" || kind = "left" || kind = "right"
OBMasked(l) => l.HasOwnProp("mask") && l.mask
OBKindLabel(kind) {
    for k in OBKinds
        if k[1] = kind
            return k[2]
    return StrUpper(kind)
}

OBNew(kind) {
    l := {kind: kind, name: "", hidden: 0, alpha: 100, dx: 0, dy: 0, rot: 0}
    if OBMaskable(kind)
        l.mask := 0
    if OBFree(kind) {
        l.anchor := "bar", l.x := -60, l.y := 0, l.w := 32, l.h := 32, l.rot := 0, l.fx := 0.5, l.fy := 0.5
        l.file := ""
    }
    switch kind {
        case "text":
            l.font := "RL", l.text := "Text", l.size := 14, l.color := 0xFFFFF8EE, l.outline := 0xFF2F2912, l.bold := 1, l.w := 80, l.h := 24
        case "shape":
            l.shape := "box", l.color := 0xFFE6AB71, l.thick := 2, l.w := 40, l.h := 20
        case "pixel":
            l.w := 16, l.h := 16
        case "ticks":
            l.sw := 100, l.sh := 100
            for p in OBTickPs {
                l.%"t" p "_on"% := p < 100 ? 1 : 0, l.%"t" p "_mode"% := "color"
                l.%"t" p "_file"% := "", l.%"t" p "_w"% := 0, l.%"t" p "_h"% := 0
                l.%"t" p "_len"% := 100, l.%"t" p "_thick"% := 2, l.%"t" p "_color"% := 0xFFE6AB71
                l.%"t" p "_alpha"% := 100, l.%"t" p "_dx"% := 0, l.%"t" p "_dy"% := 0, l.%"t" p "_rot"% := 0
            }
        case "numbers":
            l.side := "R", l.gap := 4, l.size := 11, l.color := 0xFFFFF8EE, l.outline := 0xFF2F2912, l.sw := 100, l.sh := 100
            l.font := "RL"
            for p in OBNumPs {
                l.%"n" p "_on"% := p > 0 && p < 100 ? 1 : 0, l.%"n" p "_mode"% := "text"
                l.%"n" p "_file"% := "", l.%"n" p "_w"% := 0, l.%"n" p "_h"% := 0, l.%"n" p "_text"% := p "%"
            }
        case "top", "bottom":
            l.file := "", l.w := 0, l.h := 0, l.stretch := 0
        case "left", "right":
            l.file := "", l.w := 0, l.h := 0
        case "range":
            l.from := 40, l.to := 60, l.fill := "color", l.color := 0xFF9370DB, l.file := "", l.alpha := 40
        case "deframe":
            l.color := 0, l.grad := ""
    }
    return l
}

OBDefaultName(kind, layers) {
    base := StrTitle(OBKindLabel(kind)), n := 1
    loop {
        name := n = 1 ? base : base " " n
        taken := false
        for l in layers
            if l.name = name
                taken := true
        if !taken
            return name
        n++
    }
}

OBLineY(bar, p) => bar.y + Round(bar.h * (100 - p) / 100)

OBParts(l, bar, client := "") {
    parts := []
    if OBFree(l.kind) {
        if l.anchor = "screen" && IsObject(client)
            x := client.x + Round(client.w * l.fx - l.w / 2), y := client.y + Round(client.h * l.fy - l.h / 2)
        else
            x := bar.x + l.x, y := bar.y + l.y
        parts.Push({x: x, y: y, w: l.w, h: l.h, rot: l.rot, file: l.file})
        return parts
    }
    switch l.kind {
        case "ticks":
            inn := OBInner(bar)
            for p in OBTickPs {
                k := "t" p "_"
                if !l.%k "on"%
                    continue
                if l.%k "mode"% = "image" && l.%k "file"% != "" && l.%k "w"% > 0 {
                    w := l.%k "w"%, h := l.%k "h"%
                } else
                    w := Max(1, Round(inn.w * l.%k "len"% / 100)), h := Max(1, l.%k "thick"%)
                w0 := w, h0 := h, w := Max(1, Round(w * Max(1, l.sw) / 100)), h := Max(1, Round(h * Max(1, l.sh) / 100))
                parts.Push({x: inn.x + (inn.w - w0) // 2 + (w0 - w) // 2 + l.dx + l.%k "dx"%, y: OBLineY(bar, p) - h // 2 + l.dy + l.%k "dy"%
                    , w: w, h: h, rot: l.%k "rot"%, p: p, file: l.%k "file"%, color: l.%k "color"%, alpha: l.%k "alpha"%})
            }
        case "numbers":
            for p in OBNumPs {
                k := "n" p "_"
                if !l.%k "on"%
                    continue
                pic := l.%k "mode"% = "image" && l.%k "file"% != "" && l.%k "w"% > 0
                w := pic ? l.%k "w"% : Round(l.size * 0.7 * Max(1, StrLen(l.%k "text"%))) + l.size
                h := pic ? l.%k "h"% : l.size + 8
                w := Max(1, Round(w * Max(1, l.sw) / 100)), h := Max(1, Round(h * Max(1, l.sh) / 100))
                x := l.side = "L" ? bar.x - l.gap - w : bar.x + bar.w + l.gap
                parts.Push({x: x + l.dx, y: OBLineY(bar, p) - h // 2 + l.dy, w: w, h: h, rot: l.rot, p: p
                    , file: pic ? l.%k "file"% : "", text: pic ? "" : l.%k "text"%})
            }
        case "top", "bottom":
            if l.file = "" || l.w <= 0
                return parts
            w := l.stretch ? bar.w : l.w
            parts.Push({x: bar.x + (bar.w - w) // 2 + l.dx, y: (l.kind = "top" ? bar.y - l.h : bar.y + bar.h) + l.dy
                , w: w, h: l.h, rot: l.rot, file: l.file})
        case "left", "right":
            if l.file = "" || l.w <= 0
                return parts
            parts.Push({x: (l.kind = "left" ? bar.x - l.w : bar.x + bar.w) + l.dx, y: bar.y + l.dy, w: l.w, h: bar.h
                , rot: l.rot, file: l.file})
        case "range":
            lo := Max(0, Min(l.from, l.to)), hi := Min(100, Max(l.from, l.to))
            y1 := OBLineY(bar, hi), y2 := OBLineY(bar, lo)
            if y2 > y1 {
                inn := OBInner(bar)
                parts.Push({x: inn.x + l.dx, y: y1 + l.dy, w: inn.w, h: y2 - y1, rot: l.rot
                    , file: l.fill = "image" ? l.file : "", color: l.color})
            }
        case "deframe":
            s := bar.w / OBDefIn.w
            parts.Push({x: bar.x - OBDefIn.x * s + l.dx, y: bar.y - OBDefIn.y * s + l.dy, w: OBDefImg.w * s
                , h: bar.h + (OBDefImg.h - OBDefIn.h) * s, rot: l.rot})
    }
    return parts
}

OBCapped(l, bar, client := "") {
    if OBMasked(l)
        return false
    if l.kind = "range"
        return true
    if !OBFree(l.kind)
        return false
    for pt in OBParts(l, bar, client) {
        b := OBRotBox(pt.x, pt.y, pt.w, pt.h, pt.rot)
        over := Min(b.y + b.h, bar.y + bar.h) - Max(b.y, bar.y)
        if b.x <= bar.x + bar.w // 4 && b.x + b.w >= bar.x + bar.w - bar.w // 4 && over > Max(8, bar.h // 10)
            return true
    }
    return false
}

OBAlpha(l, bar, client := "") => OBCapped(l, bar, client) ? Min(l.alpha, OBCap) : l.alpha

OBSnapAngle(a, shift := false) {
    a := Mod(Mod(a, 360) + 360, 360)
    if shift
        a := Mod(Round(a / 45) * 45, 360)
    return Round(a, 1)
}

OBAtan2(y, x) {
    if x > 0
        return ATan(y / x)
    if x < 0
        return ATan(y / x) + (y >= 0 ? 3.14159265 : -3.14159265)
    return y > 0 ? 1.5707963 : y < 0 ? -1.5707963 : 0
}

OBAngle(cx, cy, x, y) => OBSnapAngle(OBAtan2(y - cy, x - cx) * 57.29578 + 90)

OBRotBox(x, y, w, h, rot) {
    if !rot
        return {x: x, y: y, w: w, h: h}
    r := rot * 3.141592653589793 / 180, c := Abs(Cos(r)), s := Abs(Sin(r))
    bw := Round(w * c + h * s, 4), bh := Round(w * s + h * c, 4)
    return {x: Floor(x + w / 2 - bw / 2), y: Floor(y + h / 2 - bh / 2), w: Ceil(bw) + 1, h: Ceil(bh) + 1}
}

OBHit(pt, px, py) {
    cx := pt.x + pt.w / 2, cy := pt.y + pt.h / 2
    r := -pt.rot * 3.141592653589793 / 180
    dx := px - cx, dy := py - cy
    lx := dx * Cos(r) - dy * Sin(r), ly := dx * Sin(r) + dy * Cos(r)
    return Abs(lx) <= pt.w / 2 && Abs(ly) <= pt.h / 2
}

OBEsc(s) => StrReplace(StrReplace(StrReplace(StrReplace(StrReplace(StrReplace(s, "%", "%25"), ";", "%3B"), "=", "%3D")
    , "|", "%7C"), "`n", "%0A"), "`r", "%0D")
OBUnesc(s) => StrReplace(StrReplace(StrReplace(StrReplace(StrReplace(StrReplace(s, "%0D", "`r"), "%0A", "`n"), "%7C", "|")
    , "%3D", "="), "%3B", ";"), "%25", "%")

OBLine(l) {
    d := OBNew(l.kind), s := ""
    for k, v in l.OwnProps() {
        if k = "kind" || d.HasOwnProp(k) && d.%k% == v
            continue
        s .= (s = "" ? "" : ";") k "=" OBEsc(String(v))
    }
    return l.kind "|" s
}

OBIniText(layers) {
    s := ""
    for i, l in layers
        s .= (i > 1 ? "`n" : "") "OB" i "=" OBLine(l)
    return s
}

OBParse(body) {
    found := Map()
    for line in StrSplit(body, "`n", "`r") {
        if !RegExMatch(line, "^OB(\d+)=([a-z]+)\|(.*)$", &m)
            continue
        ok := false
        for k in OBKinds
            ok := ok || k[1] = m[2]
        if !ok
            continue
        l := OBNew(m[2])
        for kv in StrSplit(m[3], ";") {
            if (eq := InStr(kv, "=")) < 2
                continue
            k := SubStr(kv, 1, eq - 1), v := OBUnesc(SubStr(kv, eq + 1))
            if !RegExMatch(k, "^[A-Za-z][A-Za-z0-9_]*$")
                continue
            l.%k% := IsNumber(v) && k != "name" && k != "text" && !RegExMatch(k, "_(text|mode)$") ? Number(v) : v
        }
        found[Integer(m[1])] := l
    }
    out := []
    for n, l in found
        out.Push(l)
    return out
}

class OBHistory {
    __New(limit := 60) {
        this.back := [], this.fwd := [], this.limit := limit
    }
    Push(text) {
        if this.back.Length && this.back[this.back.Length] == text
            return
        this.back.Push(text), this.fwd := []
        if this.back.Length > this.limit
            this.back.RemoveAt(1)
    }
    Undo(cur) {
        if !this.back.Length
            return ""
        this.fwd.Push(cur)
        return this.back.Pop()
    }
    Redo(cur) {
        if !this.fwd.Length
            return ""
        this.back.Push(cur)
        return this.fwd.Pop()
    }
}
