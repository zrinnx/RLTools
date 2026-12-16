; ============================================================================
;  RLTools  -  Rogue Lineage tools (AutoHotkey v2). Run THIS file.
;  The wrench button opens the menu; the Features tab switches tools on/off.
;  To quit: right-click the tray icon > Exit.
; ============================================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
#DllLoad gdiplus.dll                                  ; (its functions are then looked up once, not at every call)
Persistent
SetWorkingDir A_ScriptDir
CoordMode "Mouse", "Screen"
CoordMode "Pixel", "Screen"
CoordMode "ToolTip", "Screen"
SendMode "Event"
SetKeyDelay 40, 40
SetMouseDelay 15

global RLTVersion := "0.2.42"
; --preview never shows an error box (it runs while the user plays): the error goes to a file and stdout, then it quits
if A_Args.Length && A_Args[1] = "--preview"
    OnError((e, *) => (FileAppend("PREVIEW ERROR " e.Message " " e.Extra " (" e.What ", line " e.Line " in " e.File ")`n"
        , A_Temp "\rltools-preview-error.txt"), ExitApp(3)))
global RLTStayOnTop := []                           ; windows of ours that overlays never slide over
global RLTPreviewFile := ""                           ; set only by --preview (see RLTPreview)
global RLTINI := A_ScriptDir "\settings.ini"          ; RLTools' own settings (features have their own)
global RLTFresh := !FileExist(RLTINI)                 ; the very first start (an update keeps settings.ini)
global RLTLagOn := IniRead(RLTINI, "RLTools", "LagCheck", 0) = 1 && !(A_Args.Length && A_Args[1] = "--preview")   ; core/LagCheck.ahk
#Include %A_LineFile%\..\core\LagCheck.ahk
#Include %A_LineFile%\..\core\RLStyle.ahk
global GdipToken := RLGdipStart()
#Include %A_LineFile%\..\features\Presets\Presets.ahk
#Include %A_LineFile%\..\core\Update.ahk
global RLFontName := RLFontInit(A_ScriptDir "\core\fonts")      ; bundled Source Sans 3, else Segoe UI

; ------------------------------ Features ------------------------------------
global RLTShownNow := true                            ; false while Roblox isn't the active window
global RLTFrameCovered := false                     ; a General Overlay picture is over the health frame's middle
global RLTFade := IniRead(RLTINI, "RLTools", "FadeSpeed", 0)
RLTFade := RLTFade = 1 || RLTFade = 2 ? Integer(RLTFade) : 0
global RLTOverlayNow := true                          ; in-game overlays: RLTShownNow and the game's Menu button shows
global RLTHideOutOfGame := IniRead(RLTINI, "RLTools", "HideOutOfGame", 1) = 1
global RLTHud := {hwnd: 0, bits: 0, at: 0, started: 0, fb: 0, fbAt: 0, fbOn: -1}            ; core/HudRun.ahk: the in-game looks (RLTInGame)
if !(A_Args.Length && A_Args[1] = "--preview")
    OnMessage(0x8071, RLTP(RLTHudSaw)), OnMessage(0x8072, RLTP(RLTHudCold)), OnExit((*) => (RLTHud.hwnd && DllCall("PostMessage", "ptr", RLTHud.hwnd, "uint", 0x8073, "ptr", 0, "ptr", 0), 0))    ; (0: a non-zero answer would stop the exit)
global RLTInGameMiss := 0
#Include %A_LineFile%\..\features\SubclassAutomation\SubclassAutomation.ahk
#Include %A_LineFile%\..\core\Input.ahk
#Include %A_LineFile%\..\core\Pick.ahk
#Include %A_LineFile%\..\features\MenuMacro\MenuMacro.ahk
#Include %A_LineFile%\..\features\BackwardsRun\BackwardsRun.ahk
#Include %A_LineFile%\..\features\GateAutofill\GateAutofill.ahk
#Include %A_LineFile%\..\core\Overlay.ahk
#Include %A_LineFile%\..\core\AskBox.ahk
#Include %A_LineFile%\..\core\Gradient.ahk
#Include %A_LineFile%\..\core\PixelFrames.ahk
#Include %A_LineFile%\..\core\Screen.ahk
#Include %A_LineFile%\..\core\HealthBar.ahk
#Include %A_LineFile%\..\core\SpellIcons.ahk
#Include %A_LineFile%\..\features\SpellWatch\SpellWatch.ahk
#Include %A_LineFile%\..\features\ManaOverlay\ManaOverlay.ahk
#Include %A_LineFile%\..\features\ManaOverlay\Dynamic.ahk
#Include %A_LineFile%\..\features\Cooldowns\Cooldowns.ahk
#Include %A_LineFile%\..\features\External\External.ahk
#Include %A_LineFile%\..\features\CreateMacro\CreateMacro.ahk
#Include %A_LineFile%\..\features\BarOverlay\BarOverlay.ahk
#Include %A_LineFile%\..\features\BarOverlay\ScreenDraw.ahk
#Include %A_LineFile%\..\features\FrostbiteAlert\FrostbiteAlert.ahk
#Include %A_LineFile%\..\features\SubclassTraining\SubclassTraining.ahk
#Include %A_LineFile%\..\features\KillCounter\KillCounter.ahk
#Include %A_LineFile%\..\features\EdictChecklist\EdictChecklist.ahk
#Include %A_LineFile%\..\features\AutoClicker\AutoClicker.ahk
#Include %A_LineFile%\..\features\InvHighlight\InvHighlight.ahk
#Include %A_LineFile%\..\core\Help.ahk
OnExit(RLTExit)                     ; registered after the features' handlers, so it runs after they save
RLTInputInit()
BRInit()
CDInit()
PRApplyMacros()                      ; EXTERNAL macros that should be ON (presets) are started
; Settings > Hotkeys rows: name -> {label, fn, default key}
global RLTHotkeyFns := Map("MenuMacro", {label: "Menu Macro", fn: MMPress, def: ""}
    , "Suspend", {label: "Suspend Backwards Run + Gate Autofill", fn: RLTToggleSuspend, def: "F1"}
    , "KillAdd", {label: "Kill Counter: add a kill", fn: KCAdd, def: "F6"}
    , "KillDied", {label: "Kill Counter: I died", fn: KCDied, def: ""}
    , "ACToggle", {label: "Autoclicker: on / off", fn: ACToggle, def: ""}
    , "MacroRecord", {label: "Create Macro: record / stop", fn: CMRecordKey, def: "F7"}
    , "MacroMark", {label: "Create Macro: wait for this", fn: "", def: "Insert"}        ; (fn "": the recorder and the player read
    , "MacroStop", {label: "Stop a playing macro", fn: "", def: "F8"})                  ;   these two themselves)
for name, h in RLTHotkeyFns
    RLTBindHotkey(name, h.fn, h.def)
SetTimer CMInit, -600                ; the macro panel and the macros' own hotkeys
global RLTCapturing := ""                                  ; hotkey row waiting for a key press
; Settings > Options rows: on/off settings that belong to a feature
global RLTOptions := Map("GAAutoEnter", {label: "Press Enter after filling", get: GAGetAutoEnter, set: GASetAutoEnter}
    , "GASlash", {label: "Press / by itself", get: GAGetSlash, set: GASetSlash
        , mode: {get: GAGetSpeed, set: GASetSpeed, names: ["NORMAL", "FAST", "INSTANT"]}
        , note: ["Needs Gate Autofill's SET UP once (Gate Autofill itself can be off).", "You keep moving: held keys stay held and don't type into the box.", "How fast it sees the box: NORMAL, FAST, INSTANT (the most CPU)."]}
    , "GATypeIt", {label: "Type the name (not paste)", get: GAGetTypeIt, set: GASetTypeIt}
    , "CDMatchFrame", {label: "Cd indicators: DEF. FRAME colour", get: CDGetMatch, set: CDSetMatch
        , note: ["The Cd indicators take the colour of the General Overlay's DEF. FRAME."]}
    , "ExternalOnlyRoblox", {label: "Only work while Roblox is active", get: EXGetOnlyRoblox, set: EXSetOnlyRoblox}
    , "HideOutOfGame", {label: "Hide overlays out of game", get: RLTGetHideOutOfGame, set: RLTSetHideOutOfGame
        , note: ["In menus and loading screens (no Menu button, health bar or lives counters), overlays hide."]}
    , "HotbarSpeed", {label: "Hotbar recolour speed", mode: {get: BLGetSpeed, set: BLSetSpeed, names: ["NORMAL", "FAST", "ULTRA"]}
        , note: ["How fast the recoloured hotbar follows the game.", "ULTRA: at every screen frame (the most CPU)."]}
    , "InventoryHide", {label: "Hidden in the inventory", get: BLGetInvHide, set: BLSetInvHide
        , note: ["In the inventory the General Overlay is hidden completely instead of faded. The hotbar recolour stays."]}
    , "HotbarHold", {label: "Hotbar selection never late", get: BLGetHold, set: BLSetHold
        , note: ["Holds a hotbar key back for a few milliseconds, until your selection colour is in, then lets the game have it.",
        "So the game's white never shows first. Off: the key goes to the game at once (now and then a flash)."]}
    , "ShowInRecordings", {label: "Live recolours in recordings", get: BLGetRec, set: BLSetRec
        , note: ["On: screenshots and recordings show the recoloured bars and hotbar.", "They're read from a copy of the Roblox window then (a little more CPU)."]}
    , "FadeSpeed", {label: "Fade back speed", mode: {get: RLTGetFade, set: RLTSetFade, names: ["NORMAL", "FAST", "ULTRA"]}
        , note: ["How fast the General Overlay is bright again when you close the inventory.", "FAST and ULTRA use more CPU, only while it's faded."]}
    , "SelectionWatching", {label: "Selection Watching", get: SWGetOn, set: SWSetOn, mode: {get: SWGetSpeed, set: SWSetSpeed}
        , note: ["Off disables the potion cooldown. The spell mana overlay then only counts", "spells in hotbar slots (the keys you press). On costs a little speed (fine on most PCs).", "HIGH spots a newly selected spell faster and retries until it's found (a bit more CPU).", "ULTRA: nearly instant, for dynamic ranges (the most CPU)."]}
    , "AutoUpdate", {label: "Auto-update", get: UPGetAuto, set: UPSetAuto
        , note: ["Checks online when RLTools starts and asks before updating.", "WARNING: an update installs new RLTools code that you haven't checked yourself yet."
            , "With any program, that could be dangerous if its download page were ever hacked."
            , "RLTools will never be used maliciously and stays open source: every file is plain text"
            , "you can read. It always asks before an auto-update; nothing updates without your OK."]})

