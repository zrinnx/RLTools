global CPMoments := ["fight", "lived", "res", "life", "last", "wiped", "clog", "kill", "best", "gacha", "pd", "frost", "afk", "day", "castle", "chatter"]
global CPFightOnly := Map("fight", 1, "res", 1, "life", 1, "last", 1, "wiped", 1, "kill", 1, "best", 1, "click", 1)
global CPPersonalities := ["FRIENDLY", "CHILL", "EDGY", "HYPE", "OLD MASTER"]
global CPMomentNames := Map("fight", "A FIGHT STARTS", "lived", "A FIGHT ENDS AND YOU LIVED", "res", "YOU USED A RESURRECTION MOVE", "life", "A LIFE LOST"
    , "last", "DOWN TO YOUR LAST LIFE", "wiped", "LINEAGE WIPED", "clog", "LEFT DURING A FIGHT (CLOSED, ESC L ENTER)", "kill", "A KILL", "best", "A NEW BEST IN ONE LIFE"
    , "gacha", "A RARE SPELL FROM THE GACHA", "pd", "A LIFE GAINED (PHOENIX DOWN)", "frost", "FROSTBITE", "afk", "ANTI AFK KEEPS YOU IN", "day", "A NEW DAY"
    , "castle", "CASTLE ROCK IS READY", "chatter", "NOW AND THEN, AND WHEN YOU CLICK IT")

CPParse(text, into := "", swap := false) {
    m := IsObject(into) ? into : Map(), cur := "", seen := Map()
    for ln in StrSplit(text, "`n", "`r") {
        ln := Trim(ln)
        if ln = "" || SubStr(ln, 1, 1) = ";"
            continue
        if RegExMatch(ln, "^\[(.+)\]$", &h) {
            cur := StrUpper(Trim(h[1]))
            if !m.Has(cur)
                m[cur] := Map()
            continue
        }
        if cur = "" || !(p := InStr(ln, ":"))
            continue
        k := StrLower(Trim(SubStr(ln, 1, p - 1))), s := Trim(SubStr(ln, p + 1))
        if s = "" || k = ""
            continue
        if !m[cur].Has(k) || swap && !seen.Has(cur "|" k)
            m[cur][k] := [], seen[cur "|" k] := 1
        m[cur][k].Push(s)
    }
    return m
}
CPOwnText(own) {
    s := "; Your own companion lines, made in the COMPANION panel (PERSONALITY: LINES...). One per row: `"moment: what it says`".`n"
       . "; A moment here takes the place of that personality's own lines; a new [NAME] is a personality of your own.`n"
    for p, ms in own {
        s .= "`n[" p "]`n", done := Map()
        for k in CPMoments
            if ms.Has(k)
                for ln in (done[k] := ms[k])
                    s .= k ": " ln "`n"
        for k, list in ms
            if !done.Has(k)
                for ln in list
                    s .= k ": " ln "`n"
    }
    return s
}
CPOwnLines(box) {
    out := []
    for ln in StrSplit(box, "`n", "`r")
        if (ln := Trim(ln)) != "" && SubStr(ln, 1, 1) != ";"
            out.Push(ln)
    return out
}
CPNameOk(s) => SubStr(Trim(RegExReplace(StrUpper(Trim(s)), "[^A-Z0-9 '!?.-]")), 1, 24)
CPPick(list, last := "") {
    if !IsObject(list) || !list.Length
        return ""
    if list.Length = 1
        return list[1]
    others := []
    for s in list
        if s != last
            others.Push(s)
    return others.Length ? others[Random(1, others.Length)] : list[1]
}
CPFill(s, vars) {
    for k, v in vars
        s := StrReplace(s, "{" k "}", v)
    return RegExReplace(s, "\{\w+\}", "")
}
CPMay(st, moment, now) {
    if moment = "click"
        return true
    if st.fight {
        if !CPFightOnly.Has(moment)
            return false
        return now - st.lastFightAt >= 20000
    }
    return now - st.lastAt >= 4000
}
CPChatEvery(how) => how = "SOMETIMES" ? 5 * 60000 : how = "RARELY" ? 15 * 60000 : 0
CPSecs(s) => Min(9000, 3500 + 60 * StrLen(s))
CPLeaveKey(st, key, now) {
    if key = "Escape"
        return (st.step := 1, st.at := now, false)
    if now - st.at > 3000 || !(key = "L" && st.step = 1 || key = "Enter" && st.step = 2)
        return (st.step := 0, false)
    if key = "L"
        return (st.step := 2, st.at := now, false)
    return (st.step := 0, true)
}

