; ============================================================================
;  OBLogic - the Mana Overlay Builder's model. Pure logic (no screen, no drawing), tested by
;  tests\test_overlaybuilder.ahk. Design: docs/superpowers/specs/2026-11-30-mana-overlay-builder-design.md.
;    A layer is a flat object: kind, name, hidden, alpha (%), and the kind's own fields (OBNew lists them).
;    OBKinds                      [kind, label] in the ADD list's order
;    OBFree(kind)                 image / pixel / text / shape: placed by hand (move, resize, rotate, anchor)
;    OBNew(kind)                  a layer with its defaults
;    OBParts(l, bar, client)      where it draws: [{x, y, w, h, rot, p, file, text, ...}] in screen pixels.
;                                 bar = the game's mana bar {x, y, w, h}; client = the Roblox window's client area
;    OBCapped(l, bar, client)     does it cover the bar's middle (the mana reader must see through it)?
;    OBAlpha(l, bar, client)      its opacity %, capped at OBCap when it covers the bar
;    OBIniText(layers) / OBParse(body)   [ManaOverlay] lines "OB<n>=kind|key=value;..." (only non-defaults)
;    OBSnapAngle(a, shift), OBAngle(cx, cy, x, y), OBRotBox(x, y, w, h, rot), OBHit(part, x, y)
;    OBHistory()                  undo / redo of the whole layer list (as OBIniText)
; ============================================================================

global OBCap := 70                                   ; % (user, 2026-11-30)
global OBTickPs := [10, 20, 30, 40, 50, 60, 70, 80, 90, 100]   ; (0 % is no tick, user)
global OBNumPs := [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100]  ; labels: 0 % and 100 % too, both start off (user, 2026-12-01)
OBPsOf(l) => l.kind = "numbers" ? OBNumPs : OBTickPs
; fonts for text layers and labels ("RL" = the menu's own font; OTHER… types any installed font; user, 2026-12-01)
global OBFonts := ["RL", "Segoe UI", "Arial", "Arial Black", "Impact", "Bahnschrift", "Trebuchet MS", "Verdana", "Georgia"
    , "Times New Roman", "Palatino Linotype", "Book Antiqua", "Courier New", "Consolas", "Comic Sans MS", "Gabriola"]
global OBKinds := [["image", "IMAGE"], ["ticks", "TICKS"], ["numbers", "NUMBERS"], ["top", "TOP"], ["bottom", "BOTTOM"]
    , ["left", "LEFT SIDE"], ["right", "RIGHT SIDE"], ["range", "RANGE"], ["pixel", "PIXEL ART"], ["text", "TEXT"]
    , ["shape", "SHAPE"], ["deframe", "DEF. FRAME"]]
; DEF. FRAME (user, 2026-11-30): the game's own frame (the user's close-up, Builder\default-bar.png, 261 x 2237), its
; inside (the purple-grey, x 51-210 y 58-2178) fitted to the bar and cut out; recolourable
global OBDefImg := {w: 261, h: 2237}, OBDefIn := {x: 51, y: 58, w: 160, h: 2121}

; the move / stretch saved at another window size, for this one (nothing saved here): same shift and width %, and
; the height as many pixels shorter / taller than the bar as there (the user's own at 4 sizes, 2026-12-06: always
; 7,6, ~70 % wide and ~11 px shorter). hS / hT = the MANA BAR box's height there / here.
OBCarryAdj(a, hS, hT) => {dx: a.dx, dy: a.dy, sx: a.sx, sy: Max(5, Round((hT + hS * a.sy / 100 - hS) * 100 / hT, 1))}

; EDIT ON SCREEN in BUILDER mode: the new move / stretch a0 -> {dx, dy, sx, sy} when the overlay is scaled by fx, fy.
; pinR / pinB: the bar's right / bottom edge stays where it is, else its left / top (user, 2026-12-06: scaling also
; moved it: the shift came from the whole edit box, which is wider than the bar). bar = the MANA BAR box.
OBScaleAdj(a0, bar, fx, fy, pinR, pinB) {
    Size(full, pct) => Max(4, Round(full * pct / 100))           ; the same rounding as OBLiveBar
    sx := Max(5, Round(a0.sx * fx, 1)), sy := Max(5, Round(a0.sy * fy, 1))
    dx := Round(a0.dx), dy := Round(a0.dy)
    if pinR
        dx += Size(bar.w, a0.sx) - Size(bar.w, sx)
    if pinB
        dy += Size(bar.h, a0.sy) - Size(bar.h, sy)
    return {dx: dx, dy: dy, sx: sx, sy: sy}
}

