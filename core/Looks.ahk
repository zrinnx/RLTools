global LKOff := Map("mana", false, "general", false)
LKKey(kind) => kind = "mana" ? "Look|Mana" : "Look|General"
LKIni(kind) => kind = "mana" ? "Mana" : "General"
LKOwn(v, kind) => IsObject(v) ? YAV(v, LKKey(kind)) : ""
LKEveryone(kind) => IniRead(RLTINI, "Looks", LKIni(kind), "")

LKSoon() => SetTimer(RLTP(LKNow), -300)
LKEditing() {
    if MOEditing || BOEditing || OBEdOpen()
        return true
    for p in [IsSet(MOPanel) ? MOPanel : 0, IsSet(BOPanel) ? BOPanel : 0]
        try if IsObject(p) && DllCall("IsWindowVisible", "ptr", p.Hwnd)
            return true
    return false
}
LKNow() {
    if PRLeaving || RLTPreviewFile != ""
        return
    a := YACur(), v := IsObject(a) ? a.v : ""
    for kind in ["mana", "general"] {
        own := LKOwn(v, kind), off := own = "OFF"
        if own != "" && !off && !PRIsDefault(kind, own) && !FileExist(PRFile(kind, own))
            own := ""
        want := off ? PRActive(kind) : own != "" ? own : LKEveryone(kind)
        if (off != LKOff[kind] || want != "" && want != PRActive(kind)) && LKEditing() {
            SetTimer RLTP(LKNow), -2000
            return
        }
        if want != "" && want != PRActive(kind)
            LKPut(kind, want, own != "")
        else if own = "" && want != ""
            LKForget(kind)
        LKHide(kind, off)
    }
}
LKForget(kind) {
    try IniDelete RLTINI, "Looks", LKIni(kind)
}
LKPut(kind, name, isOwn) {
    cur := PRActive(kind)
    if isOwn && LKEveryone(kind) = "" {
        live := ""
        try live := IniRead(RLTINI, PRSections(kind)[1])
        if cur = "" || PRIsDefault(kind, cur) && PRFilter(PRSections(kind)[1], live) != ""
            PRSave(kind, cur := PRUniqueName("Everyone's", PRList(kind)))
        IniWrite cur, RLTINI, "Looks", LKIni(kind)
    }
    if cur != "" && !PRIsDefault(kind, cur) && FileExist(PRFile(kind, cur))
        PRSave(kind, cur)
    if !PRPutIn(kind, name)
        return
    kind = "mana" ? MOReread() : BOReread()
    if !isOwn
        LKForget(kind)
    if RLTMenuOpen()
        RLTRenderMenu()
}
LKHide(kind, off) {
    if off = LKOff[kind]
        return
    if off {
        if !(kind = "mana" ? MOEnabled : BOEnabled)
            return
        kind = "mana" ? MOOff() : BOOff()
    } else if !(kind = "mana" ? MOEnabled : BOEnabled) && IniRead(RLTINI, "Features", kind = "mana" ? "ManaOverlay" : "BarOverlay", 0) = 1
        kind = "mana" ? MOOn() : BOOn()
    LKOff[kind] := off
    RLTRunSync()
    if RLTMenuOpen()
        RLTRenderMenu()
}

LKPicked(kind, name) {
    if kind = "global" {
        LKForget("mana"), LKForget("general")
        return
    }
    a := YACur(), own := IsObject(a) ? LKOwn(a.v, kind) : ""
    if own != "" && own != "OFF" && own != name
        YAChange(a.id, (v) => v[LKKey(kind)] := name)
    else if own = "" && LKEveryone(kind) != ""
        IniWrite name, RLTINI, "Looks", LKIni(kind)
}
LKNamed(kind, old, new) {
    if kind = "global"
        return
    for a in YAAll()
        if YAV(a.v, LKKey(kind)) = old
            YAChange(a.id, (v) => YASet(v, LKKey(kind), new))
    if LKEveryone(kind) = old
        new = "" ? LKForget(kind) : IniWrite(new, RLTINI, "Looks", LKIni(kind))
    LKSoon()
}
LKForProfile(sec, body) {
    for kind in ["mana", "general"] {
        nm := LKEveryone(kind)
        if nm = "" || nm = PRActive(kind) || !PRIsDefault(kind, nm) && !FileExist(PRFile(kind, nm))
            continue
        if sec = PRSections(kind)[1] {
            body := ""
            if !PRIsDefault(kind, nm)
                try body := IniRead(PRFile(kind, nm), sec)
        } else if sec = "Presets"
            body := Trim(RegExReplace(body, "m)^" LKIni(kind) "=.*$\R?"), "`r`n"), body .= (body = "" ? "" : "`n") LKIni(kind) "=" nm
    }
    return body
}
LKSays(v, kind) => (o := LKOwn(v, kind)) = "" ? "same" : o = "OFF" ? "off" : o
LKMenu(id, kind, x, y) {
    v := YAGet(id).v, names := ["LIKE EVERYONE", "OFF ON THIS ACCOUNT"]
    for nm in PRList(kind)
        names.Push(nm)
    names.Push("+ A COPY OF WHAT'S OPEN NOW")
    cur := LKOwn(v, kind)
    RLTDropdown(names, x, y, 240, Pick, cur = "" ? names[1] : cur = "OFF" ? names[2] : cur)
    Put(nm) => (YAChange(id, (v) => YASet(v, LKKey(kind), nm)), LKSoon())
    Copy(text) {
        if (nm := PRSafeName(text)) = ""
            return
        nm := PRUniqueName(nm, PRList(kind)), was := PRActive(kind)
        PRSave(kind, nm), PRSetActive(kind, was), Put(nm)
        PRTip(nm " is this account's now. Change the overlay while you're on it: the others keep theirs.")
    }
    Pick(t) {
        if t = names[1]
            Put("")
        else if t = names[2]
            Put("OFF")
        else if t = names[names.Length]
            RLTAsk("Name it", YAName(v), Copy, x, y, 220)
        else
            Put(t)
    }
}
