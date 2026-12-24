#Requires AutoHotkey v2.0
#SingleInstance Off
#Include %A_LineFile%\..\OneOnly.ahk
OnError((*) => ExitApp(1))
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
#Include %A_LineFile%\..\CountLogic.ahk
#Include %A_LineFile%\..\NumRead.ahk
#Include %A_LineFile%\..\Ocr.ahk
#Include %A_LineFile%\..\..\features\Cooldowns\DodgeLogic.ahk

global HRHost := A_Args.Length ? Integer(A_Args[1]) : 0, HRSent := -1, HRSentAt := 0
global HRFb := {on: false, was: false, sent: -1, at: 0, next: 0}
global HRCt := {on: false, only: false, next: 0, last: "", n: 0, sent: "", at: 0}
global HROth := {on: false, next: 0, win: Map(), n: 0, core: "", at: ""}
#Include %A_LineFile%\..\DangerLook.ahk
global HRSv := {next: 0, last: "", sent: "", at: 0, gdip: 0}
if !DllCall("IsWindow", "ptr", HRHost)
    ExitApp
OnMessage(0x8073, (*) => ExitApp())
OnMessage(0x8074, HRFbSet)
OnMessage(0x807E, (w, *) => (HRCt.on := w & 1, HRCt.only := w & 2, HRCt.sent := "", 0))
OnMessage(0x80A4, HROthSet)
global HRDg := {on: false, at: "", sig: "", pend: "", n: 0, seen: false, gone: 0}
OnMessage(0x80AA, (w, *) => (HRDg.on := w = 1, HRDg.seen := false, HRDg.sig := "", HRDg.gone := 0, 0))
global HRRn := {on: false, next: 0}
OnMessage(0x80AC, (w, *) => (HRRn.on := w = 1, 0))
#Include %A_LineFile%\..\KeepLive.ahk
HROthSet(w, *) {
    HROthCalm(HROth.win)
    if w != 1
        KVKeep([])
    HROth.on := w = 1, HROth.win := Map(), HROth.core := "", HROth.at := ""
    if HROth.on {
        if !HRSv.gdip
            HRSv.gdip := RLGdipStart()
        ini := RegExReplace(A_LineFile, "i)\\core\\[^\\]+$", "\settings.ini")
        root := RegExReplace(A_LineFile, "i)\\core\\[^\\]+$")
        try HROth.at := DGRefH(root), HROth.core := DGCore(DGPng(root))
    }
    return 0
}
HRFbSet(wParam, *) {
    HRFb.on := wParam != 0, HRFb.sent := -1
    return 0
}
SetTimer () => DllCall("IsWindow", "ptr", HRHost) ? 0 : ExitApp(), 500
SetTimer HRTick, 100

