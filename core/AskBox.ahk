
global RLTAskGui := "", RLTAskEdit := "", RLTAskDone := "", RLTAskOpen := false

RLTAsk(title, value, onDone, x := "", y := "", w := 200, rows := 1) {
    global RLTAskGui, RLTAskEdit, RLTAskDone, RLTAskOpen
    if RLTAskOpen
        RLTAskEnd(true)
    RLTAskDone := onDone, RLTAskOpen := true
    if IsObject(RLTAskGui)
        RLTAskGui.Destroy()
    if x = ""
        MouseGetPos &x, &y
    else
        PSReal(&x, &y)
    k := PSAt(x, y), w := Round(w * k), z(n) => "s" Round(n * k) " "
    RLTAskGui := Gui("+AlwaysOnTop -Caption +ToolWindow +Border -DPIScale", "RLTools")
    RLTAskGui.BackColor := "2A1F14"
    RLTAskGui.MarginX := Round(10 * k), RLTAskGui.MarginY := Round(8 * k)
    RLTAskGui.SetFont(z(10) "bold cDDB98A", RLFont.name != "" ? RLFont.name : "Segoe UI")
    RLTAskGui.AddText("w" w, title)
    RLTAskGui.SetFont(z(11) "norm c2A1F14")
    RLTAskEdit := RLTAskGui.AddEdit("w" w " r" rows (rows > 1 ? " WantReturn" : "") " -E0x200 Background" Format("{:06X}", RL.fill & 0xFFFFFF), value)
    RLTAskGui.SetFont(z(9) "norm cC9B79C")
    RLTAskGui.AddText("w" w, rows > 1 ? "Click anywhere else to keep it · Esc cancels" : "Enter keeps it · Esc cancels")
    ok := RLTAskGui.AddButton("Default x0 y0 w0 h0")
    ok.OnEvent("Click", (*) => RLTAskEnd(true))
    RLTAskGui.OnEvent("Escape", (*) => RLTAskEnd(false))
    RLTAskGui.OnEvent("Close", (*) => RLTAskEnd(false))
    RLTAskGui.Show("Hide x" x " y" y " AutoSize"), RLTAskGui.GetPos(, , &aw, &ah)
    try MonitorGetWorkArea(MonitorUnder(x, y), &ml, &mt, &mr, &mb), x := Max(ml, Min(x, mr - aw)), y := Max(mt, Min(y, mb - ah))
    RLTAskGui.Show("x" x " y" y)
    RLTFront(RLTAskGui, true)
    RLTAskEdit.Focus()
    SendMessage 0xB1, rows > 1 ? 0x7FFFFFF : 0, rows > 1 ? 0x7FFFFFF : -1, RLTAskEdit
    SetTimer RLTP(RLTAskWatch), 100
}

RLTAskWatch() {
    if !RLTAskOpen
        return SetTimer(RLTP(RLTAskWatch), 0)
    try if !WinActive("ahk_id " RLTAskGui.Hwnd)
        RLTAskEnd(true)
}

RLTAskEnd(keep) {
    global RLTAskOpen
    if !RLTAskOpen
        return
    RLTAskOpen := false
    SetTimer RLTP(RLTAskWatch), 0
    text := RLTAskEdit.Value
    RLTAskGui.Hide()
    if keep && IsObject(RLTAskDone)
        RLTAskDone.Call(text)
}

