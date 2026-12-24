#Include %A_LineFile%\..\MenuLogic.ahk

global RLTBar := "", RLTMarks := [], RLTMarksDone := [], RLTMost := 0
global RLTSearchAll := false
global RLTSearch := "", RLTScrollGoal := Map(), RLTDrawMs := 0, RLTGlide := 0
global MNSBox := {on: false, since: 0, text: "", a: 0, b: 0, lit: false, t: 0, off: 0, at: "", seen: ""}
global MNSGui := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x20", "RLTools search")
MNSGui.BackColor := Format("{:06X}", RL.inFill & 0xFFFFFF), MNSGui.MarginX := 0, MNSGui.MarginY := 0
MNSGui.SetFont("s10 norm c2A1F14", RLFont.name != "" ? RLFont.name : "Segoe UI")
global MNSEdit := MNSGui.AddEdit("x0 y0 w256 h20 -E0x200 Background" Format("{:06X}", RL.inFill & 0xFFFFFF))
MNSEdit.OnEvent("Change", (*) => MNSearch(MNSEdit.Value))
MNSGui.AddButton("Default x0 y0 w0 h0").OnEvent("Click", (*) => MNSearchShut())
MNSGui.OnEvent("Escape", (*) => MNSEdit.Value = "" ? MNSearchShut() : (MNSEdit.Value := "", MNSearch("")))

OnMessage(0x8079, (*) => (RLTP(RLTScrollStep).Call(), 0))

RLTView() => RLTSearch != "" ? "SEARCH" : RLTTab

