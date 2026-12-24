global UNSkip := ["KillCounter", "KillsAll", "Tutorial", "SignIns", "Sync", "AntiAfk", "Gacha", "LootRouteLog", "PanelSize"]
UNDiff(before, after) {
    out := []
    for k, v in after
        if !UNSkipped(k) && (!before.Has(k) || before[k] !== v)
            out.Push({k: k, old: before.Has(k) ? before[k] : ""})
    for k, v in before
        if !UNSkipped(k) && !after.Has(k)
            out.Push({k: k, old: v})
    return out
}
UNSkipped(k) {
    s := StrSplit(k, "|")[1]
    for x in UNSkip
        if s = x || InStr(s, "Pos") || InStr(s, "Place")
            return true
    return false
}
