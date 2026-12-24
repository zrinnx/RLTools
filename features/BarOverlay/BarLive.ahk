#Include %A_LineFile%\..\BarLiveLogic.ahk
#Include %A_LineFile%\..\HotbarLogic.ahk

global BLOff := 0
global BLRunFile := RegExReplace(A_LineFile, "\\[^\\]+$") "\BarLiveRun.ahk"
global BLRuns := [{hwnd: 0, sent: "", at: 0}, {hwnd: 0, sent: "", at: 0}, {hwnd: 0, sent: "", at: 0}], BLWins := Map()
if !(A_Args.Length && A_Args[1] = "--preview") {
    OnMessage(0x8021, RLTP(BLHello)), OnMessage(0x8022, RLTP(BLWindow)), OnMessage(0x8024, RLTP(BLMoved)), OnMessage(0x8025, RLTP(ISInvSaid))
    RLTRun("BarOverlay live", BLSync, 50, () => BOEnabled, true)
}

global BLSpeed := IniRead(RLTINI, "RLTools", "HotbarSpeed", 0)
BLSpeed := BLSpeed = 1 || BLSpeed = 2 ? Integer(BLSpeed) : 0
BLGetSpeed() => BLSpeed
global BLRec := IniRead(RLTINI, "RLTools", "ShowInRecordings", 0) = 1
BLGetRec() => BLRec
global BLHold := IniRead(RLTINI, "RLTools", "HotbarHold", 0) = 1
BLGetHold() => BLHold
BLSetHold(on) {
    global BLHold := on
    IniWrite on ? 1 : 0, RLTINI, "RLTools", "HotbarHold"
}
global BLInvHide := IniRead(RLTINI, "RLTools", "InventoryHide", 0) = 1
BLGetInvHide() => BLInvHide
BLSetInvHide(on) {
    global BLInvHide := on
    IniWrite on ? 1 : 0, RLTINI, "RLTools", "InventoryHide"
    RLTOverlaySetDimTo(BOWins, on ? 0 : 0.2)
    BLSync()
}
BLSetRec(on) {
    global BLRec := on
    IniWrite on ? 1 : 0, RLTINI, "RLTools", "ShowInRecordings"
}
BLSetSpeed(n) {
    global BLSpeed := Mod(n, 3)
    IniWrite BLSpeed, RLTINI, "RLTools", "HotbarSpeed"
}

BLIsLive(l) => l.kind = "bar" || l.kind = "count" || l.kind = "button" || l.kind = "hotbar" || l.kind = "inventory"
BLAny(kind := "") {
    for l in BOLayers
        if (kind = "" ? BLIsLive(l) : l.kind = kind) && !(l.HasProp("hidden") && l.hidden)
            return true
    return false
}
BLNew(kind, key) {
    s := BLSpots()[key], temp := key = "temp"
    return {kind: kind, file: key, div: 0, dx: s.dx, yb: s.yb, w: s.w, h: s.h, name: s.name (key = "pct" ? "" : " Colour"), alpha: 100, hidden: false
        , tint: temp || key = "pct" ? 0 : kind != "count" ? 0xFF6F8FE0 : 0xFFBA0000, keep: false, grad: temp ? "linear,0,100,0,0,1,0~0,FF7A3BFF~100,FFFFB020" : "", ticks: []}
}
BLNewRange() => {kind: "range", file: "", div: BLRangeDiv(0, 20), dx: -200, yb: 130, w: 400, h: 24, name: "Range", alpha: 100, hidden: false
    , tint: 0xFFFFDDA2, keep: false, grad: "", ticks: []}

BLExclude(w, on) {
    if w.HasOwnProp("out") && w.out = on
        return
    w.out := on, w.outOk := RLTExclude(w, on ? 0x11 : 0)
}

