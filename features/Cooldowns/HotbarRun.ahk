#Requires AutoHotkey v2.0
#SingleInstance Off
#Include %A_LineFile%\..\..\..\core\OneOnly.ahk
#NoTrayIcon
OnError((*) => ExitApp(1))
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
#Include %A_LineFile%\..\..\..\core\Overlay.ahk
#Include %A_LineFile%\..\..\..\core\Screen.ahk
#Include %A_LineFile%\..\..\..\core\GradientLogic.ahk
#Include %A_LineFile%\..\..\..\core\RLStyle.ahk
#Include %A_LineFile%\..\..\..\core\HealthBar.ahk
#Include %A_LineFile%\..\..\..\core\Ocr.ahk
#Include %A_LineFile%\..\..\BarOverlay\HotbarLogic.ahk
#Include %A_LineFile%\..\..\BarOverlay\BarLiveLogic.ahk
#Include %A_LineFile%\..\..\SpellWatch\LearnLogic.ahk
#Include %A_LineFile%\..\SkillLogic.ahk
#Include %A_LineFile%\..\HotbarRead.ahk
#Include %A_LineFile%\..\CastLogic.ahk
#Include %A_LineFile%\..\ShadeDraw.ahk
#Include %A_LineFile%\..\..\ManaOverlay\ManaLevel.ahk

global HRHost := A_Args.Length ? Integer(A_Args[1]) : 0
global HRDebug := FileExist(A_Temp "\RLTools\debug-logs") != ""
if !DllCall("IsWindow", "ptr", HRHost)
    ExitApp
ProcessSetPriority "AboveNormal"
DllCall("winmm\timeBeginPeriod", "uint", 1)
DllCall("LoadLibrary", "str", "gdiplus")
hrSi := Buffer(24, 0), NumPut("uint", 1, hrSi), hrTok := 0
DllCall("gdiplus\GdiplusStartup", "ptr*", &hrTok, "ptr", hrSi, "ptr", 0)
global HRSet := {mbar: "", vfat: 500, vfor: 700, on: 0, typing: 0, dim: 0, look: 1, shade: 0xB0000000, auto: 1, ign: 0, khei: 0, who: "", list: [], listText: "", owners: "", spells: "", names: ""}
global HRMoves := Map(), HRNames := [], HRSnaps := [], HRCds := Map(), HRSt := KLNew(), HREye := HRNew(), HRKnown := Map(), HRQueue := Map()
global HRWas := {pic: "", key: "-", sel: "-", L: 0, R: 0, keys: Map(), look: 0, frame: -1, rect: "", at: "", front: 0, names: Map(), gr: ""}
global HRRaw := false
global HROv := RLTOverlayNew(false), HRHeld := {keys: Map(), mouse: false, busy: false, win: 0, ownG: false, vEnd: 0}
OnMessage(0x4A, HRTake)
OnMessage(0x8063, (*) => ExitApp()), OnExit((*) => HRLetGo())
DllCall("PostMessage", "ptr", HRHost, "uint", 0x8061, "ptr", A_ScriptHwnd, "ptr", 0)
SetTimer () => DllCall("IsWindow", "ptr", HRHost) ? 0 : ExitApp(), 500
SetTimer HRPoll, 10
global HRShield := {hwnd: 0, until: 0, at: 0}
OnMessage(0x80E3, (*) => (IsObject(HRWait) && HRWait.how = "enter" ? HRWaitDone() : 0, 0))
OnMessage(0x8071, (wParam, *) => (HRShield.hwnd := wParam, 0))
HRShieldStart()
HRShieldStart() {
    if A_TickCount - HRShield.at < 10000 && HRShield.at
        return
    HRShield.at := A_TickCount
    try Run('"' RLTAhk("Shields") '" "' A_ScriptDir '\ShieldRun.ahk" ' A_ScriptHwnd)
}
if !HRRawOn()
    HRKeyHooks(), HRCdLog("started, keys by hook, clicks asked every 10 ms (raw input refused)")
else
    HRCdLog("started, keys and clicks by raw input")
SetTimer HRLoop, -1

