#Include %A_LineFile%\..\PresetLogic.ahk

global PRDir := A_ScriptDir "\presets"
global PRKinds := [["global", "GLOBAL PROFILES (everything)"], ["mana", "MANA OVERLAY PRESETS"], ["general", "GENERAL OVERLAY PRESETS"]]
PRNoun(kind) => kind = "global" ? "global profile" : kind = "mana" ? "mana overlay preset" : "general overlay preset"
global PRJustLoaded := ""
global PRLeaving := false
global PRSnapsOpen := false
PRApplyPending()

PRFile(kind, name) => PRDir "\" kind "\" name ".ini"
PRActive(kind) => IniRead(RLTINI, "Presets", kind = "global" ? "Global" : kind = "mana" ? "Mana" : "General", "")
PRSetActive(kind, name) => IniWrite(name, RLTINI, "Presets", kind = "global" ? "Global" : kind = "mana" ? "Mana" : "General")

PRIsDefault(kind, name) => (kind = "global" || kind = "mana") && name = "Default"

PRList(kind) {
    names := ""
    loop files PRDir "\" kind "\*.ini"
        if !PRIsDefault(kind, nm := SubStr(A_LoopFileName, 1, -4))
            names .= nm "`n"
    list := names = "" ? [] : StrSplit(Sort(RTrim(names, "`n"), "CL"), "`n")
    if kind = "global" || kind = "mana"
        list.InsertAt(1, "Default")
    return list
}

PRSave(kind, name) {
    DirCreate PRDir "\" kind
    final := PRFile(kind, name), f := final ".new"
    try FileDelete f
    FileAppend "; RLTools preset (" kind "): " name "`n", f, "UTF-16"
    for sec in PRSections(kind) {
        body := ""
        try body := IniRead(RLTINI, sec)
        if kind = "global"
            body := LKForProfile(sec, body)
        body := PRFilter(sec, body)
        IniWrite body != "" ? body : "_empty=1", f, sec
    }
    if kind = "general" && FileExist(final)
        try if (cp := IniRead(final, "Companion")) != ""
            IniWrite cp, f, "Companion"
    FileMove f, final, 1
    PRSetActive(kind, name)
}

PRSaveOpen(kind) {
    if kind = "global"
        for k in ["mana", "general"]
            if (nm := PRActive(k)) != "" && !PRIsDefault(k, nm)
                PRSave(k, nm)
    if (nm := PRActive(kind)) != "" && !PRIsDefault(kind, nm)
        PRSave(kind, nm)
}

PRSaveSection(kind, sec) {
    name := PRActive(kind)
    if name = "" || PRIsDefault(kind, name) || !FileExist(f := PRFile(kind, name))
        return false
    body := ""
    try body := IniRead(RLTINI, sec)
    body := PRFilter(sec, body)
    try IniDelete f, sec
    IniWrite body != "" ? body : "_empty=1", f, sec
    return true
}

PRSaveLooks() {
    for k in ["mana", "general"]
        if (nm := PRActive(k)) != "" && !PRIsDefault(k, nm) && FileExist(PRFile(k, nm))
            PRSave(k, nm)
}
PRLoad(kind, name, saveOpen := true) {
    if !FileExist(PRFile(kind, name)) && !PRIsDefault(kind, name)
        return
    if saveOpen && kind = "global"
        PRSaveLooks()
    if saveOpen && (cur := PRActive(kind)) != "" && !PRIsDefault(kind, cur) && FileExist(PRFile(kind, cur))
        PRSave(kind, cur)
    LKPicked(kind, name)
    try FileDelete PRDir "\_load.txt"
    DirCreate PRDir
    FileAppend kind "|" name, PRDir "\_load.txt", "UTF-8"
    global PRLeaving := true
    Reload
}

