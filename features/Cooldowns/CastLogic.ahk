KLNew() => {cards: [], pred: "", predAt: 0, waiting: false, predCard: ""}
KLSeen(st, cards, now) {
    st.cards := cards
    if st.waiting {
        sel := ""
        for c in cards
            if c.sel
                sel := c.key
        if now - st.predAt > 350 || sel == st.pred && now - st.predAt > 20
            st.waiting := false
    }
}
KLCard(st, key) {
    if key != ""
        for c in st.cards
            if c.key == key
                return c
    return ""
}
KLSel(st, now) {
    if st.waiting && now - st.predAt <= 350
        return IsObject(c := KLCard(st, st.pred)) ? c : st.pred != "" ? st.predCard : ""
    for c in st.cards
        if c.sel
            return c
    return ""
}
KLKey(st, key, now) {
    if !IsObject(KLCard(st, key))
        return
    cur := KLSel(st, now)
    st.pred := IsObject(cur) && cur.key == key ? "" : key, st.predAt := now, st.waiting := true, st.predCard := KLCard(st, key)
}
KLAway(st, now) => (st.pred := "", st.predAt := now, st.waiting := true)

KLUse(st, side, now, moves, list := "") {
    if !IsObject(c := KLSel(st, now))
        return ""
    name := c.name, low := StrLower(name)
    if !(name != "" && moves.Has(low)) && IsObject(list) && IsObject(k := KLBy(list, c.key, side))
        return {name: k.name, side: CSBothClicks(k.name) || (mv := moves.Get(StrLower(k.name), "")) && mv.both ? "" : side, secs: k.secs, snap: false, away: CSPutAway(k.name)}
    if name = "" || !moves.Has(low)
        return ""
    m := moves[low], secs := side = "L" ? m.l : m.r
    return secs = "" || secs <= 0 ? "" : {name: m.name, side: m.both ? "" : side, secs: secs, snap: side = "R" && m.snap, away: m.away}
}
KLBy(list, key, side) {
    for i, n in CSSlots()
        if n == key
            for k in list
                if k.by = i (side = "R" ? "R" : "")
                    return k
    return ""
}
global KLRight := Map("demon flip", [8, true], "blade flash", [21, false], "swallow reversal", [15, false], "telekinetic weapon", [15, false], "decompose", [31, false])
global KLFeed := Map("gourdus", 1, "dulciferus", 1, "virejas", 1, "zidinys", 1, "munificus", 1, "convivium", 1), KLDaySecs := 999999
global KLSpells := Map("telorum", 3, "viribus", 3, "percutiens", 5, "fulmineus", 3), KLSnarvSnaps := 4.5
global KLSnaps := Map("ignis", [10, 10], "celeritas", [5, 5], "telorum", [5, 5], "sagitta sol", [3, 3], "percutiens", [10, 5], "manus dei", ["", 0]
    , "verdien", [3, 3], "floresco", [6, 6])