HRTake(wParam, lParam, *) {
    if NumGet(lParam, "ptr") != 0x4352
        return 0
    old := HRSet.auto "|" HRSet.ign "|" HRSet.listText "|" HRSet.owners "|" HRSet.spells "|" HRSet.names
    for line in StrSplit(StrGet(NumGet(lParam, 2 * A_PtrSize, "ptr"), "UTF-16"), "`n") {
        kv := StrSplit(line, "=", , 2)
        if kv.Length < 2
            continue
        switch kv[1] {
            case "on", "typing", "dim", "look", "shade", "auto", "ign", "khei", "vfat", "vfor": HRSet.%kv[1]% := Integer(kv[2])
            case "mbar": HRSet.mbar := kv[2]
            case "ckey": HRClearBind(kv[2])
            case "shield": SetTimer(HRShieldKey, -1)
            case "skey": HRShieldBind(kv[2])
            case "who", "owners", "spells", "names": HRSet.%kv[1]% := kv[2]
            case "list": HRSet.listText := kv[2], HRSet.list := CSRead(kv[2])
            case "cd":
                f := StrSplit(kv[2], "|")
                if f.Length >= 3
                    HRMine()[k := StrLower(f[1]) "|" f[2]] := Integer(f[3]), HRMine().Has(k "#") ? HRMine().Delete(k "#") : 0, HRMine().Has(k "@") ? HRMine().Delete(k "@") : 0
        }
    }
    RLTOverlaySetDim(HRSet.dim != 0)
    if old != HRSet.auto "|" HRSet.ign "|" HRSet.listText "|" HRSet.owners "|" HRSet.spells "|" HRSet.names
        HRLearn()
    HRWas.key := "-"
    return 1
}
HRMine() {
    if !HRCds.Has(HRSet.who)
        HRCds[HRSet.who] := Map()
    return HRCds[HRSet.who]
}
HRLearn() {
    global HRMoves, HRNames := [], HRSnaps := []
    spells := []
    for s in StrSplit(HRSet.spells, "|")
        if (f := StrSplit(s, "~")).Length > 1
            spells.Push({name: f[1], snap: f[2] = "1"}), f[2] = "1" ? HRSnaps.Push(f[1]) : 0
    HRMoves := KLMoves(HRSet.list, StrSplit(HRSet.owners, "|"), HRSet.auto || HRSet.ign ? spells : "")
    for k, m in HRMoves
        HRNames.Push(m.name)
    for n in StrSplit(HRSet.names, "|")
        if n != "" && !HRMoves.Has(StrLower(n))
            HRNames.Push(n)
    if !HRSet.auto {
        own := Map()
        for k in HRSet.list
            own[StrLower(RegExReplace(k.name, "i) M2$"))] := 1
        if HRSet.ign
            own["ignis"] := 1
        for k in HRMoves.Clone()
            if !own.Has(k)
                HRMoves.Delete(k)
    }
    HRKnown.Clear(), HRQueue.Clear()
}
HRSay(text, ms := 30) {
    buf := Buffer(StrPut(text, "UTF-16") * 2), StrPut(text, buf, "UTF-16"), cds := Buffer(A_PtrSize * 3, 0)
    NumPut("uptr", 0x4352, cds, 0), NumPut("uint", buf.Size, cds, A_PtrSize), NumPut("ptr", buf.Ptr, cds, A_PtrSize * 2)
    return DllCall("SendMessageTimeout", "ptr", HRHost, "uint", 0x4A, "ptr", A_ScriptHwnd, "ptr", cds, "uint", 0x2, "uint", ms, "ptr*", &r := 0)
}
global HRLate := []
HRSayUse(text) {
    if HRLate.Length || !HRSay(text)
        HRLate.Push({t: text, at: A_TickCount}), SetTimer(HRSayLate, 25)
}
HRSayLate() {
    while HRLate.Length {
        if A_TickCount - HRLate[1].at > 4000
            HRCdLog("RLTools never took: " HRLate[1].t), HRLate.RemoveAt(1)
        else if HRSay(HRLate[1].t, 8)
            HRCdLog("RLTools took it " (A_TickCount - HRLate[1].at) " ms late: " HRLate[1].t), HRLate.RemoveAt(1)
        else
            return
    }
    SetTimer(HRSayLate, 0)
}

