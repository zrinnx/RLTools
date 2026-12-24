#Include %A_LineFile%\..\SlotLogic.ahk
#Include %A_LineFile%\..\ShapeMatch.ahk
#Include %A_LineFile%\..\BarEdit.ahk
#Include %A_LineFile%\..\Watch.ahk
#Include %A_LineFile%\..\Learn.ahk

global SWDir := RegExReplace(A_LineFile, "\\[^\\]+$")
global SWSpells := SPLoad(SWDir "\spells.ini")
global SWEnabled := IniRead(RLTINI, "SpellWatch", "On", 1) = 1
SWTrimAllTaught()
global SWTaught := SWLoadTaught()
global SWCur := "", SWSlot := 0, SWNextLook := 0
global SWSelId := ""
global SWSeenAt := 0, SWLookMs := 0
global SWKeyAt := 0
global SWKeySel := 0
global SWNewPic := SWDir "\taught\_new.png"
DirCreate SWDir "\taught\potions"
global SWPotionPics := SWLoadPotions(), SWPotionSel := ""
global SWSpeed := Integer(IniRead(RLTINI, "SpellWatch", "Speed", IniRead(RLTINI, "SpellWatch", "High", 0)))
SWSpeed := SWSpeed >= 0 && SWSpeed <= 2 ? SWSpeed : 0
global SWHigh := SWSpeed >= 1
SWGetSpeed() => SWSpeed
SWSetSpeed(n) {
    global SWSpeed := Mod(n, 3), SWHigh := SWSpeed >= 1, SWNextLook := 0
    IniWrite SWSpeed, RLTINI, "SpellWatch", "Speed"
    SWRunSync()
}
global SWRunFile := SWDir "\SpellWatchRun.ahk", SWRun := {hwnd: 0, sent: "", at: 0}
if !(A_Args.Length && A_Args[1] = "--preview") {
    OnMessage(0x8051, RLTP(SWRunHello)), OnMessage(0x4A, RLTP(SWRunTake))
    RLTRun("SpellWatch", SWTick, 100, SWNeeded, true)
}
SWKeysInit()

SWKeysInit() {
    RLTRunKeys("SpellWatch keys", RLTHIAct, ["~1", "~2", "~3", "~4", "~5", "~6", "~7", "~8", "~9", "~0", "~-", "~="], SWKeyPressed, SWNeeded)
}
SWNeeded() => MOEnabled || CDEnabled || IsSet(SLEnabled) && SLEnabled || IsSet(STT) && (STT.on || STOpen()) || IsSet(BFEnabled) && BFEnabled || IsSet(ACEnabled) && ACEnabled && ACListsOn()
SWKeyPressed(hk) {
    global SWKeySel, SWKeyAt
    if SWEnabled && A_TickCount - SWKeyAt > 450 && !SWInvOpen()
        SWKeySel := SWSelId = "" ? 0 : SWSlot
    SWKeySel := SWKeyNext(SWKeySel, SWKeySlot(SubStr(hk, 2))), SWKeyAt := A_TickCount
    if SWRun.hwnd
        DllCall("PostMessage", "ptr", SWRun.hwnd, "uint", 0x8052, "ptr", SWRunPaused() | 2, "ptr", SWSpeed)
    if ACHwnd && ACListsOn()
        SetTimer RLTP(ACSeenAgain), -400
    try CDPotionKeyPressed()
}

SWOn() => SWEnabled
SWGetOn() => SWEnabled
SWSetOn(on) {
    global SWEnabled := on, SWCur := "", SWKeySel := 0, SWSelId := "", SWPotionSel := ""
    IniWrite on ? 1 : 0, RLTINI, "SpellWatch", "On"
    SWRunSync()
}

SWSpellInfo(name) => name = "" || !SWSpells.Has(StrLower(name)) ? ""
    : {name: name, sp: SWSpells[StrLower(name)], hasSnap: SWTaught.Has(name) && SWTaught[name] && SWSnapHave(name)}
