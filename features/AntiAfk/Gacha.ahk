#Include %A_LineFile%\..\MinigameLogic.ahk
GCStart(id) => AASet("Due_" id, 1)

GCWants(id, h) {
    if !AAFarming(id) || AA.st.Has(id) && (AA.st[id].ph != "rest" || A_TickCount < AA.st[id].hold)
        return false
    for a in YAAll()
        if a.id = id
            v := a.v
    if !IsSet(v)
        return false
    day := YAV(v, "Life|Day")
    if AAGet("Due_" id) != 1 && (day = "" || day = AAGet("Day_" id))
        return false
    why := (w := AAGet("Wait_" id)) != "" && w > A_Now ? "the minigame was failed: again after " FormatTime(w, "HH:mm")
        : AA.busy ? "Anti AFK is busy in another window" : !AAQuiet(60000) ? "you touched the mouse or keyboard in the last minute"
        : AAMenuSeen(h) != 1 ? "its window isn't in game (menu, minimized or not seen)" : DB.danger.Has(h) && DB.danger[h] ? "IN DANGER" : ""
    GCWhy(id, why)
    if why != ""
        return false
    me := AAState(id, AAEvery["ff"]), others := [], mine := AAMine(), now := A_TickCount
    for a in YAAll()
        if a.id != id && (AAFarming(a.id) || AAMode(a.id) = "ff") && (w := RMWindow(a.v)) && w != mine
            others.Push(AAState(a.id, AAEvery["ff"]))
    switch AFRoll(me, others, now) {
        case "wait": return false
        case "fresh":
            me.last := now - AAEvery["ff"]
            for o in others
                o.last := Min(o.last, now - AAEvery["ff"])
            AALog(me, "a roll is due: new forcefields first")
            return false
    }
    AALog(me, "roll starts")
    SetTimer () => GCRun(id, v, h, day), -1
    return true
}
global GCOpen := Map()
GCMark(h, k, on) {
    o := GCOpen.Has(h) ? GCOpen[h] : GCOpen[h] := {inv: false, talk: false, tries: 0}
    o.%k% := on, o.tries := 0
}
GCTidy(h) {
    global GCH
    if !GCOpen.Has(h) || !(GCOpen[h].inv || GCOpen[h].talk)
        return true
    o := GCOpen[h], was := GCH, GCH := h, o.tries += 1
    try {
        if o.inv {
            Send "{vkC0 down}"
            Sleep 40
            Send "{vkC0 up}"
            o.inv := false
            Sleep 250
        }
        if o.talk {
            WinGetClientPos &cx, &cy, &cw, &ch, h
            t := GCReadMiddle(cx, cy, cw, ch), bye := false
            if IsObject(t)
                for l in t.lines
                    if !bye && InStr(l.text, "Bye") && WinActive("ahk_id " h) {
                        MouseMove l.x + l.w // 2 - 2, l.y + l.h // 2, 0
                        Sleep 60
                        MouseMove l.x + l.w // 2, l.y + l.h // 2, 0
                        Sleep 150
                        Click "Down"
                        Sleep 60
                        Click "Up"
                        Sleep 250
                        bye := true
                    }
            if bye || o.tries >= 3
                o.talk := false
        }
    } finally
        GCH := was
    return !o.talk
}
GCRun(id, v, h, day) {
    global GCPaid := false, GCT0 := A_TickCount
    n := Integer(AAGet("Tries_" id, 0)) + 1, done := false, yours := false, failed := false
    Roll(win) {
        InstallKeybdHook(), InstallMouseHook()
        try res := GCRoll(id, v, win), done := res = 1, failed := res = 2
        catch as e {
            yours := InStr(e.Message, "you ") = 1
            GCSay(id, "stopped: " e.Message), AALog(AAState(id, AAEvery["ff"]), "roll stopped: " e.Message)
            if WinActive("ahk_id " win)
                try GCTidy(win)
        }
    }
    if AA.busy || RLTTyping
        return
    if !AAIn(h, Roll)
        return AAState(id, AAEvery["ff"]).hold := A_TickCount + 15000
    st := AAState(id, AAEvery["ff"]), st.last := A_TickCount - AAEvery["ff"] + 2000
    AALog(st, "roll over" (done ? "" : ", not done")), done := done || GCPaid
    if !done && (yours || failed)
        return AASet("Due_" id, 1)
    if done || n >= 3
        AASet("Day_" id, day), AASet("Due_" id, ""), AASet("Tries_" id, "")
    else
        AASet("Due_" id, 1), AASet("Tries_" id, n)
}
GCRoll(id, v, h) {
    global GCH := h
    WinGetClientPos &cx, &cy, &cw, &ch, h
    CoordMode "Mouse", "Screen"
    before := GCInventory(cx, cy, cw, ch)
    p := "", tried := 0
    loop 25 {
        for q in GCFindNpc(cx, cy, cw, ch) {
            if (tried += 1) > 4
                break 2
            GCClick(q[1], q[2]), GCMark(h, "talk", true), GCKeepClean(cx, cy, cw, ch)
            if GCAnswered(cx, cy, cw, ch) {
                p := q
                break 2
            }
            GCMark(h, "talk", false)
        }
        GCKey("Left", 140)
        Sleep 260
    }
    if !IsObject(p)
        return GCSay(id, "Xenyari wasn't found")
    paid := false, pick := ""
    loop 10 {
        GCHere()
        Sleep 900
        t := GCReadMiddle(cx, cy, cw, ch)
        r := GCMiniRead(cx, cy, cw, ch)
        if GCFailed(r.text) || IsObject(t) && GCFailed(t.text) {
            AALog(AAState(id, AAEvery["ff"]), "minigame failed" (IsObject(pick) ? " (picked " pick.name ", sure " Round(pick.margin * 100) " %)" : ""))
            gone := false
            try loop 10 {
                GCHere()
                Sleep 900
                if IsObject(t := GCReadMiddle(cx, cy, cw, ch)) && InStr(t.text, "Bye") {
                    GCBye(t, h, cx, cy, cw, ch)
                    break
                }
            } catch as e
                gone := InStr(e.Message, "you ") = 1
            AASet("Wait_" id, DateAdd(A_Now, 5, "Minutes"))
            return (gone ? 0 : GCTidy(h), GCSay(id, "minigame failed: again at " FormatTime(DateAdd(A_Now, 5, "Minutes"), "HH:mm")), 2)
        }
        if !IsObject(pick) && IsObject(mini := GCMinigame(r)) {
            pick := mini
            AALog(AAState(id, AAEvery["ff"]), "minigame: " pick.name " (sure " Round(pick.margin * 100) " %)")
            continue
        }
        if !IsObject(t)
            continue
        if InStr(t.text, "examine the scroll") {
            GCBye(t, h, cx, cy, cw, ch)
            return (GCSay(id, "already rolled today"), 1)
        }
        if InStr(t.text, "250") || InStr(t.text, "pay") {
            silver := YAV(v, "Account|Silver")
            if silver != "" && Integer(silver) < 250 {
                GCBye(t, h, cx, cy, cw, ch)
                if AAGet("Farm_" id) = "endless"
                    AASet("Farm_" id, ""), AAChanged()
                return (GCSay(id, "out of silver (" silver ")"), 1)
            }
            took := false
            loop 3 {
                if !GCClickWord(t, "pay", cx, cy, cw, ch)
                    break
                Sleep 900
                t2 := GCReadMiddle(cx, cy, cw, ch)
                if IsObject(t2) && !InStr(t2.text, "pay") {
                    took := true
                    break
                }
                t := t2
            }
            if took {
                if IsObject(pick)
                    GCLearn(pick)
                paid := true
                global GCPaid := true
                loop 14 {
                    GCHere()
                    Sleep 500
                }
                t := GCReadMiddle(cx, cy, cw, ch)
                if IsObject(t)
                    GCBye(t, h, cx, cy, cw, ch)
                break
            }
        }
    }
    if !paid
        return (GCTidy(h), GCSay(id, "the roll didn't finish"))
    Sleep 600
    GCTidy(h)
    after := GCInventory(cx, cy, cw, ch), got := []
    for n, c in after
        if !before.Has(n) || c > before[n]
            got.Push(n)
    s := got.Length ? GCJoin(got) : "a roll (nothing new on the inventory)"
    AASet("Gains_" id, Trim(AAGet("Gains_" id) "|" FormatTime(, "d MMM") ": " s, "|"))
    PGRolled(id, v, got)
    if PGRare(got).Length
        CPSay("gacha")
    GCDoneYet(id, h)
    return 1
}
GCSay(id, s) => AASet("Note_" id, FormatTime(, "HH:mm") " " s)
GCWhy(id, why) {
    static said := Map()
    if said.Get(id, "") != why && (said[id] := why) != ""
        AALog(AAState(id, AAEvery["ff"]), "a roll is due, waiting: " why)
}
GCJoin(a) {
    s := ""
    for x in a
        s .= (s = "" ? "" : ", ") x
    return s
}
GCDoneYet(id, h) {
    f := AAGet("Farm_" id)
    if f = "endless"
        return
    g := StrLower(AAGet("Gains_" id))
    for want in StrSplit(f, ",")
        if !InStr(g, want)
            return
    AASet("Farm_" id, ""), AASet("Mode_" id, ""), AASet("Until_" id, ""), AAChanged()
    SetTimer GCToMenu.Bind(h), -3000
    GCSay(id, "got everything it rolled for: in the menu")
}
GCToMenu(h, left := 40) {
    if !left || !WinExist("ahk_id " h) || AAMine() = h || AAMenuSeen(h) = 0
        return
    if AAMenuSeen(h) = 1 && !(DB.danger.Has(h) && DB.danger[h]) && !RLTTyping && !RLTSuspended && !AA.busy && AACalm()
        AAInto([{h: h, fn: AAKeys.Bind("menu")}])
    SetTimer GCToMenu.Bind(h, left - 1), -4000
}
global GCH := 0
GCGrab(x, y, w, h) => RLTGrabWindow("ahk_id " GCH, x, y, w, h)
global GCPaid := false, GCT0 := 0
GCHere() {
    if !WinActive("ahk_id " GCH)
        throw Error("you went to another window")
    if RLTSuspended
        throw Error("PAUSE ALL")
    if A_TickCount - GCT0 > 1500 && A_TimeIdlePhysical < A_TickCount - GCT0 - 1000
        throw Error("you came back")
    if A_TickCount - GCT0 > 80000
        throw Error("it took too long")
}
GCBye(t, h, cx, cy, cw, ch) {
    if GCClickWord(t, "Bye", cx, cy, cw, ch)
        GCMark(h, "talk", false)
}
GCClick(x, y) {
    GCHere(), MouseMove(x - 2, y, 0)
    Sleep 60
    MouseMove x, y, 0
    Sleep 150
    GCHere(), Click("Down")
    Sleep 60
    Click "Up"
}
GCKey(key, ms := 40) {
    GCHere(), Send("{" key " down}")
    Sleep ms
    Send "{" key " up}"
    Sleep 60
}

