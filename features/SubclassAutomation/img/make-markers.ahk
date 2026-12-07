; ============================================================================
;  Draws the Alchemist / Blacksmith placement crosshairs (user, 2026-11-30): menu-styled copper crosshairs with
;  a pixel-art icon at the top right. cauldron.png (Alchemist water: a cauldron, no colour), handle.png (a wooden
;  tasting spoon), anvil.png, hammer.png. The crosshair's centre is the image's centre, as before.
;  Run: AutoHotkey64.exe make-markers.ahk  (writes the four PNGs next to this file, then quits)
; ============================================================================
#Requires AutoHotkey v2.0
#Warn All, StdOut
#NoTrayIcon
#Include %A_LineFile%\..\..\..\..\core\RLStyle.ahk
OnError((e, *) => (FileAppend("ERROR " e.Message " (line " e.Line ")`n", "*"), ExitApp(2)))   ; never a dialog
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

; the crosshair: a copper ring with a dark outline, four ticks pointing in, a peach dot in the middle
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

; water / anvil: 64 px, ring 13; handle / hammer: 60 px, ring 9 (the icon, 22 px, fits in the corner)
for name, size in Map("cauldron", 64, "handle", 60, "anvil", 64, "hammer", 60) {
    bmp := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", size, "int", size, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g)
    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", 0)
    RLPixelArt(g, Crosshair(size, size = 64 ? 13 : 9), 0, 0, 1, pal)
    ic := icons[name]
    RLPixelArt(g, ic, size - 2 * StrLen(ic[1]), 0, 2, pal)          ; the icon, 2x, in the top-right corner
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    clsid := Buffer(16)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    DllCall("gdiplus\GdipSaveImageToFile", "ptr", bmp, "wstr", A_LineFile "\..\" name ".png", "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}
ExitApp
