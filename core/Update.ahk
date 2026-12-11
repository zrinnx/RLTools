; ============================================================================
;  Update  -  Settings > UPDATES & DISCORD (user, 2026-12-01). RLTools.ahk includes this file.
;    UPDATE: pick the new RLTools download (the .zip, or RLTools.ahk in its unzipped folder). Every file of it
;    replaces this RLTools' own, except the user's (UpdateLogic.ahk: settings, presets, overlay pictures, taught
;    items, checklists), which are only added when missing. Then RLTools restarts as the new version.
;    DISCORD: opens the RLTools Discord (suggestions, news of updates).
;    EXPORT ALL (2026-12-04): every asset, preset, profile and moved-in macro into one backup .zip. UPDATE with
;    that .zip on another PC adds them: same name = replaced after asking, everything else there is kept.
;    Online (2026-12-04): with UPRepo set, UPDATE can check GitHub's latest release, and AUTO-UPDATE (Settings >
;    Options) checks at start and asks before updating.
;    The three also sit as small icons next to the menu's RLTOOLS title (UPHeadIcons).
; ============================================================================
#Include %A_LineFile%\..\UpdateLogic.ahk

global UPDiscordLink := "https://discord.gg/pZY9vdrXD"
global UPRepo := "zrinnx/RLTools"                    ; the GitHub repo with the public releases (user, 2026-12-04)
global UPAuto := IniRead(RLTINI, "RLTools", "AutoUpdate", 0) = 1
UPGetAuto() => UPAuto
UPSetAuto(on) {
    global UPAuto := on
    IniWrite on ? 1 : 0, RLTINI, "RLTools", "AutoUpdate"
    if on
        SetTimer RLTP(UPAutoCheck), -1000
}
if UPAuto && !(A_Args.Length && A_Args[1] = "--preview")
    SetTimer RLTP(UPAutoCheck), -8000                      ; a little after start, once
global UPIcons := Map(
    "upd", ["...KK...", "...KK...", "...KK...", ".KKKKKK.", "..KKKK..", "...KK...", "K......K", "KKKKKKKK"],
    "backup", ["..CCCCCC..", ".CDDDDDDC.", "CDDDDDDDDC", "CCCCGGCCCC", "CDDDGGDDDC", "CDDDDDDDDC", "CDDDDDDDDC", "CCCCCCCCCC"],
    "help", ["..KKKK..", ".KK..KK.", ".....KK.", "....KK..", "...KK...", "...KK...", "........", "...KK..."])
global UPIconTips := Map("hd:upd", "UPDATE RLTOOLS", "hd:discord", "RLTOOLS DISCORD", "hd:backup", "EXPORT EVERYTHING (BACKUP)", "hd:help", "HELP & TUTORIAL")

; the small icon buttons next to the menu's title; the hovered one's name is written beside them
UPHeadIcons(g, x, y, hz) {
    for z in ["upd", "discord", "backup", "help"] {          ; zones "hd:..." (the menu keeps them: above the scrolled part)
        RLTZones["hd:" z] := [x, y, 28, 26]
        RLBox(g, x, y, 28, 26, hz = "hd:" z ? "hover" : "normal")
        UPIcon(g, z, x, y, 28, 26)
        x += 32
    }
    if UPIconTips.Has(hz)
        RLText(g, UPIconTips[hz], x + 4, y, 240, 26, 11, RL.gold, 0)
}

