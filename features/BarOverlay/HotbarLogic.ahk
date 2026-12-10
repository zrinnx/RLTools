; ============================================================================
;  HotbarLogic - the hotbar recolour (General Overlay, kind "hotbar"; user, 2026-12-08). Pure logic, tested by
;  tests\test_hotbar.ahk. Reads {w, h, buf} pixel copies (core/Screen.ahk), never the screen.
;  Each of the 12 slots is a cell of 72 x 78, the first one's top-left 431 px left of the window's centre, 81 px up. The hotbar is
;  centred: with an odd number of slots they sit half a slot (36 px) off that grid (user, 2026-12-09: 11 slots were recoloured
;  half and half). HBPhase tells which grid they're on.
;  The selected slot is cream and 2 px bigger on every side, so parts are told apart by their colour, not by fixed spots.
;  What isn't one of the game's own card colours (scenery, gems, the x20 tags, something over a slot) stays as it is.
;    HBParts()                    [key, its name in the list, what the first choice is called], ...
;    HBRead(text) / HBText(m)     the colours as text ("card:FF2A1F14/name:linear,0,..."), kept in the layer's grad
;    HBInk(value, w, h)           a colour or gradient ready for HBAt(ink, x, y)
;    HBShift(gr, x, y, prev)      how far down the hotbar sits (-1, 0, 1); prev when no slot shows it
;    HBPhase(gr, x, y, prev)      0 = the slots are on the 12-slot grid (an even number), 36 = half a slot off (odd); prev when none shows
;    HBCells(phase)               how many cells that grid has (12 or 11)
;    HBState(gr, x, y)            0 = an ordinary slot, 1 = the selected one, -1 = no card there
;    HBGem(gr, x, y)              "red", "blue", "yellow", "tan", "green", "purple", "white" or "" (a stack has no gem). Ordinary slots only
;    HBPick(inks, sel, gem)       which colours this slot uses: {card, name, border, key, tab}, each an ink or ""
;    HBPaint(gr, x, y, pick, sel, out, ow, ox)     one slot recoloured into out (ow wide, ARGB) at column ox
;    HBPartAt(x, y, gem)          the editor's three sample slots (ordinary, selected, with that gem): the part at a pixel
;    HBMask(phase)                the pixels that are always inside a slot, whatever size it is: what to watch for changes
; ============================================================================
global HBW := 72, HBH := 78, HBSlots := 12

HBParts() {
    static p := [["card", "CARD", "ORIGINAL"], ["name", "NAME", "ORIGINAL"], ["border", "BORDER", "ORIGINAL"]
        , ["key", "KEY TEXT (1 2 3...)", "ORIGINAL"], ["tab", "KEY TAB", "ORIGINAL"]
        , ["scard", "SELECTED: CARD", "ORIGINAL"], ["sname", "SELECTED: NAME", "SAME AS THE OTHERS"]
        , ["sborder", "SELECTED: BORDER", "SAME AS THE OTHERS"], ["skey", "SELECTED: KEY TEXT", "SAME AS THE OTHERS"]
        , ["stab", "SELECTED: KEY TAB", "SAME AS THE OTHERS"]
        , ["red", "RED GEM: CARD", "SAME AS THE OTHERS"], ["blue", "BLUE GEM: CARD", "SAME AS THE OTHERS"]
        , ["yellow", "YELLOW GEM: CARD", "SAME AS THE OTHERS"], ["tan", "TAN GEM: CARD", "SAME AS THE OTHERS"]
        , ["green", "GREEN GEM: CARD", "SAME AS THE OTHERS"], ["purple", "PURPLE GEM: CARD", "SAME AS THE OTHERS"]
        , ["white", "WHITE GEM: CARD", "SAME AS THE OTHERS"]]
    return p
}

HBRead(text) {
    m := Map()
    for t in StrSplit(text, "/") {
        if !(i := InStr(t, ":"))
            continue
        k := SubStr(t, 1, i - 1), v := SubStr(t, i + 1)
        for p in HBParts()
            if p[1] = k
                if RegExMatch(v, "i)^[0-9A-F]{8}$")
                    m[k] := Integer("0x" v)
                else if IsObject(GRParse(v))
                    m[k] := v
    }
    return m
}
HBText(m) {
    s := ""
    for p in HBParts()
        if m.Has(p[1])
            s .= (s = "" ? "" : "/") p[1] ":" (m[p[1]] is Integer ? Format("{:08X}", m[p[1]]) : m[p[1]])
    return s
}

