; ============================================================================
;  Edict Checklist  -  a feature of RLTools (RLTools.ahk includes this file). User's design, 2026-12-01.
;  OPEN on its FEATURES row opens the panel. Its top-left button (the Blademaster edict icon; dimmed and crossed
;  out when hidden) shows / hides the checklist, like Subclass Automation's eye: hidden, only the button stays.
;  No checklists yet: "Click here to create a new checklist". Otherwise tabs along the top (one per checklist; the
;  wheel scrolls them sideways), with + (new: pick Seer / Healer / Blademaster, then name it) and a trashcan
;  (delete, after asking) to their left. A checklist = rows split by lines, one per requirement (EdictLogic.ahk,
;  from the wiki); hovering one lights it up; clicking one darkens it and strikes its text through (still
;  readable). Tallies (Blademaster's 150 Uber grips, Healer's 50 force-feeds and 5 Spire sacrifices): - / + and
;  crossed off when full (click the number to type it). Under Blademaster's 150: how many accounts that still takes (ECBoost;
;  user, 2026-12-15), with your Phoenix Flowers and the "let it grip you once" trick (tally pf, x4). Healer's 15 spells: a list you open (v), numbered spells, + ADD SPELL (pick or type),
;  (COUNT was removed: user, 2026-12-01).
;  Saved in features\EdictChecklist\checklists\<id>.ini (one file per checklist; personal, not in git).
; ============================================================================
#Include %A_LineFile%\..\EdictLogic.ahk

global ECDirBase := RegExReplace(A_LineFile, "\\[^\\]+$")
global ECDir := ECDirBase "\checklists", ECIcon := ECDirBase "\blademaster.png"
global ECEnabled := IniRead(RLTINI, "Features", "EdictChecklist", 0) = 1
global ECShown := IniRead(RLTINI, "EdictChecklist", "Shown", 1) = 1
global ECW := 440, ECH := 600, ECSmall := 56, ECTop := 100
global ECWin := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Edict Checklist")
ECWin.BackColor := "2A1F14", ECWin.MarginX := 0, ECWin.MarginY := 0
global ECPic := ECWin.AddPicture("x0 y0 w" ECW " h" ECH " +0xE")
global ECZones := Map(), ECHz := "", ECLists := [], ECSel := 1, ECTabScroll := 0, ECRowScroll := 0, ECOpenSpells := false
global ECMsg := "", ECContentH := 0
OnMessage(0x201, RLTP(ECDown))
OnMessage(0x200, RLTP(ECMove))
OnMessage(0x20A, RLTP(ECWheel))
OnMessage(0x232, RLTP(ECMoved))                            ; WM_EXITSIZEMOVE: a drag of the window ended

ECIsOn() => ECEnabled
ECEnable() {
    global ECEnabled := true
}
ECDisable() {
    global ECEnabled := false
    ECWin.Hide()
}
ECExtras() => [{zone: "x:EdictChecklist:open", label: "OPEN"}]
ECExtra(action) {
    if action = "open"
        ECOpen()
}
ECBlurb() {
    if !ECLists.Length
        ECLoad()
    if !ECLists.Length
        return "Seer, Healer and Blademaster checklists."
    l := ECLists[Min(ECSel, ECLists.Length)], p := ECProgress(l.type, l.state)
    return ECLists.Length " checklist" (ECLists.Length = 1 ? "" : "s") " · " l.title ": " p.done " / " p.total
}

; ------------------------------------------------------------------ saving
ECLoad() {
    global ECLists := [], ECSel
    names := ""
    loop files ECDir "\*.ini"
        names .= A_LoopFileFullPath "`n"
    for f in StrSplit(Sort(RTrim(names, "`n")), "`n") {   ; ids are times: oldest tab first
        if f = ""
            continue
        st := {checked: Map(), tally: Map(), spells: []}
        try for line in StrSplit(IniRead(f, "Checked"), "`n", "`r")
            if RegExMatch(line, "^(\w+)=1$", &m)
                st.checked[m[1]] := 1
        try for line in StrSplit(IniRead(f, "Tally"), "`n", "`r")
            if RegExMatch(line, "^(\w+)=(\d+)$", &m)
                st.tally[m[1]] := Integer(m[2])
        try for line in StrSplit(IniRead(f, "Spells"), "`n", "`r")
            if RegExMatch(line, "^\d+=(.+)$", &m)
                st.spells.Push(m[1])
        type := IniRead(f, "Checklist", "Type", "Seer")
        ECLists.Push({file: f, title: IniRead(f, "Checklist", "Title", type), type: type, state: st})
    }
    sel := IniRead(RLTINI, "EdictChecklist", "Sel", "")
    ECSel := 1
    for i, l in ECLists
        if l.file = sel
            ECSel := i
}

