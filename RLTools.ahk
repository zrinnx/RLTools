#Requires AutoHotkey v2.0
#SingleInstance Force
#DllLoad gdiplus.dll
Persistent
SetWorkingDir A_ScriptDir
CoordMode "Mouse", "Screen"
CoordMode "Pixel", "Screen"
CoordMode "ToolTip", "Screen"
SendMode "Event"
SetKeyDelay 40, 40
SetMouseDelay 15

global RLTVersion := "3.0.3"
if A_Args.Length && A_Args[1] = "--preview"
    OnError((e, *) => (FileAppend("PREVIEW ERROR " e.Message " " e.Extra " (" e.What ", line " e.Line " in " e.File ")`n"
        , A_Temp "\rltools-preview-error.txt"), ExitApp(3)))
global RLTStayOnTop := []
global RLTMoreOf := Map(), RLTFoldedIn := Map()
global RLTPreviewFile := ""
global RLTINI := A_ScriptDir "\settings.ini"
global RLTFresh := !FileExist(RLTINI)
global RLTBasicsOn := IniRead(RLTINI, "RLTools", "Layout", RLTFresh ? "basics" : "all") = "basics"
RLTSetBasics(n) {
    global RLTBasicsOn := Mod(n, 2) = 1
    IniWrite RLTBasicsOn ? "basics" : "all", RLTINI, "RLTools", "Layout"
    RLTMenuOpen() ? RLTRenderMenu() : 0
}
global RLTSimple := IniRead(RLTINI, "RLTools", "Detail", "simple") = "simple"
RLTSetSimple(n) {
    global RLTSimple := Mod(n, 2) = 0
    IniWrite RLTSimple ? "simple" : "full", RLTINI, "RLTools", "Detail"
    RLTMenuOpen() ? RLTRenderMenu() : 0
}
global RLTLagOn := IniRead(RLTINI, "RLTools", "LagCheck", 0) = 1 && !(A_Args.Length && A_Args[1] = "--preview")
#Include %A_LineFile%\..\core\FullSpeed.ahk
#Include %A_LineFile%\..\core\ProcName.ahk
#Include %A_LineFile%\..\core\Sync.ahk
#Include %A_LineFile%\..\core\LagCheck.ahk
#Include %A_LineFile%\..\core\Runs.ahk
#Include %A_LineFile%\..\core\RLStyle.ahk
#Include %A_LineFile%\..\core\PanelScale.ahk
#Include %A_LineFile%\..\core\Resize.ahk
#Include %A_LineFile%\..\core\TabAlpha.ahk
#Include %A_LineFile%\..\core\SetupPage.ahk
#Include %A_LineFile%\..\core\CompatCheck.ahk
#Include %A_LineFile%\..\core\Undo.ahk
#Include %A_LineFile%\..\core\Sounds.ahk
global GdipToken := RLGdipStart()
#Include %A_LineFile%\..\features\Presets\Presets.ahk
#Include %A_LineFile%\..\core\Update.ahk
global RLFontName := RLFontInit(A_ScriptDir "\core\fonts")

global RLTFromGame := false, RLTDesk := Map()
global RLTShownNow := true
global RLTFrameCovered := false
global RLTFade := IniRead(RLTINI, "RLTools", "FadeSpeed", 0)
RLTFade := RLTFade = 1 || RLTFade = 2 ? Integer(RLTFade) : 0
global RLTOverlayNow := true
global RLTHideOutOfGame := IniRead(RLTINI, "RLTools", "HideOutOfGame", 1) = 1
global RLTHud := {hwnd: 0, bits: 0, at: 0, started: 0, fb: 0, fbAt: 0, fbOn: -1, ctOn: -1, othOn: -1, dgOn: -1, rnOn: -1}
if !(A_Args.Length && A_Args[1] = "--preview")
    OnMessage(0x8071, RLTP(RLTHudSaw)), OnMessage(0x8072, RLTP(RLTHudCold)), OnMessage(0x80AB, RLTP(CSDodgeSaw)), OnMessage(0x80AD, RLTP(CSRuneSaw)), OnMessage(0x807F, RLTP(YASawCounters)), OnMessage(0x8080, RLTP(YASawSilver)), OnExit((*) => (RLTHud.hwnd && DllCall("PostMessage", "ptr", RLTHud.hwnd, "uint", 0x8073, "ptr", 0, "ptr", 0), 0))
RLTRun("In-game looks", RLTHudStop, 1000, RLTHudNeed, true)
global RLTInGameMiss := 0
#Include %A_LineFile%\..\features\SubclassAutomation\SubclassAutomation.ahk
#Include %A_LineFile%\..\core\Input.ahk
#Include %A_LineFile%\..\core\Pick.ahk
#Include %A_LineFile%\..\features\MenuMacro\MenuMacro.ahk
#Include %A_LineFile%\..\features\BackwardsRun\BackwardsRun.ahk
#Include %A_LineFile%\..\features\Rebinds\Rebinds.ahk
#Include %A_LineFile%\..\features\GateAutofill\GateAutofill.ahk
#Include %A_LineFile%\..\core\Overlay.ahk
#Include %A_LineFile%\..\core\AskBox.ahk
#Include %A_LineFile%\..\core\TabDock.ahk
#Include %A_LineFile%\..\core\PanelFx.ahk
#Include %A_LineFile%\..\core\Perf.ahk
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
#Include %A_LineFile%\..\features\Companion\Companion.ahk
#Include %A_LineFile%\..\features\AntiAfk\AntiAfk.ahk
#Include %A_LineFile%\..\features\AntiAfk\Gacha.ahk
#Include %A_LineFile%\..\features\SubclassTraining\SubclassTraining.ahk
#Include %A_LineFile%\..\features\KillCounter\KillCounter.ahk
#Include %A_LineFile%\..\features\DeathLog\DeathLog.ahk
#Include %A_LineFile%\..\features\EdictChecklist\EdictChecklist.ahk
#Include %A_LineFile%\..\core\Share.ahk
#Include %A_LineFile%\..\features\ArtifactBank\ArtifactBank.ahk
#Include %A_LineFile%\..\features\AutoClicker\AutoClicker.ahk
#Include %A_LineFile%\..\features\InvHighlight\InvHighlight.ahk
#Include %A_LineFile%\..\features\InvSearch\InvSearch.ahk
#Include %A_LineFile%\..\features\Backfire\Backfire.ahk
#Include %A_LineFile%\..\features\ShiftLock\ShiftLockShow.ahk
#Include %A_LineFile%\..\features\SnapTrainer\SnapTrainer.ahk
#Include %A_LineFile%\..\features\DiscordPing\DiscordPing.ahk
#Include %A_LineFile%\..\features\Cooldowns\Shields.ahk
#Include %A_LineFile%\..\features\ItemKeys\ItemKeys.ahk
#Include %A_LineFile%\..\features\Housemates\HouseLogic.ahk
#Include %A_LineFile%\..\features\Housemates\Housemates.ahk
#Include %A_LineFile%\..\core\Store.ahk
#Include %A_LineFile%\..\core\Accounts.ahk
#Include %A_LineFile%\..\core\Looks.ahk
#Include %A_LineFile%\..\core\Ram.ahk
#Include %A_LineFile%\..\core\Refresh.ahk
#Include %A_LineFile%\..\core\JoinPanel.ahk
#Include %A_LineFile%\..\core\QuickJoin.ahk
#Include %A_LineFile%\..\core\Dashboard.ahk
#Include %A_LineFile%\..\core\KeysPage.ahk
#Include %A_LineFile%\..\core\Help.ahk
#Include %A_LineFile%\..\core\Theme.ahk
#Include %A_LineFile%\..\core\Menu.ahk
#Include %A_LineFile%\..\core\EdgeTab.ahk
#Include %A_LineFile%\..\core\Opener.ahk
#Include *i %A_LineFile%\..\plugins\Plugins.ahk
OnExit(RLTExit)
RLTInputInit()
BRInit()
CDInit()
if !(A_Args.Length && A_Args[1] = "--preview")
    PRApplyMacros()
global RLTHotkeyFns := Map("MenuMacro", {label: "Menu Macro", fn: MMPress, def: ""}
    , "Suspend", {label: "PAUSE ALL: nothing of RLTools presses keys (again: back on)", fn: RLTToggleSuspend, def: ""}
    , "KillAdd", {label: "Kill Counter: add a kill", fn: KCKey, def: "F6"}
    , "KillDied", {label: "Kill Counter: I died", fn: KCDied, def: ""}
    , "IlluJoin", {label: "Launch the ILLU ALT account", fn: QJIllu, def: ""}
    , "Dashboard", {label: "Accounts dashboard (TOGGLE or HOLD: the DASHBOARD page)", fn: DBKey, def: ""}
    , "InvSearch", {label: "Inventory Search: open / shut", fn: ISKey, def: ""}
    , "SnapTrain", {label: "Snap Trainer: start / stop", fn: STKey, def: ""}
    , "ClipSave", {label: "Clips: keep the last seconds as a video", fn: VCKey, def: ""}
    , "GankPing", {label: "Discord pings: gank ping", fn: PGKey, def: ""}
    , "VirShield", {label: "Mana Shield tech", fn: "", def: ""}
    , "CdClear", {label: "Cd indicators: clear the cooldown of the card in your hand", fn: "", def: ""}
    , "MenuAll", {label: "MENU ALL: every Roblox window to the menu", fn: AAMenuAll, def: ""}
    , "ACToggle", {label: "Autoclicker: on / off", fn: "", def: ""}
    , "ACRight", {label: "Autoclicker: right clicks (hold)", fn: "", def: ""}
    , "MacroRecord", {label: "Create Macro: record / stop", fn: CMRecordKey, def: "F7"}
    , "MacroMark", {label: "Create Macro: wait for this", fn: "", def: "Insert"}
    , "MacroStop", {label: "Stop a playing macro", fn: "", def: "F8"})
for p in RLTPlugins()
    if p.HasProp("hotkeys")
        for name, h in p.hotkeys
            RLTHotkeyFns[name] := h
IKInit()
for name, h in RLTHotkeyFns
    RLTBindHotkey(name, h.fn, h.def)