HBInk(v, w, h) {
    if v is Integer
        return {c: v | 0xFF000000, g: ""}
    o := GRParse(v), lut := []
    loop 256
        lut.Push(GRAt(o, (A_Index - 1) / 255) | 0xFF000000)
    return {c: lut[1], g: GRGeo(o, w, h), lut: lut}
}
HBAt(ink, x, y) => IsObject(ink.g) ? ink.lut[Round(GRSpot(ink.g, x, y) * 255) + 1] : ink.c

HBNear(c, want, by) => Abs((c >> 16 & 255) - (want >> 16 & 255)) <= by && Abs((c >> 8 & 255) - (want >> 8 & 255)) <= by && Abs((c & 255) - (want & 255)) <= by

; the copper line along a slot's top, between its two dark ones
HBShift(gr, x, y, prev) {
    for d in [prev, 0, 1, -1]
        loop HBSlots {
            sx := x + (A_Index - 1) * HBW + 18
            if HBNear(RLTGrabPix(gr, sx, y + 11 + d), 0xE6AB71, 3) && HBNear(RLTGrabPix(gr, sx, y + 10 + d), 0x423529, 3)
                && HBNear(RLTGrabPix(gr, sx, y + 12 + d), 0x423529, 3)
                return d
        }
    return prev
}

; a slot's key tab (the 1 2 3 box): cream beside its number, columns 29 and 40, on most of rows 6-15 (2 px off is fine: the
; selected slot is bigger). Half a slot off, those columns are in the gap between two slots.
HBTab(gr, x, y) {
    hits := 0
    loop 10
        hits += HBNear(RLTGrabPix(gr, x + 29, y + 5 + A_Index), 0xFFDDA2, 10) && HBNear(RLTGrabPix(gr, x + 40, y + 5 + A_Index), 0xFFDDA2, 10)
    return hits >= 6
}
HBCells(phase) => phase ? HBSlots - 1 : HBSlots
HBPhase(gr, x, y, prev) {
    best := prev, most := 0
    for ph in [0, HBW // 2] {
        n := 0
        loop HBCells(ph)
            n += HBTab(gr, x + ph + (A_Index - 1) * HBW, y)
        if n > most
            best := ph, most := n
    }
    return best
}

HBState(gr, x, y) {
    plain := lit := 0
    for p in [[10, 21], [59, 21], [10, 60], [59, 60], [34, 20]] {
        c := RLTGrabPix(gr, x + p[1], y + p[2])
        plain += HBNear(c, 0xD7CBBF, 4), lit += HBNear(c, 0xFFF8EE, 4)
    }
    return plain >= 4 ? 0 : lit >= 4 ? 1 : -1
}

HBGem(gr, x, y) {
    static kinds := [["red", 0xBA0000], ["blue", 0x1A6AFF], ["yellow", 0xE8DD41], ["tan", 0xD3C67D], ["green", 0x379B3C], ["purple", 0x696193], ["white", 0xFEFEFA]]
    if !HBNear(RLTGrabPix(gr, x + 35, y + 65), 0, 12)            ; the gem's top tip
        return ""
    votes := Map()
    for r in [70, 71, 72]
        for c in [35, 36, 37] {
            px := RLTGrabPix(gr, x + c, y + r)
            for k in kinds
                if HBNear(px, k[2], 26) {
                    votes[k[1]] := (votes.Has(k[1]) ? votes[k[1]] : 0) + 1
                    break
                }
        }
    for k, n in votes
        if n >= 5
            return k
    return ""
}

HBPick(inks, sel, gem) {
    Get(keys*) {
        for k in keys
            if k != "" && inks.Has(k)
                return inks[k]
        return ""
    }
    return sel ? {card: Get("scard"), name: Get("sname", "name"), border: Get("sborder", "border"), key: Get("skey", "key"), tab: Get("stab", "tab")}
        : {card: Get(gem, "card"), name: Get("name"), border: Get("border"), key: Get("key"), tab: Get("tab")}
}

; how much of the letters' colour is in c, a mix of paper and ink: 0..1, -1 = it isn't such a mix
HBMix(c, paper, ink) {
    t := Max(0, Min(1, ((paper >> 8 & 255) - (c >> 8 & 255)) / ((paper >> 8 & 255) - (ink >> 8 & 255))))
    for sh in [16, 8, 0]
        if Abs((paper >> sh & 255) + ((ink >> sh & 255) - (paper >> sh & 255)) * t - (c >> sh & 255)) > 14
            return -1
    return t
}
HBBlend(a, b, t) => 0xFF000000 | Round((a >> 16 & 255) * (1 - t) + (b >> 16 & 255) * t) << 16 | Round((a >> 8 & 255) * (1 - t) + (b >> 8 & 255) * t) << 8
    | Round((a & 255) * (1 - t) + (b & 255) * t)

