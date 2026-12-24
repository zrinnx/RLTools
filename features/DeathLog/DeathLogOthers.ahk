#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
#Warn All, Off
#DllLoad mfplat.dll
#DllLoad mfreadwrite.dll
OnError((*) => ExitApp(1))
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
#Include %A_LineFile%\..\DeathLogMp4.ahk
#Include %A_LineFile%\..\..\..\core\DangerLook.ahk
global DOHost := A_Args.Length && IsInteger(A_Args[1]) ? Integer(A_Args[1]) : 0, DOIni := A_Args.Length > 1 ? A_Args[2] : ""
global DODir := A_Temp "\RLTools\DeathLog\others", DOWin := Map(), DOSet := {}, DOCore := "", DOQueue := []
if !DllCall("IsWindow", "ptr", DOHost)
    ExitApp
ProcessSetPriority "BelowNormal"
si := Buffer(24, 0), NumPut("uint", 1, si), DllCall("gdiplus\GdiplusStartup", "ptr*", &DOTok := 0, "ptr", si, "ptr", 0)
DllCall("mfplat\MFStartup", "uint", 0x20070, "uint", 0)
DirCreate DODir
loop files DODir "\*.jpg"
    try FileDelete A_LoopFileFullPath
DOLoad()
OnMessage(0x4A, DOTake)
OnMessage(0x80A2, (*) => (DOLoad(), 0))
OnMessage(0x80A3, (*) => ExitApp())
OnExit(DOClean)
DllCall("PostMessage", "ptr", DOHost, "uint", 0x80A7, "ptr", A_ScriptHwnd, "ptr", 0)
SetTimer () => DllCall("IsWindow", "ptr", DOHost) ? 0 : ExitApp(), 1000
SetTimer DOTick, 10

DOLoad() {
    global DOSet, DOCore
    Get(k, d) => (v := IniRead(DOIni, "DeathLog", k, d), IsNumber(v) ? v + 0 : d)
    at := StrSplit(IniRead(DOIni, "DeathLog", "CombatAt", ""), ",")
    live := IniRead(DOIni, "Accounts", "LiveFight", 0) = 1
    DOSet := {fps: live ? Max(15, Min(30, Get("Fps", 60))) : Max(1, Min(30, Get("OthersFps", 30))), secs: Max(5, Min(120, Get("OthersSecs", 15))), area: Max(20, Min(100, Get("OthersArea", 100)))
        , width: Get("Width", 0), gap: Max(0, Get("Gap", 15)), at: at.Length = 6 ? at : "", png: IniRead(DOIni, "DeathLog", "CombatPng", "")}
    root := RegExReplace(DOIni, "\\[^\\]+$")
    DOSet.refH := DGRefH(root), DOCore := DGCore(DGPng(root))
}
DOClean(*) {
    for h, st in DOWin
        for f in st.frames
            try FileDelete f.file
}

DOInFight(bits, cw, ch, st) {
    core := DOCore
    return DGLook(core, bits, cw, ch, DOSet.refH)
}

