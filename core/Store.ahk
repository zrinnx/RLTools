global STDir := A_ScriptDir "\data", STPc := RegExReplace(A_ComputerName, "[^\w-]", "_")

STNewId() => A_Now "-" Format("{:06x}", Random(0, 0xFFFFFF))
STPath(kind, id) {
    if !(kind ~= "^[a-z]+$") || !(id ~= "^[\w-]+$")
        throw ValueError("Not an id: " kind " " id)
    return STDir "\" kind "\" id ".ini"
}
STLocked(fn) {
    h := DllCall("CreateMutexW", "ptr", 0, "int", 0, "wstr", "Local\RLToolsStore_" RegExReplace(StrLower(STDir), "[^\w]", "_"), "ptr")
    r := DllCall("WaitForSingleObject", "ptr", h, "uint", 5000, "uint")
    if r != 0 && r != 0x80 {
        DllCall("CloseHandle", "ptr", h)
        throw Error("The data folder is busy.")
    }
    was := Critical("On")
    try
        return fn.Call()
    finally
        Critical(was), DllCall("ReleaseMutex", "ptr", h), DllCall("CloseHandle", "ptr", h)
}
STRead(kind, id) {
    path := STPath(kind, id)
    if !FileExist(path)
        return ""
    text := FileRead(path, "UTF-8")
    if !InStr(text, "[")
        throw Error("This file is damaged: " path)
    return STParse(text)
}
STChange(kind, id, fn) => STLocked(STChangeNow.Bind(kind, id, fn))
STChangeNow(kind, id, fn) {
    vals := STRead(kind, id), vals := IsObject(vals) ? vals : Map()
    if fn.Call(vals) != "no"
        STWrite(STPath(kind, id), STText(vals))
    return vals
}
STWrite(path, text) {
    DirCreate RegExReplace(path, "\\[^\\]+$")
    tmp := path "." DllCall("GetCurrentProcessId") ".tmp"
    f := FileOpen(tmp, "w", "UTF-8-RAW"), f.Write(text), f.Close()
    if FileRead(tmp, "UTF-8") !== text
        throw Error("Saving didn't work: " path)
    if FileExist(path)
        FileCopy path, RegExReplace(path, "\.ini$", ".bak"), 1
    if !DllCall("MoveFileExW", "wstr", tmp, "wstr", path, "uint", 9)
        throw OSError()
}
STDelete(kind, id) => STLocked(() => FileMove(STPath(kind, id), RegExReplace(STPath(kind, id), "\.ini$", ".bak"), 1))
STList(kind) {
    out := []
    loop files STDir "\" kind "\*.ini"
        if A_LoopFileName ~= "^[\w-]+\.ini$"
            out.Push(SubStr(A_LoopFileName, 1, -4))
    return out
}
STHistory(op, text) => STLocked(STHistoryNow.Bind(op, text))
STHistoryNow(op, text) {
    dir := STDir "\history"
    DirCreate dir
    loop files dir "\*.txt"
        if InStr("`n" FileRead(A_LoopFileFullPath, "UTF-8"), "`n" op "`t")
            return false
    FileAppend op "`t" A_Now "`t" STEsc(text) "`n", dir "\" STPc "-" FormatTime(, "yyyyMM") ".txt", "UTF-8-RAW"
    return true
}

STEsc(v) => StrReplace(StrReplace(StrReplace(StrReplace(v, "\", "\\"), "`r", ""), "`n", "\n"), "`t", "\t")
STUnesc(v) {
    v := StrReplace(v, "\\", Chr(1))
    return StrReplace(StrReplace(StrReplace(v, "\n", "`n"), "\t", "`t"), Chr(1), "\")
}
STParse(text) {
    vals := Map(), sec := ""
    loop parse text, "`n", "`r"
        if RegExMatch(A_LoopField, "^\[(.+)\]$", &m)
            sec := m[1]
        else if sec != "" && (p := InStr(A_LoopField, "="))
            vals[sec "|" SubStr(A_LoopField, 1, p - 1)] := STUnesc(SubStr(A_LoopField, p + 1))
    return vals
}
STText(vals) {
    secs := Map(), out := ""
    for k, v in vals {
        p := InStr(k, "|"), sec := SubStr(k, 1, p - 1), key := SubStr(k, p + 1)
        if !p || sec = "" || k ~= "[\r\n\[\]=]"
            throw ValueError("Not a name for a value: " k)
        secs[sec] := (secs.Has(sec) ? secs[sec] : "") key "=" STEsc(v) "`n"
    }
    for sec, lines in secs
        out .= "[" sec "]`n" lines
    return out = "" ? "[Empty]`n" : out
}