HRKeyHooks() {
    for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "="]
        Hotkey("~*" k, HRKeyDown.Bind(k)), Hotkey("~*" k " up", HRKeyUp.Bind(k))
}
HRKeyDown(k, *) {
    was := Critical("On")
    try {
        if HRWas.keys.Get(k, false)
            return
        HRButtons(HRFront(), A_TickCount)
        HRKeyAt(k, A_TickCount)
    } finally
        Critical(was)
}
HRKeyAt(k, now) {
    global HRWait
    HRWas.keys[k] := true
    why := !HRFront() ? "Roblox not in front" : HRSet.typing ? "typing" : DllCall("GetAsyncKeyState", "int", 0x12, "short") ? "Alt held" : ""
    was := HRCdSel(now)
    if why = ""
        KLKey(HRSt, k, now), HRWait := ""
    HRCdLog("key " k (why != "" ? " not counted: " why : ", in hand: " was " -> " HRCdSel(now)), now)
}
HRCdSel(now) => IsObject(c := KLSel(HRSt, now)) ? c.key " " (c.name = "" ? "(not read yet)" : c.name) : "nothing"
HRCdLog(s, at := "") {
    static n := 0
    if !HRDebug
        return
    p := A_Temp "\rltools-cd.txt"
    try {
        if (n += 1) > 300
            FileDelete(p), n := 0
        FileAppend(FormatTime(, "HH:mm:ss") "." Format("{:03}", A_MSec) (at != "" ? " (" A_TickCount - at " ms ago)" : "") "  " s "`n", p, "UTF-8")
    }
}
HRRawOn() {
    global HRRaw
    sz := 8 + A_PtrSize, rid := Buffer(sz * 2, 0)
    for i, usage in [6, 2] {
        NumPut("ushort", 1, "ushort", usage, "uint", 0x100, rid, (i - 1) * sz)
        NumPut("ptr", A_ScriptHwnd, rid, (i - 1) * sz + 8)
    }
    if !DllCall("RegisterRawInputDevices", "ptr", rid, "uint", 2, "uint", sz)
        return false
    OnMessage(0xFF, HRRawIn, 1)
    return HRRaw := true
}
HRRawIn(wParam, lParam, *) {
    static hd := 8 + 2 * A_PtrSize, keys := Map(0x31, "1", 0x32, "2", 0x33, "3", 0x34, "4", 0x35, "5", 0x36, "6", 0x37, "7", 0x38, "8", 0x39, "9", 0x30, "0", 0xBD, "-", 0xBB, "=")
    static buf := Buffer(256)
    sz := 256
    if DllCall("GetRawInputData", "ptr", lParam, "uint", 0x10000003, "ptr", buf, "uint*", &sz, "uint", hd, "uint") > 256
        return
    if NumGet(buf, 0, "uint") = 0 && !(NumGet(buf, hd + 4, "ushort") & 0xF)
        return
    lag := (A_TickCount - DllCall("GetMessageTime", "int")) & 0xFFFFFFFF, now := A_TickCount - (lag < 5000 ? lag : 0)
    was := Critical("On")
    try {
        if NumGet(buf, 0, "uint") = 1 {
            vk := NumGet(buf, hd + 6, "ushort"), up := NumGet(buf, hd + 2, "ushort") & 1
            if !keys.Has(vk)
                return
            k := keys[vk]
            if up
                HRWas.keys[k] := false
            else if !HRWas.keys.Get(k, false)
                HRKeyAt(k, now)
        } else if NumGet(buf, 0, "uint") = 0 {
            f := NumGet(buf, hd + 4, "ushort"), fg := HRFront()
            for b in [["L", 1, 2], ["R", 4, 8]] {
                if f & b[2] {
                    if !HRWas.%b[1]% && fg
                        HRClick(b[1], now)
                    else if !HRWas.%b[1]% && HRSet.on && WinActive("ahk_group Roblox")
                        HRCdLog("click " b[1] " not counted: RLTools hadn't seen this Roblox window in front yet", now)
                    HRWas.%b[1]% := true
                }
                if f & b[3]
                    HRWas.%b[1]% := false
            }
        }
    } finally
        Critical(was)
}
HRKeyUp(k, *) => HRWas.keys[k] := false
HRFront() => HRSet.on && HRWas.front && DllCall("GetForegroundWindow", "ptr") = HRWas.front
HRButtons(fg, now) {
    for b in [["L", 1], ["R", 2]] {
        s := DllCall("GetAsyncKeyState", "int", b[2], "short"), down := (s & 0x8000) != 0
        if (down || s & 1) && !HRWas.%b[1]% && fg
            HRClick(b[1], now)
        HRWas.%b[1]% := down
    }
}

