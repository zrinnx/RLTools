RLTAhk(name) {
    static made := Map()
    if made.Has(name)
        return made[name]
    src := A_AhkPath, dir := RLTAhkDir(), dst := dir "\RLTools " name ".exe"
    try {
        if InStr(RegExReplace(src, "^.*\\"), "RLTools ")
            src := FileRead(dir "\source.txt")
        if !FileExist(src)
            throw Error("no AutoHotkey")
        if !FileExist(dst) || FileGetTime(dst) < FileGetTime(src) || FileGetSize(dst) < FileGetSize(src) // 2 {
            DirCreate dir
            FileCopy src, dst ".new", true
            RLTAhkDescribe(dst ".new", "RLTools " name)
            FileMove dst ".new", dst, true
            FileSetTime A_Now, dst
        }
        if !FileExist(dir "\source.txt") || FileRead(dir "\source.txt") != src
            try FileOpen(dir "\source.txt", "w", "UTF-8-RAW").Write(src)
        return made[name] := dst
    }
    try FileDelete dst ".new"
    return FileExist(dst) ? (made[name] := dst) : A_AhkPath
}
RLTAhkDir() => RegExReplace(A_LineFile, "\\core\\[^\\]+$") "\bin"

RLTAhkDescribe(exe, text) {
    m := DllCall("LoadLibraryEx", "str", exe, "ptr", 0, "uint", 0x22, "ptr")
    if !m
        throw Error("load")
    lang := 0x409, info := ""
    try {
        if !(r := DllCall("FindResource", "ptr", m, "ptr", 1, "ptr", 16, "ptr"))
            throw Error("no version")
        size := DllCall("SizeofResource", "ptr", m, "ptr", r, "uint"), p := DllCall("LockResource", "ptr", DllCall("LoadResource", "ptr", m, "ptr", r, "ptr"), "ptr")
        info := Buffer(size), DllCall("RtlMoveMemory", "ptr", info, "ptr", p, "uptr", size)
        cb := CallbackCreate(RLTAhkLang, "F", 5), DllCall("EnumResourceLanguagesW", "ptr", m, "ptr", 16, "ptr", 1, "ptr", cb, "ptr", 0), CallbackFree(cb)
        lang := RLTAhkLang()
    } finally
        DllCall("FreeLibrary", "ptr", m)
    for key in ["FileDescription", "ProductName"]
        info := RLTAhkString(info, key, text)
    if !(u := DllCall("BeginUpdateResource", "str", exe, "int", 0, "ptr"))
        throw Error("update")
    ok := DllCall("UpdateResource", "ptr", u, "ptr", 16, "ptr", 1, "ushort", lang, "ptr", info, "uint", info.Size)
    if !DllCall("EndUpdateResource", "ptr", u, "int", !ok) || !ok
        throw Error("write")
}
RLTAhkLang(m := 0, t := 0, n := 0, lang := -1, l := 0) {
    static got := 0x409
    if lang = -1
        return got
    got := lang
    return 0
}
RLTAhkString(info, key, value) {
    k := RLTAhkFind(info, key)
    if k < 0
        return info
    s := k - 6, oldLen := NumGet(info, s, "ushort")
    v := (k + (StrLen(key) + 1) * 2 + 3) & ~3
    newLen := v - s + (StrLen(value) + 1) * 2
    oldPad := (oldLen + 3) & ~3, newPad := (newLen + 3) & ~3, d := newPad - oldPad
    out := Buffer(info.Size + d, 0)
    DllCall("RtlMoveMemory", "ptr", out, "ptr", info, "uptr", v)
    StrPut(value, out.Ptr + v, StrLen(value) + 1, "UTF-16")
    if info.Size > s + oldPad
        DllCall("RtlMoveMemory", "ptr", out.Ptr + s + newPad, "ptr", info.Ptr + s + oldPad, "uptr", info.Size - s - oldPad)
    NumPut("ushort", newLen, out, s), NumPut("ushort", StrLen(value) + 1, out, s + 2)
    for parent in ["VS_VERSION_INFO", "StringFileInfo"]
        if (pk := RLTAhkFind(info, parent)) >= 0
            NumPut("ushort", NumGet(info, pk - 6, "ushort") + d, out, pk - 6)
    t := (RLTAhkFind(info, "StringFileInfo") + 30 + 3) & ~3
    NumPut("ushort", NumGet(info, t, "ushort") + d, out, t)
    return out
}
RLTAhkFind(buf, text) {
    n := StrLen(text) * 2, b := Buffer(n), StrPut(text, b, StrLen(text), "UTF-16")
    loop buf.Size - n + 1 {
        i := A_Index - 1
        if !(i & 1) && NumGet(buf, i, "ushort") = NumGet(b, 0, "ushort") && DllCall("ntdll\RtlCompareMemory", "ptr", buf.Ptr + i, "ptr", b, "uptr", n, "uptr") = n
            return i
    }
    return -1
}
