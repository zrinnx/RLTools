#Include %A_LineFile%\..\AutoClickerLogic.ahk

global ACEnabled := IniRead(RLTINI, "Features", "AutoClicker", 0) = 1
global ACActive := false
global ACSets := Map()
ACGet(k, def) {
    if !ACSets.Has(k)
        ACSets[k] := IniRead(RLTINI, "AutoClicker", k, def)
    return ACSets[k]
}
ACPut(k, v) {
    IniWrite v, RLTINI, "AutoClicker", k
    ACSets[k] := v
}
ACColor() => IsNumber(c := ACGet("Color", "")) && c ? Integer(c) : RL.fill
ACMin() => ACCps(ACGet("Min", 9))
ACMax() => Max(ACMin(), ACCps(ACGet("Max", 13)))
ACMode() => ACGet("Mode", "hold")
ACButton() => ACGet("Button", "left")
ACWaitMs() => ACWait(ACGet("Wait", 100))
ACNames(k) {
    out := []
    for s in StrSplit(ACGet(k, ""), ";")
        if Trim(s) != ""
            out.Push(Trim(s))
    return out
}
ACKnownNames() {
    out := []
    for i, nm in ACSlotNames()
        if !ACHasName(out, nm)
            out.Push(nm)
    for nm in StrSplit(ACItems("Known"), "|")
        if (nm := ACCleanName(nm)) != "" && !ACHasName(out, nm)
            out.Push(nm)
    return out
}
ACSlotNames() {
    m := Map()
    for p in StrSplit(ACItems("Slots"), "|")
        if RegExMatch(p, "^(\d+)=(.+)$", &r) && (nm := ACCleanName(r[2])) != ""
            m[Integer(r[1])] := nm
    return m
}
ACItems(k) => IsObject(a := YACur()) ? YAV(a.v, "Items|" k) : ACGet(k = "Slots" ? "SlotNames" : "KnownNames", "")
ACItemsPut(k, v) {
    if IsObject(a := YACur())
        YAChange(a.id, (m) => YASet(m, "Items|" k, v))
    else
        ACPut(k = "Slots" ? "SlotNames" : "KnownNames", v)
}
ACSlotsOf(k) => ACSlotsFor(ACNames(k), ACSlotNames())
ACListAsk(k, sx, sy) {
    items := [], have := ACNames(k)
    for nm in have
        items.Push("✕ " nm)
    for nm in ACKnownNames()
        if !ACHasName(have, nm)
            items.Push(nm)
    items.Push("TYPE A NAME…")
    Pick(t) {
        list := ACNames(k)
        if SubStr(t, 1, 2) = "✕ " {
            out := ""
            for nm in list
                nm = SubStr(t, 3) ? 0 : out .= (out = "" ? "" : ";") nm
            return (ACPut(k, out), ACRefresh())
        }
        if t = "TYPE A NAME…"
            return RLTAsk("The item's name, as the game writes it", "", (s) => (Trim(s) = "" ? 0 : (ACPut(k, ACGet(k, "") (ACGet(k, "") = "" ? "" : ";") Trim(StrReplace(s, ";"))), ACRefresh())), sx, sy, 240)
        ACPut(k, ACGet(k, "") (ACGet(k, "") = "" ? "" : ";") t), ACRefresh()
    }
    RLTDropdown(items, sx, sy, 220, Pick, "")
}
ACSeenSlot(slot) => ACPost(0x8097, slot >= 1 && slot <= 12 ? slot : 0)
ACSeenAgain() => SWEnabled && !SWRunPaused() && !SWInvOpen() ? ACSeenSlot(SWSlot) : 0
ACListsOn() => ACGet("Black", "") != "" || ACGet("White", "")  != ""
ACSeenInv(id, known, r) {
    static names := Map()
    if !ACListsOn() || !ACHwnd
        return
    nm := known
    if nm = "" {
        gr := RLTGrab(r[1], r[2], r[3], r[4]), key := id "|" DllCall("ntdll\RtlComputeCrc32", "uint", 0, "ptr", gr.buf, "uint", gr.buf.Size, "uint")
        if names.Has(key)
            nm := names[key]
        else {
            try t := OCRRead(gr)
            nm := IsSet(t) && IsObject(t) ? Trim(StrReplace(t.text, "`n", " ")) : ""
            if nm != "" {
                if names.Count > 200
                    names := Map()
                names[key] := nm
            }
        }
    }
    k := ACAwayKind(nm)
    ACPost(0x8098, ACInvFlags(nm, ACNames("Black"), ACNames("White")) | (k = "always" ? 4 : k = "nomana" ? 8 : 0))
}
global ACRunFile := RegExReplace(A_LineFile, "\\[^\\]+$") "\AutoClickRun.ahk"
global ACHwnd := 0, ACSent := -1, ACRunAt := 0, ACTold := ""