PRApplyPending() {
    global PRJustLoaded
    pend := PRDir "\_load.txt"
    if !FileExist(pend)
        return
    parts := StrSplit(FileRead(pend, "UTF-8"), "|", , 2)
    try FileDelete pend
    if parts.Length != 2
        return
    if PRPutIn(parts[1], parts[2])
        PRJustLoaded := parts[1]
}
PRPutIn(kind, name) {
    dflt := PRIsDefault(kind, name), f := PRFile(kind, name)
    if !dflt && !FileExist(f)
        return false
    for sec in PRSections(kind) {
        cur := "", pre := ""
        try cur := IniRead(RLTINI, sec)
        if !dflt {
            try pre := IniRead(f, sec)
            catch
                continue
        }
        body := PRMerge(sec, cur, pre)
        try IniDelete RLTINI, sec
        if body != ""
            IniWrite body, RLTINI, sec
    }
    PRSetActive(kind, name)
    if kind = "general" && !dflt
        CPFromPreset(f)
    return true
}

PROnList() {
    list := []
    try for line in StrSplit(IniRead(RLTINI, "ExternalOn"), "`n", "`r")
        if (kv := StrSplit(line, "=", , 2)).Length = 2 && kv[2] != ""
            list.Push(kv[2])
    return list
}

PRRenameMacro(old, new) {
    list := PROnList(), hit := false
    for i, p in list
        if p = old
            list[i] := new, hit := true
    if !hit
        return
    try IniDelete RLTINI, "ExternalOn"
    for i, p in list
        IniWrite p, RLTINI, "ExternalOn", "On" i
}

PRRecordMacro(path, on) {
    list := PROnList(), out := []
    for p in list
        if p != path
            out.Push(p)
    if on
        out.Push(path)
    try IniDelete RLTINI, "ExternalOn"
    for i, p in out
        IniWrite p, RLTINI, "ExternalOn", "On" i
}

PRApplyMacros() {
    on := PROnList(), titles := EXTitles()
    for e in EXList() {
        want := false, path := EXPathOf(e)
        for p in on
            want := want || p = EXStored(e) || p = path
        if want && !EXRunning(path, titles) && FileExist(path)
            EXStart(path)
        else if !want && PRJustLoaded = "global" && EXRunning(path, titles)
            EXStop(path)
    }
}

PRSnapsOf(v) => (s := YAV(v, "Spells|Snaps")) != "" ? s : IniRead(RLTINI, "SpellWatch", "Snaps", "")
PRSnaps() => IsObject(a := YACur()) ? PRSnapsOf(a.v) : IniRead(RLTINI, "SpellWatch", "Snaps", "")
PRSnapNext(cur, name) {
    out := ""
    for key, sp in SWSpells
        if IsObject(sp.snap) && !sp.cls && (sp.name = name) != (cur != "-" && PRSnapOn(cur, sp.name))
            out .= (out = "" ? "" : ",") sp.name
    return out = "" ? "-" : out
}
PRSnapToggle(name, id := "") {
    id := id != "" ? id : YACurId
    if id != "" && IsObject(YAGet(id))
        return YAChange(id, (v) => v["Spells|Snaps"] := PRSnapNext(PRSnapsOf(v), name))
    IniWrite PRSnapNext(PRSnaps(), name), RLTINI, "SpellWatch", "Snaps"
}

