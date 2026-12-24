#Include %A_LineFile%\..\NativeCode.ahk
NVFn(name) {
    static at := Map()
    if at.Has(name)
        return at[name]
    at[name] := 0
    if A_PtrSize != 8 || !NVCode.Has(name)
        return 0
    n := 0, b := NVCode[name]
    if !DllCall("crypt32\CryptStringToBinaryW", "str", b, "uint", StrLen(b), "uint", 1, "ptr", 0, "uint*", &n, "ptr", 0, "ptr", 0) || !n
        return 0
    if !(p := DllCall("VirtualAlloc", "ptr", 0, "uptr", n, "uint", 0x3000, "uint", 0x4, "ptr"))
        return 0
    DllCall("crypt32\CryptStringToBinaryW", "str", b, "uint", StrLen(b), "uint", 1, "ptr", p, "uint*", &n, "ptr", 0, "ptr", 0)
    if !DllCall("VirtualProtect", "ptr", p, "uptr", n, "uint", 0x20, "uint*", &was := 0)
        return 0
    return at[name] := p
}
