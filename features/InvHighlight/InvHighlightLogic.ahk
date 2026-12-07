; ============================================================================
;  InvHighlightLogic - Inventory Highlighting's pure parts. Tested by tests\test_invhighlight.ahk.
;    IHParse(body) / IHIniText(items)   [InvHighlight] lines "Item<n>=name|colour|fill|on|fx,fy,fw,fh" <->
;                                      [{name, color, fill, on, frame}]; frame = the card's own frame from the taught
;                                      text picture's top-left ("" when taught before 2026-12-04)
;    IHCardBg(c) / IHFrameish(c)       a card's tan / cream / inner shade; the card frame's dark and copper
;    IHShape(px, sx, sy, add)          the highlight that fits round a boxed card like a puzzle piece (user,
;                                      2026-12-04): {w, h, x, y, cells} over the box padded by 4 (16 below); cells[i] = 0 none,
;                                      1-4 = 1-4 px outside the card's outline (dark, colour, light colour, dark),
;                                      5 = the card's inside (the fill). x, y = where it starts in the box (-4).
;                                      sx, sy (optional): a point on the card; only the card piece joined to it
;                                      counts (a copy of the screen round a card also holds bits of its neighbours,
;                                      which are never drawn on). add (optional): a rect {x, y, w, h} in px added
;                                      to the card, e.g. its count tab measured on screen (the outline goes round it)
;    IHBadgeFill(c)                    the count tab's light orange (Subclass Automation's badge check, FFDDA2)
;    IHCardParts(px)                   a boxed card (a {w, h, buf} pixel copy): {inner, frame, text} rects, or ""
;                                      (user, 2026-12-04: the box held the scene round the card, and the highlight
;                                      must go round the card's frame, not on it)
;    IHOtherInk(px, inner, text)       how many pixels of writing a card has besides its taught name: "Armis" is also a
;                                      line of "Scroll of Armis", which is another item (user, 2026-12-06)
;    IHSafeName(s)                     a name usable as a picture's file name ("" = not usable)
;    IHRest(area, hit, iw, ih)         after a hit, the two areas still to search: the rest of its row (right of
;                                      it) and everything below its top. ImageSearch finds the topmost-leftmost
;                                      match first, so this finds every copy of an item.
; ============================================================================

IHParse(body) {
    items := []
    for line in StrSplit(body, "`n", "`r")
        if RegExMatch(line, "^Item\d+=([^|]+)\|(\d+)\|([01])\|([01])(?:\|(-?\d+),(-?\d+),(\d+),(\d+))?$", &m)
            items.Push({name: m[1], color: Integer(m[2]), fill: m[3] = "1", on: m[4] = "1"
                , frame: m[5] = "" ? "" : {x: Integer(m[5]), y: Integer(m[6]), w: Integer(m[7]), h: Integer(m[8])}})
    return items
}

IHIniText(items) {
    s := ""
    for i, it in items
        s .= (i > 1 ? "`n" : "") "Item" i "=" it.name "|" it.color "|" (it.fill ? 1 : 0) "|" (it.on ? 1 : 0)
            . (it.HasOwnProp("frame") && IsObject(it.frame) ? "|" it.frame.x "," it.frame.y "," it.frame.w "," it.frame.h : "")
    return s
}

IHNear(c, rgb, t) => Abs((c >> 16 & 255) - (rgb >> 16)) <= t && Abs((c >> 8 & 255) - (rgb >> 8 & 255)) <= t
    && Abs((c & 255) - (rgb & 255)) <= t
; the card's tan D7CBBF, a selected card's cream FFF8EE, the inner edge shade B1A79D (user's card, 2026-12-04)
IHCardBg(c) => IHNear(c, 0xD7CBBF, 14) || IHNear(c, 0xFFF8EE, 14) || IHNear(c, 0xB1A79D, 10)
; the frame: its dark 423529 and copper E6AB71 / C99764 (not the scene's dark browns round it)
IHFrameish(c) => IHNear(c, 0x423529, 6) || IHNear(c, 0xE6AB71, 18) || IHNear(c, 0xC99764, 18)

IHCardParts(px) {
    w := px.w, h := px.h, cols := [], rows := []
    cols.Length := w, rows.Length := h
    loop w
        cols[A_Index] := 0
    loop h
        rows[A_Index] := 0
    fx1 := w, fy1 := h, fx2 := -1, fy2 := -1
    loop h {
        y := A_Index - 1
        loop w {
            x := A_Index - 1, c := NumGet(px.buf, (y * w + x) * 4, "uint") & 0xFFFFFF
            if IHNear(c, 0xD7CBBF, 14) || IHNear(c, 0xFFF8EE, 14)
                cols[x + 1]++, rows[y + 1]++
            else if IHFrameish(c)
                fx1 := Min(fx1, x), fy1 := Min(fy1, y), fx2 := Max(fx2, x), fy2 := Max(fy2, y)
        }
    }
    Span(a) {                                        ; the run of entries at least 40 % of the biggest
        top := 0
        for v in a
            top := Max(top, v)
        lo := 0, hi := -1
        for i, v in a
            if v >= top * 0.4 && top >= 8
                lo := lo ? lo : i, hi := i
        return lo ? {a: lo - 1, b: hi - 1} : ""
    }
    cs := Span(cols), rs := Span(rows)
    if !IsObject(cs) || !IsObject(rs) || fx2 < 0
        return ""
    inner := {x: cs.a, y: rs.a, w: cs.b - cs.a + 1, h: rs.b - rs.a + 1}
    tx1 := w, ty1 := h, tx2 := -1, ty2 := -1           ; the name: what isn't card inside the inner area
    loop inner.h - 8 {                               ; (4 px in from the inside's edge: its corner knots)
        y := inner.y + 3 + A_Index
        loop inner.w - 8 {
            x := inner.x + 3 + A_Index
            c := NumGet(px.buf, (y * w + x) * 4, "uint") & 0xFFFFFF
            if !IHCardBg(c) && !IHFrameish(c)
                tx1 := Min(tx1, x), ty1 := Min(ty1, y), tx2 := Max(tx2, x), ty2 := Max(ty2, y)
        }
    }
    if tx2 - tx1 < 6 || ty2 - ty1 < 4
        return ""
    return {inner: inner, frame: {x: fx1, y: fy1, w: fx2 - fx1 + 1, h: fy2 - fy1 + 1}
        , text: {x: tx1, y: ty1, w: tx2 - tx1 + 1, h: ty2 - ty1 + 1}}
}

; the card's own colours (anything else round it is the inventory's background): its tan / cream / shade, the
; frame's dark and coppers, and the blue gem at its bottom
IHCardColour(c) => IHCardBg(c) || IHNear(c, 0x423529, 12) || IHNear(c, 0xE6AB71, 28) || IHNear(c, 0xC99764, 28)
    || (c & 255) > (c >> 16 & 255) + 30 && (c & 255) > 90

IHBadgeFill(c) => (c >> 16 & 255) > 228 && (c >> 8 & 255) > 196 && (c >> 8 & 255) < 240 && (c & 255) > 130 && (c & 255) < 196

IHShape(px, sx := -1, sy := -1, add := "") {
    p := 4, pb := 16, W := px.w + 2 * p, H := px.h + p + pb     ; (more room below: a count tab hangs lower)
    cells := [], cells.Length := W * H
    bg := []                                         ; 1 = background: not the card's colours, reached from outside
    bg.Length := W * H
    loop W * H
        cells[A_Index] := 0, bg[A_Index] := 0
    Card(x, y) => x >= p && y >= p && x < W - p && y < H - pb
        && IHCardColour(NumGet(px.buf, ((y - p) * px.w + x - p) * 4, "uint") & 0xFFFFFF)
    todo := []
    loop W
        todo.Push([A_Index - 1, 0], [A_Index - 1, H - 1])
    loop H
        todo.Push([0, A_Index - 1], [W - 1, A_Index - 1])
    while todo.Length {                              ; flood the background in from the edges
        q := todo.Pop(), x := q[1], y := q[2]
        if x < 0 || y < 0 || x >= W || y >= H || bg[y * W + x + 1] || Card(x, y)
            continue
        bg[y * W + x + 1] := 1
        todo.Push([x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1])
    }
    ring := []                                       ; rings of background round the card, 1 to 4 px out
    if sx >= 0 {                                     ; only the piece joined to (sx, sy)
        todo := [[sx + p, sy + p]]
        while todo.Length {
            q := todo.Pop(), x := q[1], y := q[2]
            if x < 0 || y < 0 || x >= W || y >= H || bg[y * W + x + 1] || cells[y * W + x + 1]
                continue
            cells[y * W + x + 1] := -1, ring.Push(y * W + x)
            todo.Push([x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1])
        }
    } else
        loop W * H
            if !bg[A_Index]
                ring.Push(A_Index - 1), cells[A_Index] := -1
    if IsObject(add)                                 ; e.g. the count tab: part of the card from now on
        loop add.h {
            y := add.y + A_Index - 1 + p
            loop add.w {
                x := add.x + A_Index - 1 + p
                if x >= 0 && y >= 0 && x < W && y < H && cells[y * W + x + 1] != -1
                    cells[y * W + x + 1] := -1, bg[y * W + x + 1] := 0, ring.Push(y * W + x)
            }
        }
    loop 4 {
        d := A_Index, nxt := []
        for i in ring {
            x := Mod(i, W), y := i // W
            for o in [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [1, -1], [-1, 1], [-1, -1]] {
                nx := x + o[1], ny := y + o[2]
                if nx >= 0 && ny >= 0 && nx < W && ny < H && cells[ny * W + nx + 1] = 0 && bg[ny * W + nx + 1]
                    cells[ny * W + nx + 1] := d, nxt.Push(ny * W + nx)
            }
        }
        ring := nxt
    }
    loop W * H {                                     ; the card itself: its tan / cream inside = fill, the rest 0
        if cells[A_Index] != -1
            continue
        i := A_Index - 1, x := Mod(i, W) - p, y := i // W - p
        cells[A_Index] := x >= 0 && y >= 0 && x < px.w && y < px.h
            && IHCardBg(NumGet(px.buf, (y * px.w + x) * 4, "uint") & 0xFFFFFF) ? 5 : 0
    }
    return {w: W, h: H, x: -p, y: -p, cells: cells}
}

; writing = clearly darker than the card's own (most common) brightness, so a dimmed card counts the same; 4 px in from
; the inside's edge (its corner knots)
IHOtherInk(px, inner, text) {
    Lum(x, y) {
        c := NumGet(px.buf, (y * px.w + x) * 4, "uint")
        return ((c >> 16 & 255) * 3 + (c >> 8 & 255) * 6 + (c & 255)) // 10
    }
    bins := [], seen := []
    loop 32
        bins.Push(0)
    loop inner.h - 8 {
        y := inner.y + 3 + A_Index
        loop inner.w - 8 {
            x := inner.x + 3 + A_Index
            if x < 0 || y < 0 || x >= px.w || y >= px.h
                continue
            v := Lum(x, y), bins[v // 8 + 1]++
            if x < text.x - 1 || y < text.y - 1 || x > text.x + text.w || y > text.y + text.h
                seen.Push(v)
        }
    }
    top := 1, n := 0
    for i, v in bins
        if v > bins[top]
            top := i
    for v in seen
        n += v < top * 8 - 50
    return n
}

IHSafeName(s) => Trim(RegExReplace(s, '[\/:*?"<>|\r\n\t]'), " .")

IHRest(a, hit, iw, ih) {
    out := []
    right := {x: hit.x + 1, y: hit.y, w: a.x + a.w - hit.x - 1, h: Min(ih, a.y + a.h - hit.y)}
    below := {x: a.x, y: hit.y + 1, w: a.w, h: a.y + a.h - hit.y - 1}
    for r in [right, below]
        if r.w >= iw && r.h >= ih
            out.Push(r)
    return out
}
