#Include %A_LineFile%\..\CastLogic.ahk
global CRFile := RegExReplace(A_LineFile, "\\[^\\]+$") "\HotbarRun.ahk", CRRun := {hwnd: 0, at: 0, sent: ""}, CRSel := {key: "", name: ""}, CRHad := Map()
global CSAutoOn := IniRead(RLTINI, "Cooldowns", "Auto", 1) = 1
if !(A_Args.Length && A_Args[1] = "--preview")
    OnMessage(0x8061, RLTP(CRHello)), OnMessage(0x4A, RLTP(CRTake))
RLTRun("Cooldowns on the hotbar", CRSync, 100, () => CDEnabled || MHEnabled, true)

CRSync() {
    if CRRun.hwnd && !DllCall("IsWindow", "ptr", CRRun.hwnd)
        CRRun.hwnd := 0
    if !CDEnabled && !MHEnabled {
        if CRRun.hwnd
            DllCall("PostMessage", "ptr", CRRun.hwnd, "uint", 0x8063, "ptr", 0, "ptr", 0), CRRun.hwnd := 0
        return
    }
    if !CRRun.hwnd {
        if A_TickCount - CRRun.at > 5000 || !CRRun.at {
            CRRun.at := A_TickCount
            try Run '"' RLTAhk("Hotbar") '" "' CRFile '" ' A_ScriptHwnd
        }
        return
    }
    st := "on=" (RLTOverlayNow && RLTPickPrompt = "" && !CDMoving ? 1 : 0) "`ntyping=" (RLTTyping || RLTSuspended ? 1 : 0) "`ndim=" (RLTOverlayDim ? 1 : 0) "`nlook=" (CDEnabled ? CSLook : 0) "`nshade=" CSShade "`nign=" (MHEnabled && MHIgn ? 1 : 0) "`nskey=" MHKeyName() "`nvfat=" MHFAtNow() "`nvfor=" MHFFor()
    if st != CRRun.sent && CRSend(st)
        CRRun.sent := st
    static more := "", at := 0, for_ := 0
    if for_ = CRRun.hwnd && A_TickCount - at < 1000
        return
    static who := "-"
    if who != YACurId "|" (IsObject(a := YACur()) ? YAV(a.v, "Life|Day") : "")
        who := YACurId "|" (IsObject(a) ? YAV(a.v, "Life|Day") : ""), SetTimer(CRLoadSaved, -300)
    at := A_TickCount, text := CRMore()
    if (text != more || for_ != CRRun.hwnd) && CRSend(text)
        more := text, for_ := CRRun.hwnd
}
CRMore() {
    a := YACur(), own := "", spells := "", names := ""
    for o in CSOwners(IsObject(a) ? a.v : "")
        own .= (own = "" ? "" : "|") o
    for k, s in SWSpells
        spells .= (spells = "" ? "" : "|") s.name "~" (IsObject(s.snap) && SWSnapHave(s.name) ? 1 : 0), names .= (names = "" ? "" : "|") s.name
    for n in SWPotionNames()
        names .= "|" n
    list := []
    for k in CSSkills()
        if !CSAuto(k.name)
            list.Push(k)
    for c in CDList
        if c.HasOwnProp("auto") && c.skill.by ~= "^k:"
            list.Push(c.skill)
    return "auto=" (CSAutoOn ? 1 : 0) "`nkhei=" (IsObject(a := YACur()) && YAKhei(a.v) ? 1 : 0) "`nwho=" YACurId "`nlist=" CSText(list) "`nowners=" own "`nspells=" spells "`nnames=" names
        . "`nmbar=" CRManaBar() "`nckey=" RLTHotkeyName("CdClear")
}
CRManaBar() {
    try {
        if SWClient(&cx, &cy, &cw, &ch) && IsObject(b := SWManaBarAt(cw, ch))
            return b.x "," b.y "," b.w "," b.h "," cw "," ch
    }
    return ""
}
CRSend(text) {
    if !CRRun.hwnd
        return false
    buf := Buffer(StrPut(text, "UTF-16") * 2), StrPut(text, buf, "UTF-16"), cds := Buffer(A_PtrSize * 3, 0)
    NumPut("uptr", 0x4352, cds, 0), NumPut("uint", buf.Size, cds, A_PtrSize), NumPut("ptr", buf.Ptr, cds, A_PtrSize * 2)
    return DllCall("SendMessageTimeout", "ptr", CRRun.hwnd, "uint", 0x4A, "ptr", A_ScriptHwnd, "ptr", cds, "uint", 0x2, "uint", 200, "ptr*", &r := 0)
}
CRHello(wParam, *) {
    CRRun.hwnd := wParam, CRRun.sent := ""
    SetTimer(Again, -1)
    return 0
    Again() {
        CRSync(), CRLoadSaved()
        for k, h in CRHad
            if h.until > A_TickCount && h.who = YACurId
                CRSend("cd=" k "|" h.until "|" h.secs)
    }
}
CRTell(name, side, till, secs) {
    CRHad[name "|" side] := {until: till, secs: secs, who: YACurId}
    SetTimer(() => CRSend("cd=" name "|" side "|" till "|" secs), -1)
}
CRTake(wParam, lParam, *) {
    if NumGet(lParam, 0, "uptr") != 0x4352 || wParam != CRRun.hwnd
        return
    f := StrSplit(StrGet(NumGet(lParam, A_PtrSize * 2, "ptr"), "UTF-16"), "|")
    if f[1] = "sel" && f.Length > 2
        CRSel.key := f[2], CRSel.name := f[3]
    else if f[1] = "use" && f.Length > 4
        SetTimer(CRUsed.Bind(f[2], f[3], Number(f[4]), Integer(f[5])), -1)
    return true
}
CRUsed(name, side, secs, till, saved := false) {
    global CSBerserkTill
    if till && !saved && (name = "Resurrection" || name = "Dragon Awakening" || name = "Galvanize" || name = "Bloodline")
        CPSay("res")
    if till
        CRHad[name "|" side] := {until: till, secs: secs, who: YACurId}
    if till && !saved && till <= A_TickCount + 50
        CRForget(name, side)
    else if till && !saved && (secs >= 60 || secs >= 999999)
        CRSave(name, side, secs, till)
    if !CDEnabled
        return
    if till && !saved && (name = "Soul Rip" && side = "R" && CSRuneFree() || name = "Berserk Mode") && secs > 25
        CSBerserkTill := till - Round((secs - 25) * 1000), CSRune.ready := till, CSRune.at := A_TickCount, CSRune.sure := true
    else if till && !saved && name = "Soul Rip" && side = "R"
        CSBerserkClick(till, secs)
    hit := ""
    for c in CDList
        if c.HasOwnProp("skill") && (c.skill.name = name || side = "R" && c.skill.name = name " M2")
            hit := c
    if IsObject(hit) && name = "Awakened"
        return (CSDodgeRing(), CSDodgeClick(hit))
    if !till
        return
    if !IsObject(hit) && CSLook = 0 {
        i := CDList.Length + 1
        if CSPool.Length < i
            CSPool.Push(RLTOverlayNew(true))
        CDList.Push(hit := {key: "Skill" i, skill: {name: name, secs: secs, by: ""}, auto: true, passing: true, icon: "", letters: CSInitials(name), secs: secs, ov: CSPool[i], until: 0})
    }
    if IsObject(hit)
        hit.until := till, hit.secs := secs
    SetTimer(RLTP(CDTick), 33), CDTick()
}
CRUnixMs() => DateDiff(A_NowUTC, "19700101", "Seconds") * 1000
CRSave(name, side, secs, till) {
    if YACurId = "" || !IsObject(a := YACur())
        return
    val := secs >= 999999 ? "day|" YAV(a.v, "Life|Day") "|" secs : "at|" (CRUnixMs() + till - A_TickCount) "|" secs
    YAChange(YACurId, (v) => v["Cooldowns|" name "|" side] := val)
}
CRForget(name, side) {
    if YACurId = "" || !IsObject(a := YACur()) || YAV(a.v, "Cooldowns|" name "|" side) = ""
        return
    YAChange(YACurId, (v) => v.Has("Cooldowns|" name "|" side) ? v.Delete("Cooldowns|" name "|" side) : 0)
}
CRLoadSaved() {
    if !IsObject(a := YACur())
        return
    day := YAV(a.v, "Life|Day"), gone := [], now := CRUnixMs()
    for k, val in a.v {
        if SubStr(k, 1, 10) != "Cooldowns|"
            continue
        p := StrSplit(SubStr(k, 11), "|"), f := StrSplit(val, "|")
        if p.Length < 2 || f.Length < 3
            continue
        if f[1] = "day" ? day != "" && day != f[2] : Number(f[2]) <= now
            gone.Push(k)
        else {
            till := f[1] = "day" ? A_TickCount + 999999000 : A_TickCount + (Number(f[2]) - now)
            CRUsed(p[1], p[2], Number(f[3]), till, true), CRSend("cd=" p[1] "|" p[2] "|" till "|" f[3])
        }
    }
    if gone.Length
        YAChange(a.id, (v) => CRDrop(v, gone))
    for k in gone
        p := StrSplit(SubStr(k, 11), "|"), CRHad.Has(p[1] "|" p[2]) ? CRHad.Delete(p[1] "|" p[2]) : 0, CRSend("cd=" p[1] "|" p[2] "|0|0")
}
CRDrop(v, keys) {
    for k in keys
        v.Delete(k)
}
CRLeft() {
    best := 0
    if CRSel.name != ""
        for side in ["", "L", "R"]
            if IsObject(h := CRHad.Get(CRSel.name "|" side, "")) && h.who = YACurId && side != "R"
                best := Max(best, h.until - A_TickCount)
    return best / 1000
}
CSPassives(v) {
    out := []
    if !CSAutoOn || !IsObject(v)
        return out
    for o in CSOwners(v)
        switch o {
            case "Fischeran": out.Push({name: "Wind Shield", secs: 60, by: ""})
            case "Dzin": out.Push({name: "Awakened", secs: 60, by: ""})
            case "Whisperer": out.Push({name: "Double Jump", secs: 4, by: "k:Space"})
        }
    return out
}