global ACIW := 50, ACIH := 38
global ACInd := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000000 +E0x02000000", "RLTools autoclicker")
ACInd.BackColor := "2A1F14", ACInd.MarginX := 0, ACInd.MarginY := 0
global ACIndPic := ACInd.AddPicture("x0 y0 w" ACIW " h" ACIH " +0xE")
global ACMouseArt := ["....KKKKKK....", "..KKWWKKWWKK..", ".KWWWWKKWWWWK.", ".KLLLWKKWWWWK.", ".KLLLWKKWWWWK.", ".KKKKKKKKKKKK."
    , ".KWWWWWWWWWWK.", ".KWWWWWWWWWWK.", ".KWWWWWWWWWWK.", ".KWWWWWWWWWWK.", "..KWWWWWWWWK..", "...KKKKKKKK..."]

global ACW := 300, ACH := 600, ACZones := Map()
global ACPanel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Autoclicker")
ACPanel.BackColor := "2A1F14", ACPanel.MarginX := 0, ACPanel.MarginY := 0
global ACPic := ACPanel.AddPicture("x0 y0 w" ACW " h" ACH " +0xE +0x04000000")
global ACEditGui := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +Owner" ACPanel.Hwnd, "Autoclicker CPS")
ACEditGui.BackColor := Format("{:06X}", RL.inFill & 0xFFFFFF), ACEditGui.MarginX := 0, ACEditGui.MarginY := 0
ACEditGui.SetFont("s11 bold c2F2912", RLFont.name != "" ? RLFont.name : "Segoe UI")
global ACEdit := ACEditGui.AddEdit("x0 y0 w30 h20 Number Center Limit3 -E0x200 Background"
    . Format("{:06X}", RL.inFill & 0xFFFFFF))
global ACEditKey := ""
ACEditGui.AddButton("Default x0 y0 w0 h0").OnEvent("Click", (*) => ACEditEnd(true))
ACEditGui.OnEvent("Escape", (*) => ACEditEnd(false))
OnMessage(0x201, RLTP(PSMsg(ACClick)))
OnMessage(0x232, RLTP(ACIndMoved))
OnMessage(0x3, RLTP(ACIndMoving))
OnMessage(0x8091, ACHello)
OnMessage(0x8096, ACSwitched)
RLTRun("AutoClicker", ACSync, 100, () => ACEnabled)

ACIsOn() => ACEnabled
ACEnable() {
    global ACEnabled := true
    if OAOn
        OASet(false)
    ACSync()
    ACShowInd(RLTShownNow)
}
ACDisable() {
    global ACEnabled := false, ACHwnd
    ACStop()
    ACPost(0x8093), ACHwnd := 0
    ACInd.Hide(), ACPanel.Hide()
}
ACView(show) => ACShowInd(show)
ACExtras() => [{zone: "x:AutoClicker:open", label: "SETTINGS"}]
ACExtra(action) {
    if action = "open"
        ACOpen()
}
ACBlurb() => "Toggle: " (RLTHotkeyName("ACToggle") = "" ? "no key yet" : StrUpper(RLTHotkeyName("ACToggle")))
    . " · " ACMin() "-" ACMax() " CPS · " (ACMode() = "hold" ? "hold to click" : "always")

ACShowInd(show) {
    if !ACEnabled || !show || RLTPreviewFile != "" {
        ACInd.Hide()
        return
    }
    if !DllCall("IsWindowVisible", "ptr", ACInd.Hwnd) {
        x := ACGet("X", ""), y := ACGet("Y", "")
        if !IsNumber(x) || !IsNumber(y) {
            WinGetPos &bx, &by, , , RLTBtn
            x := bx - PSN(ACIW, bx, by) - 12, y := by + 5
        }
        ACInd.Show("NA x" x " y" y " w" ACIW " h" ACIH)
        rgn := RLRgn(0, 0, 38, 38), tab := RLRgn(35, 9, 15, 20, 2)
        DllCall("CombineRgn", "ptr", rgn, "ptr", rgn, "ptr", tab, "int", 2), DllCall("DeleteObject", "ptr", tab)
        PSRgn(ACInd.Hwnd, rgn)
    }
    ACRenderInd()
}

