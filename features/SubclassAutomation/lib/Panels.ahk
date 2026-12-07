; ============================================================================
;  Panels - the popups that open next to the main window:
;    Ingredients  (how many of each ingredient you have + Update)
;    Bulk         (type several "Potion, Amount" lines)
;    Confirm      (have / need for a bulk run, then go)
;    Silver       (weapons: how much silver to make, or MAX -> a plan)
;  Each popup is drawn with the same renderer as the main window.
; ============================================================================

global Panels := Map()                 ; gui hwnd -> panel
global Counts := Map()                 ; ingredient -> {state, n, sigs}
global CountsTime := ""
global BulkJobs := [], BulkMsg := "", BulkMsgCol := 0
global IngP := "", BulkP := "", ConfP := "", SilverP := ""
global PlanInfo := ""                  ; set when Confirm shows a Silver plan
global SilverMsg := "", SilverMsgCol := 0

; ---------------------------------------------------------------- framework
NewPanel(w, h, draw, click) {
    p := {w: w, h: h, draw: draw, click: click, zones: Map(), hz: ""}
    p.gui := Gui("+AlwaysOnTop -Caption +ToolWindow -MinimizeBox -MaximizeBox -DPIScale +Owner" G.Hwnd)
    p.gui.BackColor := "2A1F14"
    p.gui.MarginX := 0, p.gui.MarginY := 0
    p.sink := p.gui.AddButton("x-300 y-300 w10 h10")
    p.pic := p.gui.AddPicture("x0 y0 w" w " h" h " +0xE +0x4000000")
    Panels[p.gui.Hwnd] := p
    return p
}

PanelReady(p) => DllCall("SetWindowPos", "ptr", p.pic.Hwnd, "ptr", 1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)

PanelVisible(p) => IsObject(p) && DllCall("IsWindowVisible", "ptr", p.gui.Hwnd)

; opens below the main window (or above it if there's no room)
ShowPanel(p) {
    WinGetPos &gx, &gy, , &gh, G
    MonitorGetWorkArea(MonitorUnder(gx, gy), , , , &bottom)
    y := gy + gh + 4
    if y + p.h > bottom
        y := Max(0, gy - p.h - 4)
    p.gui.Show("x" (gx + 40) " y" y " w" p.w " h" p.h)
    DllCall("SetWindowRgn", "ptr", p.gui.Hwnd, "ptr", RLRgn(0, 0, p.w, p.h), "int", 1)
    PanelRender(p)
}

PanelResize(p, h) {
    p.h := h
    p.pic.Move(0, 0, p.w, h)
    if PanelVisible(p) {
        p.gui.Move(, , p.w, h)
        DllCall("SetWindowRgn", "ptr", p.gui.Hwnd, "ptr", RLRgn(0, 0, p.w, h), "int", 1)
    }
}

PanelRender(p) {
    pBmp := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", p.w, "int", p.h, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &pBmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", pBmp, "ptr*", &g)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 3)
    DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", g, "int", 5)
    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", K.win)
    p.zones := Map()
    RLFrame(g, 0, 0, p.w, p.h)
    p.draw.Call(g, p)
    hbm := 0
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "ptr", pBmp, "ptr*", &hbm, "uint", K.win)
    old := SendMessage(0x172, 0, hbm, p.pic)
    if old
        DllCall("DeleteObject", "ptr", old)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    DllCall("gdiplus\GdipDisposeImage", "ptr", pBmp)
    if p.HasProp("edit")
        p.edit.Redraw()
}

PanelOf(hwnd) {
    for h, p in Panels
        if hwnd = p.gui.Hwnd || hwnd = p.pic.Hwnd
            return p
    return ""
}

PanelZone(p) {
    MouseGetPos &mx, &my, &win
    if win != p.gui.Hwnd
        return ""
    WinGetPos &px, &py, , , p.gui
    cx := mx - px, cy := my - py
    for k, r in p.zones
        if cx >= r[1] && cx < r[1] + r[3] && cy >= r[2] && cy < r[2] + r[4]
            return k
    return ""
}

; called from the main WM_LBUTTONDOWN handler
PanelClick(p) {
    z := PanelZone(p)
    p.sink.Focus()
    if z = ""
        PostMessage 0xA1, 2, , , p.gui         ; drag the popup
    else
        SetTimer(p.click.Bind(p, z), -1)
    return 0
}