UPIcon(g, z, x, y, w, h) {
    if z = "discord"
        return RLPixelArt(g, UPDiscordIcon, x + (w - 16) // 2, y + (h - 10) // 2, 1, Map("B", 0xFF5865F2, "W", 0xFFFFFFFF))
    art := UPIcons[z]
    RLPixelArt(g, art, x + (w - StrLen(art[1]) * 2) // 2, y + (h - art.Length * 2) // 2, 2
        , Map("K", RL.ink, "C", 0xFF6B4A2B, "D", 0xFFA0703C, "G", 0xFFFFD34D))
}
global UPDiscordIcon := ["..BBBB....BBBB..", ".BBBBBBBBBBBBBB.", ".BBBBBBBBBBBBBB.", "BBBBBBBBBBBBBBBB", "BBBBWWBBBBWWBBBB"
    , "BBBWWWWBBWWWWBBB", "BBBBWWBBBBWWBBBB", "BBBBBBBBBBBBBBBB", ".BBBBBBBBBBBBBB.", "..BBB......BBB.."]

UPDiscord() {
    try Run UPDiscordLink
}

; the Settings section (returns the height it used)
UPRender(g, y, w, hz) {
    RLHeader(g, "UPDATES & DISCORD", 22, y, w - 44)
    y += 24
    RLBox(g, 16, y, w - 32, 96)
    RLText(g, "RLTools version " RLTVersion, 30, y + 8, 260, 28, 15, RL.ink, 0)
    RLText(g, "To update: download the new RLTools .zip, click UPDATE and pick it.", 30, y + 44, w - 60, 18, 11, RL.disText, 0)
    RLText(g, "Your settings, presets, overlays, taught items and checklists stay.", 30, y + 62, w - 60, 18, 11, RL.disText, 0)
    dx := w - 32 - 56, ux := dx - 92
    RLTZones["backup"] := [ux - 124, y + 10, 116, 28]
    RLBox(g, ux - 124, y + 10, 116, 28, hz = "backup" ? "hover" : "normal")
    RLText(g, "EXPORT ALL", ux - 124, y + 10, 116, 28, 12, RL.ink)
    RLTZones["upd"] := [ux, y + 10, 84, 28]
    RLBox(g, ux, y + 10, 84, 28, hz = "upd" ? "hover" : "normal")
    RLText(g, "UPDATE", ux, y + 10, 84, 28, 13, RL.ink)
    RLTZones["discord"] := [dx, y + 6, 44, 34]                ; the Discord icon
    RLBox(g, dx, y + 6, 44, 34, hz = "discord" ? "hover" : "normal")
    RLPixelArt(g, UPDiscordIcon, dx + 6, y + 13, 2, Map("B", 0xFF5865F2, "W", 0xFFFFFFFF))
    return 24 + 96 + 8
}

UPUpdate() {
    if UPRepo != "" {                                ; online: check GitHub, or pick a .zip you have
        MouseGetPos &mx, &my
        return RLTDropdown(["CHECK ONLINE FOR AN UPDATE", "PICK A DOWNLOADED .ZIP"], mx, my, 300
            , (it) => InStr(it, "ONLINE") ? UPCheckOnline(true) : UPPickFile())
    }
    UPPickFile()
}

UPPickFile() {
    RLTMenu.Opt("+OwnDialogs")
    f := FileSelect(1, EnvGet("USERPROFILE") "\Downloads", "Pick the NEW RLTools (its .zip, or RLTools.ahk in its folder)"
        , "RLTools (*.zip; RLTools.ahk)")
    if f = ""
        return
    tmp := "", root := ""
    if f ~= "i)\.zip$" {
        tmp := A_Temp "\RLTools-update"
        try DirDelete tmp, 1
        DirCreate tmp
        try RunWait 'tar.exe -xf "' f '" -C "' tmp '"', , "Hide"
        loop files tmp "\rltools-backup.txt", "R"   ; an EXPORT ALL backup, not a new version
            return UPImportBackup(A_LoopFileDir, tmp)
        loop files tmp "\RLTools.ahk", "R"           ; the folder holding RLTools.ahk (the shallowest)
            if root = "" || StrLen(A_LoopFileDir) < StrLen(root)
                root := A_LoopFileDir
    } else
        root := RegExReplace(f, "\\[^\\]+$")
    if root = "" || !FileExist(root "\RLTools.ahk")
        return UPFail(tmp, "That isn't an RLTools download (there's no RLTools.ahk in it).")
    if root = A_ScriptDir
        return UPFail(tmp, "That's this RLTools itself. Pick the new download.")
    v := UPVersionOf(FileRead(root "\RLTools.ahk", "UTF-8"))
    ask := v = "" ? "UPDATE (its version is unknown)" : UPNewer(v, RLTVersion) ? "UPDATE " RLTVersion " TO " v
        : "REPLACE " RLTVersion " WITH " v " (NOT NEWER)"
    MouseGetPos &mx, &my
    RLTDropdown([ask, "CANCEL"], mx, my, 320, (it) => it = ask ? UPApply(root, tmp, v) : UPClean(tmp))
}

UPApply(root, tmp, v) {
    n := 0, bad := []
    loop files root "\*", "FR" {
        rel := SubStr(A_LoopFileFullPath, StrLen(root) + 2), dst := A_ScriptDir "\" rel
        if UPKeep(rel) && FileExist(dst)             ; the user's own: kept
            continue
        try {
            DirCreate RegExReplace(dst, "\\[^\\]+$")
            FileCopy A_LoopFileFullPath, dst, 1
            n++
        } catch
            bad.Push(rel)
    }
    UPClean(tmp)
    msg := "Updated to " (v = "" ? "the new version" : "version " v) " (" n " files). RLTools restarts now."
    if bad.Length {
        msg .= "`n`nThese couldn't be replaced (in use):"
        for i, b in bad
            if i <= 6
                msg .= "`n" b
    }
    RLTMenu.Opt("+OwnDialogs")
    MsgBox msg, "RLTools update", "Iconi"
    Reload
}

; ---- online (GitHub releases)
UPAutoCheck() => UPCheckOnline(false)

; asks GitHub for the latest release; a newer one: asks, then downloads its RLTools.zip and updates.
; byHand: also says when there's nothing new or it couldn't check
UPCheckOnline(byHand) {
    if UPRepo = ""
        return byHand ? UPTip("Online updates aren't set up yet.") : 0
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.SetTimeouts(4000, 4000, 4000, 6000)
        req.Open("GET", "https://api.github.com/repos/" UPRepo "/releases/latest", false)
        req.SetRequestHeader("User-Agent", "RLTools")
        req.SetRequestHeader("Accept", "application/vnd.github+json")
        req.Send()
        rel := req.Status = 200 ? UPReleaseOf(req.ResponseText) : ""
    } catch
        rel := ""
    if !IsObject(rel)
        return byHand ? UPTip("Couldn't check for updates (offline, or no release yet).") : 0
    if !UPNewer(rel.version, RLTVersion)
        return byHand ? UPTip("RLTools " RLTVersion " is the newest.") : 0
    ask := "UPDATE " RLTVersion " TO " rel.version " NOW"
    if byHand
        MouseGetPos &mx, &my
    else {                                           ; at start: by the RL button
        WinGetPos &mx, &my, , , RLTBtn
        mx := Max(0, mx - 260), my := Max(0, my - 70)
    }
    RLTDropdown([ask, "LATER"], mx, my, 300, (it) => it = ask ? UPDownload(rel) : 0)
}