ACBox(g, x, y, w, h, lk) {
    RLChamfer(g, x, y, w, h, 4, RL.dark)
    RLChamfer(g, x + 1, y + 1, w - 2, h - 2, 3, RL.copper)
    RLChamfer(g, x + 2, y + 2, w - 4, h - 4, 2, RL.dark)
    RLChamfer(g, x + 3, y + 3, w - 6, h - 6, 1, lk.shade)
    RLChamfer(g, x + 4, y + 4, w - 7, h - 7, 0, lk.fill)
    RLChamfer(g, x + 4, y + 3, w - 8, 1, 0, lk.top)
}

ACDrawInd(g) {
    lk := ACLook(ACColor(), ACActive)
    ACBox(g, 35, 9, 15, 20, ACLook(ACColor(), true))
    open := DllCall("IsWindowVisible", "ptr", ACPanel.Hwnd)
    RLPixelArt(g, open ? ["..K", ".KK", "KKK", ".KK", "..K"] : ["K..", "KK.", "KKK", "KK.", "K.."], 41, 16, 1, Map("K", RL.ink))
    ACBox(g, 0, 0, 38, 38, lk)
    RLPixelArt(g, ACMouseArt, 5, 7, 2, Map("K", lk.ink, "W", ACActive ? 0xFFFFF8EE : ACShade(0xFFFFF8EE, 0.35)
        , "L", ACActive ? RL.green : ACShade(0xFFFFF8EE, 0.35)), true)
}

ACRenderInd() {
    bmp := RLTCanvas(ACIW, ACIH, &g, , ACIndPic)
    ACDrawInd(g), TAFade(&bmp, &g, ACIndPic, "Clicker", ACIW, ACIH)
    RLTShow(bmp, g, ACIndPic)
}

global OAOn := IniRead(RLTINI, "AutoClicker", "Old", 0) = 1, OAHwnd := 0, OARunAt := -10000
OnMessage(0x8097, (wParam, *) => (OAHello(wParam), 0))
RLTRun("OldAutoClicker", OASync, 250, () => OAOn && !A_IsSuspended, true)
OAGet() => OAOn
OASet(on) {
    global OAOn := on ? true : false
    IniWrite OAOn ? 1 : 0, RLTINI, "AutoClicker", "Old"
    if OAOn && ACEnabled
        for f in RLTFeatures
            if f.key = "AutoClicker"
                f.off.Call(), IniWrite(0, RLTINI, "Features", "AutoClicker")
    OASync()
}
OAHello(hwnd) {
    global OAHwnd := hwnd
    OASync()
}
OASync() {
    global OAHwnd, OARunAt
    if RLTPreviewFile != "" || A_Args.Length && A_Args[1] = "--preview"
        return
    if OAHwnd && !DllCall("IsWindow", "ptr", OAHwnd)
        OAHwnd := 0
    if !OAOn || A_IsSuspended {
        if OAHwnd
            DllCall("PostMessage", "ptr", OAHwnd, "uint", 0x8093, "ptr", 0, "ptr", 0), OAHwnd := 0
    } else if !OAHwnd && A_TickCount - OARunAt > 5000 {
        OARunAt := A_TickCount
        try Run '"' RLTAhk("Old Autoclicker") '" "' A_LineFile '\..\OldAutoClicker.ahk" ' A_ScriptHwnd
    }
}

