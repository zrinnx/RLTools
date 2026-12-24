
MBHit(box, mx, my) {
    for line in [["top", box.y], ["bottom", box.y + box.h]] {
        if Abs(my - line[2]) > 6 || mx < box.x - 10 || mx > box.x + box.w + 10
            continue
        if Abs(mx - box.x) <= 6
            return "left"
        if Abs(mx - box.x - box.w) <= 6
            return "right"
        return line[1]
    }
    return mx >= box.x && mx <= box.x + box.w && my > box.y && my < box.y + box.h ? "move" : ""
}

MBApply(box, part, dx, dy) {
    b := {x: box.x, y: box.y, w: box.w, h: box.h}
    switch part {
        case "top":
            d := Min(dy, b.h - 30), b.y += d, b.h -= d
        case "bottom":
            b.h := Max(30, b.h + dy)
        case "left":
            d := Min(dx, b.w - 6), b.x += d, b.w -= d
        case "right":
            b.w := Max(6, b.w + dx)
        case "move":
            b.x += dx, b.y += dy
    }
    return b
}

MBDefault(cx, cy, cw, ch) {
    r := RLTManaBarRule(ch)
    return {x: cx + r.x, y: cy + r.y, w: r.w, h: r.h}
}
