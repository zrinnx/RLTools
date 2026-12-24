RLToolsIni() => RegExReplace(A_LineFile, "\\[^\\]+\\[^\\]+\\[^\\]+$") "\settings.ini"
RLToolsKey(path) => StrLower(RegExReplace(path, "[=\[\]]", "_"))
RLWait(ms) {
    extra := IniRead(RLToolsIni(), "MacroWait", RLToolsKey(A_ScriptFullPath), 0)
    Sleep Max(0, ms + (IsInteger(extra) ? Integer(extra) : 0))
}
RLMode() {
    m := IniRead(RLToolsIni(), "MacroModes", RLToolsKey(A_ScriptFullPath), "")
    if m != ""
        return m
    try if RegExMatch(FileRead(A_ScriptFullPath), "im)^\s*;\s*@modes\s+([^|\r\n]+)", &r)
        return Trim(r[1])
    return ""
}