global RLTDrawing := false, RLTZonesSeen := Map()
RLTRenderMenu() {
    global RLTDrawing, RLTZonesSeen
    static again := false
    if RLTDrawing {
        again := true
        return
    }
    RLTZonesSeen := RLTZones, RLTDrawing := true, again := false
    try {
        while RLTDrawMenu()
            continue
    } finally
        RLTDrawing := false
    if again
        SetTimer RLTP(RLTRenderMenu), -1
}
RLTDrawMenu() {
    global RLTZones := Map(), RLTMarks := [], RLTContentEnd := 0, RLTMost, RLTDrawMs, RLTBar
    t0 := A_TickCount, view := RLTView(), sc := RLTScroll.Has(view) ? RLTScroll[view] : 0
    bmp := RLTCanvas(RLTWinW, RLTH, &g, , RLTMenuPic)
    RLFrame(g, 0, 0, RLTWinW, RLTH, true, RL.big.Has(g) ? 2 : 1)
    RLChamfer(g, 10, 46, RLTWinW - 20, 1, 0, 0x50E6AB71), RLTSide > 100 ? RLChamfer(g, RLTSide, 54, 1, RLTH - 66, 0, 0x50E6AB71) : 0
    page := RLTZones := Map()
    DllCall("gdiplus\GdipTranslateWorldTransform", "ptr", g, "float", RLTSide, "float", 0, "int", 0)
    if view != "EXTERNAL"
        DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", 0, "int", RLTTop, "int", RLTW, "int", RLTH - RLTTop - 6, "int", 0)
            , RL.cutT := RLTTop, RL.cutB := RLTH, RL.cutG := g
    try
        RLTDrawPage(g, view, view = "EXTERNAL" ? 96 : 96 - sc, sc)
    finally
        RL.cutG := 0
    DllCall("gdiplus\GdipResetClip", "ptr", g), DllCall("gdiplus\GdipTranslateWorldTransform", "ptr", g, "float", -RLTSide, "float", 0, "int", 0)
    for k, r in page
        r[1] += RLTSide
    HLFind()
    RLTMost := view = "EXTERNAL" ? 0 : Max(0, RLTContentEnd + sc - (RLTH - 12))
    if sc > RLTMost {
        RLTScroll[view] := RLTMost, RLTScrollGoal[view] := RLTMost
        RL.big.Has(g) && RL.big.Delete(g)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
        return true
    }
    if view != "EXTERNAL"
        for k, r in page.Clone()
            if r[2] + r[4] <= RLTTop || r[2] >= RLTH - 6
                page.Delete(k)
            else if r[2] < RLTTop
                r[4] -= RLTTop - r[2], r[2] := RLTTop
    if RLTMost > 0 {
        trackH := RLTH - RLTTop - 16, barH := Max(24, trackH * (RLTH - RLTTop) // (RLTH - RLTTop + RLTMost))
        by := RLTTop + 4 + (trackH - barH) * sc // RLTMost, bx := view = "ACCOUNTS" && !IsObject(YAPlanned) || view ~= "^(BANK|LISTS|BUILDS)$" ? RLTSide + YALX + YALW + 5 : RLTWinW - 12
        RLTZones["abar"] := [bx - 4, RLTTop + 4, 12, trackH], RLTBar := {y: RLTTop + 4, h: trackH, ty: by, th: barH, most: RLTMost}
        RLChamfer(g, bx, RLTTop + 4, 4, trackH, 0, 0x40E6AB71), RLChamfer(g, bx, by, 4, barH, 0, RLTHz = "abar" ? RL.gold : RL.copper)
    }
    RLTDrawTop(g, view)
    if RLTSide > 100
        RLTDrawSide(g, view, sc)
    if !IsObject(HLSpot)
        HLFind()
    HLMark(g), RZGrip(g, RLTWinW, RLTH)
    RLTShow(bmp, g, RLTMenuPic)
    global RLTMarksDone := RLTMarks
    if OPOn()
        OPBarSync(MNSection(RLTMarks, sc, RLTMost))
    RLTDrawMs := A_TickCount - t0
    return false
}
RLTDrawTop(g, view) {
    if RLTSide > 100
        RLText(g, "RLTOOLS", 20, 10, 140, 28, 20, RL.gold, 0)
    RLTZones["search"] := [RLTSide + 14, 10, 340, 28]
    RLBox(g, RLTSide + 14, 10, 340, 28, RLTHz = "search" ? "hover" : "input")
    RLPixelArt(g, [".KKKK...", "K....K..", "K....K..", "K....K..", "K....K..", ".KKKKK..", ".....KK.", "......KK"], RLTSide + 24, 20, 1, Map("K", RL.ink))
    if MNSBox.on
        MNSDraw(g, RLTSide + 40, 10, 254, 28)
    else
        RLText(g, RLTSearch = "" ? (RLTSearchAll ? "Search all of RLTools" : "Search " (RLTTab = "ACCOUNTS" ? "accounts" : "this page")) : RLTSearch, RLTSide + 40, 10, 256, 28, 12, RLTSearch = "" ? 0xFF7A6A55 : RL.ink, 0)
    if RLTSearch != "" {
        RLTZones["asearchx"] := [RLTSide + 298, 12, 24, 24]
        RLText(g, "✕", RLTSide + 298, 10, 24, 28, 13, RLTHz = "asearchx" ? 0xFFBA2A1A : RL.ink)
    }
    RLTZones["asearchall"] := [RLTSide + 326, 13, 24, 22]
    RLBox(g, RLTSide + 326, 13, 24, 22, RLTHz = "asearchall" ? "hover" : RLTSearchAll ? "selected" : "normal")
    RLText(g, "+", RLTSide + 326, 13, 24, 22, 14, RL.ink)
    UPHeadIcons(g, RLTSide + 366, 11, RLTHz)
    if !UPIconTips.Has(RLTHz)
        YADrawPlaying(g, RLTSide + 510, 10, 204)
    RLTZones["close"] := [RLTWinW - 40, 11, 26, 26]
    RLText(g, "✕", RLTWinW - 40, 11, 26, 26, 16, RLTHz = "close" ? 0xFFFFFFFF : RL.gold)
    p := view = "SEARCH" ? (RLTSearchAll ? ["", "SEARCH", "All of RLTools. They work right here. Click ✕ or a page to go back."]
        : ["", MNPage(RLTTab)[2], "Searching this page. + searches all of RLTools."]) : MNPage(RLTTab)
    RLText(g, p[2], RLTSide + 22, 56, 200, 26, 19, RL.gold, 0)
    if view = "ACCOUNTS"
        YADrawHead(g)
    else if view = "BANK"
        ABDrawHead(g)
    else if view = "LISTS"
        LPDrawHead(g)
    else if view = "BUILDS"
        BMDrawHead(g)
    else if view = "DEATHS"
        DLDrawHead(g)
    else if view = "CLIPS"
        VCDrawHead(g)
    else if view = "DASH"
        DBDrawHead(g)
    RLText(g, view = "ACCOUNTS" ? YASub() : view = "BANK" ? ABSub() : view = "LISTS" ? LPSub() : view = "BUILDS" ? BMSub() : view = "DEATHS" ? DLSub() : view = "CLIPS" ? VCSub() : view = "DASH" ? DBSub() : view = "KEYS" ? KMSub() : p[3], RLTSide + 34 + Round(RLTextWidth(g, p[2], 19)), 58, 460, 24, 12, 0xFFC9B79C, 0)
}
global RLTSideTop := 0, RLTSideMost := 0
RLTDrawSide(g, view, sc) {
    global RLTSideMost
    top := 52, bottom := RLTH - 8, y := 56 - RLTSideTop, lit := MNSection(RLTMarks, sc, RLTMost)
    DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", 0, "int", top, "int", RLTSide - 4, "int", bottom - top, "int", 0)
    Zone(z, r) {
        if r[2] + r[4] > top && r[2] < bottom
            RLTZones[z] := [r[1], Max(r[2], top), r[3], Min(r[2] + r[4], bottom) - Max(r[2], top)]
    }
    for p in MNSide(RLTBasicsOn) {
        if p.Length = 1 {
            RLText(g, p[1], 20, y + 2, 140, 20, 10, 0xFF9A7E5C, 0), y += 22
            continue
        }
        z := "tab:" p[1], on := (view = "SEARCH" && !RLTSearchAll ? RLTTab : view) = p[1]
        Zone(z, [12, y, RLTSide - 22, 29])
        if on || RLTHz = z
            RLBox(g, 12, y, RLTSide - 22, 29, on ? "selected" : "hover")
        RLText(g, p[2], 26, y, RLTSide - 40, 29, 13, on || RLTHz = z ? RL.ink : RL.fill, 0), y += 31
        if on
            for m in RLTMarks {
                z := "sec:" m.name, now := m.name = lit
                Zone(z, [24, y, RLTSide - 36, 20])
                RLChamfer(g, 28, y, 2, 20, 0, now ? RL.gold : 0x50E6AB71)
                RLTextFit(g, m.name, 38, y, RLTSide - 50, 20, 11, now || RLTHz = z ? RL.gold : 0xFFC9B79C, 0, 9), y += 21
            }
        y += on && RLTMarks.Length ? 5 : 0
    }
    DllCall("gdiplus\GdipResetClip", "ptr", g)
    RLTSideMost := Max(0, y + RLTSideTop - bottom + 6)
    if RLTSideTop > RLTSideMost {
        global RLTSideTop := RLTSideMost
        SetTimer RLTP(RLTRenderMenu), -1
    }
    if RLTSideMost {
        trackH := bottom - top - 8, barH := Max(24, trackH * (bottom - top) // (bottom - top + RLTSideMost)), by := top + 4 + (trackH - barH) * RLTSideTop // RLTSideMost
        RLChamfer(g, RLTSide - 12, top + 4, 3, trackH, 0, 0x40E6AB71), RLChamfer(g, RLTSide - 12, by, 3, barH, 0, RL.copper)
    }
}

RLTDrawPage(g, view, y, sc) {
    global RLTContentEnd
    Head(name, full := "") {
        RLHeader(g, full = "" ? name : full, 22, y, RLTW - 44)
        RLTMarks.Push({name: name, y: y + sc - 96}), y += 24
    }
    switch view {
        case "COMBAT", "CRAFTING", "TRACKING", "GUI":
            hid := 0
            for f in view = "GUI" ? RLTGuiRows : RLTFeatures
                if view = "GUI" || f.group = view {
                    on := false
                    try on := f.isOn.Call()
                    if MNRowShows(f.key, RLTBasicsOn, on)
                        RLTFeatureRow(g, y, f), y += 64
                    else hid++
                }
            if hid
                RLTextFit(g, hid " more here: SETTINGS > LAYOUT > EVERYTHING shows them, or find one with the search box.", 26, y + 4, RLTW - 52, 20, 11, 0xFFC9B79C, 0, 8), y += 30
        case "SETTINGS":
            y += UNRender(g, y)
            Head("LAYOUT"), y += RLTOptionRow(g, y, "Layout", RLTOptions["Layout"]) + 8
            y += RLTOptionRow(g, y, "Detail", RLTOptions["Detail"]) + 8
            y += RLTOptionRow(g, y, "Look", RLTOptions["Look"]) + 8
            Head("PERFORMANCE"), y += RLTOptionRow(g, y, "Performance", RLTOptions["Performance"]) + 8
            Head("THEME"), y += THRender(g, y, RLTW, RLTHz)
            Head("HOTKEYS")
            for name, h in RLTHotkeyFns
                RLTHotkeyRow(g, y, name, h.label), y += 56
            RLTHotkeyTip(g, y), y += 32
            done := Map("Performance", 1, "Layout", 1, "Look", 1, "Detail", 1)
            for grp in RLTOptionGroups {
                Head(grp[1])
                for name in grp[2]
                    if RLTOptions.Has(name)
                        y += RLTOptionRow(g, y, name, RLTOptions[name]), done[name] := 1
                y += 8
            }
            first := true
            for name, o in RLTOptions
                if !done.Has(name) {
                    if first
                        Head("OTHER"), first := false
                    y += RLTOptionRow(g, y, name, o)
                }
            RLTMarks.Push({name: "ACCOUNT MANAGER", y: y + sc - 96}), y += RSRender(g, y)
            RLTMarks.Push({name: "SYNC", y: y + sc - 96}), y += SYRender(g, y, RLTW, RLTHz)
            RLTMarks.Push({name: "UPDATES & DISCORD", y: y + sc - 96}), y += UPRender(g, y, RLTW, RLTHz)
            RLText(g, "Settings file: " RLTINI, 24, y, RLTW - 48, 24, 12, 0xFFC9B79C, 0), y += 30
        case "EXTERNAL": EXRender(g, y)
        case "SETUP": y := SURender(g, y)
        case "ACCOUNTS": y := YARender(g, y, sc)
        case "BANK": y := ABRender(g, y)
        case "LISTS": y := LPRender(g, y)
        case "BUILDS": y := BMRender(g, y)
        case "DEATHS": y := DLRender(g, y)
        case "CLIPS": y := VCRender(g, y)
        case "DASH": y := DBRender(g, y)
        case "KEYS": y := KMRender(g, y)
        case "PRESETS": y := PRRender(g, y)
        case "SEARCH": y := RLTDrawFound(g, y)
    }
    RLTContentEnd := y
}
RLTHotkeyTip(g, y) => RLText(g, RLTCapturing != "" ? "Press the key now.  Esc: no key  ·  Wait 8 seconds to keep the old one"
    : "Click the key box, then press a key. Works in Roblox, not while typing.", 24, y, RLTW - 48, 20, 12, 0xFFC9B79C, 0)

RLTDrawFound(g, y) {
    n := 0, q := RLTSearch, page := RLTSearchAll ? "" : RLTTab
    OnPage(p) => page = "" || page = p
    Group(name) {
        if n++
            y += 6
        RLHeader(g, name, 22, y, RLTW - 44), y += 24
    }
    first := true
    for a in OnPage("ACCOUNTS") ? YAAll() : []
        if MNHit(q, YAText(a.v))
            (first && (Group("ACCOUNTS"), first := false)), YADrawRow(g, y, a, 16, RLTW - 32), y += YALay(g, a.v, RLTW - 32).all
    first := true
    for f in RLTAllRows() {
        text := f.name " " f.blurb " " f.key
        if f.HasProp("extras")
            for e in f.extras.Call()
                text .= " " e.label
        if MNHit(q, text) && OnPage(f.HasProp("group") ? f.group : "GUI")
            (first && (Group("FEATURES"), first := false)), RLTFeatureRow(g, y, f), y += 64
    }
    first := true
    for name, h in OnPage("SETTINGS") ? RLTHotkeyFns : Map()
        if MNHit(q, h.label " hotkey key " RLTHotkeyName(name))
            (first && (Group("HOTKEYS"), first := false)), RLTHotkeyRow(g, y, name, h.label), y += 56
    if !first
        RLTHotkeyTip(g, y), y += 24
    first := true
    for name, o in OnPage("SETTINGS") ? RLTOptions : Map() {
        text := o.label
        for grp in RLTOptionGroups
            for nm in grp[2]
                if nm = name
                    text .= " " grp[1]
        for line in o.HasProp("note") ? o.note : []
            text .= " " line
        if MNHit(q, text)
            (first && (Group("SETTINGS"), first := false)), y += RLTOptionRow(g, y, name, o)
    }
    first := true
    places := [["Export or import everything (backup)", "PRESETS", ""], ["Global profiles", "PRESETS", ""], ["Mana overlay presets", "PRESETS", ""], ["General Overlay presets", "PRESETS", ""]
        , ["Refresh all account sign-ins (Account Manager)", "SETTINGS", "ACCOUNT MANAGER"], ["Start Account Manager with RLTools", "SETTINGS", "ACCOUNT MANAGER"], ["Sync between computers (OneDrive)", "SETTINGS", "SYNC"], ["Update RLTools, version, Discord", "SETTINGS", "UPDATES & DISCORD"], ["Record and play a macro", "EXTERNAL", ""]]
    for e in EXList()
        places.Push(["Macro: " EXName(EXPathOf(e)), "EXTERNAL", ""])
    for i, p in places
        if MNHit(q, p[1]) && OnPage(p[2]) {
            (first && (Group("GO TO"), first := false)), z := "go:" p[2] ":" p[3] ":" i
            RLTZones[z] := [16, y, RLTW - 32, 34], RLBox(g, 16, y, RLTW - 32, 34, RLTHz = z ? "hover" : "normal")
            RLText(g, p[1], 30, y, RLTW - 260, 34, 14, RL.ink, 0), RLText(g, MNPage(p[2])[2] " ›", RLTW - 226, y, 190, 34, 11, RL.sub, 2), y += 40
        }
    if !n
        RLText(g, "Nothing found for " Chr(34) q Chr(34) (page = "" ? "." : " on this page. + searches all of RLTools."), 24, y + 10, RLTW - 48, 24, 14, 0xFFC9B79C, 0), y += 40
    return y
}

RLTWrap(g, lines, w, size) {
    out := []
    for line in lines {
        cur := ""
        for word in StrSplit(line, " ") {
            try_ := cur = "" ? word : cur " " word
            if cur != "" && RLTextWidth(g, try_, size) > w
                out.Push(cur), cur := word
            else
                cur := try_
        }
        out.Push(cur)
    }
    return out
}
RLTOptionRow(g, y, name, o) {
    note := RLTWrap(g, o.HasProp("note") ? o.note : [], RLTW - 64, 11), h := 48 + 16 * note.Length
    RLBox(g, 16, y, RLTW - 32, h)
    btns := (o.HasProp("get") ? 84 : 0) + (o.HasProp("mode") ? 84 : 0)
    RLTextFit(g, o.label, 30, y, RLTW - 32 - btns - 40, 48, 15, RL.ink, 0, 11)
    for i, line in note
        RLText(g, line, 30, y + 34 + 16 * (i - 1), RLTW - 60, 18, 11, RL.sub, 0)
    sx := RLTW - 32 - 84
    if o.HasProp("get") {
        z := "opt:" name, on := o.get.Call()
        RLTZones[z] := [sx, y + 10, 72, 28]
        RLBox(g, sx, y + 10, 72, 28, RLTHz = z ? "hover" : on ? "selected" : "normal")
        RLText(g, on ? "ON" : "OFF", sx, y + 10, 72, 28, 13, on ? RL.green : RL.ink)
    }
    if o.HasProp("mode") {
        names := o.mode.HasProp("names") ? o.mode.names : ["LOW", "HIGH", "ULTRA"], mw := 72
        for t in names
            mw := Max(mw, RLTextWidth(g, t, 13) + 20)
        zm := "optm:" name, lv := o.mode.get.Call(), mx := o.HasProp("get") ? sx - 12 - mw : sx + 72 - mw
        RLTZones[zm] := [mx, y + 10, mw, 28]
        RLBox(g, mx, y + 10, mw, 28, RLTHz = zm ? "hover" : "normal")
        RLText(g, names[lv + 1], mx, y + 10, mw, 28, 13, RL.ink)
    }
    return h + 8
}

RLTHotkeyRow(g, y, name, label) {
    RLBox(g, 16, y, RLTW - 32, 48)
    RLText(g, label, 30, y, 300, 48, 16, RL.ink, 0)
    z := "hk:" name, key := RLTHotkeyName(name)
    RLTZones[z] := [RLTW - 32 - 160, y + 9, 148, 30]
    RLBox(g, RLTW - 32 - 160, y + 9, 148, 30, RLTCapturing = name ? "selected" : RLTHz = z ? "hover" : "input")
    RLText(g, RLTCapturing = name ? "PRESS A KEY" : key = "" ? "NONE" : StrUpper(key), RLTW - 32 - 160, y + 9, 148, 30, 13, RL.ink)
}

RLTFeatureRow(g, y, f) {
    extras := []
    if f.HasProp("setup")
        extras.Push({zone: "su:" f.key, label: "SET UP"})
    if f.HasProp("extras")
        for e in f.extras.Call()
            extras.Push(e)
    blurb := RLTSuspended && (f.key = "BackwardsRun" || f.key = "GateAutofill" || f.key = "AntiAfk" || f.key = "AutoClicker") ? "Paused by PAUSE ALL." : f.blurb
    if blurb = f.blurb && f.HasProp("blurbFn") && f.blurbFn.Call() != ""
        blurb := f.blurbFn.Call()
    RLTRow(g, y, f.name, blurb, f.on = "" ? "" : "sw:" f.key, f.on != "" && f.isOn.Call(), extras)
}

RLTRow(g, y, name, blurb, zone, on, extras := "") {
    if IsObject(extras) && extras.Length >= 2 && zone != "" {
        mz := "more:" zone, RLTMoreOf[mz] := extras
        for e in extras
            RLTFoldedIn[e.zone] := mz
        extras := [{zone: mz, label: "OPTIONS ▾", on: false}]
    }
    RLBox(g, 16, y, RLTW - 32, 56, zone = "" ? "disabled" : "normal")
    ink := zone = "" ? RL.disText : RL.ink
    RLChamfer(g, 22, y + 9, 4, 38, 0, zone != "" && on ? 0xFF4E8A3A : 0xFFB9A88F)
    sx := RLTW - 32 - 84, sy := y + 14
    EW(t) => Max(76, Min(130, Round(StrLen(t) * 7.6) + 16))
    all := 0
    if IsObject(extras)
        for e in extras
            all += EW(e.label) + 8
    tw := sx - all - 42
    RLTextFit(g, name, 34, y + 5, tw, 26, 17, ink, 0, 13)
    RLTextFit(g, blurb, 34, y + 30, tw, 20, 12, zone = "" ? RL.disText : RL.sub, 0, 10)
    if zone = "" {
        RLText(g, "SOON", sx, sy, 72, 28, 12, RL.disText)
        return
    }
    if IsObject(extras) {
        ex := sx
        loop extras.Length {
            e := extras[extras.Length - A_Index + 1], bw := EW(e.label), ex -= bw + 8
            RLTZones[e.zone] := [ex, sy, bw, 28]
            RLBox(g, ex, sy, bw, 28, RLTHz = e.zone ? "hover" : e.HasProp("on") && e.on ? "selected" : "normal")
            RLTextFit(g, e.label, ex + 2, sy, bw - 4, 28, 12, RL.ink, 1, 9)
        }
    }
    RLTZones[zone] := [sx, sy, 72, 28]
    RLBox(g, sx, sy, 72, 28, RLTHz = zone ? "hover" : on ? "selected" : "normal")
    RLText(g, on ? "ON" : "OFF", sx, sy, 72, 28, 13, on ? RL.green : RL.ink)
}

RLTMenuWheel(wParam, lParam, msg, hwnd) {
    if hwnd != RLTMenu.Hwnd && hwnd != RLTMenuPic.Hwnd || RLTView() = "EXTERNAL"
        return
    if ABWheel(wParam, lParam)
        return 0
    CoordMode "Mouse", "Screen"
    PSMouse &mx
    WinGetPos &wx, , , , RLTMenu
    if mx - wx < RLTSide && RLTSideMost {
        global RLTSideTop := Max(0, Min(RLTSideMost, RLTSideTop + ((wParam << 32 >> 48) > 0 ? -60 : 60)))
        RLTRenderMenu()
        return 0
    }
    RLTScrollTo((RLTScrollGoal.Has(v := RLTView()) ? RLTScrollGoal[v] : RLTScroll.Has(v) ? RLTScroll[v] : 0) + ((wParam << 32 >> 48) > 0 ? -72 : 72))
    return 0
}
RLTScrollTo(to) {
    global RLTGlide, RLTScrolledAt := A_TickCount
    RLTScrollGoal[RLTView()] := Max(0, Min(RLTMost, to))
    if !RLTGlide
        RLTGlide := A_TickCount - 16
    SetTimer RLTP(RLTScrollStep), 10
}
RLTBarSlide() {
    v := RLTView()
    Put(to) {
        RLTScroll[v] := RLTScrollGoal[v] := to, RLTRenderMenu()
    }
    if IsObject(RLTBar)
        RLTBarDrag(RLTMenu, RLTBar, Put)
}
RLTScrollStep() {
    global RLTGlide
    v := RLTView(), now := RLTScroll.Has(v) ? RLTScroll[v] : 0, to := RLTScrollGoal.Has(v) ? RLTScrollGoal[v] : now
    if now = to || !RLTMenuOpen()
        return (SetTimer(RLTP(RLTScrollStep), 0), RLTGlide := 0)
    t := A_TickCount, d := (to - now) * (1 - Exp(-Max(1, t - RLTGlide) / 45)), RLTGlide := t
    RLTScroll[v] := RLTDrawMs > 60 || Abs(to - now) < 3 ? to : now + (d > 0 ? Ceil(d) : Floor(d))
    RLTRenderMenu()
    if A_TickCount - t >= 10
        DllCall("PostMessage", "ptr", A_ScriptHwnd, "uint", 0x8079, "ptr", 0, "ptr", 0)
}
RLTGoSection(name) {
    for m in RLTMarks
        if m.name = name
            return RLTScrollTo(m.y)
}

MNSearchOpen(mx := "") {
    if mx = "" && RLTMenuOpen() {
        CoordMode "Mouse", "Screen"
        PSMouse &px
        WinGetPos &wx, , , , RLTMenu
        mx := px - wx
    }
    WinGetPos &x, &y, , , RLTMenu
    if !MNSBox.on
        MNSEdit.Value := RLTSearch
    WinSetTransparent 1, MNSGui
    k := PSk(RLTMenu.Hwnd), MNSGui.Show("x" x + Round((RLTSide + 38) * k) " y" y + Round(15 * k) " w" Round(256 * k) " h" Round(18 * k))
    RLTFront(MNSGui, true), MNSEdit.Focus()
    at := RLTSearch = "" ? 0 : MNSAt(mx)
    SendMessage 0xB1, at, at, MNSEdit
    MNSBox.on := true, MNSBox.t := MNSBox.since := A_TickCount, MNSBox.seen := ""
    SetTimer RLTP(MNSearchWatch), 40
    MNSearchWatch()
}
MNSAt(mx) {
    bmp := RLTCanvas(4, 4, &g), n := 0, text := MNSEdit.Value, x0 := RLTSide + 40 - MNSBox.off, was := 0
    loop StrLen(text) {
        w := RLTextWidth(g, SubStr(text, 1, A_Index), 12) - 2
        if mx - x0 < (w + was) / 2
            break
        n := A_Index, was := w
    }
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    return n
}
MNSDraw(g, x, y, w, h) {
    text := MNSBox.text, pos(n) => RLTextWidth(g, SubStr(text, 1, n), 12) - 2
    a := MNSBox.a ? pos(MNSBox.a) : 2, b := MNSBox.b ? pos(MNSBox.b) : 2
    MNSBox.off := Max(0, b - w + 6)
    x -= MNSBox.off
    DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", x + MNSBox.off, "int", y, "int", w, "int", h, "int", 0)
    if MNSBox.a != MNSBox.b
        RLChamfer(g, Round(x + a), y + 6, Round(b - a), h - 12, 0, 0xFFE6AB71)
    RLText(g, text, x, y, 4000, h, 12, RL.ink, 0)
    if MNSBox.lit && MNSBox.a = MNSBox.b
        RLChamfer(g, Round(x + b), y + 7, 1, h - 14, 0, RL.ink)
    DllCall("gdiplus\GdipResetClip", "ptr", g)
}
MNSearch(text) {
    global RLTSearch := Trim(text) = "" ? "" : LTrim(text)
    MNSBox.t := A_TickCount
    RLTScroll["SEARCH"] := 0, RLTScrollGoal["SEARCH"] := 0
    SetTimer RLTP(RLTRenderMenu), -30
}
MNSearchShut() {
    SetTimer RLTP(MNSearchWatch), 0
    MNSGui.Hide()
    if MNSBox.on {
        MNSBox.on := false
        if RLTMenuOpen()
            SetTimer RLTP(RLTRenderMenu), -1
    }
}
MNSearchWatch() {
    if !MNSBox.on || !RLTMenuOpen() || !WinActive("ahk_id " MNSGui.Hwnd) && A_TickCount - MNSBox.since > 400
        return MNSearchShut()
    a := Buffer(4, 0), b := Buffer(4, 0), SendMessage(0xB0, a, b, MNSEdit)
    MNSBox.text := MNSEdit.Value, MNSBox.a := NumGet(a, "uint"), MNSBox.b := NumGet(b, "uint")
    if (now := MNSBox.text "|" MNSBox.a "|" MNSBox.b) != MNSBox.at
        MNSBox.at := now, MNSBox.t := A_TickCount
    MNSBox.lit := !Mod((A_TickCount - MNSBox.t) // 530, 2)
    if now MNSBox.lit != MNSBox.seen
        MNSBox.seen := now MNSBox.lit, RLTRenderMenu()
}
