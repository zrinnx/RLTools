; ============================================================================
;  HudRun - RLTools' "in game?" looks, as a small program of its own (2026-12-10). Each look waits for the next screen
;  frame; inside RLTools up to four of them every 0.15 s held up everything else (typing, the Gate, the overlays).
;  Every 100 ms while Roblox is open it looks for the lives / days counters, the open inventory's frame, the Menu button
;  and the health bar's frame (core/HealthBar.ahk), and posts what it saw to RLTools: 0x8071, wParam bits 1 counters,
;  2 inventory, 4 Menu button, 8 health frame, lParam its window; when it changes and every 0.5 s. RLTools sends 0x8073 to end it.
;  Frostbite Alert's look too (2026-12-10: 57 ms a look inside RLTools on the user's PC): when RLTools sends 0x8074 wParam 1,
;  4 times a second it reads the temperature gauge and posts 0x8072 (wParam 0 = gauge not seen, 1 = fine, 2 = very cold).
;  Started with RLTools' window as its argument; ends when that window is gone.
; ============================================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
CoordMode "Pixel", "Screen"
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
#Include %A_LineFile%\..\RLStyle.ahk
#Include %A_LineFile%\..\Screen.ahk
#Include %A_LineFile%\..\Overlay.ahk
#Include %A_LineFile%\..\HealthBar.ahk
#Include %A_LineFile%\..\GradientLogic.ahk
#Include %A_LineFile%\..\..\features\BarOverlay\BarLiveLogic.ahk

global HRHost := A_Args.Length ? Integer(A_Args[1]) : 0, HRSent := -1, HRSentAt := 0
global HRFb := {on: false, was: false, sent: -1, at: 0, next: 0}
if !DllCall("IsWindow", "ptr", HRHost)
    ExitApp
OnMessage(0x8073, (*) => ExitApp())
OnMessage(0x8074, HRFbSet)
HRFbSet(wParam, *) {
    HRFb.on := wParam != 0, HRFb.sent := -1
    return 0
}
SetTimer () => DllCall("IsWindow", "ptr", HRHost) ? 0 : ExitApp(), 500
SetTimer HRTick, 100

HRTick() {
    global HRSent, HRSentAt
    bits := 0
    try {
        WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
        if ww >= 100 && wh >= 100 && WinGetMinMax("ahk_group Roblox") != -1 {
            b := RLTCountersBox(wx, wy, ww, wh)
            if RLTCountersIn(RLTGrab(b.x, b.y, b.w, b.h))
                bits |= 1
            else if ww >= 640 {
                b := RLTInvFrameBox(wx, wy, ww, wh)
                if RLTInvFrameIn(RLTGrab(b.x, b.y, b.w, b.h))
                    bits |= 2
            }
            if !(bits & 3) {
                if HRMenuSeen(wx, wy, ww, wh)
                    bits |= 4
                else {                               ; the health frame, from a copy of the Roblox window: never our own
                    static fAt := 0, fSeen := 0      ; pictures (a General Overlay picture over it flashed it on and off
                    if A_TickCount - fAt >= 300 {    ; while loading in, 2026-12-10); every 0.3 s (a copy takes ~15 ms)
                        b := RLTHealthLookBox(wx, wy, ww, wh), fAt := A_TickCount
                        fSeen := RLTHealthFrameIn(RLTGrabWindow("ahk_group Roblox", b.x, b.y, b.w, b.h), 1)
                    }
                    if fSeen
                        bits |= 8
                }
            }
        }
    }
    if bits != HRSent || A_TickCount - HRSentAt >= 500
        HRSent := bits, HRSentAt := A_TickCount, DllCall("PostMessage", "ptr", HRHost, "uint", 0x8071, "ptr", bits, "ptr", A_ScriptHwnd)
    if HRFb.on && A_TickCount >= HRFb.next
        HRFbLook()
}

; the temperature gauge (as FBTick in FrostbiteAlert.ahk did)
HRFbLook() {
    HRFb.next := A_TickCount + 250, v := 0
    try {
        WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
        s := BLSpots()["temp"]
        at := BLTempTick(RLTGrab(cx + cw // 2 + s.dx, cy + ch - s.yb + 3, s.w, 1).buf, s.w, 1)
        if IsObject(at)
            HRFb.was := FBCold(at, HRFb.was), v := HRFb.was ? 2 : 1
    }
    if v != HRFb.sent || A_TickCount - HRFb.at >= 500
        HRFb.sent := v, HRFb.at := A_TickCount, DllCall("PostMessage", "ptr", HRHost, "uint", 0x8072, "ptr", v, "ptr", A_ScriptHwnd)
}

; the game's Menu button (as RLTMenuButtonSeen in RLTools.ahk)
HRMenuSeen(wx, wy, ww, wh) {
    b := RLTMenuLookBox(wx, wy, ww, wh)
    x1 := b.x, y1 := b.y, x2 := b.x + b.w - 1, y2 := b.y + b.h - 1
    try {
        if !PixelSearch(&fx, &fy, x1, y1, x2, y2, RL.copper & 0xFFFFFF, 14)
            return false
        return PixelSearch(&fx, &fy, x1, y1, x2, y2, RL.fill & 0xFFFFFF, 14)
            || PixelSearch(&fx, &fy, x1, y1, x2, y2, RL.hovFill & 0xFFFFFF, 14)
    }
    return false
}