; the bar's whole inner area across: the purple inside plus its dark border (11 close-up pixels each side, the
; same area DEF. FRAME / KEEP BAR CLEAR leave open: user 2026-12-01, ranges and ticks left a gap there)
OBInner(bar) {
    s := bar.w / OBDefIn.w
    ; both edges snapped to whole pixels the same way (user, 2026-12-01: rounding x and the width separately left the
    ; right dark column out at some bar sizes); the same columns as KEEP BAR CLEAR (OBClearRegion)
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
    l := {kind: kind, name: "", hidden: 0, alpha: 100, dx: 0, dy: 0, rot: 0}      ; any layer can turn (user)
    if OBMaskable(kind)                              ; KEEP THE BAR CLEAR: never drawn over the bar's inside (user)
        l.mask := 0
    if OBFree(kind) {                                ; x, y: from the bar's top-left (anchor bar) or the window's
        l.anchor := "bar", l.x := -60, l.y := 0, l.w := 32, l.h := 32, l.rot := 0, l.fx := 0.5, l.fy := 0.5
        l.file := ""                                 ;   centre as a fraction of it (anchor screen)
    }
    switch kind {
        case "text":
            l.font := "RL", l.text := "Text", l.size := 14, l.color := 0xFFFFF8EE, l.outline := 0xFF2F2912, l.bold := 1, l.w := 80, l.h := 24
        case "shape":
            l.shape := "box", l.color := 0xFFE6AB71, l.thick := 2, l.w := 40, l.h := 20
        case "pixel":
            l.w := 16, l.h := 16
        case "ticks":
            l.sw := 100, l.sh := 100                 ; STRETCH every tick at once (user, 2026-11-30)
            for p in OBTickPs {                      ; every 10 %; 100 starts off. LOOK: colour line or picture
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
            l.from := 40, l.to := 60, l.fill := "color", l.color := 0xFF9370DB, l.file := "", l.alpha := 40   ; user: 40 %
        case "deframe":
            l.color := 0, l.grad := ""               ; 0 = its own colours, else recoloured to this; grad: a gradient
                                                     ; (core/GradientLogic.ahk text, user 2026-12-06), before the colour
    }
    return l
}

; a name nobody has yet: "Ticks", "Ticks 2", ...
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
            inn := OBInner(bar)                      ; a full-length tick spans the whole inner area
            for p in OBTickPs {
                k := "t" p "_"
                if !l.%k "on"%
                    continue
                if l.%k "mode"% = "image" && l.%k "file"% != "" && l.%k "w"% > 0 {
                    w := l.%k "w"%, h := l.%k "h"%
                } else
                    w := Max(1, Round(inn.w * l.%k "len"% / 100)), h := Max(1, l.%k "thick"%)
                w0 := w, h0 := h, w := Max(1, Round(w * Max(1, l.sw) / 100)), h := Max(1, Round(h * Max(1, l.sh) / 100))   ; STRETCH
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
                w := Max(1, Round(w * Max(1, l.sw) / 100)), h := Max(1, Round(h * Max(1, l.sh) / 100))      ; STRETCH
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
            if y2 > y1 {                             ; (FROM = TO: nothing to draw)
                inn := OBInner(bar)
                parts.Push({x: inn.x + l.dx, y: y1 + l.dy, w: inn.w, h: y2 - y1, rot: l.rot
                    , file: l.fill = "image" ? l.file : "", color: l.color})
            }
        case "deframe":                              ; the whole frame around the bar (scaled by the bar's width)
            s := bar.w / OBDefIn.w
            parts.Push({x: bar.x - OBDefIn.x * s + l.dx, y: bar.y - OBDefIn.y * s + l.dy, w: OBDefImg.w * s
                , h: bar.h + (OBDefImg.h - OBDefIn.h) * s, rot: l.rot})
    }
    return parts
}

; covers the bar's middle half across, over more than a tenth of its height (the reader reads there)
OBCapped(l, bar, client := "") {
    if OBMasked(l)                                   ; it keeps the bar clear: nothing over it to see through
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

; ------------------------------------------------------------------ angles and hit tests
OBSnapAngle(a, shift := false) {
    a := Mod(Mod(a, 360) + 360, 360)
    if shift
        a := Mod(Round(a / 45) * 45, 360)
    return Round(a, 1)
}

OBAtan2(y, x) {                                       ; AHK v2 has no ATan2
    if x > 0
        return ATan(y / x)
    if x < 0
        return ATan(y / x) + (y >= 0 ? 3.14159265 : -3.14159265)
    return y > 0 ? 1.5707963 : y < 0 ? -1.5707963 : 0
}

; the angle of (x, y) seen from the centre: 0 = straight up, clockwise (screen y grows downwards)
OBAngle(cx, cy, x, y) => OBSnapAngle(OBAtan2(y - cy, x - cx) * 57.29578 + 90)

; the box around a w x h box at x, y turned rot degrees about its centre
OBRotBox(x, y, w, h, rot) {
    if !rot
        return {x: x, y: y, w: w, h: h}
    r := rot * 3.141592653589793 / 180, c := Abs(Cos(r)), s := Abs(Sin(r))
    bw := Round(w * c + h * s, 4), bh := Round(w * s + h * c, 4)       ; Round: cos 90 is 6e-17, not 0
    return {x: Floor(x + w / 2 - bw / 2), y: Floor(y + h / 2 - bh / 2), w: Ceil(bw) + 1, h: Ceil(bh) + 1}
}

; is (px, py) inside the part, turned with it?
OBHit(pt, px, py) {
    cx := pt.x + pt.w / 2, cy := pt.y + pt.h / 2
    r := -pt.rot * 3.141592653589793 / 180
    dx := px - cx, dy := py - cy
    lx := dx * Cos(r) - dy * Sin(r), ly := dx * Sin(r) + dy * Cos(r)
    return Abs(lx) <= pt.w / 2 && Abs(ly) <= pt.h / 2
}

; ------------------------------------------------------------------ saving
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

; lines OB1=, OB2=, ... in number order; unknown kinds skipped; numbers stay numbers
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
    for n, l in found                                ; Map keys come out in number order
        out.Push(l)
    return out
}

; ------------------------------------------------------------------ undo / redo
class OBHistory {
    __New(limit := 60) {
        this.back := [], this.fwd := [], this.limit := limit
    }
    ; before a change: remember how it was
    Push(text) {
        if this.back.Length && this.back[this.back.Length] == text
            return
        this.back.Push(text), this.fwd := []
        if this.back.Length > this.limit
            this.back.RemoveAt(1)
    }
    ; cur = how it is now; returns how it was ("" = nothing to undo)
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
