; ============================================================================
;  MacroRecord - records the keyboard and mouse for CreateMacro.ahk, as a small program of its own (exact times: nothing
;  else runs here). It reads Windows' raw input (what the keyboard and mouse themselves send), so keys other macros press
;  aren't recorded, and the camera's turns come as the mouse's own steps. Only while Roblox is the active window.
;    Started with: RLTools' window, the file to write, the record key, the mark key ("" = none), the place this starts.
;    Messages: 0x8081 to RLTools = ready (wParam = our window), 0x8082 = a picture was marked (its number), 0x8083 = saved
;    (wParam = steps). From RLTools: 0x8084 = stop and save, 0x8085 = stop, save nothing.
;    File: the steps, then a line "[pics]" and the marked pictures (MacroLogic.ahk's lines).
;  Tests: a sixth argument "all" also records keys other programs press, without Roblox.
; ============================================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
CoordMode "Mouse", "Screen"
ProcessSetPriority "High"
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
#Include %A_LineFile%\..\MacroLogic.ahk
#Include %A_LineFile%\..\..\..\core\Screen.ahk
#Include %A_LineFile%\..\..\..\core\Overlay.ahk

if A_Args.Length < 4
    ExitApp
global MCHost := Integer(A_Args[1]), MCFile := A_Args[2], MCAll := A_Args.Length > 4 && A_Args[5] = "all"
global MCSkip := Map(), MCMark := 0                   ; scan codes that aren't part of the macro
for i, k in [A_Args[3], A_Args[4]]
    if k != "" && (sc := GetKeySC(MLBareKey(k)))
        MCSkip[sc] := 1, i = 2 ? MCMark := sc : 0
global MCFreq := 0, MCT0 := 0.0, MCLast := 0.0, MCOut := "", MCN := 0, MCPics := "", MCPicN := 0, MCOn := false, MCDone := false
global MCHeld := Map(), MCHdr := 8 + 2 * A_PtrSize
global MCPins := false                                ; the game held the cursor at some time (MLPinned)
global MCStart := false                               ; it held it before the first step: shift lock or first person
global MCSteps := [], MCFrom := [0, 0], MCLock := false      ; the mouse steps not written down yet
DllCall("QueryPerformanceFrequency", "int64*", &MCFreq)
global MCWin := Gui()                                ; never shown: raw input needs a window
OnMessage(0xFF, MCInput)
OnMessage(0x8084, (*) => (SetTimer(MCSave, -1), 0))
OnMessage(0x8085, (*) => ExitApp())
rid := Buffer(2 * (8 + A_PtrSize), 0)
for i, use in [6, 2]                                 ; keyboard, mouse; also while we're in the background
    o := (i - 1) * (8 + A_PtrSize), NumPut("ushort", 1, "ushort", use, "uint", 0x100, "ptr", MCWin.Hwnd, rid, o)
if !DllCall("RegisterRawInputDevices", "ptr", rid, "uint", 2, "uint", 8 + A_PtrSize)
    ExitApp
MCFocus()
MCT0 := MCNow(), MouseGetPos(&mx, &my), MCFrom := [mx, my]
SetTimer MCFocus, 30
SetTimer () => MCHost && !DllCall("IsWindow", "ptr", MCHost) ? MCSave() : 0, 1000     ; RLTools closed: keep what's there
SetTimer MCSave, -1800000                            ; 30 minutes at most
if MCHost
    DllCall("PostMessage", "ptr", MCHost, "uint", 0x8081, "ptr", A_ScriptHwnd, "ptr", 0)

MCNow() {
    c := 0
    DllCall("QueryPerformanceCounter", "int64*", &c)
    return c * 1000 / MCFreq - MCT0
}

; (Critical: the mouse's messages wait until these are done, so no step is lost or timed wrong)
MCFocus() {
    Critical
    global MCOn, MCStart
    on := MCAll || WinActive("ahk_group Roblox") != 0
    if MCOn && !on                                   ; left Roblox: nothing stays held in the macro
        MCLetGo()
    MCOn := on
    if !MCN && !GetKeyState("RButton", "P")           ; (the right button holds it too)
        MCStart := MLPinned()
    MCMoves()
}

; one step, at time t (the times are rounded from the start, so rounding never adds up)
MCAdd(t, s) {
    global MCLast, MCOut, MCN
    if !MCN
        MCOut := "0.0 lock " (MCStart ? 1 : 0) "`n", MCN := 1
    t := Max(MCLast, Round(t, 1))
    MCOut .= Format("{:.1f} ", t - MCLast) s "`n", MCLast := t, MCN++
}

; the mouse steps since the last look, written down before anything that comes after them: as camera turns while the
; game holds the cursor (each step knows: MLPinned) or the right button is down, else as where the pointer went
MCMoves(all := false) {
    global MCSteps, MCFrom, MCLock
    if !MCSteps.Length || !all && MCNow() - MCSteps[1][1] < 50
        return
    steps := MCSteps, MCSteps := [], dx := 0, dy := 0, last := steps[steps.Length]
    for p in steps
        dx += p[2], dy += p[3]
    look := MCHeld.Has("R")
    if !look && !MCPins {                            ; (a Roblox that doesn't box the cursor in)
        c := MCMiddle()
        look := MCLock := MLLocked(dx, dy, last[4] - MCFrom[1], last[5] - MCFrom[2], last[4] - c[1], last[5] - c[2], MCLock)
    }
    was := 0.0, at := MCFrom
    for i, p in steps {
        if look || p[6]
            (p[2] || p[3]) && MCAdd(p[1], "look " p[2] " " p[3])
        else if (p[1] - was >= 12 || i = steps.Length) && (p[4] != at[1] || p[5] != at[2])
            MCAdd(p[1], "at " MCPlace(p[4], p[5])), was := p[1], at := [p[4], p[5]]
    }
    MCFrom := [last[4], last[5]]
}
; the middle of the game's window
MCMiddle() {
    if !MCAll
        try {
            WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
            return [wx + ww // 2, wy + wh // 2]
        }
    return [-9999, -9999]
}
MCPlace(x, y) {
    if !MCAll
        try {
            WinGetClientPos &wx, &wy, , , "ahk_group Roblox"
            return (x - wx) " " (y - wy)
        }
    return x " " y
}

MCInput(wParam, lParam, *) {
    Critical
    static raw := Buffer(128)
    if MCDone
        return
    size := 128
    if DllCall("GetRawInputData", "ptr", lParam, "uint", 0x10000003, "ptr", raw, "uint*", &size, "uint", MCHdr, "uint") > 128
        return
    t := MCNow()
    if NumGet(raw, 0, "uint") = 1
        MCKey(t, raw)
    else if MCOn
        MCMouse(t, raw)
}

MCKey(t, raw) {
    if !NumGet(raw, 8, "ptr") && !MCAll              ; pressed by a program, not by you
        return
    mk := NumGet(raw, MCHdr, "ushort"), fl := NumGet(raw, MCHdr + 2, "ushort"), vk := NumGet(raw, MCHdr + 6, "ushort")
    if !mk || vk = 255 || fl & 4                     ; (overrun, the fake shift of the arrow keys, Pause)
        return
    sc := mk & 0x7F | (fl & 2 ? 0x100 : 0), name := Format("sc{:03X}", sc), up := fl & 1
    if sc = 0x12A || sc = 0x136
        return
    if MCSkip.Has(sc) {
        if !up && sc = MCMark && !MCHeld.Has("mark") && MCOn
            MCHeld["mark"] := 0, SetTimer(MCMarkPic.Bind(t), -1)
        else if up && MCHeld.Has("mark")
            MCHeld.Delete("mark")
        return
    }
    if up {
        if MCHeld.Has(name)
            MCMoves(true), MCHeld.Delete(name), MCAdd(t, "up " name " " MCName(name))
    } else if MCOn && !MCHeld.Has(name)              ; (a held key repeats: once is enough)
        MCMoves(true), MCHeld[name] := 1, MCAdd(t, "down " name " " MCName(name))
}
MCName(sc) => StrReplace(GetKeyName(sc), " ", "_")

MCMouse(t, raw) {
    global MCPins
    static Btns := [[1, 2, "L"], [4, 8, "R"], [16, 32, "M"], [0x40, 0x80, "X1"], [0x100, 0x200, "X2"]], pt := Buffer(8)
    fl := NumGet(raw, MCHdr, "ushort"), bf := NumGet(raw, MCHdr + 4, "ushort"), bd := NumGet(raw, MCHdr + 6, "short")
    dx := NumGet(raw, MCHdr + 12, "int"), dy := NumGet(raw, MCHdr + 16, "int")
    if fl & 1                                        ; (a tablet or remote desktop: places, not steps)
        dx := 0, dy := 0
    if dx || dy || fl & 1 {
        DllCall("GetCursorPos", "ptr", pt)
        cx := NumGet(pt, 0, "int"), cy := NumGet(pt, 4, "int"), pin := MLPinned(), MCPins := MCPins || pin
        ; each step of a 1000 Hz mouse by itself, a faster mouse's steps together
        if MCSteps.Length && t - MCSteps[MCSteps.Length][1] < 0.8 && MCSteps[MCSteps.Length][6] = pin
            p := MCSteps[MCSteps.Length], p[2] += dx, p[3] += dy, p[4] := cx, p[5] := cy
        else
            MCSteps.Push([t, dx, dy, cx, cy, pin])
        MCMoves()
    }
    if !bf
        return
    for b in Btns
        MCBtn(t, b[3], bf & b[1], bf & b[2])
    if bf & 0x400
        MCMoves(true), MCAdd(t, "wheel " bd)
}

MCBtn(t, b, down, up) {
    if down && !MCHeld.Has(b) {
        if !MCAll && !MCOverGame()                   ; a click on one of our own panels isn't part of it
            return
        MCMoves(true), MCHeld[b] := 1
        DllCall("GetCursorPos", "ptr", pt := Buffer(8))
        MCAdd(t, "press " b " " MCPlace(NumGet(pt, 0, "int"), NumGet(pt, 4, "int")))
    }
    if up && MCHeld.Has(b)
        MCMoves(true), MCHeld.Delete(b), MCAdd(t, "release " b)
}
MCOverGame() {
    MouseGetPos , , &win
    try return win = WinActive("ahk_group Roblox") || InStr("RobloxPlayerBeta.exe Windows10Universal.exe", WinGetProcessName(win))
    return true
}

; the mark key: the 40 x 40 px round the pointer; the macro goes on there once it sees them again
MCMarkPic(t) {
    Critical
    global MCPicN, MCPics
    MCMoves(true)
    MouseGetPos &x, &y
    gr := RLTGrab(x - 20, y - 20, 40, 40), MCPicN++
    MCPics .= MCPicN " " MCPlace(x - 20, y - 20) " 40 40 " MLB64(MLPack(gr)) "`n"
    MCAdd(Max(t, MCLast), "wait " MCPicN)
    if MCHost
        DllCall("PostMessage", "ptr", MCHost, "uint", 0x8082, "ptr", MCPicN, "ptr", 0)
}

MCLetGo() {
    MCMoves(true)
    t := MCNow()
    for k in [MCHeld*]
        if k != "mark"
            MCHeld.Delete(k), MCAdd(t, SubStr(k, 1, 2) = "sc" ? "up " k " " MCName(k) : "release " k)
}

MCSave() {
    Critical
    global MCDone
    if MCDone
        return
    MCLetGo()
    MCDone := true
    try FileDelete MCFile
    FileAppend MCOut "[pics]`n" MCPics, MCFile, "UTF-8"
    if MCHost
        DllCall("PostMessage", "ptr", MCHost, "uint", 0x8083, "ptr", MCN, "ptr", 0)
    ExitApp
}
