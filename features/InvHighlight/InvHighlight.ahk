; ============================================================================
;  Inventory Highlighting  -  a GUI-tab feature of RLTools (RLTools.ahk includes this file). User's design,
;  2026-12-04: teach items (box one in the open inventory, name it); RLTools looks for each taught item's
;  picture in the inventory and draws a frame round every copy, in that item's colour, with an optional
;  see-through fill in the same colour.
;    Panel (OPEN on its row): ADD ITEM (name it, then box it), and per item: its colour, FILL, ON / OFF, TEACH
;    again, ✕ (forget it).
;    Where it looks: the inventory's area above the hotbar (Spell Watch's HOTBAR box), else the whole window.
;    The frames' window is left out of screen copies (SetWindowDisplayAffinity), so a fill never hides an item
;    from the next search; it also doesn't show in screenshots or recordings.
;  2026-12-04 (user: "it sucks right now"): teaching keeps only the item's NAME from the card (the tan / cream is
;  see-through, the scene round the card is gone), and remembers where the card's own frame is; the highlight is a
;  frame drawn just OUTSIDE the card's frame in the same style (dark / colour / dark, knots on the corners and sides).
;  Pictures taught before that are converted once at start (IHMigrate). IHCardParts (InvHighlightLogic) finds the parts.
;  Settings: [InvHighlight] Item<n>=name|colour|fill|on|frame. Pictures: features\InvHighlight\items\<name>.png.
; ============================================================================
#Include %A_LineFile%\..\InvHighlightLogic.ahk
#Include %A_LineFile%\..\InvHighlightLook.ahk

global IHDir := RegExReplace(A_LineFile, "\\[^\\]+$") "\items"
global IHEnabled := IniRead(RLTINI, "Features", "InvHighlight", 0) = 1
global IHItems := IHLoad()
for it in IHItems
    if !IsObject(it.frame)
        IHMigrate(it)
