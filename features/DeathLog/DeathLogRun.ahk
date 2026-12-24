#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
#Warn All, Off
#DllLoad mfplat.dll
#DllLoad mfreadwrite.dll
OnError((*) => ExitApp(1))
#Include %A_LineFile%\..\..\..\core\FullSpeed.ahk
#Include %A_LineFile%\..\..\..\core\Eye.ahk
#Include %A_LineFile%\..\DeathLogMp4.ahk
global DRHost := A_Args.Length && IsInteger(A_Args[1]) ? Integer(A_Args[1]) : 0, DRIni := A_Args.Length > 1 ? A_Args[2] : ""
global DROver := []
global DRFightFrom := 0
DRFight(w, *) {
    global DRFightFrom := w
    return 0
}
DRKeepMs(now) => DRFightFrom ? Min(Max(DRSet.keep * 1000, now - DRFightFrom + 2000), DRSet.most * 1000) : DRSet.keep * 1000
global DRDir := A_Temp "\RLTools\DeathLog", DRFrames := [], DRBusy := false, DRSet := {fps: 10, width: 0, quality: 70, keep: 200, ov: false}, DRNext := 0, DRJpg := ""
if A_Args.Length > 1 && A_Args[1] = "--test" {
    OnError((e, *) => (FileAppend("error: " e.Message " (" e.What ", line " e.Line ")`n", "*"), ExitApp(2)), -1)
    si := Buffer(24, 0), NumPut("uint", 1, si), DllCall("gdiplus\GdiplusStartup", "ptr*", &tok := 0, "ptr", si, "ptr", 0)
    DllCall("mfplat\MFStartup", "uint", 0x20070, "uint", 0)
    dir := A_Args[2], DirCreate(dir), fr := []
    loop 30 {
        b := 0, g := 0, br := 0
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", 641, "int", 361, "int", 0, "int", 0x22009, "ptr", 0, "ptr*", &b)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", b, "ptr*", &g), DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", 0xFF2A1F14)
        DllCall("gdiplus\GdipCreateSolidFill", "uint", 0xFFE6AB71, "ptr*", &br), DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", br, "int", A_Index * 18, "int", 150, "int", 60, "int", 60)
        DllCall("gdiplus\GdipDeleteBrush", "ptr", br), DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
        DRSaveJpg(b, f := dir "\" A_Index ".jpg", 70), DllCall("gdiplus\GdipDisposeImage", "ptr", b), fr.Push({t: A_Index * 100, file: f})
    }
    if !(sb := DRScreen(0, 0, 32, 32))
        ExitApp 3
    DllCall("gdiplus\GdipDisposeImage", "ptr", sb)
    tone := {b: Buffer(3000 * 48 * 4, 0), n: 3000 * 48}
    loop tone.n
        v := Round(Sin(A_Index * 0.0576) * 6000), NumPut("short", v, "short", v, tone.b, (A_Index - 1) * 4)
    ExitApp DRWriteMp4(fr, dir "\test.mp4", 10, tone) ? 0 : 1
}
if !DllCall("IsWindow", "ptr", DRHost)
    ExitApp
ProcessSetPriority "BelowNormal"
si := Buffer(24, 0), NumPut("uint", 1, si), DllCall("gdiplus\GdiplusStartup", "ptr*", &DRTok := 0, "ptr", si, "ptr", 0)
DllCall("mfplat\MFStartup", "uint", 0x20070, "uint", 0)
DirCreate DRDir
loop files DRDir "\*.jpg"
    try FileDelete A_LoopFileFullPath
DRLoad()
OnMessage(0x4A, DRTake)
OnMessage(0x80A2, (*) => (DRLoad(), 0))
OnMessage(0x80A3, (*) => ExitApp())
OnMessage(0x80A4, DRFight)
DllCall("PostMessage", "ptr", DRHost, "uint", 0x80A0, "ptr", A_ScriptHwnd, "ptr", 0)
OnExit(DRClean)
SetTimer () => DllCall("IsWindow", "ptr", DRHost) ? 0 : ExitApp(), 1000
SetTimer DRTick, 10

DRLoad() {
    global DRSet
    Get(k, d) => (v := IniRead(DRIni, "DeathLog", k, d), IsNumber(v) ? v + 0 : d)
    DRSet := {fps: Max(2, Min(60, Get("Fps", 60))), width: Get("Width", 0), quality: Max(30, Min(95, Get("Quality", 70))), keep: Max(40, Get("Most", 180) + 20), ov: Get("Overlays", 0) = 1}
    cs := IniRead(DRIni, "Features", "Clips", 0) = 1 ? Max(10, Min(120, Get("ClipSecs", 30))) + 10 : 0
    DRSet.most := DRSet.keep
    DRSet.keep := IniRead(DRIni, "Features", "DeathLog", 0) = 1 ? Max(DRSet.keep, cs) : Max(20, cs)
    DSWant(Get("Sound", 1) = 1)
}
DRClean(*) {
    for f in DRFrames
        try FileDelete f.file
    for f in DROver
        try FileDelete f.file
}

