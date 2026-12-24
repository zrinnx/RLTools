
global TLEye := 1400
global TLAmts := [0.016, 0.032, 0.05, 0.075]

TLNew() => {a: 0.0, b: 0.0, mx: 0.0, my: 0.0, gx: 0.0, gy: 0.0, gl: 0.0, seen: false}

TLStep(t, mx, my, inside, dt, w, h, amt, box := "") {
    if IsObject(box) {
        t.mx -= box.x, t.my -= box.y, t.gx -= box.x, t.gy -= box.y
        new := TLStep(t, mx - box.x, my - box.y, inside, dt, box.w, box.h, amt)
        t.mx += box.x, t.my += box.y, t.gx += box.x, t.gy += box.y
        return new
    }
    was := t.a "," t.b "," t.mx "," t.my "," t.gx "," t.gy "," t.gl, ta := 0.0, tb := 0.0
    if inside {
        t.mx := Max(0, Min(w, mx)) + 0.0, t.my := Max(0, Min(h, my)) + 0.0
        s := amt * Min(1, 520 / Max(w, h))
        ta := TLCurve(2 * t.mx / w - 1) * s, tb := TLCurve(2 * t.my / h - 1) * s
        if !t.seen
            t.gx := t.mx, t.gy := t.my
    }
    t.seen := inside, k := 1 - Exp(-Min(dt, 0.1) / 0.11), kg := 1 - Exp(-Min(dt, 0.1) / 0.05)
    t.a += (ta - t.a) * k, t.b += (tb - t.b) * k
    t.gx += (t.mx - t.gx) * kg, t.gy += (t.my - t.gy) * kg, t.gl += ((inside ? 1 : 0) - t.gl) * k
    if Abs(t.a - ta) < 0.00002 && Abs(t.b - tb) < 0.00002
        t.a := ta, t.b := tb
    if Abs(t.gx - t.mx) < 0.1 && Abs(t.gy - t.my) < 0.1
        t.gx := t.mx, t.gy := t.my
    if Abs(t.gl - (inside ? 1 : 0)) < 0.004
        t.gl := inside ? 1.0 : 0.0
    return was != t.a "," t.b "," t.mx "," t.my "," t.gx "," t.gy "," t.gl
}
TLCurve(v) => Sin(Max(-1, Min(1, v)) * 1.5707963)

TLCoef(t, w, h, ex := "", ey := "") {
    ex := ex = "" ? w / 2 : ex, ey := ey = "" ? h / 2 : ey
    a := -t.a / TLEye, b := -t.b / TLEye, c := a * t.mx + b * t.my
    return [1 - ex * a, -ex * b, ex * c, -ey * a, 1 - ey * b, ey * c, -a, -b, 1 + c]
}
TLPins(side, w, a) {
    if side = "L" || side = "R"
        return (side = "L" ? 1 : 4) | (w[2] <= a[2] ? 2 : w[2] + w[4] >= a[4] ? 8 : 0)
    return (side = "T" ? 2 : 8) | (w[1] <= a[1] ? 1 : w[1] + w[3] >= a[3] ? 4 : 0)
}
TLPack(a, b, c, d) => (a & 0xFFFF) | (b & 0xFFFF) << 16 | (c & 0xFFFF) << 32 | (d & 0xFFFF) << 48
TLOpen(n) => [n << 48 >> 48, n << 32 >> 48, n << 16 >> 48, n >> 48]
TLMap(c, x, y) {
    d := x * c[7] + y * c[8] + c[9]
    return {x: (x * c[1] + y * c[2] + c[3]) / d, y: (x * c[4] + y * c[5] + c[6]) / d}
}
