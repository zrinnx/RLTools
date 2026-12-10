; ============================================================================
;  GateSlashRun - Gate Autofill's "press / by itself", as a small program of its own (GateAutofill.ahk starts and stops it).
;  Why on its own (2026-12-09): inside RLTools its looks and key-ups waited for whatever RLTools was doing. On the user's
;  slower Windows 10 PC the "/" came only now and then, and keeping you moving while it pressed it failed now and then
;  too (the same fix as Backwards Run's keys). Here nothing else runs.
;    It looks for the Gate box (its taught title, gate-title.png) every 40 / 20 / 10 ms (NORMAL / FAST / INSTANT). When it
;    opens, it presses "/" once, unless you're typing already; NORMAL and FAST wait until you let go of the movement keys
;    and the mouse. INSTANT doesn't wait: held keys keep you moving, their repeats don't type into the box, and letting go
;    of one reaches Roblox at once (GSHoldBack).
;  Started with RLTools' window and settings.ini as its arguments. Messages: it sends 0x8041 (its window) and 0x8045 ("/"
;  pressed) there; RLTools sends 0x8042 (wParam: 1 = paused (off, suspended, potions, a box setup), 2 = typing; lParam:
;  the speed), 0x8044 (the title or its spot changed: read them again) and 0x8043 (exit). It ends by itself with RLTools.
; ============================================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
ProcessSetPriority "High"
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
#Include %A_LineFile%\..\GateMatch.ahk
#Include %A_LineFile%\..\..\..\core\Screen.ahk
#Include %A_LineFile%\..\..\..\core\Overlay.ahk

global GSHost := A_Args.Length ? Integer(A_Args[1]) : 0, GSIni := A_Args.Length > 1 ? A_Args[2] : ""
global GSPng := RegExReplace(A_LineFile, "\\[^\\]+$") "\gate-title.png"
global GSPaused := true, GSTyping := false, GSSpeed := 0, GSTitle := "", GSAt := "", GSNextLook := 0, GSNextFind := 0
global GSSt := {seen: 0, done: false}
if !DllCall("IsWindow", "ptr", GSHost)
    ExitApp
DllCall("LoadLibrary", "str", "gdiplus")
gsSi := Buffer(24, 0), NumPut("uint", 1, gsSi), gsTok := 0
DllCall("gdiplus\GdiplusStartup", "ptr*", &gsTok, "ptr", gsSi, "ptr", 0)
GSReload()
OnMessage(0x8042, GSState)
OnMessage(0x8043, (*) => ExitApp())
OnMessage(0x8044, (*) => (GSReload(), 0))
DllCall("PostMessage", "ptr", GSHost, "uint", 0x8041, "ptr", A_ScriptHwnd, "ptr", 0)
SetTimer () => DllCall("IsWindow", "ptr", GSHost) ? 0 : ExitApp(), 500
SetTimer GSTick, 40

GSState(wParam, lParam, *) {
    global GSPaused, GSTyping, GSSpeed
    GSPaused := (wParam & 1) != 0, GSTyping := (wParam & 2) != 0
    if lParam != GSSpeed
        GSSpeed := Max(0, Min(2, lParam)), SetTimer(GSTick, [40, 20, 10][GSSpeed + 1])
    return 0
}
GSReload() {
    global GSTitle := "", GSAt := ""
    if GSIni != "" && RegExMatch(IniRead(GSIni, "GateAutofill", "TitleSpot", ""), "^(-?\d+),(-?\d+)$", &m)
        GSAt := [Integer(m[1]), Integer(m[2])]
}
GSRoblox() => WinActive("ahk_group Roblox")

; you pressed "/" yourself, or ended typing: seen here at once (RLTools tells the rest, e.g. a click)
#HotIf GSRoblox()
~/:: {
    global GSTyping := true
}
~Enter::
~NumpadEnter::
~Esc Up:: {                                          ; (a click: RLTools tells, no LButton hotkey here)
    global GSTyping := false
}
#HotIf