; called from the main hover timer
PanelsHover() {
    for h, p in Panels {
        if !PanelVisible(p)
            continue
        z := PanelZone(p)
        if z != p.hz {
            p.hz := z
            PanelRender(p)
        }
    }
}

HidePanels() {
    for h, p in Panels
        p.gui.Hide()
}

; ------------------------------------------------------------ draw helpers
Header(g, p, title) {
    Txt(g, title, 18, 10, p.w - 70, 24, 11, K.label, 1, 0)
    p.zones["close"] := [p.w - 36, 8, 26, 26]
    Txt(g, "✕", p.w - 36, 8, 26, 26, 12, p.hz = "close" ? K.text : K.dim, 0, 1)
}

Btn(g, p, zone, x, y, w, h, label, primary := false) {
    p.zones[zone] := [x, y, w, h]
    hov := p.hz = zone
    RLBox(g, x, y, w, h, hov ? "hover" : "normal")      ; every button is peach, as in the game
    RLText(g, label, x, y, w, h, 13, RL.ink)
}

; ============================================================================
;  Ingredient counting
; ============================================================================
AllIngredients() {
    s := Map()
    for name, list in Recipes
        for ing in list
            s[ing[1]] := 1
    out := []
    for name in s                       ; Map keys come out alphabetical
        out.Push(name)
    return out
}

; Looks at your open inventory and reads every ingredient's count badge.
; Returns "" when done, or a message saying why it couldn't.
UpdateCounts() {
    global CountsTime
    if !WinExist("ahk_group Roblox")
        return "Roblox isn't open"
    WinActivate
    WinWaitActive("ahk_group Roblox", , 2)
    Sleep 150
    names := AllIngredients()
    if !AnyIngredientVisible(names) {        ; inventory closed? open it
        Send "{vkC0}"
        Sleep 700
        if !AnyIngredientVisible(names) {
            Send "{vkC0}"
            return "Open your inventory (and Teach ingredients) first"
        }
    }
    WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
    for name in names {
        file := ITEMDIR "\" name ".png"
        if !FileExist(file) {
            Counts[name] := {state: "nopic", n: "", sigs: []}
            continue
        }
        sz := ImgSize(file)
        try
            found := InvSearch(&fx, &fy, file)
        catch
            found := false
        if !found {
            Counts[name] := {state: "ok", n: 0, sigs: []}
            continue
        }
        cx := fx + sz[1] // 2, cy := fy + sz[2] // 2
        pBmp := CaptureBitmap(cx - 40, cy - 30, 80, 100)
        r := ReadBadge(pBmp, 40, 30)
        DllCall("gdiplus\GdipDisposeImage", "ptr", pBmp)
        if !r.badge
            Counts[name] := {state: "ok", n: 1, sigs: []}        ; no badge = just one
        else if r.n = ""
            Counts[name] := {state: "unknown", n: "", sigs: r.sigs}
        else
            Counts[name] := {state: "ok", n: r.n, sigs: r.sigs}
    }
    CountsTime := FormatTime(, "h:mm tt")
    return ""
}

AnyIngredientVisible(names) {
    WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
    for name in names {
        file := ITEMDIR "\" name ".png"
        if FileExist(file)
            try if InvSearch(&fx, &fy, file)
                return true
    }
    return false
}

; a "?" count was clicked: ask for the real number and learn its digits
TeachCount(name) {
    ; any "?" can be typed in: unread, or read as the wrong number of digits (user, 2026-11-30)
    if !Counts.Has(name) || Counts[name].state = "nopic"
        Counts[name] := {state: "unknown", n: "", sigs: []}
    c := Counts[name]
    r := InputBox("How many " name " do you have?`n(read the x-number on its card)", "Subclass Automation", "w300 h130")
    if r.Result != "OK"
        return
    if !RegExMatch(Trim(r.Value), "^\d+$") {
        MsgBox "Type the number of " name " you have (digits only).", "Subclass Automation", "Iconi T4"
        return
    }
    ; your number is right even when the badge was read as the wrong number of digits (user, 2026-11-30: "10"
    ; was refused as "needs to be 7 digits"); the digits are only learned when the counts line up
    LearnBadge(c.sigs, r.Value)
    c.state := "ok", c.n := Integer(Trim(r.Value))
    ; new digits may solve other "?"s too
    for other, oc in Counts
        if oc.state = "unknown" && oc.sigs.Length {   ; (an unread one has no digit shapes)
            num := ""
            for sig in oc.sigs {
                m := MatchDigit(sig)
                num .= m[1] = "" ? "?" : m[1]
            }
            if !InStr(num, "?")
                oc.state := "ok", oc.n := Integer(num)
        }
}