SWRecognise(r) => SWSpellInfo(SWRecogniseName(r))
SWTimingText() {
    static seen := -1, lag := 0
    if !SWEnabled || !SWSeenAt
        return ""
    if SWSeenAt != seen
        seen := SWSeenAt, lag := Max(0, A_TickCount - SWSeenAt)
    return " · seen in " SWLookMs " ms, shown " lag " ms later"
}
SWChanged() {
    global SWNextLook := 0
    SWSeen.Clear(), SWQuickAt.Clear(), SWLearned.Length := 0, SWIniText(true)
    if IsObject(SWCur)
        global SWCur := SWSpellInfo(SWCur.name)
    if SWRun.hwnd
        DllCall("PostMessage", "ptr", SWRun.hwnd, "uint", 0x8054, "ptr", 0, "ptr", 0)
}

SWSelected() => SWCur
SWSnapHave(name) => SWClassSnap(name) || (s := PRSnaps()) != "-" && PRSnapOn(s, name)
SWClassSnap(name) => SWSpells.Has(k := StrLower(name)) && SWSpells[k].cls && IsObject(SWSpells[k].snap)
SWCurSlot() => SWSelId
SWWhere() => SubStr(SWSelId, 1, 1) = "i" ? "the inventory" : "slot " SWSlot
SWInvOpen() => SubStr(SWSelId, 1, 1) = "i"
SWInvAreaNow() {
    hb := SWBox("Hotbar")
    return IsObject(hb) ? SWInvArea(hb) : ""
}
SWSelectedIsPotion() => SWPotionSel != ""
SWSelectedPotion() => SWPotionSel


SWManaBarAt(cw, ch) {
    b := RLTBoxFromIni(SWIniText(), "ManaBar", cw, ch, "manabar")
    if !IsObject(b)
        return RLTManaBarRule(ch)
    if RegExMatch(SWIniText(), "m)^ManaBarXW=(-?\d+),(\d+)", &m)
        b.x := Integer(m[1]), b.w := Integer(m[2])
    return b
}

SWSaveBox(prefix, x, y, w, h) {
    if !SWClient(&cx, &cy, &cw, &ch)
        return false
    IniWrite (x - cx) "," (y - cy) "," w "," h, RLTINI, "SpellWatch", prefix "_" cw "x" ch
    if prefix = "ManaBar"
        IniWrite (x - cx) "," w, RLTINI, "SpellWatch", "ManaBarXW"
    SWChanged()
    return true
}

SWHotbarAsk() {
    PSMouse &mx, &my
    RLTDropdown(["FIND IT (AUTOMATIC)", "BOX IT BY HAND"], mx, my, 220, (it) => InStr(it, "FIND") ? SWFindHotbar() : (SWPicker.Hide(), SWSetupHotbar()))
}
SWFindHotbar() {
    if !SWClient(&cx, &cy, &cw, &ch)
        return SWSaved(false, "", 0, 0)
    b := RLTHotbarRule(cw, ch)
    SWSaved(SWSaveBox("Hotbar", cx + b.x, cy + b.y, b.w, b.h), "Hotbar found and saved for " cw "x" ch ".", cx + b.x, cy + b.y - 40)
}
SWSetupHotbar() => RLTPickBox("Hotbar: box all 12 slots, from slot 1's left edge to slot 12's right edge"
    , (x, y, w, h) => SWSaved(SWSaveBox("Hotbar", x, y, w, h), "Hotbar set up.", x, y + h))

SWSaved(ok, msg, x, y) {
    ToolTip ok ? msg : "Roblox isn't open. Try again from CUSTOMIZE.", x, y + 8
    SetTimer () => ToolTip(), -2500
    try MORenderPanel()
}