HBPaint(gr, x, y, pick, sel, out, ow, ox) {
    paper := sel ? 0xFFF8EE : 0xD7CBBF, ink := sel ? 0x2F2B1E : 0x514B3E, shade := sel ? 0xD2CCC4 : 0xB1A79D
    ; each colour is worked out once: [back, front, how much front, brightness], "" = left as it is
    words := Map(), keys := Map(), ring := Map()
    Words1(c) => (pick.card = "" && pick.name = "") || (t := HBMix(c, paper, ink)) < 0 || t = 0 && pick.card = "" ? ""
        : Ready(pick.card, paper, pick.name, ink, t)
    Keys1(c) => (pick.tab = "" && pick.key = "") || (t := HBMix(c, 0xFFDDA2, 0x2F2C26)) < 0 || t = 0 && pick.tab = "" ? ""
        : Ready(pick.tab, 0xFFDDA2, pick.key, 0x2F2C26, t)
    Ring1(c, inside) {
        if pick.border != "" && HBNear(c, 0xE6AB71, 3)
            return Ready(pick.border, 0, "", 0, 0)
        if pick.border != "" && HBNear(c, 0xC99764, 3)
            return Ready(pick.border, 0, 0, 0, 0.13)
        if pick.card != "" && inside && HBNear(c, paper, 3)
            return Ready(pick.card, 0, "", 0, 0)
        if pick.card != "" && inside && HBNear(c, shade, 3)
            return Ready(pick.card, 0, 0, 0, 0.18)
        return ""
    }
    Ready(a, a0, b, b0, t) {                         ; a number when it's the same everywhere, else [a, b, t]
        a := IsObject(a) ? a : {c: a0, g: ""}, b := IsObject(b) ? b : {c: b0, g: ""}
        return IsObject(a.g) || t > 0 && IsObject(b.g) ? [a, b, t] : HBBlend(a.c, b.c, t)
    }
    loop HBH {
        r := A_Index - 1, sy := y + r, mid := r >= 19 && r <= 62, inRow := r >= 10 && r <= 71
        own := r >= 5 && r <= 75                     ; a slot's own border: rows 9-72, the selected one 7-74. Above it, with the
                                                     ; inventory open, is the inventory's frame: the same copper, not ours (2026-12-09)
        tabRow := r <= 17 && HBNear(RLTGrabPix(gr, x + 26, sy), 0x454551, 3) && HBNear(RLTGrabPix(gr, x + 43, sy), 0x454551, 3)
        from := gr.buf.Ptr + (sy * gr.w + x) * 4, to := out.Ptr + (r * ow + ox) * 4
        loop HBW {
            c := A_Index - 1, p := NumGet(from + c * 4, "uint") & 0xFFFFFF
            if mid && c >= 8 && c <= 61
                v := words.Has(p) ? words[p] : words[p] := Words1(p)
            else if tabRow && c >= 27 && c <= 42
                v := keys.Has(p) ? keys[p] : keys[p] := Keys1(p)
            else if !own || c < 1 || c > 70
                v := ""
            else {
                inside := inRow && c >= 4 && c <= 65, k := inside ? p : -1 - p
                v := ring.Has(k) ? ring[k] : ring[k] := Ring1(p, inside)
            }
            if IsObject(v)
                v := HBBlend(HBAt(v[1], ox + c, r), HBAt(v[2], ox + c, r), v[3])
            NumPut("uint", v = "" ? 0 : v, to + c * 4)
        }
    }
}

HBPartAt(x, y, gem) {
    i := Min(2, x // HBW), c := Mod(x, HBW), pre := i = 1 ? "s" : ""
    if c >= 26 && c <= 43 && y >= 4 && y <= 17
        return pre (c >= 31 && c <= 38 && y >= 6 && y <= 15 ? "key" : "tab")      ; its middle is the letter
    if c < 8 || c > 61 || y < 13 || y > 67
        return pre "border"
    if c >= 10 && c <= 59 && y >= 31 && y <= 51
        return pre "name"
    return i = 2 ? gem : pre "card"
}

HBMask(phase := 0) {
    static bufs := Map()
    if bufs.Has(phase)
        return bufs[phase]
    w := HBW * HBSlots, buf := bufs[phase] := Buffer(w * HBH * 4, 0)
    for z in [[8, 19, 61, 62], [4, 31, 7, 31], [28, 7, 41, 14], [32, 66, 38, 71], [20, 66, 50, 68]]      ; name, left edge, key, gem, tag
        loop z[4] - z[2] + 1 {
            r := z[2] + A_Index - 1
            loop HBCells(phase)
                DllCall("RtlFillMemory", "ptr", buf.Ptr + (r * w + phase + (A_Index - 1) * HBW + z[1]) * 4, "uptr", (z[3] - z[1] + 1) * 4, "uchar", 255)
        }
    return buf
}