; a count you can click to type in: not read (yet), but the item has a picture
CountAskable(name) => !Counts.Has(name) || Counts[name].state = "unknown"

CountText(name, &col) {
    if !Counts.Has(name) {
        col := K.label
        return "–"
    }
    c := Counts[name]
    switch c.state {
        case "nopic":
            col := K.label
            return "no picture"
        case "unknown":
            col := K.warn
            return "? (click)"
    }
    col := c.n = 0 ? K.label : K.text
    return c.n
}

; ============================================================================
;  Ingredients panel
; ============================================================================
ToggleIngredients() {
    global IngP
    if !IsObject(IngP) {
        IngP := NewPanel(392, 100, DrawIngredients, ClickIngredients)
        PanelReady(IngP)
    }
    if PanelVisible(IngP) {
        IngP.gui.Hide()
        return Render()
    }
    rows := Ceil(AllIngredients().Length / 2)
    PanelResize(IngP, 58 + rows * 22 + 64)
    ShowPanel(IngP)
    Render()
}

DrawIngredients(g, p) {
    Header(g, p, Wd.bagHdr)
    if CountsTime != ""
        Txt(g, "updated " CountsTime, p.w - 180, 10, 140, 24, 10, K.label, 0, 2)
    Txt(g, "Right-click an " (Mode = "Blacksmith" ? "ingot" : "ingredient") " to teach its picture", 18, 32, p.w - 36, 16, 9, K.dim, 0, 0)
    names := AllIngredients(), half := Ceil(names.Length / 2)
    p.rows := Map()                                  ; name -> rect, for right-click teach (user, 2026-11-30)
    for i, name in names {
        col := i <= half ? 0 : 1, row := i <= half ? i - 1 : i - half - 1
        x := 14 + col * 184, y := 56 + row * 22
        p.rows[name] := [x, y, 176, 22]
        countStr := CountText(name, &cc)
        if CountAskable(name) {
            p.zones["q:" name] := [x, y, 176, 22]
            if p.hz = "q:" name
                RLBox(g, x, y, 176, 22, "hover")
        }
        Txt(g, name, x + 8, y, 110, 22, 11, Counts.Has(name) && Counts[name].state = "ok" && Counts[name].n > 0 ? K.text : K.dim, 0, 0)
        Txt(g, countStr, x + 96, y, 74, 22, 11, cc, 1, 2)
    }
    Btn(g, p, "update", 14, p.h - 50, p.w - 28, 36, "UPDATE", true)
}

ClickIngredients(p, z) {
    if z = "close" {
        p.gui.Hide()
        return Render()
    }
    if z = "update" {
        p.gui.Hide()
        Status("Counting ingredients…", K.text)
        err := UpdateCounts()
        Status(err = "" ? "Ingredients counted" : err, err = "" ? K.good : K.warn)
        ShowPanel(p)
        return
    }
    if SubStr(z, 1, 2) = "q:" {
        TeachCount(SubStr(z, 3))
        PanelRender(p)
    }
}

; the ingredient (ingot) row under the mouse in the Ingredients panel, or ""
IngRowAt(p) {
    MouseGetPos &mx, &my, &win
    if win != p.gui.Hwnd || !p.HasProp("rows")
        return ""
    WinGetPos &px, &py, , , p.gui
    cx := mx - px, cy := my - py
    for name, r in p.rows
        if cx >= r[1] && cx < r[1] + r[3] && cy >= r[2] && cy < r[2] + r[4]
            return name
    return ""
}

; right-click on a row: teach that one picture. Uses the shared box setup (core/Pick.ahk: F1, then drag; a
; capture window, no LButton hotkey).
TeachOne(name) {
    if Running || SetMode != "" || TeachName != "" || RLTPickPrompt != ""
        return Status("Finish what's running first", K.warn)
    Status("Teach " name ": F1, then box its card", K.red)
    RLTPickBox("Teach " name ": open your inventory and box the " name " card", TeachOneDone.Bind(name))
}

