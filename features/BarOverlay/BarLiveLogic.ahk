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
;    BLShift(gr, x, y)                how far down the counters sit (-1, 0, 1), "" = not seen
;    BLTint(c, num, tile, edge)       a counter pixel recoloured: num = the number's colour, tile = the tile's (0 = as it is)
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
        "hotbar", {name: "Hotbar", dx: -431, yb: 81, w: 864, h: 78})      ; (HotbarLogic.ahk)
    return m
}

BLGet(key) {
    static all := Map()
    return all.Has(key) ? all[key] : all[key] := {level: "", cover: "", row: BLSpots()[key].h // 2, sig: "", pix: ""}
}
BLStateText(o) {
    t := o.on "|" o.cx "|" o.cy "|" o.cw "|" o.ch "|" o.dim "|" o.speed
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
    return {on: Integer(p[1]), cx: Integer(p[2]), cy: Integer(p[3]), cw: Integer(p[4]), ch: Integer(p[5]), dim: Integer(p[6]), speed: Integer(p[7]), live: live}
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

BLRangeDiv(a, b) => Min(a, b) * 1000 + Max(a, b)
BLRange(div) => {a: Min(100, div // 1000), b: Min(100, Mod(div, 1000))}
BLRangeText(text) {
    if !RegExMatch(text, "^\s*(\d{1,3})\s*%?\s*(?:-|–|to|,|\s)\s*(\d{1,3})\s*%?\s*$", &m) || m[1] > 100 || m[2] > 100 || m[1] = m[2]
        return ""
    return BLRangeDiv(Integer(m[1]), Integer(m[2]))
}
