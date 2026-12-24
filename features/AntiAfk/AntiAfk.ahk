#Include %A_LineFile%\..\AfkLogic.ahk
#Include %A_LineFile%\..\QuickSwitch.ahk
global AA := {busy: false, gone: Map(), st: Map(), slow: Map(), blind: Map(), nav: Map(), navLet: Map(), any: false, by: ""}
global AAEvery := Map("ff", 90000, "menu", 15 * 60000)
global AAKept := Map(), AAKeptAt := 0
AAGet(k, d := "") {
    global AAKept, AAKeptAt
    if A_TickCount - AAKeptAt > 5000
        AAKept := Map(), AAKeptAt := A_TickCount
    if !AAKept.Has(k)
        AAKept[k] := IniRead(RLTINI, "AntiAfk", k, Chr(1))
    return AAKept[k] == Chr(1) ? d : AAKept[k]
}
AASet(k, v) {
    AAKept[k] := v = "" ? Chr(1) : v
    v = "" ? IniDelete(RLTINI, "AntiAfk", k) : IniWrite(v, RLTINI, "AntiAfk", k)
}
AAMode(id) => AAGet("Mode_" id)
AAOn(id) => AAMode(id) != "" || AAFarming(id)
AAFarming(id) => AAGet("Farm_" id) != ""
AAAny() => AA.any
AAAnyNow() {
    for k, v in AAPairs()
        if k ~= "^(Mode|Farm)_" && v != ""
            return true
    return false
}
AAPairs() {
    out := Map()
    try for line in StrSplit(IniRead(RLTINI, "AntiAfk"), "`n", "`r")
        if p := InStr(line, "=")
            out[SubStr(line, 1, p - 1)] := SubStr(line, p + 1)
    return out
}
AAWhat(id) {
    end := (u := AAGet("Until_" id)) = "" ? "" : "  ·  UNTIL DAY " u
    if AAFarming(id)
        return "GACHA FARM: " AAFarmSays(AAGet("Farm_" id)) AAPhase(id) end
    m := AAMode(id)
    return m = "ff" ? "ANTI AFK: STAY IN FF" AAPhase(id) end : m = "menu" ? "ANTI AFK: NO FF / MENU SIT" end : ""
}
AAPhase(id) => !AA.st.Has(id) ? "" : AA.st[id].stuck ? "  ·  CAN'T GET IN" : AA.st[id].HasOwnProp("end") ? "  ·  LAST DAY, TO THE MENU…" : AA.st[id].ph = "toMenu" ? "  ·  MENU…" : AA.st[id].ph = "toGame" ? "  ·  PLAY…" : ""
AAChairSlot(id) => AAGet("Chair_" id)
AAChairSays(id) => (s := AAChairSlot(id)) = "" ? "OFF" : "SLOT " s
AAChairPicked(ids, item) {
    for id in ids
        AASet("Chair_" id, item = "OFF" ? "" : SubStr(item, 6)), AALog(AAState(id, AAEvery["ff"]), "auto chair: " item)
    AAChanged()
}
AAChair(slot, h) {
    WinGetClientPos &x, &y, &w, &hh, "ahk_id " h
    if !AATap(h, slot, 2)
        return false
    Sleep 350
    px := x + w // 2, py := y + hh * 64 // 100
    MouseMove px - 2, py, 0
    Sleep 60
    MouseMove px, py, 0
    Sleep 150
    if !WinActive("ahk_id " h)
        return false
    Click "Down"
    Sleep 60
    Click "Up"
    Sleep 600
    return AATap(h, slot, 2)
}
AAFarmSays(f) => f = "endless" ? "ENDLESS" : StrUpper(StrReplace(StrReplace(StrReplace(f, "snarvindur", "snarv"), "percutiens", "perc"), ",", " + "))