SWTick() {
    global SWCur, SWSlot, SWNextLook, SWPotionSel, SWSelId
    if !SWNeeded()
        global SWKeySel := 0
    if !SWNeeded() || SWRunPaused() {
        SWCur := "", SWSlot := 0, SWPotionSel := "", SWSelId := ""
        return SWRunSync()
    }
    if SWEnabled
        return SWRunSync()
    SWRunSync()
    hb := SWBox("Hotbar")
    if !IsObject(hb)
        return (SWCur := "", SWSelId := "")
    rects := SWSlotRects(hb.x, hb.y, hb.w, hb.h)
    if SWKeySel != SWSlot || A_TickCount >= SWNextLook
        SWSlot := SWKeySel, SWNextLook := A_TickCount + 1000, SWCur := SWKeySel ? SWRecognise(rects[SWKeySel]) : ""
        , SWPotionSel := SWKeySel && SWCur = "" ? SWIsPotion(rects[SWKeySel]) : "", SWSelId := SWKeySel ? SWKeySel "" : ""
}
SWDrawNow() => DMTick()
SWRunPaused() => SABusy() || !RLTOverlayNow || !SWTaught.Count && !SWPotionPics.Count ? 1 : 0

SWRunSync() {
    if SWRun.hwnd && !DllCall("IsWindow", "ptr", SWRun.hwnd)
        SWRun.hwnd := 0
    if !SWEnabled || !SWNeeded() {
        if SWRun.hwnd
            DllCall("PostMessage", "ptr", SWRun.hwnd, "uint", 0x8053, "ptr", 0, "ptr", 0), SWRun.hwnd := 0
        return
    }
    if !SWRun.hwnd {
        if A_TickCount - SWRun.at > 5000 || !SWRun.at {
            SWRun.at := A_TickCount
            try Run '"' RLTAhk("Spell Watch") '" "' SWRunFile '" ' A_ScriptHwnd ' "' RLTINI '"'
        }
        return
    }
    st := SWRunPaused() "|" SWSpeed
    if st != SWRun.sent
        SWRun.sent := st, DllCall("PostMessage", "ptr", SWRun.hwnd, "uint", 0x8052, "ptr", SWRunPaused(), "ptr", SWSpeed)
}
SWRunHello(wParam, *) {
    SWRun.hwnd := wParam, SWRun.sent := ""
    DllCall("PostMessage", "ptr", wParam, "uint", 0x8054, "ptr", 0, "ptr", 0)
    SetTimer RLTP(SWRunSync), -1
    return 0
}
SWRunTake(wParam, lParam, *) {
    global SWCur, SWSlot, SWPotionSel, SWSelId, SWSeenAt, SWLookMs
    if NumGet(lParam, 0, "uptr") != 0x5357 || wParam != SWRun.hwnd
        return
    text := StrGet(NumGet(lParam, A_PtrSize * 2, "ptr"), "UTF-16")
    if !SWEnabled || SWRunPaused()
        return true
    f := StrSplit(text, "|")
    if f.Length < 6 || f[1] = ""
        SWCur := "", SWSlot := 0, SWPotionSel := "", SWSelId := ""
    else
        SWSelId := f[1], SWSlot := Integer(f[2]), SWCur := SWSpellInfo(f[3]), SWPotionSel := f[4]
    try {
        if f.Length >= 10 && SubStr(f[1], 1, 1) = "i"
            SetTimer(ACSeenInv.Bind(f[1], f[3] != "" ? f[3] : f[4], [Integer(f[7]), Integer(f[8]), Integer(f[9]), Integer(f[10])]), -1)
        else
            ACSeenSlot(f.Length >= 6 && f[1] != "" ? SWSlot : 0)
    }
    SetTimer RLTP(SWDrawNow), -1
    if f.Length >= 6
        SWSeenAt := Integer(f[5]), SWLookMs := Integer(f[6])
    return true
}