CPMirror(r) {
    s := ""
    loop parse r
        s := A_LoopField s
    return s
}
CPLookColour(look, theme := 0xFFE6AB71, own := 0xFFE6AB71) => look = "SILVER" ? 0xFFC4CAD2 : look = "GOLD" ? 0xFFE8C04A : look = "IRON" ? 0xFF707478 : look = "CUSTOM" ? own | 0xFF000000 : theme

CPPlaced(mx, my, l, t, r, b, gw, gh, w, h) {
    right := mx > (l + r) / 2
    x := right ? mx + gw // 2 - w : mx - gw // 2, y := my - gh // 2
    x := Max(l, Min(x, r - w)), y := Max(t, Min(y, b - h))
    return {x: x, y: y, right: right}
}

CPWrap(text, maxW, widthOf, most := 3) {
    lines := [], cur := ""
    for w in StrSplit(Trim(text), " ") {
        if w = ""
            continue
        both := cur = "" ? w : cur " " w
        if cur != "" && widthOf.Call(both) > maxW && lines.Length < most - 1
            lines.Push(cur), cur := w
        else
            cur := both
    }
    if cur != ""
        lines.Push(cur)
    return lines
}

CPBubbleLeft(want, gearRight, gx, gw, bw, tl, l, r) {
    left := want = "LEFT" ? true : want = "RIGHT" ? false : gearRight
    if left && gx - tl - bw < l && gx + gw + tl + bw <= r
        return false
    if !left && gx + gw + tl + bw > r && gx - tl - bw >= l
        return true
    return left
}
CPBubbleWay(want, gy, gh, eye, bh, tl, t, b) {
    if want = "UP"
        return gy - tl - bh < t ? "DOWN" : "UP"
    if want = "DOWN"
        return gy + gh + tl + bh > b ? "UP" : "DOWN"
    return gy + eye - bh < t ? "SIDE DOWN" : "SIDE UP"
}

