#Requires AutoHotkey v2.0
#Warn All, StdOut
#NoTrayIcon
#Include %A_LineFile%\..\..\..\..\core\RLStyle.ahk
OnError((e, *) => (FileAppend("ERROR " e.Message " (line " e.Line ")`n", "*"), ExitApp(2)))
tok := RLGdipStart()

pal := Map("K", RL.dark, "e", RL.copper, "f", RL.fill, "G", 0xFF4E4E56, "g", 0xFF8A8A94
    , "n", 0xFF9A6A3E, "N", 0xFF6A4424)
icons := Map()
icons["cauldron"] := [
    "KKKKKKKKKKK",
    "KgggggggggK",
    ".KgGGGGGgK.",
    "KggGGGGGggK",
    "KgGGGGGGGgK",
    "KgGGGGGGGgK",
    ".KgGGGGGgK.",
    "..KKKKKKK..",
    ".K.......K."]
icons["handle"] := [
    "......KKK..",
    ".....KnnnK.",
    ".....KnNnK.",
    ".....KnnnK.",
    "....KnKKK..",
    "...KnK.....",
    "..KnK......",
    ".KnK.......",
    "KnK........",
    "KK........."]
icons["anvil"] := [
    "KKKKKKKKKK.",
    "KgggggggggK",
    ".KGggggGKK.",
    "..KGggGK...",
    "..KGggGK...",
    ".KGGGGGGK..",
    "KKKKKKKKKK."]
icons["hammer"] := [
    "KKKKKKKKKK.",
    "KgggggggGK.",
    "KGGGGGGGGK.",
    "KKKKnNKKKK.",
    "...KnNK....",
    "...KnNK....",
    "...KnNK....",
    "...KnNK....",
    "...KKKK...."]

Crosshair(size, R) {
    rows := [], c := (size - 1) / 2
    loop size {
        y := A_Index - 1, row := ""
        loop size {
            x := A_Index - 1, d := Sqrt((x - c) ** 2 + (y - c) ** 2)
            onArm := (Abs(x - c) <= 0.5 || Abs(y - c) <= 0.5) && d >= R - 4 && d <= R + 4
            armEdge := (Abs(x - c) <= 1.5 || Abs(y - c) <= 1.5) && d >= R - 5 && d <= R + 5
            ch := "."
            if d <= 1.6
                ch := d <= 0.8 ? "f" : "K"
            else if Abs(d - R) <= 0.75 || onArm
                ch := "e"
            else if Abs(d - R) <= 1.6 || armEdge
                ch := "K"
            row .= ch
        }
        rows.Push(row)
    }
    return rows
}

for name, size in Map("cauldron", 64, "handle", 60, "anvil", 64, "hammer", 60) {
    bmp := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", size, "int", size, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g)
    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", 0)
    RLPixelArt(g, Crosshair(size, size = 64 ? 13 : 9), 0, 0, 1, pal)
    ic := icons[name]
    RLPixelArt(g, ic, size - 2 * StrLen(ic[1]), 0, 2, pal)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    clsid := Buffer(16)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    DllCall("gdiplus\GdipSaveImageToFile", "ptr", bmp, "wstr", A_LineFile "\..\" name ".png", "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}
ExitApp