global ACMark := RLTOverlayNew(), ACMarkAt := ""
RLTRun("Autoclicker mark", ACMarkTick, 250, () => ACEnabled && (ACActive || ACMark.shown))
ACMarkTick() {
    global ACMarkAt
    static lock := false
    if ACActive && RLTOverlayNow && WinActive("ahk_group Roblox") && !(lock && GetKeyState("RButton", "P"))
        lock := MLPinned() && !(!lock && GetKeyState("RButton", "P"))
    if !ACActive || !RLTOverlayNow || !WinActive("ahk_group Roblox") || !lock
        return ACMark.shown ? (RLTOverlayHide(ACMark), ACMarkAt := "") : 0
    try WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
    catch
        return
    if (at := cx + cw // 2 + 14 "," cy + ch // 2 + 14) = ACMarkAt && ACMark.shown
        return
    ACMarkAt := at, ACMark.alpha := 140
    bmp := RLTCanvas(14, 12, &g, 0), RLPixelArt(g, ACMouseArt, 0, 0, 1, Map("K", 0xFF2A1F14, "W", ACColor() | 0xFF000000, "L", 0xFFB87333), true)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    RLTOverlayDraw(ACMark, bmp, cx + cw // 2 + 14, cy + ch // 2 + 14, 1)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}

ACPost(msg, v := 0) => ACHwnd ? DllCall("PostMessage", "ptr", ACHwnd, "uint", msg, "ptr", v, "ptr", 0) : 0
ACSettings() => ACMode() "|" ACButton() "|" ACMin() "|" ACMax() "|" ACWaitMs() "|" RLTHotkeyName("ACToggle") "|" ACSlotsOf("Black") "|" ACSlotsOf("White") "|" RLTHotkeyName("ACRight") "|" ACBarText() "|" ACAwaySlots(ACSlotNames(), "always") "|" ACAwaySlots(ACSlotNames(), "nomana")
ACBarText() {
    try b := SWBox("ManaBar")
    return IsSet(b) && IsObject(b) ? b.x "," b.y "," b.w "," b.h : ""
}

ACHello(wParam, *) {
    global ACHwnd := wParam, ACSent := -1, ACTold := ""
    if !ACEnabled
        return (ACPost(0x8093), ACHwnd := 0)
    ACPost(0x8094), ACPost(0x8095, ACActive), ACSync()
    return 0
}
ACSwitched(wParam, *) {
    global ACActive := wParam = 1
    SetTimer ACRefresh, -1
    return 0
}

ACSync() {
    global ACHwnd, ACSent, ACRunAt, ACTold
    if RLTPreviewFile != "" || A_Args.Length && A_Args[1] = "--preview"
        return
    if ACHwnd && !DllCall("IsWindow", "ptr", ACHwnd)
        ACHwnd := 0
    if !ACHwnd {
        if ACEnabled && A_TickCount - ACRunAt > 5000 {
            ACRunAt := A_TickCount
            try Run '"' RLTAhk("Autoclicker") '" "' ACRunFile '" ' A_ScriptHwnd
        }
        return
    }
    static lookAt := 0, saidAt := 0
    if (st := RLTTyping || RLTSuspended || RLTPickPrompt != "" ? 1 : 0) != ACSent || A_TickCount - saidAt > 1000
        ACSent := st, saidAt := A_TickCount, ACPost(0x8092, st)
    if A_TickCount - lookAt < 500
        return
    lookAt := A_TickCount
    if (now := ACSettings()) != ACTold {
        for k, v in Map("BlackSlots", ACSlotsOf("Black"), "WhiteSlots", ACSlotsOf("White"), "AwaySlots", ACAwaySlots(ACSlotNames(), "always")
                , "NoManaSlots", ACAwaySlots(ACSlotNames(), "nomana"), "ManaBar", ACBarText())
            if v != ACGet(k, "")
                ACPut(k, v)
        ACTold := now, ACPost(0x8094)
    }
}

ACToggle(*) {
    global ACActive
    if !ACEnabled
        return
    ACActive ? ACStop() : ACStart()
}

ACStart() {
    global ACActive := true
    ACPost(0x8095, 1)
    ACRefresh()
}

ACStop() {
    global ACActive := false
    ACPost(0x8095, 0)
    ACRefresh()
}

ACRefresh() {
    if DllCall("IsWindowVisible", "ptr", ACInd.Hwnd)
        ACRenderInd()
    if DllCall("IsWindowVisible", "ptr", ACPanel.Hwnd)
        ACRender()
    if RLTMenuOpen()
        RLTRenderMenu()
}

ACOpen() {
    if !ACEnabled
        ACEnable(), IniWrite(1, RLTINI, "Features", "AutoClicker")
    if !DllCall("IsWindowVisible", "ptr", ACPanel.Hwnd) {
        ACPanel.Show("NA x" ACPanelX() " y" ACPanelY() " w" ACW " h" ACH)
        PSRgn(ACPanel.Hwnd, RLRgn(0, 0, ACW, ACH))
    }
    RLTFront(ACPanel)
    ACRender(), ACRenderInd()
}
ACTogglePanel() => DllCall("IsWindowVisible", "ptr", ACPanel.Hwnd) ? (ACPanel.Hide(), ACRenderInd()) : ACOpen()

ACPanelX() {
    WinGetPos &ix, &iy, , , ACInd
    MonitorGetWorkArea(MonitorUnder(ix + 20, iy + 20), &l, &t, &r, &b)
    k := PSk(ACInd.Hwnd), w := Round(ACW * k)
    x := ix + Round(ACIW * k) + 2
    if x + w > r
        x := ix - w - 2
    return Max(l, Min(r - w, x))
}
ACPanelY() {
    WinGetPos &ix, &iy, , , ACInd
    MonitorGetWorkArea(MonitorUnder(ix + 20, iy + 20), &l, &t, &r, &b)
    return Max(t, Min(b - Round(ACH * PSk(ACInd.Hwnd)), iy))
}
ACPlacePanel() {
    if DllCall("IsWindowVisible", "ptr", ACPanel.Hwnd)
        DllCall("SetWindowPos", "ptr", ACPanel.Hwnd, "ptr", 0, "int", ACPanelX(), "int", ACPanelY(), "int", 0, "int", 0, "uint", 0x15)
}

ACRender() {
    global ACZones := Map()
    if !DllCall("IsWindowVisible", "ptr", ACPanel.Hwnd) && RLTPreviewFile = ""
        return
    bmp := RLTCanvas(ACW, ACH, &g, , ACPic)
    RLFrame(g, 0, 0, ACW, ACH)
    RLText(g, "AUTOCLICKER", 16, 10, 200, 24, 16, RL.gold, 0)
    ACZones["close"] := [ACW - 34, 10, 24, 24]
    RLText(g, "✕", ACW - 34, 10, 24, 24, 15, RL.gold)
    Btn(z, label, x, y, w, h, sel := false, size := 11) {
        if !off
            ACZones[z] := [x, y, w, h]
        RLBox(g, x, y, w, h, off ? "disabled" : sel ? "selected" : "normal")
        RLTextFit(g, label, x, y, w, h, size, off ? RL.disText : RL.ink)
    }
    Num(k, v, x, y) {
        if !off
            ACZones["num:" k] := [x, y, 38, 26]
        RLBox(g, x, y, 38, 26, off ? "disabled" : "input")
        RLText(g, v "", x, y, 38, 26, 12, off ? RL.disText : RL.ink)
    }
    off := false
    Label(s, y) => RLTextFit(g, s, 16, y, 82, 26, 11, RL.gold, 0, 8)
    y := 40
    Btn("active", ACActive ? "CLICKING: ON" : "CLICKING: OFF", 16, y, ACW - 32, 30, ACActive, 13), y += 38
    Label("TOGGLE KEY", y)
    key := RLTHotkeyName("ACToggle")
    ACZones["key"] := [100, y, 100, 26]
    RLBox(g, 100, y, 100, 26, "input")
    RLText(g, RLTCapturing = "ACToggle" ? "PRESS A KEY…" : key = "" ? "(none)" : StrUpper(key), 100, y, 100, 26, 11, RL.ink)
    RLText(g, "click to change", 204, y, 84, 26, 9, 0xFFC9B79C, 0), y += 32
    Label("MODE", y)
    Btn("mode:hold", "HOLD TO CLICK", 100, y, 96, 26, ACMode() = "hold")
    Btn("mode:always", "ALWAYS", 200, y, 84, 26, ACMode() = "always"), y += 32
    Label("BUTTON", y)
    for i, b in ["left", "right", "middle"]
        Btn("btn:" b, StrUpper(b), 100 + (i - 1) * 62, y, 58, 26, ACButton() = b)
    y += 32
    Label("CPS", y)
    for i, k in ["Min", "Max"] {
        x := 100 + (i - 1) * 94, v := k = "Min" ? ACMin() : ACMax()
        Btn(k "-", "−", x, y, 22, 26), Btn(k "+", "+", x + 64, y, 22, 26)
        Num(k, v, x + 24, y)
    }
    RLText(g, "MIN", 124, y + 26, 38, 12, 9, 0xFFC9B79C), RLText(g, "MAX", 218, y + 26, 38, 12, 9, 0xFFC9B79C), y += 42
    Label("START AFTER", y)
    Btn("Wait-", "−", 100, y, 22, 26), Btn("Wait+", "+", 164, y, 22, 26)
    Num("Wait", ACWaitMs(), 124, y)
    RLText(g, "ms of holding", 194, y, 94, 26, 9, 0xFFC9B79C, 0), y += 32
    Label("COLOUR", y)
    ACZones["color"] := [100, y, 100, 26]
    RLBox(g, 100, y, 100, 26, "normal")
    RLChamfer(g, 106, y + 6, 14, 14, 0, RL.dark), RLChamfer(g, 107, y + 7, 12, 12, 0, ACColor() | 0xFF000000, true)
    RLText(g, "CHANGE ▾", 122, y, 74, 26, 11, RL.ink)
    RLText(g, "the button's", 204, y, 84, 26, 9, 0xFFC9B79C, 0), y += 32
    for r in [["Black", "BYPASS AUTOCLICKER ITEMS"], ["White", "RIGHT CLICK HOLD ITEMS"]] {
        RLText(g, r[2], 16, y, ACW - 32, 18, 11, RL.gold, 0), y += 19, nm := ""
        for s in ACNames(r[1])
            nm .= (nm = "" ? "" : ", ") s
        ACZones["list:" r[1]] := [16, y, ACW - 32, 26], RLBox(g, 16, y, ACW - 32, 26, "input")
        RLTextFit(g, nm = "" ? "(none)  ▾" : nm, 22, y, ACW - 44, 26, 11, nm = "" ? RL.disText : RL.ink, 0, 8), y += 32
    }
    RLText(g, "SET RIGHT CLICK HOLD KEY", 16, y, ACW - 32, 18, 11, RL.gold, 0), y += 19
    rk := RLTHotkeyName("ACRight")
    ACZones["rkey"] := [16, y, 100, 26], RLBox(g, 16, y, 100, 26, "input")
    RLText(g, RLTCapturing = "ACRight" ? "PRESS A KEY…" : rk = "" ? "(none)" : StrUpper(rk), 16, y, 100, 26, 11, RL.ink)
    RLTextFit(g, ACSlotNames().Count ? "click, then press the key" : "first: SETUP > TEACH ITEMS", 124, y, ACW - 140, 26, 10, 0xFFC9B79C, 0), y += 36
    help := ["HOLD TO CLICK: clicks while you hold the mouse button. ALWAYS: clicks by itself while it's ON."
        , "BYPASS AUTOCLICKER ITEMS: while one of these is in your hand the clicking stops (your own clicks still go through). Put it away and it goes on."
        , "RIGHT CLICK HOLD ITEMS: while one of these is in your hand, holding the right click hold key right clicks it at your CPS instead."
        , "The items come from SETUP > TEACH ITEMS (hotbar or inventory). Roblox only, never while typing."]
    for line in RLTWrap(g, help, ACW - 32, 10)
        RLText(g, line, 16, y, ACW - 32, 15, 10, 0xFFC9B79C, 0), y += 15
    RLTShow(bmp, g, ACPic)
}

ACClick(wParam, lParam, msg, hwnd) {
    if hwnd = ACInd.Hwnd || hwnd = ACIndPic.Hwnd {
        x := lParam << 48 >> 48
        SetTimer(x >= 36 ? ACTogglePanel : ACIndPress, -1)
        return 0
    }
    if hwnd != ACPanel.Hwnd && hwnd != ACPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    for k, r in ACZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4] {
            SetTimer(ACZone.Bind(k), -1)
            return 0
        }
    return 0
}

ACIndPress() {
    MouseGetPos &sx, &sy
    while GetKeyState("LButton", "P") {
        MouseGetPos &cx, &cy
        if Abs(cx - sx) > 4 || Abs(cy - sy) > 4 {
            PostMessage 0xA1, 2, , , ACInd
            return
        }
        Sleep 10
    }
    ACToggle()
}

ACIndMoving(wParam, lParam, msg, hwnd) {
    if hwnd = ACInd.Hwnd
        ACPlacePanel()
}

ACIndMoved(wParam, lParam, msg, hwnd) {
    if hwnd != ACInd.Hwnd
        return
    WinGetPos &x, &y, , , ACInd
    ACPut("X", x), ACPut("Y", y)
}

ACZone(z) {
    switch {
        case z = "close": return (ACPanel.Hide(), ACRenderInd())
        case z = "active": return ACToggle()
        case z = "key":
            global RLTCapturing := "ACToggle"
            ACRender()
            key := ACCaptureKey()
            RLTCapturing := ""
            if key != -1 && (why := KMWhy(key, "rlt:ACToggle")) != ""
                ToolTip(why), SetTimer(() => ToolTip(), -4000)
            else if key != -1 {
                IniWrite key, RLTINI, "Hotkeys", "ACToggle"
                RLTBindHotkey("ACToggle", "", "")
            }
        case z = "rkey":
            global RLTCapturing := "ACRight"
            ACRender()
            key := ACCaptureKey()
            RLTCapturing := ""
            if key != -1 && (why := KMWhy(key, "rlt:ACRight")) != ""
                ToolTip(why), SetTimer(() => ToolTip(), -4000)
            else if key != -1 {
                IniWrite key, RLTINI, "Hotkeys", "ACRight"
                RLTBindHotkey("ACRight", "", "")
            }
            ACRender()
        case SubStr(z, 1, 5) = "list:":
            PSMouse &mx, &my
            return ACListAsk(SubStr(z, 6), mx, my + 10)
        case SubStr(z, 1, 5) = "mode:": ACPut("Mode", SubStr(z, 6))
        case SubStr(z, 1, 4) = "btn:": ACPut("Button", SubStr(z, 5))
        case z = "Min-" || z = "Min+":
            ACPut("Min", ACCps(Max(1, ACMin() + (z = "Min+" ? 1 : -1)))), ACPut("Max", Max(ACMin(), ACMax()))
        case z = "Max-" || z = "Max+":
            ACPut("Max", Max(ACMin(), ACCps(Max(1, ACMax() + (z = "Max+" ? 1 : -1)))))
        case z = "Wait-" || z = "Wait+":
            ACPut("Wait", ACWait(Max(0, ACWaitMs() + (z = "Wait+" ? 25 : -25))))
        case SubStr(z, 1, 4) = "num:":
            k := SubStr(z, 5)
            return ACEditStart(k)
        case z = "color":
            names := ["MENU PEACH (DEFAULT)"]
            for p in OBPalette
                names.Push(p[1])
            names.Push("CUSTOM…")
            PSMouse &mx, &my
            return RLTDropdown(names, mx, my, 200, ACColorPicked)
    }
    ACRefresh()
}

ACEditStart(k) {
    global ACEditKey := k
    r := ACZones["num:" k]
    WinGetPos &px, &py, , , ACPanel
    PSSet(ACEditGui.Hwnd, PSk(ACPanel.Hwnd)), PSCtl(ACEditGui, ACEdit, 0, 0, r[3] - 8, r[4] - 8)
    ACEdit.Value := k = "Min" ? ACMin() : k = "Max" ? ACMax() : ACWaitMs()
    k := PSk(ACPanel.Hwnd)
    ACEditGui.Show("x" (px + Round((r[1] + 4) * k)) " y" (py + Round((r[2] + 4) * k)) " w" (r[3] - 8) " h" (r[4] - 8))
    WinActivate ACEditGui
    ACEdit.Focus()
    SendMessage 0xB1, 0, -1, ACEdit
    SetTimer RLTP(ACEditWatch), 100
}

ACEditWatch() {
    if ACEditKey = ""
        return SetTimer(RLTP(ACEditWatch), 0)
    if !WinActive("ahk_id " ACEditGui.Hwnd)
        ACEditEnd(true)
}

ACEditEnd(keep) {
    global ACEditKey
    if ACEditKey = ""
        return
    k := ACEditKey, ACEditKey := "", v := ACEdit.Value
    SetTimer RLTP(ACEditWatch), 0
    ACEditGui.Hide()
    if keep && v != ""
        ACTyped(k, v)
    else
        ACRefresh()
    try WinActivate "ahk_group Roblox"
}

ACTyped(k, text) {
    if k = "Wait"
        return (ACPut("Wait", ACWait(text)), ACRefresh())
    ACPut(k, ACCps(text))
    if ACCps(ACGet("Max", 13)) < ACMin()
        ACPut(k = "Min" ? "Max" : "Min", ACGet(k, 10))
    ACRefresh()
}

ACColorPicked(item) {
    c := -1
    if InStr(item, "DEFAULT")
        c := 0
    else if item = "CUSTOM…" {
        ACPanel.Opt("+OwnDialogs")
        if !(c := OBAskColor(ACColor()))
            return
    } else
        for p in OBPalette
            if p[1] = item
                c := p[2]
    if c >= 0
        ACPut("Color", c), ACRefresh()
}

ACCaptureKey() => RLTCaptureKey(true)