AAPick(ids, sx, sy) {
    ids := IsObject(ids) ? ids : [ids], cur := ""
    items := ["ANTI AFK: STAY IN FF", "ANTI AFK: NO FF / MENU SIT", "SPELL GACHA FARM…", "OFF", "AUTO CHAIR: " AAChairSays(ids[1]) "…"]
    for id in ids {
        m := AAMode(id), c := items[AAFarming(id) ? 3 : m = "ff" ? 1 : m = "menu" ? 2 : 4]
        cur := A_Index = 1 || cur = c ? c : ""
    }
    RLTDropdown(items, sx, sy, 220, AAPicked.Bind(ids, sx, sy), cur)
}
AAPicked(ids, sx, sy, item) {
    if InStr(item, "AUTO CHAIR") = 1 {
        r := ["OFF"]
        for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
            r.Push("SLOT " k)
        return RLTDropdown(r, sx, sy, 220, AAChairPicked.Bind(ids), AAChairSlot(ids[1]) = "" ? "OFF" : "SLOT " AAChairSlot(ids[1]))
    }
    if item = "SPELL GACHA FARM…" {
        r := ["ENDLESS (until out of silver)", "SNARVINDUR", "HOPPA", "PERCUTIENS", "SNARVINDUR + HOPPA", "SNARVINDUR + PERCUTIENS", "HOPPA + PERCUTIENS", "SNARVINDUR + HOPPA + PERCUTIENS"]
        return RLTDropdown(r, sx, sy, 270, AAFarmPicked.Bind(ids, sx, sy))
    }
    Go() {
        for id in ids
            AASet("Farm_" id, ""), AASet("Until_" id, ""), AASet("Mode_" id, InStr(item, "STAY IN FF") ? "ff" : InStr(item, "NO FF") ? "menu" : ""), AAFresh(id)
            , AALog(AAState(id, AAEvery["ff"]), "you picked: " item)
        AAChanged()
    }
    if item = "OFF"
        return Go()
    SetTimer () => AAUntilAsk(ids, sx, sy, Go), -50
}
AAUntilAsk(ids, sx, sy, go) {
    st := {go: go, done: false}
    RLTDropdown(["NO END", "UNTIL DAY…"], sx, sy, 220, AAUntilPick.Bind(ids, sx, sy, st), "NO END")
    at := A_TickCount
    Watch() {
        if st.done
            return
        if RLTDropShutAt < at
            return SetTimer(Watch, -300)
        st.done := true, st.go.Call()
    }
    SetTimer Watch, -300
}
AAUntilPick(ids, sx, sy, st, item) {
    if st.done
        return
    st.done := true, st.go.Call()
    if item = "NO END"
        return
    now := ""
    for a in YAAll()
        if a.id = ids[1]
            now := YAV(a.v, "Life|Day")
    RLTAsk(ids.Length > 1 ? "Until which day? (each one's own)" : "Until which day?" (now != "" ? " It's day " now " now." : ""), "", AAUntilSet.Bind(ids), sx, sy, 300)
}
AAUntilSet(ids, text) {
    if !RegExMatch(text, "\d+", &m) || Integer(m[0]) < 1
        return PRTip("No day set: it goes on without an end.")
    for id in ids
        AASet("Until_" id, Integer(m[0]))
    AAChanged()
}
AADayCame(a, h, see, danger) {
    u := AAGet("Until_" a.id)
    if !AFDayCame(YAV(a.v, "Life|Day"), u)
        return ""
    st := AAState(a.id, AAEvery["ff"])
    if AAFarming(a.id) || AAMode(a.id) = "ff" {
        if !st.HasOwnProp("end")
            st.end := true, DB.sig := "", AALog(st, "day " u " came: into the menu")
        if (what := AFEnd(st, see, A_TickCount, danger)) != "done"
            return what = "" ? "wait" : what
    }
    AALog(st, "day " u " came: stopped, in the menu")
    AASet("Farm_" a.id, ""), AASet("Mode_" a.id, ""), AASet("Until_" a.id, ""), AAFresh(a.id)
    DBNote(YAName(a.v) ": day " u ", in the menu, ANTI AFK off")
    SetTimer RLTP(AAChanged), -50
    return "off"
}
AATimeUp() => AAGet("TimeUp", 0) = 1
AATimeClose() {
    static since := 0
    if !AATimeUp()
        return
    if !since
        since := A_TickCount
    if A_TickCount - since < 3000
        return SetTimer(() => AAScreenTime() ? 0 : since := 0, -10000)
    since := 0
    for a in YAAll()
        if AAOn(a.id) && (h := RMWindow(a.v)) {
            AALog(AAState(a.id, AAEvery["ff"]), "time's up: its window closed")
            try PostMessage(0x10, 0, 0, , "ahk_id " h)
        }
}
AAFarmPicked(ids, sx, sy, item) {
    f := InStr(item, "ENDLESS") ? "endless" : StrLower(StrReplace(item, " + ", ","))
    Go() {
        for id in ids {
            AASet("Farm_" id, f), AASet("Mode_" id, "ff"), AASet("Gains_" id, ""), AASet("Tries_" id, ""), AASet("Until_" id, ""), AAFresh(id)
            AALog(AAState(id, AAEvery["ff"]), "you picked: SPELL GACHA FARM, " f)
            try GCStart(id)
        }
        AAChanged()
    }
    SetTimer () => AAUntilAsk(ids, sx, sy, Go), -50
}
AAFresh(id) {
    AA.st.Has(id) ? AA.st.Delete(id) : 0
    if AAOn(id)
        AAState(id, AAEvery[AAFarming(id) || AAMode(id) = "ff" ? "ff" : "menu"]).new := A_TickCount
}
AAChanged() {
    SetTimer RLTP(AATick), -150
    AA.any := AAAnyNow(), RLTHud.othOn := -1
    RLTRunSync()
    try DB.sig := "", DBDraw()
    try EDRender()
}
AAGains(id, sx, sy) {
    g := AAGet("Gains_" id), items := []
    for s in StrSplit(g, "|")
        if s != ""
            items.Push(s)
    if !items.Length
        items.Push("Nothing yet")
    RLTDropdown(items, sx, sy, 240, (*) => 0)
}
AAPickAny(sx, sy) {
    open := []
    for a in YAAll()
        if RMWindow(a.v)
            open.Push(a)
    if !open.Length
        return PRTip("No account of yours is open in Roblox (Account Manager tells RLTools which window is whose).")
    if open.Length = 1
        return AAPick(open[1].id, sx, sy)
    names := [], ids := Map()
    for a in open
        n := YAName(a.v) (AAOn(a.id) ? "  ·  " AAWhat(a.id) : ""), names.Push(n), ids[n] := a.id
    RLTDropdown(names, sx, sy, 300, (n) => SetTimer(() => AAPick(ids[n], sx, sy), -50))
}

