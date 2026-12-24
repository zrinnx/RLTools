#Requires AutoHotkey v2.0
#SingleInstance Off
#Include %A_LineFile%\..\..\..\core\OneOnly.ahk
#NoTrayIcon
#Warn All, Off
#DllLoad mfplat.dll
#DllLoad mfplay.dll
OnError((e, *) => (PLTest ? FileAppend("error: " e.Message " (line " e.Line ")`n", "*") : 0, ExitApp(1)))
global PLTest := A_Args.Length > 1 && A_Args[1] = "--test"
CoordMode "Mouse", "Screen"
#Include %A_LineFile%\..\..\..\core\Screen.ahk
#Include %A_LineFile%\..\..\..\core\Overlay.ahk
#Include %A_LineFile%\..\..\..\core\RLStyle.ahk
#Include %A_LineFile%\..\DeathLogFile.ahk
global PLHost := PLTest || !A_Args.Length ? 0 : Integer(A_Args[1]), PLIni := PLTest || A_Args.Length < 2 ? "" : A_Args[2]
global PLBase := PLTest ? RegExReplace(A_Args[2], "i)\.mp4$") : A_Args.Length > 2 ? A_Args[3] : ""
global PLMidX := A_Args.Length > 4 ? Integer(A_Args[4]) : A_ScreenWidth // 2, PLMidY := A_Args.Length > 4 ? Integer(A_Args[5]) : A_ScreenHeight // 2
if !FileExist(PLBase ".mp4") || !PLTest && !DllCall("IsWindow", "ptr", PLHost)
    ExitApp 1
DllCall("LoadLibrary", "str", "gdiplus")
plSi := Buffer(24, 0), NumPut("uint", 1, plSi), plTok := 0
DllCall("gdiplus\GdiplusStartup", "ptr*", &plTok, "ptr", plSi, "ptr", 0)
DllCall("mfplat\MFStartup", "uint", 0x20070, "uint", 0)
if PLIni != ""
    RLThemeLoad(PLIni)
RL.swap := PLIni != "" && IniRead(PLIni, "RLTools", "SwapShades", 0) = 1

R(k) => IniRead(PLBase ".ini", "Death", k, "")
global PLRec := {account: R("Account"), kind: R("Kind"), time: R("Time"), window: R("Window")}
global PLFps := Max(1, PLIni = "" ? 30 : Integer(IniRead(PLIni, "DeathLog", PLRec.window = "other" ? "OthersFps" : "Fps", 30)))
global PLTo := -1, PLToAt := 0
global PLOv := false, PLP := 0, PLGo := false, PLEnd := false, PLWant := false, PLAsked := 0, PLEndAsk := 0, PLFrom := 0, PLReloads := 0, PLSeen := "", PLNull := Buffer(16, 0)
global PLVw := 768, PLVh := 432, PLW := PLVw + 24, PLH := PLVh + 40 + 44 + 46, PLBy := 40 + PLVh + 8
global PLWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +0x02000000", "Death Log clip")
PLWin.BackColor := "2A1F14", PLWin.MarginX := 0, PLWin.MarginY := 0
global PLVid := PLWin.AddText("x12 y40 w" PLVw " h" PLVh " +0x04000000")
global PLPic := PLWin.AddPicture("x0 y0 w" PLW " h" PLH " +0xE +0x04000000")
PLVid.OnEvent("Click", (*) => PLPlay()), PLVid.OnEvent("DoubleClick", (*) => PLPlay())
PLPic.OnEvent("Click", PLClick), PLPic.OnEvent("DoubleClick", PLClick)
PLWin.OnEvent("Escape", (*) => PLShut()), PLWin.OnEvent("Close", (*) => PLShut())
HotIf (*) => WinActive("ahk_id " PLWin.Hwnd)
for k in ["Left", "Right", "+Left", "+Right"]
    Hotkey k, PLKey.Bind(k)