ECCur() => ECLists.Length ? ECLists[Min(ECSel, ECLists.Length)] : ""

ECSaveState(l) {
    for sec in ["Checked", "Tally", "Spells"]
        try IniDelete l.file, sec
    for id in l.state.checked
        IniWrite 1, l.file, "Checked", id
    for id, n in l.state.tally
        IniWrite n, l.file, "Tally", id
    for i, n in l.state.spells
        IniWrite n, l.file, "Spells", i
}

ECSelect(i) {
    global ECSel := Max(1, Min(i, ECLists.Length)), ECRowScroll := 0, ECOpenSpells := false
    if ECLists.Length
        IniWrite ECLists[ECSel].file, RLTINI, "EdictChecklist", "Sel"
}

ECNew(x, y) => RLTDropdown(ECTypes, x, y, 200, (t) => RLTAsk("Name the new " t " checklist", t " edict", ECCreate.Bind(t)), "")

ECCreate(type, title) {
    DirCreate ECDir
    f := ECDir "\" A_Now A_MSec ".ini"
    FileAppend "", f, "UTF-16"                       ; a Unicode file: titles / spells with any characters keep them
    IniWrite Trim(title) = "" ? type " edict" : Trim(title), f, "Checklist", "Title"
    IniWrite type, f, "Checklist", "Type"
    ECLoad()
    for i, l in ECLists
        if l.file = f
            ECSelect(i)
    ECRefresh()
}

ECDelete() {
    l := ECCur()
    if !IsObject(l)
        return
    if MsgBox("Delete the checklist " l.title "? This can't be undone.", "Edict Checklist", "YesNo Icon! 0x40000 Owner" ECWin.Hwnd) != "Yes"
        return
    try FileDelete l.file
    i := ECSel
    ECLoad()
    ECSelect(i)
    ECRefresh()
}

; ------------------------------------------------------------------ the window
ECOpen() {
    if !ECEnabled
        ECEnable(), IniWrite(1, RLTINI, "Features", "EdictChecklist")
    ECLoad()
    x := IniRead(RLTINI, "EdictChecklist", "X", ""), y := IniRead(RLTINI, "EdictChecklist", "Y", "")
    if x = "" {
        WinGetPos &mx, &my, &mw, , RLTMenu
        x := mx + mw + 8, y := my
    }
    ECPlace(x, y)
    RLTFront(ECWin)
}

ECPlace(x, y) {
    w := ECShown ? ECW : ECSmall, h := ECShown ? ECH : ECSmall
    ECWin.Show("x" x " y" y " w" w " h" h)
    DllCall("SetWindowRgn", "ptr", ECWin.Hwnd, "ptr", RLRgn(0, 0, w, h), "int", 1)
    SetTimer RLTP(ECHoverWatch), 120
    ECRender()
}

ECToggleShown() {
    global ECShown := !ECShown
    IniWrite ECShown ? 1 : 0, RLTINI, "EdictChecklist", "Shown"
    WinGetPos &x, &y, , , ECWin
    ECPlace(x, y)
}

ECRefresh() {
    if DllCall("IsWindowVisible", "ptr", ECWin.Hwnd)
        ECRender()
    if RLTMenuOpen()
        RLTRenderMenu()
}

; the show / hide button: the Blademaster edict icon, dimmed and crossed out when hidden (user)
ECIconBtn(g, x, y) {
    ECZones["toggle"] := [x, y, 40, 40]
    RLBox(g, x, y, 40, 40, ECHz = "toggle" ? "hover" : "normal")
    BOPicSize(ECIcon, &iw, &ih)
    if iw {
        h := 32, w := Round(iw * h / ih)
        DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 7)
        BODrawPic(g, ECIcon, x + (40 - w) // 2, y + 4, w, h, ECShown ? 100 : 35)
        DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5)
    }
    if !ECShown {                                    ; the line through it
        pen := 0
        DllCall("gdiplus\GdipCreatePen1", "uint", RL.ink, "float", 3, "int", 2, "ptr*", &pen)
        DllCall("gdiplus\GdipDrawLine", "ptr", g, "ptr", pen, "float", x + 6, "float", y + 34, "float", x + 34, "float", y + 6)
        DllCall("gdiplus\GdipDeletePen", "ptr", pen)
    }
}