AAState(id, every) => AA.st.Has(id) ? AA.st[id] : AA.st[id] := AFNew(A_TickCount, every)
AATick(only := "") {
    static in_ := false
    if in_
        return
    in_ := true
    if only = "" && !RLTSuspended && AAOpenOn()
        DllCall("SetThreadExecutionState", "uint", 0x3)
    try AATickNow(only)
    finally in_ := false
    AAFast()
}
AAKeepClosed() => AAGet("KeepClosed", 0) = 1
AAFightWait() => AAGet("FightWait", 1) != 0
AAClosedOff(a) {
    if AAKeepClosed()
        return false
    if !AA.gone.Has(a.id)
        return (AA.gone[a.id] := A_TickCount, false)
    if A_TickCount - AA.gone[a.id] < 60000
        return false
    AA.gone.Delete(a.id)
    AASet("Farm_" a.id, ""), AASet("Mode_" a.id, ""), AASet("Until_" a.id, ""), AAFresh(a.id)
    try DBNote(YAName(a.v) ": its Roblox closed, ANTI AFK off")
    SetTimer RLTP(AAChanged), -50
    return true
}
AAOpenOn() {
    for a in YAAll()
        if AAOn(a.id) && RMWindow(a.v)
            return true
    return false
}
AATickNow(only) {
    if AAScreenTime()
        return AATimeClose()
    if AA.busy || RLTTyping || RLTSuspended
        return
    jobs := [], soon := [], now := A_TickCount, mine := AAMine()
    for a in YAAll() {
        if !AAOn(a.id) || RSBusy(a.id)
            continue
        if !(h := RMWindow(a.v)) {
            if AA.st.Has(a.id)
                AAFresh(a.id)
            if only = "" && AAClosedOff(a)
                return
            continue
        }
        AA.gone.Has(a.id) ? AA.gone.Delete(a.id) : 0
        ff := AAFarming(a.id) || AAMode(a.id) = "ff", every := AAEvery[ff ? "ff" : "menu"], st := AAState(a.id, every)
        if only != "" && st.ph != only
            continue
        now := A_TickCount, first := ff && st.HasOwnProp("new") && now - st.new < 60000
        if h = mine && !first {
            if AAFarming(a.id) && (AAGet("Due_" a.id) = 1 || (d := YAV(a.v, "Life|Day")) != "" && d != AAGet("Day_" a.id))
                try GCWhy(a.id, "you're playing in its window (it rolls there once you've left it alone for a minute)")
            AFYou(st, now, every, ff)
            if !st.HasOwnProp("you")
                st.you := 1, AALog(st, "you're playing there (" AA.by "): its rounds wait until you've left it alone for a minute")
            continue
        }
        if st.HasOwnProp("you")
            st.DeleteProp("you"), AALog(st, "you've left it: its rounds go on")
        danger := DB.danger.Has(h) && DB.danger[h], see := ""
        if only = "" && AFDayCame(YAV(a.v, "Life|Day"), AAGet("Until_" a.id)) && st.ph != "toMenu" {
            if ff && (see := AAMenuSeen(h)) = "" && WinGetMinMax("ahk_id " h) = -1
                AAUnmin(h)
            if (d := AADayCame(a, h, see, danger)) = "menu"
                jobs.Push({h: h, st: st, what: "to the menu", fn: AAKeys.Bind("menu")})
            if d != ""
                continue
        }
        if !ff {
            if now - st.last >= every && now >= st.hold && !danger
                jobs.Push({h: h, st: st, what: "punch", fn: AAPunch})
            continue
        }
        if st.ph = "rest" && !first && !(st.HasOwnProp("chair") && st.chair > 0)
            try if GCWants(a.id, h)
                return
        see := AAMenuSeen(h)
        if see = "" && (st.ph != "rest" || now - st.last >= every) && WinGetMinMax("ahk_id " h) = -1
            AAUnmin(h)
        if first && see = 1 && st.last > st.new && st.ph = "rest"
            st.DeleteProp("new")
        was := st.ph, ld := st.ph = "toMenu" && see = 0 ? AALoading(h) : 0, what := AFStep(st, see, ld, now, danger, every)
        if what = "" && see = "" && st.ph = "rest" && now - st.last >= every && now - (st.HasOwnProp("blind") ? st.blind : 0) > 120000
            st.blind := now, AALog(st, "a round is due, but its window can't be seen (minimized or black): nothing pressed")
        if what != "" || st.ph != was
            AALog(st, was " > " st.ph "  in game: " (see = "" ? "?" : see) "  loading: " ld " of " st.most (danger ? "  IN DANGER" : "") (what != "" ? "  wants " what : ""))
        if was = "toGame" && st.ph = "rest" && AAChairSlot(a.id) != ""
            st.chair := 3
        if what = "" && see = 1 && st.ph = "rest" && AA.nav.Get(h, false) && now > AA.navLet.Get(h, 0)
            what := "navigation off"
        if what = "" && see = 1 && st.ph = "rest" && !danger && st.HasOwnProp("chair") && st.chair > 0 && now >= st.hold && AAChairSlot(a.id) != "" {
            st.chair -= 1
            jobs.Push({h: h, st: st, what: "chair", fn: AAChair.Bind(AAChairSlot(a.id))})
            continue
        }
        job := {h: h, st: st, what: what, fn: what = "navigation off" ? AANavOff : AAKeys.Bind(what)}
        if what != ""
            jobs.Push(job)
        else if see = 1 && st.ph = "rest" && !danger && now >= st.hold && now - st.last > every * 0.75
            job.what := "menu", job.fn := AAKeys.Bind("menu"), soon.Push(job)
    }
    if !jobs.Length
        return
    for j in jobs
        if j.what = "menu" {
            jobs.Push(soon*)
            break
        }
    if !AACalm()
        return
    AAInto(jobs)
    for j in jobs {
        AALog(j.st, j.what (j.HasOwnProp("ok") && j.ok ? "" : " NOT DONE"))
        if !j.HasOwnProp("ok") || !j.ok
            j.st.hold := A_TickCount + (j.what = "play" ? 600 : 5000)
        else if j.what = "navigation off"
            continue
        else if j.what = "chair"
            j.st.chair := 0
        else if j.what = "to the menu"
            j.st.endAt := A_TickCount
        else if j.what = "punch"
            j.st.last := A_TickCount
        else
            AFDid(j.st, j.what, A_TickCount)
    }
    DB.sig := ""
}
AAFast() {
    static on := false
    want := false
    for id, st in AA.st
        want := want || st.ph = "toMenu"
    if want != on
        on := want, SetTimer(RLTP(AAFastTick), want ? 200 : 0)
}
AAFastTick() => AATick("toMenu")
AAMine() {
    static last := 0, at := 0, cur := 0, mx := 0, my := 0, hook := false
    if !hook
        hook := true, InstallKeybdHook()
    h := WinActive("ahk_group Roblox")
    CoordMode("Mouse", "Screen"), MouseGetPos(&x, &y)
    by := !h || AA.busy || h != cur ? "" : A_TimeIdleKeyboard < 1500 ? "keys" : GetKeyState("LButton", "P") || GetKeyState("RButton", "P") ? "a mouse button"
        : Abs(x - mx) + Abs(y - my) >= 3 && AAOver(h, x, y) ? "the mouse" : ""
    if by != ""
        last := h, at := A_TickCount, AA.by := by
    cur := h, mx := x, my := y
    return last && WinExist("ahk_id " last) && AFPlaying(A_TickCount - at) ? last : 0
}
AAOver(h, x, y) {
    try WinGetClientPos &cx, &cy, &cw, &ch, "ahk_id " h
    catch
        return false
    return x >= cx && y >= cy && x < cx + cw && y < cy + ch
}
AALog(st, text) {
    f := A_Temp "\RLTools\antiafk.log"
    try {
        DirCreate A_Temp "\RLTools"
        if FileExist(f) && FileGetSize(f) > 60000
            old := FileRead(f), FileDelete(f), FileAppend(SubStr(old, -20000), f)
        n := 0
        for id, s in AA.st
            if s == st
                n := A_Index
        FileAppend FormatTime(, "MM-dd HH:mm:ss") "  account " n "  " text "`n", f
    }
}
AAUnmin(h) => (DllCall("ShowWindow", "ptr", h, "int", 4), DllCall("SetWindowPos", "ptr", h, "ptr", 1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13))
AAScreenTime() {
    try return (a := WinExist("A")) && WinGetProcessName("ahk_id " a) = "WpcMon.exe"
    return false
}
AACalm() {
    static since := 0, asked := 0
    if A_TickCount - asked > 3000
        since := A_TickCount
    asked := A_TickCount, t := asked - since, held := false
    for k in ["LButton", "RButton", "Shift", "Ctrl", "Alt", "Space"]
        held := held || GetKeyState(k, "P")
    act := WinExist("A")
    if AAScreenTime() || AAShieldBusy() && t < 5000
        return false
    if WinActive("ahk_group Roblox") && AAFightWait() && MMInCombatNow()
        return false
    if held
        return false
    if WinActive("ahk_group Roblox") && t < 45000 && MMInCombat()
        return false
    if t < 60000 && act && !WinActive("ahk_group Roblox") && !AAOurs(act) && A_TimeIdleKeyboard < 1500
        return false
    asked := 0
    return true
}
AAShieldBusy() {
    if !h := DllCall("OpenMutex", "uint", 0x100001, "int", 0, "str", "RLToolsShieldBusy", "ptr")
        return false
    r := DllCall("WaitForSingleObject", "ptr", h, "uint", 0, "uint")
    if r = 0 || r = 0x80
        DllCall("ReleaseMutex", "ptr", h)
    DllCall("CloseHandle", "ptr", h)
    return r = 0x102
}
AAQuiet(ms := 600) {
    if A_TimeIdlePhysical < ms
        return false
    for k in ["LButton", "RButton", "Shift", "Ctrl", "Alt", "w", "a", "s", "d", "Space"]
        if GetKeyState(k, "P")
            return false
    return true
}
AAIn(h, fn) => AAInto([{h: h, fn: (w) => (fn.Call(w), true)}], false) > 0
AAKeys(what, h) {
    see := AAMenuSeen(h)
    if what = "menu" ? see != 1 : see != 0
        return false
    if what = "menu" && !GCTidy(h)
        return false
    k := AA.slow.Has(h) ? 2 : 1, on := false
    if AANav(h, what) {
        AATap(h, "vkDC", k)
        if !AANavIs(h, what, false, 300 * k)
            return false
    }
    loop 2
        if !AATap(h, "vkDC", k)
            return false
        else if on := AANavIs(h, what, true, 300 * k)
            break
    if !on {
        n := AA.blind.Get(h, 0) + 1, AA.blind[h] := n, AALog(AAStateOf(h), what ": no frame on its button (" n ")")
        if n < 4
            return false
        if !AATap(h, "vkDC", k)
            return false
        Sleep 60
    } else
        AA.blind[h] := 0
    if !AATap(h, "Enter", k)
        return false
    Sleep 25 * k
    AATap(h, "vkDC", k)
    if what = "menu"
        SetTimer AATook.Bind(h), -2300
    CPSay("afk")
    return true
}
AATap(h, key, k := 1) {
    if !WinActive("ahk_id " h)
        return false
    Send "{" key " down}"
    Sleep 30 * k
    Send "{" key " up}"
    return true
}
AANav(h, what) {
    try WinGetClientPos &cx, &cy, &cw, &ch, "ahk_id " h
    catch
        return false
    if cw < 100 || ch < 100
        return false
    b := what = "menu" ? RLTMenuLookBox(cx, cy, cw, ch) : {x: cx + 8, y: cy + ch // 2, w: Max(230, cw * 3 // 10), h: ch * 45 // 100}
    return AFFrame(RLTGrabWindow("ahk_id " h, b.x, b.y, b.w, b.h))
}
AANavIs(h, what, want, ms) {
    t := A_TickCount
    loop {
        if AANav(h, what) = want
            return true
        if A_TickCount - t > ms
            return false
        Sleep 10
    }
}
AANavOff(h) {
    if !AANav(h, "menu")
        return true
    AATap(h, "vkDC")
    if AANavIs(h, "menu", false, 400)
        return true
    AATap(h, "vkDC")
    AA.navLet[h] := A_TickCount + 600000
    return false
}
AAStateOf(h) {
    for a in YAAll()
        if AA.st.Has(a.id) && RMWindow(a.v) = h
            return AA.st[a.id]
    return ""
}
AATook(h) => AAMenuSeen(h) = 1 ? AA.slow[h] := 1 : 0
AAPunch(h) {
    WinGetClientPos &x, &y, &w, &hh, "ahk_id " h
    MouseMove x + w // 2, y + hh // 2, 0
    Sleep 40
    if !WinActive("ahk_id " h)
        return false
    Click "Down"
    Sleep 50
    Click "Up"
    return true
}
AAPress(list, want) {
    if AA.busy
        return DBNote("Busy in another window: once more in a moment")
    woke := false, jobs := [], there := 0, dark := 0, fight := 0
    for t in list
        if WinGetMinMax("ahk_id " t.h) = -1
            AAUnmin(t.h), woke := true
    if woke
        Sleep 350
    for t in list {
        see := AAMenuSeen(t.h)
        if see = ""
            dark += 1
        else if see != (want = "menu")
            there += 1
        else if want = "menu" && list.Length > 1 && DB.danger.Has(t.h) && DB.danger[t.h]
            fight += 1
        else
            jobs.Push({h: t.h, id: t.id, fn: AAKeys.Bind(want)})
    }
    AAInto(jobs), ok := 0
    for j in jobs
        if j.HasOwnProp("ok") && j.ok {
            ok += 1
            if AAOn(j.id)
                AFDid(st := AAState(j.id, AAEvery["ff"]), want, A_TickCount, true), AALog(st, "by hand: " want)
        }
    if ok = list.Length
        return
    s := (want = "menu" ? "MENU: " : "PLAY: ") ok " of " list.Length
    s .= there ? "  ·  " there (want = "menu" ? " in the menu already" : " in game already") : ""
    s .= fight ? "  ·  " fight " IN DANGER, left alone" : ""
    DBNote(s (dark ? "  ·  " dark " can't be seen" : ""))
}
AALoading(h) {
    try WinGetClientPos &cx, &cy, &cw, &ch, h
    catch
        return 0
    k := ch / 1080, x := cx + Round(30 * k), y := cy + ch - Round(70 * k), w := Max(20, Round(200 * k)), hh := Max(10, Round(45 * k))
    gr := RLTGrabWindow("ahk_id " h, x, y, w, hh), n := 0
    loop gr.h // 2 {
        yy := A_Index * 2 - 1
        loop gr.w // 2 {
            c := RLTGrabPix(gr, A_Index * 2 - 1, yy), r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
            n += r >= 35 && r <= 130 && r > b + 12 && g > b && r + g + b < 330
        }
    }
    return n
}
AA.any := AAAnyNow()
RLTRun("Anti AFK", AATick, 1000, AAAny)