GCReadMiddle(cx, cy, cw, ch) {
    x := cx + cw // 5, y := cy + ch // 8, w := cw * 3 // 5, hh := ch * 7 // 8 - ch // 10
    t := OCRRead(GCGrab(x, y, w, hh), 2)
    if !IsObject(t)
        return ""
    for l in t.lines
        l.x += x, l.y += y
    for wd in t.words
        wd.x += x, wd.y += y
    return t
}
GCClickWord(t, word, cx, cy, cw, ch) {
    for l in t.lines
        if InStr(l.text, word)
            return (GCClick(l.x + l.w // 2, l.y + l.h // 2), true)
    return false
}
GCFindNpc(cx, cy, cw, ch) {
    gr := GCGrab(cx, cy, cw, ch), step := Max(3, ch // 270), cell := Max(12, ch // 30), lil := Map(), blu := Map()
    y := ch // 8
    while (y += step) < ch * 7 // 8 {
        x := cw // 10
        while (x += step) < cw * 9 // 10 {
            c := RLTGrabPix(gr, x, y), r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255, k := x // cell "," y // cell
            if r > g + 15 && b > r + 20 && r >= 150 && b >= 200 && g >= 120 && g <= 210
                lil[k] := lil.Get(k, 0) + 1
            else if Abs(r - g) <= 12 && b >= 2 * Max(r, g) && b >= 60 && b <= 150
                blu[k] := blu.Get(k, 0) + 1
        }
    }
    all := []
    for k, n in lil {
        p := StrSplit(k, ","), s := 0
        loop 5 {
            dy := A_Index
            loop 3
                s += blu.Get((p[1] + A_Index - 2) "," (p[2] + dy), 0)
        }
        if n >= 2 && s >= 6
            all.Push([cx + p[1] * cell + cell // 2, cy + (p[2] + 2) * cell + cell // 2, n + s])
    }
    out := []
    while all.Length && out.Length < 3 {
        bi := 1
        for i, a in all
            if a[3] > all[bi][3]
                bi := i
        b := all.RemoveAt(bi), near := false
        for o in out
            near := near || Abs(o[1] - b[1]) < cell * 3 && Abs(o[2] - b[2]) < cell * 4
        if !near
            out.Push(b)
    }
    return out
}
GCAnswered(cx, cy, cw, ch) {
    loop 4 {
        Sleep 700
        GCHere()
        if !IsObject(t := GCReadMiddle(cx, cy, cw, ch))
            continue
        if InStr(t.text, "examine") || InStr(t.text, "250") || InStr(t.text, "pay") || InStr(t.text, "scroll")
            return true
        n := 0
        for c in GMNames
            n += InStr(t.text, c) ? 1 : 0
        if n >= 2 || GCMiniRead(cx, cy, cw, ch).found.Count >= 2
            return true
    }
    return false
}
global GCClean := ""
GCKeepClean(cx, cy, cw, ch) {
    global GCClean
    x := cx + cw // 5, y := cy + ch // 8
    GCClean := {g: GCGrab(x, y, cw * 3 // 5, ch * 7 // 8 - ch // 10), x: x, y: y}
}
GCMiniRead(cx, cy, cw, ch) {
    x := cx + cw * 3 // 10, y := cy + ch * 3 // 10, wg := GMWhite(GCGrab(x, y, cw * 4 // 10, ch * 4 // 10)), t := OCRRead(wg, 3), found := Map()
    if IsObject(t) {
        for wd in t.words
            wd.x += x, wd.y += y
        found := GMRows(t)
    }
    return {wg: wg, x: x, y: y, found: found, text: IsObject(t) ? t.text : ""}
}
GCMinigame(r) {
    if r.found.Count < 3 || !IsObject(col := GMColumn(r.found, r.wg, r.x, r.y)) || !IsObject(c := GCClean)
        return ""
    f := GMShape(GMMask(c.g, GCGrab(c.x, c.y, c.g.w, c.g.h), c.x, c.y, col), col)
    if !IsObject(g := GMGuess(f, GCKnown())) || !col.slot.Has(g.name)
        return ""
    s := col.slot[g.name]
    GCClick(s.x + s.w // 2, s.y + s.h // 2)
    return {name: g.name, f: f, margin: g.margin}
}
GCFailed(text) => InStr(text, "failed a") || InStr(text, "You failed")
GCKnown() {
    static known := ""
    if !IsObject(known) {
        known := []
        try loop parse FileRead(A_LineFile "\..\minigame-shapes.txt", "UTF-8"), "`n", "`r"
            if IsObject(e := GMParse(A_LoopField))
                known.Push(e)
        loop 40
            if IsObject(e := GMParse(IniRead(RLTINI, "Gacha", "Shape_" A_Index, "")))
                known.Push(e)
    }
    return known
}
GCLearn(pick) {
    if !IsObject(pick.f)
        return
    n := Mod(Integer(IniRead(RLTINI, "Gacha", "ShapeN", 0)), 40) + 1
    IniWrite GMLine(pick.name, pick.f), RLTINI, "Gacha", "Shape_" n
    IniWrite n, RLTINI, "Gacha", "ShapeN"
    GCKnown().Push({n: pick.name, f: pick.f})
}
GCInventory(cx, cy, cw, ch) {
    out := Map()
    GCKey("vkC0"), GCMark(GCH, "inv", true)
    Sleep 500
    MouseMove cx + cw // 2, cy + ch * 6 // 10, 0
    last := "", n := IRSize(cw, ch), zoomed := 0
    loop 15 {
        cards := IRSee(GCGrab, cx, cy, cw, ch), sig := "", named := 0
        for c in cards
            if c.name != ""
                sig .= c.name "|", out[c.name] := Max(out.Get(c.name, 0), 1), named++
        if sig = last {
            zoomed += 3
            break
        }
        if named < n.cols * (n.rows - 1)
            break
        last := sig
        GCHere(), Send("{WheelDown 3}")
        Sleep 250
    }
    GCKey("vkC0"), GCMark(GCH, "inv", false)
    Sleep 200
    if zoomed
        GCHere(), Send("{WheelUp " zoomed "}"), Sleep(250)
    return out
}