SetTimer CMInit, -600
global RLTCapturing := ""
global RLTOptions := Map("Layout", {label: "What the pages show", mode: {get: () => RLTBasicsOn ? 1 : 0, set: RLTSetBasics, names: ["EVERYTHING", "THE BASICS"]}
        , note: ["THE BASICS: the mana overlay, key rebinds, the autoclicker and Gate Autofill, and any feature that's on. The rest is", "only hidden: the search box finds it. EVERYTHING: every feature and page."]}
    , "Detail", {label: "How much the pages show", mode: {get: () => RLTSimple ? 0 : 1, set: RLTSetSimple, names: ["SIMPLE", "FULL"]}
        , note: ["SIMPLE: less at once, easier to look at (ACCOUNTS: each card its name, alias or build, class, lives and day; the rest is in", "the account's sheet and under ...). FULL: everything on every card, as before."]}
    , "Look", {label: "Look: how RLTools opens", mode: {get: OPGet, set: OPSet, names: OPPacks}
        , note: ["ROGUE LINEAGE: the RL button (or the RLTOOLS tab). ASSISTANT: an orb at the top middle (red, with a skull, in a fight).", "Click it for the quick access buttons and the main window. Locked at first: tray > Unlock the opener. Back to its spot: tray > Reset to default position."]}
    , "Sounds", {label: "Small sounds when you switch something", get: RLTSoundGet, set: RLTSoundSet
        , note: ["A soft click up when you switch something on, down when off. Only for what you do: never on their own."]}
    , "Performance", {label: "Performance mode", mode: {get: PFGet, set: PFSet, names: ["CUSTOM", "PERFORMANCE"]}
        , note: ["CUSTOM: your own settings. PERFORMANCE: the looks at their lightest (no leaning panels, hotbar recolour and fade back at NORMAL,", "no recolours in recordings). Nothing of yours is switched off. Back to CUSTOM: each as it was."]}
    , "YourName", {label: "Your name", mode: {get: () => 0, set: (*) => PGAskName(), names: ["CHANGE"]}
        , note: ["How your gank pings and your housemates show you."]}
    , "Animated", {label: "Animated interface", get: ANGet, set: ANSet
        , mode: {get: ANGetAmt, set: ANSetAmt, names: ["SUBTLE", "LOW", "MEDIUM", "HIGH"]}
        , note: ["Panels lean towards your mouse, with light, shadow and raised buttons.", "What's under the mouse stays under it. The graphics card does the moving.", "How much they lean: SUBTLE, LOW, MEDIUM, HIGH."]}
    , "EdgeTab", {label: "RLTOOLS tab at the screen's edge", get: EDGetOn, set: EDSetOn
        , note: ["Drag the RL button to an edge of the screen: it folds into a small tab. Click the tab for a panel with your kills, checklists and more.", "Drag the tab away from the edge to get the button back."]}
    , "EdgeSmall", {label: "Smaller RLTOOLS tab", get: EDGetSmall, set: EDSetSmall
        , note: ["The tab at the screen's edge and the panel that slides out of it, at three quarters of their size."]}
    , "AlphaRLTools", TAOption("RLTools", "See-through: RLTOOLS tab and button", "Solid while the mouse is on it or it's open.")
    , "AlphaMacros", TAOption("Macros", "See-through: MACROS tab", "The macro panel's tab at the screen's edge.")
    , "AlphaLists", TAOption("Lists", "See-through: LISTS tab", "The checklists' tab at the screen's edge.")
    , "AlphaClicker", TAOption("Clicker", "See-through: autoclicker button", "Solid while its settings are open.")
    , "SwapShades", {label: "Buttons: swap the hover and ON shades", get: () => RL.swap, set: RLTSetSwap
        , note: ["Off: a button darkens under the mouse and is light when it's ON.", "On: it lightens under the mouse and is dark when it's ON."]}

    , "Dashboard", {label: "Accounts dashboard: watch your other Roblox windows", get: DBOn, set: DBSetOn
        , mode: {get: DBGetHold, set: DBSetHold, names: ["TOGGLE", "HOLD"]}
        , note: ["Reads your other windows' lives and day every 5 s and IN DANGER every second, with a soft sound and a note when one is in danger.", "Needs Account Manager (which window is whose) and Menu Macro's IN DANGER set up.", "TOGGLE / HOLD: what the dashboard's hotkey does (SETTINGS > HOTKEYS)."]}
    , "CardShade", {label: "Shade account cards in their color", get: YAGetShade, set: YASetShade
        , note: ["An account's color also tints its whole card, not only the stripe."]}
    , "NewLineage", {label: "Ask about a new lineage", get: YAAskNewGet, set: YAAskNewSet
        , note: ["When an account's lives go from 0 straight up to 3 or more, its LINEAGE row on ACCOUNTS asks: a new lineage?", "YES starts its class, artifact and days again (race, edict, kills and deaths stay)."]}
    , "AlwaysShow", {label: "Always show the RL button or tab", get: RLTGetAlways, set: RLTSetAlways
        , note: ["Also outside Roblox, on your desktop. Not over another program that fills the whole screen."]}
    , "GAAutoEnter", {label: "Press Enter after filling", get: GAGetAutoEnter, set: GASetAutoEnter}
    , "GASlash", {label: "Press / by itself", get: GAGetSlash, set: GASetSlash
        , mode: {get: GAGetSpeed, set: GASetSpeed, names: ["NORMAL", "FAST", "INSTANT"]}
        , note: ["Needs Gate Autofill's SET UP once (Gate Autofill itself can be off).", "You keep moving: held keys stay held and don't type into the box.", "How fast it sees the box: NORMAL, FAST, INSTANT (the most CPU)."]}
    , "GATypeIt", {label: "Type the name (not paste)", get: GAGetTypeIt, set: GASetTypeIt}
    , "CDMatchFrame", {label: "Cd indicators: DEF. FRAME colour", get: CDGetMatch, set: CDSetMatch
        , note: ["The Cd indicators take the colour of the General Overlay's DEF. FRAME."]}
    , "ExternalOnlyRoblox", {label: "Only work while Roblox is active", get: EXGetOnlyRoblox, set: EXSetOnlyRoblox}
    , "OldClicker", {label: "Old autoclicker", get: OAGet, set: OASet
        , note: ["Loads the simple autoclicker macro players used before, as it was, instead of RLTools' own.", "Middle mouse button: on / off. Then hold the left button to click."]}
    , "MacroZoom", {label: "Zoom before recording a route", mode: {get: CMGetZoom, set: CMSetZoom, names: ["OFF", "2 STEPS", "4 STEPS", "6 STEPS", "8 STEPS", "10 STEPS", "12 STEPS", "15 STEPS"]}
        , note: ["The macro panel's + > RECORD A ROUTE (and AGAIN on a macro that lines up first) zooms all the way in, then so many steps out,", "and the macro does the same before it plays: the camera is always equally far away. The record key and RECORD don't zoom."]}
    , "ListsTab", {label: "Checklists at the screen's edge", get: ELGetOn, set: ELSetOn
        , note: ["A tab LISTS at the left or right edge while Checklists is on: click it and the open checklist slides out.", "Drag it along the edge or to the other side; pulled away from the edge it's a window."]}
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

RLThemeLoad(RLTINI), SetTimer(THBacks, -300)
RL.swap := IniRead(RLTINI, "RLTools", "SwapShades", 0) = 1
RLTSetSwap(on) {
    RL.swap := on ? true : false
    IniWrite on ? 1 : 0, RLTINI, "RLTools", "SwapShades"
}
global RLTOptionGroups := [
    ["INTERFACE", ["Animated", "SwapShades", "EdgeTab", "EdgeSmall", "ListsTab", "AlwaysShow", "AlphaRLTools", "AlphaMacros", "AlphaLists", "AlphaClicker"]],
    ["ACCOUNTS", ["YourName", "CardShade", "NewLineage"]],
    ["OVERLAYS IN GAME", ["HideOutOfGame", "FadeSpeed", "CDMatchFrame"]],
    ["GENERAL OVERLAY", ["InventoryHide", "HotbarSpeed", "HotbarHold", "ShowInRecordings"]],
    ["SPELLS & POTIONS", ["SelectionWatching"]],
    ["GATE AUTOFILL", ["GAAutoEnter", "GATypeIt", "GASlash"]],
    ["AUTOCLICKER", ["OldClicker"]],
    ["EXTERNAL MACROS", ["ExternalOnlyRoblox", "MacroZoom"]],
    ["AUTO-UPDATE", ["AutoUpdate"]]]
for p in RLTPlugins()
    if p.HasProp("options")
        for k, o in p.options
            RLTOptions[k] := o, RLTOptionGroups[1][2].Push(k)

global RLTFeatures := [
    {key: "SubclassAutomation", group: "CRAFTING", name: "Subclass Automation", blurb: "Alchemist and Blacksmith crafting. Prosthetist and Bard later."
        , on: SAOn, off: SAOff, isOn: SAIsOn, view: SAView},
    {key: "MenuMacro", group: "COMBAT", name: "Menu Macro", blurb: "One key opens the menu; waits out combat."
        , on: MMOn, off: MMOff, isOn: MMIsOn, setup: MMSetup},
    {key: "GateAutofill", group: "COMBAT", name: "Gate Autofill", blurb: "Type sk, d1 ... in Gate; it fills the name."
        , on: GAOn, off: GAOff, isOn: GAIsOn, setup: GASetup, extras: GAExtras, extra: GAExtra, blurbFn: GABlurb},
    {key: "BackwardsRun", group: "COMBAT", name: "Backwards Run", blurb: "Double-tap S to run backwards / block run."
        , on: BROn, off: BROff, isOn: BRIsOn},
    {key: "Rebinds", group: "COMBAT", name: "Key rebinds", blurb: "Your own keys for the game's (say Mouse 4 for Q). Only in Rogue Lineage."
        , on: RBOn, off: RBOff, isOn: RBIsOn, extras: RBExtras, extra: RBExtra, blurbFn: RBBlurb},
    {key: "Cooldowns", group: "COMBAT", name: "Cd indicators", blurb: "Dash, potions and your skills."
        , on: CDOn, off: CDOff, isOn: CDIsOn, view: CDView, overlay: true, extras: CDExtras, extra: CDExtra},
    {key: "Backfire", group: "COMBAT", name: "Backfire protection", blurb: "No casts or snaps while your mana is out of the spell's range."
        , on: BFOn, off: BFOff, isOn: BFIsOn, extras: BFExtras, extra: BFExtra, blurbFn: BFBlurb},
    {key: "Shields", group: "COMBAT", name: "Mana Shield tech", blurb: "One key: Viribus or Ignis in hand, and it shields as it backfires."
        , on: MHOn, off: MHOff, isOn: MHIsOn, extras: MHExtras, extra: MHExtra, blurbFn: MHBlurb},
    {key: "ItemKeys", group: "COMBAT", name: "Item keys", blurb: "A key takes an item out of your inventory into your hand."
        , on: IKOn, off: IKOff, isOn: IKIsOn, extras: IKExtras, extra: IKExtra, blurbFn: IKBlurb},
    {key: "GankPing", group: "COMBAT", name: "Discord pings", blurb: "Gank pings: a key sends a picture of the game to Discord; an alert for rare spell rolls."
        , on: PGOn, off: PGOff, isOn: PGIsOn, extras: PGExtras, extra: PGExtra, blurbFn: PGBlurb},
    {key: "House", group: "COMBAT", name: "Housemates", blurb: "Your housemates' health on your screen."
        , on: HMOn, off: HMOff, isOn: HMIsOn, extras: HMExtras, extra: HMExtra, blurbFn: HMBlurb},
    {key: "ShiftLock", group: "COMBAT", name: "Shift lock display", blurb: "Your spell and its cooldown, tiny, beside the crosshair."
        , on: SLOn, off: SLOff, isOn: SLIsOn, view: SLView, overlay: true, blurbFn: SLBlurb},
    {key: "SnapTrainer", group: "COMBAT", name: "Snap Trainer", blurb: "Casts one spell again and again, in its mana range."
        , on: STShow, off: STShow, isOn: () => STT.on, extras: STExtras, extra: STExtra},
    {key: "Frostbite", group: "COMBAT", name: "Frostbite Alert", blurb: "A sign flashes when you're freezing."
        , on: FBOn, off: FBOff, isOn: FBIsOn, view: FBView, overlay: true, extras: FBExtras, extra: FBExtra},
    {key: "SubclassTraining", group: "CRAFTING", name: "Subclass Training", blurb: "Plans and counts what to make for each skill."
        , on: TROn, off: TROff, isOn: TRIsOn, extras: TRExtras, extra: TRExtra, blurbFn: TRBlurb},
    {key: "KillCounter", group: "TRACKING", name: "Kill Counter", blurb: "Total, session and per-life kills; a hotkey adds one."
        , on: KCEnable, off: KCDisable, isOn: KCIsOn, extras: KCExtras, extra: KCExtra, blurbFn: KCBlurb},
    {key: "EdictChecklist", group: "TRACKING", name: "Checklists", blurb: "Edicts, classes and your own, with the maths."
        , on: ECEnable, off: ECDisable, isOn: ECIsOn, extras: ECExtras, extra: ECExtra, blurbFn: ECBlurb, view: ELView},
    {key: "DeathLog", group: "TRACKING", name: "Death Log", blurb: "A short video of every death, to watch or share."
        , on: DLOn, off: DLOff, isOn: DLIsOn, extras: DLExtras, extra: DLExtra, blurbFn: DLBlurb},

    {key: "AutoClicker", group: "COMBAT", name: "Autoclicker", blurb: "Like 7Clicker: a toggle key, CPS range, hold to click."
        , on: ACEnable, off: ACDisable, isOn: ACIsOn, view: ACView, extras: ACExtras, extra: ACExtra, blurbFn: ACBlurb}]
for p in RLTPlugins()
    if p.HasProp("feature")
        RLTFeatures.Push(p.feature)
RLTPlugins() {
    static list := []
    return list
}
global RLTGuiRows := [
    {key: "ManaOverlay", name: "Mana overlay", blurb: "Your overlay by the mana bar."
        , on: MOOn, off: MOOff, isOn: MOIsOn, view: MOView, overlay: true, extras: MOExtras, extra: MOExtra},
    {key: "BarOverlay", name: "General Overlay (Health bar, etc)", blurb: "Images and bar ticks: health, hunger, tox."
        , on: BOOn, off: BOOff, isOn: BOIsOn, view: BOView, overlay: true, extras: BOExtras, extra: BOExtra},
    {key: "InvHighlight", name: "Inventory Highlighting", blurb: "Frames your chosen items in the open inventory."
        , on: IHOn, off: IHOff, isOn: IHIsOn, view: IHView, overlay: true, extras: IHExtras, extra: IHExtra, blurbFn: IHBlurb},
    {key: "InvSearch", name: "Inventory Search", blurb: "Type a name: its card lights up, the others go dark."
        , on: ISOn, off: ISOff, isOn: ISIsOn, view: ISView, overlay: true, blurbFn: ISBlurb},
    {key: "Companion", name: "Companion (a talking gear)", blurb: "A small gear at the edge of the game that reacts to fights, kills, deaths and more."
        , on: CPOn, off: CPOff, isOn: CPIsOn, view: CPView, overlay: true, extras: CPExtras, extra: CPExtra, blurbFn: CPBlurb}]
RLTAllRows() {
    rows := []
    for list in [RLTFeatures, RLTGuiRows]
        for f in list
            rows.Push(f)
    return rows
}
MODraw()

global RLTBtnHover := false
global RLTBtn := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "RLTools")
RLTBtn.BackColor := "2A1F14"
RLTBtn.MarginX := 0, RLTBtn.MarginY := 0
global RLTBtnPic := RLTBtn.AddPicture("x0 y0 w48 h48 +0xE")
MonitorGet(MonitorGetPrimary(), , , &RLTMonR, &RLTMonB)
bx := IniRead(RLTINI, "RLTools", "BtnX", RLTMonR - PSN(56, RLTMonR - 9, RLTMonB - 9)), by := IniRead(RLTINI, "RLTools", "BtnY", RLTMonB - PSN(56, RLTMonR - 9, RLTMonB - 9))
PSOn(RLTBtn, RLTBtnPic, RLTRenderBtn)
RLTBtn.Show("NA x" bx " y" by " w48 h48")
PSRgn(RLTBtn.Hwnd, RLRgn(0, 0, 48, 48))
global RLTBtnHidden := IniRead(RLTINI, "RLTools", "ButtonHidden", 0) = 1
global RLTParked := []
global RLTBtnAlpha := Integer(IniRead(RLTINI, "RLTools", "ButtonAlpha", 100))
RLTApplyBtnAlpha()
if RLTBtnHidden || ED.side != ""
    RLTBtn.Hide()