; Settings > Options, in groups (a name missing here still shows, under OTHER)
global RLTOptionGroups := [
    ["OVERLAYS", ["HideOutOfGame", "FadeSpeed", "CDMatchFrame"]],
    ["GENERAL OVERLAY", ["InventoryHide", "HotbarSpeed", "HotbarHold", "ShowInRecordings"]],
    ["SPELLS & POTIONS", ["SelectionWatching"]],
    ["GATE AUTOFILL", ["GAAutoEnter", "GATypeIt", "GASlash"]],
    ["EXTERNAL MACROS", ["ExternalOnlyRoblox"]],
    ["UPDATES", ["AutoUpdate"]]]

; each built-in feature: name, one-line blurb, and its on/off functions ("" = coming soon)
global RLTFeatures := [
    {key: "SubclassAutomation", group: "CRAFTING", name: "Subclass Automation", blurb: "Alchemist and Blacksmith crafting. Prosthetist and Bard later."
        , on: SAOn, off: SAOff, isOn: SAIsOn, view: SAView},
    {key: "MenuMacro", group: "COMBAT", name: "Menu Macro", blurb: "One key opens the menu; waits out combat."
        , on: MMOn, off: MMOff, isOn: MMIsOn, setup: MMSetup},
    {key: "GateAutofill", group: "COMBAT", name: "Gate Autofill", blurb: "Type sk, d1 ... in Gate; it fills the name."
        , on: GAOn, off: GAOff, isOn: GAIsOn, setup: GASetup, extras: GAExtras, extra: GAExtra, blurbFn: GABlurb},
    {key: "BackwardsRun", group: "COMBAT", name: "Backwards Run", blurb: "Double-tap S to run backwards / block run."
        , on: BROn, off: BROff, isOn: BRIsOn},
    {key: "Cooldowns", group: "COMBAT", name: "Cd indicators", blurb: "Dash and potions."
        , on: CDOn, off: CDOff, isOn: CDIsOn, view: CDView, overlay: true, extras: CDExtras, extra: CDExtra},
    {key: "Frostbite", group: "COMBAT", name: "Frostbite Alert", blurb: "A sign flashes when you're freezing."
        , on: FBOn, off: FBOff, isOn: FBIsOn, view: FBView, overlay: true, extras: FBExtras, extra: FBExtra},
    {key: "SubclassTraining", group: "CRAFTING", name: "Subclass Training", blurb: "Plans and counts what to make for each skill."
        , on: TROn, off: TROff, isOn: TRIsOn, extras: TRExtras, extra: TRExtra, blurbFn: TRBlurb},
    {key: "KillCounter", group: "TRACKING", name: "Kill Counter", blurb: "Total, session and per-life kills; a hotkey adds one."
        , on: KCEnable, off: KCDisable, isOn: KCIsOn, extras: KCExtras, extra: KCExtra, blurbFn: KCBlurb},
    {key: "EdictChecklist", group: "TRACKING", name: "Checklists", blurb: "Edicts, classes and your own, with the maths."
        , on: ECEnable, off: ECDisable, isOn: ECIsOn, extras: ECExtras, extra: ECExtra, blurbFn: ECBlurb},
    {key: "AutoClicker", group: "COMBAT", name: "Autoclicker", blurb: "Like 7Clicker: a toggle key, CPS range, hold to click."
        , on: ACEnable, off: ACDisable, isOn: ACIsOn, view: ACView, extras: ACExtras, extra: ACExtra, blurbFn: ACBlurb}]
; ("Advanced mana mechanics" was the spell ranges on the mana bar: built into the mana overlay, row removed 2026-12-01)
; GUI tab rows work like features (same switch, extras, view)
global RLTGuiRows := [
    {key: "ManaOverlay", name: "Mana overlay", blurb: "Your overlay by the mana bar."
        , on: MOOn, off: MOOff, isOn: MOIsOn, view: MOView, overlay: true, extras: MOExtras, extra: MOExtra},
    {key: "BarOverlay", name: "General Overlay (Health bar, etc)", blurb: "Images and bar ticks: health, hunger, tox."
        , on: BOOn, off: BOOff, isOn: BOIsOn, view: BOView, overlay: true, extras: BOExtras, extra: BOExtra},
    {key: "InvHighlight", name: "Inventory Highlighting", blurb: "Frames your chosen items in the open inventory."
        , on: IHOn, off: IHOff, isOn: IHIsOn, view: IHView, overlay: true, extras: IHExtras, extra: IHExtra, blurbFn: IHBlurb}]
RLTAllRows() {
    rows := []
    for list in [RLTFeatures, RLTGuiRows]
        for f in list
            rows.Push(f)
    return rows
}
MODraw()

; ------------------------------ The wrench button ---------------------------
global RLTBtnHover := false
global RLTBtn := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "RLTools")   ; composited: no flicker
RLTBtn.BackColor := "2A1F14"
RLTBtn.MarginX := 0, RLTBtn.MarginY := 0
global RLTBtnPic := RLTBtn.AddPicture("x0 y0 w48 h48 +0xE")
; a fresh install starts at the default spot (tray "Reset to default position"; user, 2026-12-04)
MonitorGet(MonitorGetPrimary(), , , &RLTMonR, &RLTMonB)
bx := IniRead(RLTINI, "RLTools", "BtnX", RLTMonR - 56), by := IniRead(RLTINI, "RLTools", "BtnY", RLTMonB - 56)
RLTBtn.Show("NA x" bx " y" by " w48 h48")
DllCall("SetWindowRgn", "ptr", RLTBtn.Hwnd, "ptr", RLRgn(0, 0, 48, 48), "int", 1)
; tray: hide the button, and its transparency (user, 2026-11-30). The tray's "Open RLTools menu" still works.
global RLTBtnHidden := IniRead(RLTINI, "RLTools", "ButtonHidden", 0) = 1
global RLTParked := []                               ; panels hidden while tabbed out, shown again on return
global RLTBtnAlpha := Integer(IniRead(RLTINI, "RLTools", "ButtonAlpha", 100))
RLTApplyBtnAlpha()
if RLTBtnHidden
    RLTBtn.Hide()

; ------------------------------ The menu ------------------------------------
global RLTW := 560, RLTH := 616
; every tab scrolls with the mouse wheel (user, 2026-11-30), except EXTERNAL, which scrolls its own rows
global RLTScrolledAt := -1000, RLTScroll := Map(), RLTContentEnd := 0, RLTTop := 90
OnMessage(0x20A, RLTP(RLTMenuWheel))
global RLTTabs := ["GUI", "FEATURES", "SETTINGS", "EXTERNAL", "PRESETS"]
global RLTTab := IniRead(RLTINI, "RLTools", "Tab", "FEATURES")
global RLTZones := Map(), RLTHz := ""
global RLTMenu := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000 +Owner" RLTBtn.Hwnd, "RLTools menu")
RLTMenu.BackColor := "2A1F14"
RLTMenu.MarginX := 0, RLTMenu.MarginY := 0
global RLTMenuPic := RLTMenu.AddPicture("x0 y0 w" RLTW " h" RLTH " +0xE")

OnMessage(0x201, RLTP(RLTClick))          ; after the features' own handlers (they ignore our windows)
OnMessage(0x232, RLTP(RLTPanelMoved))     ; WM_EXITSIZEMOVE: a panel remembers where it was dragged
OnMessage(0x18, RLTP(RLTPanelShown))      ; WM_SHOWWINDOW: and is put back there when shown
SetTimer RLTP(RLTHoverCheck), 40
SetTimer RLTP(RLTVisCheck), 150
A_TrayMenu.Insert("1&", "Open RLTools menu", (*) => RLTOpenFromTray())
A_TrayMenu.Insert("2&", "Reset to default position", (*) => RLTResetPositions())
HotIf RLTEscHI
Hotkey "Esc", RLTEscClose
HotIf
A_TrayMenu.Insert("3&", "Hide RLTools button", (*) => RLTSetBtnHidden(!RLTBtnHidden))
global RLTAlphaMenu := Menu()
for pct in [100, 75, 50, 25]
    RLTAlphaMenu.Add(pct " %", RLTSetBtnAlpha.Bind(pct))
A_TrayMenu.Insert("4&", "Button transparency", RLTAlphaMenu)
A_TrayMenu.Insert("5&", "Lag check (60 s)", (*) => RLTLagBegin())
A_TrayMenu.Insert("6&")
SetTimer RLTLagStart, -3000                          ; (only when the lag check is on)
RLTTrayChecks()
A_IconTip := "RLTools"
try TraySetIcon(A_LineFile "\..\core\img\rltools.png")      ; the RL logo (drawn by --preview, button-normal.png)
RLTRenderBtn()

; RLTools.ahk --preview <dir>: draw the button and every menu tab to PNGs, then quit (for checking the look)
if A_Args.Length && A_Args[1] = "--preview"
    RLTPreview(A_Args.Length > 1 ? A_Args[2] : A_Temp), ExitApp()
if RLTFresh                                          ; a fresh install starts with the tutorial open (user, 2026-12-08)
    SetTimer () => HLStart(1), -500
return

