; ============================================================================
;  BarLogic - the health bar overlay's layers. Pure logic, tested by tests\test_baroverlay.ahk.
;  Kinds since 2026-12-08: "hotbar" (its colours are all in grad: HotbarLogic.ahk), "bar" / "count" (live recolours, file = health, hunger, tox, lives, days) and "range"
;  (BarLiveLogic.ahk), "name" (BarName.ahk); a "ticks" layer has a colour / gradient too.
;  A layer = {kind: "image" | "ticks", file, div, dx, yb, w, h}: dx = left edge from the client's centre,
;  yb = top edge up from the client's bottom, w x h in px. The HUD keeps its size at every window size (the
;  user's screenshots, 2026-11-30), so one placement fits them all.
;    BOParse(body) / BOIniText(layers)     [BarOverlay] L1=kind|file|div|dx|yb|w|h ...
;    BOPlace(layer, cx, cy, cw, ch)        its rect on screen for a client rect
;    BONewTicks()                          a ticks layer over the health bar
;    BOTicks(w, h, div)                    tick stubs [{x, y, w, h}] in a w x h box: from the top and bottom
;                                          edges at each division, the middle left clear
;    BONextDiv(div)                        5 -> 10 -> 2 -> 4 -> 5
;    BOMove(layers, from, to)              reorder (clamped); the last layer is drawn on top
;    BOTickPics(w, h, div, iw, ih)         where a bar ticks picture goes: centred on each division, top and
;                                          bottom, as tall as a stub (its width keeps the picture's shape)
;    BOGifFrame(delays, t)                 which frame of an animated GIF shows t ms in (it loops)
;    BOTickPicRect(w, h, div, i, tick, iw, ih)   tick i's own picture: one, centred on its division
;  A bar ticks layer has ticks: [{file, w, h}, ...] (one per tick; file "" = the default drawn tick; w / h 0 = as
;  tall as the bar, as wide as keeps the picture's shape). Saved after the layer: "file*w*h;file*w*h;...".
; ============================================================================

global BOMax := 0                                    ; no limit on layers (user, 2026-11-30)

BOParse(body) {
    layers := []
    for line in StrSplit(body, "`n", "`r") {
        ; ... |ticks|name|opacity %|hidden|colour|keep on screen|gradient (all optional; 2026-12-06: a gradient, core/GradientLogic.ahk; 2026-12-04: KEEP ON SCREEN; user, 2026-11-30: rename and opacity; 2026-12-01: an
        ; eye per layer and a colour to recolour a picture to, e.g. the DEF. FRAME)
        if !RegExMatch(line, "^L\d+=(image|ticks|bar|count|range|name|hotbar)\|([^|]*)\|(\d+)\|(-?\d+)\|(-?\d+)\|(\d+)\|(\d+)(?:\|([^|]*))?(?:\|([^|]*))?(?:\|([^|]*))?(?:\|([^|]*))?(?:\|([^|]*))?(?:\|([^|]*))?(?:\|([^|]*))?$", &m)
            continue
        ticks := []
        if m[8] != ""
            for t in StrSplit(m[8], ";") {
                p := StrSplit(t, "*")
                ticks.Push(t = "" ? {file: "", w: 0, h: 0, alpha: 100}
                    : {file: p[1], w: p.Length > 1 ? Integer(p[2]) : 0, h: p.Length > 2 ? Integer(p[3]) : 0
                    , alpha: p.Length > 3 ? BOAlphaPct(p[4]) : 100})
            }
        layers.Push({kind: m[1], file: m[2], div: Integer(m[3]), dx: Integer(m[4]), yb: Integer(m[5])
            , w: Integer(m[6]), h: Integer(m[7]), ticks: ticks, name: m[9], alpha: m[10] = "" ? 100 : BOAlphaPct(m[10])
            , hidden: m[11] = "1", tint: IsNumber(m[12]) ? Integer(m[12]) : 0, keep: m[13] = "1", grad: m[14]})
    }
    return layers
}

BOIniText(layers) {
    s := ""
    for i, l in layers {
        s .= (i > 1 ? "`n" : "") "L" i "=" l.kind "|" l.file "|" l.div "|" Round(l.dx) "|" Round(l.yb) "|" Round(l.w) "|" Round(l.h)
        t := ""
        if l.HasProp("ticks") && l.ticks.Length
            for k, tk in l.ticks {
                a := tk.HasProp("alpha") ? tk.alpha : 100
                t .= (k > 1 ? ";" : "") (tk.file = "" && !tk.w && !tk.h && a >= 100 ? ""
                    : tk.file "*" Round(tk.w) "*" Round(tk.h) (a < 100 ? "*" Round(a) : ""))
            }
        nm := l.HasProp("name") ? StrReplace(StrReplace(l.name, "|"), ";") : ""
        al := l.HasProp("alpha") ? l.alpha : 100
        hd := l.HasProp("hidden") && l.hidden, tn := l.HasProp("tint") ? l.tint : 0
        kp := l.HasProp("keep") && l.keep, gr := l.HasProp("grad") ? l.grad : ""
        if hd || tn || kp || gr != ""
            s .= "|" t "|" nm "|" Round(al) "|" (hd ? 1 : 0) "|" tn (gr != "" ? "|" (kp ? 1 : 0) "|" gr : kp ? "|1" : "")
        else if nm != "" || al < 100
            s .= "|" t "|" nm (al < 100 ? "|" Round(al) : "")
        else if t != ""
            s .= "|" t
    }
    return s
}

; an opacity % typed in a box: 0..100, anything else = 100
BOAlphaPct(v) {
    v := Trim(v)
    return IsNumber(v) ? Max(0, Min(100, Round(Number(v)))) : 100
}

; a layer with the DEF. FRAME picture from before 2026-12-06 (416 x 53, its top corners cut off: user): the whole one
; (file, 416 x 56, 3 rows more on top) in exactly the same place. Also one from an imported preset (a copy, "1_def-frame.png").
BOWholeFrame(l, file) {
    if l.kind = "image" && RegExMatch(l.file, "i)\\\d+_health-frame\.png$")       ; the same picture, out of an imported preset:
        l.file := file                                                              ; it's RLTools' own again (2026-12-08)
    if l.kind != "image" || !RegExMatch(l.file, "i)(^|\\|\\\d+_)def-frame\.png$")
        return
    up := Round(l.h * 3 / 53)
    l.file := file, l.yb += up, l.h += up
}

BOPlace(l, cx, cy, cw, ch, down := 0) => {x: cx + cw // 2 + l.dx, y: cy + ch - l.yb + (down && BOSnaps(l) ? down : 0), w: l.w, h: l.h}
; is it still exactly where RLTools puts it on the game's HUD? Then it goes along when the game draws the HUD 1 px lower
; (user, 2026-12-08: the game's own dark line showed under DEF. FRAME's top). One you moved stays where you put it.
BOSnaps(l) {
    at := l.dx "," l.yb "," l.w "," l.h
    return l.kind = "image" && at = "-208,139,416,56" || l.kind = "ticks" && at = "-203,130,406,24" || l.kind = "range" && at = "-200,130,400,24"
        || l.kind = "name" && l.dx = -199 && l.yb = 153 && l.h = 23
}

; between the health frame's lines (132 and 104 px above the bottom, 410 wide, centred)
BONewTicks() => {kind: "ticks", file: "", div: 5, dx: -203, yb: 130, w: 406, h: 24, ticks: []}

BOTicks(w, h, div) {
    out := []
    if w < 8 || h < 4 || div < 2
        return out
    stub := Max(2, Round(h / 3))
    loop div - 1 {
        x := Round(w * A_Index / div) - 1
        out.Push({x: x, y: 0, w: 2, h: stub}, {x: x, y: h - stub, w: 2, h: stub})
    }
    return out
}

BONextDiv(div) => div = 5 ? 10 : div = 10 ? 2 : div = 2 ? 4 : 5

BOMove(layers, from, to) {
    to := Max(1, Min(layers.Length, to))
    if from < 1 || from > layers.Length || from = to
        return
    l := layers.RemoveAt(from)
    layers.InsertAt(to, l)
}

BOTickPics(w, h, div, iw, ih) {
    out := []
    if w < 8 || h < 4 || div < 2 || iw < 1 || ih < 1
        return out
    stub := Max(2, Round(h / 3)), pw := Max(1, Round(iw * stub / ih))
    loop div - 1 {
        x := Round(w * A_Index / div) - Ceil(pw / 2)
        out.Push({x: x, y: 0, w: pw, h: stub}, {x: x, y: h - stub, w: pw, h: stub})
    }
    return out
}

BOGifFrame(delays, t) {
    total := 0
    for d in delays
        total += d > 0 ? d : 100
    if total <= 0
        return 1
    t := Mod(t, total)
    for i, d in delays {
        t -= d > 0 ? d : 100
        if t < 0
            return i
    }
    return delays.Length
}

BOTickPicRect(w, h, div, i, t, iw, ih) {
    ph := t.h > 0 ? t.h : h
    pw := t.w > 0 ? t.w : Max(1, Round(iw * ph / Max(1, ih)))
    return {x: Round(w * i / div) - pw // 2, y: (h - ph) // 2, w: pw, h: ph}
}
