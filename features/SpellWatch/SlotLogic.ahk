; ============================================================================
;  SlotLogic - the hotbar and the spell table, pure logic (no screen), tested by tests\test_slots.ahk.
;    SWSlotRects(x, y, w, h, odd)   the boxed hotbar split into its 12 slots: [{x, y, w, h}, ...]. odd: the 11 places half a
;                              slot over, where the slots are with an odd number of items (the hotbar is centred; 2026-12-09)
;    SWPickGrid(even, odd)     the cream shares on both: [grid (0 even, 1 odd), selected slot or 0]
;    SWSelectedSlot(colours)   colours[i] = 0xRRGGBB from slot i's top border; the one that is the selected
;                              slot's cream (#FFF8EE, GAME-HUD.md), or 0 if none or more than one
;    SWPicSolid(kept, w, h)    is a taught picture solid enough to match only its own spell? (kept = its
;                              non-see-through pixels, w x h = its size)
;    SPLoad(file)              spells.ini -> Map(lower name -> {name, reg: [lo, hi] | "", snap: [lo, hi] | "",
;                              group: regular | mage | feed | event (the picker tab; 3rd field)})
; ============================================================================

SWSlotRects(x, y, w, h, odd := false) {
    r := [], sh := odd ? w / 24 : 0
    loop odd ? 11 : 12 {
        x1 := x + Round(sh + w * (A_Index - 1) / 12), x2 := x + Round(sh + w * A_Index / 12)
        r.Push({x: x1, y: y, w: x2 - x1, h: h})
    }
    return r
}
; the selected slot is whole on its own grid, and split in two (neither clearly ahead) on the other
SWPickGrid(even, odd) {
    a := SWBestSlot(even), b := SWBestSlot(odd)
    if a && b                                        ; both clear: the creamier one
        return even[a] >= odd[b] ? [0, a] : [1, b]
    return b ? [1, b] : [0, a]
}

SWSelectedSlot(colours) {
    found := 0
    for i, c in colours
        if Abs((c >> 16) - 0xFF) <= 18 && Abs(((c >> 8) & 0xFF) - 0xF8) <= 18 && Abs((c & 0xFF) - 0xEE) <= 18 {
            if found
                return 0
            found := i
        }
    return found
}

SPLoad(file) {
    m := Map()
    try body := IniRead(file, "Spells")
    catch
        return m
    for line in StrSplit(body, "`n", "`r") {
        kv := StrSplit(line, "=", " `t", 2)
        if kv.Length != 2 || kv[1] = ""
            continue
        parts := StrSplit(kv[2], "|", " `t")
        m[StrLower(kv[1])] := {name: kv[1], reg: SPRange(parts.Length >= 1 ? parts[1] : "-")
            , snap: SPRange(parts.Length >= 2 ? parts[2] : "-")
            , group: parts.Length >= 3 && parts[3] != "" ? StrLower(parts[3]) : "regular"}
    }
    return m
}

; "75-85" -> [75, 85]; "-" or anything else -> ""
SPRange(s) => RegExMatch(s, "^(\d+)\s*-\s*(\d+)$", &mm) ? [Integer(mm[1]), Integer(mm[2])] : ""

