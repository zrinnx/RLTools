#Include %A_LineFile%\..\ShareLogic.ahk

SHRead(f) => FileRead(f)
SHWrite(f, text) {
    try FileDelete f ".new"
    FileAppend RegExReplace(text, "\r?\n", "`r`n"), f ".new", "UTF-16"
    FileMove f ".new", f, 1
}
SHWhen(utc) {
    try return utc ~= "^\d{14}$" ? FormatTime(DateAdd(utc, DateDiff(A_Now, A_NowUTC, "Seconds"), "Seconds"), "d MMM yyyy, H:mm") : "unknown"
    return "unknown"
}
SHAskSame(kind, title, mine, theirs) {
    n := SHNewer(mine, theirs)
    return MsgBox("You already have this " kind ": " title ".`n`nYours was last changed: " SHWhen(mine) "`nThe imported one: " SHWhen(theirs) (n = "" ? "" : " (" n ")")
        . "`n`nUpdate yours with the imported one?`n`nYes: yours is replaced.`nNo: yours stays as it is.", "Update " title "?", "YesNo Icon? 0x40000" (n = "older" ? " Default2" : "")) = "Yes"
}

SHPack(dir) {
    loop files ECDir "\*.ini" {
        DirCreate dir "\checklists"
        try FileCopy A_LoopFileFullPath, dir "\checklists\", 1
    }
    if ABAccs().Length
        DirCreate(dir "\banks"), SHWrite(dir "\banks\bank.ini", ABPackAll())
    try FileDelete dir "\kills.txt"
    FileAppend KCAll(), dir "\kills.txt", "UTF-8"
}
SHUnpack(dir) {
    n := Map("new", 0, "updated", 0, "kept", 0, "same", 0), said := ""
    for d in [["checklists", ECImport], ["banks", ABImport]]
        loop files dir "\" d[1] "\*.ini"
            if (r := d[2].Call(A_LoopFileFullPath, A_LoopFileName)) != ""
                n[r] += 1
    for k, t in Map("new", " added", "updated", " updated")
        if n[k]
            said .= (said = "" ? "" : ", ") n[k] t
    if said != ""
        said := "checklists and banks: " said
    if FileExist(dir "\kills.txt") && IsInteger(k := Trim(FileRead(dir "\kills.txt", "UTF-8"), " `r`n`t")) && (k := Integer(k)) != KCAll()
        if MsgBox("Kills on all your accounts together:`n`nHere: " KCAll() "`nIn the import: " k "`n`nUse the imported number?", "Kills on all accounts", "YesNo Icon? 0x40000") = "Yes"
            KCSetAll(k), KCRefresh(), said .= (said = "" ? "" : ", ") "the kills on all accounts"
    for d in ["checklists", "banks"]
        try DirDelete dir "\" d, 1
    try FileDelete dir "\kills.txt"
    return said
}

SHImportPick() {
    RLTMenu.Opt("+OwnDialogs")
    if (f := FileSelect(1, A_Desktop, "Import anything from RLTools", "RLTools files (*.zip; *.ini)")) != ""
        SHImportAny(f)
}
SHImportAny(f) {
    if f ~= "i)\.zip$"
        return UPPickFile(f)
    text := ""
    try text := SHRead(f)
    if RegExMatch(SubStr(text, 1, 200), "RLTools preset \((global|mana|general)\)", &m)
        return PRImportIni(m[1], f)
    nm := RegExReplace(f, "^.*\\"), what := SHValue(text, "Checklist", "Type") != "" ? "checklist" : SHValue(text, "Bank", "ID") != "" ? "artifact bank" : ""
    r := what = "checklist" ? ECImport(f, nm) : what != "" ? ABImport(f, nm) : ""
    PRTip(r = "" ? "That isn't an RLTools file." : r = "new" ? "Added the " what "." : r = "updated" ? "Updated your " what "." : r = "same" ? "You already have this " what ", just the same." : "Yours stays as it is.")
}
