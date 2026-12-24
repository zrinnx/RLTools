#Requires AutoHotkey v2.0
#SingleInstance Off
#Include %A_LineFile%\..\OneOnly.ahk
#NoTrayIcon
#Warn All, Off
OnError((*) => ExitApp(1))
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
#Include %A_LineFile%\..\Eye.ahk
global ERHost := A_Args.Length ? Integer(A_Args[1]) : 0
if !DllCall("IsWindow", "ptr", ERHost)
    ExitApp
ProcessSetPriority "AboveNormal"
DllCall("winmm\timeBeginPeriod", "uint", 1)
global ERMap := DllCall("CreateFileMapping", "ptr", -1, "ptr", 0, "uint", 0x4, "uint", 0, "uint", EYHead + 2 * EYMax, "str", EYName, "ptr")
global ERView := DllCall("MapViewOfFile", "ptr", ERMap, "uint", 0x6, "uint", 0, "uint", 0, "uptr", 0, "ptr")
if !ERView
    ExitApp
global ER := {dc: 0, bmp: [0, 0], w: 0, h: 0, i: 0, n: 0}
NumPut("int64", DllCall("GetTickCount64", "int64"), ERView, 40)
NumPut("uint", 0x59454C52, ERView, 0)
SetTimer () => DllCall("IsWindow", "ptr", ERHost) && WinExist("ahk_group Roblox") ? 0 : ExitApp(), 2000
SetTimer ERTick, 15

ERTick() {
    now := DllCall("GetTickCount64", "int64")
    if now - NumGet(ERView, 40, "int64") > 2000
        return
    hwnd := DllCall("GetForegroundWindow", "ptr")
    if !WinExist("ahk_id " hwnd " ahk_group Roblox") || WinGetMinMax(hwnd) = -1
        return
    try WinGetClientPos &cx, &cy, &cw, &ch, hwnd
    catch
        return
    if cw < 1 || ch < 1 || cw * ch * 4 > EYMax
        return
    if cw != ER.w || ch != ER.h
        ERMake(cw, ch)
    i := 1 - ER.i
    old := DllCall("SelectObject", "ptr", ER.dc, "ptr", ER.bmp[i + 1], "ptr")
    ok := DllCall("PrintWindow", "ptr", hwnd, "ptr", ER.dc, "uint", 3)
    DllCall("GdiFlush"), DllCall("SelectObject", "ptr", ER.dc, "ptr", old)
    if !ok
        return
    NumPut("int", cw, ERView, 8), NumPut("int", ch, ERView, 12), NumPut("int", cx, ERView, 16), NumPut("int", cy, ERView, 20)
    NumPut("int64", hwnd, ERView, 24), NumPut("int64", DllCall("GetTickCount64", "int64"), ERView, 32)
    NumPut("int", i, ERView, 4), NumPut("int", ER.n += 1, ERView, 48), ER.i := i
}
ERMake(w, h) {
    if !ER.dc {
        sdc := DllCall("GetDC", "ptr", 0, "ptr"), ER.dc := DllCall("CreateCompatibleDC", "ptr", sdc, "ptr"), DllCall("ReleaseDC", "ptr", 0, "ptr", sdc)
    }
    NumPut("int64", 0, ERView, 32)
    bi := Buffer(40, 0)
    NumPut("uint", 40, bi, 0), NumPut("int", w, bi, 4), NumPut("int", -h, bi, 8), NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
    loop 2 {
        if ER.bmp[A_Index]
            DllCall("DeleteObject", "ptr", ER.bmp[A_Index])
        bits := 0
        ER.bmp[A_Index] := DllCall("CreateDIBSection", "ptr", ER.dc, "ptr", bi, "uint", 0, "ptr*", &bits, "ptr", ERMap, "uint", EYHead + (A_Index - 1) * EYMax, "ptr")
    }
    ER.w := w, ER.h := h
}
