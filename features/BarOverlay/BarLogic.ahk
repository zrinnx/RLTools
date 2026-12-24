
global BOMax := 0

BOParse(body) {
    layers := []
    for line in StrSplit(body, "`n", "`r") {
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

BOAlphaPct(v) {
    v := Trim(v)
    return IsNumber(v) ? Max(0, Min(100, Round(Number(v)))) : 100
}

BOWholeFrame(l, file) {
    if l.kind = "image" && RegExMatch(l.file, "i)\\(\d+_)+health-frame\.png$")
        l.file := file
    if l.kind != "image" || !RegExMatch(l.file, "i)(^|\\(\d+_)*)def-frame\.png$")
        return
    up := Round(l.h * 3 / 53)
    l.file := file, l.yb += up, l.h += up
}

BOPlace(l, cx, cy, cw, ch, down := 0) => {x: cx + cw // 2 + l.dx, y: cy + ch - l.yb + (down && BOSnaps(l) ? down : 0), w: l.w, h: l.h}
BOSnaps(l) {
    at := l.dx "," l.yb "," l.w "," l.h
    return l.kind = "image" && at = "-208,139,416,56" || l.kind = "ticks" && at = "-203,130,406,24" || l.kind = "range" && at = "-200,130,400,24"
        || l.kind = "name" && l.dx = -199 && l.yb = 153 && l.h = 23
}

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