RLTPreview(dir) {
    global RLTPreviewFile, RLTTab
    for kind in ["normal", "hover", "selected"] {
        RLTPreviewFile := dir "\button-" kind ".png"
        bmp := RLTCanvas(48, 48, &g), RLTDrawButton(g, kind), RLTShow(bmp, g, RLTBtnPic)
    }
    for t in RLTTabs {
        RLTPreviewFile := dir "\menu-" t ".png", RLTTab := t
        RLTRenderMenu()
    }
    RLTPreviewFile := dir "\menu-SETTINGS-scrolled.png", RLTTab := "SETTINGS", RLTScroll["SETTINGS"] := 9999
    RLTRenderMenu()                                   ; scrolled to the bottom (clamped)
    RLTScroll["SETTINGS"] := 0
    global EXDemo := [A_ScriptDir "\tests\test_external.ahk", A_ScriptFullPath "|PvP", "C:\Gone\Old Macro.ahk|PvP", "macros\Farm.ahk"]
    RLTPreviewFile := dir "\menu-EXTERNAL-demo.png", RLTTab := "EXTERNAL"
    RLTRenderMenu()
    global CMEdit, CMPTop
    EXDemo := []
    loop 12
        EXDemo.Push("macros\" StrSplit("Bank Run|Alt to AFK Spot|Loot Circle|Shinobi", "|")[Mod(A_Index, 4) + 1] " " A_Index ".ahk")
    EXDemo[2] := A_ScriptFullPath, EXDemo[3] .= "|Farming", EXDemo[5] .= "|Farming", EXDemo[7] .= "|PvP"
    global CMDemo := Map("Pins", "m:" EXStored(EXDemo[1]) "|g:PvP", "Groups", "Trinkets", "keys", Map(EXStored(EXDemo[1]), "F6", EXStored(EXDemo[4]), "^F9"))
    CMPTop := 0, CMP.x := A_ScreenWidth - 26, CMP.y := 300, CMP.side := "R", RLTPreviewFile := dir "\macro-panel.png"
    CMPRender()
    global CMPHz := "zrow:2"
    CMP.x := 5, CMP.side := "L", RLTPreviewFile := dir "\macro-panel-left.png"
    CMPRender()
    CMP.x := 800, CMP.y := 0, CMP.side := "T", RLTPreviewFile := dir "\macro-panel-top.png"
    CMPRender()
    CMP.y := A_ScreenHeight - 26, CMP.side := "B", RLTPreviewFile := dir "\macro-panel-bottom.png"
    CMPRender()
    CMP.s := 0.0, CMP.open := false, RLTPreviewFile := dir "\macro-panel-shut.png"
    CMPRender()
    CMP.s := 1.0, CMP.y := 300
    CMPHz := "pin:6", CMP.x := A_ScreenWidth - 26, CMP.side := "R", CMP.open := false, RLTPreviewFile := dir "\macro-panel-hover.png"
    CMPRender()
    CMP.open := true, CMPHz := "", CMP.drag := {k: 7, y: 130, to: 5, after: true, end: false}, RLTPreviewFile := dir "\macro-panel-drag.png"
    CMPRender()
    CMP.drag := "", CMDemo := ""
    CMEdit := {stored: "macros\Alt to AFK Spot.ahk", len: 83000, n: 1240, pics: 1, shot: true, set: Map("camera", "locked", "clicks", 1, "wasd", 1
        , "ping", 100, "repeat", 1, "align", 1, "note", "Stand on the crate and face the gate.", "size", "1920x1080", "turn", 100)}
    RLTPreviewFile := dir "\macro-settings.png"
    CMERender()
    CMAl.path := "macros\Alt to AFK Spot.ahk", CMAl.note := "Stand on the crate, face the gate, zoom all the way out, then start.", CMAl.size := "1280x720", CMAl.mana := 75, CMAl.now := 5
    RLTPreviewFile := dir "\macro-align.png"
    CMAlignDraw()
    CMRec.at := A_TickCount - 75000, CMRec.marks := 2, RLTPreviewFile := dir "\macro-sign.png"
    CMSignDraw()
    EXDemo := ""
    global BOLayers, BOLayersReal := BOLayers
    BOLayers := [BONewTicks(), {kind: "image", file: A_ScriptDir "\features\ManaOverlay\overlays\default.png", div: 0
        , dx: -40, yb: 160, w: 80, h: 60}]
    BOLayers.Push({kind: "ticks", file: A_ScriptDir "\features\ManaOverlay\overlays\default.png", div: 10, dx: -203, yb: 100, w: 406, h: 10})
    global BOPH := BOPanelHeight(), BOSel := 2
    RLTPreviewFile := dir "\baroverlay-panel.png"
    BORenderPanel()
    keep := BOLayers.Clone()
    loop 12
        BOLayers.Push(BONewTicks())
    global BOPH := BOPanelHeight(), BOScroll := 2 * BORowH
    RLTPreviewFile := dir "\baroverlay-panel-scroll.png"
    BORenderPanel()
    global BOLayers := keep, BOScroll := 0, BOPH := BOPanelHeight()
    global BOTkLayer := 1, BOTkH := 70 + 4 * 38 + 30
    BOLayers[1].ticks := [{file: A_ScriptDir "\features\ManaOverlay\overlays\default.png", w: 0, h: 0}, {file: "", w: 0, h: 0}
        , {file: "", w: 6, h: 20}, {file: "", w: 0, h: 0}]
    RLTPreviewFile := dir "\baroverlay-tickeditor.png"
    BOTkRender()
    RLTPreviewFile := dir "\baroverlay-ticks.png"                 ; the ticks layer drawn over a health bar
    bmp := RLTCanvas(440, 60, &g), RLChamfer(g, 15, 16, 410, 28, 0, RL.copper), RLChamfer(g, 17, 18, 406, 24, 0, 0xFFC0392B)
    for t in BOTicks(406, 24, 5)
        RLChamfer(g, 17 + t.x, 18 + t.y, t.w, t.h, 0, RL.dark), RLChamfer(g, 17 + t.x, 18 + t.y, 1, t.h, 0, RL.copper)
    RLTShow(bmp, g, RLTBtnPic)
    BOLayers := BOLayersReal
    for i, secs in [0, 1.6, 0.4] {
        RLTPreviewFile := dir "\cooldown-" i ".png"
        bmp := RLTCanvas(CDW, CDH, &g, 0), CDDraw(g, CDList[1], secs), RLTShow(bmp, g, RLTBtnPic)
    }
    for i, secs in [0, 4.1] {
        RLTPreviewFile := dir "\cooldown-potion-" i ".png"
        bmp := RLTCanvas(CDW, CDH, &g, 0), CDDraw(g, CDFind("Potion"), secs), RLTShow(bmp, g, RLTBtnPic)
    }
    global BOEnabled, CDMatch
    cdWas := [BOLayers, BOEnabled, CDMatch], CDMatch := true, BOEnabled := true       ; in the frame's colour / gradient
    for i, t in [[0xFF2E6FD0, "", 0], [0xFF2E6FD0, "", 1.6], [0, GRReady[1][2], 0], [0, GRReady[1][2], 1.6]] {
        BOLayers := [{kind: "image", file: BODefFrame, tint: t[1], grad: t[2], dx: 0, yb: 0, w: 1, h: 1}], RLTPreviewFile := dir "\cooldown-match-" i ".png"
        bmp := RLTCanvas(CDW, CDH, &g, 0), CDDraw(g, CDList[1], t[3]), RLTShow(bmp, g, RLTBtnPic)
    }
    BOLayers := cdWas[1], BOEnabled := cdWas[2], CDMatch := cdWas[3]
    RLTPreviewFile := dir "\manaoverlay-panel.png"
    MORenderPanel()
    for i, shot in [[55, {name: "Ignis", reg: [85, 100], snap: [50, 60]}, false], [65, {name: "Sagitta Sol", reg: [50, 60], snap: [40, 70]}, true]] {
        RLTPreviewFile := dir "\dynamic-" i ".png"
        bar := {x: 40, y: 20, w: 34, h: 300}
        bmp := RLTCanvas(bar.w + 110, bar.h + 40, &g)
        RLChamfer(g, bar.x - 3, bar.y - 3, bar.w + 6, bar.h + 6, 2, RL.dark), RLChamfer(g, bar.x - 2, bar.y - 2, bar.w + 4, bar.h + 4, 1, RL.copper)
        RLChamfer(g, bar.x, bar.y, bar.w, bar.h, 0, 0xFF524049)
        RLChamfer(g, bar.x, bar.y + bar.h - bar.h * shot[1] // 100, bar.w, bar.h * shot[1] // 100, 0, 0xFF9370DB)
        DMDrawItems(g, DMLayout(bar, shot[1], shot[2], true), 0, 0, shot[2].name, bar)
        RLTShow(bmp, g, RLTBtnPic)
    }
    ; your own bracket pictures (snap top + regular bottom here), not saved
    RLTPreviewFile := dir "\dynamic-brackets.png"
    saved := [DMBr["SnapTop"], DMBr["RegBottom"]]
    DMBr["SnapTop"] := A_LineFile "\..\core\img\rltools.png", DMBr["RegBottom"] := DMBr["SnapTop"]
    bar := {x: 80, y: 40, w: 34, h: 300}
    bmp := RLTCanvas(bar.w + 200, bar.h + 80, &g)
    RLChamfer(g, bar.x, bar.y, bar.w, bar.h, 0, 0xFF524049)
    DMDrawItems(g, DMLayout(bar, 55, {name: "Ignis", reg: [85, 100], snap: [50, 60]}, true), 0, 0, "Ignis")
    RLTShow(bmp, g, RLTBtnPic)
    DMBr["SnapTop"] := saved[1], DMBr["RegBottom"] := saved[2]
    ; the Mana Overlay Builder with demo layers (not saved): ticks, numbers, a text, a range, a turned shape
    global OBLayers, OBSel, OBTickSel
    keepL := OBLayers, keepS := OBSel
    t := OBNew("ticks"), t.name := "Ticks", n := OBNew("numbers"), n.name := "Numbers"
    tx := OBNew("text"), tx.name := "Title", tx.text := "MANA", tx.x := -20, tx.y := -40, tx.w := 74, tx.h := 24
    rg := OBNew("range"), rg.name := "Danger zone", rg.from := 0, rg.to := 20, rg.color := 0xFFBA0000
    sh := OBNew("shape"), sh.name := "Gem", sh.shape := "frame", sh.x := 44, sh.y := 120, sh.w := 20, sh.h := 20, sh.rot := 45
    bx := OBNew("shape"), bx.name := "Band (keeps the bar clear)", bx.shape := "box", bx.x := -14, bx.y := 200, bx.w := 58
    bx.h := 18, bx.color := 0xFFBA0000, bx.mask := 1
    df := OBNew("deframe"), df.name := "Def. Frame", df.color := 0xFFBA0000
    cap := OBNew("shape"), cap.name := "Cap cover (keeps the bar clear)", cap.x := -16, cap.y := -14, cap.w := 62, cap.h := 34
    cap.color := 0xFF3E8E3E, cap.mask := 1
    OBLayers := [tx, sh, bx, cap, t, n, rg, df], OBSel := 8, OBTickSel := 50
    OBFitZoom()
    RLTPreviewFile := dir "\builder-fit.png"
    OBEdRender()
    global OBZoom := 3, OBPanY := -60
    RLTPreviewFile := dir "\builder.png"
    OBEdRender()
    OBSel := 5, RLTPreviewFile := dir "\builder-ticks.png"
    OBEdRender()
    OBExportImage(dir "\export-image.png")            ; EXPORT IMAGE with the demo layers
    OBSel := 0, RLTPreviewFile := dir "\builder-dynamic.png"
    OBEdRender()
    OBLayers := keepL, OBSel := keepS
    global OBPxLayer := tx, OBPxCols := 96, OBPxRows := 64, OBPxBuf := Buffer(96 * 64 * 4, 0)
    loop 96 * 64                                        ; a big demo grid (up to 512 x 512 now)
        NumPut("uint", Mod(A_Index, 7) = 0 ? 0xFFE6AB71 : Mod(A_Index, 5) = 0 ? 0xFF9370DB : 0, OBPxBuf, (A_Index - 1) * 4)
    OBPxFit()
    RLTPreviewFile := dir "\pixel-editor.png"
    OBPxRender()
    ; Subclass Training: Alchemist with a sample plan, then Blacksmith (not saved)
    global TRClass, TRSkill, TRPlan, TRMsg
    keepC := TRClass, keepK := TRSkill
    TRClass := "Alchemist", TRSkill := 2, TRMsg := ""
    TRPlan := {jobs: [["Switch Witch", 6], ["Health Potion", 4], ["Fire Protection", 2]], count: 12}
    RLTPreviewFile := dir "\training-alchemist.png"
    TRRender()
    TRClass := "Blacksmith", TRSkill := 3
    TRPlan := {jobs: [["Steel Sword", 5], ["Steel Spear", 3], ["Bronze Dagger", 4]], count: 12, silver: 158, bars: 31}
    RLTPreviewFile := dir "\training-blacksmith.png"
    TRRender()
    TRClass := keepC, TRSkill := keepK, TRPlan := ""
    RLTPreviewNewArt(dir)
    RLTPreviewFile := dir "\killcounter.png"
    KCRender()
    RLTPreviewFile := dir "\killcounter-icons.png"      ; the ICONS look's three pictures, big
    bmp := RLTCanvas(140, 48, &g)
    for i, k in ["total", "session", "life"]
        KCIcon(g, k, 4 + (i - 1) * 46, 4, 2)
    RLTShow(bmp, g, RLTBtnPic)
    RLTPreviewFile := dir "\killcounter-box-icons-big.png"
    bmp := KCDrawBox([["KILLS", 1234567, "total", ""], ["SESSION", 1234, "session", "12:02:33"], ["THIS LIFE", 3, "life", ""]], true, &w, &h)
    g := 0, DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g), RLTShow(bmp, g, RLTBtnPic)
    RLTPreviewFile := dir "\killcounter-box-icons.png"
    bmp := KCDrawBox([["KILLS", 128, "total", ""], ["SESSION", 14, "session", "1:02:33"], ["THIS LIFE", 3, "life", ""]], true, &w, &h)
    g := 0, DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g), RLTShow(bmp, g, RLTBtnPic)
    RLTPreviewFile := dir "\autoclicker.png"
    ACRender()
    keepIH := IHItems
    global IHItems := [{name: "Lava Bracelet", color: 0xFFFF6A2A, fill: true, on: true, frame: ""}, {name: "Gem", color: 0xFF4FA3FF, fill: false, on: false, frame: ""}]
    global IHH := 150 + IHItems.Length * 40
    RLTPreviewFile := dir "\invhighlight.png"
    IHRender()
    if FileExist(card := A_ScriptDir "\tests\fixtures\inv-card-rogueman.png") {   ; the frame round a real card
        src := RLTLoadImage(card), cp := IHCardParts(RLTBitmapPixels(src))
        RLTPreviewFile := dir "\invhighlight-frame.png"
        bmp := RLTCanvas(240, 100, &g, 0xFF5A6E3A)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
        bmp := RLTCanvas(240, 100, &g, 0xFF1E2A2A)
        FileCopy card, A_Temp "\Preview Card.card.png", 1          ; IHTemplate reads <name>.card.png from IHDir
        global IHDir
        keepDir := IHDir, IHDir := A_Temp
        for i, f in [false, true] {                  ; plain, and with a count tab (+ fill)
            ox := 20 + (i - 1) * 120
            DllCall("gdiplus\GdipDrawImageI", "ptr", g, "ptr", src, "int", ox, "int", 14)
            bdg := f ? {x: 26, y: 58, w: 20, h: 13} : ""
            if f
                RLChamfer(g, ox + 27, 14 + 59, 18, 11, 0, 0xFFFFDDA2), RLText(g, "x4", ox + 27, 14 + 59, 18, 11, 9, RL.ink)
            tp := IHTemplate({name: "Preview Card", color: 0xFFFF5A2A, fill: f}, bdg)
            DllCall("gdiplus\GdipDrawImageI", "ptr", g, "ptr", tp.bmp, "int", ox + cp.text.x + tp.x, "int", 14 + cp.text.y + tp.y)
        }
        IHDir := keepDir
        RLTShow(bmp, g, RLTBtnPic)
        DllCall("gdiplus\GdipDisposeImage", "ptr", src)
    }
    RLTPreviewFile := dir "\invhighlight-items.png"     ; your taught items: each card with its outline
    bmp := RLTCanvas(Max(1, keepIH.Length) * 110 + 20, 110, &g, 0xFF1E2A2A)
    for i, it in keepIH
        if FileExist(IHCardFile(it.name)) && (src := RLTLoadImage(IHCardFile(it.name))) {
            pc := IHCardParts(RLTBitmapPixels(src)), ox := 20 + (i - 1) * 110
            DllCall("gdiplus\GdipDrawImageI", "ptr", g, "ptr", src, "int", ox, "int", 14)
            if IsObject(pc) && IsObject(tp := IHTemplate({name: it.name, color: 0xFFFF5A2A, fill: false}))
                DllCall("gdiplus\GdipDrawImageI", "ptr", g, "ptr", tp.bmp, "int", ox + pc.text.x + tp.x, "int", 14 + pc.text.y + tp.y)
            DllCall("gdiplus\GdipDisposeImage", "ptr", src)
        }
    RLTShow(bmp, g, RLTBtnPic)
    IHItems := keepIH
    for st in [false, true] {
        global ACActive := st
        RLTPreviewFile := dir "\autoclicker-indicator-" (st ? "on" : "off") ".png"
        bmp := RLTCanvas(ACIW, ACIH, &g), ACDrawInd(g), RLTShow(bmp, g, RLTBtnPic)
    }
    ACActive := false
    ; Edict Checklist: empty, a Blademaster one, a Healer one with the spells open, hidden (not saved)
    global ECLists, ECSel, ECOpenSpells, ECShown
    keepE := ECLists, keepSel := ECSel, keepShown := ECShown
    ECLists := [], ECShown := true
    RLTPreviewFile := dir "\edict-empty.png"
    ECRender()
    bm := {file: "", title: "Blademaster run", type: "Blademaster", state: {checked: Map("b1", 1), tally: Map("b2", 87, "pf", 2, "x4", 1, "ac", 18), spells: []}}
    he := {file: "", title: "Healer", type: "Healer", state: {checked: Map("h3", 1), tally: Map("h1", 50, "h6", 2)
        , spells: ["Ignis", "Gelidus", "Celeritas", "Armis", "Velo"]}}
    cu := {file: "", title: "Grip accounts", type: "Custom", state: {checked: Map("s_1_Ubergripaccount_p1", 1, "s_1_Ubergripaccount_p2", 1), tally: Map("ac", 12, "dn", 3, "gear", 0, "i_Valu", 300, "i_Scroom", 8, "silver", 1250), spells: [], goals: []}}
    CLAddGoal(cu.state, CLNewGoal("Uber grip account"))
    ca := {file: "", title: "Bard run", type: "Custom", state: {checked: Map(), tally: Map(), spells: [], goals: []}}
    CLAddGoal(ca.state, CLNewGoal("Cadence")), CLAddGoal(ca.state, {kind: "potion", name: "Feather Feet", n: 30}), CLAddGoal(ca.state, CLOwnLine("50 Scrooms")), CLAddGoal(ca.state, CLOwnLine("Meet at Alana"))
    ECLists := [bm, he, {file: "", title: "Seer try 2", type: "Seer", state: {checked: Map(), tally: Map(), spells: []}}], ECSel := 1
    RLTPreviewFile := dir "\edict-blademaster.png"
    ECRender()
    ECSel := 2, ECOpenSpells := true
    RLTPreviewFile := dir "\edict-healer.png"
    ECRender()
    global ECRowScroll
    ECLists := [cu, ca], ECSel := 1
    for i, at in [0, 420, 900] {
        ECRowScroll := at, RLTPreviewFile := dir "\edict-class-" i ".png"
        ECRender()
    }
    ECSel := 2
    for i, at in [0, 420, 9999] {
        ECRowScroll := at, RLTPreviewFile := dir "\edict-own-" i ".png"
        ECRender()
    }
    ECRowScroll := 0, ECShown := false
    RLTPreviewFile := dir "\edict-hidden.png"
    ECRender()
    ECLists := keepE, ECSel := keepSel, ECShown := keepShown, ECOpenSpells := false
    RLTPreviewFile := dir "\spell-picker.png"
    for tb in ["regular", "mage", "event"] {
        RLTPreviewFile := dir "\spell-picker-" tb ".png"
        global SWPickMode := "spell", SWPickTab := tb, SWPH := SWPickerLayout().h
        SWRenderPicker()
    }
    RLTPreviewFile := dir "\potion-picker.png"
    global SWPickMode := "potion", SWPH := SWPickerLayout().h
    SWRenderPicker()
    global MBBox := {x: 40, y: 40, w: 40, h: 354}
    RLTPreviewFile := dir "\manabar-editor.png"
    bmp := MBRender(&g, &ox, &oy), RLTShow(bmp, g, RLTBtnPic)
    RLTPreviewFile := dir "\menumacro-dots.png"
    bmp := RLTCanvas(30, 10, &g, 0), MMDrawDots(g, 3), RLTShow(bmp, g, RLTBtnPic)
}