; how many lines a text takes at this width
ECLines(g, s, w, size) {
    font := 0, fmt := 0, rc := Buffer(16), bb := Buffer(16), cp := 0, lines := 0
    NumPut("float", 0, "float", 0, "float", w, "float", 1000, rc)
    DllCall("gdiplus\GdipCreateFont", "ptr", RLFont.fam, "float", size, "int", 1, "int", 2, "ptr*", &font)
    DllCall("gdiplus\GdipCreateStringFormat", "int", 0, "int", 0, "ptr*", &fmt)
    DllCall("gdiplus\GdipMeasureString", "ptr", g, "wstr", s, "int", -1, "ptr", font, "ptr", rc, "ptr", fmt, "ptr", bb, "int*", &cp, "int*", &lines)
    DllCall("gdiplus\GdipDeleteStringFormat", "ptr", fmt)
    DllCall("gdiplus\GdipDeleteFont", "ptr", font)
    return {n: Max(1, lines), w: NumGet(bb, 8, "float")}
}

ECRender() {
    global ECZones := Map(), ECContentH, ECTabScroll, ECRowScroll
    if !DllCall("IsWindowVisible", "ptr", ECWin.Hwnd) && RLTPreviewFile = ""
        return
    if !ECShown {                                    ; hidden: only the button
        bmp := RLTCanvas(ECSmall, ECSmall, &g)
        RLFrame(g, 0, 0, ECSmall, ECSmall)
        ECIconBtn(g, 8, 8)
        return RLTShow(bmp, g, ECPic)
    }
    bmp := RLTCanvas(ECW, ECH, &g)
    RLFrame(g, 0, 0, ECW, ECH)
    ECIconBtn(g, 12, 10)
    RLText(g, "EDICT CHECKLIST", 62, 14, 300, 30, 18, RL.gold, 0)
    ECZones["close"] := [ECW - 40, 14, 26, 26]
    RLText(g, "✕", ECW - 40, 14, 26, 26, 16, ECHz = "close" ? 0xFFFFFFFF : RL.gold)
    if !ECLists.Length {                             ; nothing yet: one big invitation in the middle
        ECZones["new"] := [40, ECH // 2 - 30, ECW - 80, 60]
        if ECHz = "new"
            RLBox(g, 40, ECH // 2 - 30, ECW - 80, 60, "hover")
        RLText(g, "Click here to create a new checklist", 40, ECH // 2 - 30, ECW - 80, 60, 15, ECHz = "new" ? RL.ink : RL.fill)
        return RLTShow(bmp, g, ECPic)
    }
    ; + and the trashcan (fixed), then the tabs (scroll sideways)
    ty := 60
    ECZones["plus"] := [12, ty, 28, 28], RLBox(g, 12, ty, 28, 28, ECHz = "plus" ? "hover" : "normal")
    RLText(g, "+", 12, ty, 28, 28, 16, RL.ink)
    ECZones["trash"] := [44, ty, 28, 28], RLBox(g, 44, ty, 28, 28, ECHz = "trash" ? "hover" : "normal")
    RLPixelArt(g, ["..XXXX..", "XXXXXXXX", ".X....X.", ".X.X.XX.", ".X.X.XX.", ".X.X.XX.", ".X....X.", "..XXXX.."], 50, ty + 6, 2, Map("X", RL.ink))
    tx0 := 80, tw := ECW - 12 - tx0, widths := [], total := 0
    for l in ECLists
        widths.Push(Min(150, Max(70, StrLen(l.title) * 7 + 24))), total += widths[widths.Length] + 4
    ECTabScroll := Max(0, Min(ECTabScroll, total - tw))
    DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", tx0, "int", ty, "int", tw, "int", 30, "int", 0)
    x := tx0 - ECTabScroll
    for i, l in ECLists {
        if x + widths[i] > tx0 && x < tx0 + tw {
            vis := Max(x, tx0), vw := Min(x + widths[i], tx0 + tw) - vis
            ECZones["tab:" i] := [vis, ty, vw, 28]
        }
        RLBox(g, x, ty, widths[i], 28, i = ECSel ? "selected" : ECHz = "tab:" i ? "hover" : "normal")
        RLText(g, l.title, x + 6, ty, widths[i] - 12, 28, 11, RL.ink)
        x += widths[i] + 4
    }
    DllCall("gdiplus\GdipResetClip", "ptr", g)
    if total > tw
        RLText(g, "the wheel scrolls the tabs", tx0, ty + 28, tw, 12, 9, 0xFFC9B79C, 2)
    ; the checklist
    l := ECCur(), p := ECProgress(l.type, l.state)
    RLText(g, StrUpper(l.type) " EDICT  ·  " p.done " / " p.total " done", 16, ECTop - 4, ECW - 32, 22, 13, p.done = p.total ? RL.green : RL.gold, 0)
    cy0 := ECTop + 22, ch := ECH - cy0 - (ECMsg != "" ? 46 : 12)
    DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", 0, "int", cy0, "int", ECW, "int", ch, "int", 0)
    y := cy0 - ECRowScroll, x := 16, w := ECW - 32
    for it in ECItems(l.type) {
        done := ECIsDone(it, l.state)
        right := it.kind = "tally" ? 124 : it.kind = "spells" ? 76 : 0
        m := ECLines(g, it.text, w - 16 - right, 12)
        h := Max(34, m.n * 17 + 14), z := "ck:" it.id
        if y + h > cy0 && y < cy0 + ch
            ECZones[z] := [x, Max(y, cy0), w - right, Min(y + h, cy0 + ch) - Max(y, cy0)]
        if ECHz = z                                  ; the ingredient-style hover (Subclass Automation's "?")
            RLBox(g, x, y + 2, w, h - 4, "hover")
        if done
            RLChamfer(g, x, y + 1, w, h - 2, 0, 0x70000000)
        col := done ? 0xFF8F7F6E : ECHz = z ? RL.ink : 0xFFFFF8EE
        OBWrapText(g, it.text, x + 8, y + 7, w - 16 - right, h - 8, 12, col)
        if done                                      ; a thin line through each line of text
            loop m.n
                RLChamfer(g, x + 8, y + 7 + (A_Index - 1) * 17 + 9, Round(Min(m.w, w - 16 - right)), 1, 0, col)
        if it.kind = "tally" {
            n := l.state.tally.Has(it.id) ? l.state.tally[it.id] : 0
            bx := x + w - right
            ECZones["tm:" it.id] := [bx, y + (h - 24) // 2, 24, 24], RLBox(g, bx, y + (h - 24) // 2, 24, 24, ECHz = "tm:" it.id ? "hover" : "normal")
            RLText(g, "−", bx, y + (h - 24) // 2, 24, 24, 13, RL.ink)
            ECZones["tn:" it.id] := [bx + 26, y + (h - 24) // 2, 70, 24]
            RLText(g, n " / " it.max, bx + 26, y, 70, h, 12, ECHz = "tn:" it.id ? 0xFFFFFFFF : n >= it.max ? RL.green : RL.fill)
            ECZones["tp:" it.id] := [bx + 98, y + (h - 24) // 2, 24, 24], RLBox(g, bx + 98, y + (h - 24) // 2, 24, 24, ECHz = "tp:" it.id ? "hover" : "normal")
            RLText(g, "+", bx + 98, y + (h - 24) // 2, 24, 24, 13, RL.ink)
        } else if it.kind = "spells" {
            bx := x + w - right
            RLText(g, l.state.spells.Length " / " it.max, bx, y, 50, h, 12, l.state.spells.Length >= it.max ? RL.green : RL.fill)
            ECZones["sx"] := [bx + 52, y + (h - 24) // 2, 24, 24], RLBox(g, bx + 52, y + (h - 24) // 2, 24, 24, ECHz = "sx" ? "hover" : "normal")
            RLText(g, ECOpenSpells ? "▴" : "▾", bx + 52, y + (h - 24) // 2, 24, 24, 12, RL.ink)
        }
        y += h
        RLChamfer(g, x, y, w, 1, 0, 0x60E6AB71)      ; the line between rows
        if it.id = "b2" && !done {                   ; the accounts it still takes
            pf := l.state.tally.Has("pf") ? l.state.tally["pf"] : 0, x4 := l.state.tally.Has("x4") && l.state.tally["x4"]
            b := ECBoost(l.state.tally.Has("b2") ? l.state.tally["b2"] : 0, pf, x4), bx := x + w - 124
            RLChamfer(g, x, y + 1, w, 88, 0, 0x30E6AB71)
            RLText(g, "Phoenix Flowers you have (1 grip each)", x + 14, y + 4, w - 150, 26, 12, RL.fill, 0)
            for k, z in ["pf-", "pf+"] {
                zx := bx + (k - 1) * 98, ECZones[z] := [zx, y + 5, 24, 24]
                RLBox(g, zx, y + 5, 24, 24, ECHz = z ? "hover" : "normal"), RLText(g, k = 1 ? "−" : "+", zx, y + 5, 24, 24, 13, RL.ink)
            }
            RLText(g, pf "", bx + 26, y + 4, 70, 26, 12, RL.fill)
            RLText(g, "Each account grips you once first (+1)", x + 14, y + 32, w - 150, 26, 12, RL.fill, 0)
            ECZones["x4"] := [bx, y + 33, 122, 24], RLBox(g, bx, y + 33, 122, 24, ECHz = "x4" ? "hover" : x4 ? "selected" : "normal")
            RLText(g, x4 ? "ON" : "OFF", bx, y + 33, 122, 24, 12, x4 ? RL.green : RL.ink)
            RLTextFit(g, b.left " to go: " b.sure " accounts for sure (" b.per " each), about " b.avg " on average.", x + 14, y + 60, w - 24, 26, 13, RL.gold, 0, 10)
            y += 90
            RLChamfer(g, x, y, w, 1, 0, 0x60E6AB71)
        }
        if it.kind = "spells" && ECOpenSpells {      ; the spells, numbered, and + ADD SPELL
            for i, n in l.state.spells {
                RLText(g, i ". " n, x + 24, y, w - 60, 24, 12, RL.fill, 0)
                ECZones["sdel:" i] := [x + w - 30, y + 2, 20, 20]
                RLText(g, "✕", x + w - 30, y + 2, 20, 20, 11, ECHz = "sdel:" i ? 0xFFFFFFFF : 0xFFC9B79C)
                y += 24
            }
            ECZones["sadd"] := [x + 20, y + 2, 140, 24], RLBox(g, x + 20, y + 2, 140, 24, ECHz = "sadd" ? "hover" : "normal")
            RLText(g, "+ ADD SPELL", x + 20, y + 2, 140, 24, 11, RL.ink)
            y += 30
            RLChamfer(g, x, y, w, 1, 0, 0x60E6AB71)
        }
    }
    for z, r in ECZones.Clone()                      ; what's scrolled out of the list can't be clicked
        if !(z ~= "^(toggle|close|new|plus|trash|tab:.*)$") {
            t := Max(r[2], cy0), b := Min(r[2] + r[4], cy0 + ch)
            if b > t
                ECZones[z] := [r[1], t, r[3], b - t]
            else
                ECZones.Delete(z)
        }
    ECContentH := y + ECRowScroll - cy0
    if ECRowScroll > Max(0, ECContentH - ch) {       ; the list got shorter (spells closed): back into view
        ECRowScroll := Max(0, ECContentH - ch)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
        return ECRender()
    }
    DllCall("gdiplus\GdipResetClip", "ptr", g)
    if ECContentH > ch
        RLText(g, "the wheel scrolls the list", 16, cy0 + ch, ECW - 32, 12, 9, 0xFFC9B79C, 2)
    if ECMsg != ""
        OBWrapText(g, ECMsg, 16, ECH - 44, ECW - 32, 40, 11, 0xFFC9B79C)
    RLTShow(bmp, g, ECPic)
}

; ------------------------------------------------------------------ mouse
ECZoneAt(x, y) {
    for k, r in ECZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4]
            return k
    return ""
}

ECDown(wParam, lParam, msg, hwnd) {
    if hwnd != ECWin.Hwnd && hwnd != ECPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    z := ECZoneAt(x, y)
    if z = "toggle" || z = "" {                      ; the icon / empty space: a drag moves the window, a click
        pt := Buffer(8)                              ; on the icon shows / hides
        DllCall("GetCursorPos", "ptr", pt)
        if DllCall("DragDetect", "ptr", ECWin.Hwnd, "int64", NumGet(pt, 0, "int64")) {
            PostMessage 0xA1, 2, , , ECWin           ; (the position is saved when the move ends: ECMoved)
            return 0
        }
        if z = ""
            return 0
    }
    WinGetPos &wx, &wy, , , ECWin
    r := ECZones[z]
    SetTimer(ECZone.Bind(z, wx + r[1], wy + r[2] + r[4]), -1)
    return 0
}

ECMoved(wParam, lParam, msg, hwnd) {
    if hwnd = ECWin.Hwnd
        ECSavePos()
}

ECSavePos() {
    WinGetPos &x, &y, , , ECWin
    IniWrite x, RLTINI, "EdictChecklist", "X"
    IniWrite y, RLTINI, "EdictChecklist", "Y"
}

ECMove(wParam, lParam, msg, hwnd) {
    global ECHz
    if hwnd != ECWin.Hwnd && hwnd != ECPic.Hwnd
        return
    z := ECZoneAt(lParam << 48 >> 48, lParam << 32 >> 48)
    if z != ECHz
        ECHz := z, ECRender()
}

ECHoverWatch() {                                     ; the mouse left the window: no row stays lit
    global ECHz
    if !DllCall("IsWindowVisible", "ptr", ECWin.Hwnd)
        return SetTimer(RLTP(ECHoverWatch), 0)
    MouseGetPos , , &win
    if win != ECWin.Hwnd && ECHz != ""
        ECHz := "", ECRender()
}

ECWheel(wParam, lParam, msg, hwnd) {
    global ECTabScroll, ECRowScroll
    if hwnd != ECWin.Hwnd && hwnd != ECPic.Hwnd || !ECShown
        return
    up := (wParam << 32 >> 48) > 0
    MouseGetPos , &my
    WinGetPos , &wy, , , ECWin
    if my - wy < ECTop - 4
        ECTabScroll := Max(0, ECTabScroll + (up ? -60 : 60))
    else
        ECRowScroll := Max(0, Min(Max(0, ECContentH - (ECH - ECTop - 22 - (ECMsg != "" ? 46 : 12))), ECRowScroll + (up ? -40 : 40)))
    ECRender()
    return 0
}

ECZone(z, sx, sy) {
    global ECOpenSpells, ECMsg
    p := StrSplit(z, ":")
    l := ECCur()
    switch p[1] {
        case "close": return ECWin.Hide()
        case "toggle": return ECToggleShown()
        case "new", "plus": return ECNew(sx, sy)
        case "trash": return ECDelete()
        case "tab": ECSelect(Integer(p[2])), ECMsg := ""
        case "ck":
            if l.state.checked.Has(p[2])
                l.state.checked.Delete(p[2])
            else
                l.state.checked[p[2]] := 1
            ECSaveState(l)
        case "tm", "tp":
            n := (l.state.tally.Has(p[2]) ? l.state.tally[p[2]] : 0) + (p[1] = "tp" ? 1 : -1)
            for it in ECItems(l.type)
                if it.id = p[2]
                    n := Max(0, Min(it.max, n))
            l.state.tally[p[2]] := n
            ECSaveState(l)
        case "tn":
            for it in ECItems(l.type)
                if it.id = p[2]
                    top := it.max
            return RLTAsk("How many so far? (0 - " top ")", l.state.tally.Has(p[2]) ? l.state.tally[p[2]] : 0
                , (t) => IsInteger(t := Trim(t)) ? (l.state.tally[p[2]] := Max(0, Min(top, Integer(t))), ECSaveState(l), ECRefresh()) : 0)
        case "pf-", "pf+":
            l.state.tally["pf"] := Max(0, (l.state.tally.Has("pf") ? l.state.tally["pf"] : 0) + (z = "pf+" ? 1 : -1)), ECSaveState(l)
        case "x4": l.state.tally["x4"] := l.state.tally.Has("x4") && l.state.tally["x4"] ? 0 : 1, ECSaveState(l)
        case "sx": ECOpenSpells := !ECOpenSpells
        case "sdel": l.state.spells.RemoveAt(Integer(p[2])), ECSaveState(l)
        case "sadd":
            names := ["TYPE A NAME…"]
            for key, sp in SWSpells
                names.Push(sp.name)
            return RLTDropdown(names, sx, sy, 200, ECAddPicked.Bind(l), "")
    }
    ECRefresh()
}

ECAddPicked(l, item) {
    if item = "TYPE A NAME…"
        return RLTAsk("Spell name", "", (t) => (ECAddSpell(l.state.spells, t), ECSaveState(l), ECRefresh()))
    ECAddSpell(l.state.spells, item)
    ECSaveState(l)
    ECRefresh()
}