RLTFront(gui, activate := false) {
    DllCall("SetWindowPos", "ptr", gui.Hwnd, "ptr", -1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
    DllCall("BringWindowToTop", "ptr", gui.Hwnd)
    if activate
        try WinActivate "ahk_id " gui.Hwnd
}

global RLTOpacityArt := ["..KKKK..", ".KWWKKK.", "KWWWKKKK", "KWWWKKKK", "KWWWKKKK", "KWWWKKKK", ".KWWKKK.", "..KKKK.."]
RLTOpacityIcon(g, x, y) => RLPixelArt(g, RLTOpacityArt, x, y, 1, Map("K", RL.ink, "W", 0xFFFFF8EE))

global RLTDrop := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale", "RLTools list")
RLTDrop.BackColor := "2A1F14", RLTDrop.MarginX := 0, RLTDrop.MarginY := 0
global RLTDropPic := RLTDrop.AddPicture("x0 y0 w1600 h1600 +0xE"), RLTDropItems := [], RLTDropPick := "", RLTDropCur := "", RLTDropTop := 0
global RLTDropAct := 0, RLTDropW := 200, RLTDropArmed := false, RLTDropDrag := false, RLTDropAll := [], RLTDropQ := "", RLTDropOff := 0, RLTDropHook := "", RLTDropBlink := false, RLTDropDeep := Map()
global RLTDropShutAt := 0, RLTDropShutKey := "", RLTDropAt := 0
RLTDropKey(items) {
    k := ""
    for it in items
        k .= it "`n"
    return k
}

RLTDropdown(items, x, y, w, onPick, cur := "", deep := "") {
    global RLTDropItems := items, RLTDropPick := onPick, RLTDropCur := cur, RLTDropTop := 0, RLTDropDeep := Map()
    global RLTDropW := w, RLTDropArmed := false, RLTDropAll := items, RLTDropQ := "", RLTDropOff := 32
    if IsObject(deep)
        for d in deep
            RLTDropDeep[d[1]] := d[2]
    if A_TickCount - RLTDropShutAt < 400 && RLTDropShutKey = RLTDropKey(items)
        return
    static told := false
    if !told {
        told := true
        OnMessage(0x201, RLTP(PSMsg(RLTDropClick)), -1)
        OnMessage(0x204, RLTP(PSMsg(RLTDropClick)), -1)
        OnMessage(0x20A, RLTP(PSMsg(RLTDropWheel)))
    }
    h := Min(12, items.Length) * 26 + 8 + RLTDropOff
    PSReal(&x, &y), k := PSAt(x, y)
    try {
        MonitorGetWorkArea(RLTMonitorAt(x, y), &ml, &mt, &mr, &mb)
        hh := Round(h * k), up := Round(28 * k)
        if y + hh > mb
            y := y - hh - up >= mt ? y - hh - up : Max(mt, mb - hh)
        x := Max(ml, Min(x, mr - Round(w * k)))
    }
    PSSet(RLTDrop.Hwnd, k), RLTDropRender()
    RLTDrop.Show("x" x " y" y " w" w " h" h)
    global RLTDropAct := WinExist("A"), RLTDropAt := A_TickCount
    if RLTDropOff && !RLTNoKeys()
        RLTDropListen()
    RLTFront(RLTDrop)
    SetTimer RLTP(RLTDropWatch), 100
}

RLTDropRender() {
    h := Min(12, RLTDropAll.Length) * 26 + 8 + RLTDropOff
    bmp := RLTCanvas(RLTDropW, h, &g, , RLTDropPic)
    RLFrame(g, 0, 0, RLTDropW, h, false)
    if RLTDropOff {
        RLBox(g, 4, 4, RLTDropW - 8, 26, "input")
        global RLTDropBlink := IsObject(RLTDropHook) && Mod(A_TickCount // 530, 2) = 0, on := RLTDropBlink
        if RLTDropQ = ""
            RLTextFit(g, (on ? "|" : " ") "type to search...", 8, 4, RLTDropW - 20, 26, 12, 0xFF8A7656, 0, 9)
        else
            RLTextFit(g, RLTDropQ (on ? "|" : " "), 10, 4, RLTDropW - 20, 26, 12, RL.ink, 0, 9)
        if !RLTDropItems.Length
            RLText(g, "nothing matches", 12, 4 + RLTDropOff, RLTDropW - 24, 24, 12, 0xFF9C8B74, 0)
    }
    bar := RLTDropBar(), iw := RLTDropW - 8 - (IsObject(bar) ? 16 : 0)
    global RLTDropTop := Max(0, Min(RLTDropTop, RLTDropItems.Length - 12))
    items := RLTDropItems, top := RLTDropTop
    loop Min(12, items.Length - top) {
        nm := items[top + A_Index], y := 4 + RLTDropOff + (A_Index - 1) * 26
        RLBox(g, 4, y, iw, 24, nm = RLTDropCur ? "selected" : "normal")
        RLText(g, nm, 12, y, iw - 16, 24, 12, RL.ink, 0)
    }
    if IsObject(bar) {
        RLChamfer(g, bar.x, bar.y, 12, bar.h, 1, 0xFF1A130C)
        RLChamfer(g, bar.x, bar.ty, 12, bar.th, 1, RL.copper), RLChamfer(g, bar.x + 1, bar.ty + 1, 10, bar.th - 2, 1, RL.fill)
    }
    RLTShow(bmp, g, RLTDropPic)
}

RLTDropBar() {
    n := RLTDropItems.Length
    if n <= 12
        return ""
    h := 12 * 26 - 2, th := Max(24, Round(h * 12 / n))
    return {x: RLTDropW - 17, y: 4 + RLTDropOff, h: h, th: th, ty: 4 + Round((h - th) * RLTDropTop / (n - 12))}
}
RLTDropSlide() {
    global RLTDropTop, RLTDropArmed, RLTDropDrag := true
    try {
        WinGetPos , &py, , , RLTDrop
        while GetKeyState("LButton", "P") && DllCall("IsWindowVisible", "ptr", RLTDrop.Hwnd) && IsObject(b := RLTDropBar()) {
            PSMouse , &my
            to := Round(Max(0, Min(1, (my - py - b.y - b.th / 2) / Max(1, b.h - b.th))) * (RLTDropItems.Length - 12))
            if to != RLTDropTop
                RLTDropTop := to, RLTDropRender()
            Sleep 15
        }
    } finally
        RLTDropDrag := false, RLTDropArmed := false
}

RLTBarDrag(win, bar, Put) {
    static busy := false
    if busy || bar.most <= 0
        return
    busy := true, last := ""
    try {
        PSMouse , &my
        WinGetPos , &py, , , win
        grab := my - py >= bar.ty && my - py < bar.ty + bar.th ? my - py - bar.ty : bar.th / 2
        loop {
            PSMouse , &my
            to := Round(Max(0, Min(1, (my - py - grab - bar.y) / Max(1, bar.h - bar.th))) * bar.most)
            if to != last
                Put(last := to)
            if !GetKeyState("LButton", "P") || !DllCall("IsWindowVisible", "ptr", win.Hwnd)
                break
            Sleep 15
        }
    } finally
        busy := false
}

RLTDropShut() {
    global RLTDropShutAt := A_TickCount, RLTDropShutKey := RLTDropKey(RLTDropAll.Length ? RLTDropAll : RLTDropItems)
    RLTDrop.Hide(), RLTDropDeaf()
}

RLTDropClick(wParam, lParam, msg, hwnd) {
    if !IsObject(RLTDrop) || !DllCall("IsWindowVisible", "ptr", RLTDrop.Hwnd)
        return
    if hwnd != RLTDrop.Hwnd && hwnd != RLTDropPic.Hwnd {
        RLTDropShut()
        return
    }
    if msg = 0x204
        return 0
    PSMouse &mx, &my
    WinGetPos &px, &py, , , RLTDrop
    if IsObject(b := RLTDropBar()) && mx - px >= b.x - 3 {
        SetTimer RLTP(RLTDropSlide), -1
        return 0
    }
    if my - py < 4 + RLTDropOff
        return 0
    i := RLTDropTop + (my - py - 4 - RLTDropOff) // 26 + 1
    RLTDropShut()
    if i >= 1 && i <= RLTDropItems.Length
        RLTDropGo(RLTDropItems[i])
    return 0
}
RLTDropGo(t) {
    for s in RLTDropAll
        if s == t
            return SetTimer(RLTDropPick.Bind(t), -1)
    SetTimer((RLTDropDeep.Has(t) ? RLTDropDeep[t] : RLTDropPick).Bind(t), -1)
}

RLTDropWheel(wParam, lParam, msg, hwnd) {
    global RLTDropTop
    if !IsObject(RLTDrop) || hwnd != RLTDrop.Hwnd && hwnd != RLTDropPic.Hwnd || RLTDropItems.Length <= 12
        return
    RLTDropTop := Max(0, Min(RLTDropItems.Length - 12, RLTDropTop + ((wParam << 32 >> 48) > 0 ? -1 : 1)))
    RLTDropRender()
    return 0
}

RLTDropListen() {
    global RLTDropHook
    RLTDropDeaf()
    ih := InputHook("L0 I1")
    ih.KeyOpt("{Backspace}{Escape}{Enter}{NumpadEnter}", "NS")
    ih.OnChar := (ih, c) => RLTDropType(RLTDropQ c)
    ih.OnKeyDown := RLTDropKeyDown
    ih.Start(), RLTDropHook := ih
}
RLTDropKeyDown(ih, vk, sc) {
    k := GetKeyName(Format("vk{:x}", vk))
    if k = "Backspace"
        return RLTDropType(SubStr(RLTDropQ, 1, -1))
    if k = "Escape"
        return RLTDropShut()
    if RLTDropItems.Length
        t := RLTDropItems[1], RLTDropShut(), RLTDropGo(t)
}
RLTDropType(q) {
    all := RLTDropAll
    if RLTDropDeep.Count && Trim(q) != "" {
        all := all.Clone(), have := Map(), have.CaseSense := false
        for s in RLTDropAll
            have[s] := 1
        for s in RLTDropDeep
            have.Has(s) ? 0 : (all.Push(s), have[s] := 1)
    }
    global RLTDropQ := q, RLTDropTop := 0, RLTDropItems := RLTMatch(all, q)
    RLTDropRender()
}
RLTMatch(items, q) {
    if Trim(q) = ""
        return items
    first := [], rest := [], re := "i)(^|[^a-z0-9])\Q" StrReplace(q, "\E", "") "\E"
    for s in items
        if InStr(s, q)
            (s ~= re ? first : rest).Push(s)
    first.Push(rest*)
    return first
}
RLTNoKeys() {
    for a in A_Args
        if a = "--preview"
            return true
    return false
}
RLTDropDeaf() {
    global RLTDropHook
    if IsObject(RLTDropHook)
        try RLTDropHook.Stop()
    RLTDropHook := ""
}
RLTMonitorAt(x, y) {
    loop MonitorGetCount() {
        MonitorGet A_Index, &l, &t, &r, &b
        if x >= l && x < r && y >= t && y < b
            return A_Index
    }
    return MonitorGetPrimary()
}
RLTDropWatch() {
    if !IsObject(RLTDrop) || !DllCall("IsWindowVisible", "ptr", RLTDrop.Hwnd)
        return (RLTDropDeaf(), SetTimer(RLTP(RLTDropWatch), 0))
    global RLTDropArmed
    if RLTDropDrag
        return
    if IsObject(RLTDropHook) && (Mod(A_TickCount // 530, 2) = 0) != RLTDropBlink
        RLTDropRender()
    if IsObject(RLTDropHook) && (act := WinExist("A")) && act != RLTDropAct {
        pid := 0
        try pid := WinGetPID("ahk_id " act)
        if pid = DllCall("GetCurrentProcessId")
            global RLTDropAct := act
        else if A_TickCount - RLTDropAt > 400
            return RLTDropShut()
    }
    if !GetKeyState("LButton")
        return RLTDropArmed := true
    if RLTDropArmed {
        MouseGetPos , , &win
        if win != RLTDrop.Hwnd
            RLTDropShut()
    }
}