global CPGearN := 32, CPMoods := ["NORMAL", "HAPPY", "SAD", "ALARMED"]
CPAngle(y, x) {
    if x = 0
        return y >= 0 ? 1.5707963 : -1.5707963
    a := ATan(y / x)
    return x > 0 ? a : y >= 0 ? a + 3.1415927 : a - 3.1415927
}
CPGearShape() {
    static rows := ""
    if IsObject(rows)
        return rows
    n := CPGearN, c := (n - 1) / 2, inside := Map(), rows := []
    loop n {
        y := A_Index - 1
        loop n {
            x := A_Index - 1, dx := x - c, dy := y - c, d := Sqrt(dx * dx + dy * dy)
            k := Round(CPAngle(dy, dx) / 0.78539816) * 0.78539816
            along := Cos(k) * dx + Sin(k) * dy, across := Abs(Cos(k) * dy - Sin(k) * dx)
            inside[x "," y] := d <= 12.2 || along > 0 && across <= 2.9 && along <= 15.5
        }
    }
    IsIn(x, y) => inside.Get(x "," y, false)
    Edge(x, y) => IsIn(x, y) && !(IsIn(x - 1, y) && IsIn(x + 1, y) && IsIn(x, y - 1) && IsIn(x, y + 1))
    loop n {
        y := A_Index - 1, r := ""
        loop n {
            x := A_Index - 1, dx := x - c, dy := y - c, d := Sqrt(dx * dx + dy * dy), s := d ? -(dx + dy) / (d * 1.4142) : 0
            if !IsIn(x, y)
                ch := "."
            else if Edge(x, y)
                ch := "K"
            else if d < 8.8
                ch := d > 6.9 && s > 0.4 ? "H" : d > 6.9 && s < -0.4 ? "f" : "F"
            else if d < 10.0
                ch := s < -0.3 ? "M" : "S"
            else {
                rim := Edge(x - 1, y) || Edge(x + 1, y) || Edge(x, y - 1) || Edge(x, y + 1)
                ch := rim ? (s > 0.35 ? "H" : s < -0.35 ? "S" : "G") : (s > 0.55 ? "H" : s < -0.5 ? "M" : "G")
            }
            r .= ch
        }
        rows.Push(r)
    }
    return rows
}
CPGearArt(mood := "NORMAL", talk := false, blink := false) {
    rows := CPGearShape().Clone(), mood := StrUpper(mood)
    Put(x, y, s) {
        r := rows[y + 1]
        loop parse s
            if A_LoopField != "."
                r := SubStr(r, 1, x + A_Index - 1) A_LoopField SubStr(r, x + A_Index + 1)
        rows[y + 1] := r
    }
    Eyes(y, s) => (Put(9, y, s), Put(CPGearN - 9 - StrLen(s), y, CPMirror(s)))
    if blink
        Eyes(14, "..EEE")
    else if mood = "HAPPY"
        Eyes(12, "...EE"), Eyes(13, "..E..E")
    else if mood = "SAD"
        Eyes(10, "...EE"), Eyes(11, ".EE"), Eyes(13, "..WE"), Eyes(14, "..EE"), Eyes(15, "..EE")
    else if mood = "ALARMED"
        Eyes(10, ".KKKK"), Eyes(11, "KWWWWK"), Eyes(12, "KWEEWK"), Eyes(13, "KWEEWK"), Eyes(14, "KWWWWK"), Eyes(15, ".KKKK")
    else
        Eyes(12, "..WE"), Eyes(13, "..EE"), Eyes(14, "..EE"), Eyes(15, "..EE")
    if mood = "HAPPY" && !talk
        Eyes(17, ".PP")
    if talk && mood = "HAPPY"
        Put(12, 18, "EEEEEEEE"), Put(12, 19, "ETTTTTTE"), Put(13, 20, "ETTTTE"), Put(14, 21, "EEEE")
    else if talk
        Put(14, 18, "EEEE"), Put(13, 19, "ETTTTE"), Put(13, 20, "ETTTTE"), Put(14, 21, "EEEE")
    else if mood = "HAPPY"
        Put(12, 18, "E......E"), Put(13, 19, "EEEEEE")
    else if mood = "SAD"
        Put(13, 19, "EEEEEE"), Put(12, 20, "E......E")
    else if mood = "ALARMED"
        Put(15, 18, "EE"), Put(14, 19, "ETTE"), Put(15, 20, "EE")
    else
        Put(14, 19, "EEEE")
    return rows
}
CPGearPal(c, more := "") {
    Mix(t, f, o := "") => CPMix(o = "" ? c : o, t, f)
    p := CPGearPal0(c, Mix)
    if IsObject(more)
        for k, v in more {
            p[k] := v | 0xFF000000
            if k = "F"
                p["f"] := Mix(0x1B1512, 0.12, v)
        }
    return p
}
CPMix(c, t, f) => 0xFF000000 | Round((c >> 16 & 0xFF) * (1 - f) + (t >> 16 & 0xFF) * f) << 16 | Round((c >> 8 & 0xFF) * (1 - f) + (t >> 8 & 0xFF) * f) << 8 | Round((c & 0xFF) * (1 - f) + (t & 0xFF) * f)
CPGearPal0(c, Mix) {
    return Map("K", 0xFF1B1512, "E", 0xFF2A1F14, "W", 0xFFFFFFFF, "T", 0xFF7A2A20, "P", 0xFFE98C7C
        , "H", Mix(0xFFFFFF, 0.42), "G", c | 0xFF000000, "M", Mix(0x1B1512, 0.25), "S", Mix(0x1B1512, 0.5), "F", Mix(0xFFFFFF, 0.3), "f", Mix(0x1B1512, 0.1))
}
CPMood(moment) {
    static m := Map("kill", "HAPPY", "best", "HAPPY", "pd", "HAPPY", "gacha", "HAPPY", "lived", "HAPPY", "day", "HAPPY"
        , "life", "SAD", "last", "SAD", "wiped", "SAD", "clog", "SAD", "fight", "ALARMED", "frost", "ALARMED", "afk", "ALARMED")
    return m.Get(moment, "NORMAL")
}

global CPKinds := ["STILL", "BLINK", "TALK"]
CPSlotName(mood, kind) => StrLower(mood "-" kind)
CPSlotOf(mood, kind, have) {
    for m in (mood = "NORMAL" ? ["NORMAL"] : [mood, "NORMAL"])
        for k in (kind = "STILL" ? ["STILL"] : [kind, "STILL"])
            if have.Has(CPSlotName(m, k))
                return CPSlotName(m, k)
    return ""
}
CPHeightOf(height, oldSize := "") {
    if IsNumber(height) && height != ""
        return Max(4, Min(5000, Round(height)))
    return oldSize = "LARGE" ? 120 : oldSize = "MEDIUM" ? 80 : 60
}
CPSliderPx(f, top := 1080) => Round(10 * (top / 10) ** Max(0, Min(1, f)))
CPSliderF(px, top := 1080) => Max(0, Min(1, Ln(Max(10, px) / 10) / Ln(top / 10)))
CPFit(w, h, th, pct := 100) {
    nh := Max(1, Round(th * pct / 100))
    return {w: Max(1, Round(w * nh / Max(1, h))), h: nh}
}
CPNameClean(s) => SubStr(Trim(RegExReplace(s, "[\s|]+", " ")), 1, 24)