SWTrimPic(file, keepDir := "") {
    bmp := 0, w := 0, h := 0, cut := 0
    if DllCall("gdiplus\GdipCreateBitmapFromFile", "wstr", file, "ptr*", &bmp) || !bmp
        return
    DllCall("gdiplus\GdipGetImageWidth", "ptr", bmp, "uint*", &w)
    DllCall("gdiplus\GdipGetImageHeight", "ptr", bmp, "uint*", &h)
    if IsObject(cr := SWCropRows(h))
        DllCall("gdiplus\GdipCloneBitmapAreaI", "int", 0, "int", cr.top, "int", w, "int", cr.h, "int", 0x26200A
            , "ptr", bmp, "ptr*", &cut)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    if !cut
        return
    if keepDir != "" {
        DirCreate keepDir
        try FileCopy file, keepDir "\" RegExReplace(file, "^.*\\"), 0
    }
    clsid := Buffer(16)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    DllCall("gdiplus\GdipSaveImageToFile", "ptr", cut, "wstr", file, "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", cut)
}

SWTrimAllTaught() {
    for sub in ["", "\potions"]
        loop files SWDir "\taught" sub "\*.png"
            if A_LoopFileName != "_new.png"
                SWTrimPic(A_LoopFileFullPath, SWDir "\taught\_before-crop" sub)
}

global SWTeachName := "", SWTeachKind := "spell"
SWTeach() => SWPickerOpen("spell")
SWTeachPotions() => SWPickerOpen("potion")

global SWPickPin := IniRead(RLTINI, "SpellWatch", "PickerStayOpen", 0) = 1, SWPinPos := ""
SWTeachStart(name, kind := "spell") {
    global SWTeachName := name, SWTeachKind := kind, SWPinPos
    WinGetPos &px, &py, , , SWPicker
    SWPinPos := {x: px, y: py}
    SWPicker.Hide()
    if SWPickPin
        SetTimer RLTP(SWPinWatch), 200
    RLTPickBox("Teaching " name ". FIRST SELECT IT: press its hotbar key so its slot turns CREAM.`n"
        . "Then box that cream slot. (A slot that isn't cream can't be taught.)", SWTeachBoxed)
}

SWPinWatch() {
    global SWPickFrame
    if RLTPickPrompt != ""
        return
    SetTimer RLTP(SWPinWatch), 0
    if !SWPickPin || !IsObject(SWPinPos) || DllCall("IsWindowVisible", "ptr", SWPicker.Hwnd)
        return
    SWPickFrame := 4
    SWPickerResize(SWPinPos.x, SWPinPos.y)
}

