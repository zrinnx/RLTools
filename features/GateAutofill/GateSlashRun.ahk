; ============================================================================
;  GateSlashRun - Gate Autofill's "press / by itself", as a small program of its own (GateAutofill.ahk starts and stops it).
;  Why on its own (2026-12-09): inside RLTools its looks and key-ups waited for whatever RLTools was doing. On the user's
;  slower Windows 10 PC the "/" came only now and then, and keeping you moving while it pressed it failed now and then
;  too (the same fix as Backwards Run's keys). Here nothing else runs.
;    It looks for the Gate box (its taught title, gate-title.png) every 40 / 20 / 10 ms (NORMAL / FAST / INSTANT). When it
;    opens, it presses "/" once, unless you're typing already. Held keys keep you moving at every speed (user, 2026-12-15;
;    before, only INSTANT): their repeats don't type into the box, and letting go of one reaches Roblox at once (GSHoldBack).
;    Only a held left button is waited for (a click outside the box closes its typing); turning with the right one is fine.
;  It also draws the quick-selection menu (2026-12-10): numbered buttons under the Gate box while it's open (RLTools types the
;  numbers' locations; a click on a button is sent to RLTools, 0x8046 with its number). It runs for either one.
;  Started with RLTools' window and settings.ini as its arguments. Messages: it sends 0x8041 (its window) and 0x8045 ("/"
;  pressed) there; RLTools sends 0x8042 (wParam: 1 = paused (off, suspended, potions, a box setup), 2 = typing, 4 = the auto "/" is on,
;  8 = the quick menu is on; lParam:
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
#Include %A_LineFile%\..\..\..\core\RLStyle.ahk

global GSHost := A_Args.Length ? Integer(A_Args[1]) : 0, GSIni := A_Args.Length > 1 ? A_Args[2] : ""
global GSPng := RegExReplace(A_LineFile, "\\[^\\]+$") "\gate-title.png"
global GSPaused := true, GSTyping := false, GSSpeed := 0, GSTitle := "", GSAt := "", GSNextLook := 0, GSNextFind := 0
global GSSt := {seen: 0, done: false}, GSSpots := "", GSSize := "" 
global GSSlashOn := false, GSQuickOn := false, GSQuick := {slots: [], color: 0}, GSMenu := "", GSMenuKey := "", GSRects := [], GSDown := false
global GSMenuBmp := 0, GSMenuBmpKey := ""             ; the buttons, drawn once (shown at once when the box opens)
if !DllCall("IsWindow", "ptr", GSHost)
    ExitApp
DllCall("LoadLibrary", "str", "gdiplus")
gsSi := Buffer(24, 0), NumPut("uint", 1, gsSi), gsTok := 0
DllCall("gdiplus\GdiplusStartup", "ptr*", &gsTok, "ptr", gsSi, "ptr", 0)
GSMenu := RLTOverlayNew()
GSReload()
OnMessage(0x8042, GSState)
OnMessage(0x8043, (*) => ExitApp())
OnMessage(0x8044, (*) => (GSReload(), 0))
DllCall("PostMessage", "ptr", GSHost, "uint", 0x8041, "ptr", A_ScriptHwnd, "ptr", 0)
SetTimer () => DllCall("IsWindow", "ptr", GSHost) ? 0 : ExitApp(), 500
SetTimer GSTick, 40

GSState(wParam, lParam, *) {
    global GSPaused, GSTyping, GSSpeed, GSSlashOn, GSQuickOn
    GSPaused := (wParam & 1) != 0, GSTyping := (wParam & 2) != 0, GSSlashOn := (wParam & 4) != 0, GSQuickOn := (wParam & 8) != 0
    if lParam != GSSpeed
        GSSpeed := Max(0, Min(2, lParam))
    SetTimer GSTick, GSQuickOn ? [16, 12, 8][GSSpeed + 1] : [40, 20, 10][GSSpeed + 1]   ; (the menu: shown as soon as the box is)
    return 0
}
GSReload() {
    global GSTitle := "", GSAt := "", GSMenuKey := "", GSSize := ""
    global GSSpots := GSIni != "" ? IniRead(GSIni, "GateAutofill", "TitleSpots", "") : ""      ; (GSBoxSeen takes its size's)
    if GSIni = ""
        return
    n := Max(3, Min(5, Integer(IniRead(GSIni, "GateAutofill", "QuickN", 3)))), GSQuick.slots := []
    loop n
        GSQuick.slots.Push(IniRead(GSIni, "GateAutofill", "Quick" A_Index, ""))
    GSQuick.color := Integer(IniRead(GSIni, "GateAutofill", "QuickColor", 0))
    GSMenuPaint()                                    ; (now, not when the box opens)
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
        return GSMenuHide()
    open := GSBoxSeen(), mouse := false, keys := []
    GSQuickMenu(open)
    if !GSSlashOn
        return
    if open && !GSSt.done {
        for k in GAMoveKeys
            if GetKeyState(k, "P")
                keys.Push(k)
        mouse := GetKeyState("LButton", "P")
    }
    if !GASlashStep(GSSt, open, GSTyping, mouse, GSSpeed ? 1 : 2, 320)
        return
    if keys.Length
        GSHoldBack(keys)                             ; (first: a repeat can't slip into the box meanwhile)
    SetKeyDelay 0, 20
    SendEvent "{Blind}/"                             ; (Blind: a held Shift or Ctrl isn't let go of for it, as with your own "/")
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
    global GSSize, GSSpots
    if GSSize != ww "x" wh                           ; another window size: the box sits elsewhere
        GSSize := ww "x" wh, GSAt := GASpotGet(GSSpots, GSSize), GSNextLook := GSNextFind := 0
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
    GSNextLook := A_TickCount + (IsObject(GSAt) ? (GSQuickOn ? [300, 200, 150] : [1000, 600, 300])[GSSpeed + 1] : 600)
    half := t.w // 2 + 80
    hit := false
    try hit := ImageSearch(&fx, &fy, Max(wx, mx - half), wy, Min(wx + ww, mx + half), wy + wh * 5 // 8, "*60 *TransFF00FF " GSPng)
    if !hit || !GATitleHere(t, RLTGrab(fx, fy, t.w, t.h)) {
        if A_TickCount < GSNextFind
            return false
        GSNextFind := A_TickCount + (IsObject(GSAt) ? 5000 : 1500)     ; (it's slower: seldom once the spot is known)
        x0 := mx - t.w // 2 - 6, y0 := wy, gw := t.w + 12, gh := wh * 5 // 8
        if !IsObject(at := GATitleFind(t, {w: gw, h: gh, buf: RLTGrab(x0, y0, gw, gh).buf}))
            return false
        fx := x0 + at[1], fy := y0 + at[2]
    }
    GSAt := [fx - mx, fy - my], GSSpots := GASpotPut(GSSpots, GSSize, GSAt)
    return true
}

; Keys still held down keep you moving, as with your own "/" (user, 2026-12-09), but their repeats don't type into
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
    for k in keys                                    ; let go of just before it started: not held back any more
        if !GetKeyState(k, "P")
            Up(guard, GetKeyVK(k), 0)
    Up(ih, vk, sc) {
        if !left.Has(vk)
            return
        k := left.Delete(vk)
        ih.KeyOpt("{" k "}", "-S -N")
        SendEvent "{Blind}{" k " up}"                ; its key-up was held back: Roblox gets it now
        if !left.Count
            ih.Stop()
    }
    Ended(ih) {                                      ; (10 s, or a new box): none stays held in Roblox
        for vk, k in left.Clone()
            if !GetKeyState(k, "P")
                SendEvent "{Blind}{" k " up}"
        left.Clear()
    }
}

; ---- the quick-selection menu: drawn under the Gate box while it's open; a click on a button tells RLTools its number
GSQuickMenu(open) {
    global GSMenuKey, GSRects, GSDown
    if !GSQuickOn || !open || !IsObject(GSTitle) || !IsObject(GSAt)
        return GSMenuHide()
    try WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
    catch
        return GSMenuHide()
    tx := wx + ww // 2 + GSAt[1], ty := wy + wh // 2 + GSAt[2]
    GSRects := GAQuickRects(tx, ty, GSTitle.w, GSQuick.slots.Length)
    down := GetKeyState("LButton", "P")              ; (polled: no LButton hotkey)
    if down && !GSDown {
        CoordMode "Mouse", "Screen"
        MouseGetPos &mx, &my
        for i, r in GSRects
            if mx >= r.x && mx < r.x + r.w && my >= r.y && my < r.y + r.h
                DllCall("PostMessage", "ptr", GSHost, "uint", 0x8046, "ptr", i, "ptr", 0)
    }
    GSDown := down
    key := tx "," ty "|" GSMenuPaint()
    if key = GSMenuKey && GSMenu.shown
        return
    GSMenuKey := key
    RLTOverlayDraw(GSMenu, GSMenuBmp, GSRects[1].x, GSRects[1].y, 1)
}
; the buttons' picture, drawn again only when the slots or the colour change; its key back
GSMenuPaint() {
    global GSMenuBmp, GSMenuBmpKey
    key := GSQuick.color
    for d in GSQuick.slots
        key .= "|" d
    if key = GSMenuBmpKey && GSMenuBmp
        return key
    if GSMenuBmp
        DllCall("gdiplus\GdipDisposeImage", "ptr", GSMenuBmp)
    GSMenuBmpKey := key
    rs := GAQuickRects(0, 0, 0, GSQuick.slots.Length), r1 := rs[1], last := rs[rs.Length]
    w := r1.w, h := last.y + last.h - r1.y
    bmp := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g)
    DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", g, "int", 5)
    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", 0)
    fill := GSQuick.color ? GSQuick.color | 0xFF000000 : RL.fill
    lum := (fill >> 16 & 255) * 0.299 + (fill >> 8 & 255) * 0.587 + (fill & 255) * 0.114
    ink := lum > 140 ? RL.dark : 0xFFFFF8EE
    for i, r in rs {
        x := 0, y := r.y - r1.y, d := GSQuick.slots[i]
        RLChamfer(g, x, y, r.w, r.h, 4, RL.dark)     ; the Menu-button box, in the menu's colour
        RLChamfer(g, x + 1, y + 1, r.w - 2, r.h - 2, 3, RL.copper)
        RLChamfer(g, x + 2, y + 2, r.w - 4, r.h - 4, 2, RL.dark)
        RLChamfer(g, x + 3, y + 3, r.w - 6, r.h - 6, 1, fill)
        RLText(g, i ". " (d = "" ? "" : GAQuickLabel(d)), x + 10, y, r.w - 20, r.h, 13, d = "" ? (ink & 0xFFFFFF) | 0x80000000 : ink, 0)
    }
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    GSMenuBmp := bmp
    return key
}
GSMenuHide() {
    global GSMenuKey := ""
    if IsObject(GSMenu) && GSMenu.shown
        RLTOverlayHide(GSMenu)
}
