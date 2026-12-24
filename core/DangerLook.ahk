DGAt(ini) => (a := StrSplit(IniRead(ini, "DeathLog", "CombatAt", ""), ","), a.Length = 6 ? a : "")
DGCore(png) {
    b := 0
    if png = "" || !FileExist(png) || DllCall("gdiplus\GdipCreateBitmapFromFile", "wstr", png, "ptr*", &b) || !b
        return ""
    DllCall("gdiplus\GdipGetImageWidth", "ptr", b, "uint*", &w := 0), DllCall("gdiplus\GdipGetImageHeight", "ptr", b, "uint*", &h := 0)
    px := Map(), n := Map()
    loop h {
        y := A_Index - 1
        loop w {
            DllCall("gdiplus\GdipBitmapGetPixel", "ptr", b, "int", A_Index - 1, "int", y, "uint*", &c := 0), c &= 0xFFFFFF
            if c != 0xFF00FF
                px[(A_Index - 1) "," y] := c, n[c] := (n.Has(c) ? n[c] : 0) + 1
        }
    }
    DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    best := -1, most := 0
    for c, k in n
        if k > most
            best := c, most := k
    pts := []
    for p, c in px
        if c = best
            pts.Push(StrSplit(p, ","))
    step := Max(1, pts.Length // 300), keep := []
    loop pts.Length // step
        keep.Push([Integer(pts[A_Index * step][1]), Integer(pts[A_Index * step][2])])
    return keep.Length >= 8 ? {c: best, pts: keep, n: pts.Length, w: w, h: h} : ""
}
DGLook(core, bits, bw, bh, refH := 1080) {
    if !IsObject(core) || !bits || bw < 50 || bh < 50
        return false
    r := core.c >> 16, g := (core.c >> 8) & 0xFF, b := core.c & 0xFF
    k := Min(1, bh / refH), need := Max(12, core.n * 0.3 * k * k / 4), span := core.w * 0.4 * k
    x0 := Max(0, Min(bw // 4, bw // 2 - 260)), x1 := bw - x0, y1 := Min(bh, Max(bh * 18 // 100, 160))
    n := 0, rows := Map(), y := 0
    while (y += 2) < y1 {
        row := bits + y * bw * 4, x := x0, cnt := 0, lo := bw, hi := 0, flips := 0, was := false
        while (x += 2) < x1 {
            c := NumGet(row, x * 4, "uint")
            yes := Abs(((c >> 16) & 0xFF) - r) <= 28 && Abs(((c >> 8) & 0xFF) - g) <= 28 && Abs((c & 0xFF) - b) <= 34
            if yes
                cnt++, lo := Min(lo, x), hi := Max(hi, x)
            flips += yes != was, was := yes
        }
        if cnt
            rows[y] := [cnt, lo, hi, flips], n += cnt
    }
    if n < need || n > core.n * 1.6 / 4 + 40
        return false
    band := Max(6, Round(core.h * 1.4)), best := 0, by := 0
    for y0, _ in rows {
        s := 0
        for y, v in rows
            if y >= y0 && y < y0 + band
                s += v[1]
        if s > best
            best := s, by := y0
    }
    if best < n * 0.85
        return false
    lo := bw, hi := 0, flips := 0
    for y, v in rows
        if y >= by && y < by + band
            lo := Min(lo, v[2]), hi := Max(hi, v[3]), flips += v[4]
    mid := (lo + hi) / 2
    return hi - lo >= span && hi - lo <= core.w * 1.6 && Abs(mid - bw / 2) <= bw * 0.12 && flips >= best * 0.25
}
DGPng(root) {
    p := IniRead(root "\settings.ini", "DeathLog", "CombatPng", "")
    return p != "" && FileExist(p) ? p : root "\features\MenuMacro\combat.png"
}
DGRefH(root) => IsObject(a := DGAt(root "\settings.ini")) ? Integer(a[6]) : 1080
DGIn(core, bits, bw, bh, x0, y0) {
    if !IsObject(core) || !bits
        return false
    r := core.c >> 16, g := (core.c >> 8) & 0xFF, b := core.c & 0xFF, need := core.pts.Length * 0.85
    loop 9 {
        dy := A_Index - 5
        loop 9 {
            dx := A_Index - 5, ok := 0, bad := 0
            for p in core.pts {
                x := x0 + dx + p[1], y := y0 + dy + p[2]
                if x < 0 || y < 0 || x >= bw || y >= bh
                    break
                c := NumGet(bits, (y * bw + x) * 4, "uint")
                if Abs(((c >> 16) & 0xFF) - r) <= 24 && Abs(((c >> 8) & 0xFF) - g) <= 24 && Abs((c & 0xFF) - b) <= 24
                    ok++
                else if ++bad > core.pts.Length - need
                    break
            }
            if ok >= need
                return true
        }
    }
    return false
}
DGFind(core, bits, bw, bh) {
    if !IsObject(core) || !bits
        return ""
    r := core.c >> 16, g := (core.c >> 8) & 0xFF, b := core.c & 0xFF, mx := 1 << 30, my := 1 << 30, n := 0, px := 1 << 30, py := 1 << 30
    for p in core.pts
        px := Min(px, p[1]), py := Min(py, p[2])
    y := 0
    while (y += 3) < bh * 3 // 10 {
        x := bw // 5
        while (x += 3) < bw * 4 // 5 {
            c := NumGet(bits, (y * bw + x) * 4, "uint")
            if Abs(((c >> 16) & 0xFF) - r) <= 12 && Abs(((c >> 8) & 0xFF) - g) <= 12 && Abs((c & 0xFF) - b) <= 12
                n++, mx := Min(mx, x), my := Min(my, y)
        }
    }
    if n < 6
        return ""
    loop 3 {
        dx := (A_Index - 1) * -2
        if DGIn(core, bits, bw, bh, mx - px + dx, my - py - 1)
            return [mx - px + dx, my - py - 1]
    }
    return ""
}