BLPartOf(l) => l.kind = "hotbar" ? 1 : l.kind = "inventory" ? 2 : 0
BLHotGrad() {
    for l in BOLayers
        if l.kind = "hotbar" && BLShows(l)
            return l.grad
    return ""
}
BLShows(l) => BLIsLive(l) && !(l.HasProp("hidden") && l.hidden) && BLSpots().Has(l.file)
BLFrame() {
    for l in BOLayers
        if l.kind = "image" && l.file = BODefFrame && !(l.HasProp("hidden") && l.hidden)
            return BOHow(l) != "" ? l : ""
    return ""
}
BLPctCover() => {row: BLGet("hunger").row * 100 + BLGet("tox").row, cover: BLGet("hunger").cover "/" BLGet("tox").cover}
BLTickInk(t, how) {
    t.div := IsNumber(how) ? how : 0, t.cover := IsNumber(how) ? "" : how
    return t
}
BLForget(part) {
    BLRuns[part + 1].hwnd := 0, BLRuns[part + 1].sent := ""
    for n in BLWins.Clone()
        if n // 1000 = part
            BLWins.Delete(n)
}
BLHello(wParam, lParam, *) {
    r := BLRuns[lParam + 1], old := r.hwnd
    BLForget(lParam), r.hwnd := wParam
    if old && old != wParam
        DllCall("PostMessage", "ptr", old, "uint", 0x8023, "ptr", 0, "ptr", 0)
    BLSync()
    return 0
}
BLWindow(wParam, lParam, *) {
    BLWins[wParam] := lParam
    SetTimer RLTP(BOStack), -10
    return 0
}
BLMoved(wParam, *) {
    global BLOff
    if wParam - 1 != BLOff {
        BLOff := wParam - 1
        if !BOEditing
            SetTimer RLTP(BODraw), -1
    }
    return 0
}

BLSync() {
    for part in [0, 1, 2]
        BLSyncPart(part, BLRuns[part + 1])
}
BLSyncPart(part, run_) {
    if run_.hwnd && !DllCall("IsWindow", "ptr", run_.hwnd)
        BLForget(part)
    live := []
    for l in BOLayers
        if BLShows(l) && BLPartOf(l) = part
            st := l.file = "pct" ? BLPctCover() : BLGet(l.file), live.Push({kind: l.kind, file: l.file, tint: l.tint, div: l.div, alpha: BOLayerAlpha(l)
                , grad: part = 2 ? HBSynced(l.grad, BLHotGrad()) : l.grad, row: st.row, cover: st.cover})
    if !part && IsObject(l := BLFrame()) {
        how := BOHow(l), has := false
        for t in live
            if t.file = "temp" {
                has := true
                if !t.div
                    BLTickInk(t, how)
            }
        if !has
            live.Push(BLTickInk({kind: "bar", file: "temp", tint: 0, div: 0, alpha: BOLayerAlpha(l), grad: "", row: 0, cover: ""}, how))
    }
    want := BOEnabled && live.Length
    if !run_.hwnd {
        if want && (!run_.at || A_TickCount - run_.at > 5000) {
            run_.at := A_TickCount
            try Run '"' RLTAhk("Live Bars") '" "' BLRunFile '" ' A_ScriptHwnd ' "' BODefFrame '" ' part
        }
        return
    }
    if !want {
        DllCall("PostMessage", "ptr", run_.hwnd, "uint", 0x8023, "ptr", 0, "ptr", 0)
        BLForget(part), run_.at := 0
        return
    }
    cx := cy := cw := ch := 0, on := RLTOverlayNow && WinExist("ahk_group Roblox")
    if on
        BOClient(&cx, &cy, &cw, &ch)
    if (t := BLStateText({on: on ? 1 : 0, cx: cx, cy: cy, cw: cw, ch: ch, dim: RLTOverlayDim ? 1 : 0, speed: BLSpeed, rec: BLRec ? 1 : 0, typing: RLTTyping ? 1 : 0, hold: BLHold ? 1 : 0, hide: BLInvHide ? 1 : 0, live: live})) = run_.sent
        return
    b := Buffer(StrPut(t, "UTF-16")), StrPut(t, b, "UTF-16")
    cds := Buffer(3 * A_PtrSize, 0), NumPut("ptr", 0x524C, "ptr", b.Size, "ptr", b.Ptr, cds), r := 0
    if DllCall("SendMessageTimeoutW", "ptr", run_.hwnd, "uint", 0x4A, "ptr", A_ScriptHwnd, "ptr", cds, "uint", 2, "uint", 200, "ptr*", &r, "ptr")
        run_.sent := t
}
BLWinOf(i) {
    part := BLPartOf(BOLayers[i]), n := 1000 * part
    loop i
        n += BLShows(l := BOLayers[A_Index]) && BLPartOf(l) = part
    return BLWins.Has(n) && DllCall("IsWindowVisible", "ptr", BLWins[n]) && !DllCall("IsHungAppWindow", "ptr", BLWins[n]) ? BLWins[n] : 0
}