DOTick() {
    static busy := false, high := false
    if busy
        return
    busy := true
    try any := DOLookAll()
    finally busy := false
    if any != high
        high := any, ProcessSetPriority(any ? "Normal" : "BelowNormal")
}
DOLookAll() {
    now := A_TickCount, any := false, fg := DllCall("GetForegroundWindow", "ptr"), seen := Map()
    for hwnd in WinGetList("ahk_group Roblox") {
        now := A_TickCount, seen[hwnd] := 1
        if !DOWin.Has(hwnd)
            DOWin[hwnd] := {frames: [], fightAt: -999999, lookAt: 0, nextAt: 0, dc: 0, bmp: 0, bits: 0, w: 0, h: 0}
        st := DOWin[hwnd]
        fighting := now - st.fightAt <= DOSet.gap * 1000 + 2000
        any := any || fighting && hwnd != fg
        look := now - st.lookAt >= 1000, take := fighting && now >= st.nextAt
        if hwnd = fg || WinGetMinMax(hwnd) = -1 || !look && !take
            continue
        if !DOCopy(hwnd, st)
            continue
        if look
            st.lookAt := now, DOInFight(st.bits, st.w, st.h, st) ? st.fightAt := now : 0
        if take || now - st.fightAt <= 1000 {
            st.nextAt := Max(st.nextAt + 1000 // DOSet.fps, now - 20)
            DOKeep(hwnd, st, now)
        }
        while st.frames.Length && now - st.frames[1].t > (DOSet.secs + 20) * 1000 && !DOQueue.Length {
            f := st.frames.RemoveAt(1)
            try FileDelete f.file
        }
    }
    for hwnd, st in DOWin.Clone()
        if !seen.Has(hwnd) && !DOQueue.Length {
            for f in st.frames
                try FileDelete f.file
            if st.dc
                DllCall("DeleteDC", "ptr", st.dc), DllCall("DeleteObject", "ptr", st.bmp)
            DOWin.Delete(hwnd)
        }
    return any
}
DOCopy(hwnd, st) {
    try WinGetClientPos , , &cw, &ch, hwnd
    catch
        return false
    if cw < 64 || ch < 64
        return false
    if cw != st.w || ch != st.h || !st.dc {
        if st.dc
            DllCall("DeleteDC", "ptr", st.dc), DllCall("DeleteObject", "ptr", st.bmp)
        sdc := DllCall("GetDC", "ptr", 0, "ptr"), st.dc := DllCall("CreateCompatibleDC", "ptr", sdc, "ptr"), DllCall("ReleaseDC", "ptr", 0, "ptr", sdc)
        bi := Buffer(40, 0), NumPut("uint", 40, bi, 0), NumPut("int", cw, bi, 4), NumPut("int", -ch, bi, 8), NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
        bits := 0, st.bmp := DllCall("CreateDIBSection", "ptr", st.dc, "ptr", bi, "uint", 0, "ptr*", &bits, "ptr", 0, "uint", 0, "ptr")
        DllCall("SelectObject", "ptr", st.dc, "ptr", st.bmp), st.bits := bits, st.w := cw, st.h := ch
    }
    ok := DllCall("PrintWindow", "ptr", hwnd, "ptr", st.dc, "uint", 3)
    DllCall("GdiFlush")
    return ok
}
DOSame(st) {
    crc := 0, n := st.w * 4, y := 0
    while (y += 16) < st.h
        crc := DllCall("ntdll\RtlComputeCrc32", "uint", crc, "ptr", st.bits + y * n, "uint", n, "uint")
    same := st.HasOwnProp("crc") && st.crc = crc && st.frames.Length && A_TickCount - st.frames[st.frames.Length].t < 500
    st.crc := crc
    return same
}
DOKeep(hwnd, st, now) {
    w := Round(st.w * DOSet.area / 100) & ~1, h := Round(st.h * DOSet.area / 100) & ~1, x := (st.w - w) // 2, y := (st.h - h) // 2
    if DOSame(st)
        return
    bmp := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", st.w * 4, "int", 0x22009, "ptr", st.bits + (y * st.w + x) * 4, "ptr*", &bmp)
    if !bmp
        return
    if DOSet.width >= 160 && DOSet.width < w {
        nw := DOSet.width & ~1, nh := Round(h * nw / w) & ~1, small := DRScaled(bmp, nw, nh)
        DllCall("gdiplus\GdipDisposeImage", "ptr", bmp), bmp := small
    }
    file := DODir "\" hwnd "_" now ".jpg"
    if DRSaveJpg(bmp, file, 70)
        st.frames.Push({t: now, file: file})
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}

DOTake(wParam, lParam, *) {
    if NumGet(lParam, 0, "uptr") != 0x444F || wParam != DOHost
        return
    f := StrSplit(StrGet(NumGet(lParam, A_PtrSize * 2, "ptr"), "UTF-16"), "|")
    if f.Length >= 7 && f[1] = "save"
        DOQueue.Push([Integer(f[2]), Integer(f[3]), Integer(f[4]), f[5], f[6], Integer(f[7])]), SetTimer(DOSaveAll, -1)
    return true
}
DOSaveAll() {
    static running := false
    if running
        return
    running := true
    try while DOQueue.Length
        DOSave(DOQueue[1]*), DOQueue.RemoveAt(1)
    running := false
}
DOSave(from, to, death, mp4, jpg, hwnd) {
    ok := false
    try if DOWin.Has(hwnd) {
        use := [], best := "", bestD := 1 << 62
        for fr in DOWin[hwnd].frames
            if fr.t >= from && fr.t <= to {
                use.Push(fr)
                if Abs(fr.t - death) < bestD
                    best := fr, bestD := Abs(fr.t - death)
            }
        if use.Length >= 2 {
            ok := DRWriteMp4(use, mp4, DOSet.fps)
            if ok && IsObject(best)
                try FileCopy best.file, jpg, true
        }
    }
    DllCall("PostMessage", "ptr", DOHost, "uint", 0x80A6, "ptr", ok ? 1 : 0, "ptr", 0)
}
