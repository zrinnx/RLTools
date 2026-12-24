AFNew(now, every) => {ph: "rest", last: now - every, at: 0, out: 0, most: 0, load: false, go: false, tries: 0, bad: 0, hold: 0, stuck: false}
AFHere(st, now) => (st.ph := "rest", st.last := now, st.out := 0, st.tries := 0, st.bad := 0, st.stuck := false)
AFFrame(gr) {
    y := 0, rows := 0
    while y < gr.h {
        x := 0, at := gr.buf.Ptr + y * gr.w * 4, hit := false
        while x < gr.w {
            if !AFLit(NumGet(at + x * 4, "uint")) {
                x += 8
                continue
            }
            a := x, b := x
            while a > 0 && AFLit(NumGet(at + (a - 1) * 4, "uint"))
                a -= 1
            while b < gr.w - 1 && AFLit(NumGet(at + (b + 1) * 4, "uint"))
                b += 1
            if b - a >= 44 && b - a <= 420 && a >= 2 && b <= gr.w - 3 && AFBlue(NumGet(at + (a - 2) * 4, "uint")) && AFBlue(NumGet(at + (b + 2) * 4, "uint"))
                hit := true
            x := b + 8
        }
        rows += hit, y += 1
    }
    return rows >= 4
}
AFLit(c) => (r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255, Min(r, g, b) >= 185 && Max(r, g, b) - Min(r, g, b) <= 26)
AFBlue(c) => (c & 255) - (c >> 16 & 255) >= 18
AFPlaying(ago) => ago < 60000
AFDayCame(day, last) => IsInteger(day) && IsInteger(last) && Integer(day) >= Integer(last)
AFRoll(me, others, now) {
    old := now - me.last
    if me.ph != "rest"
        return "wait"
    for o in others {
        if o.ph != "rest"
            return "wait"
        old := Max(old, now - o.last)
    }
    if old <= 25000
        return "roll"
    asked := me.HasOwnProp("asked") ? now - me.asked : 1e9
    if asked > 180000
        return (me.asked := now, "fresh")
    return asked > 60000 && now - me.last <= 25000 ? "roll" : "wait"
}
AFYou(st, now, every, ff := true) => (AFHere(st, now), st.last := ff ? now - every + 15000 : now)
AFStep(st, see, load, now, danger, every) {
    if see = ""
        return (st.out := 0, "")
    if see
        st.out := 0
    else if !st.out
        st.out := now
    if now < st.hold
        return ""
    due := now - st.last >= every
    switch st.ph {
        case "rest":
            if see
                return due && !danger ? "menu" : ""
            return due && now - st.out >= (st.HasOwnProp("new") ? 300 : 1500) ? "play" : ""
        case "toMenu":
            if see {
                if now - st.at > 2500
                    st.ph := "rest", st.bad += 1, st.last := st.bad >= 3 ? (st.bad := 0, now) : now - every + 2000
                return ""
            }
            st.most := Max(st.most, load), st.load := st.load || load >= 25
            if now - st.at < 600
                return ""
            st.go := st.go || st.load && load < st.most * 0.7 || now - st.at > 12000
            return st.go ? "play" : ""
        case "toGame":
            if see {
                if now - st.at > 400
                    AFHere(st, now)
                return ""
            }
            if now - st.at < 15000
                return ""
            if st.tries < 3
                return "play"
            st.ph := "rest", st.last := now, st.tries := 0, st.stuck := true
    }
    return ""
}
AFEnd(st, see, now, danger) {
    if see = ""
        return (st.out := 0, "")
    if see {
        st.out := 0
        return danger || now < st.hold || st.HasOwnProp("endAt") && now - st.endAt < 4000 ? "" : "menu"
    }
    if st.ph = "toGame" && now - st.at < 15000
        return ""
    st.out := st.out ? st.out : now
    return now - st.out >= 2500 ? "done" : ""
}
AFDid(st, what, now, byHand := false) {
    if what = "menu" {
        if byHand
            return (AFHere(st, now), st.out := now)
        st.ph := "toMenu", st.at := now, st.go := false, st.most := 0, st.load := false, st.tries := 0
    } else
        st.tries := st.ph = "toGame" && !byHand ? st.tries + 1 : 1, st.ph := "toGame", st.at := now, st.stuck := false
}
AFHeld(keys, held, logNow) {
    out := []
    for n, k in keys
        if k.phys && k.log ? held.Get(n, 0) : k.log ? held.Get("s", 0) && logNow(n) : n != "s" && !k.phys && held.Get(n, 0)
            out.Push(n)
    return out
}