UPDownload(rel) {
    zip := A_Temp "\RLTools-download.zip"
    UPTip("Downloading RLTools " rel.version "…")
    try {
        try FileDelete zip
        Download rel.url, zip
    } catch
        return UPTip("The download failed. Try again, or download it yourself.")
    tmp := A_Temp "\RLTools-update", root := ""
    try DirDelete tmp, 1
    DirCreate tmp
    try RunWait 'tar.exe -xf "' zip '" -C "' tmp '"', , "Hide"
    try FileDelete zip
    loop files tmp "\RLTools.ahk", "R"
        if root = "" || StrLen(A_LoopFileDir) < StrLen(root)
            root := A_LoopFileDir
    if root = ""
        return UPFail(tmp, "That download wasn't an RLTools version.")
    UPApply(root, tmp, rel.version)
}

UPTip(msg) {
    ToolTip msg
    SetTimer () => ToolTip(), -3000
}

; ---- EXPORT ALL: one backup .zip of everything that's yours (not settings.ini: setups are per screen; the
; settings that go with what's exported (taught spells, the EXTERNAL list) ride along in settings-merge.ini).
; Paths into this folder are written as %RLTOOLS%\ in .ini files; pictures from elsewhere are copied in.
UPBackupAsk() {
    MouseGetPos &mx, &my
    RLTDropdown(["EXPORT EVERYTHING TO A .ZIP", "CANCEL"], mx, my, 300, (it) => InStr(it, "EXPORT") ? UPBackup() : 0)
}