global RLTWinW := 940, RLTSide := OPSideless() ? 12 : 176, RLTW := RLTWinW - RLTSide, RLTH := 640
RLTSized(RZSaved("Window", 940, 640)*)
RLTSized(w, h) {
    global RLTWinW := w, RLTH := h, RLTW := w - RLTSide
    more := w - 940, YALWide(more - more // 3, more // 3)
}
global RLTScrolledAt := -1000, RLTScroll := Map(), RLTContentEnd := 0, RLTTop := 90
OnMessage(0x20A, RLTP(PSMsg(RLTMenuWheel)))
global RLTTab := MNTab(IniRead(RLTINI, "RLTools", "Tab", "COMBAT"))
global RLTZones := Map(), RLTHz := ""
global RLTMenu := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000 +Owner" RLTBtn.Hwnd, "RLTools menu")
RLTMenu.BackColor := "2A1F14"
RLTMenu.MarginX := 0, RLTMenu.MarginY := 0
global RLTMenuPic := RLTMenu.AddPicture("x0 y0 w" RLTWinW " h" RLTH " +0xE")
PSOn(RLTMenu, RLTMenuPic, () => RLTRenderMenu())
for p in [[MOPanel, MOPanelPic, MORenderPanel], [BOPanel, BOPanelPic, BORenderPanel], [BOTkPanel, BOTkPic, BOTkRender], [BOAddMenu, BOAddMenuPic, ""], [HEWin, HEPic, HERender]
        , [SWPicker, SWPickerPic, SWRenderPicker], [OBEd, OBEdPic, OBEdRender], [OBPx, OBPxPic, OBPxRender], [TRPanel, TRPic, TRRender], [KCPanel, KCPic, KCRender], [ECWin, ECPic, ECRender]
        , [ABPkWin, ABPkPic, ABPkRender], [JNWin, JNPic, JNRender], [QJWin, QJPic, QJRender], [RLTDrop, RLTDropPic, RLTDropRender], [ACPanel, ACPic, ACRender], [ACInd, ACIndPic, ACRenderInd]
        , [ACEditGui, "", ""], [STPanel, STPic, STRender], [IHPanel, IHPic, IHRender], [GRWin, GRPic, GRRender], [SDWin, SDPic, SDRender], [HLWin, HLPic, HLRender], [HPWin, HPPic, HPRender]
        , [CMEWin, CMEPic, CMERender], [CMAWin, CMAPic, CMAlignDraw], [CPWin, CPPic, CPRender], [CZWin, CZPic, CZRender]]
    PSOn(p*)
for pl in RLTPlugins()
    if pl.HasProp("panels")
        for p in pl.panels
            PSOn(p[1], p[2], p[3])
RZ["Window"] := {win: RLTMenu, least: [940, 640], on: () => true, get: () => [RLTWinW, RLTH], put: RLTSized, draw: () => RLTRenderMenu()}
RZ["List"] := {win: ECWin, least: [440, 380], on: () => ECShown && (EL.side = "" || EL.s = 1), get: () => [ECW, ECH], put: ECSized, draw: () => ECRender()
    , off: () => EL.side = "" ? [0, 0] : [EL.fit.body[1] + (ELFlat() ? 0 : ELShift()), EL.fit.body[2] + (ELFlat() ? ELShift() : 0)]
    , place: () => EL.side != "" ? (ELPlace(), true) : false}
RZ["Help"] := {win: HPWin, least: [640, 400], on: () => true, get: () => [HPW, HPH], put: HPSized, draw: () => HPRender()}
RLTRun("Tab see-through", TATick, 200, TAAny, true)
RLTRun("Roblox eye", RLTEyeKeep, 3000, () => WinExist("ahk_group Roblox"))
SetTimer RLTP(LKNow), -1500

OnMessage(0x201, RLTP(PSMsg(RLTClick)))
OnMessage(0x204, RLTP(PSMsg(RLTRightClick)))
OnMessage(0x232, RLTP(RLTPanelMoved))
OnMessage(0x18, RLTP(RLTPanelShown))
SetTimer RLTP(RLTHoverCheck), 40
SetTimer RLTP(RLTVisCheck), 150
A_TrayMenu.Insert("1&", "Open RLTools menu", (*) => RLTOpenFromTray())
A_TrayMenu.Insert("2&", "Reset to default position", (*) => RLTResetPositions())
HotIf RLTEscHI
Hotkey "Esc", RLTEscClose
HotIf
A_TrayMenu.Insert("3&", "Hide RLTools", (*) => RLTSetBtnHidden(!RLTBtnHidden))
if RLTBtnHidden
    SetTimer () => HASetAll(true), -2000
A_TrayMenu.Insert("4&", "RLTOOLS tab at the screen's edge", (*) => EDSetOn(!ED.on))
A_TrayMenu.Insert("5&", "Always show the button or tab", (*) => RLTSetAlways(!RLTAlways))
global RLTAlphaMenu := Menu()
for pct in [100, 75, 50, 25]
    RLTAlphaMenu.Add(pct " %", RLTSetBtnAlpha.Bind(pct))
A_TrayMenu.Insert("6&", "Button transparency", RLTAlphaMenu)
A_TrayMenu.Insert("7&", "Lag check (60 s)", (*) => RLTLagBegin())
global RLTLookMenu := Menu()
for i, p in OPPacks
    RLTLookMenu.Add(p, ((n, *) => (OPSet(n), RLTTrayChecks())).Bind(i - 1))
A_TrayMenu.Insert("8&", "Look", RLTLookMenu)
A_TrayMenu.Insert("9&", "Unlock the opener (drag it)", (*) => OPSetUnlocked(!OPUnlocked()))
A_TrayMenu.Insert("10&")
SetTimer RLTLagStart, -3000
RLTTrayChecks()
A_IconTip := "RLTools"
try TraySetIcon(A_LineFile "\..\core\img\rltools.png")
RLTRenderBtn()

if A_Args.Length && A_Args[1] = "--preview"
    RLTPreview(A_Args.Length > 1 ? A_Args[2] : A_Temp), ExitApp()
if UPShowsChanges(IniRead(RLTINI, "RLTools", "Version", ""), RLTVersion, RLTFresh || FileExist(A_ScriptDir "\.git"))
    SetTimer () => HPOpen("CHANGES"), -1500
if UPBigNews(IniRead(RLTINI, "RLTools", "Version", ""), RLTVersion, RLTFresh || FileExist(A_ScriptDir "\.git"))
    SetTimer HLBigNews, -2500
if IniRead(RLTINI, "RLTools", "Version", "") != RLTVersion
    IniWrite RLTVersion, RLTINI, "RLTools", "Version"
if RLTFresh
    SetTimer () => PGAskName(() => SetTimer(() => HLStart(1), -100)), -500
return

RLTPreview(dir) {
    global RLTPreviewFile, RLTTab
    for kind in ["normal", "hover", "selected"] {
        RLTPreviewFile := dir "\button-" kind ".png"
        bmp := RLTCanvas(48, 48, &g), RLTDrawButton(g, kind), RLTShow(bmp, g, RLTBtnPic)
    }
    for pg in MNPages
        if pg.Length > 1 {
            RLTPreviewFile := dir "\menu-" pg[1] ".png", RLTTab := pg[1]
            RLTRenderMenu()
        }
    for t in [1, 3, 10, 11] {
        RLThemeUse(TMRead(TMReady[t][2])), RL.vines := t = 3 ? 2 : 1
        for pg in ["SETTINGS", "COMBAT", "ACCOUNTS"]
            RLTPreviewFile := dir "\theme-" TMReady[t][1] "-" pg ".png", RLTTab := pg, RLTRenderMenu()
        if t > 1
            RLTPreviewFile := dir "\theme-" TMReady[t][1] "-clicker.png", ACRender()
    }
    for t in TMReady
        if A_Index > 1 {
            RLThemeUse(TMRead(t[2]))
            for pg in ["BANK", "DASH"]
                RLTPreviewFile := dir "\theme-" t[1] "-" pg ".png", RLTTab := pg, RLTRenderMenu()
        }
    RLThemeLoad(RLTINI)
    global HELay := {kind: "inventory", file: "hotbar", grad: "sync", hidden: false, div: 0, dx: 0, yb: 0, w: 1, h: 1, name: "Inventory Colour"}
    wasL := BOLayers.Clone(), BOLayers.Push(HELay), BOLayers.Push({kind: "hotbar", file: "hotbar", grad: HELooks[3][2], hidden: false, div: 0, dx: 0, yb: 0, w: 1, h: 1, name: "Hotbar Colour"})
    RLTPreviewFile := dir "\hotbar-editor-inventory.png", HERender()
    global BOLayers := wasL, HELay := ""
    RLTPreviewFile := dir "\changes.png", HPOpen("CHANGES"), HPWin.Hide()
    global HPFile := "HELP", RLTSearch := "gate"
    RLTPreviewFile := dir "\menu-SEARCH.png"
    RLTRenderMenu()
    RLTSearch := "zzz", RLTPreviewFile := dir "\menu-SEARCH-nothing.png"
    RLTRenderMenu()
    RLTSearch := ""
    global YAList, YALoaded := true, YACurId := "a", YAId := "a", YAPlanned, YASaid
    Demo(id, more*) {
        v := YANew(id)
        loop more.Length // 2
            v[more[A_Index * 2 - 1]] := more[A_Index * 2]
        return {id: StrLower(SubStr(id, 1, 1)), v: v}
    }
    YAList := [Demo("alpha_rogue", "Account|Game", "Maes", "Account|Class", "Deep Knight", "Account|Race", "Gaian", "Account|Sub", "Alchemist", "Account|Star", 1, "Account|Flags", "Lannis' Amulet;SHARED", "Account|Edict", "Seer", "Account|Alias", "Main. Snap Ignis next.", "Account|Folder", "Mains"
            , "Account|Notes", "Main. Snap Ignis next.`nAsk Bertram for the Phoenix Down, long enough that it has to go on in the next line.`nDon't grip before day 35.", "Life|Lives", 2, "Life|Day", 31, "Roll|Day", 31, "Roll|Count", 17, "Kills|Total", 128, "Kills|Life", 14, "Kills|Best", 22, "Castle|At", DateAdd(A_NowUTC, -400, "Seconds"), "Life|Deaths", 3, "Log|20261210180000-01", "died|12|9 kills that life, 2 lives left", "Log|20261212200000-01", "pd|15|from rl_bank_01, 3 lives now", "Log|20261215210000-01", "died|30|22 kills that life, 2 lives left", "Account|Rid", 11, "Account|Ram", 1)
        , Demo("bertram_rl", "Account|Game", "Bertram", "Account|Color", "4A86D8", "Account|Race", "Vind", "Account|Edict", "Healer", "Account|Class", "Necromancer + Dragon Knight", "Account|Sub", "Blacksmith", "Account|Star", 1, "Account|Flags", "MAIN;PVP;EU SERVER;SHARED;Philosopher's Stone;VAMPIRE", "Life|Lives", 1, "Life|Day", 12, "Account|Folder", "Mains", "Account|Rid", 12, "Account|Ram", 1)
        , Demo("rl_bank_01", "Account|Color", "F2D04A", "Account|Folder", "Banks", "Account|Flags", "BANK", "Life|Day", 88), Demo("Khei_Vault", "Account|World", "khei", "Account|Race", "Tsorian", "Life|Chance", 20, "Life|Day", 40, "Account|Folder", "Grips", "Account|Flags", "BANK"), Demo("dora", "Account|Class", "Spy", "Life|Lives", 1, "Life|Day", 4)]
    global YAFolds := ["Empty one"], YAShut := "Banks", YASide
    RLTTab := "ACCOUNTS", RLTPreviewFile := dir "\accounts-no-ram.png"
    RLTRenderMenu()
    DetectHiddenWindows true
    RM.seen := "12", RM.auto := true, RM.key := "00", RM.open := Map(11, RLTMenu.Hwnd, 12, RLTMenu.Hwnd)
    JN.ids := [YAList[1].id], RLTPreviewFile := dir "\join.png", JNRender()
    YASel["a"] := YASel["b"] := YASel["r"] := 1, RLTPreviewFile := dir "\accounts-many.png", RLTRenderMenu(), YASel.Clear()
    for s in ["", "edit", "log", "ram"] {
        YASide := s, RLTPreviewFile := dir "\accounts" (s = "" ? "" : "-" s) ".png"
        RLTRenderMenu()
    }
    YASide := "", RLTScroll["ACCOUNTS"] := 9999, RLTPreviewFile := dir "\accounts-scrolled.png"
    RLTRenderMenu()
    RLTScroll["ACCOUNTS"] := 0, RLTSearch := "mains", RLTPreviewFile := dir "\accounts-search.png"
    RLTRenderMenu()
    RLTSearch := "", keepA := YAList
    YAList := [Demo("alpha_bank", "Items|Silver", 7830, "Items|Phoenix Down", 1, "Items|Rift Gem", 1, "Items|Scroll of Telorum", 1, "Items|Scroll of Ignis", 30, "Items|Health Potion", 23, "Bank|Info", "scrolls", "Account|Ram", 1), Demo("bank_two", "Items|Silver", 5150, "Items|Mysterious Artifact", 2, "Account|Ram", 1)
        , Demo("castle_bank", "Items|Silver", 200, "Items|Phoenix Down", 1, "Account|Flags", "BANK"), Demo("dry_bank", "Account|Flags", "BANK"), Demo("eth_khei", "Account|World", "khei", "Items|Silver", 1900, "Items|Phoenix Flower", 7, "Items|Scroll of Sraunus", 2, "Items|Rift Gem", 1)]
    global ABOpenRows := Map("SILVER", 1, "VALU", 1, "Rift Gem", 1, "PHOENIX FLOWERS", 1, "Scroll of Ignis", 1), ABTab, ABSide, ABAccId := "a", ABLogs, ABItemsFor := "a", ABItemsTab, ABPlan
    ABLogs := [{op: "3", at: A_Now, why: "put on bank_two", moves: [{id: "b", item: "Mysterious Artifact", n: 1}], undone: false}, {op: "2", at: A_Now, why: "30,000 silver put away", moves: [{id: "a", item: "Silver", n: 2170}, {id: "b", item: "Silver", n: 4850}], undone: true}]
    RLTTab := "BANK"
    for s in ["", "acc", "plan", "log", "items", "khei", "total"] {
        ABTab := s = "khei" ? "KHEI" : s = "total" ? "TOTAL" : "GAIA", ABSide := StrLen(s) > 3 && s != "plan" && s != "items" ? "" : s, RLTPreviewFile := dir "\bank" (s = "" ? "" : "-" s) ".png"
        ABPlan := {into: true, n: 30000, khei: false, left: 0, rows: ABPlanIn(ABAccs(false), 30000)}
        RLTRenderMenu()
    }
    ABPk.title := "Which account is it banked on?", ABPk.item := "Rift Gem", ABPk.add := true, RLTPreviewFile := dir "\bank-pick.png", ABPkRender()
    ABOpenRows := Map(), ABTab := "GAIA", ABSide := "", ABLogs := "", ABItemsFor := "", RLTTab := "ACCOUNTS", YAList := keepA
    RM.auto := false, RM.key := ""
    YACurId := "", YAPlanned := YAPlan([{title: "x", accounts: [{name: "BankTwo", items: Map()}, {name: "BankKhei", items: Map("Rift Gem (Khei)", 1)}]}], [{name: "Maes", total: 412, life: 3, best: 40}, {name: "Colours", total: 7, life: 0, best: 0}], YAList)
    YAPlanned[4].to := "none", RLTPreviewFile := dir "\accounts-bring.png"
    RLTRenderMenu()
    YAPlanned := "", YAList := [], YAFolds := [], RLTPreviewFile := dir "\accounts-none.png"
    RLTRenderMenu()
    for k, e in [["L", 1.0], ["L", 0.0], ["R", 1.0], ["T", 1.0], ["B", 0.0]] {
        ED.side := e[1], ED.s := e[2], ED.open := e[2] = 1, ED.fit := EDFitNow(e[1], 900, 400, 0, 0, 1920, 1080), ED.hz := k = 1 ? "bank" : ""
        RLTPreviewFile := dir "\edge-tab-" k e[1] ".png"
        EDRender()
    }
    global EDK := 0.75
    for k, e in [["L", 1.0], ["T", 1.0]] {
        ED.side := e[1], ED.s := e[2], ED.open := true, ED.fit := EDFitNow(e[1], 900, 400, 0, 0, 1920, 1080), RLTPreviewFile := dir "\edge-tab-small-" e[1] ".png"
        EDRender()
    }
    EDK := 1
    ED.side := "", ED.fit := ""
    RLTPreviewFile := dir "\menu-SETTINGS-scrolled.png", RLTTab := "SETTINGS", RLTScroll["SETTINGS"] := 9999
    RLTRenderMenu()
    RLTScroll["SETTINGS"] := 0
    global DLEnabled
    wasDL := DLEnabled, DLEnabled := true, DL.recs := [{path: "C:\Gone\a", account: "bertram_rl", game: "Bertram", time: "20261218213000", before: 3, after: 2, kind: "life", made: ""}
        , {path: "C:\Gone\b", account: "illu_alt", game: "Mira", time: "20261218204500", before: 1, after: 0, kind: "wiped", made: "no"}, {path: "C:\Gone\c", account: "grip_acc", game: "", time: "20261217190000", before: 2, after: 1, kind: "life", made: "1"}]
    RLTPreviewFile := dir "\menu-DEATHS-demo.png", RLTTab := "DEATHS"
    RLTRenderMenu()
    VC.recs := [{path: "C:\Gone\d", account: "bertram_rl", game: "Bertram", time: "20261220013000", before: "", after: "", kind: "clip", made: ""}]
    RLTPreviewFile := dir "\menu-CLIPS-demo.png", RLTTab := "CLIPS", RLTRenderMenu(), VC.recs := "", RLTTab := "DEATHS"
    DL.page := "set", RLTPreviewFile := dir "\menu-DEATHS-settings.png"
    RLTRenderMenu()
    DL.page := "cards", DL.recs := "", DLEnabled := wasDL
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
        , "ping", 100, "repeat", 1, "align", 1, "note", "Stand on the crate and face the gate.", "size", "1920x1080", "turn", 100, "anykey", 0, "zoom", 6, "move", 1)}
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
    RLTPreviewFile := dir "\baroverlay-ticks.png"
    bmp := RLTCanvas(440, 60, &g), RLChamfer(g, 15, 16, 410, 28, 0, RL.copper), RLChamfer(g, 17, 18, 406, 24, 0, 0xFFC0392B)
    for t in BOTicks(406, 24, 5)
        RLChamfer(g, 17 + t.x, 18 + t.y, t.w, t.h, 0, RL.dark), RLChamfer(g, 17 + t.x, 18 + t.y, 1, t.h, 0, RL.copper)
    RLTShow(bmp, g, RLTBtnPic)
    BOLayers := BOLayersReal
    for i, secs in [0, 1.6, 0.4] {
        RLTPreviewFile := dir "\cooldown-" i ".png"
        bmp := RLTCanvas(CDW, CDH, &g, 0), CDDraw(g, CDList[1], secs), RLTShow(bmp, g, RLTBtnPic)
    }
    for i, w in [{n: 5, max: 5, fill: 0, secs: 0, next: 0, wind: true, cool: false}, {n: 3, max: 5, fill: 0, secs: 47, next: 0, wind: true, cool: false}, {n: 1, max: 5, fill: 0, secs: 12, next: 0, wind: true, cool: false}
        , {n: 10, max: 10, fill: 0, secs: 0, next: 0, wind: false, cool: false}, {n: 6, max: 10, fill: 0, secs: 18, next: 0, wind: false, cool: false}, {n: 0, max: 10, fill: 0.45, secs: 33, next: 0, wind: false, cool: true}]
        RLTPreviewFile := dir "\dodges-" i ".png", bmp := DOBPicture(w), DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g := 0), RLTShow(bmp, g, RLTBtnPic)
    for i, secs in [0, 4.1] {
        RLTPreviewFile := dir "\cooldown-potion-" i ".png"
        bmp := RLTCanvas(CDW, CDH, &g, 0), CDDraw(g, CDFind("Potion"), secs), RLTShow(bmp, g, RLTBtnPic)
    }
    global BOEnabled, CDMatch
    cdWas := [BOLayers, BOEnabled, CDMatch], CDMatch := true, BOEnabled := true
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
    RLTPreviewFile := dir "\dynamic-brackets.png"
    saved := [DMBr["SnapTop"], DMBr["RegBottom"]]
    DMBr["SnapTop"] := A_LineFile "\..\core\img\rltools.png", DMBr["RegBottom"] := DMBr["SnapTop"]
    bar := {x: 80, y: 40, w: 34, h: 300}
    bmp := RLTCanvas(bar.w + 200, bar.h + 80, &g)
    RLChamfer(g, bar.x, bar.y, bar.w, bar.h, 0, 0xFF524049)
    DMDrawItems(g, DMLayout(bar, 55, {name: "Ignis", reg: [85, 100], snap: [50, 60]}, true), 0, 0, "Ignis")
    RLTShow(bmp, g, RLTBtnPic)
    DMBr["SnapTop"] := saved[1], DMBr["RegBottom"] := saved[2]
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
    OBExportImage(dir "\export-image.png")
    OBSel := 0, RLTPreviewFile := dir "\builder-dynamic.png"
    OBEdRender()
    OBLayers := keepL, OBSel := keepS
    global OBPxLayer := tx, OBPxCols := 96, OBPxRows := 64, OBPxBuf := Buffer(96 * 64 * 4, 0)
    loop 96 * 64
        NumPut("uint", Mod(A_Index, 7) = 0 ? 0xFFE6AB71 : Mod(A_Index, 5) = 0 ? 0xFF9370DB : 0, OBPxBuf, (A_Index - 1) * 4)
    OBPxFit()
    RLTPreviewFile := dir "\pixel-editor.png"
    OBPxRender()
    global TRClass, TRSkill, TRPlan, TRMsg, KCCache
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
    keepKC := KCCache.Clone()
    for k, v in Map("SessionOn", 1, "Session", 14, "SessionStart", A_Now, "LifeOn", 1, "TempOn", 1, "Temp", 5, "TempMode", "button", "Total", 128)
        KCCache[k] := v
    RLTPreviewFile := dir "\killcounter-temp.png"
    KCRender()
    KCCache := keepKC
    for i, look in [false, true] {
        RLTPreviewFile := dir "\killcounter-box-temp-" i ".png"
        bmp := KCDrawBox([["KILLS", 128, "total", ""], ["SESSION", 14, "session", "1:02:33"], ["TEMP", 5, "temp", "", true]], look, &w, &h)
        g := 0, DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g), RLTShow(bmp, g, RLTBtnPic)
    }
    RLTPreviewFile := dir "\killcounter-icons.png"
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
    RLTPreviewFile := dir "\snaptrainer.png", STT.spell := "Ignis", STT.casts := 37, STRender(), STT.spell := "", STT.casts := 0
    RLTPreviewFile := dir "\shiftlock.png"
    bmp := RLTCanvas(200, 24, &g, 0xFF6B7A5A)
    for i, d in [["Ignis", {on: true, snap: false}, "3.5"], ["Ignis", {on: true, snap: true}, ""], ["Ignis", {on: false, snap: false}, "12"], ["", {on: true, snap: false}, "2m"]]
        p := SLPicture(d[1], d[2], d[3]), DllCall("gdiplus\GdipDrawImageI", "ptr", g, "ptr", p, "int", 4 + (i - 1) * 49, "int", 2), DllCall("gdiplus\GdipDisposeImage", "ptr", p)
    RLTShow(bmp, g, RLTBtnPic)
    RLTPreviewFile := dir "\autoclicker.png"
    ACRender()
    try {
        RLTPreviewFile := dir "\dashboard.png"
        DB.gui := Gui(), DB.pic := DB.gui.AddPicture("x0 y0 w10 h10")
        mk(n, g, l, d, s) => {a: {id: n, v: Map("Account|Name", n, "Account|Game", g, "Life|Lives", l, "Life|Day", d, "Account|Star", s, "Account|Build", "Blademaster", "Account|Color", n = "bertram_rl" ? "3FA9F5" : n = "farm_acc" ? "6FCF5A" : "")}, h: n = "bertram_rl" ? 1 : 2}
        DB.tiles := [mk("bertram_rl", "Bertram", "3", "12", 1), mk("illu_alt2", "Wren", "1", "4", 0), mk("farm_acc", "Odo", "2", "30", 0)]
        DB.danger := Map(2, 1), DBSize(), DBDraw()
        RLTPreviewFile := dir "\dashboard-picked.png", DB.picked := Map("bertram_rl", 1, "farm_acc", 1), DBDraw()
        DB.demo := DB.tiles, RLTPreviewFile := dir "\menu-DASH-picked.png", RLTTab := "DASH", RLTRenderMenu(), DB.picked := Map()
        RLTPreviewFile := dir "\menu-DASH-demo.png", RLTRenderMenu(), DB.DeleteProp("demo")
        RLTPreviewFile := dir "\dashboard-20.png", many := []
        loop 20
            many.Push(mk("account" A_Index, "Name" A_Index, Mod(A_Index, 3) + 1 "", A_Index * 3 "", A_Index <= 3))
        DB.tiles := many, DB.scroll := 150, DBSize(), DBDraw()
        DB.gui.Destroy(), DB.gui := "", DB.tiles := [], DB.danger := Map(), DB.scroll := 0
    }
    for p in RLTPlugins()
        if p.HasProp("preview")
            p.preview.Call(dir)
    keepIH := IHItems
    global IHItems := [{name: "Lava Bracelet", color: 0xFFFF6A2A, fill: true, on: true, frame: ""}, {name: "Gem", color: 0xFF4FA3FF, fill: false, on: false, frame: ""}]
    global IHH := 150 + IHItems.Length * 40
    RLTPreviewFile := dir "\invhighlight.png"
    IHRender()
    if FileExist(card := A_ScriptDir "\tests\fixtures\inv-card-rogueman.png") {
        src := RLTLoadImage(card), cp := IHCardParts(RLTBitmapPixels(src))
        RLTPreviewFile := dir "\invhighlight-frame.png"
        bmp := RLTCanvas(240, 100, &g, 0xFF5A6E3A)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
        bmp := RLTCanvas(240, 100, &g, 0xFF1E2A2A)
        FileCopy card, A_Temp "\Preview Card.card.png", 1
        global IHDir
        keepDir := IHDir, IHDir := A_Temp
        for i, f in [false, true] {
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
    RLTPreviewFile := dir "\invhighlight-items.png"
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
    global ECPage, ECOpenStep, ECWho
    keepP := ECPage
    ne := {file: "", title: "Two necromancers", type: "Custom", state: {checked: Map("s_1_Scholar_o1", 1, "s_1_Scholar_q1", 1, "s_1_Scholar_buy", 1, "s_1_SigilHelmet_or", 1, "s_1_SigilHelmet_dr", 1, "s_1_SigilHelmet_ky", 1), tally: Map("s_1_Necromancer_al", 12, "silver", 1800, "i_BoundBook", 22), spells: [], goals: []}}
    for goal in ECNecroGoals()
        CLAddGoal(ne.state, goal)
    ECLists := [cu, ca, ne], ECWho := ""
    for li, name in ["class", "own", "necro"]
        for page in ["steps", "need", "setup"] {
            ECSel := li, ECPage := page, ECRowScroll := 0, ECOpenStep := li = 1 ? "s_1_Ubergripaccount_p6" : ""
            RLTPreviewFile := dir "\edict-" name "-" page ".png"
            ECRender()
        }
    for l in ECLists
        l.id := "p" A_Index, l.account := "", l.refs := []
    ECLists.Push({file: "", id: "p4", title: "All at once", type: "Together", account: "", refs: ["p2", "p3"], state: {checked: Map(), tally: Map(), spells: [], goals: []}}), ECSel := 4
    for page in ["steps", "need", "setup"] {
        ECPage := page, ECRowScroll := 0, RLTPreviewFile := dir "\edict-both-" page ".png"
        ECRender()
    }
    global RLTTab := "LISTS"
    for i in [1, 4] {
        ECSel := i, RLTPreviewFile := dir "\lists-" i ".png"
        RLTRenderMenu()
    }
    global BMBuilds, BMSel, BMTab
    keepB := BMBuilds, keepBS := BMSel, BMSel := "b1", RLTTab := "BUILDS"
    BMBuilds := [{id: "b1", v: Map("Build|Class", "Master Necromancer", "Build|Race", "Castellan", "Build|Sub", "Alchemist", "Snaps|List", "Gate;Ignis;Gelidus", "Edict|Name", "Seer", "Edict|Tier", "2", "Edict|Wipes", "1")}
        , {id: "b2", v: Map("Build|Name", "Fast one", "Build|Class", "Assassin", "Build|Super2", "Necromancer", "Build|Race", "Vind", "Want|Vampire", "1", "Base|Pit Fighter", "1")}]
    for i in [1, 2]
        for t in ["build", "extras", "route"] {
            BMSel := "b" i, BMTab := t, RLTPreviewFile := dir "\builds-" i "-" t ".png"
            RLTRenderMenu()
        }
    ECLists.Push({file: "", id: "p5", title: "Master Necromancer", type: "Build", build: "b1", account: "", refs: [], state: {checked: Map("s_1_Scholar_buy", 1), tally: Map(), spells: [], goals: []}}), ECSel := 5, BMFill(ECLists[5])
    for page in ["steps", "need", "setup"] {
        ECPage := page, ECRowScroll := 0, RLTPreviewFile := dir "\edict-build-" page ".png"
        ECRender()
    }
    RLTTab := "LISTS", BMTab := "build", BMBuilds := keepB, BMSel := keepBS, ECLists.Pop(), ECSel := 4
    EL.side := "L", EL.fit := ELFit("L", 400, 0, 0, 1920, 1080, ECW, ECH), EL.s := 1.0, EL.open := true, ECPage := "steps", RLTPreviewFile := dir "\edict-edge.png"
    ECRender()
    for sd in ["T", "L"] {
        EL.side := sd, EL.fit := ELFit(sd, 400, 0, 0, 1920, 1080, ECW, ECH), EL.s := 0.0, EL.open := false, RLTPreviewFile := dir "\edict-edge-closed-" sd ".png"
        ECRender()
    }
    EL.side := "", EL.fit := "", EL.s := 0.0, EL.open := false, ECSel := 3
    ECPage := "need", ECRowScroll := 9999, RLTPreviewFile := dir "\edict-necro-need-end.png"
    ECRender()
    ECPage := keepP, ECOpenStep := "", ECWho := "", ECRowScroll := 0, ECShown := false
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

RLTPreviewNewArt(dir) {
    global HLAt, RLTPreviewFile
    loop HLSteps.Length {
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

RLTOursActive() {
    try return WinGetPID("A") = DllCall("GetCurrentProcessId")
    return false
}

RLTVisCheck() {
    global RLTShownNow, RLTOverlayNow, RLTFromGame
    static RLTAwayChecks := 0
    RLTRunSync()
    if ED.side != ""
        EDAlpha()
    if RLTRobloxActive()
        RLTFromGame := true, RLTDesk.Clear()
    else if !RLTOursActive() && WinExist("A")
        RLTFromGame := false
    want := RLTRobloxActive() || RLTOursActive() || RLTPickPrompt != "" || RLTCapturing != ""
    if !want && RLTShownNow {
        if !WinExist("A") || ++RLTAwayChecks < 3
            want := true
    } else
        RLTAwayChecks := 0
    ov := want && !RLTOverlaysOff && RLTInGame()
    if want != RLTShownNow {
        RLTShownNow := want
        if want {
            RLTUnparkPanels()
        } else {
            RLTParkPanels()
            RLTRenderBtn()
        }
        for f in RLTAllRows()
            if f.HasProp("view") && !f.HasProp("overlay")
                f.view.Call(want)
    }
    RLTBtnSync()
    if ov != RLTOverlayNow {
        RLTOverlayNow := ov
        for f in RLTAllRows()
            if f.HasProp("view") && f.HasProp("overlay")
                f.view.Call(ov)
    }
}

RLTGetHideOutOfGame() => RLTHideOutOfGame
RLTSetHideOutOfGame(on) {
    global RLTHideOutOfGame := on
    if !on
        RLTOverlaySetDim(false)
    IniWrite on ? 1 : 0, RLTINI, "RLTools", "HideOutOfGame"
}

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
    BLSync()
}

RLTHudCold(wParam, lParam, *) {
    RLTHud.fb := wParam, RLTHud.fbAt := A_TickCount
    return 0
}
RLTHudSaw(wParam, lParam, msg, hwnd) {
    if !RLTHudNeed() {
        DllCall("PostMessage", "ptr", lParam, "uint", 0x8073, "ptr", 0, "ptr", 0)
        return 0
    }
    if lParam != RLTHud.hwnd
        RLTHud.fbOn := -1, RLTHud.ctOn := -1, RLTHud.othOn := -1, RLTHud.dgOn := -1, RLTHud.rnOn := -1
    RLTHud.bits := wParam, RLTHud.at := A_TickCount, RLTHud.hwnd := lParam
    want := !YAReads() ? 0 : RLTHudLooks() ? 1 : 3
    if want != RLTHud.ctOn
        RLTHud.ctOn := want, DllCall("PostMessage", "ptr", lParam, "uint", 0x807E, "ptr", want, "ptr", 0)
    if (oth := YAReads() && (DLOthersOn() || DBOn() || AAAny() || DBShown() || RLTMenuOpen() && RLTView() = "DASH" || ECAutoTag != "") ? 1 : 0) != RLTHud.othOn
        RLTHud.othOn := oth, DllCall("PostMessage", "ptr", lParam, "uint", 0x80A4, "ptr", oth, "ptr", 0)
    if (dg := CSDodgeWant()) != RLTHud.dgOn
        RLTHud.dgOn := dg, DllCall("PostMessage", "ptr", lParam, "uint", 0x80AA, "ptr", dg, "ptr", 0)
    if (rn := CSRuneWant()) != RLTHud.rnOn
        RLTHud.rnOn := rn, DllCall("PostMessage", "ptr", lParam, "uint", 0x80AC, "ptr", rn, "ptr", 0)
    return 0
}
RLTHudFresh() {
    if A_TickCount - RLTHud.at < 3000
        return true
    if A_TickCount - RLTHud.started > 10000 && !(A_Args.Length && A_Args[1] = "--preview") {
        RLTHud.started := A_TickCount
        try Run '"' RLTAhk("HUD") '" "' A_ScriptDir '\core\HudRun.ahk" ' A_ScriptHwnd
    }
    return false
}
RLTEyeKeep() {
    static RLTEyePid := 0
    if A_Args.Length && A_Args[1] = "--preview" || RLTEyePid && ProcessExist(RLTEyePid)
        return
    try Run '"' RLTAhk("Eye") '" "' A_ScriptDir '\core\EyeRun.ahk" ' A_ScriptHwnd, , , &pid
    RLTEyePid := pid ?? 0
}
RLTHudNeed() => YAReads() || RLTHudLooks() || CSDodgeWant() || CSRuneWant()
RLTHudLooks() => !RLTOverlaysOff && (FBNeed() || RLTHideOutOfGame && RLTOverlaysOn())
RLTHudStop() {
    if RLTHudNeed()
        return
    if RLTHud.hwnd
        DllCall("PostMessage", "ptr", RLTHud.hwnd, "uint", 0x8073, "ptr", 0, "ptr", 0), RLTHud.hwnd := 0, RLTHud.at := 0, RLTHud.fbAt := 0
    RLTHud.started := 0
}
RLTOverlaysOn() => MOEnabled || BOEnabled || CDEnabled || FBNeed() || IHEnabled || ISEnabled || KCEnabled || MMEnabled || GAEnabled && GAQuickNow()
RLTInGame() {
    global RLTInGameMiss
    if !RLTHideOutOfGame || !RLTOverlaysOn() {
        RLTOverlaySetDim(false)
        return true
    }
    if RLTHudFresh() {
        b := RLTHud.bits
        count := b & 1, inv := !count && b & 2
        seen := count || inv || b & 4 || b & 8
    } else {
        count := RLTCountersSeen(), inv := !count && RLTInventorySeen()
        seen := count || inv || RLTMenuButtonSeen() || RLTHealthBarSeen()
    }
    RLTOverlaySetDim(inv)
    SetTimer RLTP(RLTFadeTick), RLTOverlayDim && RLTFade ? [50, 15][RLTFade] : 0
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

RLTHealthBarSeen() {
    try WinGetClientPos &wx, &wy, &ww, &wh, "ahk_group Roblox"
    catch
        return false
    if ww < 100 || wh < 100
        return false
    try {
        b := RLTCountersBox(wx, wy, ww, wh)
        if RLTCountersIn(RLTGrab(b.x, b.y, b.w, b.h))
            return true
        if RLTFrameCovered
            return false
        b := RLTHealthLookBox(wx, wy, ww, wh)
        return RLTHealthFrameIn(RLTGrab(b.x, b.y, b.w, b.h), 1)
    }
    return false
}

RLTCountersSeen() {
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
    if ww < 100 || wh < 100
        return false
    b := RLTMenuLookBox(wx, wy, ww, wh)
    x1 := b.x, y1 := b.y, x2 := b.x + b.w - 1, y2 := b.y + b.h - 1
    try {
        if !PixelSearch(&fx, &fy, x1, y1, x2, y2, RL.copper & 0xFFFFFF, 14)
            return false
        return PixelSearch(&fx, &fy, x1, y1, x2, y2, RL.fill & 0xFFFFFF, 14)
            || PixelSearch(&fx, &fy, x1, y1, x2, y2, RL.hovFill & 0xFFFFFF, 14)
    } catch
        return false
}

RLTResetPositions() {
    MonitorGet(MonitorGetPrimary(), &l, &t, &r, &b)
    OPReset()
    EDLeave(), k := PSAt(r - 9, b - 9)
    RLTBtn.Move(r - Round(56 * k), b - Round(56 * k)), PSRefit(RLTBtn.Hwnd)
    try G.Move(r - Round((W + 8) * k), b - Round((H + 64) * k)), PSRefit(G.Hwnd)
    try ApplyRegion()
}

RLTPanels() => [RLTMenu, MOPanel, BOPanel, BOTkPanel, HEWin, SWPicker, OBEd, OBPx, TRPanel, KCPanel, ECWin, ABPkWin, JNWin, ACPanel, STPanel, IHPanel, GRWin, SDWin, HLWin, HPWin, CMPanel, CMEWin]

RLTPanelsZ(withAsk := false) {
    byHwnd := Map()
    list := RLTPanels()
    if withAsk
        list.Push(RLTAskGui, RLTDrop)
    for p in list
        if IsObject(p) && DllCall("IsWindowVisible", "ptr", p.Hwnd)
            byHwnd[p.Hwnd] := p
    out := []
    for h in WinGetList("ahk_pid " DllCall("GetCurrentProcessId"))
        if byHwnd.Has(h)
            out.Push(byHwnd[h])
    return out
}

RLTKeepPanelsOnTop() {
    if !IsSet(RLTMenu)
        return
    z := RLTPanelsZ(true)
    if !z.Length
        return
    isPanel := Map()
    for p in z
        isPanel[p.Hwnd] := true
    low := z[z.Length].Hwnd, above := []
    for h in WinGetList("ahk_pid " DllCall("GetCurrentProcessId")) {
        if h = low
            break
        if isPanel.Has(h) || h = RLTPickCover.Hwnd || h = RLTPickSel.Hwnd || RLTStaysOnTop(h)
            continue
        try if (WinGetExStyle(h) & 0x80000) && WinGetClass(h) != "tooltips_class32"
            above.Push(h)
    }
    loop above.Length
        DllCall("SetWindowPos", "ptr", above[above.Length + 1 - A_Index], "ptr", low, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
}

RLTStaysOnTop(h) {
    for x in RLTStayOnTop
        if x = h
            return true
    return false
}

RLTPosNames() {
    static m := 0
    if !IsObject(m) {
        m := Map()
        for p in [[MOPanel, "ManaCustomize"], [BOPanel, "GeneralOverlay"], [SWPicker, "Picker"], [TRPanel, "Training"]
                , [KCPanel, "KillCounter"], [OBEd, "Builder"], [OBPx, "PixelEditor"], [IHPanel, "InvHighlight"], [GRWin, "Gradient"], [SDWin, "ScreenDraw"], [HEWin, "HotbarEditor"], [HLWin, "Tutorial"], [HPWin, "Help"]
                , [CMEWin, "MacroSettings"]]
            if IsObject(p[1])
                m[p[1].Hwnd] := p[2]
        for pl in RLTPlugins()
            if pl.HasProp("panels")
                for p in pl.panels
                    m[p[1].Hwnd] := p[4]
    }
    return m
}
RLTPanelMoved(wParam, lParam, msg, hwnd) {
    if hwnd = RLTBtn.Hwnd
        SetTimer RLTP(EDDropped), -1
    if !IsSet(OBPx) || !(n := RLTPosNames()).Has(hwnd) || TDocks.Has(hwnd)
        return
    try {
        WinGetPos &x, &y, , , "ahk_id " hwnd
        IniWrite x "," y, RLTINI, "PanelPos", n[hwnd]
    }
}
RLTPanelShown(wParam, lParam, msg, hwnd) {
    if wParam && !RLTFromGame
        RLTDesk[hwnd] := true
    if !wParam || RLTPreviewFile != "" || !IsSet(OBPx) || !(n := RLTPosNames()).Has(hwnd) || TDocks.Has(hwnd)
        return
    if !RegExMatch(IniRead(RLTINI, "PanelPos", n[hwnd], ""), "^(-?\d+),(-?\d+)$", &m)
        return SetTimer(RLTKeepIn.Bind(hwnd), -1)
    x := Integer(m[1]), y := Integer(m[2]), seen := false
    loop MonitorGetCount() {
        MonitorGetWorkArea(A_Index, &l, &t, &r, &b)
        if x + 40 >= l && x + 40 < r && y + 20 >= t && y + 20 < b
            seen := true
    }
    if seen
        DllCall("SetWindowPos", "ptr", hwnd, "ptr", 0, "int", x, "int", y, "int", 0, "int", 0, "uint", 0x15), PSRefit(hwnd)
}

RLTKeepIn(hwnd) {
    try {
        WinGetPos &x, &y, &w, &h, "ahk_id " hwnd
        WinGetPos &mx, &my, , , RLTMenu
        MonitorGetWorkArea(MonitorUnder(mx + 20, my + 20), &l, &t, &r, &b)
        nx := Max(l, Min(r - w, x)), ny := Max(t, Min(b - h, y))
        if nx != x || ny != y
            WinMove(nx, ny, , , "ahk_id " hwnd), PSRefit(hwnd)
    }
}

RLTParkPanels() {
    global RLTParked := []
    for p in RLTPanelsZ()
        if !RLTDesk.Has(p.Hwnd)
            RLTParked.Push(p), p.Hide()
}

RLTUnparkPanels() {
    global RLTParked
    loop RLTParked.Length
        p := RLTParked[RLTParked.Length + 1 - A_Index], p.Show("NA"), RLTDesk.Has(p.Hwnd) && RLTDesk.Delete(p.Hwnd)
    RLTParked := []
}

RLTActivePanel() {
    a := WinExist("A")
    for p in RLTPanels()
        if a = p.Hwnd && DllCall("IsWindowVisible", "ptr", p.Hwnd)
            return p
    return ""
}
RLTEscHI(*) => !OBEyeOn && !RLTKeyWait && RLTActivePanel() != ""

RLTEscClose(*) {
    p := RLTActivePanel()
    if !IsObject(p)
        return
    if p = ACPanel && ACEditKey != ""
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
    RLTBtnSync(), RLTTrayChecks(), HASetAll(on)
}

RLTTrayChecks() {
    for p in OPPacks
        p = OP.look ? RLTLookMenu.Check(p) : RLTLookMenu.Uncheck(p)
    OPUnlocked() ? A_TrayMenu.Check("Unlock the opener (drag it)") : A_TrayMenu.Uncheck("Unlock the opener (drag it)")
    RLTBtnHidden ? A_TrayMenu.Check("Hide RLTools") : A_TrayMenu.Uncheck("Hide RLTools")
    for it in [["RLTOOLS tab at the screen's edge", ED.on], ["Always show the button or tab", RLTAlways]]
        if it[2]
            A_TrayMenu.Check(it[1])
        else
            A_TrayMenu.Uncheck(it[1])
    for pct in [100, 75, 50, 25]
        pct = RLTBtnAlpha ? RLTAlphaMenu.Check(pct " %") : RLTAlphaMenu.Uncheck(pct " %")
}

RLTOpenFromTray() {
    if RLTBtnHidden
        RLTSetBtnHidden(false)
    if !RLTMenuOpen()
        RLTToggleMenu()
    RLTMenu.Show()
}

RLTExit(*) {
    try {
        WinGetPos &x, &y, , , RLTBtn
        IniWrite(x, RLTINI, "RLTools", "BtnX"), IniWrite(y, RLTINI, "RLTools", "BtnY")
    }
    RLFontFree()
    DllCall("gdiplus\GdiplusShutdown", "ptr", GdipToken)
}

RLTMenuOpen() => IsSet(RLTMenu) && DllCall("IsWindowVisible", "ptr", RLTMenu.Hwnd)

RLTMenuPlace(how := "Hide ") {
    if OPOn() {
        OPPlaces(&qx, &qy, &mx, &my)
        RLTMenu.Show(how "x" mx " y" my " w" RLTWinW " h" RLTH)
        return PSRgn(RLTMenu.Hwnd, RLRgn(0, 0, RLTWinW, RLTH))
    }
    WinGetPos &bx, &by, , , RLTBtn
    if ED.side != ""
        bx := ED.x, by := ED.y
    MonitorGetWorkArea(MonitorUnder(bx, by), &l, &t, &r, &b)
    k := PSAt((l + r) // 2, (t + b) // 2)
    RLTMenu.Show(how "x" Max(l, l + (r - l - Round(RLTWinW * k)) // 2) " y" Max(t, t + (b - t - Round(RLTH * k)) // 2) " w" RLTWinW " h" RLTH)
    PSRgn(RLTMenu.Hwnd, RLRgn(0, 0, RLTWinW, RLTH))
}

RLTToggleMenu() {
    global RLTSearch
    if RLTMenuOpen() {
        RLTMenu.Hide(), MNSearchShut(), RLTSearch := ""
    } else {
        RLTMenuPlace("NA ")
        RLTRenderMenu()
    }
    RLTRenderBtn()
}

RLTClick(wParam, lParam, msg, hwnd) {
    if hwnd = RLTBtn.Hwnd || hwnd = RLTBtnPic.Hwnd {
        SetTimer(RLTP(RLTBtnPress), -1)
        return 0
    }
    if hwnd = RLTMenu.Hwnd || hwnd = RLTMenuPic.Hwnd {
        if RZHit("Window")
            return (SetTimer(RLTP(RZDrag.Bind("Window")), -1), 0)
        z := RLTZoneUnderMouse()
        if z = ""
            PostMessage 0xA1, 2, , , RLTMenu
        else
            SetTimer(RLTDoZone.Bind(z), -1)
        return 0
    }
}

RLTRightClick(wParam, lParam, msg, hwnd) {
    if (hwnd = RLTMenu.Hwnd || hwnd = RLTMenuPic.Hwnd) && (z := RLTZoneUnderMouse()) ~= "^ya:s:(edict|race|class|sub|tag):"
        return (SetTimer(() => (YATagOff(SubStr(z, 6)), YARefresh()), -1), 0)
    if (hwnd = RLTMenu.Hwnd || hwnd = RLTMenuPic.Hwnd) && (z := RLTZoneUnderMouse()) ~= "^db:pic:"
        return (SetTimer(() => DBPicMove(SubStr(z, 8)), -1), 0)
}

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
    PSMouse &mx, &my, &win
    if win != RLTMenu.Hwnd
        return ""
    WinGetPos &px, &py, , , RLTMenu
    for k, r in RLTDrawing ? RLTZonesSeen : RLTZones
        if mx - px >= r[1] && mx - px < r[1] + r[3] && my - py >= r[2] && my - py < r[2] + r[4]
            return k
    return ""
}

RLTDoZone(z) {
    global RLTTab, RLTSearch
    if z = "un:go"
        return UNUndo()
    if RLTTab = "SETTINGS" && z ~= "^(opt|optm|hk|th|sy|rs|x|o):"
        UNClicked()
    if z = "close"
        return RLTToggleMenu()
    if z = "search"
        return MNSearchOpen()
    if z = "abar"
        return RLTBarSlide()
    if z = "asearchx" {
        MNSearchShut(), RLTSearch := ""
        return RLTRenderMenu()
    }
    if z = "asearchall" {
        global RLTSearchAll := !RLTSearchAll
        RLTScroll["SEARCH"] := RLTScrollGoal["SEARCH"] := 0
        return RLTSearch = "" ? MNSearchOpen() : RLTRenderMenu()
    }
    if SubStr(z, 1, 4) = "sec:"
        return RLTGoSection(SubStr(z, 5))
    if SubStr(z, 1, 3) = "go:" {
        go := StrSplit(z, ":"), MNSearchShut(), RLTSearch := "", RLTTab := go[2]
        IniWrite RLTTab, RLTINI, "RLTools", "Tab"
        RLTRenderMenu()
        return go[3] = "" ? 0 : RLTGoSection(go[3])
    }
    if SubStr(z, 1, 4) = "tab:" {
        RLTTab := SubStr(z, 5), RLTSearch := "", MNSearchShut()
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
        if key != -1 && (why := KMWhy(key, "rlt:" name)) != ""
            ToolTip(why), SetTimer(() => ToolTip(), -4000)
        else if key != -1 {
            IniWrite key, RLTINI, "Hotkeys", name
            RLTBindHotkey(name, RLTHotkeyFns[name].fn, RLTHotkeyFns[name].def)
        }
    } else if SubStr(z, 1, 5) = "more:" && RLTMoreOf.Has(z) {
        names := [], at := Map()
        for e in RLTMoreOf[z]
            names.Push(n := (e.HasProp("on") && e.on ? "✓ " : "") e.label), at[n] := e.zone
        WinGetPos &wx, &wy, , , RLTMenu
        r := RLTZones.Has(z) ? RLTZones[z] : [0, 0, 0, 0]
        return RLTDropdown(names, wx + r[1] + r[3] - 190, wy + r[2] + r[4], 190, (t) => at.Has(t) ? RLTDoZone(at[t]) : 0, "")
    } else if SubStr(z, 1, 5) = "optm:" {
        o := RLTOptions[SubStr(z, 6)]
        o.mode.set.Call(o.mode.get.Call() + 1)
    } else if SubStr(z, 1, 4) = "opt:" {
        o := RLTOptions[SubStr(z, 5)]
        o.set.Call(!o.get.Call())
        RLTSound(o.get.Call() ? "on" : "off")
    } else if SubStr(z, 1, 2) = "x:" {
        parts := StrSplit(z, ":")
        for f in RLTAllRows()
            if f.key = parts[2] && f.HasProp("extra")
                f.extra.Call(parts[3])
    } else if SubStr(z, 1, 3) = "hd:" {
        return RLTDoZone(SubStr(z, 4))
    } else if z = "changes" {
        HPOpen("CHANGES")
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
    } else if SubStr(z, 1, 4) = "stp:" {
        return SUZone(SubStr(z, 5))
    } else if SubStr(z, 1, 3) = "ya:" {
        return YAZone(SubStr(z, 4))
    } else if SubStr(z, 1, 3) = "ab:" {
        return ABZone(SubStr(z, 4))
    } else if SubStr(z, 1, 3) = "li:" {
        return LPZone(SubStr(z, 4))
    } else if SubStr(z, 1, 3) = "bm:" {
        return BMZone(SubStr(z, 4))
    } else if SubStr(z, 1, 3) = "dl:" {
        return DLZone(SubStr(z, 4))
    } else if SubStr(z, 1, 3) = "th:" {
        return (THZone(SubStr(z, 4)), RLTRenderMenu())
    } else if SubStr(z, 1, 3) = "vc:" {
        return VCZone(SubStr(z, 4))
    } else if SubStr(z, 1, 3) = "db:" {
        return DBZone(SubStr(z, 4))
    } else if SubStr(z, 1, 3) = "km:" {
        return KMZone(SubStr(z, 4))
    } else if SubStr(z, 1, 3) = "sy:" {
        SYZone(SubStr(z, 4))
    } else if SubStr(z, 1, 3) = "rs:" {
        return RSZone(SubStr(z, 4))
    } else if SubStr(z, 1, 3) = "ex:" {
        EXZone(SubStr(z, 4))
    } else if SubStr(z, 1, 3) = "sw:" {
        for f in RLTAllRows()
            if f.key = SubStr(z, 4) && f.on != "" {
                on := !f.isOn.Call()
                on ? f.on.Call() : f.off.Call()
                IniWrite on ? 1 : 0, RLTINI, "Features", f.key
                RLTSound(on ? "on" : "off")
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
    EDHover()
    if !RLTDrawing && RLTMenuOpen() && (z := RLTZoneUnderMouse()) != RLTHz
        RLTHz := z, RLTRenderMenu()
}

RLTCanvas(w, h, &g, clear := "", pic := "") {
    bmp := 0, g := 0, big := pic != "" && (pic = 2 || ANBig(pic) || PSPic(pic) != 1 || IsSet(EDPic) && pic = EDPic && EDK > 1), n := big ? 2 : 1
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w * n, "int", h * n, "int", 0, "int", big ? 0xE200B : 0x26200A, "ptr", 0, "ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g)
    RL.cv[g] := bmp
    RL.big.Has(g) && RL.big.Delete(g)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 3)
    DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", g, "int", big ? 3 : 5)
    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", RLCol(clear = "" ? RL.panel : clear))
    if clear = 0 && clear != "" && pic = ""
        RL.plain[g] := 1
    else if RL.plain.Has(g)
        RL.plain.Delete(g)
    if big
        RL.big[g] := 1, DllCall("gdiplus\GdipScaleWorldTransform", "ptr", g, "float", 2, "float", 2, "int", 0), DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5)
            , DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    return bmp
}

RLTShow(bmp, g, pic) {
    RL.cv.Has(g) && RL.cv.Delete(g)
    RL.big.Has(g) && RL.big.Delete(g)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    if RLTPreviewFile != "" {
        clsid := Buffer(16)
        DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
        DllCall("gdiplus\GdipSaveImageToFile", "ptr", bmp, "wstr", RLTPreviewFile, "ptr", clsid, "ptr", 0)
    } else {
        f := 0, DllCall("gdiplus\GdipGetImagePixelFormat", "ptr", bmp, "int*", &f)
        if f = 0xE200B && !ANBig(pic)
            ANSmall(bmp, pic)
        else if f = 0xE200B
            ANPut(bmp, pic)
        else
            RLPicSet(pic, bmp, RL.panel)
    }
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}

RLTRenderBtn() {
    bmp := RLTCanvas(48, 48, &g, , RLTBtnPic)
    RLTDrawButton(g, RLTMenuOpen() ? "selected" : RLTBtnHover ? "hover" : "normal")
    RLTShow(bmp, g, RLTBtnPic)
}

RLTDrawButton(g, kind, x := 0, y := 0) {
    static gear := RLTGearRows(36)
    static R := ["XXX.", "X..X", "X..X", "XXX.", "X.X.", "X..X", "X..X"], L := ["X...", "X...", "X...", "X...", "X...", "X...", "XXXX"]
    RLBox(g, x, y, 48, 48, kind)
    RLPixelArt(g, gear, x + 6, y + 6, 1, Map("G", 0xFF8D7A63, "S", 0xFF6B5A47, "D", 0xFF4F4234))
    bgc := RLLook(kind).fill, cells := []
    for rows in [[R, 0], [L, 5]]
        for ry, row in rows[1]
            loop parse row
                if A_LoopField = "X"
                    cells.Push([rows[2] + A_Index - 1, ry - 1])
    for c in cells
        RLChamfer(g, x + 14 + c[1] * 2, y + 16 + c[2] * 2, 4, 4, 0, bgc)
    for c in cells
        RLChamfer(g, x + 15 + c[1] * 2, y + 17 + c[2] * 2, 2, 2, 0, RL.ink)
}

RLTGearRows(n) {
    rows := []
    loop n {
        y := A_Index - 1, s := ""
        loop n {
            x := A_Index - 1, dx := x + 0.5 - n / 2, dy := y + 0.5 - n / 2
            r := Sqrt(dx * dx + dy * dy)
            a := (dx = 0 ? (dy > 0 ? 90 : -90) : ATan(dy / dx) * 57.29578 + (dx < 0 ? 180 : 0))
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
