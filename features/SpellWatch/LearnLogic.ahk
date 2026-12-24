LNClean(s) => RegExReplace(StrLower(s), "[^a-z0-9']", "")
LNDist(a, b) {
    la := StrLen(a), lb := StrLen(b), prev := []
    loop lb + 1
        prev.Push(A_Index - 1)
    loop la {
        i := A_Index, cur := [i], ca := SubStr(a, i, 1)
        loop lb
            cur.Push(Min(prev[A_Index + 1] + 1, cur[A_Index] + 1, prev[A_Index] + (ca == SubStr(b, A_Index, 1) ? 0 : 1)))
        prev := cur
    }
    return prev[lb + 1]
}
LNMatch(text, names) {
    if (m := LNMatch1(text, names)) != "" || (bare := Trim(RegExReplace(text, "\d+"))) == Trim(text)
        return m
    return LNMatch1(bare, names)
}
LNMatch1(text, names) {
    t := LNClean(text), best := "", bestD := 99
    if StrLen(t) < 3
        return ""
    for nm in names {
        n := LNClean(nm)
        if n = ""
            continue
        d := n == t ? 0 : InStr(n, t) && StrLen(t) >= 5 && StrLen(t) * 10 >= StrLen(n) * 6 ? 1 : LNDist(t, n)
        if d < bestD
            best := nm, bestD := d
    }
    return bestD <= Max(1, StrLen(LNClean(best)) // 4) ? best : ""
}