; --preview: the gradient editor, DEF. FRAME with gradients in both overlays, both drawing editors (2026-12-06)
RLTPreviewNewArt(dir) {
    global HLAt, RLTPreviewFile
    loop HLSteps.Length {                            ; the tutorial, every step
        HLAt := A_Index, RLTPreviewFile := dir "\tutorial-" Format("{:02}", A_Index) ".png"
        HLRender()
    }
    HLAt := 1
    global RLTPreviewFile, GRNow, GRSel, GRTitle, SDcw, SDch, SDBuf, SDBmp, SDShot, SDShotBmp, SDFr, SDZoom, SDPanX, SDPanY, SDCell, SDTool, SDLayer
    keep := [GRNow, GRSel, GRTitle]
    GRNow := GRParse(GRReady[2][2]), GRSel := 3, GRTitle := "Def. Frame"
    RLTPreviewFile := dir "\gradient-editor.png"
    GRRender()
    GRNow := keep[1], GRSel := keep[2], GRTitle := keep[3]
    RLTPreviewFile := dir "\frame-gradients.png"
    bmp := RLTCanvas(900, GRReady.Length // 2 * 70 + 380, &g, 0xFF38424E)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5), DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    for i, r in GRReady {
        if tb := BOTinted(BODefFrame, r[2])
            DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", tb, "int", 14 + Mod(i - 1, 2) * 440, "int", 8 + (i - 1) // 2 * 70, "int", 416, "int", 56)
        OBDrawBarImage(g, 40 + (i - 1) * 105, GRReady.Length // 2 * 70 + 25, 36, 330, 100, 0, true, r[2])
    }
    RLTShow(bmp, g, RLTBtnPic)
    ; DRAW ON SCREEN over a made-up screen with the health frame in it
    SDcw := 600, SDch := 300, SDLayer := "", SDBuf := Buffer(SDcw * SDch * 4, 0), SDBmp := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", SDcw, "int", SDch, "int", SDcw * 4, "int", 0x26200A, "ptr", SDBuf.Ptr, "ptr*", &SDBmp)
    sb := RLTCanvas(SDcw, SDch, &g, 0xFF26323E)
    RLChamfer(g, 95, 106, 410, 24, 0, 0xFFC8382C), BODrawPic(g, BODefFrame, 92, 94, 416, 56)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    SDShot := RLTBitmapPixels(sb), SDShotBmp := sb
    SDFr := PFNew([{d: SDBlank(), ms: 100}]), SDTool := "pencil"
    global SDStroke := Map(), SDSize := 1
    loop 14
        SDDab(96 + A_Index, 90 - Abs(7 - A_Index) // 2)
    PFAct(SDFr, "copy", SDTake, SDPut, SDBlank, SDCopyPiece, SDRender), SDFr.onion := true
    SDPut(SDBlank())
    global SDStroke := Map()
    loop 14
        SDDab(96 + A_Index, 87 - Abs(7 - A_Index) // 2)
    global SDStroke := ""
    SDZoom := 1200, SDPanX := 86, SDPanY := 78, SDCell := [112, 88]
    RLTPreviewFile := dir "\draw-on-screen.png"
    SDRender()
    SDFree(), SDcw := 0, SDch := 0, SDZoom := 400
    ; the grid editor with frames
    f := A_Temp "\rlt-preview-art", list := []
    loop 3 {
        b := Buffer(16 * 16 * 4, 0), k := A_Index
        loop 8
            NumPut("uint", 0xFFE6AB71, b, ((12 - A_Index) * 16 + 3 + k + A_Index // 2) * 4)
        list.Push({d: b, ms: 120})
    }
    f := PFWrite(f, list, 16, 16)
    global OBPxLayer := {file: f, name: "Pixel Art"}, OBPxDone := BOPixelDone.Bind("")
    OBPxLoad(f), OBPxFit(), PFAct(OBPxFr, "next", OBPxTake, OBPxPut, OBPxBlank, OBPxCopy, OBPxRender), OBPxFr.onion := true
    global OBPxTool := "brighten"
    RLTPreviewFile := dir "\pixel-editor-frames.png"
    OBPxRender()
    OBPxDone := ""
    try FileDelete f
}

; ------------------------------ only while Roblox is the active window ------
RLTOursActive() {
    try return WinGetPID("A") = DllCall("GetCurrentProcessId")
    return false
}

RLTVisCheck() {
    global RLTShownNow, RLTOverlayNow
    static RLTAwayChecks := 0
    want := RLTRobloxActive() || RLTOursActive() || RLTPickPrompt != "" || RLTCapturing != ""
    ; hide only after 3 checks in a row (~450 ms) away, or with no active window at all: a panel that hides
    ; itself (TEACH SPELL, opening another panel) hands the focus to some other window for a moment, and every
    ; panel vanished and came back (user, 2026-12-04)
    if !want && RLTShownNow {
        if !WinExist("A") || ++RLTAwayChecks < 3
            want := true
    } else
        RLTAwayChecks := 0
    ov := want && RLTInGame()
    if want != RLTShownNow {
        RLTShownNow := want
        if want {
            if !RLTBtnHidden
                RLTBtn.Show("NA")                    ; the menu stays closed: it only opens when you click the button
            RLTUnparkPanels()                        ; panels that were open come back (user, 2026-11-30)
        } else {
            RLTParkPanels()                          ; open panels hide, but stay open for when you tab back
            RLTBtn.Hide()
            RLTRenderBtn()
        }
        for f in RLTAllRows()
            if f.HasProp("view") && !f.HasProp("overlay")
                f.view.Call(want)
    }
    if ov != RLTOverlayNow {
        RLTOverlayNow := ov
        for f in RLTAllRows()
            if f.HasProp("view") && f.HasProp("overlay")
                f.view.Call(ov)
    }
}

; ------------------------------ in game: the game's Menu button or health bar is on screen ------
; In-game overlays (cooldowns, mana overlay, Menu Macro dots) hide when it isn't, e.g. in the main menu or
; while loading. The button: copper border + peach fill (RL.copper / RL.fill, measured from the game),
; centre 321 px from the window's right edge and 78 px down at 1080p [U: scaling]. A generous area is
; searched for both colours. Settings > Options can turn this off. Hides only after 2 misses in a row.
RLTGetHideOutOfGame() => RLTHideOutOfGame
RLTSetHideOutOfGame(on) {
    global RLTHideOutOfGame := on
    if !on
        RLTOverlaySetDim(false)                      ; no in-game check any more: full strength
    IniWrite on ? 1 : 0, RLTINI, "RLTools", "HideOutOfGame"
}

; SETTINGS > OPTIONS: how often it looks whether the health bar is back while the overlays are faded (user, 2026-12-08):
; 0 NORMAL (with RLTVisCheck only), 1 FAST, 2 ULTRA
RLTGetFade() => RLTFade
RLTSetFade(n) {
    global RLTFade := Mod(n, 3)
    IniWrite RLTFade, RLTINI, "RLTools", "FadeSpeed"
}
RLTFadeTick() {
    if !RLTOverlayDim || !RLTFade || !RLTOverlayNow
        return SetTimer(RLTP(RLTFadeTick), 0)
    if SABusy() || (RLTHudFresh() ? RLTHud.bits & 3 = 2 : !RLTCountersSeen() && RLTInventorySeen())
        return
    RLTOverlaySetDim(false), SetTimer(RLTP(RLTFadeTick), 0)
    BLSync()                                         ; the live recolours too, at once
}

; The looks are done by core/HudRun.ahk, a small program of its own (2026-12-10): each waits for a screen frame, and up to
; four every 0.15 s held up RLTools. It posts what it saw (0x8071); with no fresh word from it, RLTools looks itself.
RLTHudCold(wParam, lParam, *) {                      ; Frostbite Alert's look (FBTick)
    RLTHud.fb := wParam, RLTHud.fbAt := A_TickCount
    return 0
}
RLTHudSaw(wParam, lParam, msg, hwnd) {
    if lParam != RLTHud.hwnd                          ; (a new copy of it: tell it about Frostbite again)
        RLTHud.fbOn := -1
    RLTHud.bits := wParam, RLTHud.at := A_TickCount, RLTHud.hwnd := lParam
    return 0
}
RLTHudFresh() {
    if A_TickCount - RLTHud.at < 3000                ; (it says something every 0.5 s; a busy RLTools may read it late)
        return true
    if A_TickCount - RLTHud.started > 10000 && !(A_Args.Length && A_Args[1] = "--preview") {   ; (gone or never started)
        RLTHud.started := A_TickCount
        try Run '"' A_AhkPath '" "' A_ScriptDir '\core\HudRun.ahk" ' A_ScriptHwnd
    }
    return false
}
RLTInGame() {
    global RLTInGameMiss
    if !RLTHideOutOfGame
        return true
    ; 20 % only when the lives / days counters are gone AND the inventory's golden frame is there (user, 2026-12-08)
    if RLTHudFresh() {
        b := RLTHud.bits
        count := b & 1, inv := !count && b & 2
        seen := count || inv || b & 4 || b & 8                       ; (HudRun reads the frame from the Roblox window: no overlays)
    } else {
        count := RLTCountersSeen(), inv := !count && RLTInventorySeen()
        seen := count || inv || RLTMenuButtonSeen() || RLTHealthBarSeen()
    }
    RLTOverlaySetDim(inv)
    SetTimer RLTP(RLTFadeTick), RLTOverlayDim && RLTFade ? [50, 15][RLTFade] : 0
    ; steady: hidden after 2 misses in a row; shown again only after 3 sightings in a row (0.45 s), or 20 (3 s) once it
    ; went back and forth 3 times in 20 s (a friend's overlay flashed on and off while loading in, 2026-12-10)
    static showing := true, run := 0, flips := []
    if seen
        RLTInGameMiss := 0, run += 1
    else
        RLTInGameMiss += 1, run := 0
    while flips.Length && A_TickCount - flips[1] > 20000
        flips.RemoveAt(1)
    if showing && RLTInGameMiss >= 2
        showing := false, flips.Push(A_TickCount)
    else if !showing && run >= (flips.Length >= 3 ? 20 : 3)
        showing := true, flips.Push(A_TickCount)
    return showing
}

; the health bar's copper frame at the bottom centre (core/HealthBar.ahk): in game even when the Menu button
; is covered or gone (user, 2026-11-29). The HUD keeps its size at every window size (2026-11-30).
RLTHealthBarSeen() {
    try WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
    catch
        return false
    if ww < 100 || wh < 100
        return false
    try {                                            ; the white lives / days counters (user, 2026-12-06)
        b := RLTCountersBox(wx, wy, ww, wh)
        if RLTCountersIn(RLTGrab(b.x, b.y, b.w, b.h))
            return true
        if RLTFrameCovered                           ; a screen copy shows our own frame picture: it proves nothing
            return false
        b := RLTHealthLookBox(wx, wy, ww, wh)
        return RLTHealthFrameIn(RLTGrab(b.x, b.y, b.w, b.h), 1)
    }
    return false
}

; the open inventory's frame (core/HealthBar.ahk)
RLTCountersSeen() {                                  ; the white lives / days counters
    try {
        WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
        if ww < 100 || wh < 100
            return false
        b := RLTCountersBox(wx, wy, ww, wh)
        return RLTCountersIn(RLTGrab(b.x, b.y, b.w, b.h))
    }
    return false
}
RLTInventorySeen() {
    try {
        WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
        if ww < 640 || wh < 100
            return false
        b := RLTInvFrameBox(wx, wy, ww, wh)
        return RLTInvFrameIn(RLTGrab(b.x, b.y, b.w, b.h))
    }
    return false
}

RLTMenuButtonSeen() {
    try WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
    catch
        return false
    if ww < 100 || wh < 100                          ; minimised
        return false
    b := RLTMenuLookBox(wx, wy, ww, wh)               ; fixed size; measured at 8 window sizes (2026-11-30)
    x1 := b.x, y1 := b.y, x2 := b.x + b.w - 1, y2 := b.y + b.h - 1
    try {
        if !PixelSearch(&fx, &fy, x1, y1, x2, y2, RL.copper & 0xFFFFFF, 14)
            return false
        return PixelSearch(&fx, &fy, x1, y1, x2, y2, RL.fill & 0xFFFFFF, 14)
            || PixelSearch(&fx, &fy, x1, y1, x2, y2, RL.hovFill & 0xFFFFFF, 14)
    } catch
        return false
}

; tray: put the RL button (and the Subclass Automation window) back in the bottom-right corner, near the
; screen's very bottom (Roblox is usually fullscreen, so the taskbar's space counts)
RLTResetPositions() {
    MonitorGet(MonitorGetPrimary(), &l, &t, &r, &b)
    RLTBtn.Move(r - 48 - 8, b - 48 - 8)
    try G.Move(r - W - 8, b - H - 8 - 48 - 8)
    try ApplyRegion()
}

; the tray item activates the menu, so it stays visible even if Roblox isn't open
; ------------------------------ panels: kept open while tabbed out; Esc closes the active one -----------
RLTPanels() => [RLTMenu, MOPanel, BOPanel, BOTkPanel, HEWin, SWPicker, OBEd, OBPx, TRPanel, KCPanel, ECWin, ACPanel, IHPanel, GRWin, SDWin, HLWin, HPWin, CMPanel, CMEWin]

; the visible panels (plus the ask box / dropdown when withAsk), front one first (test run 12: a panel still
; opened under another sometimes; coming back from a tab-out re-showed them in list order)
RLTPanelsZ(withAsk := false) {
    byHwnd := Map()
    list := RLTPanels()
    if withAsk
        list.Push(RLTAskGui, RLTDrop)
    for p in list
        if IsObject(p) && DllCall("IsWindowVisible", "ptr", p.Hwnd)
            byHwnd[p.Hwnd] := p
    out := []
    for h in WinGetList("ahk_pid " DllCall("GetCurrentProcessId"))     ; top to bottom
        if byHwnd.Has(h)
            out.Push(byHwnd[h])
    return out
}

; put the open panels back over our overlays, keeping their order (overlay redraws move overlays to the top)
; The panels never move (raising them all made the builder flicker, user 2026-11-30): any overlay window of ours
; (layered) that sits above the lowest open panel is slid just under it instead.
RLTKeepPanelsOnTop() {
    if !IsSet(RLTMenu)                                ; still starting up
        return
    z := RLTPanelsZ(true)
    if !z.Length
        return
    isPanel := Map()
    for p in z
        isPanel[p.Hwnd] := true
    low := z[z.Length].Hwnd, above := []
    for h in WinGetList("ahk_pid " DllCall("GetCurrentProcessId")) {      ; top to bottom
        if h = low
            break
        if isPanel.Has(h) || h = RLTPickCover.Hwnd || h = RLTPickSel.Hwnd || RLTStaysOnTop(h)   ; covers stay on top
            continue
        try if (WinGetExStyle(h) & 0x80000) && WinGetClass(h) != "tooltips_class32"   ; WS_EX_LAYERED: an overlay
            above.Push(h)
    }
    loop above.Length                                 ; each goes right under the panel: the lowest first keeps their order
        DllCall("SetWindowPos", "ptr", above[above.Length + 1 - A_Index], "ptr", low, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
}

RLTStaysOnTop(h) {
    for x in RLTStayOnTop
        if x = h
            return true
    return false
}

; panels remember where you last dragged them (user, 2026-12-04): saved when a move ends, put back when shown
RLTPosNames() {
    static m := 0
    if !IsObject(m) {
        m := Map()
        for p in [[MOPanel, "ManaCustomize"], [BOPanel, "GeneralOverlay"], [SWPicker, "Picker"], [TRPanel, "Training"]
                , [KCPanel, "KillCounter"], [OBEd, "Builder"], [OBPx, "PixelEditor"], [IHPanel, "InvHighlight"], [GRWin, "Gradient"], [SDWin, "ScreenDraw"], [HEWin, "HotbarEditor"], [HLWin, "Tutorial"], [HPWin, "Help"]
                , [CMEWin, "MacroSettings"]]
            if IsObject(p[1])
                m[p[1].Hwnd] := p[2]
    }
    return m
}
RLTPanelMoved(wParam, lParam, msg, hwnd) {
    if !IsSet(OBPx) || !(n := RLTPosNames()).Has(hwnd)
        return
    try {
        WinGetPos &x, &y, , , "ahk_id " hwnd
        IniWrite x "," y, RLTINI, "PanelPos", n[hwnd]
    }
}
RLTPanelShown(wParam, lParam, msg, hwnd) {
    if !wParam || RLTPreviewFile != "" || !IsSet(OBPx) || !(n := RLTPosNames()).Has(hwnd)
        return
    if !RegExMatch(IniRead(RLTINI, "PanelPos", n[hwnd], ""), "^(-?\d+),(-?\d+)$", &m)
        return
    x := Integer(m[1]), y := Integer(m[2]), seen := false
    loop MonitorGetCount() {                          ; only on a screen that's still there
        MonitorGetWorkArea(A_Index, &l, &t, &r, &b)
        if x + 40 >= l && x + 40 < r && y + 20 >= t && y + 20 < b
            seen := true
    }
    if seen
        DllCall("SetWindowPos", "ptr", hwnd, "ptr", 0, "int", x, "int", y, "int", 0, "int", 0, "uint", 0x15)
}

RLTParkPanels() {
    global RLTParked := RLTPanelsZ()
    for p in RLTParked
        p.Hide()
}

RLTUnparkPanels() {
    global RLTParked
    loop RLTParked.Length                             ; back-most first, so the front one ends in front again
        RLTParked[RLTParked.Length + 1 - A_Index].Show("NA")
    RLTParked := []
}

; the panel that is the active window (you clicked it last), or ""
RLTActivePanel() {
    a := WinExist("A")
    for p in RLTPanels()
        if a = p.Hwnd && DllCall("IsWindowVisible", "ptr", p.Hwnd)
            return p
    return ""
}
RLTEscHI(*) => !OBEyeOn && RLTActivePanel() != ""     ; (Esc while picking a colour only cancels the pick)

RLTEscClose(*) {
    p := RLTActivePanel()
    if !IsObject(p)
        return
    if p = ACPanel && ACEditKey != ""                ; typing a CPS: Esc puts the number back, the panel stays
        return ACEditEnd(false)
    if p = RLTMenu
        RLTToggleMenu()
    else if p = MOPanel
        MOClosePanel()
    else if p = BOPanel
        BOClosePanel()
    else if p = BOTkPanel
        BOTkPanel.Hide()
    else if p = OBEd
        OBCloseEditor()
    else if p = OBPx
        OBPixelClose(false)
    else if p = GRWin
        return GRClose("cancel")
    else if p = SDWin
        return SDClose(false)
    else if p = HLWin
        HLClose()
    else
        p.Hide()
    try WinActivate "ahk_group Roblox"
}

RLTApplyBtnAlpha() => WinSetTransparent(RLTBtnAlpha >= 100 ? "Off" : Round(RLTBtnAlpha * 255 / 100), RLTBtn)

RLTSetBtnAlpha(pct, *) {
    global RLTBtnAlpha := pct
    IniWrite pct, RLTINI, "RLTools", "ButtonAlpha"
    RLTApplyBtnAlpha()
    RLTTrayChecks()
}

RLTSetBtnHidden(on) {
    global RLTBtnHidden := on
    IniWrite on ? 1 : 0, RLTINI, "RLTools", "ButtonHidden"
    if on
        RLTBtn.Hide()
    else if RLTShownNow
        RLTBtn.Show("NA")
    RLTTrayChecks()
}

RLTTrayChecks() {
    RLTBtnHidden ? A_TrayMenu.Check("Hide RLTools button") : A_TrayMenu.Uncheck("Hide RLTools button")
    for pct in [100, 75, 50, 25]
        pct = RLTBtnAlpha ? RLTAlphaMenu.Check(pct " %") : RLTAlphaMenu.Uncheck(pct " %")
}

RLTOpenFromTray() {
    if !RLTMenuOpen()
        RLTToggleMenu()
    RLTMenu.Show()
}

; ============================================================================
RLTExit(*) {
    try {
        WinGetPos &x, &y, , , RLTBtn
        IniWrite(x, RLTINI, "RLTools", "BtnX"), IniWrite(y, RLTINI, "RLTools", "BtnY")
    }
    RLFontFree()
    DllCall("gdiplus\GdiplusShutdown", "ptr", GdipToken)
}

RLTMenuOpen() => IsSet(RLTMenu) && DllCall("IsWindowVisible", "ptr", RLTMenu.Hwnd)

RLTToggleMenu() {
    if RLTMenuOpen() {
        RLTMenu.Hide()
    } else {
        ; centre on the monitor the button is on
        WinGetPos &bx, &by, , , RLTBtn
        MonitorGetWorkArea(MonitorUnder(bx, by), &l, &t, &r, &b)
        RLTMenu.Show("NA x" (l + (r - l - RLTW) // 2) " y" (t + (b - t - RLTH) // 2) " w" RLTW " h" RLTH)
        DllCall("SetWindowRgn", "ptr", RLTMenu.Hwnd, "ptr", RLRgn(0, 0, RLTW, RLTH), "int", 1)
        RLTRenderMenu()
    }
    RLTRenderBtn()
}

; ------------------------------ input ---------------------------------------
RLTClick(wParam, lParam, msg, hwnd) {
    if hwnd = RLTBtn.Hwnd || hwnd = RLTBtnPic.Hwnd {
        SetTimer(RLTP(RLTBtnPress), -1)
        return 0
    }
    if hwnd = RLTMenu.Hwnd || hwnd = RLTMenuPic.Hwnd {
        z := RLTZoneUnderMouse()
        if z = ""
            PostMessage 0xA1, 2, , , RLTMenu          ; drag the menu by empty space
        else
            SetTimer(RLTDoZone.Bind(z), -1)
        return 0
    }
}

; click = open/close the menu, drag = move the button
RLTBtnPress() {
    MouseGetPos &sx, &sy
    while GetKeyState("LButton", "P") {
        MouseGetPos &cx, &cy
        if Abs(cx - sx) > 4 || Abs(cy - sy) > 4 {
            PostMessage 0xA1, 2, , , RLTBtn
            return
        }
        Sleep 10
    }
    RLTToggleMenu()
}

RLTZoneUnderMouse() {
    MouseGetPos &mx, &my, &win
    if win != RLTMenu.Hwnd
        return ""
    WinGetPos &px, &py, , , RLTMenu
    for k, r in RLTZones
        if mx - px >= r[1] && mx - px < r[1] + r[3] && my - py >= r[2] && my - py < r[2] + r[4]
            return k
    return ""
}

RLTDoZone(z) {
    global RLTTab
    if z = "close"
        return RLTToggleMenu()
    if SubStr(z, 1, 4) = "tab:" {
        RLTTab := SubStr(z, 5)
        IniWrite RLTTab, RLTINI, "RLTools", "Tab"
    } else if SubStr(z, 1, 3) = "su:" {
        for f in RLTFeatures
            if f.key = SubStr(z, 4) && f.HasProp("setup")
                f.setup.Call()
    } else if SubStr(z, 1, 3) = "hk:" {
        global RLTCapturing := SubStr(z, 4)
        RLTRenderMenu()
        key := RLTCaptureKey()
        name := RLTCapturing, RLTCapturing := ""
        if key != -1 {
            IniWrite key, RLTINI, "Hotkeys", name
            RLTBindHotkey(name, RLTHotkeyFns[name].fn, RLTHotkeyFns[name].def)
        }
    } else if SubStr(z, 1, 5) = "optm:" {
        o := RLTOptions[SubStr(z, 6)]
        o.mode.set.Call(o.mode.get.Call() + 1)            ; LOW > HIGH > ULTRA > LOW
    } else if SubStr(z, 1, 4) = "opt:" {
        o := RLTOptions[SubStr(z, 5)]
        o.set.Call(!o.get.Call())
    } else if SubStr(z, 1, 2) = "x:" {
        parts := StrSplit(z, ":")
        for f in RLTAllRows()
            if f.key = parts[2] && f.HasProp("extra")
                f.extra.Call(parts[3])
    } else if SubStr(z, 1, 3) = "hd:" {             ; the icons by the title
        return RLTDoZone(SubStr(z, 4))
    } else if z = "upd" {
        return UPUpdate()
    } else if z = "discord" {
        return UPDiscord()
    } else if z = "backup" {
        return UPBackupAsk()
    } else if z = "help" {
        return HLAsk()
    } else if SubStr(z, 1, 3) = "pr:" {
        return PRZone(SubStr(z, 4))
    } else if SubStr(z, 1, 3) = "ex:" {
        EXZone(SubStr(z, 4))
    } else if SubStr(z, 1, 3) = "sw:" {
        for f in RLTAllRows()
            if f.key = SubStr(z, 4) && f.on != "" {
                on := !f.isOn.Call()
                on ? f.on.Call() : f.off.Call()
                IniWrite on ? 1 : 0, RLTINI, "Features", f.key
            }
    }
    RLTRenderMenu()
}

RLTHoverCheck() {
    global RLTBtnHover, RLTHz
    MouseGetPos , , &win
    h := win = RLTBtn.Hwnd
    if h != RLTBtnHover
        RLTBtnHover := h, RLTRenderBtn()
    if RLTMenuOpen() && (z := RLTZoneUnderMouse()) != RLTHz
        RLTHz := z, RLTRenderMenu()
}

; ------------------------------ drawing -------------------------------------
RLTCanvas(w, h, &g, clear := "") {
    bmp := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 3)
    DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", g, "int", 5)
    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", clear = "" ? RL.panel : clear)   ; 0 = transparent
    return bmp
}

RLTShow(bmp, g, pic) {
    if RLTPreviewFile != "" {                       ; --preview: save instead of showing
        clsid := Buffer(16)
        DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)   ; PNG
        DllCall("gdiplus\GdipSaveImageToFile", "ptr", bmp, "wstr", RLTPreviewFile, "ptr", clsid, "ptr", 0)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
        DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
        return
    }
    RLPicSet(pic, bmp, RL.panel)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}

RLTRenderBtn() {
    bmp := RLTCanvas(48, 48, &g)
    RLTDrawButton(g, RLTMenuOpen() ? "selected" : RLTBtnHover ? "hover" : "normal")
    RLTShow(bmp, g, RLTBtnPic)
}

; the RLTools logo: the letters RL over a large 8-tooth gear, in a Menu-style box
RLTDrawButton(g, kind) {
    static gear := RLTGearRows(36)
    static R := ["XXX.", "X..X", "X..X", "XXX.", "X.X.", "X..X", "X..X"], L := ["X...", "X...", "X...", "X...", "X...", "X...", "XXXX"]
    RLBox(g, 0, 0, 48, 48, kind)
    RLPixelArt(g, gear, 6, 6, 1, Map("G", 0xFF8D7A63, "S", 0xFF6B5A47, "D", 0xFF4F4234))
    ; letters at 2 px per cell, each cell with a 1 px outline in the box colour so they read over the gear
    bgc := RLLook(kind).fill, cells := []
    for rows in [[R, 0], [L, 5]]
        for y, row in rows[1]
            loop parse row
                if A_LoopField = "X"
                    cells.Push([rows[2] + A_Index - 1, y - 1])
    for c in cells
        RLChamfer(g, 15 + c[1] * 2 - 1, 17 + c[2] * 2 - 1, 4, 4, 0, bgc)
    for c in cells
        RLChamfer(g, 15 + c[1] * 2, 17 + c[2] * 2, 2, 2, 0, RL.ink)
}

; an n x n gear as pixel rows: G body, S shaded lower-right, D rims, "." empty (8 teeth, round hole)
RLTGearRows(n) {
    rows := []
    loop n {
        y := A_Index - 1, s := ""
        loop n {
            x := A_Index - 1, dx := x + 0.5 - n / 2, dy := y + 0.5 - n / 2
            r := Sqrt(dx * dx + dy * dy)
            a := (dx = 0 ? (dy > 0 ? 90 : -90) : ATan(dy / dx) * 57.29578 + (dx < 0 ? 180 : 0))   ; AHK v2 has no ATan2
            d := Abs(Mod(a + 360 + 22.5, 45) - 22.5)
            edge := d < 9 ? 17.4 : d < 11.5 ? 17.4 - (d - 9) * 1.7 : 13.2
            c := "."
            if r <= edge
                c := r > edge - 1.2 ? "D" : dx + dy > 6 ? "S" : "G"
            if r <= 9.2 && r > 7.8
                c := "D"
            if r <= 7.8
                c := "."
            s .= c
        }
        rows.Push(s)
    }
    return rows
}

RLTRenderMenu() {
    global RLTZones := Map()
    bmp := RLTCanvas(RLTW, RLTH, &g)
    RLFrame(g, 0, 0, RLTW, RLTH)
    RLText(g, "RLTOOLS", 20, 12, 108, 28, 20, RL.gold, 0)
    UPHeadIcons(g, 130, 13, RLTHz)                   ; UPDATE, DISCORD, EXPORT ALL, HELP
    RLTZones["close"] := [RLTW - 40, 12, 26, 26]
    RLText(g, "✕", RLTW - 40, 12, 26, 26, 16, RLTHz = "close" ? 0xFFFFFFFF : RL.gold)
    for i, t in RLTTabs {
        x := 16 + (i - 1) * 106, z := "tab:" t
        RLTZones[z] := [x, 50, 100, 30]
        RLBox(g, x, 50, 100, 30, RLTTab = t ? "selected" : RLTHz = z ? "hover" : "normal")
        RLText(g, t, x, 50, 100, 30, 12, RL.ink)
    }
    if RLTTab = "EXTERNAL"
        return RLTRenderTab(bmp, g, 96)
    ; the tab's content scrolls under the tab buttons: drawn shifted up, clipped below them
    sc := RLTScroll.Has(RLTTab) ? RLTScroll[RLTTab] : 0
    DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", 0, "int", RLTTop, "int", RLTW, "int", RLTH - RLTTop - 6, "int", 0)
    RLTRenderTab(bmp, g, 96 - sc)
}

; draws the tab's rows from y; then drops zones scrolled out of sight, clamps the scroll and draws a scroll bar
RLTRenderTab(bmp, g, y) {
    global RLTContentEnd := 0
    switch RLTTab {
        case "FEATURES":                             ; in groups, each with a heading (the polish, 2026-12-04)
            for grp in ["COMBAT", "CRAFTING", "TRACKING"] {
                RLHeader(g, grp, 22, y + 2, RLTW - 44), y += 28
                for f in RLTFeatures
                    if f.group = grp
                        RLTFeatureRow(g, y, f), y += 64
            }
            RLTContentEnd := y
        case "GUI":
            RLHeader(g, "OVERLAYS", 22, y + 2, RLTW - 44), y += 28
            for f in RLTGuiRows
                RLTFeatureRow(g, y, f), y += 64
            RLTContentEnd := y
        case "SETTINGS":
            RLHeader(g, "HOTKEYS", 22, y, RLTW - 44)
            y += 24
            for name, h in RLTHotkeyFns
                RLTHotkeyRow(g, y, name, h.label), y += 56
            RLText(g, RLTCapturing != "" ? "Press the key now.  Esc cancels  ·  Backspace clears"
                : "Click the key box, then press a key. Works in Roblox, not while typing."
                , 24, y, RLTW - 48, 20, 12, 0xFFC9B79C, 0)
            y += 32
            done := Map()
            for grp in RLTOptionGroups {
                RLHeader(g, "OPTIONS: " grp[1], 22, y, RLTW - 44)
                y += 24
                for name in grp[2]
                    if RLTOptions.Has(name)
                        y += RLTOptionRow(g, y, name, RLTOptions[name]), done[name] := 1
                y += 8
            }
            first := true
            for name, o in RLTOptions
                if !done.Has(name) {
                    if first
                        RLHeader(g, "OPTIONS: OTHER", 22, y, RLTW - 44), y += 24, first := false
                    y += RLTOptionRow(g, y, name, o)
                }
            y += UPRender(g, y, RLTW, RLTHz)                 ; version, UPDATE, DISCORD (user, 2026-12-01)
            RLText(g, "Settings file: " RLTINI, 24, y, RLTW - 48, 24, 12, 0xFFC9B79C, 0)
            RLTContentEnd := y + 30
        case "EXTERNAL":
            EXRender(g, y)
        case "PRESETS":
            RLTContentEnd := PRRender(g, y)
    }
    HLFind()                                                      ; the tutorial: where its step's button is
    if RLTTab != "EXTERNAL" {
        sc := RLTScroll.Has(RLTTab) ? RLTScroll[RLTTab] : 0
        most := Max(0, RLTContentEnd + sc - (RLTH - 12))       ; how far this tab can scroll
        if sc > most {                                            ; e.g. a row went away: scroll back and redraw
            RLTScroll[RLTTab] := most
            DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
            return RLTRenderMenu()
        }
        for k in [RLTZones*]                                      ; hidden rows can't be clicked
            if !(k = "close" || SubStr(k, 1, 4) = "tab:" || SubStr(k, 1, 3) = "hd:")
                && (RLTZones[k][2] + RLTZones[k][4] <= RLTTop || RLTZones[k][2] >= RLTH - 6)
                RLTZones.Delete(k)
        DllCall("gdiplus\GdipResetClip", "ptr", g)
        if most > 0 {                                             ; a slim scroll bar on the right
            trackH := RLTH - RLTTop - 16, barH := Max(24, trackH * (RLTH - RLTTop) // (RLTH - RLTTop + most))
            by := RLTTop + 4 + (trackH - barH) * sc // most
            RLChamfer(g, RLTW - 12, RLTTop + 4, 4, trackH, 0, 0x40E6AB71)
            RLChamfer(g, RLTW - 12, by, 4, barH, 0, RL.copper)
        }
    }
    HLMark(g)
    RLTShow(bmp, g, RLTMenuPic)
}

; lines of text broken at spaces so each fits w pixels at size (the tips under options: none cut off with "...")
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

; the mouse wheel over the menu scrolls the open tab (EXTERNAL has its own, EXWheel)
RLTMenuWheel(wParam, lParam, msg, hwnd) {
    if hwnd != RLTMenu.Hwnd && hwnd != RLTMenuPic.Hwnd || RLTTab = "EXTERNAL"
        return
    sc := RLTScroll.Has(RLTTab) ? RLTScroll[RLTTab] : 0
    RLTScroll[RLTTab] := Max(0, sc + ((wParam << 32 >> 48) > 0 ? -48 : 48))
    global RLTScrolledAt := A_TickCount              ; (Selection Watching waits a moment: smoother)
    SetTimer RLTP(RLTRenderMenu), -1                       ; a fast wheel: one redraw for several steps
    return 0
}

; one Settings > Options row: label and an ON/OFF switch, and a small note line under it if it has one.
; Returns the height it used.
RLTOptionRow(g, y, name, o) {
    note := RLTWrap(g, o.HasProp("note") ? o.note : [], RLTW - 64, 11), h := 48 + 16 * note.Length
    RLBox(g, 16, y, RLTW - 32, h)
    btns := (o.HasProp("get") ? 84 : 0) + (o.HasProp("mode") ? 84 : 0)
    RLTextFit(g, o.label, 30, y, RLTW - 32 - btns - 40, 48, 15, RL.ink, 0, 11)
    for i, line in note
        RLText(g, line, 30, y + 34 + 16 * (i - 1), RLTW - 60, 18, 11, RL.sub, 0)
    sx := RLTW - 32 - 84
    if o.HasProp("get") {                            ; (a speed alone has no switch)
        z := "opt:" name, on := o.get.Call()
        RLTZones[z] := [sx, y + 10, 72, 28]
        RLBox(g, sx, y + 10, 72, 28, RLTHz = z ? "hover" : on ? "selected" : "normal")
        RLText(g, on ? "ON" : "OFF", sx, y + 10, 72, 28, 13, on ? RL.green : RL.ink)
    }
    if o.HasProp("mode") {                           ; LOW / HIGH / ULTRA: one button that cycles, menu colour (user)
        zm := "optm:" name, lv := o.mode.get.Call(), mx := o.HasProp("get") ? sx - 84 : sx
        RLTZones[zm] := [mx, y + 10, 72, 28]
        RLBox(g, mx, y + 10, 72, 28, RLTHz = zm ? "hover" : "normal")
        RLText(g, (o.mode.HasProp("names") ? o.mode.names : ["LOW", "HIGH", "ULTRA"])[lv + 1], mx, y + 10, 72, 28, 13, RL.ink)
    }
    return h + 8
}

; one Settings > Hotkeys row: feature name and its key box
RLTHotkeyRow(g, y, name, label) {
    RLBox(g, 16, y, RLTW - 32, 48)
    RLText(g, label, 30, y, 300, 48, 16, RL.ink, 0)
    z := "hk:" name, key := RLTHotkeyName(name)
    RLTZones[z] := [RLTW - 32 - 160, y + 9, 148, 30]
    RLBox(g, RLTW - 32 - 160, y + 9, 148, 30, RLTCapturing = name ? "selected" : RLTHz = z ? "hover" : "input")
    RLText(g, RLTCapturing = name ? "PRESS A KEY" : key = "" ? "NONE" : StrUpper(key), RLTW - 32 - 160, y + 9, 148, 30, 13, RL.ink)
}

; a feature (or GUI) row: its switch, SET UP if it has a setup, and any extra buttons it lists
RLTFeatureRow(g, y, f) {
    extras := []
    if f.HasProp("setup")
        extras.Push({zone: "su:" f.key, label: "SET UP"})
    if f.HasProp("extras")
        for e in f.extras.Call()
            extras.Push(e)
    blurb := RLTSuspended && (f.key = "BackwardsRun" || f.key = "GateAutofill") ? "Paused by the Suspend key." : f.blurb
    if blurb = f.blurb && f.HasProp("blurbFn") && f.blurbFn.Call() != ""
        blurb := f.blurbFn.Call()
    RLTRow(g, y, f.name, blurb, f.on = "" ? "" : "sw:" f.key, f.on != "" && f.isOn.Call(), extras)
}

; one row: name + blurb in a box, an ON/OFF switch on the right (zone "" = coming soon),
; and extra buttons [{zone, label}] to the left of the switch
RLTRow(g, y, name, blurb, zone, on, extras := "") {
    RLBox(g, 16, y, RLTW - 32, 56, zone = "" ? "disabled" : "normal")
    ink := zone = "" ? RL.disText : RL.ink
    RLChamfer(g, 22, y + 9, 4, 38, 0, zone != "" && on ? 0xFF4E8A3A : 0xFFB9A88F)     ; status stripe: green = ON
    sx := RLTW - 32 - 84, sy := y + 14
    tw := (IsObject(extras) ? sx - 84 * extras.Length : sx) - 42       ; text stops before the buttons
    RLTextFit(g, name, 34, y + 5, tw, 26, 17, ink, 0, 13)
    RLTextFit(g, blurb, 34, y + 30, tw, 20, 12, zone = "" ? RL.disText : RL.sub, 0, 10)
    if zone = "" {
        RLText(g, "SOON", sx, sy, 72, 28, 12, RL.disText)
        return
    }
    if IsObject(extras) {
        ex := sx
        loop extras.Length {
            e := extras[extras.Length - A_Index + 1], ex -= 84
            RLTZones[e.zone] := [ex, sy, 76, 28]
            RLBox(g, ex, sy, 76, 28, RLTHz = e.zone ? "hover" : "normal")
            RLText(g, e.label, ex, sy, 76, 28, 12, RL.ink)
        }
    }
    RLTZones[zone] := [sx, sy, 72, 28]
    RLBox(g, sx, sy, 72, 28, RLTHz = zone ? "hover" : on ? "selected" : "normal")
    RLText(g, on ? "ON" : "OFF", sx, sy, 72, 28, 13, on ? RL.green : RL.ink)
}