DRTick() {
    global DRNext
    DSPoll()
    now := A_TickCount
    if now < DRNext
        return
    DRNext := now + 1000 // DRSet.fps - 4
    DRPrune(now)
    if !(v := EYView()) || NumGet(v, 0, "uint") != 0x59454C52
        return
    NumPut("int64", DllCall("GetTickCount64", "int64"), v, 40)
    if DllCall("GetTickCount64", "int64") - NumGet(v, 32, "int64") > 200 || NumGet(v, 48, "int") = DRSeen()
        return
    DRSeen(NumGet(v, 48, "int"))
    i := NumGet(v, 4, "int"), w := NumGet(v, 8, "int"), h := NumGet(v, 12, "int")
    if w < 16 || h < 16 || w * h * 4 > EYMax
        return
    px := Buffer(w * h * 4)
    DllCall("RtlMoveMemory", "ptr", px, "ptr", v + EYHead + i * EYMax, "uptr", w * h * 4)
    bmp := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", w * 4, "int", 0x22009, "ptr", px, "ptr*", &bmp)
    if !bmp
        return
    DRKeep(bmp, w, h, DRFrames, now "")
    if DRSet.ov && (sb := DRScreen(NumGet(v, 16, "int"), NumGet(v, 20, "int"), w, h))
        DRKeep(sb, w, h, DROver, "o" now)
}
DRKeep(bmp, w, h, list, name) {
    if DRSet.width >= 160 && DRSet.width < w {
        nw := DRSet.width & ~1, nh := Round(h * nw / w) & ~1, small := DRScaled(bmp, nw, nh)
        DllCall("gdiplus\GdipDisposeImage", "ptr", bmp), bmp := small
    }
    file := DRDir "\" name ".jpg"
    if DRSaveJpg(bmp, file, DRSet.quality)
        list.Push({t: A_TickCount, file: file})
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}
DRScreen(x, y, w, h) {
    sdc := DllCall("GetDC", "ptr", 0, "ptr"), mdc := DllCall("CreateCompatibleDC", "ptr", sdc, "ptr")
    hb := DllCall("CreateCompatibleBitmap", "ptr", sdc, "int", w, "int", h, "ptr"), old := DllCall("SelectObject", "ptr", mdc, "ptr", hb, "ptr")
    DllCall("BitBlt", "ptr", mdc, "int", 0, "int", 0, "int", w, "int", h, "ptr", sdc, "int", x, "int", y, "uint", 0x40CC0020)
    DllCall("SelectObject", "ptr", mdc, "ptr", old), DllCall("DeleteDC", "ptr", mdc), DllCall("ReleaseDC", "ptr", 0, "ptr", sdc)
    bmp := 0
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "ptr", hb, "ptr", 0, "ptr*", &bmp)
    DllCall("DeleteObject", "ptr", hb)
    return bmp
}
DRSeen(n := "") {
    static last := -1
    return n = "" ? last : last := n
}
DRPrune(now) {
    if DRBusy
        return
    ms := DRKeepMs(now)
    DSPrune(ms)
    for list in [DRFrames, DROver]
        while list.Length && (now - list[1].t > ms || list = DROver && !DRSet.ov) {
            f := list.RemoveAt(1)
            try FileDelete f.file
        }
}
DRTake(wParam, lParam, *) {
    if NumGet(lParam, 0, "uptr") != 0x444C || wParam != DRHost
        return
    text := StrGet(NumGet(lParam, A_PtrSize * 2, "ptr"), "UTF-16")
    f := StrSplit(text, "|")
    if f.Length >= 6 && f[1] = "save"
        DRQueue.Push([Integer(f[2]), Integer(f[3]), Integer(f[4]), f[5], f[6]]), SetTimer(DRSaveAll, -1)
    return true
}
global DRQueue := []
DRSaveAll() {
    static running := false
    global DRBusy
    if running
        return
    running := true, DRBusy := true
    try while DRQueue.Length
        DRSave(DRQueue.RemoveAt(1)*)
    running := false, DRBusy := false
}
DRSave(from, to, death, mp4, jpg) {
    ok := false
    try {
        use := [], best := "", bestD := 1 << 62
        for fr in DRFrames
            if fr.t >= from && fr.t <= to {
                use.Push(fr)
                if Abs(fr.t - death) < bestD
                    best := fr, bestD := Abs(fr.t - death)
            }
        pcm := use.Length >= 2 ? DSPcm(use[1].t, use[use.Length].t - use[1].t + 1000 // DRSet.fps) : ""
        if use.Length >= 2 {
            ok := DRWriteMp4(use, mp4, DRSet.fps, pcm) || IsObject(pcm) && DRWriteMp4(use, mp4, DRSet.fps)
            if IsObject(best)
                try FileCopy best.file, jpg, true
        }
        over := []
        for fr in DROver
            if fr.t >= from && fr.t <= to
                over.Push(fr)
        if over.Length >= 2
            DRWriteMp4(over, RegExReplace(mp4, "i)\.mp4$", " overlays.mp4"), DRSet.fps, DSPcm(over[1].t, over[over.Length].t - over[1].t + 1000 // DRSet.fps))
    }
    DllCall("PostMessage", "ptr", DRHost, "uint", 0x80A1, "ptr", ok ? 1 : 0, "ptr", 0)
}