; the selected slot's own cream area inside a w x h box, 2 px in from its edges ({x, y, w, h} in the box), or "".
; get(x, y) = the pixel. Columns / rows count when 40 % of them are cream. Teaching keeps only this area: around
; the slot the scene shows through, and a bright scene broke recognition (user's lava screenshot, 2026-11-30).
SWCreamBox(w, h, get) {
    IsCream(c) => Abs((c >> 16) - 0xFF) <= 18 && Abs(((c >> 8) & 0xFF) - 0xF8) <= 18 && Abs((c & 0xFF) - 0xEE) <= 18
    cols := [], rows := []
    loop w
        cols.Push(0)
    loop h
        rows.Push(0)
    loop h {
        y := A_Index - 1
        loop w
            if IsCream(get(A_Index - 1, y))
                cols[A_Index]++, rows[y + 1]++
    }
    x1 := -1, x2 := -1, y1 := -1, y2 := -1
    for i, n in cols
        if n >= h * 0.4
            x1 := x1 < 0 ? i - 1 : x1, x2 := i - 1
    for i, n in rows
        if n >= w * 0.4
            y1 := y1 < 0 ? i - 1 : y1, y2 := i - 1
    if x1 < 0 || y1 < 0 || x2 - x1 < 8 || y2 - y1 < 8
        return ""
    return {x: x1 + 2, y: y1 + 2, w: x2 - x1 - 3, h: y2 - y1 - 3}
}

; where the selection is (user, 2026-11-30): the hotbar's cream slot wins; else a cream slot in the open
; inventory; else keep the last item (it's still equipped with the inventory closed), unless a hotbar key was
; pressed since (that changes or puts away the item). -> "hot" | "inv" | "keep" | "none"
SWWhich(hotSlot, invKey, keyPressed) => hotSlot ? "hot" : invKey != "" ? "inv" : keyPressed ? "none" : "keep"

; where to look for a cream inventory slot: the inventory opens above the hotbar, a little wider (user's
; screenshot at 1920x1080: hotbar x 532-1388 y 1005-1075, inventory x 480-1440 y 460-1000)
SWInvArea(hb) => {x: hb.x - 80, y: hb.y - 560, w: hb.w + 160, h: 557}

; enough text inside the cream box to be a real slot (Gate's name alone is 137 px in the user's screenshot)
SWHasInk(n) => n >= 40

; share of colours that are the selected slot's cream (fed with a sparse grid of one slot's pixels)
SWCreamShare(colours) {
    if !colours.Length
        return 0
    n := 0
    for c in colours
        n += Abs((c >> 16) - 0xFF) <= 18 && Abs(((c >> 8) & 0xFF) - 0xF8) <= 18 && Abs((c & 0xFF) - 0xEE) <= 18
    return n / colours.Length
}

; where the game's mana bar is in a client ch tall (client coordinates). Fitted to the user's own MANA BAR boxes
; at 4 window sizes (2026-12-04: 1080 -> 17,553,36,352; 681 -> 18,314,35,232; 599 -> 18,265,35,207): its left
; edge and width never change, its top and height grow in a straight line with the window's height.
RLTManaBarRule(ch) => {x: 17, y: Round(0.5988 * ch - 93.7), w: 36, h: Round(0.3015 * ch + 26.4)}
; the hotbar: never scales, bottom centre (user's 1920x1080 box 527,1001,866,74)
RLTHotbarRule(cw, ch) => {x: (cw - 866) // 2, y: ch - 79, w: 866, h: 74}

; a box saved per Roblox window size, "<prefix>_<w>x<h>=x,y,w,h" (client coordinates) in an ini section's text.
; A size with nothing saved uses the nearest saved height, scaled by height (like the overlay's placement).
; anchor "scale" (default): another size's box scaled by height (the game's mana bar grows with the window).
; anchor "bottom": kept the same size and distance from the bottom centre (the hotbar doesn't scale, 2026-11-30)
; anchor "manabar": the mana bar rule, moved by however far the nearest saved box was from the rule at its size
; (user, 2026-12-04: scaling by height also stretched it sideways; the bar's width never changes)
RLTBoxFromIni(body, prefix, cw, ch, anchor := "scale") {
    best := "", bestD := 0
    for line in StrSplit(body, "`n", "`r") {
        if !RegExMatch(line, "^" prefix "_(\d+)x(\d+)=(-?\d+),(-?\d+),(\d+),(\d+)$", &m)
            continue
        if m[1] = cw && m[2] = ch
            return {x: Integer(m[3]), y: Integer(m[4]), w: Integer(m[5]), h: Integer(m[6])}
        k := ch / m[2], d := Abs(m[2] - ch)
        if (!IsObject(best) || d < bestD) && anchor = "manabar" {
            now := RLTManaBarRule(ch), was := RLTManaBarRule(Integer(m[2]))
            best := {x: Integer(m[3]), y: now.y + Integer(m[4]) - was.y, w: Integer(m[5]), h: Max(20, now.h + Integer(m[6]) - was.h)}
                , bestD := d
        } else if (!IsObject(best) || d < bestD) && anchor = "bottom"
            best := {x: Integer(m[3]) - m[1] // 2 + cw // 2, y: Integer(m[4]) - m[2] + ch, w: Integer(m[5]), h: Integer(m[6])}
                , bestD := d
        else if !IsObject(best) || d < bestD
            best := {x: Round(m[3] * k), y: Round(m[4] * k), w: Round(m[5] * k), h: Round(m[6] * k)}, bestD := d
    }
    return best
}

; shares[i] = how much of slot i is the selected cream (SWCreamShare). The selected slot is the clearly
; creamiest one (at least 25 %, and 15 points ahead of the next), so a cream-coloured icon elsewhere
; doesn't hide the selection. 0 = no clear winner.
SWBestSlot(shares) {
    best := 0, top := 0, second := 0
    for i, v in shares
        if v > top
            second := top, top := v, best := i
        else if v > second
            second := v
    return top >= 0.25 && top - second >= 0.15 ? best : 0
}

; Selection Watching off: the hotbar slot comes from the keys pressed. 1-9 -> 1-9, 0 -> 10, - -> 11, = -> 12.
SWKeySlot(key) {
    static m := Map("1", 1, "2", 2, "3", 3, "4", 4, "5", 5, "6", 6, "7", 7, "8", 8, "9", 9, "0", 10, "-", 11, "=", 12)
    return m.Has(key) ? m[key] : 0
}
; pressing the selected slot's key again puts the item away (no slot selected)
SWKeyNext(cur, slot) => slot = cur ? 0 : slot

; a mostly see-through picture matches almost any slot. The user's real ones keep 22-31 % (674+ pixels).
SWPicSolid(kept, w, h) => kept >= 150 && kept >= w * h * 0.10

; a taught picture loses 6 rows at the top (a hotbar slot's key marker) and 3 at the bottom (the emblem pixel, an
; inventory slot's edge), so a picture taught in the hotbar also matches in the inventory and the other way round
; (user, 2026-11-30). A fixed crop, not trimmed to the text. Returns {top, h} (rows kept), or "" when it's already
; cropped: a whole slot is ~52-54 rows.
SWCropRows(h) => h >= 50 ? {top: 6, h: h - 9} : ""
