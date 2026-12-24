
DMBladeLen(bw) => Max(1, Min(Max(4, bw * 2 // 5 - 5), (bw - 2) // 2))
DMSwordLen(bw) => 16 + DMBladeLen(bw)

DMLayout(bar, mana, sp, hasSnap, minX := -100000) {
    items := []
    if mana < 0 || !IsObject(sp)
        return items
    ranges := []
    if IsObject(sp.reg)
        ranges.Push({key: "reg", r: sp.reg, snap: false})
    if hasSnap && IsObject(sp.snap)
        ranges.Push({key: "snap", r: sp.snap, snap: true})
    if !ranges.Length
        return items
    both := ranges.Length = 2, books := []
    LineY(p) => bar.y + Round(bar.h * (100 - p) / 100)
    for rg in ranges {
        side := both && rg.snap ? "L" : "R"
        y1 := LineY(rg.r[2]), y2 := LineY(rg.r[1])
        sx := side = "L" ? bar.x - 3 - 13 : bar.x + bar.w + 3 + 13 - DMSwordLen(bar.w)
        for i, y in [y1, y2]
            items.Push({kind: "sword", side: side, x: sx, y: y, bladeLen: DMBladeLen(bar.w), snap: rg.snap, top: i = 1})
        rg.y1 := y1, rg.y2 := y2
        bx := side = "L" ? Max(minX, sx - 3 - 16) : bar.x + bar.w + 3 + 13 + 3
        books.Push({kind: "icon", side: side, x: bx, y: (y1 + y2) // 2 - 8, snap: rg.snap})
        rg.in := mana >= rg.r[1] && mana <= rg.r[2]
    }
    show := ranges
    if both && bar.w < 32 {
        best := ranges[1], bestD := 1000
        for rg in ranges {
            d := rg.in ? 0 : Min(Abs(mana - rg.r[1]), Abs(mana - rg.r[2]))
            if d < bestD
                best := rg, bestD := d
        }
        show := [best]
    }
    for rg in show {
        if show.Length = 2
            cx := bar.x + (rg.snap ? 0 : bar.w // 2) + (bar.w // 2 - 16) // 2
        else
            cx := bar.x + (bar.w - 16) // 2
        cy := (rg.y1 + rg.y2) // 2 - 8
        items.Push({kind: rg.in ? "check" : "book", x: cx, y: cy, snap: rg.snap, key: rg.key})
    }
    for b in books
        items.Push(b)
    return items
}

DMCheckFrame(state, inRange) {
    if inRange {
        state.outCount := 0
        state.frame := Min(4, state.frame + 1)
    } else if ++state.outCount >= 3
        state.frame := 0
    return state.frame
}

DMCheckReset(states) {
    for , st in states
        st.frame := 0, st.outCount := 0
}