TeachOneDone(name, x, y, w, h) {
    if w < 6 || h < 6
        return Status("That box was too small - right-click " name " to try again", K.warn)
    if !SaveItemPicture(x, y, w, h, ITEMDIR "\" name ".png")
        return Status("No item name in that box - right-click " name " to try again", K.warn)
    ImgCache.Clear()
    Status(name " picture saved", K.good)
}

; ============================================================================
;  Bulk panel
; ============================================================================
OpenBulk() {
    global BulkP, BulkMsg := ""
    Pop.Hide()
    if !IsObject(BulkP) {
        BulkP := NewPanel(340, 300, DrawBulk, ClickBulk)
        BulkP.gui.SetFont("s11 c2F2912", RLFontName)
        BulkP.edit := BulkP.gui.AddEdit("x24 y64 w292 h156 -E0x200 Multi -VScroll BackgroundE9C9A2")
        PanelReady(BulkP)
    }
    BulkP.edit.Value := Recipe ", " (Integer(eAmt.Value || 1)) "`r`n"
    ShowPanel(BulkP)
    BulkP.edit.Focus()
    Send "^{End}"
}

DrawBulk(g, p) {
    Header(g, p, "BULK MAKE")
    Txt(g, "One per line:   " StrTitle(Wd.noun) " Name, Amount", 18, 32, p.w - 36, 20, 11, K.dim, 0, 0)
    RLBox(g, 16, 56, p.w - 32, 172, "input")
    if BulkMsg != ""
        Txt(g, BulkMsg, 18, 230, p.w - 36, 20, 11, BulkMsgCol, 0, 0)
    else if Doubling()
        Txt(g, "Alchemist on: each brew makes 2", 18, 230, p.w - 36, 20, 11, K.red, 0, 0)
    Btn(g, p, "cancel", 16, p.h - 50, 120, 36, "Cancel")
    Btn(g, p, "make", p.w - 136, p.h - 50, 120, 36, "MAKE", true)
}

ClickBulk(p, z) {
    global BulkMsg, BulkMsgCol
    if z = "close" || z = "cancel"
        return p.gui.Hide()
    if z = "make" {
        jobs := ParseBulk(p.edit.Value, &err)
        if err != "" {
            BulkMsg := err, BulkMsgCol := K.warn
            return PanelRender(p)
        }
        BulkMsg := ""
        p.gui.Hide()
        global PlanInfo := ""
        OpenConfirm(jobs)
    }
}

; "Tespian Elixir, 5" lines -> [[name, amount], ...]
ParseBulk(text, &err) {
    err := "", jobs := []
    for i, line in StrSplit(text, "`n", "`r") {
        line := Trim(line)
        if line = ""
            continue
        parts := StrSplit(line, ",")
        if parts.Length != 2 {
            err := "Line " i ": use  " StrTitle(Wd.noun) " Name, Amount"
            return []
        }
        name := Trim(parts[1]), amt := Trim(parts[2]), real := ""
        for r in Recipes
            if r = name                  ; case-insensitive
                real := r
        if real = "" {
            err := "Line " i ": no " Wd.noun " called " name
            return []
        }
        if !RegExMatch(amt, "^\d+$") || Integer(amt) < 1 {
            err := "Line " i ": amount must be a number"
            return []
        }
        jobs.Push([real, Integer(amt)])
    }
    if !jobs.Length
        err := "Add at least one " Wd.noun
    return jobs
}

; ============================================================================
;  Confirm panel (bulk)
; ============================================================================
; recount := false when the counts were just read (the Silver planner)
OpenConfirm(jobs, recount := true) {
    global ConfP, BulkJobs := jobs
    if !IsObject(ConfP) {
        ConfP := NewPanel(340, 100, DrawConfirm, ClickConfirm)
        PanelReady(ConfP)
    }
    if recount {
        Status("Counting " Wd.items "…", K.text)
        err := UpdateCounts()
        Status(err = "" ? "Check the " Wd.items : err, err = "" ? K.text : K.warn)
    }
    need := NeedFor(jobs)
    PanelResize(ConfP, 70 + (IsObject(PlanInfo) ? 22 : 0) + jobs.Length * 20 + 14 + need.Count * 22 + 64)
    ShowPanel(ConfP)
}

NeedFor(jobs) {
    need := Map()
    for j in jobs
        for ing in Recipes[j[1]]
            need[ing[1]] := (need.Has(ing[1]) ? need[ing[1]] : 0) + ing[2] * Ops(j[2])
    return need
}

HaveEnough(name, n) => Counts.Has(name) && Counts[name].state = "ok" && Counts[name].n >= n

DrawConfirm(g, p) {
    smith := Mode = "Blacksmith"
    Header(g, p, IsObject(PlanInfo) ? (PlanInfo.max ? "MAX SILVER" : "SILVER PLAN") : "CONFIRM")
    brews := 0, made := 0, worth := 0
    for j in BulkJobs
        brews += Ops(j[2]), made += j[2], worth += j[2] * Price(j[1])
    if smith
        Txt(g, made " weapon" (made = 1 ? "" : "s") "  ·  " worth " silver"
            . (SmithSkill ? "  ·  " SkillNames[SmithSkill + 1] : ""), 18, 32, p.w - 36, 20, 11, SmithSkill ? K.red : K.dim, 0, 0)
    else
        Txt(g, BulkJobs.Length " potion" (BulkJobs.Length = 1 ? "" : "s") "  ·  " brews " brew" (brews = 1 ? "" : "s")
            . (Doubling() ? "  ·  Alchemist 2×" : ""), 18, 32, p.w - 36, 20, 11, Doubling() ? K.red : K.dim, 0, 0)
    y := 58
    if IsObject(PlanInfo) {
        Txt(g, PlanInfo.max ? "The most silver your ingots can make"
            : "Asked for " PlanInfo.target "  ·  leftovers can still make " PlanInfo.rest " more", 18, y - 2, p.w - 36, 20, 10, K.label, 0, 0)
        y += 22
    }
    for j in BulkJobs {
        Txt(g, j[1], 26, y, 200, 20, 11, K.text, 0, 0)
        if smith
            Txt(g, "×" j[2] "   (" j[2] * Price(j[1]) "s)", 160, y, p.w - 186, 20, 11, K.dim, 0, 2)
        else
            Txt(g, "×" j[2] "   (" Ops(j[2]) " brew" (Ops(j[2]) = 1 ? "" : "s") ")", 160, y, p.w - 186, 20, 11, K.dim, 0, 2)
        y += 20
    }
    y += 6
    b := 0
    DllCall("gdiplus\GdipCreateSolidFill", "uint", RL.copper, "ptr*", &b)
    DllCall("gdiplus\GdipFillRectangle", "ptr", g, "ptr", b, "float", 18, "float", y, "float", p.w - 36, "float", 1)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", b)
    y += 8
    ok := true
    for name, n in NeedFor(BulkJobs) {
        enough := HaveEnough(name, n), ok := ok && enough
        have := "?"
        if Counts.Has(name) && Counts[name].state = "ok"
            have := Counts[name].n
        if CountAskable(name) {
            p.zones["q:" name] := [14, y, p.w - 28, 22]
            if p.hz = "q:" name
                RLBox(g, 14, y, p.w - 28, 22, "hover")
        }
        Txt(g, name, 26, y, 200, 22, 11, K.text, 0, 0)
        Txt(g, have "/" n, 200, y, p.w - 226, 22, 12, enough ? K.good : K.red, 1, 2)
        y += 22
    }
    Btn(g, p, "cancel", 16, p.h - 50, 120, 36, "Cancel")
    if ok
        Btn(g, p, "go", p.w - 136, p.h - 50, 120, 36, "CONFIRM", true)
    else
        Btn(g, p, "recount", p.w - 136, p.h - 50, 120, 36, "Recount")
}

ClickConfirm(p, z) {
    if z = "close" || z = "cancel"
        return p.gui.Hide()
    if z = "recount" {
        p.gui.Hide()
        if IsObject(PlanInfo)                 ; re-plan from fresh counts
            return SilverGo(PlanInfo.max)
        return OpenConfirm(BulkJobs)
    }
    if SubStr(z, 1, 2) = "q:" {
        TeachCount(SubStr(z, 3))
        return PanelRender(p)
    }
    if z = "go" {
        p.gui.Hide()
        RunJobs(BulkJobs, true)
    }
}

; ============================================================================
;  Silver panel (weapons) - "make me N silver" or MAX, from the ingots you have
; ============================================================================
OpenSilver() {
    global SilverP, SilverMsg := ""
    Pop.Hide()
    if !IsObject(SilverP) {
        SilverP := NewPanel(340, 250, DrawSilver, ClickSilver)
        SilverP.gui.SetFont("s16 c2F2912 bold", RLFontName)
        SilverP.edit := SilverP.gui.AddEdit("x28 y66 w108 h30 -E0x200 Number Limit7 BackgroundE9C9A2"
            , IniRead(INI, "Main", "SilverTarget", ""))
        SilverP.edit.OnEvent("Change", (*) => IniWrite(SilverP.edit.Value, INI, "Main", "SilverTarget"))
        PanelReady(SilverP)
    }
    ShowPanel(SilverP)
    SilverP.edit.Focus()
    Send "^{End}"
}

; which metals the planner may use (untick one you can't make yet)
SilverAllow() {
    a := Map()
    for metal in SmithMetals
        a[metal] := IniRead(INI, "Smith", "Use" metal, 1) = 1
    return a
}

DrawSilver(g, p) {
    Header(g, p, "SILVER")
    Txt(g, "How much silver do you want to make?", 18, 32, p.w - 36, 20, 11, K.dim, 0, 0)
    RLBox(g, 16, 58, 172, 46, "input")
    RLText(g, "silver", 140, 58, 44, 46, 12, RL.ink, 0)
    Btn(g, p, "max", 198, 58, 126, 46, "MAX")
    Txt(g, "USE", 18, 114, 40, 28, 9, K.label, 1, 0)
    allow := SilverAllow(), x := 60
    for metal in SmithMetals {
        on := allow[metal], z := "use:" metal, hov := p.hz = z
        p.zones[z] := [x, 114, 84, 28]
        RLBox(g, x, 114, 84, 28, hov ? "hover" : on ? "selected" : "normal")
        RLText(g, metal, x, 114, 84, 28, 12, RL.ink)
        x += 88
    }
    Txt(g, SmithSkill ? SkillNames[SmithSkill + 1] " (" SkillMults[SmithSkill + 1] "×)  ·  change it on the anvil tab"
        : "No smith skill  ·  set Advanced Smith / Lapidarist on the anvil tab", 18, 148, p.w - 36, 20, 10, SmithSkill ? K.red : K.label, 0, 0)
    if SilverMsg != ""
        Txt(g, SilverMsg, 18, 170, p.w - 36, 22, 10, SilverMsgCol, 1, 0)
    Btn(g, p, "cancel", 16, p.h - 50, 120, 36, "Cancel")
    Btn(g, p, "find", p.w - 136, p.h - 50, 120, 36, "PLAN", true)
}

ClickSilver(p, z) {
    if z = "close" || z = "cancel"
        return p.gui.Hide()
    if SubStr(z, 1, 4) = "use:" {
        metal := SubStr(z, 5)
        IniWrite SilverAllow()[metal] ? 0 : 1, INI, "Smith", "Use" metal
        return PanelRender(p)
    }
    if z = "max" || z = "find"
        SilverGo(z = "max")
}

SilverFail(msg) {
    global SilverMsg := msg, SilverMsgCol := K.warn
    ShowPanel(SilverP)
}

; counts the ingots, works out the plan and shows it on the Confirm panel
SilverGo(isMax) {
    global PlanInfo, SilverMsg := ""
    target := 0
    if !isMax {
        target := Integer(SilverP.edit.Value || 0)
        if target < 1
            return SilverFail("Type how much silver, or press MAX")
    }
    SilverP.gui.Hide()
    Status("Counting ingots…", K.text)
    err := UpdateCounts()
    if err != "" {
        Status(err, K.warn)
        return SilverFail(err)
    }
    have := Map(), unknown := ""
    for name in AllIngredients() {
        c := Counts.Has(name) ? Counts[name] : ""
        if IsObject(c) && c.state = "ok"
            have[name] := c.n
        else
            have[name] := 0, unknown .= (unknown = "" ? "" : ", ") name
    }
    if unknown != "" {
        Status("Couldn't read: " unknown, K.warn)
        return SilverFail("Couldn't read " unknown " - fix it in the Ingots tab")
    }
    allow := SilverAllow(), prices := Prices()      ; with the skill bonus
    full := SmithMax(have, allow, prices)
    if isMax
        plan := full
    else {
        plan := SmithTarget(have, allow, prices, target)
        if !IsObject(plan) {
            Status("Not enough ingots for " target " silver", K.warn)
            return SilverFail("Not enough: these ingots make at most " full.silver " silver")
        }
    }
    if plan.forges < 1 {
        Status("Not enough ingots for any weapon", K.warn)
        return SilverFail("Not enough ingots for any weapon")
    }
    jobs := []
    for name in RecipeOrder
        if plan.counts.Has(name) && plan.counts[name] > 0
            jobs.Push([name, plan.counts[name]])
    PlanInfo := {max: isMax, target: target, rest: full.silver - plan.silver}
    Status(plan.silver " silver from " plan.forges " weapon" (plan.forges = 1 ? "" : "s"), K.text)
    OpenConfirm(jobs, false)
}
