; ============================================================================
;  Subclass Automation  -  Alchemist + Blacksmith crafting for Rogue Lineage (AutoHotkey v2)
;  A feature of RLTools: RLTools.ahk includes this file. Don't run it by itself.
;  MAKE = start   F8 = stop   Esc = cancel marker/teach
;  Drag any empty spot to move it. The eye tab hides/shows everything.
; ============================================================================
global SADir := RegExReplace(A_LineFile, "\\[^\\]+$")      ; this feature's folder
; on/off comes from the RLTools menu (root settings.ini); on by default
global SAEnabled := IniRead(RLTINI, "Features", "SubclassAutomation", 0) = 1   ; off on a fresh install (user)
global SAHidden := false               ; true while RLTools is hidden (Roblox not the active window)
#Include %A_LineFile%\..\lib\ItemPicture.ahk
#Include %A_LineFile%\..\lib\Counter.ahk
#Include %A_LineFile%\..\lib\Panels.ahk
#Include %A_LineFile%\..\lib\Smith.ahk

; ============================== RECIPES =====================================
; Two macros share this window (right-click the eye to switch):
;   Alchemist  - potions,  recipes.ini   (cauldron water + handle)
;   Blacksmith - weapons,  smithing.ini  (anvil surface + hammer)
; Each file has one [Name] section, then "Item=count" lines in the order they
; go in. Each item needs a picture in .\items\<name>.png  (use "Teach").
; Names above a [---] section keep their file order; names below it are
; sorted alphabetically. RecipeOrder is the dropdown order ("---" = line).
; smithing.ini also has "Sell=" = the weapon's base silver.
global Books := Map("Alchemist", LoadRecipes(SADir "\recipes.ini")
    , "Blacksmith", LoadRecipes(SADir "\smithing.ini"))
global Recipes, RecipeOrder, SellOf
LoadRecipes(file) {
    book := {recipes: Map(), order: [], sell: Map()}
    if !FileExist(file)
        MsgBox("Missing " file), ExitApp()
    before := [], after := "", sep := false
    for sec in StrSplit(IniRead(file), "`n") {
        sec := Trim(sec)
        if SubStr(sec, 1, 3) = "---" {
            sep := true
            continue
        }
        list := []
        for line in StrSplit(IniRead(file, sec), "`n")
            if (kv := StrSplit(line, "=", , 2)).Length = 2 {
                if Trim(kv[1]) = "Sell"
                    book.sell[sec] := Number(Trim(kv[2]))
                else
                    list.Push([Trim(kv[1]), Integer(kv[2])])
            }
        if !list.Length
            continue
        book.recipes[sec] := list
        if sep
            after .= sec "`n"
        else
            before.Push(sec)
    }
    if !book.recipes.Count
        MsgBox("No recipes found in " file), ExitApp()
    for name in before
        book.order.Push(name)
    if sep && after != "" {
        book.order.Push("---")
        for name in StrSplit(Sort(RTrim(after, "`n")), "`n")
            book.order.Push(name)
    }
    return book
}

; words / settings that differ between the two macros
global Words := Map(
    "Alchemist", {tabA: "Set Cauldron", tabB: "Set Handle", bag: "Ingredients", bagHdr: "INGREDIENTS"
        , pick: "POTION", delayLbl: "BREW", recipeKey: "Recipe", delayKey: "BrewDelay", delayDef: 1500
        , A: "Cauldron", B: "Handle", clickA: "water", clickB: "handle", verb: "brewing"
        , noun: "potion", unit: "brew", item: "ingredient", items: "ingredients"},
    "Blacksmith", {tabA: "Set Anvil", tabB: "Set Hammer", bag: "Ingots", bagHdr: "INGOTS"
        , pick: "WEAPON", delayLbl: "FORGE", recipeKey: "Weapon", delayKey: "ForgeDelay", delayDef: 1500
        , A: "Anvil", B: "Hammer", clickA: "anvil surface", clickB: "hammer", verb: "forging"
        , noun: "weapon", unit: "forge", item: "ingot", items: "ingots"})
; ============================================================================

GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"

global INI     := SADir "\settings.ini"
global ITEMDIR := SADir "\items"
global IMGDIR  := SADir "\img"
DirCreate ITEMDIR

; ARGB colours used by the renderer
; text colours on the dark panel (popups). The main window's peach boxes use RL.ink / RLInk().
global K := {win: RL.panel
    , text: 0xFFFFF8EE, dim: 0xFFC9B79C, label: RL.gold
    , good: 0xFF7BC47B, warn: 0xFFF0C050, red: 0xFFE0604F}

global Pos := Map()
for which in ["Cauldron", "Handle", "Anvil", "Hammer"]
    Pos[which] := ReadPos(which)
; which macro is showing: "Alchemist" or "Blacksmith"
global Mode := IniRead(INI, "Main", "Mode", "Alchemist")
if !Books.Has(Mode)
    Mode := "Alchemist"
global Wd := Words[Mode]                 ; this macro's words
global Recipe := ""
UseBook()
; points Recipes / RecipeOrder / SellOf / Recipe at the current macro's book
UseBook() {
    global Recipes, RecipeOrder, SellOf, Recipe, Wd
    b := Books[Mode], Wd := Words[Mode]
    Recipes := b.recipes, RecipeOrder := b.order, SellOf := b.sell
    Recipe := IniRead(INI, "Main", Wd.recipeKey, "")
    if !Recipes.Has(Recipe)
        Recipe := RecipeOrder[1]
}
; Blacksmith skill: weapons sell for more with Advanced Smith / Lapidarist
global SmithSkill := Integer(IniRead(INI, "Main", "SmithSkill", 0))
global SkillNames := ["No smith skill", "Advanced Smith", "Lapidarist"]
global SkillMults := [1, 1.166, 1.33]
SkillMult() => SkillMults[SmithSkill + 1]
; what one weapon sells for with the skill bonus. The game rounds DOWN per
; weapon (Advanced Smith: 8 -> 9, 16 -> 18, 26 -> 30), so the planner works
; with these numbers, not the base ones.
Price(name) => SellOf.Has(name) ? Floor(SellOf[name] * SkillMult() + 0.000001) : 0
Prices() {
    m := Map()
    for name in SellOf
        m[name] := Price(name)
    return m
}
global Variation := Integer(IniRead(INI, "Main", "Variation", 45))
; hotbar key pressed twice to empty your hands before pulling the handle
; (change EmptyHandsKey in settings.ini if your slot 1 is empty)
global EmptyHandsKey := IniRead(INI, "Main", "EmptyHandsKey", "1")
IniWrite EmptyHandsKey, INI, "Main", "EmptyHandsKey"
; DoubleBrew (the 2x beaker tab, potions only): every brew makes 2 potions,
; so only half the brews are needed. Saved as "Alchemist" in settings.ini.
global DoubleBrew := IniRead(INI, "Main", "Alchemist", 0) = 1
Doubling() => Mode = "Alchemist" && DoubleBrew
Ops(amount) => Doubling() ? Ceil(amount / 2) : amount
global Running := false, StopReq := false
global SetMode := "", TeachName := "", TeachDone := false
global Shown := true, HoverZone := "", TeachStep := "", TeachDragging := false
global StatusMsg := "", StatusCol := K.dim, State := "idle"
global Buttons := Map(), ImgCache := Map()