HRPoll() {
    static keys := [["1", 0x31], ["2", 0x32], ["3", 0x33], ["4", 0x34], ["5", 0x35], ["6", 0x36], ["7", 0x37], ["8", 0x38], ["9", 0x39], ["0", 0x30], ["-", 0xBD], ["=", 0xBB]]
    was := Critical("On")
    try {
        fg := HRSet.on && DllCall("GetForegroundWindow", "ptr") = HRWas.front && HRWas.front, now := A_TickCount
        for k in HRRaw ? [] : keys {
            down := (DllCall("GetAsyncKeyState", "int", k[2], "short") & 0x8000) != 0
            if down && !HRWas.keys.Get(k[1], false) && fg && !HRSet.typing && !DllCall("GetAsyncKeyState", "int", 0x12, "short")
                KLKey(HRSt, k[1], now)
            HRWas.keys[k[1]] := down
        }
        if !HRRaw
            HRButtons(fg, now)
        HRWaitLook(now)
        HRKeyed(fg && !HRSet.typing)
    } finally
        Critical(was)
}
HRKeyed(act) {
    static down := Map(), first := Map()
    for k in HRSet.list
        if SubStr(k.by, 1, 2) = "k:" {
            key := SubStr(k.by, 3), d := false
            try d := GetKeyState(key)
            if d && !down.Get(key, false) && act {
                if k.name = "Double Jump" {
                    prev := first.Get(key, 0), first[key] := A_TickCount
                    if !prev || A_TickCount - prev > 1500 {
                        down[key] := d
                        continue
                    }
                    first[key] := 0
                }
                HRBegin({name: k.name, side: "", secs: k.secs})
            }
            down[key] := d
        }
}
global HRWait := ""
HRWaitLook(now) {
    global HRWait
    if !IsObject(HRWait)
        return
    if HRWait.how = "left" && now - HRWait.at > KLGelidusEnd * 1000
        return HRWaitDone()
    if now - HRWait.at > 20000 || GetKeyState("Esc", "P")
        return HRWait := ""
    if HRWait.how = "enter" && (GetKeyState("Enter", "P") || GetKeyState("NumpadEnter", "P"))
        || HRWait.how = "rup" && !GetKeyState("RButton", "P")
        HRWaitDone()
}
HRWaitDone() {
    global HRWait
    hit := HRWait.hit, HRWait := ""
    HRBegin(hit)
    KLSnapBlock(HRMine(), hit.name, HRSnaps, A_TickCount)
}
HRClick(side, now) {
    global HRWait
    if !HRToGame()
        return HRCdLog("click " side " not counted: not on the game (the hotbar, the inventory or another window)", now)
    if IsObject(HRWait) && HRWait.how = "left" && side = "L"
        return HRWaitDone()
    if !IsObject(hit := KLUse(HRSt, side, now, HRMoves, HRSet.list))
        return HRCdLog("click " side ", in hand: " HRCdSel(now) ": no cooldown for it", now)
    HRCdLog("click " side ", in hand: " HRCdSel(now) " -> " hit.name " " hit.secs " s" (HRMine().Get(StrLower(hit.name) "|" hit.side, 0) - now > KLGrace ? " (still cooling: not again)" : ""), now)
    if hit.snap && (hit.name = "Gate" || hit.name = "Gelidus") && HRMine().Get(StrLower(hit.name) "|" hit.side, 0) <= now
        return HRWait := {hit: hit, at: now, how: hit.name = "Gate" ? "enter" : HRSet.khei ? "rup" : "left"}
    if hit.name = "Bloodline" && !((hp := HRHp()) != "" && hp < 10)
        return HRCdLog("Bloodline: health " (hp = "" ? "not read" : Round(hp) " %") ", not under 10 %: no cooldown", now)
    if hit.name = "Awakened"
        return HRSayUse("use|Awakened||" hit.secs "|0")
    if HRSet.ign && hit.snap && hit.name = "Ignis"
        HRIgnis(now)
    if hit.snap && hit.name = "Tenebris"
        return HRTenClick(hit, now)
    if !HRBegin(hit)
        return
    if hit.away
        KLAway(HRSt, now)
    if hit.name = "Snarvindur" || hit.snap
        KLSnapBlock(HRMine(), hit.name, HRSnaps, now, !hit.snap)
}
global HRTen := Map(), HRTenLook := []
HRTenOf() => HRTen.Has(HRSet.who) ? HRTen[HRSet.who] : (HRTen[HRSet.who] := KLTenNew())
HRTenClick(hit, now) {
    k := "tenebris|" hit.side
    if KLTenLooks(HRTenOf(), HRMine().Get(k, 0), now) = ""
        return HRCdLog("snap Tenebris: not counted (on cooldown, or the orbs aren't out yet)", now)
    if (lv0 := HRManaLevel()) < 0
        return HRCdLog("snap Tenebris: the mana bar couldn't be read: not counted (SETUP: the mana bar)", now)
    if lv0 < KLTenBelow
        return HRCdLog("snap Tenebris: the mana was " lv0 " % (not charged): not counted", now)
    HRTenLook.Push({hit: hit, lv0: lv0, at: now, who: HRSet.who}), SetTimer(HRTenWatch, 15)
}
HRTenWatch() {
    if !HRTenLook.Length
        return SetTimer(HRTenWatch, 0)
    lv := HRManaLevel(), now := A_TickCount
    i := HRTenLook.Length
    while i >= 1 {
        w := HRTenLook[i]
        if w.who != HRSet.who
            HRTenLook.RemoveAt(i)
        else if KLManaFell(w.lv0, lv) {
            HRTenLook.RemoveAt(i), k := "tenebris|" w.hit.side, ten := HRTenOf()
            what := KLTenCounted(ten, HRMine().Get(k, 0), w.at)
            if what = "cd" {
                HRMine()[k] := w.at + w.hit.secs * 1000, HRMine()[k "#"] := w.hit.secs
                HRSayUse("use|Tenebris|" w.hit.side "|" w.hit.secs "|" HRMine()[k])
            }
            HRCdLog("snap Tenebris: the mana fell " w.lv0 " -> " lv " %: " (what = "cast" ? "the cast (orbs out in 2 s)" : what = "orb" ? "orb " ten.n " of 4"
                : what = "cd" ? "the 4th orb, its cooldown starts" : "nothing"), w.at)
        } else if now - w.at > KLTenLook
            HRTenLook.RemoveAt(i), HRCdLog("snap Tenebris: the mana never fell below 20 % (" w.lv0 " -> " lv " %): not counted", w.at)
        i--
    }
}
HRManaLevel() {
    if !IsObject(r := HRWas.rect) || !HRWas.front || (f := StrSplit(HRSet.mbar, ",")).Length < 6 || Integer(f[5]) != r.w || Integer(f[6]) != r.h
        return -1
    if !IsObject(gr := RLTGrabWindow(HRWas.front, r.x + Integer(f[1]) + Integer(f[3]) // 2, r.y + Integer(f[2]), 1, Integer(f[4]))) || gr.h < 10
        return -1
    cols := []
    loop gr.h
        cols.Push(NumGet(gr.buf, (A_Index - 1) * gr.w * 4, "uint") & 0xFFFFFF)
    return MRLevel(cols)
}
HRClearBind(key) {
    static cur := ""
    if key == cur
        return
    HotIfWinActive "ahk_group Roblox"
    if cur != ""
        try Hotkey "$*" cur, "Off"
    cur := key
    if key != ""
        try Hotkey "$*" key, HRClearPress.Bind(key), "On"
        catch
            cur := ""
    HotIf
}
HRClearPress(key, *) {
    if HRSet.typing || !HRSet.on
        return SendEvent("{Blind}{" key "}")
    c := KLSel(HRSt, now := A_TickCount)
    if !IsObject(c) || c.name = ""
        return HRCdLog("CLEAR: nothing in hand that RLTools knows", now)
    if c.name = "Tenebris"
        HRTen[HRSet.who] := KLTenNew(), HRTenLook.Length := 0
    secs := Map()
    for side in ["", "L", "R"]
        secs[side] := HRMine().Get(StrLower(c.name) "|" side "#", 1)
    sides := KLClear(HRMine(), c.name, now)
    for side in sides
        HRSayUse("use|" c.name "|" side "|" secs[side] "|" now)
    HRCdLog("CLEAR " c.name ": " (sides.Length ? sides.Length " cooldown(s) cleared" : "it wasn't cooling (the waits its snap made are gone)"), now)
}
HRBegin(hit) {
    if !KLStart(HRMine(), hit, A_TickCount)
        return false
    HRSayUse("use|" hit.name "|" hit.side "|" hit.secs "|" HRMine()[StrLower(hit.name) "|" hit.side])
    return true
}
HRSteps(steps, i := 1) {
    global HRHeld
    if i = 1
        HRHeld.busy := true
    if !DllCall("IsWindow", "ptr", HRHeld.win) || DllCall("GetForegroundWindow", "ptr") != HRHeld.win
        return HRLetGo()
    steps[i][2].Call()
    if i = steps.Length
        return HRHeld.busy := false
    SetTimer HRSteps.Bind(steps, i + 1), -Max(1, steps[i + 1][1])
}
HRPut(key, down) {
    SendEvent "{Blind}{" key (down ? " down}" : " up}")
    down ? HRHeld.keys[key] := 1 : HRHeld.keys.Has(key) ? HRHeld.keys.Delete(key) : 0
}
HRLetGo() {
    for k in HRHeld.keys.Clone()
        HRPut(k, false)
    if HRHeld.mouse
        HRMouse(false)
    if HRHeld.HasProp("right") && HRHeld.right
        HRRight(false)
    HROwnG(false), HRHeld.busy := false
}
HRMouse(down) {
    static _ := SetMouseDelay(-1)
    SendMode("Event"), Click(down ? "Down" : "Up"), HRHeld.mouse := down
}
HRShieldBind(key) {
    static cur := ""
    if key == cur
        return
    HotIfWinActive "ahk_group Roblox"
    if cur != ""
        try Hotkey "$*" cur, "Off"
    cur := key
    if key != ""
        try Hotkey "$*" key, HRShieldPress.Bind(key), "On"
        catch
            cur := ""
    HotIf
}
HRShieldPress(key, *) {
    if HRSet.typing || !HRSet.on
        return (HRWhy("shield key typed: RLTools thinks you're typing in chat"), SendEvent("{Blind}{" key "}"))
    HRShieldKey()
}
HRWhy(s) {
    static n := 0
    if !HRDebug
        return
    p := A_Temp "\rltools-shield.txt"
    try {
        if (n += 1) > 200
            FileDelete(p), n := 0
        FileAppend(FormatTime(, "HH:mm:ss") "." Mod(A_MSec, 1000) "  " s "`n", p, "UTF-8")
    }
}
HRShieldKey() {
    c := KLSel(HRSt, A_TickCount)
    if IsObject(c) && c.name = "Ignis"
        return HRIgnisKey()
    HRViribus()
}
HRIgnisKey() {
    c := KLSel(HRSt, A_TickCount)
    if HRHeld.busy || A_TickCount < HRShield.until || !HRSet.on || HRSet.typing || !HRWas.front || !IsObject(c) || c.name != "Ignis" || !HRToGame()
        return
    Critical "On"
    SetMouseDelay(-1), HRHeld.win := HRWas.front, t0 := HRNow()
    try {
        HRRight(true)
        HRWaitTo(t0 + 12)
    } finally
        HRRight(false)
}
HRRight(down) {
    static _ := SetMouseDelay(-1)
    SendMode("Event"), Click("Right " (down ? "Down" : "Up")), HRHeld.right := down
}
HRViribus() {
    c := KLSel(HRSt, A_TickCount)
    why := HRHeld.busy ? "still doing the last one" : !HRSet.on ? "overlays off (not in game)" : HRSet.typing ? "typing" : !HRWas.front ? "Roblox not in front"
        : !IsObject(c) ? "no card selected" : c.name != "Viribus" ? "in hand: " (c.name = "" ? "a card not read yet" : c.name) : !HRToGame() ? "the mouse isn't over the game" : ""
    if why = "" && A_TickCount - HRHeld.vEnd < 40
        why := "pressed while the last one ran"
    if why = "" && A_TickCount < HRShield.until
        why := "still doing the last one"
    if why != ""
        return HRWhy("Viribus: nothing, " why)
    if DllCall("IsWindow", "ptr", HRShield.hwnd) {
        HRShield.until := A_TickCount + 10 + HRSet.vfat + HRSet.vfor + 40
        return DllCall("PostMessage", "ptr", HRShield.hwnd, "uint", 0x8070, "ptr", Min(HRSet.vfat, 0xFFFF) | Min(HRSet.vfor, 0xFFFF) << 16, "ptr", HRWas.front)
    }
    HRShieldStart()
    Critical "On"
    SetMouseDelay(-1), SetKeyDelay(-1, -1)
    HRHeld.win := HRWas.front, HRHeld.busy := true, alt := GetKeyState("Alt"), at := [], t0 := HRNow()
    DllCall("winmm\timeBeginPeriod", "uint", 1)
    try {
        HRMouse(true), at.Push(0)
        if !HRWaitTo(t0 + 10)
            return
        HRMouse(false), at.Push(Round(HRNow() - t0))
        if !HRWaitTo(t0 + 10 + HRSet.vfat)
            return
        HRPut("sc021", true), at.Push(Round(HRNow() - t0))
        if !HRWaitTo(t0 + 10 + HRSet.vfat + HRSet.vfor)
            return
        HRPut("sc021", false), at.Push(Round(HRNow() - t0))
    } finally {
        HRLetGo(), DllCall("winmm\timeEndPeriod", "uint", 1), HRHeld.vEnd := A_TickCount
        s := "", names := ["click", "let go", "F down", "F up"]
        for a in at
            s .= (A_Index = 1 ? "" : ", ") . names[A_Index] " " a
        HRWhy("Viribus: " s " ms" (at.Length < 4 ? "  (stopped: Roblox not in front)" : "") (alt ? "  (Alt looks held)" : ""))
    }
}
HRNow() {
    static f := 0
    if !f
        DllCall("QueryPerformanceFrequency", "int64*", &f)
    DllCall("QueryPerformanceCounter", "int64*", &c := 0)
    return c * 1000 / f
}
HRWaitTo(t) {
    while (left := t - HRNow()) > 0 {
        if DllCall("GetForegroundWindow", "ptr") != HRHeld.win
            return false
        DllCall("Sleep", "uint", left > 2 ? 1 : 0)
    }
    return DllCall("GetForegroundWindow", "ptr") = HRHeld.win
}
HRIgnis(at := 0) {
    why := HRHeld.busy ? "still doing the last one" : A_TickCount < HRShield.until ? "the last shield is still running" : !HRWas.front ? "Roblox not in front" : ""
    if why != ""
        return HRWhy("Ignis: nothing, " why)
    held := (DllCall("GetAsyncKeyState", "int", 0x47, "short") & 0x8000) != 0
    late := at ? A_TickCount - at : 0, g := Max(0, (held ? 10 : 150) - (late > 16 ? late : 0))
    if DllCall("IsWindow", "ptr", HRShield.hwnd) {
        HRShield.until := A_TickCount + g + 460
        HRWhy("Ignis snapped: G and F sent to the shield program (seen " late " ms after the click, G in " g " ms)")
        return DllCall("PostMessage", "ptr", HRShield.hwnd, "uint", 0x8072, "ptr", g | (Round(HRNow()) & 0xFFFFFFFF) << 16, "ptr", HRWas.front)
    }
    HRShieldStart(), HRWhy("Ignis: the shield program wasn't running (started now); pressed from here")
    HRHeld.win := HRWas.front
    if held
        HROwnG(true)
    steps := [[Max(1, g), () => HRPut("sc022", true)], [50, () => HRPut("sc022", false)], [1, () => HRPut("sc021", true)], [400, () => HRPut("sc021", false)]]
    if held
        steps.Push([25, () => HRHeld.ownG ? HRPut("sc022", true) : 0])
    steps.InsertAt(1, [0, () => 0]), HRSteps(steps)
}
HROwnG(on) {
    static made := false
    if on = HRHeld.ownG
        return
    HRHeld.ownG := on
    if !made && on
        made := true, Hotkey("*sc022", (*) => 0, "Off"), Hotkey("*sc022 up", (*) => (HRPut("sc022", false), SetTimer(HROwnG.Bind(false), -1)), "Off")
    if made
        Hotkey("*sc022", on ? "On" : "Off"), Hotkey("*sc022 up", on ? "On" : "Off")
}

HRHp() {
    if !IsObject(r := HRWas.rect) || !HRWas.front
        return ""
    s := BLSpots()["health"]
    gr := RLTGrabWindow(HRWas.front, r.x + r.w // 2 + s.dx, r.y + r.h - s.yb, s.w, s.h)
    if !IsObject(gr)
        return ""
    lv := BLLevel(BLCells("health", gr, 0, s.h // 2, s.w), "")
    return lv = "" ? "" : lv * 100 / s.w
}
HRToGame() {
    static pt := Buffer(8)
    DllCall("GetCursorPos", "ptr", pt), x := NumGet(pt, 0, "int"), y := NumGet(pt, 4, "int")
    if DllCall("GetAncestor", "ptr", DllCall("WindowFromPoint", "int64", NumGet(pt, "int64"), "ptr"), "uint", 2, "ptr") != HRWas.front || !IsObject(r := HRWas.rect)
        return false
    b := HRBox(r.x, r.y, r.w, r.h)
    if x >= b.x && x < b.x + b.w && y >= b.y
        return false
    if Abs(x - r.x - r.w // 2) <= r.w // 4 && y > r.y + r.h // 2 - 90 {
        f := RLTInvFrameBox(r.x, r.y, r.w, r.h)
        if RLTInvFrameIn(RLTGrabWindow(HRWas.front, f.x, f.y, f.w, f.h))
            return false
    }
    return true
}

HRLoop() {
    static hostPid := (DllCall("GetWindowThreadProcessId", "ptr", HRHost, "uint*", &p := 0), p)
    loop {
        h := DllCall("GetForegroundWindow", "ptr"), busy := false
        if HRSet.on && HRWas.front && h != HRWas.front && DllCall("IsWindow", "ptr", HRWas.front) && (DllCall("GetWindowThreadProcessId", "ptr", h, "uint*", &q := 0), q) = hostPid {
            try HRSee(HRWas.front, true)
            busy := true
        } else if HRSet.on && WinExist("ahk_id " h " ahk_group Roblox") {
            HRWas.front := h
            try HRSee(h)
            busy := true
        } else {
            HRWas.front := 0, HRSt.waiting := false
            if HROv.shown
                RLTOverlayHide(HROv), HRWas.key := "-"
        }
        Sleep busy ? 12 : 100
    }
}
HRSee(h, panel := false) {
    static read_ := 0, sawAt := 0
    WinGetClientPos &cx, &cy, &cw, &ch, h
    if cw < 300 || ch < 200
        return
    HRWas.rect := {x: cx, y: cy, w: cw, h: ch}, b := HRBox(cx, cy, cw, ch), now := A_TickCount
    gr := RLTGrabWindow(h, b.x, b.y, b.w, b.h)
    if !IsObject(gr)
        return
    cards := HRLook(gr, HREye, Max(0, cx - b.x), Min(b.w, cx + cw - b.x)), seen := []
    if cards.Length
        sawAt := now
    else if now - sawAt < 250
        return
    for c in cards {
        nm := "", c.read := HRKnown.Has(c.sig)
        if HRKnown.Has(c.sig)
            nm := HRKnown[c.sig]
        else {
            p := HRWas.names.Get(c.x, "")
            if IsObject(p) && p.sel != c.sel && p.key == c.key
                nm := p.name
            if !HRQueue.Has(c.sig)
                HRQueue[c.sig] := 0
            HRQueue[c.sig] := now, HRWas.todo := {gr: gr, c: c}
        }
        c.name := nm, seen.Push(c)
    }
    HRWas.names := Map()
    for c in seen
        HRWas.names[c.x] := c
    KLSeen(HRSt, seen, now)
    sl := ""
    for c in seen
        sl .= c.sel ? c.key " " (c.name = "" ? "(not read)" : c.name) : ""
    if (pic := seen.Length " cards, selected: " (sl = "" ? "none" : sl)) != HRWas.pic
        HRWas.pic := pic, HRCdLog("picture: " pic, now)
    s := KLSel(HRSt, now), say := IsObject(s) ? s.key "|" s.name : "|"
    if say != HRWas.sel && HRSay("sel|" say, 8)
        HRWas.sel := say
    HRDraw(gr, b, now)
    if HRWas.HasOwnProp("todo") && now - read_ > 25 {
        t := HRWas.todo
        for c in seen
            if c.sel && !HRKnown.Has(c.sig)
                t := {gr: gr, c: c}
        HRWas.DeleteProp("todo")
        if HRKnown.Count > 400
            HRKnown.Clear()
        HRKnown[t.c.sig] := HRName(HRRead(t.gr, t.c.x, t.c.y), HRNames), read_ := A_TickCount
    }
}
HRDraw(gr, b, now) {
    static raised := 0
    key := "", list := [], cd := HRMine()
    for c in HRSt.cards {
        nm := c.name
        if c.read && !HRMoves.Has(StrLower(nm))
            for side in ["R", "L"]
                if IsObject(k := KLBy(HRSet.list, c.key, side))
                    nm := k.name
        for s in KLShades(cd, nm, now, HRMoves) {
            secs := s.secs ? s.secs : s.left, d := {c: c, side: s.side, f: Min(1, s.left / secs), say: CSSays(s.left)}
            if s.secs >= KLDaySecs
                d.f := 1, d.say := "NEXT DAY"
            list.Push(d), key .= c.x "," c.y "," c.sel "," s.side "," Round(55 * d.f) "," d.say ";"
        }
    }
    if key = "" || HRSet.look = 0 {
        if HROv.shown
            RLTOverlayHide(HROv), HRWas.key := "-"
        return
    }
    key .= HRSet.look "|" HRSet.shade "|" b.x "," b.y
    if HRSet.look = 2
        for d in list
            key .= d.c.sig
    if key != HRWas.key || !HROv.shown {
        HRWas.key := key, bmp := KLCanvas(b.w, b.h, &g)
        for d in list
            KLShadeDraw(g, gr, d.c.x, d.c.y, d.c.sel, d.side, d.f, d.say, HRSet.look, HRSet.shade)
        RL.plain.Delete(g), DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
        RLTOverlayDraw(HROv, bmp, b.x, b.y, 1), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    }
    if now - raised > 250
        raised := now, HRAbove(b)
}
HRAbove(b) {
    h := HROv.hwnd, top := 0, prev := 0
    while h := DllCall("GetWindow", "ptr", h, "uint", 3, "ptr") {
        if !DllCall("IsWindowVisible", "ptr", h)
            continue
        try WinGetPos &x, &y, &w, &hh, h
        catch
            continue
        if x >= b.x - 2 && x <= b.x + 80 && Abs(y - b.y) <= 4 && w > 60 && w <= b.w && hh > 60 && hh <= 90
            top := h
    }
    if top {
        prev := DllCall("GetWindow", "ptr", top, "uint", 3, "ptr")
        DllCall("SetWindowPos", "ptr", HROv.hwnd, "ptr", prev ? prev : -1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
    }
}