SWTeachBoxed(x, y, w, h) {
    again := SWTeachKind = "potion" ? "POTIONS" : "TEACH SPELL"
    if !SWBoxIsCream(x, y, w, h) {
        ToolTip "That slot isn't selected (it isn't cream).`nPress its hotbar key first so its slot turns "
            . "CREAM, then " again " again.", x, y - 50
        SetTimer () => ToolTip(), -5000
        return
    }
    IsInk(c) => !(Abs((c >> 16) - 0xFF) <= 24 && Abs(((c >> 8) & 0xFF) - 0xF8) <= 24 && Abs((c & 0xFF) - 0xEE) <= 24)
        && !(Abs((c >> 16) - 0xD2) <= 16 && Abs(((c >> 8) & 0xFF) - 0xCC) <= 16 && Abs((c & 0xFF) - 0xC4) <= 16)
    keepAll(r, g, b) => true
    ToolTip(), Sleep(30)
    gr := RLTGrab(x, y, w, h)
    cb := SWCreamBox(gr.w, gr.h, (px, py) => RLTGrabPix(gr, px, py))
    if !IsObject(cb)
        cb := {x: 4, y: h * 3 // 10, w: w - 8, h: h - h * 3 // 10 - 4}
    ix := x + cb.x, iy := y + cb.y, iw := cb.w, ih := cb.h
    ink := 0
    loop ih {
        py := cb.y + A_Index - 1
        loop iw
            ink += IsInk(RLTGrabPix(gr, cb.x + A_Index - 1, py))
    }
    if SWTeachName = "" || iw < 12 || ih < 8 || !SWHasInk(ink) || !RLTSaveMask(ix, iy, iw, ih, SWNewPic, keepAll) {
        ToolTip "Not enough of a picture in that box (is the slot empty?). Try again from " again ".", x, y + h + 8
        SetTimer () => ToolTip(), -2500
        return
    }
    if SWTeachKind = "potion"
        SWPotionSave(SWTeachName)
    else
        SWTeachSave(SWTeachName, IsObject(SWSpells[StrLower(SWTeachName)].snap))
    ToolTip SWTeachName " taught.", x, y + h + 8
    SetTimer () => ToolTip(), -2500
}

SWBoxIsCream(x, y, w, h) {
    gr := RLTGrab(x, y, w, h), pts := []
    loop 6 {
        px := Min(gr.w - 1, Round(w * A_Index / 7))
        loop 6
            pts.Push(RLTGrabPix(gr, px, Min(gr.h - 1, Round(h * A_Index / 7))))
    }
    return SWCreamShare(pts) >= 0.25
}

SWTeachSave(name, hasSnap) {
    if !FileExist(SWNewPic)
        return
    FileMove SWNewPic, SWDir "\taught\" name ".png", 1
    SWTrimPic(SWDir "\taught\" name ".png")
    IniWrite hasSnap ? 1 : 0, RLTINI, "SpellWatch", "Taught_" name
    SWTaught[name] := hasSnap
    SWChanged()
    try MORenderPanel()
}

SWForget(name) {
    try FileDelete SWDir "\taught\" name ".png"
    try IniDelete RLTINI, "SpellWatch", "Taught_" name
    if SWTaught.Has(name)
        SWTaught.Delete(name)
    global SWCur := ""
    SWChanged()
    try MORenderPanel()
}

SWPotionNames() {
    seen := Map()
    seen.CaseSense := "Off"
    try for nm in StrSplit(IniRead(SWDir "\..\SubclassAutomation\recipes.ini"), "`n")
        if nm != "---"
            seen[nm] := nm
    for nm in SWPotionPics
        if !seen.Has(nm)
            seen[nm] := nm
    list := ""
    for k, nm in seen
        list .= nm "`n"
    return StrSplit(Sort(RTrim(list, "`n"), "CL"), "`n")
}

SWPotionSave(name) {
    if !FileExist(SWNewPic)
        return
    if SWPotionPics.Has(name)
        for old in SWPotionPics[name]
            try FileDelete old
    FileMove SWNewPic, SWDir "\taught\potions\" name ".png", 1
    SWTrimPic(SWDir "\taught\potions\" name ".png")
    global SWPotionPics := SWLoadPotions()
    SWChanged()
}

SWForgetPotion(name) {
    if SWPotionPics.Has(name)
        for f in SWPotionPics[name]
            try FileDelete f
    global SWPotionPics := SWLoadPotions(), SWPotionSel := ""
    SWChanged()
}

global SWPickMode := "spell", SWPickTab := "regular", SWPW := 538, SWPH := 300, SWPZones := Map(), SWPickFrame := 4
global SWSideW := 84
global SWPicker := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale", "Teach")
SWPicker.BackColor := "2A1F14"
SWPicker.MarginX := 0, SWPicker.MarginY := 0
global SWPickerPic := SWPicker.AddPicture("x0 y0 w" (SWPW + SWSideW) " h" SWPH " +0xE")
OnMessage(0x201, RLTP(PSMsg(SWPickerClick)))
OnMessage(0x204, RLTP(PSMsg(SWPickerRClick)))

SWPickerItems() {
    items := []
    if SWPickMode = "spell" {
        for key, sp in SWSpells
            items.Push({zone: "sp:" sp.name, label: sp.name, taught: SWTaught.Has(sp.name), group: sp.group})
    } else {
        for nm in SWPotionNames()
            items.Push({zone: "po:" nm, label: nm, taught: SWPotionPics.Has(nm), group: ""})
    }
    return items
}

SWPickerLayout() {
    lay := {items: [], heads: [], lines: []}
    y := 48 + SWPickTop()
    sections := SWPickMode != "spell" ? [["", ""]]
        : SWPickTab = "event" ? [["feed", "FEED SPELLS"], ["event", "OTHER"]] : [[SWPickTab, ""]]
    all := SWPickerItems()
    for si, sec in sections {
        if si > 1
            lay.lines.Push(y + 2), y += 10
        if sec[2] != ""
            lay.heads.Push({text: sec[2], y: y}), y += 24
        n := 0
        for it in all
            if SWPickMode != "spell" || it.group = sec[1] {
                it.x := 16 + Mod(n, 4) * 128, it.y := y + (n // 4) * 34
                lay.items.Push(it), n++
            }
        y += Ceil(n / 4) * 34 + (n = 0 ? 4 : 0)
    }
    lay.h := Max(y + 34, SWPickTop() + 56 + 60 + 8)
    return lay
}

SWPickerOpen(mode := "spell") {
    global SWPickFrame := 1, SWPickMode := mode
    MouseGetPos &mx, &my
    MonitorGetWorkArea(MonitorUnder(mx, my), &l, &t, &r, &b)
    SWPickerResize(l + (r - l - PSN(SWPW, mx, my)) // 2, t + (b - t - PSN(SWPickerLayout().h, mx, my)) // 2)
    SetTimer RLTP(SWPickerAnim), 70
}

SWPickTop() => SWPickMode = "spell" ? 34 : 0
SWPickTabs() => [["regular", "REGULAR", 16, 118], ["mage", "MAGE", 138, 96], ["event", "EVENT", 238, 96]]

SWPickerResize(x := "", y := "") {
    global SWPH := SWPickerLayout().h
    if x = ""
        WinGetPos &x, &y, , , SWPicker
    SWPickerPic.Move(0, 0, SWPW + SWSideW, SWPH)
    SWPicker.Show("x" x " y" y " w" (SWPW + SWSideW) " h" SWPH)
    RLTFront(SWPicker)
    top := SWPickTop(), rgn := RLRgn(0, top, SWPW, SWPH - top), parts := [RLRgn(SWPW - 6, top + 56, SWSideW + 6, 60)]
    if top
        for tb in SWPickTabs()
            parts.Push(RLRgn(tb[3], 0, tb[4], top + 6))
    for part in parts {
        DllCall("CombineRgn", "ptr", rgn, "ptr", rgn, "ptr", part, "int", 2)
        DllCall("DeleteObject", "ptr", part)
    }
    PSRgn(SWPicker.Hwnd, rgn)
    SWRenderPicker()
}

SWPickerAnim() {
    global SWPickFrame
    if SWPickFrame >= 4 || !DllCall("IsWindowVisible", "ptr", SWPicker.Hwnd)
        return SetTimer(RLTP(SWPickerAnim), 0)
    SWPickFrame++
    SWRenderPicker()
}

SWRenderPicker() {
    global SWPZones := Map()
    lay := SWPickerLayout()
    bmp := RLTCanvas(SWPW + SWSideW, SWPH, &g, , SWPickerPic)
    top := SWPickTop()
    SWPZones["hotbar"] := [SWPW, top + 56, SWSideW, 60]
    RLBox(g, SWPW - 6, top + 56, SWSideW + 6, 60, IsObject(SWBox("Hotbar")) ? "selected" : "normal")
    RLText(g, IsObject(SWBox("Hotbar")) ? "HOTBAR`nSET ✓" : "SET UP`nHOTBAR", SWPW, top + 56, SWSideW - 4, 60, 12, RL.ink)
    if top
        for tb in SWPickTabs() {
            SWPZones["tab:" tb[1]] := [tb[3], 0, tb[4], top]
            RLBox(g, tb[3], 0, tb[4], top + 6, "normal")
            RLText(g, tb[2], tb[3], 0, tb[4], top, 13, RL.ink)
        }
    RLFrame(g, 0, top, SWPW, SWPH - top)
    if top
        for tb in SWPickTabs()
            if SWPickTab = tb[1] {
                RLBox(g, tb[3], 0, tb[4], top + 4, "selected")
                RLChamfer(g, tb[3] + 3, top - 1, tb[4] - 6, 6, 0, RL.selFill)
                RLText(g, tb[2], tb[3], 0, tb[4], top, 13, RL.ink)
            }
    SWPZones["close"] := [SWPW - 40, top + 12, 26, 26]
    SWPZones["pin"] := [SWPW - 150, top + 12, 102, 26]
    RLBox(g, SWPW - 150, top + 12, 102, 26, SWPickPin ? "selected" : "normal")
    RLText(g, (SWPickPin ? "✓ " : "") "STAY OPEN", SWPW - 150, top + 12, 102, 26, 11, RL.ink)
    RLText(g, "✕", SWPW - 40, top + 12, 26, 26, 16, RL.gold)
    RLText(g, SWPickMode = "spell" ? "WHICH SPELL IS IT?" : "WHICH POTION IS IT?", 18, top + 12, 360, 26, 18, RL.gold, 0)
    for hd in lay.heads
        RLText(g, hd.text, 18, hd.y, 300, 22, 13, RL.gold, 0)
    for ly in lay.lines
        RLChamfer(g, 16, ly, SWPW - 32, 2, 0, RL.copper)
    for it in lay.items {
        SWPZones[it.zone] := [it.x, it.y, 122, 28]
        RLBox(g, it.x, it.y, 122, 28, it.taught ? "selected" : "normal")
        RLText(g, it.label, it.x + 2, it.y, it.taught ? 98 : 118, 28, 11, RL.ink)
        if it.taught
            SICheck(g, it.x + 100, it.y + 6, 1, SWPickFrame)
    }
    RLText(g, SWPickMode = "spell" ? "Click one, then box its CREAM (selected) slot. ✓ = taught: click to teach again, right-click to forget."
        : "Click one, then box its CREAM (selected) slot. ✓ = taught: click to teach again, right-click to forget."
        , 16, SWPH - 32, SWPW - 32, 20, 11, 0xFFC9B79C, 0)
    RLTShow(bmp, g, SWPickerPic)
}

SWRangeText(r) => IsObject(r) ? r[1] "–" r[2] " %" : "none"

SWPickerZoneAt() {
    PSMouse &mx, &my
    WinGetPos &px, &py, , , SWPicker
    for k, r in SWPZones
        if mx - px >= r[1] && mx - px < r[1] + r[3] && my - py >= r[2] && my - py < r[2] + r[4]
            return k
    return ""
}

SWPickerClick(wParam, lParam, msg, hwnd) {
    if hwnd != SWPicker.Hwnd && hwnd != SWPickerPic.Hwnd
        return
    if (k := SWPickerZoneAt()) != "" {
        SetTimer(SWPickerZone.Bind(k), -1)
        return 0
    }
    PostMessage 0xA1, 2, , , SWPicker
    return 0
}

SWPickerRClick(wParam, lParam, msg, hwnd) {
    if hwnd != SWPicker.Hwnd && hwnd != SWPickerPic.Hwnd
        return
    k := SWPickerZoneAt(), nm := SubStr(k, 4)
    if SubStr(k, 1, 3) = "sp:" && SWTaught.Has(nm)
        SWForget(nm), SWRenderPicker()
    else if SubStr(k, 1, 3) = "po:" && SWPotionPics.Has(nm)
        SWForgetPotion(nm), SWRenderPicker()
    return 0
}

SWPickerZone(z) {
    if z = "close"
        return SWPicker.Hide()
    if z = "pin" {
        global SWPickPin := !SWPickPin
        IniWrite SWPickPin ? 1 : 0, RLTINI, "SpellWatch", "PickerStayOpen"
        return SWRenderPicker()
    }
    if SubStr(z, 1, 3) = "sp:"
        SWTeachStart(SubStr(z, 4))
    else if SubStr(z, 1, 3) = "po:"
        SWTeachStart(SubStr(z, 4), "potion")
    else if z = "hotbar"
        SWHotbarAsk()
    else if SubStr(z, 1, 4) = "tab:" {
        global SWPickTab := SubStr(z, 5), SWPickFrame := 1
        SWPickerResize()
        SetTimer RLTP(SWPickerAnim), 70
    }
}