; ------------------------------ Layout --------------------------------------
global W := 524, H := 152
; clickable zones  [x, y, w, h]
global Zones := Map(
    "SetA", [58, 12, 108, 29],
    "SetB", [170, 12, 98, 29],
    "Teach",    [272, 12, 74, 29],
    "Bag",      [350, 12, 112, 29],
    "Status",   [336, 120, 126, 29],
    "Eye",      [6, 58, 38, 44],
    "Alch",     [480, 58, 38, 44],
    "Recipe",   [54, 62, 224, 44],
    "Make",     [374, 54, 96, 54])

; Eye placement (right-click the eye to switch):
;   Default   = eye tab on the left side of the panel
;   Downwards = eye is a top tab between Set Handle and Teach; the GUI hangs below it
global EyeMode := IniRead(INI, "Main", "EyeMode", "Default")
if EyeMode != "Downwards"
    EyeMode := "Default"
global LowBoxes := [[58, 121, 82, 28], [143, 121, 93, 28], [239, 121, 94, 28], [336, 121, 126, 28]]   ; CLICK, DOUBLE, BREW, status: drawn, and the window's shape
global Layouts := Map(
    "Default", Map("SetA", [58, 12, 108, 29], "SetB", [170, 12, 98, 29]
        , "Teach", [272, 12, 74, 29], "Bag", [350, 12, 112, 29], "Eye", [6, 58, 38, 44]),
    ; the eye keeps its Default size (38 wide, 44 tall): it rises above the other tabs
    "Downwards", Map("SetA", [52, 12, 100, 29], "SetB", [156, 12, 92, 29], "Eye", [252, 0, 38, 41]
        , "Teach", [294, 12, 66, 29], "Bag", [364, 12, 104, 29]))
UseLayout() {
    for k, r in Layouts[EyeMode]
        Zones[k] := r.Clone()
    if EyeMode = "Downwards" && !Shown
        Zones["Eye"][4] := 44            ; on its own it's the full 38x44 tab
}
UseLayout()

; ------------------------------ Window --------------------------------------
global G := Gui("+AlwaysOnTop -Caption +ToolWindow -MinimizeBox -MaximizeBox -DPIScale", "Subclass Automation")
G.BackColor := "2A1F14"
G.MarginX := 0, G.MarginY := 0
global Sink := G.AddButton("x-300 y-300 w10 h10")          ; takes focus so Amount isn't auto-selected
global bg := G.AddPicture("x0 y0 w" W " h" H " +0xE +0x4000000")   ; whole UI is drawn into this

G.SetFont("s14 c2F2912 bold", RLFontName)
global eAmt := G.AddEdit("x296 y71 w60 h26 -E0x200 Center Number Limit5 BackgroundE9C9A2", IniRead(INI, "Main", "Amount", 10))
eAmt.OnEvent("Change", (*) => IniWrite(eAmt.Value, INI, "Main", "Amount"))
G.SetFont("s9 c2F2912 bold")
global eDelay := G.AddEdit("x102 y128 w32 h15 -E0x200 Right Number Limit4 BackgroundE9C9A2", IniRead(INI, "Main", "StepDelay", 150))
eDelay.OnEvent("Change", (*) => IniWrite(eDelay.Value, INI, "Main", "StepDelay"))
global eDouble := G.AddEdit("x198 y128 w32 h15 -E0x200 Right Number Limit4 BackgroundE9C9A2", IniRead(INI, "Main", "RepeatDelay", 0))
eDouble.OnEvent("Change", (*) => IniWrite(eDouble.Value, INI, "Main", "RepeatDelay"))   ; between two copies of an ingredient
global eBrew := G.AddEdit("x289 y128 w37 h15 -E0x200 Right Number Limit5 BackgroundE9C9A2", IniRead(INI, "Main", Wd.delayKey, Wd.delayDef))
eBrew.OnEvent("Change", (*) => IniWrite(eBrew.Value, INI, "Main", Wd.delayKey))   ; Brew ms / Forge ms
DllCall("SetWindowPos", "ptr", bg.Hwnd, "ptr", 1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)  ; bg to bottom

gx := IniRead(INI, "Main", "WinX", ""), gy := IniRead(INI, "Main", "WinY", "")
G.Show("w" W " h" H (gx != "" ? " x" gx " y" gy : "") (SAEnabled ? "" : " Hide"))
ApplyRegion()
OnExit(Cleanup)
OnMessage(0x201, RLTP(OnClick))        ; WM_LBUTTONDOWN
OnMessage(0x204, RLTP(OnRClick))       ; WM_RBUTTONDOWN

global EyeMenu := Menu()
EyeMenu.Add("Default Mode", (*) => SetEyeMode("Default"))
EyeMenu.Add("Downwards", (*) => SetEyeMode("Downwards"))
EyeMenu.Add()                                            ; separator line
EyeMenu.Add("Alchemist", (*) => SetMacroMode("Alchemist"))
EyeMenu.Add("Blacksmith", (*) => SetMacroMode("Blacksmith"))

; ------------------------------ Recipe popup --------------------------------
; one dropdown per macro; Pop / PopRows / PopH point at the current one
global PopW := 224, PopH := 0, PopRows := Map(), Pop := ""
for m, b in Books
    BuildPop(b, m = "Blacksmith")
