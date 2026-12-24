global SYLists := "i)^(BarOverlay|External|ExternalOn|InvHighlight|MacroKeys)$"

SYOwnKey(sec, key) => sec = "Sync" || sec = "Accounts" || sec = "AntiAfk" || sec = "House" || sec = "Ping" && key ~= "i)^(Gank|Spell)$" || sec = "RLTools" && (key = "Tab" || key = "LagCheck")
SYPlaceKey(sec, key, sub) => sub ? sec = "Pos" || key = "WinX" || key = "WinY"
    : sec = "PanelPos" || sec = "PanelSize" || sec = "RLTools" && key ~= "i)^(Btn[XY]|EdgeAt|Opener\w+[XY])$" || (sec = "EdictChecklist" || sec = "AutoClicker") && key ~= "i)^([XY]|EdgeAt)$"
    || sec = "KillCounter" && key ~= "i)^Box[XY]$" || sec = "MacroPanel" && key = "TabAt" || sec = "MenuMacro" && key = "Button"
    || sec = "GateAutofill" && key ~= "i)^(Title|QuickNow)" || sec = "SpellWatch" && key = "ManaBarXW" || sec = "Cooldowns" && key ~= "i)^Dodge[XY]$" || sec = "Companion" && key ~= "i)^Desk[XY]$"
SYIsPlace(key) => key ~= "^[xy]\d+x\d+\|"

SYIniMap(text, sub, screen) {
    out := Map(), sec := "", whole := false
    out.CaseSense := false
    loop parse text, "`n", "`r" {
        line := Trim(A_LoopField)
        if RegExMatch(line, "^\[(.+)\]$", &m) {
            sec := m[1], whole := !sub && sec ~= SYLists
            if whole && !out.Has("S|" sec "|")
                out["S|" sec "|"] := ""
            continue
        }
        if sec = "" || line = "" || SubStr(line, 1, 1) = ";"
            continue
        if whole {
            k := "S|" sec "|", out[k] .= (out[k] = "" ? "" : "`n") line
            continue
        }
        if !(at := InStr(line, "="))
            continue
        key := Trim(SubStr(line, 1, at - 1)), v := Trim(SubStr(line, at + 1))
        if key = "" || !sub && SYOwnKey(sec, key)
            continue
        k := (SYPlaceKey(sec, key, sub) ? (sub ? "y" : "x") screen : sub ? "a" : "s") "|" sec "|" key
        if !out.Has(k)
            out[k] := v
    }
    return out
}

SYIniSet(text, changes) {
    secs := [{name: "", lines: []}], at := Map()
    at.CaseSense := false
    loop parse RTrim(text, "`r`n"), "`n", "`r" {
        if RegExMatch(Trim(A_LoopField), "^\[(.+)\]$", &m) {
            secs.Push({name: m[1], lines: []})
            if !at.Has(m[1])
                at[m[1]] := secs.Length
        } else
            secs[secs.Length].lines.Push(A_LoopField)
    }
    for k, u in changes {
        p := StrSplit(k, "|", , 3), sec := p[2], key := p[3]
        if !at.Has(sec) {
            if u.d
                continue
            secs.Push({name: sec, lines: []}), at[sec] := secs.Length
        }
        s := secs[at[sec]]
        if p[1] == "S" {
            s.lines := u.d || u.v = "" ? [] : StrSplit(u.v, "`n")
            if u.d
                s.gone := 1
            else
                s.DeleteProp("gone")
            continue
        }
        hit := 0
        for i, line in s.lines
            if !hit && (e := InStr(line, "=")) && Trim(SubStr(line, 1, e - 1)) = key
                hit := i
        if u.d
            hit ? s.lines.RemoveAt(hit) : 0
        else if hit
            s.lines[hit] := key "=" u.v
        else {
            n := s.lines.Length
            while n && Trim(s.lines[n]) = ""
                n--
            s.lines.InsertAt(n + 1, key "=" u.v)
        }
    }
    out := ""
    for s in secs {
        if s.HasOwnProp("gone")
            continue
        if s.name != ""
            out .= "[" s.name "]`r`n"
        for line in s.lines
            out .= line "`r`n"
    }
    return out
}

