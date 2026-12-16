; ============================================================================
;  PresetLogic - what a preset holds and how it goes back into settings.ini. Pure logic (no files), tested by
;  tests\test_presets.ahk. Kinds (user, 2026-11-30): "global" (everything), "mana" (the mana overlay),
;  "general" (the General Overlay). Setups stay out of presets so switching never loses them.
;    PRSections(kind)              the settings.ini sections a preset of that kind holds
;    PRSetupKey(section, key)      true = a setup key: never saved in a preset, never overwritten by one
;    PRFilter(section, body)       the section's lines without setup keys (what a preset saves)
;    PRMerge(section, cur, pre)    what the section becomes: cur's setup keys + the preset's lines
;    PRSafeName(name)              a name usable as a file name ("" = not usable)
;    PRSnapOn(list, name)          is this spell's snap one you have? list "" = all (comma list, any case)
;    PRNamed(text, key)            the mana / general preset a global profile's text names ([Presets] Mana= / General=)
;    PRSection(text, sec)          one section's lines out of a preset's text ("" = not there)
;    PRUniqueName(name, names)     name, or "name (2)", "name (3)", ... when taken
; ============================================================================

PRSections(kind) {
    switch kind {
        case "mana": return ["ManaOverlay"]
        case "general": return ["BarOverlay"]
        default: return ["RLTools", "Features", "ManaOverlay", "MenuMacro", "Hotkeys", "GateAutofill", "Cooldowns"
            , "SpellWatch", "BarOverlay", "ExternalOn", "Presets", "KillCounter"      ; kill counts per global preset (user)
            , "AutoClicker", "InvHighlight", "SubclassTraining"]                  ; (2026-12-04: the newer features too)
    }
}

PRSetupKey(section, key) {
    if section = "RLTools"
        return key = "BtnX" || key = "BtnY" || key = "Tab"
    if section = "SpellWatch"
        return RegExMatch(key, "i)^(Hotbar_|ManaBar_|ManaBarXW$|Taught_)")
    if section = "AutoClicker"
        return key = "X" || key = "Y"                ; where its button sits, like the RL button
    if section = "Presets"
        return key = "Global"
    if section = "GateAutofill"
        return key = "TitleAt" || key = "TitleSpot" || key = "TitleSpots"                       ; where the Gate box was seen
    if section = "MenuMacro"
        return key = "Button"                        ; a screen box, like the hotbar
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

PRSafeName(name) => Trim(RegExReplace(name, '[\\/:*?"<>|\r\n\t]'), " .")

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