GSTick() {
    global GSTyping
    if GSPaused || !GSRoblox()
        return
    open := GSBoxSeen(), mouse := false, keys := []
    if open && !GSSt.done {
        for k in ["w", "a", "s", "d", "q", "e", "f", "g", "Space"]
            if GetKeyState(k, "P")
                keys.Push(k)
        mouse := GetKeyState("LButton", "P") || GetKeyState("RButton", "P")
    }
    if !GASlashStep(GSSt, open, GSTyping, mouse || GSSpeed < 2 && keys.Length, GSSpeed ? 1 : 2, 320)
        return
    if keys.Length
        GSHoldBack(keys)                             ; (first: a repeat can't slip into the box meanwhile)
    SetKeyDelay 0, 20
    SendEvent "/"
    GSTyping := true
    DllCall("PostMessage", "ptr", GSHost, "uint", 0x8045, "ptr", 0, "ptr", 0)    ; RLTools listens like after your own "/"
}

; is the Gate box on screen? Where it was last time, give or take 2 px (quick); now and then a picture search in the middle;
; the slow search only until its spot is known (GABoxSeen in GateAutofill.ahk does the same for typing autofill)
GSBoxSeen() {
    global GSTitle, GSAt, GSNextLook, GSNextFind
    if !IsObject(GSTitle) {
        if !FileExist(GSPng) || !(b := RLTLoadImage(GSPng))
            return false
        GSTitle := GATitleCells(RLTBitmapPixels(b))
        DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    }
    try WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
    catch
        return false
    t := GSTitle, mx := wx + ww // 2, my := wy + wh // 2
    if IsObject(GSAt) {
        gw := t.w + 4, gh := t.h + 4
        if IsObject(at := GATitleFind(t, {w: gw, h: gh, buf: RLTGrab(mx + GSAt[1] - 2, my + GSAt[2] - 2, gw, gh).buf})) {
            if at[1] != 2 || at[2] != 2
                GSAt := [GSAt[1] + at[1] - 2, GSAt[2] + at[2] - 2]
            return true
        }
    }
    if A_TickCount < GSNextLook
        return false
    GSNextLook := A_TickCount + (IsObject(GSAt) ? [1000, 600, 300][GSSpeed + 1] : 600)
    half := t.w // 2 + 80
    hit := false
    try hit := ImageSearch(&fx, &fy, Max(wx, mx - half), wy + wh // 8, Min(wx + ww, mx + half), wy + wh * 5 // 8, "*60 *TransFF00FF " GSPng)
    if !hit || !GATitleHere(t, RLTGrab(fx, fy, t.w, t.h)) {
        if IsObject(GSAt) || A_TickCount < GSNextFind
            return false
        GSNextFind := A_TickCount + 1500
        x0 := mx - t.w // 2 - 6, y0 := wy + wh // 8, gw := t.w + 12, gh := wh // 2
        if !IsObject(at := GATitleFind(t, {w: gw, h: gh, buf: RLTGrab(x0, y0, gw, gh).buf}))
            return false
        fx := x0 + at[1], fy := y0 + at[2]
    }
    GSAt := [fx - mx, fy - my]
    return true
}

; INSTANT: keys still held down keep you moving, as with your own "/" (user, 2026-12-09), but their repeats don't type into
; the box. Letting go of one reaches Roblox at once (you stop), and pressing it again types it ("s" let go of, then "sk").
GSHoldBack(keys) {
    static guard := "", left := Map()
    if IsObject(guard)
        guard.Stop()
    guard := InputHook("V L0 T10"), left.Clear()   ; V: every other key types as usual (without it, all typing waited)
    guard.MinSendLevel := 1                          ; (never our own keys)
    for k in keys
        guard.KeyOpt("{" k "}", "SN"), left[GetKeyVK(k)] := k
    guard.OnKeyUp := Up
    guard.OnEnd := Ended
    guard.Start()
    Up(ih, vk, sc) {
        if !left.Has(vk)
            return
        k := left.Delete(vk)
        ih.KeyOpt("{" k "}", "-S -N")
        SendEvent "{" k " up}"                       ; its key-up was held back: Roblox gets it now
        if !left.Count
            ih.Stop()
    }
    Ended(ih) {                                      ; (10 s, or a new box): none stays held in Roblox
        for vk, k in left.Clone()
            if !GetKeyState(k, "P")
                SendEvent "{" k " up}"
        left.Clear()
    }
}
