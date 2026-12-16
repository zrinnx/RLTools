; ============================================================================
;  BarLiveLogic - the General Overlay's live recolours (health, hunger, tox, lives, days) and ranges. Pure logic,
;  tested by tests\test_barlive.ahk. Reads {w, h, buf} pixel copies (core/Screen.ahk), never the screen.
;  Where things are, at every window size (the HUD keeps its size), from the DEF. FRAME picture and the user's
;  screenshots: dx from the window's centre, yb up from its bottom. Everything can sit 1 px lower (BLShift).
;    BLSpots()                        key -> {name, dx, yb, w, h, shade}; shade = each row's brightness
;    BLIsFill(key, c) / BLIsEmpty(c)  is this colour the bar's own fill / its empty part?
;    BLCells(key, gr, x, y, w, cover) the bar's columns along one row, as text: f filled, e not, c covered by a layer
;    BLLevel(cells, prev)             how many columns are filled. Where the edge is under something (covered), it stays
;                                     where it was, inside the covered part (user, 2026-12-08); "" = the bar isn't there
;    BLPct(gr, x, y, w, level)        that level in %, to the half. The fill ends in one dark pixel of its own (every half-filled bar in
;                                     the user's screenshots, 2026-12-15): it counts. Without it the edge's column is a mix of both colours
;    BLShift(gr, x, y)                how far down the counters sit (-1, 0, 1), "" = not seen
;    BLTint(c, num, tile, edge)       a counter pixel recoloured: num = the number's colour, tile = the tile's (0 = as it is)
;    BLTempTick(pix, w, h)            the temperature's moving tick: each column's {tick, back}: how much of it (0-1) is the tick's copper
;                                     and how much the blue-to-red behind it; "" = not seen
;    FBCold(at, was)                  is the tick (BLTempTick) at the very cold end? (Frostbite Alert)
;    BLTempPaint(pix, w, h, at, tick, back)  the box in other colours: tick(x, y), back(x, y) -> ARGB, "" = as it is
;    BLRange(div) / BLRangeDiv(a, b)  a range layer's from / to %, kept in its div as from * 1000 + to
;    BLStateText(o) / BLStateRead(t)  what RLTools tells BarLiveRun.ahk to show, as text and back
;    BLGet(key)                       what's known of a bar or counter: {level, cover, row, sig, pix}
;    BLRangeText(text)                "30-50" typed -> div, "" = not a range
; ============================================================================

BLSpots() {
    static m := Map(
        "health", {name: "Health", dx: -200, yb: 130, w: 400, h: 24, shade: [.71, .88, 1, 1.04, 1.06, 1.06, 1.05, 1.03, 1.01, .97, .95, .96
            , .95, .95, .95, .95, .95, .97, .99, 1, 1, .99, .85, .69]},
        "hunger", {name: "Hunger", dx: -173, yb: 102, w: 207, h: 6, shade: [.71, 1, 1, 1, 1, .83]},
        "tox", {name: "Toxicity", dx: -173, yb: 93, w: 207, h: 6, shade: [.86, 1, 1, 1, 1, .92]},
        "lives", {name: "Lives", dx: 118, yb: 102, w: 12, h: 16, tiles: 1},
        "days", {name: "Days", dx: 137, yb: 102, w: 38, h: 16, tiles: 3},
        "temp", {name: "Temperature", dx: 62, yb: 102, w: 30, h: 6},       ; (BLTempTick)
        "pct", {name: "Hunger and Tox %", dx: -173, yb: 110, w: 207, h: 31},       ; (the % while the mouse is over either bar)
        "hotbar", {name: "Hotbar", dx: -431, yb: 81, w: 864, h: 78})      ; (HotbarLogic.ahk)
    return m
}

BLGet(key) {
    static all := Map()
    return all.Has(key) ? all[key] : all[key] := {level: "", cover: "", row: BLSpots()[key].h // 2, sig: "", pix: ""}
}
BLStateText(o) {
    t := o.on "|" o.cx "|" o.cy "|" o.cw "|" o.ch "|" o.dim "|" o.speed "|" (o.HasOwnProp("rec") ? o.rec : 0) "|" (o.HasOwnProp("typing") ? o.typing : 0) "|" (o.HasOwnProp("hold") ? o.hold : 0) "|" (o.HasOwnProp("hide") ? o.hide : 0)
    for l in o.live
        t .= "`n" l.kind "|" l.file "|" l.tint "|" l.div "|" l.alpha "|" l.grad "|" l.row "|" l.cover
    return t
}
BLStateRead(t) {
    rows := StrSplit(t, "`n"), p := StrSplit(rows[1], "|"), live := []
    loop rows.Length - 1 {
        f := StrSplit(rows[A_Index + 1], "|")
        live.Push({kind: f[1], file: f[2], tint: Integer(f[3]), div: Integer(f[4]), alpha: Number(f[5]), grad: f[6], row: Integer(f[7]), cover: f[8]})
    }
    return {on: Integer(p[1]), cx: Integer(p[2]), cy: Integer(p[3]), cw: Integer(p[4]), ch: Integer(p[5]), dim: Integer(p[6]), speed: Integer(p[7])
        , rec: p.Length >= 8 ? Integer(p[8]) : 0, typing: p.Length >= 9 ? Integer(p[9]) : 0
        , hold: p.Length >= 10 ? Integer(p[10]) : 0, hide: p.Length >= 11 ? Integer(p[11]) : 0, live: live}
}

BLIsFill(key, c) {
    r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
    switch key {
        case "health": return r >= 0x70 && r > g * 2 && r > b * 2
        case "hunger": return Min(r, g) >= 0x60 && b * 1.8 < Min(r, g) && g * 1.6 > r
        case "tox": return g >= 0x50 && g > r * 1.2 && g > b * 1.2
    }
    return false
}
BLIsEmpty(c) => Abs((c >> 16 & 255) - 0x57) <= 22 && Abs((c >> 8 & 255) - 0x44) <= 22 && Abs((c & 255) - 0x4D) <= 22

BLCells(key, gr, x, y, w, cover := "") {
    s := "", known := 0, seen := 0
    loop w {
        if cover != "" && SubStr(cover, A_Index, 1) = "c" {
            s .= "c"
            continue
        }
        c := RLTGrabPix(gr, x + A_Index - 1, y), seen++
        if BLIsFill(key, c)
            s .= "f", known++
        else
            s .= "e", known += BLIsEmpty(c)
    }
    return seen && known >= seen * 0.6 ? s : ""      ; mostly other colours: something is over the bar
}

BLLevel(cells, prev) {
    if cells = ""
        return ""
    last := InStr(cells, "f", true, -1)              ; the right-most filled column
    if SubStr(cells, last + 1, 1) != "c"
        return last
    e := InStr(cells, "e", true, last + 1)           ; the edge is somewhere under the covered columns after it
    top := e ? e - 1 : StrLen(cells)
    return prev = "" ? top : Max(last, Min(top, prev))
}

; how full, in whole %: the filled columns, and how much of the edge's own colour is the fill's
BLPct(gr, x, y, w, level) {
    if level <= 0 || level >= w
        return level <= 0 ? 0 : 100
    Lum(c) => (c >> 16 & 255) * 3 + (c >> 8 & 255) * 6 + (c & 255)
    if Lum(RLTGrabPix(gr, x + level, y)) < 0.75 * Min(Lum(0x57444D), Lum(RLTGrabPix(gr, x + Max(0, level - 2), y)))
        return BLHalf((level + 1) / w)
    f := RLTGrabPix(gr, x + Max(0, level - 4), y), e := RLTGrabPix(gr, x + Min(w - 1, level + 3), y), n := level - 1.0
    for at in [level - 1, level] {
        c := RLTGrabPix(gr, x + at, y), up := dn := 0
        for sh in [16, 8, 0]
            d := (f >> sh & 255) - (e >> sh & 255), up += ((c >> sh & 255) - (e >> sh & 255)) * d, dn += d * d
        n += dn ? Max(0, Min(1, up / dn)) : at < level
    }
    return BLHalf(n / w)
}
BLHalf(part) => (n := Round(part * 200), Mod(n, 2) ? n // 2 ".5" : n // 2)

BLWhite(c) => (c >> 16 & 255) >= 0xF8 && Abs((c >> 8 & 255) - 0xF3) <= 5 && Abs((c & 255) - 0xE2) <= 6
; gr holds the counters: the lives tile's top-left at (x, y) when they sit at their usual height
BLShift(gr, x, y) {
    Solid(yy) {
        hits := 0
        loop 8
            hits += BLWhite(RLTGrabPix(gr, x + 1 + A_Index, yy))
        return hits >= 8
    }
    for d in [0, 1, -1]
        if !Solid(y + d) && Solid(y + d + 1) && Solid(y + d + 2) && !Solid(y + d + 15)
            return d
    return ""
}

; the tile's own shadow: its top and bottom row, and the corner pixels next to them (user, 2026-12-08)
BLEdge(x, y, h) => y = 0 || y = h - 1 || (y = 1 || y = h - 2) && (Mod(x, 13) = 0 || Mod(x, 13) = 11)
BLTint(c, num, tile, edge) {
    static ink := 0x3A2A1E, paper := 0xFFF3E2
    t := ((c >> 16 & 255) - (ink >> 16)) / ((paper >> 16) - (ink >> 16)), t := Max(0, Min(1, t))      ; 0 = the number, 1 = the tile
    out := 0xFF000000
    for sh in [16, 8, 0] {
        a := num ? num >> sh & 255 : ink >> sh & 255, b := tile ? tile >> sh & 255 : paper >> sh & 255
        out |= Round(edge ? b * (c >> sh & 255) / (paper >> sh & 255) : a + (b - a) * t) << sh             ; edge: the tile's own shadow row
    }
    return out
}

; the temperature (user's screenshots, 2026-12-08): #239CF8 to #FF2A1C over 30 px, on it the tick, 1 px dark, 2 copper, 1 dark.
; It also stops between pixels, so a column is a mix of the three: how much copper is solved from its colour (least squares).
BLTempTick(pix, w, h) {
    static cop := [0xE5, 0xB7, 0x79], drk := [0x48, 0x39, 0x25], lo := [0x23, 0x9C, 0xF8], hi := [0xFF, 0x2A, 0x1C]
    at := [], sum := 0, off := 0, behind := 0
    loop w {
        x := A_Index - 1, c := NumGet(pix, (h // 2 * w + x) * 4, "uint"), aa := ab := bb := av := bv := 0, d := []
        for i, sh in [16, 8, 0] {
            g := lo[i] + (hi[i] - lo[i]) * x / (w - 1), a := cop[i] - g, b := drk[i] - g, v := (c >> sh & 255) - g
            aa += a * a, ab += a * b, bb += b * b, av += a * v, bv += b * v, d.Push([a, b, v])
        }
        det := aa * bb - ab * ab, p := (av * bb - bv * ab) / det, q := (bv * aa - av * ab) / det
        for e in d
            off += Abs(e[3] - p * e[1] - q * e[2])
        if p < -0.2 || p > 1.2 || q < -0.2 || q > 1.2
            return ""                                ; a colour that's none of them: something is over it
        p := p < 0.08 ? 0 : Min(1, p), q := q < 0.08 ? 0 : q, at.Push({tick: p, back: Max(0, 1 - p - q)}), sum += p, behind += 1 - p - q
    }
    return off / w / 3 < 8 && sum < 2.8 && behind > w - 8 ? at : ""      ; (at either end the tick can be partly outside)
}
FBCold(at, was) {
    sum := 0, mid := 0
    for i, a in at
        sum += a.tick, mid += a.tick * (i - 0.5)
    return sum < 0.3 ? was : mid / sum <= (was ? 5 : 4)      ; (the tick not seen, e.g. past the end: as it was)
}
BLTempPaint(pix, w, h, at, tick, back) {
    static cop := [0xE5, 0xB7, 0x79], lo := [0x23, 0x9C, 0xF8], hi := [0xFF, 0x2A, 0x1C]
    out := Buffer(w * h * 4, 0)
    loop h {
        y := A_Index - 1
        loop w {
            x := A_Index - 1, a := at[A_Index]
            t := tick != "" && a.tick ? tick.Call(x, y) : 0, b := back != "" && a.back ? back.Call(x, y) : 0
            if !t && !b
                continue
            c := NumGet(pix, (y * w + x) * 4, "uint"), m := NumGet(pix, (h // 2 * w + x) * 4, "uint")
            s := Min(1, Max(c >> 16 & 255, c >> 8 & 255, c & 255) / Max(1, m >> 16 & 255, m >> 8 & 255, m & 255))      ; its darker top and bottom row
            kt := a.tick * (t >> 24) / 255 * s, kb := a.back * (b >> 24) / 255 * s, n := 0xFF000000
            for i, sh in [16, 8, 0]
                n |= Max(0, Min(255, Round((c >> sh & 255) + kt * ((t >> sh & 255) - cop[i])
                    + kb * ((b >> sh & 255) - lo[i] - (hi[i] - lo[i]) * x / (w - 1))))) << sh
            NumPut("uint", n, out, (y * w + x) * 4)
        }
    }
    return out
}

; the health numbers the game writes on the bar while the mouse is over it ("124/124 (100%)", user's screenshots, 2026-12-15): white
; letters with a black shadow, in the middle. BLTextArea: where, in the bar's 400 x 24.
BLTextArea() => {x: 120, y: 5, w: 160, h: 17}
; pix = the bar's picture (w x h); level = its filled columns; cover = columns under other layers ("c"). Each pixel of the
; text -> [x, y, t, k]: t = how much of it is letter (0-1), k = how much of the bar shows (less in the shadow). "" = no text.
BLTextRead(pix, w, h, level, cover := "") {
    static shade := BLSpots()["health"].shade
    a := BLTextArea(), bright := 0
    for y in [8, 11, 14]
        loop a.w {
            x := a.x + A_Index - 1, c := NumGet(pix, (y * w + x) * 4, "uint")
            bright += Min(c >> 16 & 255, c >> 8 & 255, c & 255) >= 0x90 && SubStr(cover, x + 1, 1) != "c"
        }
    if bright < 8 || bright > a.w * 3 * 0.6          ; no letters, or something big and bright is over the bar
        return ""
    ref := 0                                         ; a filled column away from the text: each row's own red
    loop Min(60, level) {
        x := 19 + A_Index
        if x < level && SubStr(cover, x + 1, 1) != "c" && BLIsFill("health", NumGet(pix, (h // 2 * w + x) * 4, "uint")) {
            ref := x
            break
        }
    }
    out := []
    loop a.h {
        y := a.y + A_Index - 1, s := shade[y + 1], c := ref ? NumGet(pix, (y * w + ref) * 4, "uint") : 0
        if !BLIsFill("health", c)
            c := Round(0xC8 * s) << 16 | Round(0x3A * s) << 8 | Round(0x2E * s)
        fr := c >> 16 & 255, fg := ((c >> 8 & 255) + (c & 255)) / 2
        loop a.w {
            x := a.x + A_Index - 1
            if SubStr(cover, x + 1, 1) = "c"
                continue
            c := NumGet(pix, (y * w + x) * 4, "uint"), r := c >> 16 & 255, g := ((c >> 8 & 255) + (c & 255)) / 2
            if x < level                             ; on the red: white adds the same to red and green, red only what shows of it
                k := (r - g) / (fr - fg), t := (g - fg * k) / 255
            else {                                   ; on the empty part (nearly grey): brighter = letter, darker = shadow
                l := (r + 2 * g) / 3, e := 0x57 / 3 + (0x44 + 0x4D) / 3
                t := l > e ? (l - e) / (255 - e) : 0, k := l > e ? 1 - t : l / e
            }
            t := Max(0, Min(1, t)), k := Max(0, Min(1 - t, k))
            if t > 0.07 || k < 0.9
                out.Push([x, y, t, k])
        }
    }
    return out
}
; a text pixel over colour c, its letters in ink
BLTextMix(c, t, k, ink) {
    out := 0xFF000000
    for sh in [16, 8, 0]
        out |= Min(255, Round((c >> sh & 255) * k + (ink >> sh & 255) * t)) << sh
    return out
}

BLRangeDiv(a, b) => Min(a, b) * 1000 + Max(a, b)
BLRange(div) => {a: Min(100, div // 1000), b: Min(100, Mod(div, 1000))}
BLRangeText(text) {
    if !RegExMatch(text, "^\s*(\d{1,3})\s*%?\s*(?:-|–|to|,|\s)\s*(\d{1,3})\s*%?\s*$", &m) || m[1] > 100 || m[2] > 100 || m[1] = m[2]
        return ""
    return BLRangeDiv(Integer(m[1]), Integer(m[2]))
}