UPBackup() {
    RLTMenu.Opt("+OwnDialogs")
    f := FileSelect("S16", A_Desktop "\RLTools backup " FormatTime(, "yyyy-MM-dd") ".zip"
        , "Export everything: assets, presets, profiles, moved-in macros", "RLTools backup (*.zip)")
    if f = ""
        return
    f := f ~= "i)\.zip$" ? f : f ".zip"
    for k in ["global", "mana", "general"]           ; the open ones saved first, as switching does
        if (cur := PRActive(k)) != "" && !PRIsDefault(k, cur) && FileExist(PRFile(k, cur))
            PRSave(k, cur)
    tmp := A_Temp "\rltools_backup_" A_TickCount, n := 0, outside := Map()
    DirCreate tmp
    items := UPKeepDirs.Clone()
    items.Push("features\GateAutofill\gate-title.png")
    for rel in items {
        src := A_ScriptDir "\" rel
        if InStr(FileExist(src), "D") {
            loop files src "*", "FR" {
                r := SubStr(A_LoopFileFullPath, StrLen(A_ScriptDir) + 2)
                if r ~= "i)(^presets\\_load\.txt$|\\_before-crop\\|\\_new\.png$|\.new$)"
                    continue
                UPBackupCopy(A_LoopFileFullPath, tmp "\" r, outside, tmp), n++
            }
        } else if FileExist(src)
            UPBackupCopy(src, tmp "\" rel, outside, tmp), n++
    }
    merge := tmp "\settings-merge.ini"
    for line in StrSplit(PRSecOf(RLTINI, "SpellWatch"), "`n", "`r")
        if RegExMatch(line, "^(Taught_[^=]+)=(.*)$", &m)
            IniWrite m[2], merge, "SpellWatch", m[1]
    if (ex := PRSecOf(RLTINI, "External")) != ""
        IniWrite ex, merge, "External"
    FileAppend "RLTools backup (EXPORT ALL). Import it with Settings > UPDATE.`nversion=" RLTVersion "`n", tmp "\rltools-backup.txt", "UTF-8"
    try FileDelete f
    RunWait '"' A_WinDir '\System32\tar.exe" -a -c -f "' f '" -C "' tmp '" *', , "Hide"
    try DirDelete tmp, 1
    UPTip(FileExist(f) ? "Exported " n " files to " RegExReplace(f, "^.*\\") "." : "Export failed.")
}

; one file into the backup: .ini text gets %RLTOOLS%\ for this folder, and pictures it uses from elsewhere are
; copied in (presets\_outside\)
UPBackupCopy(src, dst, outside, tmp) {
    DirCreate RegExReplace(dst, "\\[^\\]+$")
    if !(src ~= "i)\.ini$")
        return FileCopy(src, dst, 1)
    text := FileRead(src)
    text := StrReplace(text, A_ScriptDir "\", "%RLTOOLS%\", false)
    pos := 1
    while pos := RegExMatch(text, "i)[A-Z]:\\[^;|=\r\n]*?\.(png|gif|jpe?g|bmp)", &m, pos) {
        p := m[0], pos += m.Len
        if !outside.Has(p) {
            if !FileExist(p)
                continue
            nm := outside.Count + 1 "_" RegExReplace(p, "^.*\\")
            DirCreate tmp "\presets\_outside"
            try FileCopy p, tmp "\presets\_outside\" nm, 1
            outside[p] := "%RLTOOLS%\presets\_outside\" nm
        }
        text := StrReplace(text, p, outside[p]), pos := 1
    }
    try FileDelete dst
    FileAppend text, dst, "UTF-16"
}

; UPDATE with a backup .zip: adds its files here. One that's here already and different: asks once for all of
; them (Yes replaces, No keeps yours, Cancel imports nothing). Everything else here stays.
UPImportBackup(root, tmp) {
    files := [], clash := []
    loop files root "\*", "FR" {
        rel := SubStr(A_LoopFileFullPath, StrLen(root) + 2)
        if rel = "rltools-backup.txt" || rel = "settings-merge.ini"
            continue
        if !UPKeep(rel) || rel ~= "i)(^|\)settings\.ini$"   ; only the user's own kinds of files, never program files
            continue
        if rel ~= "i)\.ini$" {                       ; %RLTOOLS%\ -> this folder
            text := FileRead(A_LoopFileFullPath)
            if InStr(text, "%RLTOOLS%") {
                FileDelete A_LoopFileFullPath
                FileAppend StrReplace(text, "%RLTOOLS%\", A_ScriptDir "\"), A_LoopFileFullPath, "UTF-16"
            }
        }
        files.Push(rel)
        if FileExist(A_ScriptDir "\" rel) && !UPSameFile(A_LoopFileFullPath, A_ScriptDir "\" rel)
            clash.Push(rel)
    }
    RLTMenu.Opt("+OwnDialogs")
    replace := true
    if clash.Length {
        msg := "This backup has " files.Length " files. " clash.Length " of them have the same name as yours but are different:`n"
        for i, c in clash
            if i <= 12
                msg .= "`n" c
        if clash.Length > 12
            msg .= "`n… and " clash.Length - 12 " more"
        msg .= "`n`nYes: replace yours with the backup's.`nNo: keep yours (the rest is still added).`nCancel: import nothing."
        a := MsgBox(msg, "RLTools: import a backup", "YesNoCancel Icon? 0x40000")
        if a = "Cancel"
            return UPClean(tmp)
        replace := a = "Yes"
    } else if MsgBox("Import this backup (" files.Length " files)? Nothing of yours is replaced.", "RLTools: import a backup"
        , "OKCancel Iconi 0x40000") != "OK"
        return UPClean(tmp)
    n := 0, isClash := Map(), open := "", openRel := ""
    for c in clash
        isClash[c] := true
    if (g := PRActive("global")) != "" && !PRIsDefault("global", g)
        open := g, openRel := SubStr(PRFile("global", g), StrLen(A_ScriptDir) + 2)
    for rel in files {
        if isClash.Has(rel) && !replace
            continue
        try {
            DirCreate RegExReplace(A_ScriptDir "\" rel, "\\[^\\]+$")
            FileCopy root "\" rel, A_ScriptDir "\" rel, 1
            n++
            if open != "" && rel = openRel           ; your open global profile came from the backup: loaded at the restart
                openRel := "loaded"
        }
    }
    ; nothing of now is saved over what came in on the way out (the kill counts did that, 2026-12-10)
    global PRLeaving := true
    if openRel = "loaded" {
        DirCreate PRDir
        try FileDelete PRDir "\_load.txt"
        FileAppend "global|" open, PRDir "\_load.txt", "UTF-8"
    }
    merge := root "\settings-merge.ini"              ; taught spells, and EXTERNAL macros you don't have yet
    if FileExist(merge) {
        for line in StrSplit(PRSecOf(merge, "SpellWatch"), "`n", "`r")
            if RegExMatch(line, "^(Taught_[^=]+)=(.*)$", &m)
                IniWrite m[2], RLTINI, "SpellWatch", m[1]
        list := EXList(), changed := false
        for e in EXParse(PRSecOf(merge, "External"))
            if !EXInList(list, EXStored(e))
                list.Push(e), changed := true
        if changed
            EXSave(list)
    }
    UPClean(tmp)
    MsgBox "Imported " n " files. RLTools restarts now.", "RLTools: import a backup", "Iconi"
    Reload
}

UPSameFile(a, b) {
    if FileGetSize(a) != FileGetSize(b)
        return false
    ba := FileRead(a, "RAW"), bb := FileRead(b, "RAW")
    return !ba.Size || DllCall("msvcrt\memcmp", "ptr", ba, "ptr", bb, "uptr", ba.Size, "int") = 0
}

UPFail(tmp, msg) {
    UPClean(tmp)
    RLTMenu.Opt("+OwnDialogs")
    MsgBox msg, "RLTools update", "Icon!"
}

UPClean(tmp) {
    if tmp != ""
        try DirDelete tmp, 1
}