UsePop()
UsePop() {
    global Pop := Books[Mode].pop, PopRows := Books[Mode].popRows, PopH := Books[Mode].popH
}
BuildPop(book, smith) {
    global Pop, PopH
    Pop := Gui("+AlwaysOnTop -Caption +ToolWindow -MinimizeBox -MaximizeBox -DPIScale +Owner" G.Hwnd)
    Pop.BackColor := "E6AB71"                  ; 1 px copper edge around the list
    Pop.MarginX := 0, Pop.MarginY := 0
    Pop.SetFont("s11 bold", RLFontName)
    PopH := 1, rows := Map()
    ; "Bulk" (and for weapons "Silver") sit at the top, above their own separator
    tops := [["    Bulk…", (*) => OpenBulk()]]
    if smith
        tops.Push(["    Silver…", (*) => OpenSilver()])
    for t in tops {
        r := Pop.AddText("x1 y" PopH " w" (PopW - 2) " h27 +0x200 Background2A1F14 cFFDDA2", t[1])
        r.OnEvent("Click", t[2])
        Buttons[r.Hwnd] := {ctl: r, normal: "2A1F14", hover: "5A4632"}
        PopH += 27
    }
    PopSeparator()
    for name in book.order {
        if name = "---" {
            PopSeparator()
            continue
        }
        r := Pop.AddText("x1 y" PopH " w" (PopW - 2) " h27 +0x200 Background2A1F14 cFFF8EE", "    " name)
        r.OnEvent("Click", PickRecipe.Bind(name))
        Buttons[r.Hwnd] := {ctl: r, normal: "2A1F14", hover: "5A4632"}
        rows[name] := r
        PopH += 27
    }
    PopH += 1
    book.pop := Pop, book.popRows := rows, book.popH := PopH
}

; ------------------------------ Overlays ------------------------------------
; crosshairs (user, 2026-11-30): menu-styled copper crosshairs with a pixel-art icon at the top right: a cauldron
; (water) + a wooden spoon (handle) for potions, an anvil + a hammer for weapons. Drawn by img\make-markers.ahk.
global Markers := Map("Cauldron", MakeMarker(IMGDIR "\cauldron.png", 64), "Handle", MakeMarker(IMGDIR "\handle.png", 60)
    , "Anvil", MakeMarker(IMGDIR "\anvil.png", 64), "Hammer", MakeMarker(IMGDIR "\hammer.png", 60))
global Sel := Gui("+AlwaysOnTop -Caption +ToolWindow -MinimizeBox -MaximizeBox +E0x80020 -DPIScale")
Sel.BackColor := "E6AB71"
Sel.Show("NA x-100 y-100 w1 h1")
DllCall("SetLayeredWindowAttributes", "ptr", Sel.Hwnd, "uint", 0, "uchar", 90, "uint", 2)
Sel.Hide()

Hotkey "*LButton", LDown, "Off"
Hotkey "*Esc", EscDown, "Off"

RefreshMarkers()
ShowRecipeSummary()
SetTimer RLTP(HoverCheck), 40
SetTimer RLTP(KeepRestored), 300