BLLookShift(cx, cy, cw, ch) {
    global BLOff
    if BLAny("bar") || BLAny("count")
        return false
    for l in BOLayers
        if BOSnaps(l) && !(l.HasProp("hidden") && l.hidden) {
            d := BLShift(RLTGrab(cx + cw // 2 + 117, cy + ch - 104, 14, 20), 1, 2)
            if d = "" || d = BLOff
                return false
            BLOff := d
            return true
        }
    return false
}

BLCoverStart() {
    c := Map()
    for l in BOLayers
        if l.kind = "bar" && l.file != "temp" && BLSpots().Has(l.file)
            for key in (l.file = "pct" ? ["hunger", "tox"] : [l.file]) {
                if c.Has(key)
                    continue
                s := BLSpots()[key], rows := []
                for f in (s.h > 10 ? [0.5, 0.3, 0.7] : [0.5, 0.34, 0.67])
                    rows.Push({y: Floor(s.h * f), at: Map()})
                c[key] := rows
            }
    return c
}
BLCoverAdd(c, bmp, r, cx, cy, cw, ch) {
    for key, rows in c {
        s := BLSpots()[key], bx := cx + cw // 2 + s.dx, by := cy + ch - s.yb + BLOff
        x0 := Max(bx, r.x), x1 := Min(bx + s.w, r.x + r.w)
        for row in rows {
            yy := by + row.y - r.y
            if yy < 0 || yy >= r.h
                continue
            loop Max(0, x1 - x0) {
                x := x0 + A_Index - 1, argb := 0
                DllCall("gdiplus\GdipBitmapGetPixel", "ptr", bmp, "int", x - r.x, "int", yy, "uint*", &argb)
                if argb >> 24 > 8
                    row.at[x - bx] := true
            }
        }
    }
}
BLCoverEnd(c) {
    for key, rows in c {
        best := rows[1]
        for row in rows
            if row.at.Count < best.at.Count
                best := row
        s := ""
        if best.at.Count
            loop BLSpots()[key].w
                s .= best.at.Has(A_Index - 1) ? "c" : "."
        st := BLGet(key), st.cover := s, st.row := best.y
    }
}

BLPaintRange(g, l, w, h) {
    r := BLRange(l.div), x0 := Round(w * r.a / 100), x1 := Max(x0 + 2, Round(w * r.b / 100))
    o := l.grad != "" ? GRParse(l.grad) : "", geo := IsObject(o) ? GRGeo(o, w, h) : ""
    At(x) => IsObject(o) ? GRAt(o, GRSpot(geo, x, h // 2)) : l.tint ? l.tint : 0xFFFFDDA2
    loop x1 - x0 {
        x := x0 + A_Index - 1
        RLChamfer(g, x, 0, 1, h, 0, BOFade(At(x), x = x0 || x = x1 - 1 ? 100 : 40))
    }
}
BLSetRange(l, text) {
    if (d := BLRangeText(text)) = "" {
        ToolTip "Type it like 30-50 (two numbers from 0 to 100)."
        return SetTimer(() => ToolTip(), -3000)
    }
    l.div := d, BOSave(), BODraw(), BORenderPanel()
}
