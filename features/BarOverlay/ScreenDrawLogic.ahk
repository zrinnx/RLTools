
SDZoomStep(z, dir, big := false) {
    st := big ? 100 : 25
    return Max(100, Min(3200, (dir > 0 ? Floor(z / st) + 1 : Ceil(z / st) - 1) * st))
}

SDBrush(cx, cy, n) => [cx - (n - 1) // 2, cy - (n - 1) // 2]

SDTrim(buf, w, box) {
    x0 := box.x1 + 1, y0 := box.y1 + 1, x1 := -1, y1 := -1
    loop box.y1 - box.y0 + 1 {
        y := box.y0 + A_Index - 1
        loop box.x1 - box.x0 + 1 {
            x := box.x0 + A_Index - 1
            if NumGet(buf, (y * w + x) * 4 + 3, "uchar")
                x0 := Min(x0, x), y0 := Min(y0, y), x1 := Max(x1, x), y1 := Max(y1, y)
        }
    }
    return x1 < 0 ? "" : {x: x0, y: y0, w: x1 - x0 + 1, h: y1 - y0 + 1}
}

SDFlood(buf, w, h, x, y, c, max := 60000) {
    old := NumGet(buf, (y * w + x) * 4, "uint"), done := Map(), todo := [y * w + x]
    if old = c
        return done
    while todo.Length {
        j := todo.Pop()
        if NumGet(buf, j * 4, "uint") != old
            continue
        if done.Count >= max {
            for i in done
                NumPut("uint", old, buf, i * 4)
            return ""
        }
        NumPut("uint", c, buf, j * 4), done[j] := old
        jx := Mod(j, w)
        if jx > 0
            todo.Push(j - 1)
        if jx < w - 1
            todo.Push(j + 1)
        if j >= w
            todo.Push(j - w)
        if j < (h - 1) * w
            todo.Push(j + w)
    }
    return done
}
