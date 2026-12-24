#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
#Warn All, StdOut
#Include %A_LineFile%\..\SyncLogic.ahk
#Include %A_LineFile%\..\UpdateLogic.ahk
#Include %A_LineFile%\..\ShareLogic.ahk
OnError((e, *) => (SYSay("Something went wrong: " e.Message " (line " e.Line ")"), ExitApp(1)))

global SYRoot := RegExReplace(A_LineFile, "i)\\core\\[^\\]+$"), SYIni := SYRoot "\settings.ini", SYSub := SYRoot "\features\SubclassAutomation\settings.ini"
global SYLocal := SYRoot "\sync", SYUser := EnvGet("USERPROFILE"), SYScreen := A_ScreenWidth "x" A_ScreenHeight
global SYDir := RTrim(IniRead(SYIni, "Sync", "Folder", ""), "\"), SYHost := 0, SYForce := false, SYStamp := "", SYWait := 0, SYTold := ""
global SYMore := ["features\GateAutofill\gate-title.png", "features\MenuMacro\combat.png", "features\SubclassAutomation\digits.ini"]
global SYMutex := DllCall("CreateMutexW", "ptr", 0, "int", 0, "str", "RLToolsSync_" SYHash(StrLower(SYRoot)), "ptr")
if SYDir = "" || A_Args.Length < 2
    ExitApp
DirCreate SYLocal
try SYWrite(SYLocal "\id.txt", SYId())
if A_Args[1] = "once" {
    SYPass(true, A_TickCount + Integer(A_Args[2]))
    ExitApp
}
SYHost := Integer(A_Args[2])
OnMessage(0x8079, SYAsked)
SYTell(0, A_ScriptHwnd)
SYApp()
loop {
    if IniRead(SYIni, "Sync", "On", 1) = 0
        ExitApp
    if !DllCall("IsWindow", "ptr", SYHost) {
        Sleep 1600
        SYPass(false, 0)
        ExitApp
    }
    if SYForce || SYChanged() && (st := SYLook()) != SYStamp || SYWait && A_TickCount > SYWait {
        st := SYLook()
        if SYSettled() {
            SYForce := false, SYWait := 0
            SYPass(false, 0)
            SYStamp := st
            SYApp()
        } else if !SYWait
            SYWait := A_TickCount + 2500
    }
    Sleep 1500
}

SYChanged() {
    static hs := "", last := 0
    if !IsObject(hs) {
        hs := []
        for d in [SYRoot, SYDir]
            if d != "" && (h := DllCall("FindFirstChangeNotificationW", "str", d, "int", 1, "uint", 0x1B, "ptr")) && h != -1
                hs.Push(h)
    }
    seen := !hs.Length || A_TickCount - last > 30000
    for h in hs
        if !DllCall("WaitForSingleObject", "ptr", h, "uint", 0)
            seen := true, DllCall("FindNextChangeNotification", "ptr", h)
    if seen
        last := A_TickCount
    return seen
}
SYAsked(*) {
    global SYForce := true
    return 1
}
SYTell(code, v := 0) {
    if SYHost
        DllCall("PostMessage", "ptr", SYHost, "uint", 0x8078, "ptr", code, "ptr", v)
}
SYSay(text) {
    global SYTold
    if text = SYTold && SubStr(text, 1, 4) != "Sync"
        return
    SYTold := text
    try SYWrite(SYLocal "\status.txt", A_Now "|" text, "UTF-8")
    SYTell(3)
}
SYHash(data) {
    if !IsObject(data)
        b := Buffer(StrPut(data, "UTF-8")), n := StrPut(data, b, "UTF-8") - 1
    else
        b := data, n := data.Size
    h := Buffer(16), s := ""
    DllCall("bcrypt\BCryptHash", "ptr", 0x21, "ptr", 0, "uint", 0, "ptr", b, "uint", n, "ptr", h, "uint", 16)
    loop 16
        s .= Format("{:02x}", NumGet(h, A_Index - 1, "uchar"))
    return s
}
SYId() {
    g := ""
    try g := RegRead("HKLM\SOFTWARE\Microsoft\Cryptography", "MachineGuid")
    return SubStr(SYHash(g StrLower(SYRoot)), 1, 16)
}
SYNow() => Integer(A_NowUTC Format("{:03}", A_MSec))
SYWrite(f, data, enc := "UTF-8-RAW") {
    try FileDelete f ".new"
    if IsObject(data)
        FileOpen(f ".new", "w").RawWrite(data)
    else
        FileAppend data, f ".new", enc
    FileMove f ".new", f, 1
}

SYFiles() {
    out := []
    for d in UPKeepDirs
        loop files SYRoot "\" d "*", "FR" {
            rel := SubStr(A_LoopFileFullPath, StrLen(SYRoot) + 2)
            if !(rel ~= "i)^presets\\_load\.txt$|\\_before-crop\\|\\_new\.png$|\.new$|\.bak$|\.tmp$") && A_LoopFileSize < 25000000
                out.Push({rel: rel, at: A_LoopFileTimeModified A_LoopFileSize})
        }
    for rel in SYMore
        if FileExist(SYRoot "\" rel)
            out.Push({rel: rel, at: FileGetTime(SYRoot "\" rel) FileGetSize(SYRoot "\" rel)})
    return out
}
SYLook() {
    s := ""
    for f in [SYIni, SYSub]
        try s .= FileGetTime(f) FileGetSize(f) "`n"
    for f in SYFiles()
        s .= f.rel f.at "`n"
    loop files SYDir "\pc\*.txt"
        s .= A_LoopFileName A_LoopFileTimeModified A_LoopFileSize "`n"
    return SYHash(s)
}
SYSettled() {
    for f in [SYIni, SYSub]
        try if DateDiff(A_Now, FileGetTime(f), "Seconds") < 2
            return false
    return true
}
SYText(f) {
    text := FileRead(f), pos := 1
    while pos := RegExMatch(text, "i)[A-Z]:\\[^;|=\r\n]*?\.(png|gif|jpe?g|bmp)", &m, pos) {
        p := m[0], pos += m.Len
        if InStr(p, SYRoot "\") = 1 || !FileExist(p)
            continue
        rel := "presets\_outside\" SubStr(SYHash(StrLower(p)), 1, 8) "_" RegExReplace(p, "^.*\\"), to := SYRoot "\" rel
        if !FileExist(to) || FileGetTime(to) != FileGetTime(p) {
            DirCreate SYRoot "\presets\_outside"
            try FileCopy p, to, 1
        }
        text := SubStr(text, 1, m.Pos - 1) to SubStr(text, m.Pos + m.Len), pos := m.Pos + StrLen(to)
    }
    return SYOut(text, SYRoot, SYUser)
}
SYBytes(rel) {
    f := SYRoot "\" rel
    if !(rel ~= "i)\.ini$")
        return FileRead(f, "RAW")
    text := SYText(f), b := Buffer(Max(0, StrPut(text, "UTF-8") - 1))
    if b.Size
        StrPut(text, b, b.Size, "UTF-8")
    return b
}
SYDisk(have) {
    try text := SYText(SYIni)
    catch
        return ""
    if SHValue(text, "Sync", "On") != "1"
        return ""
    disk := SYIniMap(text, false, SYScreen)
    if FileExist(SYSub) {
        try text := SYText(SYSub)
        catch
            return ""
        for k, v in SYIniMap(text, true, SYScreen)
            disk[k] := v
    }
    for f in SYFiles() {
        try b := SYBytes(f.rel)
        catch
            return ""
        disk["f|" f.rel] := h := SYHash(b), have[h] := f.rel
    }
    return disk
}

SYPass(all, deadline) {
    if DllCall("WaitForSingleObject", "ptr", SYMutex, "uint", 6000, "uint") = 0x102
        return
    try SYDo(all, deadline)
    catch as e
        SYSay("Couldn't sync: " e.Message)
    DllCall("ReleaseMutex", "ptr", SYMutex)
}
SYDo(all, deadline) {
    global SYWait
    try DirCreate(SYDir "\pc"), DirCreate(SYDir "\files"), DirCreate(SYDir "\app")
    if !DirExist(SYDir "\pc")
        return (SYWait := A_TickCount + 20000, SYSay("The sync folder isn't there: is OneDrive running?"))
    have := Map(), disk := SYDisk(have)
    if !IsObject(disk)
        return SYWait := A_TickCount + 3000
    id := SYId(), others := [], busy := false
    loop files SYDir "\pc\*.txt"
        if A_LoopFileName ~= "i)^[0-9a-f]{16}\.txt$" && SubStr(A_LoopFileName, 1, 16) != id {
            u := ""
            try u := SYUnpack(FileRead(A_LoopFileFullPath, "UTF-8"))
            IsObject(u) ? others.Push(u) : busy := true
        }
    base := "", join := IniRead(SYIni, "Sync", "Join", "")
    try base := SYUnpack(FileRead(SYLocal "\base.txt", "UTF-8"))
    drop := Map()
    if !IsObject(base) || join != "" {
        if !all || busy {
            SYWait := A_TickCount + 10000
            SYSay(busy ? "Waiting for OneDrive to bring the other PC's list." : "The first sync is done at the next restart.")
            return busy ? 0 : SYTell(2, 1)
        }
        base := Map(), base.CaseSense := false
        mine := join = "mine" || !others.Length
        SYDiff(base, disk, mine ? SYNow() : 1, SYScreen)
        seen := Map(), seen.CaseSense := false
        for units in others
            for k, u in units
                seen[k] := u
        if mine {
            for k, u in seen
                if !base.Has(k) && SubStr(k, 1, 2) !== "f|" && !SYIsPlace(k)
                    base[k] := {t: SYNow(), d: 1, v: ""}
        } else if join = "theirs"
            for k in disk
                if !seen.Has(k) && SubStr(k, 1, 2) !== "f|" && !SYIsPlace(k)
                    drop[k] := {t: 1, d: 1, v: ""}, base.Delete(k)
        held := false
    } else
        held := SYDiff(base, disk, SYNow(), SYScreen).held

    put := Map(), restart := 0, quiet := 0, missing := 0, blobs := Map()
    for k, u in SYNewer(base, others, SYScreen) {
        same := u.d ? !disk.Has(k) : disk.Has(k) && disk[k] == u.v
        if same {
            base[k] := u
            continue
        }
        kind := SYKind(k)
        if !all && kind != "live" {
            kind = "quiet" ? quiet++ : restart++
            continue
        }
        if SubStr(k, 1, 2) == "f|" {
            rel := SubStr(k, 3)
            if !(UPKeep(rel) || SYIn1(SYMore, rel)) || rel ~= "i)\.\.|:|(^|\\)settings\.ini$"
                continue
            if !u.d && !blobs.Has(u.v) {
                b := ""
                try b := FileRead(SYDir "\files\" u.v, "RAW")
                if !IsObject(b) || SYHash(b) != u.v {
                    missing++
                    continue
                }
                blobs[u.v] := b
            }
        }
        put[k] := u
    }
    if all && deadline && A_TickCount > deadline
        return SYSay("OneDrive was slow: still fetching.")
    for k, u in drop
        put[k] := u
    bits := SYPut(put, blobs, all)
    for k, u in put
        if !drop.Has(k)
            base[k] := u
    SYWrite(SYLocal "\base.txt", SYPack(base), "UTF-8-RAW")
    if join != ""
        IniDelete SYIni, "Sync", "Join"

    for k, u in base
        if SubStr(k, 1, 2) == "f|" && !u.d && have.Has(u.v) && !FileExist(SYDir "\files\" u.v) {
            b := SYBytes(have[u.v])
            if SYHash(b) = u.v
                SYWrite(SYDir "\files\" u.v, b)
        }
    text := SYPack(base), was := ""
    try was := FileRead(SYDir "\pc\" id ".txt", "UTF-8")
    if !(was == text)
        SYWrite(SYDir "\pc\" id ".txt", text)
    if all
        SYClean(base, others)
    if bits
        SYTell(1, bits)
    if restart && !missing
        SYTell(2, restart)
    if missing || busy
        SYWait := A_TickCount + 8000
    SYSay(held ? "Many of your files are gone here. That isn't passed on: nothing was deleted on your other PC."
        : missing || busy ? "Waiting for OneDrive to bring " (missing ? missing " file" (missing = 1 ? "" : "s") : "the rest") "."
        : restart ? "Changes from your other PC are in at the next restart (by itself, when you're not busy)."
        : "Synced" (others.Length ? " with " others.Length " other PC" (others.Length = 1 ? "" : "s") : ". Turn it on on your other PC too") ".")
}
SYIn1(list, v) {
    for x in list
        if x = v
            return true
    return false
}

SYPut(put, blobs, all) {
    if !put.Count
        return 0
    bits := 0, main := Map(), sub := Map(), keep := SYLocal "\replaced\" A_Now
    Save(rel) {
        if FileExist(SYRoot "\" rel) {
            DirCreate RegExReplace(keep "\" rel, "\\[^\\]+$")
            try FileCopy SYRoot "\" rel, keep "\" rel, 1
        }
    }
    for k, u in put {
        if SubStr(k, 1, 2) !== "f|" {
            (SubStr(k, 1, 1) ~= "^[ay]$" ? sub : main)[k] := u
            continue
        }
        rel := SubStr(k, 3), f := SYRoot "\" rel, Save(rel)
        if u.d {
            try FileDelete f
        } else {
            DirCreate RegExReplace(f, "\\[^\\]+$")
            if rel ~= "i)\.ini$"
                SYWrite(f, SYIn(blobs[u.v].Size ? StrGet(blobs[u.v], blobs[u.v].Size, "UTF-8") : "", SYRoot, SYUser), InStr(rel, "data\") = 1 ? "UTF-8-RAW" : "UTF-16")
            else
                SYWrite(f, blobs[u.v])
        }
        bits |= InStr(rel, "\checklists\") || InStr(rel, "data\builds\") = 1 ? 1 : InStr(rel, "\banks\") ? 2 : InStr(rel, "presets\") = 1 ? 8 : InStr(rel, "data\accounts\") = 1 || InStr(rel, "data\folders\") = 1 ? 16 : 0
    }
    for p in [[main, SYIni], [sub, SYSub]] {
        if !p[1].Count
            continue
        if !all {
            for k, u in p[1] {
                q := StrSplit(k, "|", , 3)
                if u.d
                    IniDelete p[2], q[2], q[3]
                else
                    IniWrite SYIn(u.v, SYRoot, SYUser), p[2], q[2], q[3]
            }
            bits |= 4
            continue
        }
        Save(SubStr(p[2], StrLen(SYRoot) + 2)), text := ""
        for k, u in p[1]
            p[1][k] := {t: u.t, d: u.d, v: SYIn(u.v, SYRoot, SYUser)}
        if FileExist(p[2])
            text := FileRead(p[2])
        SYWrite(p[2], SYIniSet(text, p[1]), "UTF-16")
    }
    return bits
}

SYClean(base, others) {
    used := Map(), others := others.Clone(), others.Push(base)
    for units in others
        for k, u in units
            if SubStr(k, 1, 2) == "f|" && !u.d
                used[u.v] := 1
    loop files SYDir "\files\*"
        if !used.Has(A_LoopFileName) && DateDiff(A_Now, A_LoopFileTimeModified, "Days") > 30
            try FileDelete A_LoopFileFullPath
    names := ""
    loop files SYLocal "\replaced\*", "D"
        names .= A_LoopFileName "`n"
    for i, nm in StrSplit(Sort(RTrim(names, "`n"), "R"), "`n")
        if i > 10 && nm != ""
            try DirDelete SYLocal "\replaced\" nm, 1
}

SYApp() {
    static done := "", asked := ""
    mine := "", there := ""
    try mine := UPVersionOf(FileRead(SYRoot "\RLTools.ahk", "UTF-8"))
    try there := Trim(FileRead(SYDir "\app\version.txt", "UTF-8"), " `r`n`t")
    if mine = "" || !DirExist(SYDir "\app")
        return
    p := StrSplit(there, "|")
    if there != "" && UPNewer(p[1], mine) {
        if asked = there || p.Length != 2
            return
        f := SYDir "\app\RLTools-" p[1] ".zip", b := ""
        try b := FileRead(f, "RAW")
        if !IsObject(b) || SYHash(b) != p[2]
            return
        SYWrite(SYLocal "\RLTools-new.zip", b), asked := there
        return SYTell(4)
    }
    if there != "" && !UPNewer(mine, p[1]) || done = mine
        return
    tmp := A_Temp "\rltools_app_" A_TickCount, done := mine
    loop files SYRoot "\*", "FR" {
        rel := SubStr(A_LoopFileFullPath, StrLen(SYRoot) + 2)
        if UPKeep(rel) || SYIn1(SYMore, rel) || !(rel ~= "i)^(core\\|features\\|RLTools\.ahk$|HELP\.txt$|README\.txt$)") || rel ~= "i)\.(new|bak)$|\\docs\\"
            continue
        DirCreate RegExReplace(tmp "\" rel, "\\[^\\]+$")
        FileCopy A_LoopFileFullPath, tmp "\" rel, 1
    }
    zip := tmp ".zip"
    RunWait '"' A_WinDir '\System32\tar.exe" -a -c -f "' zip '" -C "' tmp '" *', , "Hide"
    try DirDelete tmp, 1
    if !FileExist(zip) {
        done := ""
        return
    }
    b := FileRead(zip, "RAW")
    SYWrite(SYDir "\app\RLTools-" mine ".zip", b)
    SYWrite(SYDir "\app\version.txt", mine "|" SYHash(b))
    try FileDelete zip
    loop files SYDir "\app\RLTools-*.zip"
        if A_LoopFileName != "RLTools-" mine ".zip"
            try FileDelete A_LoopFileFullPath
}
