; ============================================================================
;  Presets  -  the PRESETS tab (RLTools.ahk includes this file right after RLStyle, before every feature).
;  Three kinds (user, 2026-11-30): GLOBAL (everything: overlays, features, settings, which EXTERNAL macros are
;  ON, the snaps you have), MANA OVERLAY and GENERAL OVERLAY. Each: a dropdown of its presets (pick one = load
;  it), SAVE (over the open one), NEW (save as a new name), RENAME, DELETE, EXPORT / IMPORT (a .zip with the
;  preset and every picture it uses, so it works on another PC; older .ini exports still import). The mana
;  presets also show in the mana overlay's CUSTOMIZE panel (same presets, PRZone with a dropdown spot).
;  No limit on how many. Setups (hotbar / mana bar boxes, taught spells, the button's place) are never in a
;  preset (PresetLogic.ahk). Loading restarts RLTools with the preset put into settings.ini first (PRApplyPending
;  runs before any feature reads its settings). The EXTERNAL macro list isn't in presets; which macros are ON is,
;  and it's applied at start and on every switch. Files: presets\<kind>\<Name>.ini, [Presets] in settings.ini.
; ============================================================================
#Include %A_LineFile%\..\PresetLogic.ahk

global PRDir := A_ScriptDir "\presets"
; the global kind is called a PROFILE on screen (user, 2026-12-04); the files stay presets\global\
global PRKinds := [["global", "GLOBAL PROFILES (everything)"], ["mana", "MANA OVERLAY PRESETS"], ["general", "GENERAL OVERLAY PRESETS"]]
PRNoun(kind) => kind = "global" ? "global profile" : kind = "mana" ? "mana overlay preset" : "general overlay preset"
global PRJustLoaded := ""                            ; the kind loaded at this start ("" = a normal start)
; restarting to load a preset: nothing more is saved into the open one on the way out (2026-12-10: an import that
; replaced the open profile had the kill counts from before the import saved over its own as RLTools closed)
global PRLeaving := false
global PRSnapsOpen := false                          ; EDIT on the global preset: the snaps you have
PRApplyPending()

PRFile(kind, name) => PRDir "\" kind "\" name ".ini"
PRActive(kind) => IniRead(RLTINI, "Presets", kind = "global" ? "Global" : kind = "mana" ? "Mana" : "General", "")
PRSetActive(kind, name) => IniWrite(name, RLTINI, "Presets", kind = "global" ? "Global" : kind = "mana" ? "Mana" : "General")

; GLOBAL always has "Default" first (user, 2026-11-30): built in, can't be deleted, renamed or saved over;
; loading it puts every setting back to RLTools' own defaults (all snaps, no EXTERNAL macro ON, ...), keeping
; your setups. MANA has one too (user, 2026-12-04): the default mana overlay.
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

; the current settings into a preset file (a new file each time)
PRSave(kind, name) {
    DirCreate PRDir "\" kind
    final := PRFile(kind, name), f := final ".new"
    try FileDelete f
    FileAppend "; RLTools preset (" kind "): " name "`n", f, "UTF-16"       ; (header kept: older exports import)
    for sec in PRSections(kind) {
        body := ""
        try body := IniRead(RLTINI, sec)
        body := PRFilter(sec, body)
        IniWrite body != "" ? body : "_empty=1", f, sec   ; an empty section is still written: "nothing here" (not
    }                                                ; "made before this section existed", which keeps yours)
    FileMove f, final, 1
    PRSetActive(kind, name)
}

; before an export: what you have right now goes into the open preset (user, 2026-12-08: an export held what was saved
; last, so newer settings were missing). A global profile's mana / general presets too, made if they're gone.
PRSaveOpen(kind) {
    if kind = "global"
        for k in ["mana", "general"]
            if (nm := PRActive(k)) != "" && !PRIsDefault(k, nm)
                PRSave(k, nm)
    if (nm := PRActive(kind)) != "" && !PRIsDefault(kind, nm)
        PRSave(kind, nm)
}

; one section of settings.ini into the open preset (e.g. the Kill Counter's counts; user, 2026-12-01). Not into
; Default (it can't be saved over). Returns whether it saved.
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

; load = remember it, restart; the restart puts it in before anything reads settings.ini
PRLoad(kind, name, saveOpen := true) {
    if !FileExist(PRFile(kind, name)) && !PRIsDefault(kind, name)
        return
    ; the open preset keeps what you changed in it (user, test run 11: save before switching)
    if saveOpen && (cur := PRActive(kind)) != "" && !PRIsDefault(kind, cur) && FileExist(PRFile(kind, cur))
        PRSave(kind, cur)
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
    dflt := PRIsDefault(parts[1], parts[2]), f := PRFile(parts[1], parts[2])
    if !dflt && !FileExist(f)
        return
    for sec in PRSections(parts[1]) {
        cur := "", pre := ""
        try cur := IniRead(RLTINI, sec)
        if !dflt {                                   ; Default: nothing (its macros are all OFF; user, test run 11)
            try pre := IniRead(f, sec)
            catch                                    ; a profile made before this section existed: yours stays
                continue                             ; (2026-12-04: switching would have wiped new features' settings)
        }
        body := PRMerge(sec, cur, pre)
        try IniDelete RLTINI, sec
        if body != ""
            IniWrite body, RLTINI, sec
    }
    PRSetActive(parts[1], parts[2])
    PRJustLoaded := parts[1]
}

; ---- EXTERNAL: which macros are ON ([ExternalOn] On1=path ...), kept as you switch them
PROnList() {
    list := []
    try for line in StrSplit(IniRead(RLTINI, "ExternalOn"), "`n", "`r")
        if (kv := StrSplit(line, "=", , 2)).Length = 2 && kv[2] != ""
            list.Push(kv[2])
    return list
}

; a macro moved into RLTools or renamed there: the ON list follows it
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

; at start: macros that should be ON are started; after a global preset switch the others in the list are closed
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

; ---- the snaps you have (EDIT on the global preset): [SpellWatch] Snaps=Ignis,Gelidus ("" = all)
PRSnaps() => IniRead(RLTINI, "SpellWatch", "Snaps", "")
PRSnapToggle(name) {
    all := [], cur := PRSnaps()
    for key, sp in SWSpells
        if IsObject(sp.snap)
            all.Push(sp.name)
    out := ""
    for nm in all
        if (nm = name) != PRSnapOn(cur, nm)            ; flip this one, keep the others
            out .= (out = "" ? "" : ",") nm
    IniWrite out = "" ? "-" : out, RLTINI, "SpellWatch", "Snaps"   ; "-" = none at all
}

; ---- the tab
PRRender(g, y) {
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
        if kind = "global" && PRSnapsOpen {           ; the snaps you have: only these show in the spell ranges
            RLText(g, "SNAPS YOU HAVE (only these show in the spell ranges; all lit = all):", 24, y, RLTW - 48, 18, 11, RL.gold, 0)
            y += 22, n := 0, cur := PRSnaps()
            for key, sp in SWSpells
                if IsObject(sp.snap) {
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
    return y + 28                                     ; where the tab's content ends (the menu scrolls to it)
}

; (px, py): where the dropdown opens when called from another panel (CUSTOMIZE); else under the PRESETS tab's row
PRZone(z, px := "", py := "") {
    global SWNextLook
    p := StrSplit(z, ":", , 2), act := p[1], kind := p.Length > 1 ? p[2] : ""
    switch act {
        case "pick":
            names := PRList(kind)
            if !names.Length
                return PRTip("No " PRNoun(kind) "s yet: NEW saves the current setup as one.")
            if px = "" {
                WinGetPos &mx, &my, , , RLTMenu
                px := mx + 24, py := my + PRPickY(kind) + 32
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
                PRSetActive(kind, "")
            }
        case "exp":
            if (cur := PRActive(kind)) = "" || !FileExist(PRFile(kind, cur))
                return PRTip("Save one first, then export it.")
            if (f := FileSelect("S16", A_Desktop "\" cur ".zip", "Export " cur " (with its pictures)", "RLTools " PRNoun(kind) " (*.zip)")) != "" {
                f := RegExMatch(f, "i)\.zip$") ? f : f ".zip"
                PRSaveOpen(kind)
                PRTip(PRExportZip(PRFile(kind, cur), f, kind) ? "Exported " cur (kind = "global"
                    ? " with its pictures, its mana / general presets, its inventory items and its moved-in macros." : " with its pictures.") : "Export failed.")
            }
        case "imp":
            if (f := FileSelect(1, A_Desktop, "Import a " PRNoun(kind), "RLTools " PRNoun(kind) " (*.zip; *.ini)")) != "" {
                if RegExMatch(f, "i)\.zip$")
                    return (PRImportZip(kind, f), PRRefresh())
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
        case "edit":
            global PRSnapsOpen := !PRSnapsOpen
        case "snap":
            PRSnapToggle(kind)                       ; kind = the spell's name here
            SWChanged()
    }
    PRRefresh()
}

; redraw what shows presets: the menu, and the mana overlay's CUSTOMIZE panel when it's open
PRRefresh() {
    RLTRenderMenu()
    try if DllCall("IsWindowVisible", "ptr", MOPanel.Hwnd)
        MORenderPanel()
}

; a preset and its pictures into one .zip: every picture path in it is copied in and written as %PRESET%\<file>.
; A global profile also takes along (user, 2026-12-04) the mana / general presets it names ([Presets] Mana= /
; General=: mana\<name>.ini, general\<name>.ini in the zip) and its ON macros that were moved into RLTools
; (macros\<file>.ahk), so importing it adds them as presets / macros too.
PRExportZip(src, zip, kind := "") {
    try text := FileRead(src, "UTF-16")
    catch
        return false
    tmp := A_Temp "\rltools_export_" A_TickCount
    DirCreate tmp
    found := Map(), n := 0
    Pics(text) {                                     ; its picture paths -> %PRESET%\<n>_<file>
        local pos, m, p, pn, pf                      ; (own names: the outer nm must not change)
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
        for it in IHParse(PRSecOf(src, "InvHighlight"))      ; Inventory Highlighting finds items by their pictures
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
    FileAppend Pics(text), tmp "\preset.ini", "UTF-16"
    try FileDelete zip
    ; Windows' own tar.exe makes and opens .zip files (PowerShell's Expand-Archive silently did nothing, 2026-11-30)
    RunWait '"' A_WinDir '\System32\tar.exe" -a -c -f "' zip '" -C "' tmp '" *', , "Hide"
    try DirDelete tmp, 1
    return FileExist(zip) != ""
}

; the name an import goes under. One you already have: asks (user, 2026-12-08) whether to replace it or keep both (the
; import becomes "name (2)"). "" = cancelled.
PRImportName(kind, name) {
    if name = "" || PRIsDefault(kind, name)
        return PRUniqueName(name = "" ? "Imported" : name, PRList(kind))
    if !FileExist(PRFile(kind, name))
        return name
    return PRAskSame(kind, name, true)
}
; Yes = name, No = a free name, Cancel = ""
PRAskSame(kind, name, cancel := false) {
    two := PRUniqueName(name, PRList(kind))
    a := MsgBox("You already have a " PRNoun(kind) " called " name ".`n`nYes: replace it with the imported one`nNo: keep both, the imported one becomes " two
        . (cancel ? "`nCancel: don't import" : ""), "Replace " name "?", (cancel ? "YesNoCancel" : "YesNo") " Icon? 0x40000")
    return a = "Yes" ? name : a = "No" ? two : ""
}
; it's in. If it replaced the open one it's loaded right away: what's open now would be saved over it otherwise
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

; a .zip from PRExportZip: its pictures go to presets\<kind>-pictures\<name>\, the preset points at them. A global
; profile's mana / general presets become presets of their own and its macros go into RLTools' macros folder
; (same name and different: asks before replacing; No = imported beside it under a new name)
PRImportZip(kind, zip) {
    nm := PRSafeName(RegExReplace(zip, "i)^.*\\|\.zip$"))
    dest := PRDir "\" kind "-pictures\" (nm = "" ? "Imported" : nm), n := 2
    base := dest
    while DirExist(dest)                             ; a folder of its own: another preset may use the old pictures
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
    added := []
    if kind = "global" {
        for k in [["mana", "Mana"], ["general", "General"]]
            loop files dest "\" k[1] "\*.ini" {
                sub := StrReplace(FileRead(A_LoopFileFullPath, "UTF-16"), "%PRESET%\", dest "\")
                sn := SubStr(A_LoopFileName, 1, -4), final := PRPutPreset(k[1], sn, sub)
                if final != ""
                    added.Push(final)
                if final != "" && final != sn          ; imported under another name: the profile points at it
                    text := RegExReplace(text, "m)^" k[2] "=\Q" sn "\E(?=\r?$)", k[2] "=" final)
                try FileDelete A_LoopFileFullPath
            }
        ; made by an older RLTools: the profile names a preset that isn't in the .zip. Its settings are in the profile.
        for k in [["mana", "Mana", "ManaOverlay"], ["general", "General", "BarOverlay"]] {
            sn := PRNamed(text, k[2])
            if sn != "" && sn = PRSafeName(sn) && !PRIsDefault(k[1], sn) && !FileExist(PRFile(k[1], sn)) && (body := PRSection(text, k[3])) != "" {
                sub := "; RLTools preset (" k[1] "): " sn "`r`n[" k[3] "]`r`n" StrReplace(body, "%PRESET%\", dest "\") "`r`n"
                if PRPutPreset(k[1], sn, sub) != ""
                    added.Push(sn)
            }
        }
        loop files dest "\inventory\*.png" {                ; items you taught yourself stay yours
            DirCreate IHDir
            try FileCopy A_LoopFileFullPath, IHDir "\", 0
        }
        try DirDelete dest "\inventory", 1
        list := EXList(), changed := false
        loop files dest "\macros\*.ahk" {
            st := PRPutMacro(A_LoopFileFullPath)
            if st != "" && !EXInList(list, st)
                list.Push(st), changed := true
            if st != "" && st != "macros\" A_LoopFileName   ; came in under another name: ON list follows
                text := StrReplace(text, "=macros\" A_LoopFileName, "=" st)
        }
        if changed
            EXSave(list)
        try DirDelete dest "\macros", 1
    }
    DirCreate PRDir "\" kind
    try FileDelete PRFile(kind, nm)
    FileAppend StrReplace(text, "%PRESET%\", dest "\"), PRFile(kind, nm), "UTF-16"
    PRImported(kind, nm, added.Length ? " (and its presets: " PRJoin(added) ")" : "")
}

PRJoin(a) {
    s := ""
    for v in a
        s .= (s = "" ? "" : ", ") v
    return s
}

; a preset that came inside a global profile: added; same name with other settings: asks first (No = beside it
; under a new name). Returns the name it is under now ("" = nothing done).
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
            PRSetActive(kind, "")                    ; replaced the open one: what's open now must not be saved over it
        name := new, f := PRFile(kind, name)
        try FileDelete f
    }
    FileAppend text, f, "UTF-16"
    return name
}

; a macro that came inside a global profile into RLTools' macros folder, the same way; returns its stored path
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
    y := 96 + 24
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
    PRSave(kind, nm), PRTip("Saved the current setup as " nm ".")
    PRRefresh()
}

PRRenamed(kind, old, text) {
    if (nm := PRSafeName(text)) = "" || nm = old || PRIsDefault(kind, nm)
        return
    nm := PRUniqueName(nm, PRList(kind))
    try FileMove PRFile(kind, old), PRFile(kind, nm)
    PRSetActive(kind, nm)
    PRRefresh()
}

PRTip(msg) {
    ToolTip msg
    SetTimer () => ToolTip(), -2500
}