global PRTopH := 92
PRRender(g, y) {
    RLHeader(g, "EVERYTHING", 22, y, RLTW - 44)
    for b in [["expall", "EXPORT EVERYTHING", 24, 190], ["impany", "IMPORT ANYTHING", 222, 170]] {
        z := "pr:" b[1]
        RLTZones[z] := [b[3], y + 24, b[4], 30], RLBox(g, b[3], y + 24, b[4], 30, RLTHz = z ? "hover" : "normal")
        RLText(g, b[2], b[3], y + 24, b[4], 30, 12, RL.ink)
    }
    RLTextFit(g, "One .zip with all of it: profiles, presets, pictures, macros, checklists, artifact bank, kills.", 24, y + 57, RLTW - 48, 18, 11, RL.disText, 0)
    y += PRTopH
    for k in PRKinds {
        kind := k[1], cur := PRActive(kind)
        RLHeader(g, k[2], 22, y, RLTW - 44)
        y += 24
        RLTZones["pr:pick:" kind] := [24, y, 200, 32]
        RLBox(g, 24, y, 200, 32, RLTHz = "pr:pick:" kind ? "hover" : "input")
        RLText(g, cur = "" ? (kind = "global" ? "Default" : "(none picked)") : cur, 34, y, 164, 32, 13, RL.ink, 0)
        RLPixelArt(g, ["X.....X", "XX...XX", ".XX.XX.", "..XXX..", "...X..."], 202, y + 11, 2, Map("X", RL.ink))
        x := 232
        for b in [["save", "SAVE", 64], ["new", "NEW", 56], ["ren", "RENAME", 78], ["del", "DELETE", 72]] {
            z := "pr:" b[1] ":" kind
            RLTZones[z] := [x, y + 2, b[3], 28], RLBox(g, x, y + 2, b[3], 28, RLTHz = z ? "hover" : "normal")
            RLText(g, b[2], x, y + 2, b[3], 28, 12, RL.ink), x += b[3] + 6
        }
        y += 38, x := 24
        btns := [["exp", "EXPORT", 80], ["imp", "IMPORT", 80]]
        if kind = "global"
            btns.Push(["edit", PRSnapsOpen ? "DONE" : "EDIT: SNAPS", 112])
        for b in btns {
            z := "pr:" b[1] ":" kind
            RLTZones[z] := [x, y, b[3], 28], RLBox(g, x, y, b[3], 28, b[1] = "edit" && PRSnapsOpen ? "selected" : RLTHz = z ? "hover" : "normal")
            RLText(g, b[2], x, y, b[3], 28, 12, RL.ink), x += b[3] + 6
        }
        if kind = "global"
            RLText(g, "EXPORT saves first, then packs it all.", x + 4, y, RLTW - x - 30, 28, 11, RL.disText, 0)
        y += 40
        if kind = "global" && PRSnapsOpen {
            RLTextFit(g, "SNAPS YOU HAVE" (IsObject(a := YACur()) ? " ON " StrUpper(YAName(a.v)) " (each account its own: ACCOUNTS > SNAPS)" : "") ": only these show in the spell ranges", 24, y, RLTW - 48, 18, 11, RL.gold, 0, 8)
            y += 22, n := 0, cur := PRSnaps()
            for key, sp in SWSpells
                if IsObject(sp.snap) && !sp.cls {
                    bx := 24 + Mod(n, 4) * 130, by := y + (n // 4) * 30, n++
                    on := cur != "-" && PRSnapOn(cur, sp.name)
                    RLTZones["pr:snap:" sp.name] := [bx, by, 124, 26]
                    RLBox(g, bx, by, 124, 26, on ? "selected" : "normal")
                    RLText(g, sp.name, bx, by, 124, 26, 11, RL.ink)
                }
            y += Ceil(n / 4) * 30 + 8
        }
    }
    RLText(g, "Picking one saves the open one, then restarts RLTools with the new one.", 24, y, RLTW - 48, 20, 11, RL.disText, 0)
    return y + 28
}

PRZone(z, px := "", py := "") {
    global SWNextLook
    p := StrSplit(z, ":", , 2), act := p[1], kind := p.Length > 1 ? p[2] : ""
    switch act {
        case "expall": return UPBackup()
        case "impany": return SHImportPick()
        case "pick":
            names := PRList(kind)
            if !names.Length
                return PRTip("No " PRNoun(kind) "s yet: NEW saves the current setup as one.")
            if px = "" {
                WinGetPos &mx, &my, , , RLTMenu
                if !RLTZones.Has("pr:pick:" kind)
                    return
                at := RLTZones["pr:pick:" kind], px := mx + at[1], py := my + at[2] + at[4]
            }
            RLTDropdown(names, px, py, 200, (nm) => PRLoad(kind, nm), PRActive(kind))
        case "save":
            cur := PRActive(kind)
            if PRIsDefault(kind, cur)
                return PRTip("Default can't be changed: NEW saves your setup as your own.")
            if cur = "" || !FileExist(PRFile(kind, cur))
                return PRZone("new:" kind)
            PRSave(kind, cur), PRTip("Saved " cur ".")
        case "new":
            RLTAsk("Name the new " PRNoun(kind), "", PRNewNamed.Bind(kind))
        case "ren":
            if (cur := PRActive(kind)) = "" || PRIsDefault(kind, cur)
                return PRTip(cur = "" ? "Nothing to rename yet." : "Default can't be renamed.")
            RLTAsk("Rename " cur, cur, PRRenamed.Bind(kind, cur))
        case "del":
            if PRIsDefault(kind, PRActive(kind))
                return PRTip("Default can't be deleted.")
            if (cur := PRActive(kind)) = "" || !FileExist(PRFile(kind, cur))
                return PRTip("Nothing to delete.")
            if MsgBox("Delete the " PRNoun(kind) " " cur "? This can't be undone.", "RLTools", "YesNo Icon! 0x40000") = "Yes" {
                try FileDelete PRFile(kind, cur)
                PRSetActive(kind, ""), LKNamed(kind, cur, "")
            }
        case "exp":
            if (cur := PRActive(kind)) = "" || !FileExist(PRFile(kind, cur))
                return PRTip("Save one first (NEW), then export it.")
            if kind = "global" && px = "" {
                PSMouse &mx, &my
                return RLTDropdown(["FOR ME: ALSO CHECKLISTS, BANK, KILLS", "TO SHARE: ONLY THE PROFILE"], mx, my, 320, (it) => PRZone("exp:global", InStr(it, "FOR ME") ? 1 : 0))
            }
            if (f := FileSelect("S16", A_Desktop "\" cur ".zip", "Export " cur " (with its pictures)", "RLTools " PRNoun(kind) " (*.zip)")) != "" {
                f := RegExMatch(f, "i)\.zip$") ? f : f ".zip"
                PRSaveOpen(kind)
                PRTip(PRExportZip(PRFile(kind, cur), f, kind, kind = "global" && px = 1) ? "Exported " cur (kind = "global"
                    ? " with its pictures, its mana / general presets, its inventory items and its moved-in macros" (px = 1 ? ", your checklists, artifact bank and kills." : ".") : " with its pictures.") : "Export failed.")
            }
        case "imp":
            if (f := FileSelect(1, A_Desktop, "Import a " PRNoun(kind), "RLTools " PRNoun(kind) " (*.zip; *.ini)")) != "" {
                if RegExMatch(f, "i)\.zip$")
                    return (PRImportZip(kind, f), PRRefresh())
                return (PRImportIni(kind, f), PRRefresh())
            }
        case "edit":
            global PRSnapsOpen := !PRSnapsOpen
        case "snap":
            PRSnapToggle(kind)
            SWChanged()
    }
    PRRefresh()
}

PRImportIni(kind, f) {
    head := ""
    try head := FileRead(f)
    if !InStr(SubStr(head, 1, 200), "RLTools preset (" kind ")")
        return PRTip("That isn't a " PRNoun(kind) " (export it from this row).")
    DirCreate PRDir "\" kind
    nm := PRSafeName(RegExReplace(f, "i)^.*\\|\.ini$"))
    if (nm := PRImportName(kind, nm)) = ""
        return
    FileCopy f, PRFile(kind, nm), 1
    PRImported(kind, nm)
}

PRRefresh() {
    RLTRenderMenu()
    try if DllCall("IsWindowVisible", "ptr", MOPanel.Hwnd)
        MORenderPanel()
}

PRExportZip(src, zip, kind := "", mine := false) {
    try text := FileRead(src, "UTF-16")
    catch
        return false
    tmp := A_Temp "\rltools_export_" A_TickCount
    DirCreate tmp
    found := Map(), n := 0
    Pics(text) {
        local pos, m, p, pn, pf
        pos := 1
        while pos := RegExMatch(text, "i)[A-Z]:\\[^;|=\r\n]*?\.(png|gif|jpe?g|bmp)", &m, pos) {
            p := m[0], pos += m.Len
            if found.Has(p) || !FileExist(p)
                continue
            pn := ++n "_" RegExReplace(p, "^.*\\")
            try FileCopy p, tmp "\" pn, 1
            found[p] := pn
        }
        for p, pf in found
            text := StrReplace(text, p, "%PRESET%\" pf)
        return text
    }
    if kind = "global" {
        for k in [["mana", "Mana"], ["general", "General"]] {
            nm := ""
            try nm := IniRead(src, "Presets", k[2], "")
            if nm != "" && !PRIsDefault(k[1], nm) && FileExist(PRFile(k[1], nm)) {
                DirCreate tmp "\" k[1]
                FileAppend Pics(FileRead(PRFile(k[1], nm), "UTF-16")), tmp "\" k[1] "\" nm ".ini", "UTF-16"
            }
        }
        for it in IHParse(PRSecOf(src, "InvHighlight"))
            for pf in [it.name ".png", it.name ".card.png"]
                if FileExist(IHDir "\" pf) {
                    DirCreate tmp "\inventory"
                    try FileCopy IHDir "\" pf, tmp "\inventory\", 1
                }
        for line in StrSplit(PRSecOf(src, "ExternalOn"), "`n", "`r")
            if (kv := StrSplit(line, "=", , 2)).Length = 2 && EXInside(kv[2]) && FileExist(EXResolve(kv[2], EXDir)) {
                DirCreate tmp "\macros"
                try FileCopy EXResolve(kv[2], EXDir), tmp "\macros\", 1
            }
    }
    if mine
        SHPack(tmp)
    FileAppend Pics(text), tmp "\preset.ini", "UTF-16"
    try FileDelete zip
    RunWait '"' A_WinDir '\System32\tar.exe" -a -c -f "' zip '" -C "' tmp '" *', , "Hide"
    try DirDelete tmp, 1
    return FileExist(zip) != ""
}

PRImportName(kind, name) {
    if name = "" || PRIsDefault(kind, name)
        return PRUniqueName(name = "" ? "Imported" : name, PRList(kind))
    if !FileExist(PRFile(kind, name))
        return name
    return PRAskSame(kind, name, true)
}
PRAskSame(kind, name, cancel := false) {
    two := PRUniqueName(name, PRList(kind))
    a := MsgBox("You already have a " PRNoun(kind) " called " name ".`n`nYes: replace it with the imported one`nNo: keep both, the imported one becomes " two
        . (cancel ? "`nCancel: don't import" : ""), "Replace " name "?", (cancel ? "YesNoCancel" : "YesNo") " Icon? 0x40000")
    return a = "Yes" ? name : a = "No" ? two : ""
}
PRImported(kind, nm, more := "") {
    if PRActive(kind) = nm {
        PRTip("Replaced " nm more ". Loading it...")
        return SetTimer(() => PRLoad(kind, nm, false), -900)
    }
    PRTip("Imported as " nm more ". Pick it in the list to load it.")
}

PRSecOf(file, sec) {
    try return IniRead(file, sec)
    return ""
}

PRImportZip(kind, zip) {
    nm := PRSafeName(RegExReplace(zip, "i)^.*\\|\.zip$"))
    dest := PRDir "\" kind "-pictures\" (nm = "" ? "Imported" : nm), n := 2
    base := dest
    while DirExist(dest)
        dest := base " (" n++ ")"
    DirCreate dest
    RunWait '"' A_WinDir '\System32\tar.exe" -x -f "' zip '" -C "' dest '"', , "Hide"
    text := ""
    try text := FileRead(dest "\preset.ini", "UTF-16")
    if !InStr(SubStr(text, 1, 200), "RLTools preset (" kind ")") {
        try DirDelete dest, 1
        return PRTip("That isn't a " PRNoun(kind) " (export it from a " PRNoun(kind) " row).")
    }
    if (nm := PRImportName(kind, nm)) = "" {
        try DirDelete dest, 1
        return
    }
    try FileDelete dest "\preset.ini"
    added := [], came := ""
    if kind = "global" {
        for k in [["mana", "Mana"], ["general", "General"]]
            loop files dest "\" k[1] "\*.ini" {
                sub := StrReplace(FileRead(A_LoopFileFullPath, "UTF-16"), "%PRESET%\", dest "\")
                sn := SubStr(A_LoopFileName, 1, -4), final := PRPutPreset(k[1], sn, sub)
                if final != ""
                    added.Push(final)
                if final != "" && final != sn
                    text := RegExReplace(text, "m)^" k[2] "=\Q" sn "\E(?=\r?$)", k[2] "=" final)
                try FileDelete A_LoopFileFullPath
            }
        for k in [["mana", "Mana", "ManaOverlay"], ["general", "General", "BarOverlay"]] {
            sn := PRNamed(text, k[2])
            if sn != "" && sn = PRSafeName(sn) && !PRIsDefault(k[1], sn) && !FileExist(PRFile(k[1], sn)) && (body := PRSection(text, k[3])) != "" {
                sub := "; RLTools preset (" k[1] "): " sn "`r`n[" k[3] "]`r`n" StrReplace(body, "%PRESET%\", dest "\") "`r`n"
                if PRPutPreset(k[1], sn, sub) != ""
                    added.Push(sn)
            }
        }
        loop files dest "\inventory\*.png" {
            DirCreate IHDir
            try FileCopy A_LoopFileFullPath, IHDir "\", 0
        }
        try DirDelete dest "\inventory", 1
        list := EXList(), changed := false
        loop files dest "\macros\*.ahk" {
            st := PRPutMacro(A_LoopFileFullPath)
            if st != "" && !EXInList(list, st)
                list.Push(st), changed := true
            if st != "" && st != "macros\" A_LoopFileName
                text := StrReplace(text, "=macros\" A_LoopFileName, "=" st)
        }
        if changed
            EXSave(list)
        try DirDelete dest "\macros", 1
        came := SHUnpack(dest)
    }
    DirCreate PRDir "\" kind
    try FileDelete PRFile(kind, nm)
    FileAppend StrReplace(text, "%PRESET%\", dest "\"), PRFile(kind, nm), "UTF-16"
    PRImported(kind, nm, (added.Length ? " (and its presets: " PRJoin(added) ")" : "") (came = "" ? "" : " (" came ")"))
}

PRJoin(a) {
    s := ""
    for v in a
        s .= (s = "" ? "" : ", ") v
    return s
}

PRPutPreset(kind, name, text) {
    name := PRSafeName(name)
    if name = "" || PRIsDefault(kind, name)
        return ""
    f := PRFile(kind, name)
    DirCreate PRDir "\" kind
    if FileExist(f) {
        if FileRead(f, "UTF-16") == text
            return name
        if (new := PRAskSame(kind, name)) = name && PRActive(kind) = name
            PRSetActive(kind, "")
        name := new, f := PRFile(kind, name)
        try FileDelete f
    }
    FileAppend text, f, "UTF-16"
    return name
}

PRPutMacro(src) {
    DirCreate EXMacroDir
    nm := RegExReplace(src, "^.*\\"), dst := EXMacroDir "\" nm
    if FileExist(dst) {
        if FileRead(dst, "RAW").Size = FileRead(src, "RAW").Size && FileRead(dst) == FileRead(src)
            return "macros\" nm
        if MsgBox("You already have a macro called " nm ".`nReplace it with the imported one?`n`n(No keeps yours and adds the imported one under a new name.)"
            , "RLTools import", "YesNo Icon? 0x40000") != "Yes"
            nm := EXFreeName(RegExReplace(nm, "i)\.ahk$")) ".ahk", dst := EXMacroDir "\" nm
        else if EXRunning(dst, EXTitles())
            EXStop(dst), Sleep(500)
    }
    try FileCopy src, dst, 1
    catch
        return ""
    return "macros\" nm
}

PRPickY(kind) {
    y := 96 + PRTopH + 24
    for k in PRKinds {
        if k[1] = kind
            return y
        y += 24 + 38 + 40 + (k[1] = "global" && PRSnapsOpen ? 22 + PRSnapRows() * 30 + 8 : 0)
    }
    return y
}

PRSnapRows() {
    n := 0
    for key, sp in SWSpells
        n += IsObject(sp.snap)
    return Ceil(n / 4)
}

PRNewNamed(kind, text) {
    if (nm := PRSafeName(text)) = "" || PRIsDefault(kind, nm)
        return PRTip("That name can't be used.")
    nm := PRUniqueName(nm, PRList(kind))
    PRSave(kind, nm), LKPicked(kind, nm), PRTip("Saved the current setup as " nm ".")
    PRRefresh()
}

PRRenamed(kind, old, text) {
    if (nm := PRSafeName(text)) = "" || nm = old || PRIsDefault(kind, nm)
        return
    nm := PRUniqueName(nm, PRList(kind))
    try FileMove PRFile(kind, old), PRFile(kind, nm)
    catch
        return PRTip("That didn't work: its file is in use. Try again in a moment.")
    if kind = "global"
        YAProfileNamed(old, nm)
    PRSetActive(kind, nm), LKNamed(kind, old, nm)
    PRRefresh()
}

PRTip(msg) {
    ToolTip msg
    SetTimer () => ToolTip(), -2500
}