global IHLast := ""
global IHW := 420, IHH := 200, IHZones := Map()
global IHPanel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Inventory Highlighting")
IHPanel.BackColor := "2A1F14", IHPanel.MarginX := 0, IHPanel.MarginY := 0
global IHPic := IHPanel.AddPicture("x0 y0 w" IHW " h600 +0xE")
OnMessage(0x201, RLTP(IHClick))
; the looking and drawing is InvHighlightRun.ahk, a small program of its own (2026-12-10, why: see there): this file starts
; it, tells it when to keep still and when the items change (IHSave), and passes on the inventory key
global IHRunFile := RegExReplace(A_LineFile, "\\[^\\]+$") "\InvHighlightRun.ahk", IHRun := {hwnd: 0, sent: "", at: 0}
if !(A_Args.Length && A_Args[1] = "--preview") {
    OnMessage(0x8061, RLTP(IHRunHello))
    SetTimer RLTP(IHRunSync), 200
}
; the inventory key (`, vkC0) shows / hides it at once (user, 2026-12-04: it took half a second each way). I1: it
; also hears a ` sent by another script or a rebind (another AutoHotkey script's keys come in at level 0).
HotIf IHKeyHI
Hotkey "~*vkC0", IHInvKey, "I1"
HotIf
IHKeyHI(*) => IHEnabled && RLTRobloxActive()
IHInvKey(*) => IHRun.hwnd && DllCall("PostMessage", "ptr", IHRun.hwnd, "uint", 0x8065, "ptr", 0, "ptr", 0)
IHRunPaused() => SABusy() || !IHEnabled || !RLTOverlayNow || !IHItems.Length ? 1 : 0
IHRunSync() {
    if IHRun.hwnd && !DllCall("IsWindow", "ptr", IHRun.hwnd)
        IHRun.hwnd := 0
    if !IHEnabled {
        if IHRun.hwnd
            DllCall("PostMessage", "ptr", IHRun.hwnd, "uint", 0x8063, "ptr", 0, "ptr", 0), IHRun.hwnd := 0
        return
    }
    if !IHRun.hwnd {
        if A_TickCount - IHRun.at > 5000 || !IHRun.at {
            IHRun.at := A_TickCount
            try Run '"' A_AhkPath '" "' IHRunFile '" ' A_ScriptHwnd ' "' RLTINI '"'
        }
        return
    }
    if (st := IHRunPaused()) "" != IHRun.sent
        IHRun.sent := st "", DllCall("PostMessage", "ptr", IHRun.hwnd, "uint", 0x8062, "ptr", st, "ptr", 0)
}
IHRunHello(wParam, *) {
    IHRun.hwnd := wParam, IHRun.sent := ""
    SetTimer RLTP(IHRunSync), -1
    return 0
}

IHLoad() {
    try return IHParse(IniRead(RLTINI, "InvHighlight"))
    return []
}
IHSave() {
    try IniDelete RLTINI, "InvHighlight"
    if IHItems.Length
        IniWrite IHIniText(IHItems), RLTINI, "InvHighlight"
    if IHRun.hwnd                                    ; the looking program reads them again
        DllCall("PostMessage", "ptr", IHRun.hwnd, "uint", 0x8064, "ptr", 0, "ptr", 0)
}

IHIsOn() => IHEnabled
IHOn() {
    global IHEnabled := true, IHLast := ""
    SetTimer RLTP(IHRunSync), -1
}
IHOff() {
    global IHEnabled := false
    IHPanel.Hide()
    SetTimer RLTP(IHRunSync), -1
}
IHView(show) {
    global IHLast := ""
    SetTimer RLTP(IHRunSync), -1
}
IHExtras() => [{zone: "x:InvHighlight:open", label: "OPEN"}]
IHExtra(action) {
    if action = "open"
        IHOpen()
}
IHBlurb() => IHItems.Length ? IHItems.Length " item" (IHItems.Length = 1 ? "" : "s") " taught" : "Teach items to frame them in the inventory."

; ---- looking

; a picture taught before 2026-12-04 (the whole boxed card): cut down to the name, and its frame remembered
IHMigrate(it) {
    file := IHFile(it.name)
    if !FileExist(file) || !(src := RLTLoadImage(file))
        return
    cp := IHCardParts(RLTBitmapPixels(src))
    if IsObject(cp) && !FileExist(IHCardFile(it.name))
        try FileCopy file, IHCardFile(it.name)       ; (the old picture was the whole card)
    if IsObject(cp) && IHWriteName(src, cp.text, file)
        it.frame := {x: cp.frame.x - cp.text.x, y: cp.frame.y - cp.text.y, w: cp.frame.w, h: cp.frame.h}, IHSave()
    DllCall("gdiplus\GdipDisposeImage", "ptr", src)
}

; the name's rect t of picture src into file: the card's tan / cream and the frame see-through (magenta)
IHWriteName(src, t, file) {
    crop := 0
    DllCall("gdiplus\GdipCloneBitmapAreaI", "int", t.x, "int", t.y, "int", t.w, "int", t.h, "int", 0x26200A, "ptr", src, "ptr*", &crop)
    if !crop
        return false
    loop t.h {
        yy := A_Index - 1
        loop t.w {
            c := 0, xx := A_Index - 1
            DllCall("gdiplus\GdipBitmapGetPixel", "ptr", crop, "int", xx, "int", yy, "uint*", &c)
            if IHCardBg(c & 0xFFFFFF) || IHFrameish(c & 0xFFFFFF)
                DllCall("gdiplus\GdipBitmapSetPixel", "ptr", crop, "int", xx, "int", yy, "uint", 0xFFFF00FF)
        }
    }
    clsid := Buffer(16)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    ok := !DllCall("gdiplus\GdipSaveImageToFile", "ptr", crop, "wstr", file, "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", crop)
    return ok
}

; ---- teaching
IHAdd() => RLTAsk("Name the item", "", IHNamed)
IHNamed(text) {
    nm := IHSafeName(text)
    if nm = ""
        return IHTip("That name can't be used.")
    for it in IHItems
        if it.name = nm
            return IHTeach(nm)                       ; already there: teach it again
    IHTeach(nm, true)
}

IHTeach(name, isNew := false) {
    IHPanel.Hide()
    RLTPickBox("Inventory Highlighting: open your inventory, press F1, then box the whole " name " card (its frame too)"
        , IHBoxed.Bind(name, isNew))
}

IHBoxed(name, isNew, x, y, w, h) {
    DirCreate IHDir
    cp := w >= 20 && h >= 20 ? IHCardParts(RLTGrab(x, y, w, h)) : ""
    if !IsObject(cp) {
        IHTip("Box one whole inventory card: its frame and its name. Try again from ADD ITEM / TEACH.")
        return IHOpen()
    }
    if !(src := CaptureBitmap(x, y, w, h)) || !IHWriteName(src, cp.text, IHFile(name)) {
        IHTip("Couldn't save it. Try again.")
        return IHOpen()
    }
    clsid := Buffer(16)                              ; the whole card too: the highlight's shape is made from it
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    DllCall("gdiplus\GdipSaveImageToFile", "ptr", src, "wstr", IHCardFile(name), "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", src)
    fr := {x: cp.frame.x - cp.text.x, y: cp.frame.y - cp.text.y, w: cp.frame.w, h: cp.frame.h}
    if isNew
        IHItems.Push({name: name, color: 0xFFFFDD55, fill: false, on: true, frame: fr})
    else
        for it in IHItems
            if it.name = name
                it.frame := fr
    IHSave()
    global IHLast := ""
    IHTip(name " taught.")
    IHOpen()
}

IHTip(msg) {
    ToolTip msg
    SetTimer () => ToolTip(), -2500
}

; ---- the panel
IHOpen() {
    global IHH := 150 + Max(1, IHItems.Length) * 40
    if !IHEnabled
        IHOn(), IniWrite(1, RLTINI, "Features", "InvHighlight")
    if !DllCall("IsWindowVisible", "ptr", IHPanel.Hwnd) {
        WinGetPos &mx, &my, &mw, , RLTMenu
        IHPanel.Show("x" (mx + mw + 8) " y" my " w" IHW " h" IHH)
    } else
        IHPanel.Move(, , IHW, IHH)
    DllCall("SetWindowRgn", "ptr", IHPanel.Hwnd, "ptr", RLRgn(0, 0, IHW, IHH), "int", 1)
    RLTFront(IHPanel)
    IHRender()
}

IHRender() {
    global IHZones := Map()
    if !DllCall("IsWindowVisible", "ptr", IHPanel.Hwnd) && RLTPreviewFile = ""
        return
    bmp := RLTCanvas(IHW, IHH, &g)
    RLFrame(g, 0, 0, IHW, IHH)
    RLText(g, "INVENTORY HIGHLIGHTING", 18, 12, 300, 26, 18, RL.gold, 0)
    IHZones["close"] := [IHW - 40, 12, 26, 26]
    RLText(g, "✕", IHW - 40, 12, 26, 26, 16, RL.gold)
    IHZones["add"] := [20, 48, 120, 30]
    RLBox(g, 20, 48, 120, 30, "normal")
    RLText(g, "ADD ITEM", 20, 48, 120, 30, 12, RL.ink)
    RLText(g, "Name it, then box its whole card in the inventory.", 148, 48, IHW - 168, 30, 11, 0xFFC9B79C, 0)
    y := 90
    if !IHItems.Length
        RLText(g, "No items yet.", 20, y, IHW - 40, 30, 12, RL.fill, 0)
    for i, it in IHItems {
        RLBox(g, 16, y, IHW - 32, 34, it.on ? "normal" : "disabled")
        RLTextFit(g, it.name, 26, y, 150, 34, 13, it.on ? RL.ink : RL.disText, 0)
        x := 180
        IHZones["col:" i] := [x, y + 5, 26, 24], RLBox(g, x, y + 5, 26, 24, "input")
        RLChamfer(g, x + 6, y + 10, 14, 14, 0, it.color | 0xFF000000), x += 30
        for b in [["fill", it.fill ? "FILL ✓" : "FILL", 56, it.fill], ["on", it.on ? "ON" : "OFF", 44, it.on]
                , ["teach", "TEACH", 58, false], ["rm", "✕", 28, false]] {
            IHZones[b[1] ":" i] := [x, y + 5, b[3], 24]
            RLBox(g, x, y + 5, b[3], 24, b[4] ? "selected" : "normal")
            RLText(g, b[2], x, y + 5, b[3], 24, 11, RL.ink), x += b[3] + 4
        }
        y += 40
    }
    RLText(g, "Frames show while the inventory is open.", 20, IHH - 52, IHW - 40, 16, 11, 0xFFC9B79C, 0)
    RLText(g, "Not in screenshots or recordings (keeps items findable).", 20, IHH - 36, IHW - 40, 16, 11, 0xFFC9B79C, 0)
    RLTShow(bmp, g, IHPic)
}

IHClick(wParam, lParam, msg, hwnd) {
    if hwnd != IHPanel.Hwnd && hwnd != IHPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    for k, r in IHZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4] {
            SetTimer(IHZone.Bind(k), -1)
            return 0
        }
    PostMessage 0xA1, 2, , , IHPanel
    return 0
}

IHZone(z) {
    global IHLast := ""
    if z = "close"
        return IHPanel.Hide()
    if z = "add"
        return IHAdd()
    if !RegExMatch(z, "^(col|fill|on|teach|rm):(\d+)$", &m) || m[2] > IHItems.Length
        return
    it := IHItems[m[2]]
    switch m[1] {
        case "fill": it.fill := !it.fill
        case "on": it.on := !it.on
        case "teach": return IHTeach(it.name)
        case "rm":
            if MsgBox("Forget " it.name "?", "Inventory Highlighting", "YesNo Icon? 0x40000 Owner" IHPanel.Hwnd) != "Yes"
                return
            try FileDelete IHFile(it.name)
            try FileDelete IHCardFile(it.name)
            IHItems.RemoveAt(m[2])
        case "col":
            names := []
            for p in OBPalette
                names.Push(p[1])
            names.Push("PICK FROM SCREEN", "CUSTOM…")
            MouseGetPos &mx, &my
            return RLTDropdown(names, mx, my, 180, IHColorPicked.Bind(it))
    }
    IHSave()
    IHOpen()
}

IHColorPicked(it, item) {
    c := -1
    if item = "PICK FROM SCREEN"
        return OBScreenPick((v) => (it.color := v, IHSave(), IHOpen()))
    if item = "CUSTOM…" {
        IHPanel.Opt("+OwnDialogs")
        if !(c := OBAskColor(it.color))
            return
    } else
        for p in OBPalette
            if p[1] = item
                c := p[2]
    if c >= 0
        it.color := c, IHSave(), IHOpen()
}
