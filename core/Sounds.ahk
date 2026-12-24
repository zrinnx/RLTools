global RLTSoundsOn := IniRead(RLTINI, "RLTools", "Sounds", 1) = 1
RLTSoundGet() => RLTSoundsOn
RLTSoundSet(on) {
    global RLTSoundsOn := on
    IniWrite on ? 1 : 0, RLTINI, "RLTools", "Sounds"
}
RLTSound(kind) {
    if !RLTSoundsOn
        return
    f := A_Temp "\RLTools\click-" kind ".wav"
    if !FileExist(f) {
        try DirCreate A_Temp "\RLTools"
        notes := kind = "on" ? [660, 880] : [880, 660]
        rate := 22050, each := 900, n := each * 2, data := Buffer(n * 2, 0)
        loop n {
            i := A_Index - 1, j := Mod(i, each), hz := notes[i // each + 1]
            NumPut("short", Round(Sin(6.2831853 * hz * i / rate) * Sin(3.14159265 * j / each) * 4000), data, i * 2)
        }
        h := Buffer(44, 0)
        StrPut("RIFF", h, 4, "CP0"), NumPut("uint", 36 + n * 2, h, 4), StrPut("WAVEfmt ", h.Ptr + 8, 8, "CP0")
        NumPut("uint", 16, h, 16), NumPut("ushort", 1, h, 20), NumPut("ushort", 1, h, 22), NumPut("uint", rate, h, 24)
        NumPut("uint", rate * 2, h, 28), NumPut("ushort", 2, h, 32), NumPut("ushort", 16, h, 34), StrPut("data", h.Ptr + 36, 4, "CP0"), NumPut("uint", n * 2, h, 40)
        try fo := FileOpen(f, "w"), fo.RawWrite(h), fo.RawWrite(data), fo.Close()
    }
    DllCall("winmm\PlaySoundW", "str", f, "ptr", 0, "uint", 0x20001)
}
