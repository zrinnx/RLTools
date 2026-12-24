
ACCleanName(s) {
    s := Trim(RegExReplace(s, "\s+", " "))
    s := RegExReplace(s, "^(?:1[0-2]|\d|[-=])\s+(?=\S)", "")
    s := RegExReplace(s, "i)\s+[x×]\s?\d+$", "")
    return Trim(s)
}
global ACPutsAway := Map("Demon Flip", "always", "Demon Step", "nomana")
ACAwayKind(nm) {
    for k, kind in ACPutsAway
        if ACInvFlags(nm, [k], []) & 1
            return kind
    return ""
}
ACAwaySlots(slotNames, kind) {
    out := ""
    for i, nm in slotNames
        if ACAwayKind(nm) = kind
            out .= (out = "" ? "" : ",") i
    return out
}

ACCps(v) => IsNumber(v) && Round(v) >= 1 ? Min(99, Round(v)) : 10

ACInvFlags(nm, black, white) {
    c := RegExReplace(StrLower(nm), "[^a-z]"), f := 0
    if c = ""
        return 0
    for i, list in [black, white]
        for s in list
            if (k := RegExReplace(StrLower(s), "[^a-z]")) != "" && (k = c || StrLen(k) >= 4 && InStr(c, k) || StrLen(c) >= 4 && InStr(k, c))
                f |= i
    return f
}
ACHasName(list, nm) {
    for s in list
        if s = nm
            return true
    return false
}
ACSlotsFor(names, slotNames) {
    out := ""
    for i, nm in slotNames
        if ACHasName(names, nm)
            out .= (out = "" ? "" : ",") i
    return out
}
ACWait(v) => IsNumber(v) && Round(v) >= 0 ? Min(500, Round(v)) : 100

ACPlan(minCps, maxCps, rnd) {
    lo := ACCps(minCps), hi := Max(lo, ACCps(maxCps))
    every := 1000 / (lo + (hi - lo) * Max(0, Min(1, rnd)))
    return {every: every, hold: Max(2, Min(25, every * 0.35))}
}

ACShade(c, f) {
    out := c & 0xFF000000
    for sh in [16, 8, 0]
        out |= Round((c >> sh & 0xFF) * f) << sh
    return out
}

ACLook(c, on) => on ? {fill: c, shade: ACShade(c, 0.91), top: ACShade(c, 0.82), ink: 0xFF2F2912}
    : {fill: ACShade(c, 0.26), shade: ACShade(c, 0.22), top: ACShade(c, 0.18), ink: ACShade(c, 0.5)}
