DLSetDefaults() => {before: 30, after: 10, fightBefore: 15, gap: 15, least: 30, most: 180}

DLPastKeep(names, keep) {
    if keep <= 0 || names.Length <= keep
        return []
    s := []
    for n in names
        s.Push({n: n, k: RegExMatch(n, "(\d{8}-\d{6})-(\d+)\.ini$", &m) ? m[1] "-" Format("{:03}", m[2]) : RegExReplace(n, "^.*\\")})
    loop s.Length
        loop s.Length - A_Index
            if StrCompare(s[A_Index].k, s[A_Index + 1].k) > 0
                t := s[A_Index], s[A_Index] := s[A_Index + 1], s[A_Index + 1] := t
    out := []
    loop s.Length - keep
        out.Push(s[A_Index].n)
    return out
}

DLFightAdd(fights, inFight, now) {
    last := fights.Length ? fights[fights.Length] : ""
    if inFight {
        if !IsObject(last) || last[2]
            fights.Push([now, 0])
    } else if IsObject(last) && !last[2]
        last[2] := now
    while fights.Length > 40
        fights.RemoveAt(1)
    return fights
}

DLClipSpan(deathAt, fights, set) {
    from := deathAt - set.before * 1000, to := deathAt + set.after * 1000
    start := "", edge := deathAt
    i := fights.Length
    while i >= 1 {
        f := fights[i], fEnd := f[2] ? f[2] : deathAt
        if f[1] > deathAt {
            i--
            continue
        }
        if edge - fEnd > set.gap * 1000
            break
        start := f[1], edge := f[1], i--
    }
    if start != ""
        from := Min(start - set.fightBefore * 1000, deathAt - set.least * 1000)
    from := Max(from, to - set.most * 1000)
    return {from: from, to: to, fight: start != ""}
}
DLFightFrom(fights, now, set) {
    c := DLClipSpan(now, fights, {before: 0, after: 0, fightBefore: set.fightBefore, gap: set.gap, least: 0, most: 1e6})
    return c.fight ? c.from : 0
}
VCClipSpan(pressAt, fights, set, secs, after) {
    s := {before: secs, after: after, fightBefore: set.fightBefore, gap: set.gap, least: secs, most: set.most}
    c := DLClipSpan(pressAt, fights, s)
    return c.fight ? c : {from: pressAt - secs * 1000, to: pressAt, fight: false}
}

DLDeathKind(wasLives, wasDay, lives, day, race := "") {
    if !IsInteger(wasLives) || !IsInteger(lives)
        return ""
    if wasLives = 1 && (lives = 0 || lives >= 3)
        return "wiped"
    if lives < wasLives
        return race = "Cameo" ? "" : "life"
    return ""
}
