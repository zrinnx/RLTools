ISHit(name, typed) {
    n := LNClean(name), t := LNClean(typed)
    if t = ""
        return true
    if n = ""
        return false
    if InStr(n, t)
        return true
    if (lt := StrLen(t)) < 4 || StrLen(n) < lt - 1
        return false
    far := lt >= 7 ? 2 : 1
    loop Max(1, StrLen(n) - lt + 1)
        if LNDist(SubStr(n, A_Index, lt), t) <= far
            return true
    return false
}