HRTick() {
    global HRSent, HRSentAt
    bits := 0
    try if !HRCt.only {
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
                else {
                    static fAt := 0, fSeen := 0
                    if A_TickCount - fAt >= 300 {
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
    if HRDg.on
        HRDgLook()
    if HRRn.on && A_TickCount >= HRRn.next
        HRRnLook()
    if HRFb.on && A_TickCount >= HRFb.next
        HRFbLook()
    if HRCt.on && A_TickCount >= HRCt.next
        HRCtLook()
    if HRCt.on && A_TickCount >= HRSv.next
        HRSvLook()
    if HROth.on && A_TickCount >= HROth.next
        HROthLook()
}

HROthLook() {
    if WinActive("ahk_group Roblox") && (GetKeyState("RButton") || GetKeyState("LButton"))
        return HROth.next := A_TickCount + 100
    HROth.next := A_TickCount + 1000, HROth.n += 1, fg := WinActive("ahk_group Roblox"), seen := Map()
    live := []
    for hwnd in WinGetList("ahk_group Roblox")
        if hwnd != fg
            live.Push(hwnd)
    KVKeep(live)
    if IsObject(HROth.core)
        for hwnd in WinGetList("ahk_group Roblox") {
            if hwnd = fg {
                if HROth.win.Has(hwnd) && HROth.win[hwnd].danger
                    HROth.win[hwnd].danger := 0, DllCall("PostMessage", "ptr", HRHost, "uint", 0x80A8, "ptr", 0, "ptr", hwnd)
                continue
            }
            st := HROth.win.Has(hwnd) ? HROth.win[hwnd] : HROth.win[hwnd] := {last: "", sent: "", danger: 0, miss: 0, hit: 0}
            try {
                WinGetClientPos &cx, &cy, &cw, &ch, hwnd
                if cw < 300 || WinGetMinMax(hwnd) = -1
                    continue
                r := RLTGrabWindow(hwnd, cx, cy, cw, Min(ch, Max(ch * 18 // 100, 160)) + 4)
                if DGLook(HROth.core, r.buf.Ptr, r.w, ch, HROth.at)
                    st.miss := 0, st.danger ? 0 : ++st.hit >= 2 ? (st.danger := 1, DllCall("PostMessage", "ptr", HRHost, "uint", 0x80A8, "ptr", 1, "ptr", hwnd)) : 0
                else if (st.hit := 0, st.danger) && ++st.miss >= 3
                    st.danger := 0, DllCall("PostMessage", "ptr", HRHost, "uint", 0x80A8, "ptr", 0, "ptr", hwnd)
            }
        }
    if Mod(HROth.n, 5)
        return
    for hwnd in WinGetList("ahk_group Roblox") {
        seen[hwnd] := 1
        if hwnd = fg
            continue
        said := ""
        try {
            WinGetClientPos &cx, &cy, &cw, &ch, hwnd
            if cw >= 640 && ch >= 300 && WinGetMinMax(hwnd) != -1 && !HRPrivate(hwnd) && IsObject(r := CTRead(RLTGrabWindow(hwnd, cx + cw // 2 + 116, cy + ch - 104, 64, 20), 2, 2))
                said := r.lives * 1000 + r.day
        }
        if said = ""
            continue
        st := HROth.win.Has(hwnd) ? HROth.win[hwnd] : HROth.win[hwnd] := {last: "", sent: "", danger: 0, miss: 0, hit: 0}
        if said = st.last && said != st.sent && !HRPrivate(hwnd, true)
            st.sent := said, DllCall("PostMessage", "ptr", HRHost, "uint", 0x80A5, "ptr", said, "ptr", hwnd)
        st.last := said
    }
    for hwnd, st in HROth.win.Clone()
        if !seen.Has(hwnd)
            HROthCalm(Map(hwnd, st)), HROth.win.Delete(hwnd)
}
HROthCalm(wins) {
    for hwnd, st in wins
        if st.HasOwnProp("danger") && st.danger
            DllCall("PostMessage", "ptr", HRHost, "uint", 0x80A8, "ptr", 0, "ptr", hwnd)
}

HRDgLook() {
    try {
        if HRSent & 2 || !(hwnd := WinActive("ahk_group Roblox"))
            return HRDg.gone := 0
        WinGetClientPos &cx, &cy, &cw, &ch, hwnd
        b := DWBox(cx, cy, cw, ch), gr := RLTGrabWindow(hwnd, b.x, b.y, b.w, b.h), at := DWFind(gr, HRDg.at)
        if at = ""
            return HRDg.gone := 0
        if !IsObject(at) {
            if !HRDg.seen
                return
            if !HRDg.gone
                HRDg.gone := A_TickCount
            else if A_TickCount - HRDg.gone >= 1200
                HRDg.seen := false, HRDg.sig := HRDg.pend := "", DllCall("PostMessage", "ptr", HRHost, "uint", 0x80AB, "ptr", 0, "ptr", hwnd)
            return
        }
        HRDg.gone := 0, HRDg.at := at
        if HRDg.sig != "" && DWSame(at.sig, HRDg.sig)
            return HRDg.pend := ""
        if HRDg.pend = "" || !DWSame(at.sig, HRDg.pend)
            return HRDg.pend := at.sig
        HRDg.sig := at.sig, HRDg.pend := "", HRDg.seen := true
        if !HRSv.gdip
            HRSv.gdip := RLGdipStart()
        n := DWNumber(IsObject(r := OCRRead(DWClean(gr, at), 3)) ? r.text : "")
        DllCall("PostMessage", "ptr", HRHost, "uint", 0x80AB, "ptr", n = "" ? 100 : n + 1, "ptr", hwnd)
    }
}

HRRnLook() {
    HRRn.next := A_TickCount + 1000, n := -1
    if !HRSv.gdip
        HRSv.gdip := RLGdipStart()
    try if !(HRSent & 2) && (hwnd := WinActive("ahk_group Roblox")) {
        WinGetClientPos &cx, &cy, &cw, &ch, hwnd
        b := CTRuneBox(cx, cy, cw, ch)
        if cw >= 640 && ch >= 300
            n := NRRead(RLTGrabWindow(hwnd, b.x, b.y, b.w, b.h))
    }
    DllCall("PostMessage", "ptr", HRHost, "uint", 0x80AD, "ptr", n < 0 ? 0 : n + 1, "ptr", 0)
}

HRSvLook() {
    HRSv.next := A_TickCount + 7000, said := ""
    if !HRSv.gdip
        HRSv.gdip := RLGdipStart()
    try if hwnd := WinActive("ahk_group Roblox") {
        WinGetClientPos &cx, &cy, &cw, &ch, hwnd
        b := CTSilverBox(cx, cy, cw, ch)
        if cw >= 640 && ch >= 300 {
            n := NRRead(gr := RLTGrabWindow(hwnd, b.x, b.y, b.w, b.h))
            if n < 0 && HRSent & 1
                n := CTSilverText(IsObject(r := OCRRead(gr, 3, "Silver")) ? r.text : "", NRGlyphs(gr))
            if n >= 0
                said := n "|" hwnd
        }
    }
    if said = "" || said != HRSv.last
        return HRSv.last := said
    if said != HRSv.sent || A_TickCount - HRSv.at >= 60000
        HRSv.sent := said, HRSv.at := A_TickCount, p := StrSplit(said, "|"), DllCall("PostMessage", "ptr", HRHost, "uint", 0x8080, "ptr", Integer(p[1]), "ptr", Integer(p[2]))
}

global HRPriv := Map()
HRPrivate(hwnd, fresh := false) {
    e := HRPriv.Get(hwnd, "")
    if IsObject(e) && !fresh && A_TickCount - e.at < 30000
        return e.priv
    if HRPriv.Count > 20
        HRPriv.Clear()
    if !HRSv.gdip
        HRSv.gdip := RLGdipStart()
    t := ""
    try {
        WinGetClientPos &cx, &cy, &cw, &ch, hwnd
        w := Min(cw, 760), t := IsObject(r := OCRRead(RLTGrabWindow(hwnd, cx + cw - w, cy, w, 44), 3)) ? r.text : ""
    }
    priv := CTPrivate(t)
    if priv = ""
        return (HRPriv[hwnd] := {at: A_TickCount - 25000, priv: true}, true)
    HRPriv[hwnd] := {at: A_TickCount, priv: priv}
    return priv
}
HRCtLook() {
    HRCt.next := A_TickCount + 2000, said := ""
    try if hwnd := WinActive("ahk_group Roblox") {
        WinGetClientPos &cx, &cy, &cw, &ch, hwnd
        if cw >= 640 && ch >= 300 && !HRPrivate(hwnd) && IsObject(r := CTRead(RLTGrabWindow(hwnd, cx + cw // 2 + 116, cy + ch - 104, 64, 20), 2, 2))
            said := (r.lives * 1000 + r.day) "|" hwnd
    }
    if said = ""
        return
    HRCt.n := said = HRCt.last ? HRCt.n + 1 : 1, HRCt.last := said
    if HRCt.n >= 3 && (said != HRCt.sent || A_TickCount - HRCt.at >= 10000) && !HRPrivate(Integer(StrSplit(said, "|")[2]), true)
        HRCt.sent := said, HRCt.at := A_TickCount, p := StrSplit(said, "|"), DllCall("PostMessage", "ptr", HRHost, "uint", 0x807F, "ptr", Integer(p[1]), "ptr", Integer(p[2]))
}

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
