global DWLabel := ["####.###......####....####.###......##.#....#...###...###.....", ".#...........#.........#...........##........#...#...#...#....", ".#......#...##.....#...#......#...##.........#.......#........"
    , ".#......##..#......##..#......##..#..........#.......##.......", ".#......##..#......##..#......##..#....#....##........#.....#.", ".#.......#..#.......#..#.......#..#.....##...#..#......#....##"
    , ".#.......#..#.......#..#.......#..#.....##...#..........#.....", ".#.......#..#......##..#.......#..#.....##..##...........#....", ".#......#...##.....#...#......#...##....##..##.......#...#...."
    , ".#.....##....#....##...#.....##....#....##..##....#.##...#..#.", "###..##..........##...###..##..........###..##..###.....#...#."]
global DWNumX := 66, DWNumW := 46
global DWAwkMs := 25500, DWWindMs := 60000

DWBox(cx, cy, cw, ch) => {x: cx + cw // 2 - 65, y: cy + ch - 214, w: 125, h: 30}

DWFind(gr, last := "") {
    static spots := "", w0 := 0
    if gr.w < 62 || gr.h < 11
        return ""
    if w0 != gr.w {
        spots := [], w0 := gr.w
        for k in [0, 3, 1, 4, 2]
            for dy, row in DWLabel
                loop parse row
                    if A_LoopField = "#" && Mod(A_Index, 5) = k
                        spots.Push((dy - 1) * gr.w + A_Index - 1)
    }
    n := gr.w * gr.h, m := Buffer(n, 0), ink := 0, all := spots.Length, miss := Floor(all * 0.45)
    loop n {
        c := NumGet(gr.buf, (A_Index - 1) * 4, "uint"), r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
        if r > 200 && g > 200 && b > 200 && Max(r, g, b) - Min(r, g, b) < 40
            NumPut("uchar", 1, m, A_Index - 1), ink++
    }
    if ink > all * 6
        return ""
    if ink < all - miss
        return 0
    Try_(at, most) {
        bad := 0
        for s in spots
            if !NumGet(m, at + s, "uchar") && ++bad > most
                return -1
        return bad
    }
    best := -1, bx := 0, by := 0
    if IsObject(last) && last.x <= gr.w - 62 && last.y <= gr.h - 11 && (b := Try_(last.y * gr.w + last.x, miss // 3)) >= 0
        best := b, bx := last.x, by := last.y
    else
        loop gr.h - 10 {
            y := A_Index - 1
            loop gr.w - 61
                if (b := Try_(y * gr.w + A_Index - 1, best < 0 ? miss : best - 1)) >= 0
                    best := b, bx := A_Index - 1, by := y
            if best = 0
                break
        }
    if best < 0
        return 0
    full := 0
    loop 11 {
        y := by + A_Index - 1
        loop 62
            full += NumGet(m, y * gr.w + bx + A_Index - 1, "uchar")
    }
    if full > all * 2
        return ""
    sig := ""
    loop 15 {
        y := by - 3 + A_Index
        loop DWNumW {
            x := bx + DWNumX + A_Index - 1
            sig .= y >= 0 && y < gr.h && x < gr.w && NumGet(m, y * gr.w + x, "uchar") ? "1" : "0"
        }
    }
    return {x: bx, y: by, sig: sig}
}
DWSame(a, b) {
    if a = b
        return true
    both := 0, one := 0
    loop parse a
        if (p := A_LoopField = "1") | (q := SubStr(b, A_Index, 1) = "1")
            one++, both += p && q
    return !one || both / one >= 0.85
}
DWClean(gr, at) {
    w := 62 + 4 + DWNumW + 20, h := 27, buf := Buffer(w * h * 4)
    loop w * h {
        i := A_Index - 1, x := at.x - 10 + Mod(i, w), y := at.y - 8 + i // w, c := 0xFF000000
        if x >= 0 && y >= 0 && x < gr.w && y < gr.h
            p := NumGet(gr.buf, (y * gr.w + x) * 4, "uint"), v := Min(p >> 16 & 255, p >> 8 & 255, p & 255), c |= v < 120 ? 0 : v * 0x10101
        NumPut("uint", c, buf, i * 4)
    }
    return {w: w, h: h, buf: buf}
}
DWNumber(text) {
    if !RegExMatch(text, "[:;.]\s*([\w|]{1,2})\W*$", &m) && !RegExMatch(text, "i)dodges\s*([\w|]{1,2})\W*$", &m)
        return ""
    t := RegExReplace(RegExReplace(m[1], "[OoQD]", "0"), "[Il|i]", "1"), t := StrReplace(StrReplace(StrReplace(t, "S", "5"), "Z", "2"), "B", "8")
    return t ~= "^\d{1,2}$" && t <= 20 ? Integer(t) : ""
}

DWNew(wind) => {wind: wind, on: false, t0: 0, left: "", seen: false, ever: false, chg: 0, max: wind ? 5 : 10, fresh: false, back: 0, gap: 0}
DWSaw(st, n, now) {
    if !st.on || st.wind && now - st.t0 >= DWWindMs
        st.on := true, st.t0 := now, st.left := n = "" ? (st.wind ? 4 : st.max) : n, st.back := now, st.fresh := true
    else if n != "" {
        if st.wind && IsNumber(st.left) && n > st.left && st.seen
            st.gap := now - st.back, st.back := now
        st.left := n
    }
    else if st.seen || !IsNumber(st.left)
        st.left := IsNumber(st.left) ? Max(0, st.left - 1) : st.max
    if !st.wind && st.fresh && n != ""
        st.max := Max(1, n), st.fresh := false
    st.seen := st.ever := true, st.chg := now
    return false
}
DWGone(st, now) {
    if !st.on || !st.seen
        return false
    st.seen := false
    if !st.wind
        return DWEnd(st)
    if st.left <= 1
        st.left := 0
    else
        st.on := false
    return false
}
DWEnd(st) => (st.on := false, st.seen := false, st.left := "", true)
DWClick(st, now) {
    if st.wind || st.seen
        return false
    if st.on
        return DWEnd(st)
    st.on := true, st.t0 := now, st.left := "", st.fresh := true
    return false
}
DWTick(st, now) {
    if !st.on
        return false
    if st.wind {
        if !st.seen && now - st.t0 >= DWWindMs
            st.on := false
        return false
    }
    if !st.seen && st.ever && now - st.t0 > 2500 {
        st.on := false
        return false
    }
    return !st.seen && now - st.t0 >= DWAwkMs ? DWEnd(st) : false
}
DOBWhat(st, coolUntil, now) {
    top := st.wind ? 5 : Max(1, st.max)
    if st.on {
        ends := st.t0 + (st.wind ? DWWindMs : DWAwkMs), n := IsNumber(st.left) ? Min(st.left, top) : st.wind ? top - 1 : top
        nxt := st.wind && st.gap && n < top ? Max(0, st.back + st.gap - now) / 1000 : 0
        return {n: n, max: top, fill: 0, secs: Max(0, ends - now) / 1000, next: nxt, wind: st.wind, cool: false}
    }
    if !st.wind && coolUntil > now
        return {n: 0, max: top, fill: 1 - (coolUntil - now) / 60000, secs: (coolUntil - now) / 1000, next: 0, wind: false, cool: true}
    return {n: top, max: top, fill: 0, secs: 0, next: 0, wind: st.wind, cool: false}
}
