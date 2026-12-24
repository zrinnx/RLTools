
PRSections(kind) {
    switch kind {
        case "mana": return ["ManaOverlay"]
        case "general": return ["BarOverlay"]
        default: return ["RLTools", "Features", "ManaOverlay", "MenuMacro", "Hotkeys", "GateAutofill", "Cooldowns"
            , "SpellWatch", "BarOverlay", "ExternalOn", "Presets", "KillCounter"
            , "AutoClicker", "InvHighlight", "SubclassTraining"]
    }
}

PRSetupKey(section, key) {
    if section = "RLTools"
        return key = "BtnX" || key = "BtnY" || key = "Tab"
    if section = "SpellWatch"
        return RegExMatch(key, "i)^(Hotbar_|ManaBar_|ManaBarXW$|Taught_)")
    if section = "AutoClicker"
        return key = "X" || key = "Y"
    if section = "Presets"
        return key = "Global"
    if section = "GateAutofill"
        return key = "TitleAt" || key = "TitleSpot" || key = "TitleSpots"
    if section = "MenuMacro"
        return key = "Button"
    return false
}

PRFilter(section, body) {
    out := ""
    for line in StrSplit(body, "`n", "`r") {
        kv := StrSplit(line, "=", , 2)
        if kv.Length = 2 && Trim(kv[1]) != "" && Trim(kv[1]) != "_empty" && !PRSetupKey(section, Trim(kv[1]))
            out .= (out = "" ? "" : "`n") line
    }
    return out
}

PRMerge(section, cur, pre) {
    out := ""
    for line in StrSplit(cur, "`n", "`r") {
        kv := StrSplit(line, "=", , 2)
        if kv.Length = 2 && PRSetupKey(section, Trim(kv[1]))
            out .= (out = "" ? "" : "`n") line
    }
    p := PRFilter(section, pre)
    return out = "" ? p : p = "" ? out : out "`n" p
}

PRSafeName(name) => (n := Trim(RegExReplace(name, '[\\/:*?"<>|\r\n\t]'), " .")) = "OFF" ? "" : n

PRSnapOn(list, name) {
    if Trim(list) = ""
        return true
    for s in StrSplit(list, ",", " `t")
        if s = name
            return true
    return false
}

PRSection(text, sec) {
    if !RegExMatch(text, "ms)^\[\Q" sec "\E\]\R(.*?)(?=^\[|\z)", &m)
        return ""
    return Trim(m[1], "`r`n")
}
PRNamed(text, key) => RegExMatch(PRSection(text, "Presets"), "m)^" key "=([^\r\n]*)", &m) ? Trim(m[1]) : ""

PRUniqueName(name, names) {
    taken(n) {
        for x in names
            if x = n
                return true
        return false
    }
    if !taken(name)
        return name
    k := 2
    while taken(name " (" k ")")
        k++
    return name " (" k ")"
}