AAMenuSeen(h) {
    try WinGetClientPos &cx, &cy, &cw, &ch, "ahk_id " h
    catch
        return ""
    if cw < 100 || ch < 100
        return ""
    b := RLTMenuLookBox(cx, cy, cw, ch), gr := RLTGrabWindow("ahk_id " h, b.x, b.y, b.w, b.h), cop := 0, fill := 0, lit := 0
    Near(c, w) => Abs((c >> 16 & 255) - (w >> 16 & 255)) <= 14 && Abs((c >> 8 & 255) - (w >> 8 & 255)) <= 14 && Abs((c & 255) - (w & 255)) <= 14
    loop gr.h // 2 {
        y := A_Index * 2 - 1
        loop gr.w // 2 {
            c := RLTGrabPix(gr, A_Index * 2 - 1, y), lit += (c & 0xFFFFFF) != 0
            cop += Near(c, 0xE6AB71), fill += Near(c, 0xF4D4AC) || Near(c, 0xAB9478)
        }
    }
    AA.nav[h] := false
    if lit >= 40 && AFFrame(gr)
        return AA.nav[h] := true
    return lit < 40 ? "" : cop >= 3 && fill >= 3
}
AAMenuAll(*) {
    ids := Map(), list := []
    for t in DBList()
        ids[t.h] := t.a.id
    for h in WinGetList("ahk_group Roblox")
        list.Push({id: ids.Get(h, ""), h: h})
    if list.Length
        AAPress(list, "menu")
}