; ------------------------------ Hotkeys -------------------------------------
; (no start key: user, 2026-12-04: MAKE only; F6 is the Kill Counter's)
#HotIf SAEnabled
F8:: {
    global StopReq
    if Running
        StopReq := true, Status("Stopping…", K.warn)
}
#HotIf                                   ; don't let SAEnabled leak into hotkeys defined after this file

; ============================================================================
;  Clicks / hover
; ============================================================================
OnClick(wParam, lParam, msg, hwnd) {
    if hwnd != G.Hwnd && hwnd != bg.Hwnd {
        if (p := PanelOf(hwnd))           ; one of the popups
            return PanelClick(p)
        return
    }
    z := ZoneUnderMouse()            ; buttons always win over dragging
    Sink.Focus()
    if z = "Eye" {
        SetTimer(RLTP(EyePress), -1)       ; click = toggle, drag = move
        return 0
    }
    if z != "" {
        SetTimer(DoZone.Bind(z), -1)
        return 0
    }
    if InPanel()
        PostMessage 0xA1, 2, , , G   ; drag from the main panel background
    return 0
}

; right-click the eye = choose where it sits
OnRClick(wParam, lParam, msg, hwnd) {
    if IsObject(IngP) && (hwnd = IngP.gui.Hwnd || hwnd = IngP.pic.Hwnd) {     ; Ingredients / Ingots tab
        if (name := IngRowAt(IngP)) != ""
            SetTimer(TeachOne.Bind(name), -1)
        return 0
    }
    if hwnd != G.Hwnd && hwnd != bg.Hwnd
        return
    if ZoneUnderMouse() != "Eye"
        return 0
    SetTimer(RLTP(ShowEyeMenu), -1)
    return 0
}

ShowEyeMenu() {
    EyeMenu.Uncheck("Default Mode"), EyeMenu.Uncheck("Downwards")
    EyeMenu.Check(EyeMode = "Downwards" ? "Downwards" : "Default Mode")
    EyeMenu.Uncheck("Alchemist"), EyeMenu.Uncheck("Blacksmith")
    EyeMenu.Check(Mode)
    EyeMenu.Show()
}

; switches the whole window between the potion and the weapon macro
SetMacroMode(m) {
    global Mode
    if m = Mode
        return
    if Running || SetMode != "" || TeachName != ""
        return Status("Finish what's running first", K.warn)
    IniWrite eBrew.Value, INI, "Main", Wd.delayKey
    Pop.Hide()
    HidePanels()
    Mode := m
    IniWrite m, INI, "Main", "Mode"
    UseBook()
    UsePop()
    eBrew.Value := IniRead(INI, "Main", Wd.delayKey, Wd.delayDef)   ; Brew ms / Forge ms
    RefreshMarkers()
    ApplyRegion()                        ; the right tab's badge differs per macro
    ShowRecipeSummary()
}

SetEyeMode(mode) {
    global EyeMode
    if mode = EyeMode
        return
    EyeMode := mode
    IniWrite mode, INI, "Main", "EyeMode"
    UseLayout()
    ApplyRegion()
    Render()
}

EyePress() {
    MouseGetPos &sx, &sy
    while GetKeyState("LButton", "P") {
        MouseGetPos &cx, &cy
        if Abs(cx - sx) > 4 || Abs(cy - sy) > 4 {
            PostMessage 0xA1, 2, , , G
            return
        }
        Sleep 10
    }
    ToggleShown()
}

InPanel() {
    MouseGetPos &mx, &my
    WinGetPos &gx, &gy, , , G
    cx := mx - gx, cy := my - gy
    return Shown && cx >= 40 && cx < 480 && cy >= 40 && cy < 120
}

DoZone(z) {
    switch z {
        case "SetA": StartSet(Wd.A)
        case "SetB": StartSet(Wd.B)
        case "Teach": TeachItems()
        case "Bag": ToggleIngredients()
        case "Alch": Mode = "Blacksmith" ? CycleSkill() : ToggleDouble()
        case "Recipe": ShowRecipeMenu()
        case "Make": MakeClicked()
    }
}

ZoneUnderMouse() {
    MouseGetPos &mx, &my, &win
    if win != G.Hwnd
        return ""
    WinGetPos &gx, &gy, , , G
    cx := mx - gx, cy := my - gy
    if HoverZone = "Status" && Shown && cx >= 58 && cx < 462 && cy >= 120 && cy < 149
        return "Status"              ; stays open while the mouse is on the stretched tab
    for k, r in Zones {
        if !Shown && k != "Eye"
            continue
        if cx >= r[1] && cx < r[1] + r[3] && cy >= r[2] && cy < r[2] + r[4]
            return k
    }
    return ""
}

HoverCheck() {
    if !SAEnabled
        return
    global HoverZone
    static lastCtl := 0
    z := ZoneUnderMouse()
    if z != HoverZone {
        wasStatus := HoverZone = "Status"
        if z = "Make" && !Running                    ; before MAKE: how to stop (user, 2026-11-30)
            ToolTip "MAKE starts.  F8 stops making at any time."
        else if HoverZone = "Make"
            ToolTip
        HoverZone := z
        if wasStatus || z = "Status" {
            eDelay.Visible := eDouble.Visible := eBrew.Visible := (z != "Status")
            ApplyRegion()
        }
        Render()
    }
    PanelsHover()
    MouseGetPos , , , &ctl, 2
    if ctl != lastCtl {
        if lastCtl && Buttons.Has(lastCtl)
            Paint(Buttons[lastCtl], false)
        if ctl && Buttons.Has(ctl)
            Paint(Buttons[ctl], true)
        lastCtl := ctl
    }
}

; Windows can still minimize borderless windows (Win+D, fullscreen games),
; which turns them into little white bars in the bottom-left. Undo that.
KeepRestored() {
    if !SAEnabled
        return
    wins := [G]
    for which in [Wd.A, Wd.B]
        if Shown && IsObject(Pos[which])
            wins.Push(Markers[which])
    for w in wins
        try if WinGetMinMax(w) = -1
            WinRestore(w)
}

Paint(b, hi) {
    b.ctl.Opt("Background" (hi ? b.hover : b.normal))
    b.ctl.Redraw()
}

; ============================================================================
;  Macro
; ============================================================================
MakeClicked(*) {
    global StopReq
    if Running {
        StopReq := true
        Status("Stopping…", K.warn)
        return
    }
    RunMacro()
}

; MAKE / F6: the potion in the dropdown, the amount in the box
RunMacro() {
    amt := Integer(eAmt.Value || 0)
    if amt < 1
        return Status("Enter an amount", K.warn)
    RunJobs([[Recipe, amt]])
}

; jobs = [[potion, amount], ...]. With Alchemist each brew makes 2, so an
; amount needs Ceil(amount / 2) brews (3 -> 2, 5 -> 3, 9 -> 5).
RunJobs(jobs, bulk := false) {
    global Running, StopReq, Recipe
    if Running || SetMode != "" || TeachName != ""
        return
    for which in [Wd.A, Wd.B]
        if !IsObject(Pos[which])
            return Status("Set the " which " first", K.warn)
    for j in jobs
        for ing in Recipes[j[1]]
            if !FileExist(ITEMDIR "\" ing[1] ".png")
                return Status("No picture for " ing[1] " - Teach", K.warn)
    if !WinExist("ahk_group Roblox")
        return Status("Roblox isn't open", K.warn)
    WinActivate
    if !WinWaitActive("ahk_group Roblox", , 2)
        return Status("Couldn't focus Roblox", K.warn)

    Running := true, StopReq := false
    DllCall("winmm\timeBeginPeriod", "uint", 1)      ; waits to the millisecond (they came out 10-20 ms longer)
    SetMouseDelay -1                                 ; ClickAt has its own waits; only for this run
    SetKeyDelay -1, 30
    ItemAt.Clear()
    ToolTip "Making...  F8 stops.", 0, 0
    SetTimer () => ToolTip(), -4000
    SetState("busy")
    total := 0, made := 0, worth := 0
    for j in jobs
        total += Ops(j[2])
    try {
        for ji, j in jobs {
            brews := Ops(j[2])
            loop brews {
                tag := (bulk ? "[" ji "/" jobs.Length "] " : "") j[1] " " A_Index "/" brews
                BrewOnce(j[1], tag)
                try %"TROnBrew"%()                  ; Subclass Training counts it (RLTools)
            }
            made += Doubling() ? brews * 2 : brews    ; odd amounts round up to even
            worth += brews * Price(j[1])
        }
        if Mode = "Blacksmith"
            Status("Done! Forged " made " weapon" (made = 1 ? "" : "s") "  ·  " worth " silver", K.good)
        else
            Status("Done! Made " made " potion" (made = 1 ? "" : "s") " in " total " brew" (total = 1 ? "" : "s"), K.good)
    } catch as e {
        Status(e.Message = "STOP" ? "Stopped" : e.Message, K.warn)
    }
    Running := false
    DllCall("winmm\timeEndPeriod", "uint", 1)
    StopReq := false                                 ; (Subclass Training stops a run at its count: don't leave it set)
    if bulk {                                   ; bulk resets to the default potion / weapon
        Recipe := RecipeOrder[1]
        IniWrite Recipe, INI, "Main", Wd.recipeKey
    }
    SetState("idle")
}

; one trip to the cauldron: every ingredient in, hands emptied, handle pulled.
; When the last of an ingredient goes in, its slot empties and every item after it moves one place left, a
; moment later (user, test run 10: the next ingredient was then picked from its old place = the wrong item). So
; after selecting an ingredient it checks it really is in hand: a held item looks different, so if its picture is
; still there to see, the click hit something else; it's clicked again where it is now.
BrewOnce(potion, tag) {
    for ing in Recipes[potion] {
        ; select the item once (searched fresh - items can move), then click
        ; the water once per copy; a held item looks different in the
        ; inventory, so it isn't searched for again while held
        p := FindItem(ing[1])
        ClickAt(p[1], p[2])
        t := A_TickCount
        Status(tag "  adding " ing[2] "× " ing[1], K.text)       ; (drawn during the wait, not on top of it)
        Wait(StepDelay() - (A_TickCount - t))
        SelectCheck(ing[1], p)
        loop ing[2] {
            if A_Index > 1                              ; the next copy: the DOUBLE box
                Wait(RepeatDelay())                     ; (user, 2026-12-08)
            ClickAt(Pos[Wd.A][1], Pos[Wd.A][2])         ; cauldron water / anvil surface
            Wait(StepDelay())
        }
    }
    ; empty your hands so the handle can be pulled: pressing a hotbar key
    ; twice equips that slot and then puts it away again
    Status(tag "  emptying hands", K.text)
    loop 2 {
        Send "{" EmptyHandsKey "}"
        Wait(StepDelay())
    }
    Status(tag "  " Wd.verb, K.text)
    ClickAt(Pos[Wd.B][1], Pos[Wd.B][2])                 ; handle / hammer
    CountsUsed(potion)
    Wait(BrewDelay())
}

; Sleeps in small slices so F8 / STOP reacts fast, and pauses whenever Roblox
; is not the focused window (the macro only ever acts on Roblox).
Wait(ms) {
    end := A_TickCount + ms
    loop {
        Guard()
        left := end - A_TickCount
        if left <= 0
            return
        if left > 20
            Sleep 10
        else {                                       ; the last bit exactly: Sleep rounds up to 15.6 ms
            DllCall("Sleep", "uint", Min(left, 4))
            Sleep -1
        }
    }
}
SABusy() => IsSet(Running) && Running                ; making: the screen watchers pause (one script = one thing at a time)

Guard() {
    if StopReq
        throw Error("STOP")
    if WinActive("ahk_group Roblox")
        return
    prevMsg := StatusMsg, prevCol := StatusCol
    SetState("paused")
    Status("Paused - click into Roblox", K.warn)
    loop {
        if StopReq
            throw Error("STOP")
        if !WinExist("ahk_group Roblox")
            throw Error("Roblox was closed")
        if WinActive("ahk_group Roblox")
            break
        Sleep 100
    }
    SetState("busy")
    Status(prevMsg, prevCol)
    Sleep 300
}

; about 65 ms, 30 ms when the mouse is already there (the next copy of an ingredient). It took over 200 (user,
; 2026-12-06: "painfully slow"). Nothing else of RLTools runs in between, so a click is never drawn out.
ClickAt(x, y) {
    Guard()
    was := Critical("On")
    MouseGetPos &mx, &my
    if mx != x || my != y {
        MouseMove x + 1, y, 0
        DllCall("Sleep", "uint", 17)                 ; a game frame
        MouseMove x, y, 0        ; tiny wiggle so Roblox registers the hover
        DllCall("Sleep", "uint", 17)
    }
    Click "Down"
    DllCall("Sleep", "uint", 30)
    Click "Up"
    Critical was
}

; Finds an inventory card by its NAME picture (the count badge isn't part of
; the picture, so changing amounts don't matter). Returns the card's center.
FindItem(name) {
    file := ITEMDIR "\" name ".png"
    sz := ImgSize(file)
    Guard()
    if ItemAt.Has(name) && (p := SearchNear(file, sz, ItemAt[name], sz[1] // 2 + 4, sz[2] // 2 + 4))     ; where it was last time (quick)
        return p
    ; try as-is; if not seen, press ` (inventory probably closed); if still not
    ; seen, press ` again so we don't leave it in the wrong state
    loop 3 {
        if (p := SearchOnce(file, sz))
            return ItemAt[name] := p
        Wait(150)
        if (p := SearchOnce(file, sz))
            return ItemAt[name] := p
        if A_Index < 3 {
            Send "{vkC0}"
            Wait(600)
        }
    }
    throw Error("Can't find " name " - Teach it?")
}

; just after clicking an ingredient: is it in hand? Seen somewhere else in the inventory = no (a held one looks
; different): it moved (an item before it ran out), so click it where it is now. Up to 3 tries.
SelectCheck(name, p) {
    file := ITEMDIR "\" name ".png", sz := ImgSize(file)
    loop 3 {
        ; seen where it was just clicked = in hand but still matching, or the click didn't land: leave it
        ; (it moves one place: the rows round it are enough, not the whole screen)
        if !(q := SearchNear(file, sz, p, 4000, 180)) || Abs(q[1] - p[1]) <= 6 && Abs(q[2] - p[2]) <= 6
            return
        ClickAt(q[1], q[2]), p := q, ItemAt[name] := q
        Wait(StepDelay())
    }
}

; only within rx, ry of the point p (and the window, without the hotbar strip)
SearchNear(file, sz, p, rx, ry) {
    Guard()
    WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
    x1 := Max(wx, p[1] - rx), y1 := Max(wy, p[2] - ry), x2 := Min(wx + ww - 1, p[1] + rx), y2 := Min(wy + Round(wh * 0.9) - 1, p[2] + ry)
    try a := SWInvAreaNow()                          ; the inventory's own width when it's known
    catch
        a := ""
    if IsObject(a) && p[1] > a.x && p[1] < a.x + a.w
        x1 := Max(x1, a.x), x2 := Min(x2, a.x + a.w - 1)
    try
        return ImageSearch(&fx, &fy, x1, y1, x2, y2, "*" Variation " " file) ? [fx + sz[1] // 2, fy + sz[2] // 2] : ""
    return ""
}

global ItemAt := Map()                               ; name -> where its card was last found in this run

SearchOnce(file, sz) {
    Guard()
    WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
    try
        found := InvSearch(&fx, &fy, file)
    catch
        found := false
    return found ? [fx + sz[1] // 2, fy + sz[2] // 2] : ""
}

; Looks for an item picture in the Roblox window, leaving out the hotbar strip at the bottom: an ingredient
; kept on the hotbar would otherwise look like "the inventory is open" and be counted or dragged from there.
; [U] The strip is the bottom 10 % of the window (the hotbar sits along the bottom; the inventory opens above it).
InvSearch(&fx, &fy, file, more := 0) {
    static HOTBAR_FRAC := 0.10
    WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
    bottom := wy + Round(wh * (1 - HOTBAR_FRAC)) - 1
    return ImageSearch(&fx, &fy, wx, wy, wx + ww - 1, bottom, "*" (Variation + more) " " file)
}

ImgSize(file) {
    if ImgCache.Has(file)
        return ImgCache[file]
    h := LoadPicture(file)
    bm := Buffer(32, 0)
    DllCall("GetObject", "ptr", h, "int", bm.Size, "ptr", bm)
    s := [NumGet(bm, 4, "int"), NumGet(bm, 8, "int")]
    DllCall("DeleteObject", "ptr", h)
    return ImgCache[file] := s
}

StepDelay() => Max(30, Integer(eDelay.Value || 150))
RepeatDelay() => Integer(eDouble.Value || 0)         ; DOUBLE: extra wait between two copies (0 = none; user, 2026-12-08)
BrewDelay() => Max(100, Integer(eBrew.Value || 1500))

; ============================================================================
;  Set Cauldron / Set Handle
; ============================================================================
StartSet(which) {
    global SetMode
    if Running || SetMode != "" || TeachName != ""
        return
    SetMode := which
    Render()
    if WinExist("ahk_group Roblox")
        WinActivate
    Status("Click the " (which = Wd.A ? Wd.clickA : Wd.clickB) "  ·  Esc cancels", K.red)
    ; the inventory opens while making: a spot it covers can't be clicked (user, 2026-11-30)
    ToolTip "Click the " (which = Wd.A ? Wd.clickA : Wd.clickB) ". Pick a spot the OPEN INVENTORY won't cover:`n"
        . "open it now (``) and check.  Esc cancels."
    SetTimer RLTP(FollowMouse), 10
    Hotkey "*LButton", "On"
    Hotkey "*Esc", "On"
}

FollowMouse() {
    if SetMode = ""
        return
    MouseGetPos &x, &y
    ShowMarker(SetMode, x, y)
}

LockMarker() {
    global SetMode
    SetTimer RLTP(FollowMouse), 0
    MouseGetPos &x, &y
    which := SetMode, SetMode := ""
    HotkeysOff()
    Pos[which] := [x, y]
    IniWrite x "," y, INI, "Pos", which
    ShowMarker(which, x, y)
    Status(which " set", K.good)
}

ShowMarker(which, x, y) {
    m := Markers[which], s := m.Size
    m.Show("NA x" (x - s // 2) " y" (y - s // 2) " w" s " h" s)
}

RefreshMarkers() {
    for which, p in Pos
        if SAEnabled && !SAHidden && Shown && IsObject(p) && (which = Wd.A || which = Wd.B)
            ShowMarker(which, p[1], p[2])
        else
            Markers[which].Hide()
}

MakeMarker(file, size) {
    m := Gui("+AlwaysOnTop -Caption +ToolWindow -MinimizeBox -MaximizeBox +E0x80020 -DPIScale")   ; layered + click-through
    m.Size := size
    m.BackColor := "FF00FF"
    m.MarginX := 0, m.MarginY := 0
    m.AddPicture("x0 y0 w" size " h" size, file)
    DllCall("SetLayeredWindowAttributes", "ptr", m.Hwnd, "uint", 0xFF00FF, "uchar", 0, "uint", 1)
    return m
}

; ============================================================================
;  Show / hide (eye tab)
; ============================================================================
ToggleShown() {
    global Shown
    if SetMode != "" || TeachName != ""
        return
    Shown := !Shown
    Pop.Hide()
    if !Shown
        HidePanels()
    UseLayout()
    ApplyRegion()
    RefreshMarkers()
    Render()
}

ApplyRegion() {
    e := EyeBox()
    rgn := RLRgn(e*)
    if Shown {
        parts := [[40, 40, 440, 80], [480, 58, 40, 44]]
        if Mode = "Blacksmith" ? SmithSkill : DoubleBrew          ; the badge on top of the right tab
            parts.Push(Mode = "Blacksmith" ? [484, 50, 38, 16] : [500, 50, 22, 16])
        for k in ["SetA", "SetB", "Teach", "Bag"]
            r := Zones[k], parts.Push([r[1], 12, r[3], 28])
        if HoverZone = "Status"
            parts.Push([58, 121, 404, 28])
        else
            parts.Push(LowBoxes*)
        for r in parts {
            part := RLRgn(r*)
            DllCall("CombineRgn", "ptr", rgn, "ptr", rgn, "ptr", part, "int", 2)   ; RGN_OR
            DllCall("DeleteObject", "ptr", part)
        }
    }
    DllCall("SetWindowRgn", "ptr", G.Hwnd, "ptr", rgn, "int", 1)
}

ToggleDouble() {
    global DoubleBrew := !DoubleBrew
    IniWrite DoubleBrew ? 1 : 0, INI, "Main", "Alchemist"
    ApplyRegion()                        ; show / hide the 2x badge
    Status(DoubleBrew ? "Alchemist on: each brew makes 2 potions" : "Alchemist off", DoubleBrew ? K.red : K.dim)
    RepaintPanels()
}

; anvil tab (weapons): no skill -> Advanced Smith (1.166x) -> Lapidarist (1.33x)
CycleSkill() {
    global SmithSkill := Mod(SmithSkill + 1, 3)
    IniWrite SmithSkill, INI, "Main", "SmithSkill"
    ApplyRegion()                        ; show / hide the multiplier badge
    Status(SmithSkill ? SkillNames[SmithSkill + 1] ": weapons sell for " SkillMults[SmithSkill + 1] "×" : "No smith skill: base sell prices"
        , SmithSkill ? K.red : K.dim)
    RepaintPanels()
}

RepaintPanels() {
    for h, p in Panels
        if PanelVisible(p)
            PanelRender(p)
}


; ============================================================================
;  Teach - drag a box around an item's name to (re)make its picture
; ============================================================================
TeachItems() {
    global TeachName, TeachDone
    if Running || SetMode != "" || TeachName != ""
        return
    ; teach only the ingredients that have no picture yet; if all have one,
    ; re-teach every ingredient of this potion
    names := [], missing := [], seen := Map()
    for ing in Recipes[Recipe]
        if !seen.Has(ing[1]) {
            seen[ing[1]] := 1, names.Push(ing[1])
            if !FileExist(ITEMDIR "\" ing[1] ".png")
                missing.Push(ing[1])
        }
    if missing.Length
        names := missing
    if WinExist("ahk_group Roblox")
        WinActivate
    Hotkey "*LButton", "On"
    Hotkey "*Esc", "On"
    cancelled := false
    SetTimer RLTP(TeachTip), 15
    for i, name in names {
        TeachName := name, TeachDone := false
        global TeachStep := i "/" names.Length
        Status("Teach " TeachStep ": box the " name " card", K.red)
        while !TeachDone && TeachName != ""
            Sleep 50
        if TeachName = "" {
            cancelled := true
            break
        }
    }
    TeachName := ""
    ToolTip
    HotkeysOff()
    ImgCache.Clear()
    Status(cancelled ? "Teach cancelled" : "Item pictures saved", cancelled ? K.warn : K.good)
}

TeachDrag() {
    global TeachDone, TeachDragging := true
    ToolTip                                ; keep the hint out of the way / out of the picture
    MouseGetPos &sx, &sy
    x := sx, y := sy, w := 1, h := 1
    Sel.Show("NA x" x " y" y " w1 h1")
    while GetKeyState("LButton", "P") {
        MouseGetPos &cx, &cy
        x := Min(sx, cx), y := Min(sy, cy), w := Abs(cx - sx) + 1, h := Abs(cy - sy) + 1
        Sel.Move(x, y, w, h)
        Sleep 10
    }
    Sel.Hide()
    if w >= 6 && h >= 6 && TeachName != "" {      ; TeachName is cleared if the feature was switched off mid-drag
        Sleep 80
        ; the picture is trimmed to just the name text (badge + background dropped)
        if SaveItemPicture(x, y, w, h, ITEMDIR "\" TeachName ".png")
            TeachDone := true
        else
            Status("No item name in that box - try again", K.warn)
    }
    TeachDragging := false
}

TeachTip() {
    if TeachName = "" {
        ToolTip
        return SetTimer(RLTP(TeachTip), 0)
    }
    if TeachDragging {                     ; hidden while dragging and capturing
        ToolTip
        return
    }
    ; sits above-left of the cursor so it never covers the cards you're boxing
    MouseGetPos &x, &y
    ToolTip "Drag a box around the  " TeachName "  card  (" TeachStep ")  ·  Esc = cancel", x - 120, y - 48
}

; ============================================================================
;  Shared hotkey handlers
; ============================================================================
LDown(*) {
    if SetMode != ""
        LockMarker()
    else if TeachName != ""
        TeachDrag()
}

EscDown(*) {
    global SetMode, TeachName
    if SetMode != "" {
        SetTimer RLTP(FollowMouse), 0
        SetMode := ""
        RefreshMarkers()
        HotkeysOff()
        Status("Cancelled", K.warn)
    } else if TeachName != "" {
        TeachName := ""
    }
}

HotkeysOff() {
    Hotkey "*LButton", "Off"
    Hotkey "*Esc", "Off"
    ToolTip
}

; ============================================================================
;  Recipe dropdown
; ============================================================================
ShowRecipeMenu() {
    if Running
        return
    if WinExist("ahk_id " Pop.Hwnd) {
        Pop.Hide()
        return
    }
    for name, row in PopRows {
        row.SetFont("c" (name = Recipe ? "FFDDA2" : "FFF8EE"))
        row.Redraw()
    }
    WinGetPos &gx, &gy, , , G
    py := gy + 110
    MonitorGetWorkArea(MonitorUnder(gx, gy), , , , &bottom)
    if py + PopH > bottom                ; not enough room below - open upwards
        py := Max(0, gy + 58 - PopH)
    Pop.Show("x" (gx + 54) " y" py " w" PopW " h" PopH)
    DllCall("SetWindowRgn", "ptr", Pop.Hwnd, "ptr", RLRgn(0, 0, PopW, PopH, 2), "int", 1)
    SetTimer RLTP(PopWatch), 100
}

PopWatch() {
    if !WinExist("ahk_id " Pop.Hwnd)
        return SetTimer(RLTP(PopWatch), 0)
    if !WinActive("ahk_id " Pop.Hwnd) {
        Pop.Hide()
        SetTimer RLTP(PopWatch), 0
    }
}

; separator: a lighter line inset from both sides of the list
PopSeparator() {
    global PopH
    Pop.AddText("x1 y" PopH " w" (PopW - 2) " h5 Background2A1F14")
    Pop.AddText("x1 y" (PopH + 5) " w13 h1 Background2A1F14")
    Pop.AddText("x14 y" (PopH + 5) " w" (PopW - 28) " h1 BackgroundE6AB71")
    Pop.AddText("x" (PopW - 14) " y" (PopH + 5) " w13 h1 Background2A1F14")
    Pop.AddText("x1 y" (PopH + 6) " w" (PopW - 2) " h5 Background2A1F14")
    PopH += 11
}

PickRecipe(name, *) {
    global Recipe := name
    Pop.Hide()
    IniWrite name, INI, "Main", Wd.recipeKey
    ShowRecipeSummary()
}

ShowRecipeSummary() {
    s := ""
    for ing in Recipes[Recipe]
        s .= (s = "" ? "" : ", ") ing[2] "× " ing[1]
    if SellOf.Has(Recipe)
        s .= "  ·  sells " Price(Recipe) "s"
    Status(s)
}

; ============================================================================
;  State / status  (each change redraws the UI)
; ============================================================================
SetState(s) {
    global State := s
    Render()
}

Status(msg, col := "") {
    global StatusMsg := msg, StatusCol := (col = "" ? K.dim : col)
    Render()
}

; ============================================================================
;  Renderer - draws the whole UI with GDI+ in the Rogue Lineage style (lib\RLStyle.ahk)
; ============================================================================
Render() {
    if !IsSet(bg) || !IsSet(Zones)
        return
    pBmp := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", W, "int", H, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &pBmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", pBmp, "ptr*", &g)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 3)          ; pixel-sharp shapes
    DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", g, "int", 5)
    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", K.win)
    hz := HoverZone

    if Shown {
        ; --- main panel, then the tabs around it as their own boxes
        RLFrame(g, 40, 40, 440, 80)
        Tab(g, "SetA", Wd.tabA, IsObject(Pos[Wd.A]), SetMode = Wd.A)
        Tab(g, "SetB", Wd.tabB, IsObject(Pos[Wd.B]), SetMode = Wd.B)
        Tab(g, "Teach", "Teach", false, TeachName != "")
        Tab(g, "Bag", Wd.bag, false, PanelVisible(IngP))

        ; --- 2x beaker / smith skill tab on the right, with a number-tab badge when on
        RLBox(g, 480, 58, 40, 44, hz = "Alch" ? "hover" : "normal")
        if Mode = "Blacksmith" {
            PixelAnvil(g, 488, 72, SmithSkill)
            if SmithSkill
                Badge(g, 484, 50, 38, SmithSkill = 2 ? "1.33×" : "1.17×")
        } else {
            PixelBeaker(g, 485, 63, DoubleBrew)
            if DoubleBrew
                Badge(g, 500, 50, 22, "2×")
        }

        RLText(g, Wd.pick, 56, 43, 160, 18, 11, RL.gold, 0)
        RLText(g, "AMOUNT", 290, 43, 80, 18, 11, RL.gold, 0)
        RLBox(g, 54, 62, 224, 44, hz = "Recipe" ? "hover" : "input")
        RLText(g, Recipe, 68, 62, 176, 44, 17, RL.ink, 0)
        RLPixelArt(g, ["X.....X", "XX...XX", ".XX.XX.", "..XXX..", "...X..."], 252, 79, 2, Map("X", RL.ink))
        RLBox(g, 288, 62, 76, 44, "input")

        ; --- MAKE / STOP
        RLBox(g, 374, 54, 96, 54, hz = "Make" ? "hover" : "normal")
        RLText(g, Running ? "STOP" : "MAKE", 374, 54, 96, 54, 20, Running ? RL.gem : RL.ink)

        stateCol := State = "busy" ? RL.gem : State = "paused" ? 0xFFC98A1A : RL.green
        if hz = "Status" {
            ; --- status stretched across the whole bottom row so it's fully readable
            RLBox(g, 58, 121, 404, 28, "hover")
            RLChamfer(g, 68, 133, 4, 4, 0, stateCol)
            RLText(g, StatusMsg, 80, 121, 376, 28, 13, RLInk(StatusCol), 0)
        } else {
            for b in LowBoxes                            ; the waits, in ms, and the status
                RLBox(g, b*)
            RLText(g, "CLICK", 64, 121, 38, 28, 11, RL.ink, 0)
            RLBox(g, 99, 123, 38, 24, "input")
            RLText(g, "DOUBLE", 149, 121, 50, 28, 11, RL.ink, 0)
            RLBox(g, 195, 123, 38, 24, "input")
            RLText(g, Wd.delayLbl, 245, 121, 44, 28, 11, RL.ink, 0)
            RLBox(g, 286, 123, 43, 24, "input")
            RLChamfer(g, 345, 133, 4, 4, 0, stateCol)
            RLText(g, StatusMsg, 354, 121, 104, 28, 13, RLInk(StatusCol), 0)
        }
    }
    e := EyeBox()
    RLBox(g, e[1], e[2], e[3], e[4], hz = "Eye" ? "hover" : "normal")
    PixelEye(g, e[1] + (e[3] - 22) // 2, e[2] + (e[4] - 14) // 2, Shown)

    RLPicSet(bg, pBmp, K.win)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    DllCall("gdiplus\GdipDisposeImage", "ptr", pBmp)
    for e in [eAmt, eDelay, eDouble, eBrew]
        e.Redraw()
}

; the eye's box: left of the panel (Default) or a raised top tab (Downwards)
EyeBox() {
    e := Zones["Eye"]
    if EyeMode = "Downwards"
        return [e[1], e[2], e[3], Shown ? 40 : 44]
    return [e[1] - 2, e[2], e[3] - 2, e[4]]
}

; small number-tab badge on top of the right tab (like the hotbar's key number)
Badge(g, x, y, w, s) {
    RLBox(g, x, y, w, 16, "selected")
    RLText(g, s, x, y + 1, w, 15, 11, RL.ink)
}

; status colours are picked for the dark popups (K); on peach, use darker ones
RLInk(col) {
    switch col {
        case K.good: return 0xFF2F6B2F
        case K.warn: return 0xFF8A5A00
        case K.red:  return RL.gem
        default:     return RL.ink
    }
}

; top tab: its own Menu-style box. Selected while that mode is active.
Tab(g, zone, label, done, active) {
    r := Zones[zone]
    RLBox(g, r[1], 12, r[3], 28, active ? "selected" : HoverZone = zone ? "hover" : "normal")
    if done
        RLChamfer(g, r[1] + 9, 24, 4, 4, 0, RL.green)
    RLText(g, label, r[1] + (done ? 8 : 0), 12, r[3] - (done ? 8 : 0), 28, 13, RL.ink)
}

PixelEye(g, x, y, open) {
    static openRows := ["....XXX....", "..XX...XX..", ".X..RRR..X.", "X..RRWRR..X", ".X..RRR..X.", "..XX...XX..", "....XXX...."]
    static shutRows := ["...........", "...........", "D.........D", ".DD.....DD.", "...DDDDD...", "..D..D..D..", "..........."]
    RLPixelArt(g, open ? openRows : shutRows, x, y, 2, Map("X", RL.dark, "R", RL.dark, "W", 0xFFFFFFFF, "D", RL.dark))
}

; pixel-art anvil: dark with no smith skill, gem red with one (the badge shows the multiplier)
PixelAnvil(g, x, y, tier) {
    static rows := [".HHHHHHHHHHH", "OOOOOOOOOOOO", "..OOOOOOOOOO", ".....OOOOO..", "......OOO...", "......OOO..."
        , ".....OOOOO..", "....DDDDDDD."]
    RLPixelArt(g, rows, x, y, 2, Map("O", tier ? RL.gem : RL.dark, "H", RL.shade, "D", RL.dark))
}

; pixel-art flask, 3 px per pixel: red liquid when the 2x tab is on, empty when off
PixelBeaker(g, x, y, on) {
    static rows := ["..OOOOOO..", "...O..O...", "...O..O...", "...O..O...", "..O....O..", ".O......O."
        , "O.LLLLLL.O", "OLLLLHLLLO", "OLLHLLLLLO", "OLLLLLLLLO", ".OOOOOOOO."]
    RLPixelArt(g, rows, x, y, 3, on ? Map("O", RL.dark, "L", RL.gem, "H", RL.fill)
                                    : Map("O", RL.dark, "L", RL.shade, "H", RL.fill))
}

; old text helper, kept for the popups: align 0 left, 1 center, 2 right (style is ignored: always bold)
Txt(g, s, x, y, w, h, size, col, style := 1, align := 1) => RLText(g, s, x, y, w, h, size + 2, col, align)


; ============================================================================
;  Misc
; ============================================================================
ReadPos(name) {
    v := IniRead(INI, "Pos", name, "")
    if v = ""
        return ""
    p := StrSplit(v, ",")
    return [Integer(p[1]), Integer(p[2])]
}

MonitorUnder(x, y) {
    loop MonitorGetCount() {
        MonitorGet A_Index, &l, &t, &r, &b
        if x >= l && x < r && y >= t && y < b
            return A_Index
    }
    return MonitorGetPrimary()
}

Cleanup(*) {
    try {
        WinGetPos &x, &y, , , G
        if x > -10000
            IniWrite(x, INI, "Main", "WinX"), IniWrite(y, INI, "Main", "WinY")
    }
}

; ============================================================================
;  RLTools on/off (the Features tab calls these)
; ============================================================================
SAIsOn() => SAEnabled

SAOn() {
    global SAEnabled := true
    G.Show("NA")
    ApplyRegion()
    RefreshMarkers()
    Render()
}

; stops a run like F8, then hides everything once it has stopped
SAOff() {
    global SAEnabled := false, StopReq
    if SetMode != "" || TeachName != ""
        EscDown(), HotkeysOff()              ; release the mouse capture right away
    try {
        WinGetPos &x, &y, , , G
        IniWrite(x, INI, "Main", "WinX"), IniWrite(y, INI, "Main", "WinY")
    }
    if Running
        StopReq := true
    SetTimer RLTP(SAHideWhenIdle), 100
}

SAHideWhenIdle() {
    if Running || TeachDragging
        return
    SetTimer RLTP(SAHideWhenIdle), 0
    if SAEnabled                      ; switched back on in the meantime
        return
    Pop.Hide()
    HidePanels()
    Sel.Hide()
    G.Hide()
    RefreshMarkers()
}

; RLTools shows its windows only while Roblox (or RLTools itself) is the active window
SAView(show) {
    global SAHidden := !show
    if !SAEnabled
        return
    if show {
        G.Show("NA")
        ApplyRegion()
    } else {
        Pop.Hide()
        HidePanels()
        G.Hide()
    }
    RefreshMarkers()
}