Hotkey "Space", (*) => PLPlay()
HotIf
PLDraw()
if PLTest {
    PLWin.Show("NA x-6000 y100 w" PLW " h" PLH)
    ExitApp PLTry()
}
PLWin.Show("x" PLMidX - PLW // 2 " y" Max(0, PLMidY - PLH // 2) " w" PLW " h" PLH)
PLOv := PLArg("ov", 0) = 1
if !PLLoad() {
    Run '"' PLFile() '"'
    ExitApp
}
PLFrom := PLArg("from", 0)
SetTimer PLTick, 100
SetTimer () => DllCall("IsWindow", "ptr", PLHost) ? 0 : PLShut(), 1000

PLFile() => PLBase (PLOv ? " overlays" : "") ".mp4"
PLShut() {
    PLWin.Hide()
    SetTimer () => ProcessClose(DllCall("GetCurrentProcessId")), -1500
    if PLP
        try ComCall(38, PLP)
    ExitApp
}
PLLoad() {
    global PLP, PLGo := false, PLEnd := false
    if PLP
        try ComCall(38, PLP), ObjRelease(PLP)
    PLP := 0, p := 0
    try DllCall("mfplay\MFPCreateMediaPlayer", "wstr", PLFile(), "int", 0, "uint", 0, "ptr", 0, "ptr", PLVid.Hwnd, "ptr*", &p, "hresult")
    PLP := p
    return p != 0
}
PLState() {
    s := 0
    if PLP
        try ComCall(13, PLP, "uint*", &s)
    return s
}
PLNum(call) {
    v := Buffer(24, 0)
    if !PLP || ComCall(call, PLP, "ptr", PLNull, "ptr", v, "int") < 0
        return 0
    return NumGet(v, 8, "int64") / 1e7
}
PLPos() => PLTo >= 0 ? PLTo : PLNum(8)
PLLen() => PLNum(9)
PLSeek(t) {
    if !PLP || (len := PLLen()) <= 0
        return
    global PLEnd := false, PLTo := Max(0, Min(len - 0.05, t))
    if (wait := 90 - (A_TickCount - PLToAt)) <= 0
        PLSeekNow()
    else
        SetTimer PLSeekNow, -wait
    PLDraw()
}
PLSeekNow() {
    global PLTo, PLToAt
    if !PLP || PLTo < 0
        return
    v := Buffer(24, 0), NumPut("ushort", 20, v), NumPut("int64", Round(PLTo * 1e7), v, 8)
    PLTo := -1, PLToAt := A_TickCount, ComCall(7, PLP, "ptr", PLNull, "ptr", v, "int")
}
PLAgain(at) {
    global PLReloads += 1
    if PLTest
        return FileAppend("(stuck at " Round(at, 2) ")`n", "*")
    n := PLArg("again", 0)
    if n >= 2
        return
    WinGetPos &x, &y, , , PLWin
    Run '"' A_AhkPath '" "' A_ScriptFullPath '" ' PLHost ' "' PLIni '" "' PLBase '" ' (x + PLW // 2) ' ' (y + PLH // 2) ' from=' Round(at, 2) ' again=' (n + 1) (PLOv ? " ov=1" : "")
    ProcessClose DllCall("GetCurrentProcessId")
}
PLArg(k, d) {
    for a in A_Args
        if SubStr(a, 1, StrLen(k) + 1) = k "="
            return Number(SubStr(a, StrLen(k) + 2))
    return d
}
PLPlay() {
    if PLEnd
        PLSeek(0)
    if !PLP
        return
    PLSeekNow()
    global PLWant := on := !PLWant
    ComCall(on ? 3 : 4, PLP, "int")
    global PLAsked := on ? A_TickCount : 0, PLEndAsk := PLPos()
    SetTimer PLDraw, -60
}
PLTick() {
    global PLGo, PLEnd, PLWant, PLAsked, PLFrom, PLReloads
    if !PLGo && PLState() = 1
        PLGo := true, PLWant := true, (PLFrom > 0 ? PLSeek(PLFrom) : 0), PLFrom := 0, ComCall(3, PLP, "int")
    else if PLWant && PLAsked && PLState() != 2 {
        if PLGo && A_TickCount - PLAsked > 900
            PLAsked := 0, PLAgain(PLEndAsk)
    } else if PLStuck()
        PLAgain(PLPos())
    else if PLAsked
        PLAsked := 0
    else if PLGo && PLState() = 1
        ComCall(3, PLP, "int"), PLSeek(PLLen()), PLSeekNow(), ComCall(4, PLP, "int"), PLEnd := true, PLWant := false
    if PLWant && PLState() = 2 && PLLen() - PLPos() < 0.3
        SetTimer PLLast, 10
    if PLState() = 3
        ComCall(32, PLP, "int")
    if Round(PLPos(), 1) "|" (PLWant ? 2 : 3) != PLSeen
        PLDraw()
}
PLStuck() {
    static was := -1, since := 0
    pos := PLNum(8)
    if !PLWant || !PLGo || pos != was || A_TickCount - PLToAt < 1200 || PLLen() - pos < 0.4
        return (was := pos, since := A_TickCount, false)
    if A_TickCount - since < 1200
        return false
    since := A_TickCount
    return true
}
PLLast() {
    if !PLWant || PLState() != 2 || PLLen() - PLPos() > 0.5
        return SetTimer(PLLast, 0)
    if PLLen() - PLPos() > 0.07
        return
    SetTimer PLLast, 0
    ComCall(4, PLP, "int"), PLSeek(PLLen()), PLSeekNow()
    global PLEnd := true, PLWant := false
}
PLKey(k, *) {
    static last := "", at := 0, n := 0
    n := k = last && A_TickCount - at < 250 ? n + 1 : 0, last := k, at := A_TickCount
    if SubStr(k, 1, 1) = "+" {
        global PLAsked := 0, PLWant
        if PLWant
            ComCall(4, PLP, "int"), PLWant := false
        d := (1 + n // 6) / PLFps
    } else
        d := 5 * (1 + n // 8)
    PLSeek(PLPos() + (InStr(k, "Left") ? -d : d))
}
PLButtons() {
    b := [["show", "SHOW IN FILES", 12, 130], ["copy", "COPY", 148, 80]]
    if FileExist(PLBase " overlays.mp4")
        b.Push(["ov", PLOv ? "WITH OVERLAYS" : "WITHOUT OVERLAYS", 234, 150])
    b.Push(["own", "OPEN IN YOUR PLAYER", PLW - 290, 186], ["close", "CLOSE", PLW - 92, 80])
    return b
}
PLTime(s) => Format("{}:{:02}.{}", Floor(s) // 60, Mod(Floor(s), 60), Floor(Mod(s, 1) * 10))
PLDraw() {
    global PLSeen
    pw := PLW, ph := PLH, r := PLRec, pos := PLPos(), len := PLLen(), st := PLWant ? 2 : 3, y := PLBy
    PLSeen := Round(pos, 1) "|" st, bmp := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", pw, "int", ph, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 3), DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", g, "int", 5)
    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", RLCol(RL.panel))
    RLFrame(g, 0, 0, pw, ph, false)
    RLTextFit(g, r.account (r.kind = "wiped" ? "  ·  WIPED" : "") "  ·  " (r.time ~= "^\d{14}$" ? FormatTime(r.time, "d MMM yyyy  HH:mm") : ""), 14, 8, pw - 28, 24, 13, RL.gold, 0)
    RLChamfer(g, 10, 38, PLVw + 4, PLVh + 4, 0, 0xFF000000)
    RLBox(g, 12, y, 34, 30, st = 2 ? "selected" : "normal")
    if st = 2
        RLChamfer(g, 23, y + 8, 4, 14, 0, RL.ink), RLChamfer(g, 31, y + 8, 4, 14, 0, RL.ink)
    else
        RLPixelArt(g, ["K...", "KK..", "KKK.", "KKKK", "KKK.", "KK..", "K..."], 24, y + 8, 2, Map("K", RL.ink))
    bx := 56, bw := pw - 56 - 140, f := len > 0 ? Min(1, pos / len) : 0
    RLChamfer(g, bx, y + 12, bw, 6, 1, 0xFF1B130B), RLChamfer(g, bx, y + 12, Round(bw * f), 6, 1, RL.copper)
    RLChamfer(g, bx + Round(bw * f) - 5, y + 6, 10, 18, 2, RL.fill)
    RLTextFit(g, PLTime(pos) " / " PLTime(len), pw - 132, y, 120, 30, 11, RL.gold, 2, 8)
    RLTextFit(g, "← → 5 s   ·   Shift+← → one picture   ·   Space plays / pauses   ·   hold to go faster", 14, y + 32, pw - 28, 16, 9, 0xFFB8A488, 1, 7)
    for b in PLButtons()
        RLBox(g, b[3], ph - 38, b[4], 28, b[1] = "ov" && PLOv ? "selected" : "normal"), RLTextFit(g, b[2], b[3] + 3, ph - 38, b[4] - 6, 28, 12, RL.ink, 1, 8)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    RLPicSet(PLPic, bmp, RL.panel), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}
PLClick(*) {
    MouseGetPos &mx, &my
    WinGetPos &wx, &wy, , , PLWin
    x := mx - wx, y := my - wy
    if y >= PLH - 38 && y < PLH - 10
        for b in PLButtons()
            if x >= b[3] && x < b[3] + b[4]
                return PLDo(b[1])
    if y >= PLBy && y < PLBy + 30 {
        if x < 50
            return PLPlay()
        if x >= 50 && x < PLW - 134 {
            PLBarAt(x)
            SetTimer PLDrag, 30
            return
        }
    }
    if GetKeyState("LButton", "P")
        PostMessage(0xA1, 2, , , PLWin)
}
PLDo(what) {
    global PLOv
    switch what {
        case "show": Run 'explorer.exe /select,"' PLFile() '"'
        case "copy": DLCopyFile(PLFile()), ToolTip("Copied: paste it into Discord, a chat or a folder."), SetTimer(() => ToolTip(), -2500)
        case "ov": PLOv := !PLOv, PLLoad(), PLDraw()
        case "own":
            if PLWant
                PLPlay()
            Run '"' PLFile() '"'
        case "close": PLShut()
    }
}
PLBarAt(x) => PLSeek(Max(0, Min(1, (x - 56) / (PLW - 56 - 140))) * PLLen())
PLDrag() {
    static last := ""
    if !GetKeyState("LButton", "P")
        return (last := "", SetTimer(PLDrag, 0))
    MouseGetPos &mx
    if mx = last
        return
    last := mx
    WinGetPos &wx, , , , PLWin
    PLBarAt(mx - wx)
}
PLTry() {
    Say(s, ok) => (FileAppend((ok ? "ok   " : "FAIL ") s "`n", "*"), bad += ok ? 0 : 1)
    bad := 0, Say("the player opens the clip", PLLoad()), t := A_TickCount
    while PLState() != 1 && A_TickCount - t < 5000
        Sleep 20
    Say("it loads (" Round(PLLen(), 2) " s)", PLLen() > 0), PLP ? ComCall(20, PLP, "float", 0, "int") : 0
    len := PLLen(), PLTick(), Sleep(500)
    Say("it plays by itself (" Round(PLPos(), 2) ")", PLState() = 2 && PLPos() > 0.1)
    Say("the picture shows", PLLit() > 30)
    t := A_TickCount
    loop 40
        PLSeek(Mod(A_Index * 0.7, len)), Sleep(10)
    Say("40 quick jumps never wait (" A_TickCount - t " ms)", A_TickCount - t < 4000)
    PLSeek(len - 0.4), Sleep(1500)
    PLTick(), Sleep(400), Say("it ends on its last picture, paused (" PLState() ", " Round(PLPos(), 2) ")", PLState() = 3 && PLPos() > len - 0.3 && PLLit() > 30)
    PLSeek(0.5), Sleep(300), Say("a jump back from there shows (" Round(PLPos(), 2) ")", PLState() = 3 && Abs(PLPos() - 0.5) < 0.1 && PLLit() > 30)
    SetTimer PLTick, 100
    loop 3 {
        PLSeek(0), PLPlay(), Sleep(800), Say("plays again from the start at its own speed (" Round(PLPos(), 2) ")", PLState() = 2 && PLPos() > 0.1 && PLPos() < 1.4)
        PLSeek(len - 0.4), Sleep(1300), Say("and ends on its last picture (" PLState() ")", PLState() = 3 && PLPos() > len - 0.3)
    }
    try ComCall(38, PLP)
    return bad ? 1 : 0
}
PLLit() {
    dc := DllCall("GetDC", "ptr", 0, "ptr"), m := DllCall("CreateCompatibleDC", "ptr", dc, "ptr"), b := DllCall("CreateCompatibleBitmap", "ptr", dc, "int", PLW, "int", PLH, "ptr")
    o := DllCall("SelectObject", "ptr", m, "ptr", b, "ptr"), DllCall("PrintWindow", "ptr", PLWin.Hwnd, "ptr", m, "uint", 2), n := 0
    loop 100
        c := DllCall("GetPixel", "ptr", m, "int", 12 + Mod(A_Index * 37, PLVw), "int", 40 + Mod(A_Index * 61, PLVh), "uint"), n += (c & 255) + (c >> 8 & 255) + (c >> 16 & 255) > 30
    DllCall("SelectObject", "ptr", m, "ptr", o), DllCall("DeleteObject", "ptr", b), DllCall("DeleteDC", "ptr", m), DllCall("ReleaseDC", "ptr", 0, "ptr", dc)
    return n
}
