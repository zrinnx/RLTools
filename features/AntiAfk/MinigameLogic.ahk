#Include %A_LineFile%\..\..\SpellWatch\LearnLogic.ahk
global GMNames := ["Golem", "Zombie Scroom", "Arocknid", "Howler", "Evil Eye"]

GMWhite(gr) {
    b := Buffer(gr.w * gr.h * 4), n := gr.w * gr.h
    loop n {
        c := NumGet(gr.buf, (A_Index - 1) * 4, "uint"), r := c >> 16 & 255, g := c >> 8 & 255, bl := c & 255
        NumPut("uint", r >= 190 && g >= 190 && bl >= 190 && Max(r, g, bl) - Min(r, g, bl) <= 45 ? 0xFF000000 : 0xFFFFFFFF, b, (A_Index - 1) * 4)
    }
    return {w: gr.w, h: gr.h, buf: b}
}
GMLike(a, b) {
    a := RegExReplace(StrLower(a), "[^a-z]"), b := RegExReplace(StrLower(b), "[^a-z]")
    return a = "" || b = "" ? 0 : 1 - LNDist(a, b) / Max(StrLen(a), StrLen(b))
}
GMRows(t) {
    rows := []
    for wd in t.words {
        put := false
        for r in rows
            if Abs(r.cy - (wd.y + wd.h / 2)) <= Max(6, wd.h * 0.6) {
                r.text .= wd.text, r.x0 := Min(r.x0, wd.x), r.x1 := Max(r.x1, wd.x + wd.w), r.y0 := Min(r.y0, wd.y), r.y1 := Max(r.y1, wd.y + wd.h), put := true
                break
            }
        if !put
            rows.Push({text: wd.text, cy: wd.y + wd.h / 2, x0: wd.x, x1: wd.x + wd.w, y0: wd.y, y1: wd.y + wd.h})
    }
    pairs := []
    for r in rows
        for n in GMNames
            if (s := GMLike(r.text, n)) >= 0.5
                pairs.Push({s: s, r: r, n: n})
    found := Map(), used := Map()
    loop pairs.Length {
        bi := 0, bs := -1
        for i, p in pairs
            if p.s > bs && !found.Has(p.n) && !used.Has(ObjPtr(p.r))
                bs := p.s, bi := i
        if !bi
            break
        p := pairs[bi], found[p.n] := {x: p.r.x0, y: p.r.y0, w: p.r.x1 - p.r.x0, h: p.r.y1 - p.r.y0}, used[ObjPtr(p.r)] := 1
    }
    return found
}
GMColumn(found, wg, ox, oy) {
    if found.Count < 3
        return ""
    ys := [], sx := 0
    for n, r in found
        ys.Push(r.y + r.h / 2), sx += r.x + r.w / 2
    loop ys.Length
        loop ys.Length - A_Index
            if ys[A_Index] > ys[A_Index + 1]
                t := ys[A_Index], ys[A_Index] := ys[A_Index + 1], ys[A_Index + 1] := t
    lh := 1e9
    loop ys.Length - 1
        if (d := ys[A_Index + 1] - ys[A_Index]) > 8 && d < lh
            lh := d
    if lh = 1e9
        return ""
    cx := sx / found.Count, top := ys[1], last := ys[ys.Length]
    if Round((last - top) / lh) < 4 {
        White(y) {
            n := 0, yy := Round(y - lh / 4)
            loop Round(lh / 2) {
                py := yy + A_Index - 1 - oy
                if py < 0 || py >= wg.h
                    continue
                loop Round(lh * 3) {
                    px := Round(cx - lh * 1.5) + A_Index - 1 - ox
                    if px >= 0 && px < wg.w && NumGet(wg.buf, (py * wg.w + px) * 4, "uint") = 0xFF000000
                        n++
                }
            }
            return n
        }
        if Round((last - top) / lh) = 3 && White(top - lh) > White(last + lh)
            top -= lh
    }
    slot := Map(), free := []
    loop 5 {
        y := top + (A_Index - 1) * lh, taken := false
        for n, r in found
            if Abs(r.y + r.h / 2 - y) < lh / 2
                taken := true
        if !taken
            free.Push(y)
    }
    for n in GMNames
        if found.Has(n)
            slot[n] := found[n]
        else if free.Length = 1 && found.Count = 4
            slot[n] := {x: Round(cx - lh * 1.5), y: Round(free[1] - lh / 4), w: Round(lh * 3), h: Round(lh / 2)}
    return {cx: cx, top: top, lh: lh, slot: slot}
}
GMMask(bf, af, ox, oy, col) {
    L := col.lh, st := Max(1, Round(L / 12))
    x0 := Max(ox, Round(col.cx - 5 * L)), x1 := Min(ox + af.w - 1, Round(col.cx + 5 * L))
    y0 := Max(oy, Round(col.top - 9 * L)), y1 := Min(oy + af.h - 1, Round(col.top - 0.6 * L))
    if x1 <= x0 || y1 <= y0
        return ""
    w := (x1 - x0) // st + 1, h := (y1 - y0) // st + 1, n := w * h, AP := [], BP := [], m := []
    AP.Length := n, BP.Length := n, m.Length := n
    loop h {
        y := A_Index - 1, ry := (y0 + y * st - oy) * af.w
        loop w {
            i := y * w + A_Index, o := (ry + x0 + (A_Index - 1) * st - ox) * 4
            a := NumGet(af.buf, o, "uint"), b := NumGet(bf.buf, o, "uint"), AP[i] := a, BP[i] := b
            m[i] := Abs((a >> 16 & 255) - (b >> 16 & 255)) + Abs((a >> 8 & 255) - (b >> 8 & 255)) + Abs((a & 255) - (b & 255)) > 70
        }
    }
    idx0 := []
    loop n
        if m[A_Index]
            idx0.Push(A_Index)
    if idx0.Length > 50 {
        sc := [], of := []
        loop 3 {
            sh := 24 - 8 * A_Index, idx := idx0, s := 1, o := 0
            loop 3 {
                sx := 0, sy := 0, sxx := 0, sxy := 0, k := idx.Length
                for i in idx
                    b := BP[i] >> sh & 255, a := AP[i] >> sh & 255, sx += b, sy += a, sxx += b * b, sxy += b * a
                den := k * sxx - sx * sx, s := Abs(den) < 1e-6 ? 1 : (k * sxy - sx * sy) / den, o := (sy - s * sx) / k
                hist := [], hist.Length := 256
                loop 256
                    hist[A_Index] := 0
                res := []
                for i in idx
                    r := Min(255, Round(Abs((AP[i] >> sh & 255) - (s * (BP[i] >> sh & 255) + o)))), res.Push(r), hist[r + 1] += 1
                want := Max(50, Round(k * 0.6)), cut := 255, got := 0
                loop 256
                    if (got += hist[A_Index]) >= want {
                        cut := A_Index - 1
                        break
                    }
                keep := []
                for j, i in idx
                    if res[j] <= cut
                        keep.Push(i)
                idx := keep
            }
            sc.Push(s), of.Push(o)
        }
        for i in idx0 {
            r := 0
            loop 3
                sh := 24 - 8 * A_Index, r += Abs((AP[i] >> sh & 255) - (sc[A_Index] * (BP[i] >> sh & 255) + of[A_Index]))
            if r <= 60
                m[i] := false
        }
    }
    for i in idx0
        if m[i] && (b := AP[i] & 255) - (AP[i] >> 16 & 255) > 40 && b > (AP[i] >> 8 & 255)
            m[i] := false
    R := Max(1, Round(2 / st))
    m := GMGrow(GMGrow(GMGrow(GMGrow(m, w, h, R, 1, 0, false), w, h, R, 0, 1, false), w, h, R, 1, 0, true), w, h, R, 0, 1, true)
    lab := [], lab.Length := n, best := []
    loop n
        lab[A_Index] := 0
    loop n {
        if !m[A_Index] || lab[A_Index]
            continue
        piece := [A_Index], lab[A_Index] := 1, j := 1
        while j <= piece.Length {
            p := piece[j++], px := Mod(p - 1, w), py := (p - 1) // w
            loop 3 {
                qy := py + A_Index - 2
                if qy < 0 || qy >= h
                    continue
                loop 3 {
                    qx := px + A_Index - 2
                    if qx < 0 || qx >= w
                        continue
                    q := qy * w + qx + 1
                    if m[q] && !lab[q]
                        lab[q] := 1, piece.Push(q)
                }
            }
        }
        if piece.Length > best.Length
            best := piece
    }
    if best.Length < Max(3, 40 // (st * st))
        return ""
    out := [], out.Length := n
    loop n
        out[A_Index] := false
    for p in best
        out[p] := true
    return {m: out, w: w, h: h, x0: x0, y0: y0, st: st, AP: AP}
}
GMGrow(m, w, h, R, dx, dy, grow) {
    o := [], o.Length := w * h
    loop h {
        y := A_Index - 1
        loop w {
            x := A_Index - 1, v := !grow
            loop 2 * R + 1 {
                k := A_Index - 1 - R, qx := x + k * dx, qy := y + k * dy
                on := qx >= 0 && qy >= 0 && qx < w && qy < h && m[qy * w + qx + 1]
                if grow && on {
                    v := true
                    break
                }
                if !grow && !on {
                    v := false
                    break
                }
            }
            o[y * w + x + 1] := v
        }
    }
    return o
}
GMShape(mk, col) {
    if !IsObject(mk)
        return ""
    w := mk.w, h := mk.h, m := mk.m, AP := mk.AP, st := mk.st, L := col.lh
    g := [], g.Length := 80
    loop 80
        g[A_Index] := 0
    n := 0, bx0 := w, bx1 := -1, by0 := h, by1 := -1, lum := 0, l2 := 0, mx := 0, my := 0
    loop h {
        y := A_Index - 1
        loop w {
            x := A_Index - 1
            if !m[y * w + x + 1]
                continue
            n++, g[(y * 10 // h) * 8 + x * 8 // w + 1] += 1, bx0 := Min(bx0, x), bx1 := Max(bx1, x), by0 := Min(by0, y), by1 := Max(by1, y)
            c := AP[y * w + x + 1], v := ((c >> 16 & 255) + (c >> 8 & 255) + (c & 255)) / 3, lum += v, l2 += (v / 255) ** 2, mx += x, my += y
        }
    }
    if !n
        return ""
    cell := w * h / 80
    loop 80
        g[A_Index] := g[A_Index] / cell
    ww := bx1 - bx0 + 1, hh := by1 - by0 + 1, vp := [0, 0, 0], hp := [0, 0, 0], edge := 0
    loop hh {
        y := by0 + A_Index - 1
        loop ww {
            x := bx0 + A_Index - 1, i := y * w + x + 1
            if !m[i]
                continue
            vp[(y - by0) * 3 // hh + 1] += 1, hp[(x - bx0) * 3 // ww + 1] += 1
            if x = 0 || y = 0 || x = w - 1 || y = h - 1 || !m[i - 1] || !m[i + 1] || !m[i - w] || !m[i + w]
                edge++
        }
    }
    Runs(y) {
        r := 0, was := false
        loop ww
            on := m[y * w + bx0 + A_Index], r += on && !was, was := on
        return r
    }
    band := Max(1, hh // 8), legs := 0, tops := 0
    loop band
        legs += Runs(by1 - A_Index + 1), tops += Runs(by0 + A_Index - 1)
    lm := lum / n / 255, mx := mk.x0 + mx / n * st, my := mk.y0 + my / n * st
    d := [Sqrt(n) * st / L, ww * st / L, hh * st / L, Ln(ww / hh), n / (ww * hh), (mx - col.cx) / L, (my - col.top) / L, edge / Sqrt(n)
        , legs / band, tops / band, vp[1] / n, vp[2] / n, vp[3] / n, hp[1] / n, hp[2] / n, hp[3] / n, lm, Sqrt(Max(0, l2 / n - lm * lm))]
    return {g: g, lum: lm, fill: n / (ww * hh), d: d}
}
GMSpread(known) {
    mu := [], sd := []
    loop 18 {
        k := A_Index, s := 0
        for e in known
            s += e.f.d[k]
        mu.Push(s / Max(1, known.Length)), s := 0
        for e in known
            s += (e.f.d[k] - mu[k]) ** 2
        sd.Push(Sqrt(s / Max(1, known.Length)) + 1e-9)
    }
    return {mu: mu, sd: sd}
}
GMDist(a, b, sp) {
    s := 0
    loop 80
        s += (a.g[A_Index] - b.g[A_Index]) ** 2
    s += 8 * (a.lum - b.lum) ** 2 + (a.fill - b.fill) ** 2, t := 0
    loop 18
        t += ((a.d[A_Index] - b.d[A_Index]) / sp.sd[A_Index]) ** 2
    return s + 0.3 * t
}
GMGuess(f, known, sp := "") {
    if !IsObject(f) || !known.Length
        return ""
    sp := IsObject(sp) ? sp : GMSpread(known), near := []
    for e in known
        near.Push({n: e.n, d: GMDist(f, e.f, sp)})
    loop Min(3, near.Length) {
        i := A_Index
        loop near.Length - i
            if near[i + A_Index].d < near[i].d
                t := near[i], near[i] := near[i + A_Index], near[i + A_Index] := t
    }
    votes := Map()
    loop Min(3, near.Length)
        votes[near[A_Index].n] := votes.Get(near[A_Index].n, 0) + 1 / (near[A_Index].d + 1e-3)
    best := "", bv := -1, sum := 0
    for n, v in votes
        sum += v, (v > bv) ? (bv := v, best := n) : 0
    return {name: best, margin: bv / sum}
}
GMLine(name, f) {
    s := name "|" Format("{:.4f}", f.lum) "|" Format("{:.4f}", f.fill) "|"
    for v in f.g
        s .= (A_Index > 1 ? "," : "") Format("{:.3f}", v)
    s .= "|"
    for v in f.d
        s .= (A_Index > 1 ? "," : "") Format("{:.4f}", v)
    return s
}
GMParse(line) {
    p := StrSplit(Trim(line), "|")
    if p.Length != 5
        return ""
    g := [], d := []
    for v in StrSplit(p[4], ",")
        g.Push(Number(v))
    for v in StrSplit(p[5], ",")
        d.Push(Number(v))
    return g.Length = 80 && d.Length = 18 ? {n: p[1], f: {lum: Number(p[2]), fill: Number(p[3]), g: g, d: d}} : ""
}
