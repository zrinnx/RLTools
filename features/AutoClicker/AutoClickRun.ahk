#Requires AutoHotkey v2.0
#SingleInstance Off
OnError((*) => ExitApp(1))
#NoTrayIcon
#Warn All, Off
#Include %A_LineFile%\..\..\..\core\FullSpeed.ahk
#Include %A_LineFile%\..\AutoClickerLogic.ahk
#Include %A_LineFile%\..\..\..\core\Eye.ahk
#Include %A_LineFile%\..\..\ManaOverlay\ManaLevel.ahk
AKBox(s) => (f := StrSplit(s, ",")).Length = 4 ? {x: Integer(f[1]), y: Integer(f[2]), w: Integer(f[3]), h: Integer(f[4])} : ""
SendMode "Event"
SetMouseDelay -1
ProcessSetPriority "High"
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"

global AKHost := A_Args.Length ? Integer(A_Args[1]) : 0, AKTestWin := A_Args.Length > 1 ? Integer(A_Args[2]) : 0
global AKIni := A_ScriptDir "\..\..\settings.ini"
global AKPaused := true, AKTyping := false, AKActive := false, AKHeld := false, AKDownAt := 0, AKKey := "", AKFine := false
global AKSet := {hold: true, btn: "Left", key: "LButton", min: 9, max: 13, wait: 100, black: Map(), white: Map(), rkey: ""}
global AKSel := 0, AKSelAt := 0
global AKInv := 0
AKNoMana() {
    b := AKSet.bar
    if !IsObject(b) || !IsObject(gr := EYGrab(b.x + b.w // 2, b.y, 1, b.h))
        return false
    cols := []
    loop gr.h
        cols.Push(NumGet(gr.buf, (A_Index - 1) * 4, "uint") & 0xFFFFFF)
    return (lv := MRLevel(cols)) >= 0 && lv <= 2
}
DllCall("QueryPerformanceFrequency", "int64*", &AKFreq := 0)
if !DllCall("IsWindow", "ptr", AKHost)
    ExitApp
OnExit((*) => (AKSwitch(false), GetKeyState(AKSet.key) && !GetKeyState(AKSet.key, "P") ? Click("Up " AKSet.btn) : 0, 0))
AKLoad()
OnMessage(0x8092, AKState)
OnMessage(0x8093, (*) => ExitApp())
OnMessage(0x8094, (*) => (AKLoad(), 0))
OnMessage(0x8095, (wParam, *) => (AKSwitch(wParam = 1), 0))
OnMessage(0x8097, AKSeen)
OnMessage(0x8098, AKSeenInv)
DllCall("PostMessage", "ptr", AKHost, "uint", 0x8091, "ptr", A_ScriptHwnd, "ptr", 0)
SetTimer () => DllCall("IsWindow", "ptr", AKHost) ? 0 : ExitApp(), 500

AKLoad() {
    global AKSet, AKKey
    Get(k, def) => AKTestWin ? EnvGet("RLTAC_" k) : IniRead(AKIni, "AutoClicker", k, def)
    AKRelease()
    b := Get("Button", "left")
    AKSet := {hold: Get("Mode", "hold") != "always", btn: b = "right" ? "Right" : b = "middle" ? "Middle" : "Left"
        , key: b = "right" ? "RButton" : b = "middle" ? "MButton" : "LButton"
        , min: ACCps(Get("Min", 9)), max: ACCps(Get("Max", 13)), wait: ACWait(Get("Wait", 100))
        , black: AKSlots(Get("BlackSlots", "")), white: AKSlots(Get("WhiteSlots", "")), rkey: AKTestWin ? "" : IniRead(AKIni, "Hotkeys", "ACRight", "")
        , away: AKSlots(Get("AwaySlots", "")), nomana: AKSlots(Get("NoManaSlots", "")), bar: AKBox(Get("ManaBar", ""))}
    if AKActive
        AKTimer(true)
    key := AKTestWin ? "" : IniRead(AKIni, "Hotkeys", "ACToggle", "")
    if key == AKKey
        return
    HotIf AKCanKey
    if AKKey != ""
        try Hotkey AKKey, "Off"
    AKKey := key
    if key != "" {
        try Hotkey key, AKToggleKey, "On"
        catch
            AKKey := ""
    }
    HotIf
}

AKSlots(s) {
    m := Map()
    for p in StrSplit(s, ",")
        if IsInteger(p)
            m[Integer(p)] := 1
    return m
}
AKSeen(wParam, *) {
    global AKSel, AKSaid := wParam
    if (left := 160 - (A_TickCount - AKSelAt)) <= 0
        AKSel := wParam
    else
        SetTimer AKSaidNow, -left
    return 0
}
AKSaidNow() {
    global AKSel
    if AKSel != -1 && A_TickCount - AKSelAt >= 150
        AKSel := AKSaid
}
AKSeenInv(wParam, *) {
    global AKSel := -1, AKInv := wParam
    return 0
}
AKSlotKey(slot) {
    static down := Map()
    global AKSel, AKSelAt
    if down.Has(slot) && GetKeyState(SubStr(A_ThisHotkey, 2), "P") && down[slot]
        return
    down[slot] := true, AKSel := AKSel = slot ? 0 : slot, AKSelAt := A_TickCount
    AKDowns(down)
}
AKDowns(m := "") {
    static keep := Map()
    return IsObject(m) ? keep := m : keep
}
AKSlotUp() {
    k := SubStr(A_ThisHotkey, 2, 1), slot := k = "0" ? 10 : k = "-" ? 11 : k = "=" ? 12 : Integer(k)
    AKDowns()[slot] := false
}
AKRightNow() => AKSet.rkey != "" && (AKSel = -1 ? AKInv & 2 : AKSet.white.Has(AKSel)) && GetKeyState(AKSet.rkey, "P")
AKBlocked() => AKSel = -1 ? AKInv & 1 : AKSet.black.Has(AKSel)
AKState(wParam, *) {
    global AKPaused := wParam != 0, AKTyping := false
    return 0
}

AKToggleKey(*) {
    AKSwitch(!AKActive)
    DllCall("PostMessage", "ptr", AKHost, "uint", 0x8096, "ptr", AKActive, "ptr", 0)
}

AKSwitch(on) {
    global AKActive, AKDownAt
    if AKActive = on
        return
    AKActive := on, AKDownAt := 0
    Critical "On"
    if on {
        AKTimer(true)
        InstallMouseHook true, true
        SetTimer AKTick, 5
    } else {
        SetTimer AKTick, 0
        AKRelease()
        AKRightUp()
        AKTimer(false)
        InstallMouseHook false
    }
}

AKTimer(fine) {
    global AKFine
    if fine != AKFine
        AKFine := fine, DllCall(fine ? "winmm\timeBeginPeriod" : "winmm\timeEndPeriod", "uint", 1)
}

AKRelease() {
    global AKHeld
    if AKHeld
        AKHeld := false, Click("Up " AKSet.btn)
}
AKKeyOk() => !AKTyping && WinActive("ahk_group Roblox")
global AKRightHeld := false, AKSaid := 0, AKREvery := 100, AKRWait := 250
AKRightUp() {
    global AKRightHeld
    if AKRightHeld
        AKRightHeld := false, Click("Up Right")
}
AKGuard() {
    global AKRightHeld
    static was := 0
    if AKHeld && !AKWant() && !GetKeyState(AKSet.key, "P")
        AKRelease()
    if AKRightHeld && A_TickCount - was > 1000 && !AKWantRight()
        AKRightUp()
    static stray := 0
    b := AKSet.key
    if AKActive && !AKHeld && GetKeyState(b) && !GetKeyState(b, "P")
        stray += 1, stray >= 2 ? (stray := 0, Click("Up " AKSet.btn)) : 0
    else
        stray := 0
    was := AKRightHeld ? (was ? was : A_TickCount) : 0
}
SetTimer AKGuard, 250

AKCanKey(*) => !AKPaused && !AKTyping && WinActive("ahk_group Roblox") ? true : false

AKOnTarget() {
    if !(win := AKTestWin ? AKTestWin : WinActive("ahk_group Roblox"))
        return false
    DllCall("GetCursorPos", "int64*", &pt := 0)
    return DllCall("GetAncestor", "ptr", DllCall("WindowFromPoint", "int64", pt, "ptr"), "uint", 2, "ptr") = win
}
AKWant() => AKActive && !AKPaused && !AKTyping && !AKBlocked() && (!AKSet.hold || GetKeyState(AKSet.key, "P")) && AKOnTarget()
AKWantRight() {
    static since := 0
    mine := GetKeyState("RButton", "P")
    since := mine ? (since ? since : A_TickCount) : 0
    if mine && (AKSet.rkey != "RButton" || A_TickCount - since < AKRWait)
        return false
    return AKActive && !AKPaused && !AKTyping && AKRightNow() && AKOnTarget()
}

AKNow() => (DllCall("QueryPerformanceCounter", "int64*", &t := 0), t * 1000 / AKFreq)

AKUntil(t, gap) {
    while (left := t - AKNow()) > 0.3 {
        DllCall("Sleep", "uint", left > 12 ? 5 : 1)
        Sleep -1
        if gap && (!AKActive || AKPaused || AKBlocked() || AKSet.hold && !GetKeyState(AKSet.key, "P"))
            return
    }
}

AKTick() {
    global AKDownAt, AKHeld, AKSel
    if AKWantRight() {
        next := AKNow()
        while AKWantRight() {
            p := ACPlan(AKSet.min, AKSet.max, Random(0.0, 1.0))
            kind := AKSel = -1 ? (AKInv & 4 ? "always" : AKInv & 8 ? "nomana" : "") : AKSet.away.Has(AKSel) ? "always" : AKSet.nomana.Has(AKSel) ? "nomana" : ""
            away := kind = "always" || kind = "nomana" && AKNoMana()
            if GetKeyState("RButton")
                Click("Up Right"), AKUntil(AKNow() + 20, false), next := AKNow()
            try {
                Critical "On"
                global AKRightHeld := true
                Click "Down Right"
                Critical "Off"
                AKUntil(next + Max(12, p.hold), false)
            } finally
                AKRightUp()
            if away
                AKSel := 0
            next := Max(next + Max(AKREvery, p.every), AKNow())
            AKUntil(next, false)
        }
        return
    }
    if AKSet.hold {
        if !GetKeyState(AKSet.key, "P")
            return (AKDownAt := 0)
        if !AKDownAt
            AKDownAt := A_TickCount
        if A_TickCount - AKDownAt < AKSet.wait
            return
    }
    next := AKNow()
    while AKWant() {
        p := ACPlan(AKSet.min, AKSet.max, Random(0.0, 1.0))
        try {
            Critical "On"
            AKHeld := true
            Click "Down " AKSet.btn
            Critical "Off"
            AKUntil(next + p.hold, false)
        } finally
            AKRelease()
        next := Max(next + p.every, AKNow())
        AKUntil(next, true)
    }
}

AKRoblox() => WinActive("ahk_group Roblox") ? true : false
~/:: {
    global AKTyping := AKRoblox() ? true : AKTyping
}
~Enter::
~NumpadEnter::
~Esc Up:: {
    global AKTyping := false
}
~1::AKKeyOk() && AKSlotKey(1)
~2::AKKeyOk() && AKSlotKey(2)
~3::AKKeyOk() && AKSlotKey(3)
~4::AKKeyOk() && AKSlotKey(4)
~5::AKKeyOk() && AKSlotKey(5)
~6::AKKeyOk() && AKSlotKey(6)
~7::AKKeyOk() && AKSlotKey(7)
~8::AKKeyOk() && AKSlotKey(8)
~9::AKKeyOk() && AKSlotKey(9)
~0::AKKeyOk() && AKSlotKey(10)
~-::AKKeyOk() && AKSlotKey(11)
~=::AKKeyOk() && AKSlotKey(12)
~1 Up::
~2 Up::
~3 Up::
~4 Up::
~5 Up::
~6 Up::
~7 Up::
~8 Up::
~9 Up::
~0 Up::
~- Up::
~= Up::AKSlotUp()