SYDiff(base, disk, now, screen := "") {
    n := 0, files := 0, lost := []
    for k, v in disk
        if !base.Has(k) || base[k].d || !(base[k].v == v)
            base[k] := {t: SYIsPlace(k) && !base.Has(k) ? 1 : Max(now, base.Has(k) ? base[k].t + 1 : 0), d: 0, v: v}, n++
    for k, u in base
        if !u.d {
            files += SubStr(k, 1, 2) == "f|"
            if !disk.Has(k) && !(SYIsPlace(k) && !InStr(k, screen "|"))
                lost.Push(k)
        }
    gone := 0
    for k in lost
        gone += SubStr(k, 1, 2) == "f|"
    held := gone >= 8 && gone * 2 > files
    for k in lost
        if !(held && SubStr(k, 1, 2) == "f|")
            base[k] := {t: Max(now, base[k].t + 1), d: 1, v: ""}, n++
    return {n: n, held: held}
}

SYNewer(base, others, screen) {
    out := Map()
    out.CaseSense := false
    for units in others
        for k, u in units {
            if SYIsPlace(k) && !InStr(k, screen "|")
                continue
            have := out.Has(k) ? out[k] : base.Has(k) ? base[k] : {t: 0, d: 1, v: ""}
            if u.t > have.t || u.t = have.t && StrCompare(u.d u.v, have.d have.v, true) > 0
                out[k] := u
        }
    return out
}

SYKind(key) {
    p := StrSplit(key, "|", , 3)
    if p[1] == "f"
        return p[2] ~= "i)^features\\(EdictChecklist\\checklists|ArtifactBank\\banks)\\|^data\\|^presets\\[^\\]+\\[^\\]+\.ini$" ? "live" : "start"
    if SYIsPlace(key)
        return "quiet"
    if p[1] == "s" && (p[2] = "KillCounter" || p[2] = "KillsAll")
        return "live"
    return p[2] = "EdictChecklist" || p[2] = "BuildMaker" || p[2] = "BuildQuests" || p[2] = "ArtifactBank" || p[2] = "SignIns" || p[2] = "Tutorial" || p[2] = "MacroPanel" && p[3] = "Tab" ? "quiet" : "start"
}

SYEsc(v) => StrReplace(StrReplace(StrReplace(StrReplace(v, "\", "\\"), "`n", "\n"), "`r", "\r"), "`t", "\t")
SYUnesc(v) {
    if !InStr(v, "\")
        return v
    v := StrReplace(v, "\\", Chr(1))
    return StrReplace(StrReplace(StrReplace(StrReplace(v, "\n", "`n"), "\r", "`r"), "\t", "`t"), Chr(1), "\")
}
SYPack(units) {
    out := "RLTools sync 1`n"
    for k, u in units
        out .= u.t "`t" u.d "`t" SYEsc(k) "`t" SYEsc(u.v) "`n"
    return out "end " units.Count "`n"
}
SYUnpack(text) {
    units := Map(), units.CaseSense := false, whole := false
    loop parse text, "`n", "`r" {
        if A_Index = 1 {
            if A_LoopField != "RLTools sync 1"
                return ""
            continue
        }
        p := StrSplit(A_LoopField, "`t")
        if p.Length = 4 && IsInteger(p[1])
            units[SYUnesc(p[3])] := {t: Integer(p[1]), d: p[2] = "1" ? 1 : 0, v: SYUnesc(p[4])}
        else if A_LoopField = "end " units.Count
            whole := true
    }
    return whole ? units : ""
}

SYOut(text, root, user) => StrReplace(StrReplace(text, root "\", "%RLTOOLS%\", false), user "\", "%USER%\", false)
SYIn(text, root, user) => StrReplace(StrReplace(text, "%RLTOOLS%\", root "\"), "%USER%\", user "\")