global KLGelidusEnd := 20
KLSnapOf(name) {
    s := KLSnaps.Get(StrLower(name), "")
    return {own: IsObject(s) ? s[1] : "", all: IsObject(s) ? s[2] : 0}
}
KLSnapBlock(cd, name, snaps, now, snarv := false) {
    if (secs := snarv ? KLSnarvSnaps : KLSnapOf(name).all) <= 0 || name = "Tenebris"
        return
    for n in snaps
        if (snarv || n != name) && n != "Tenebris" && now + secs * 1000 > cd.Get(k := StrLower(n) "|R", 0)
            cd[k] := now + secs * 1000, cd[k "#"] := secs, cd[k "@"] := snarv ? "snarvindur" : StrLower(name)
}
KLClear(cd, name, now) {
    low := StrLower(name), out := [], gone := []
    if low = ""
        return out
    for side in ["", "L", "R"] {
        if cd.Get(low "|" side, 0) > now
            out.Push(side)
        gone.Push(low "|" side)
    }
    for k, v in cd
        if SubStr(k, -1) = "@" && v = low
            gone.Push(SubStr(k, 1, -1))
    for k in gone
        for x in ["", "#", "@"]
            cd.Has(k x) ? cd.Delete(k x) : 0
    return out
}
global KLTenBelow := 20, KLTenLook := 1000, KLTenWait := 2000, KLTenOrbs := 4
KLTenNew() => {t0: 0, n: 0}
KLTenLooks(ten, ready, now) {
    if ready - now > KLGrace
        return ""
    return ten.t0 && now - ten.t0 < KLTenWait ? "" : "look"
}
KLTenCounted(ten, ready, t) {
    if ready - t > 0
        return ""
    if !ten.t0
        return (ten.t0 := t, ten.n := 0, "cast")
    if t - ten.t0 < KLTenWait
        return ""
    if (ten.n += 1) < KLTenOrbs
        return "orb"
    ten.t0 := 0, ten.n := 0
    return "cd"
}
KLManaFell(lv0, lv) => lv0 >= KLTenBelow && lv >= 0 && lv < KLTenBelow
KLMoves(manual, owners, spells := "") {
    m := Map()
    Put(name, secs, right := "") {
        two := RegExMatch(name, "i)^(.+) M2$", &q), base := two ? q[1] : name, low := StrLower(base)
        if !m.Has(low)
            m[low] := {name: base, l: "", r: "", both: false, away: CSPutAway(base), snap: false}
        if two || right
            m[low].r := secs, m[low].both := false
        else
            m[low].l := secs
        if !two && !right && KLRight.Has(low)
            m[low].both := KLRight[low][2], m[low].r := m[low].both ? secs : m[low].r = "" ? KLRight[low][1] : m[low].r
    }
    for k in CSAll()
        if !CSPassive(k.name)
            Put(k.name, k.secs)
    Put("Decompose M2", 31)
    for o in owners
        for k in CSOf(o)
            if k.name = "Berserk Mode"
                Put("Soul Rip M2", k.secs)
            else if !CSPassive(k.name)
                Put(k.name, k.secs)
    if IsObject(spells)
        for s in spells {
            low := StrLower(s.name)
            if KLFeed.Has(low)
                Put(s.name, KLDaySecs)
            if s.snap && KLSnapOf(s.name).own != ""
                Put(s.name, KLSnapOf(s.name).own, true), m[low].snap := true
        }
    for k in manual
        if SubStr(k.by, 1, 2) != "k:"
            Put(k.name, k.secs, SubStr(k.by, -1) = "R" && !CSBothClicks(k.name))
    return m
}
CSPassive(name) {
    static p := Map("double jump", 1, "wind shield", 1, "berserk mode", 1, "resurrection", 1, "dragon awakening", 1)
    return p.Has(StrLower(name))
}
global KLGrace := 250
KLStart(cd, hit, now) {
    k := StrLower(hit.name) "|" hit.side
    if cd.Get(k, 0) - now > KLGrace
        return false
    cd[k] := now + hit.secs * 1000, cd[k "#"] := hit.secs, cd.Has(k "@") ? cd.Delete(k "@") : 0
    return true
}
KLShades(cd, name, now, moves) {
    low := StrLower(name), out := []
    if low = ""
        return out
    m := moves.Get(low, "")
    for side in ["", "L", "R"]
        if (t := cd.Get(low "|" side, 0)) > now {
            secs := cd.Has(low "|" side "#") ? cd[low "|" side "#"] : IsObject(m) ? (side = "R" ? m.r : m.l) : ""
            half := side != "" && IsObject(m) && m.l != "" && m.r != "" ? side : ""
            out.Push({side: half, left: (t - now) / 1000, secs: secs = "" ? 0 : secs})
        }
    return out
}
RNNew() => {cur: -1, cand: -1}
RNSaw(st, n) {
    if n < 0
        return (st.cand := -1, false)
    if n != st.cand
        return (st.cand := n, false)
    was := st.cur, st.cur := n
    return was >= 1 && n = was - 1
}
