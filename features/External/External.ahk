; ============================================================================
;  External macros  -  the EXTERNAL tab (RLTools.ahk includes this file).
;  Your own AutoHotkey macros (Shinobi, Faceless, ...) as switches. ADD MACRO picks an .ahk file; RLTools keeps
;  its path (the file stays where it is, so your edits count). ON starts it as its own program (Windows picks the
;  AutoHotkey version, so v1 scripts work too); OFF asks it to exit, like its tray icon's Exit. The switch shows
;  whether it's really running (checked every 2 s while the tab is open). REMOVE takes it off the list only.
;  Recorded macros, hotkeys per macro and the small macro panel: features\CreateMacro (2026-12-15).
;  MORE ▾ (2026-12-04): EDIT opens the script in your editor, RENAME, MOVE INTO RLTOOLS, GROUP. ▲▼ or dragging a
;  name reorders the list (user, 2026-11-30).
;  ADD MACRO takes several files at once (Ctrl / Shift in the file box). No limit; the mouse wheel scrolls the
;  list. Saved in settings.ini [External] Macro1=... Logic: ExternalLogic.ahk.
; ============================================================================
#Include %A_LineFile%\..\ExternalLogic.ahk

global EXSeen := ""                                  ; running state last drawn (to redraw only on a change)
global EXDemo := ""                                  ; --preview only: a made-up list instead of settings.ini
global EXScroll := 0                                 ; rows scrolled off the top
OnMessage(0x20A, RLTP(EXWheel))
SetTimer RLTP(EXWatch), 2000
; only while Roblox is the active window (user, 2026-11-30): out of Roblox, running macros get their hotkeys
; suspended (like their tray's "Suspend Hotkeys"), and un-suspended when you're back. Only the ones RLTools
; suspended are un-suspended, so a macro you suspended yourself stays that way. Timers inside a macro keep
; running (only hotkeys / hotstrings stop). Settings > Options can switch this off.
global EXOnlyRoblox := IniRead(RLTINI, "RLTools", "ExternalOnlyRoblox", 1) = 1
global EXHeld := Map()                               ; hwnd -> when: macros RLTools suspended
global EXHoldWant := false, EXHoldNext := 0
if !(A_Args.Length && A_Args[1] = "--preview")       ; --preview never touches your macros
    SetTimer RLTP(EXFocusWatch), 200
; ... and not while you type in chat or the Gate box (user, 2026-12-08), whatever that option says
if !(A_Args.Length && A_Args[1] = "--preview")
    RLTTypingFns.Push((on) => SetTimer(RLTP(EXFocusWatch), -1))
OnExit((*) => EXRelease())                           ; never leave a macro suspended behind us

EXList() {
    if IsObject(EXDemo)
        return EXDemo
    try return EXParse(IniRead(RLTINI, "External"))
    return []
}

EXSave(list) {
    try IniDelete RLTINI, "External"
    if list.Length
        IniWrite EXIniText(list), RLTINI, "External"
}

; titles of every AutoHotkey script's hidden main window
EXTitles() {
    old := A_DetectHiddenWindows
    DetectHiddenWindows true
    titles := []
    for hwnd in WinGetList("ahk_class AutoHotkey")
        try titles.Push(WinGetTitle(hwnd))
    DetectHiddenWindows old
    return titles
}

EXRunning(path, titles) {
    for t in titles
        if EXTitleIs(t, path)
            return true
    return false
}

EXStart(path) {
    try Run '"' path '"', EXFolder(path)            ; the .ahk file association (the v2 launcher picks v1 / v2)
    catch
        try Run '"' A_AhkPath '" "' path '"', EXFolder(path)
}

EXStop(path) {
    old := A_DetectHiddenWindows
    DetectHiddenWindows true
    for hwnd in WinGetList("ahk_class AutoHotkey")
        try if EXTitleIs(WinGetTitle(hwnd), path)
            PostMessage 0x111, 65307, , , hwnd       ; the tray menu's Exit
    DetectHiddenWindows old
}

EXGetOnlyRoblox() => EXOnlyRoblox
EXSetOnlyRoblox(on) {
    global EXOnlyRoblox := on
    IniWrite on ? 1 : 0, RLTINI, "RLTools", "ExternalOnlyRoblox"
}

; the hidden main windows of the listed macros that are running
EXMacroWindows() {
    list := EXList(), out := []
    old := A_DetectHiddenWindows
    DetectHiddenWindows true
    for hwnd in WinGetList("ahk_class AutoHotkey")
        try {
            t := WinGetTitle(hwnd)
            for e in list
                if EXTitleIs(t, EXPathOf(e)) {
                    out.Push(hwnd)
                    break
                }
        }
    DetectHiddenWindows old
    return out
}

; is that script's hotkeys suspended? (its File menu's "Suspend Hotkeys" item, id 65404, is checked; checked
; 2026-11-30 against a v2 script; 65305 = the tray's Suspend toggle)
EXSuspended(hwnd) {
    m := DllCall("GetMenu", "ptr", hwnd, "ptr")
    return m && (DllCall("GetMenuState", "ptr", m, "uint", 65404, "uint", 0, "uint") & 8) != 0
}

EXToggleSuspend(hwnd) {
    old := A_DetectHiddenWindows
    DetectHiddenWindows true
    try SendMessage 0x111, 65305, , , hwnd, , , , 200            ; waits for it (typing can start and end quickly)
    DetectHiddenWindows old
}

EXFocusWatch() {
    global EXHoldWant, EXHoldNext
    SetTimer RLTP(EXFocusWatch), 200                       ; (also called at once when typing starts / ends)
    want := RLTTyping || EXOnlyRoblox && !RLTRobloxActive()       ; true = macros should be held (suspended)
    if want = EXHoldWant && (want ? A_TickCount < EXHoldNext : !EXHeld.Count)
        return
    EXHoldWant := want, EXHoldNext := A_TickCount + 1000      ; while held, catch macros started meanwhile
    if want {
        for hwnd in EXMacroWindows()
            if !EXHeld.Has(hwnd) && !EXSuspended(hwnd)
                EXHeld[hwnd] := A_TickCount, EXToggleSuspend(hwnd)
    } else
        EXRelease()
}

EXRelease() {
    old := A_DetectHiddenWindows
    DetectHiddenWindows true
    for hwnd in [EXHeld*] {
        if WinExist("ahk_id " hwnd) {
            if EXSuspended(hwnd)
                EXToggleSuspend(hwnd)
            else if A_TickCount - EXHeld[hwnd] < 1500   ; a busy macro may only get our suspend now: look again
                continue
            if EXSuspended(hwnd)
                continue
        }
        EXHeld.Delete(hwnd)
    }
    DetectHiddenWindows old
}

; ---- moved into RLTools (user, 2026-12-04): ADD MACRO can move the files into features\External\macros\; such a
; macro can be renamed there, and a global profile's export takes it along when it's ON. MORE ▾ on a row: EDIT,
; RENAME, MOVE INTO RLTOOLS, GROUP. Groups fold open / shut by clicking their name (closed ones: [RLTools]
; ExternalClosed=a|b).
global EXDir := RegExReplace(A_LineFile, "\\[^\\]+$"), EXMacroDir := EXDir "\macros"
global EXRowYs := []                                 ; the macro rows drawn: [top, bottom, list index] (for dragging)
EXPathOf(e) => EXResolve(EXStored(e), EXDir)
EXClosed() => StrSplit(IniRead(RLTINI, "RLTools", "ExternalClosed", ""), "|")

; the tab: an ADD MACRO row, then the rows (groups and macros: name, folder, ▲▼, MORE, REMOVE, ON/OFF)
EXRender(g, y) {
    global EXSeen, EXRowYs := []
    list := EXList(), titles := EXTitles(), seen := ""
    RLBox(g, 16, y, RLTW - 32, 56)
    RLText(g, "Your macros", 30, y + 6, 300, 24, 16, RL.ink, 0)
    RLText(g, "Add .ahk files (several at once). ON starts, OFF closes.", 30, y + 28, 330, 22, 12, RL.ink, 0)
    sx := RLTW - 32 - 84 - 40, sy := y + 14
    RLTZones["ex:add"] := [sx, sy, 112, 28]
    RLBox(g, sx, sy, 112, 28, RLTHz = "ex:add" ? "hover" : "normal")
    RLText(g, "ADD MACRO", sx, sy, 112, 28, 12, RL.ink)
    y += 64
    RLBox(g, 16, y, RLTW - 32, 56)                   ; Create Macro (user, 2026-12-15)
    RLText(g, "Create a macro", 30, y + 6, 300, 24, 16, RL.ink, 0)
    rk := RLTHotkeyName("MacroRecord")
    RLTextFit(g, CMRec.on ? "Recording. Press " (rk = "" ? "STOP" : StrUpper(rk)) " to stop." : "Records your keys and mouse" (rk = "" ? "" : " (" StrUpper(rk) ")") ", then plays them back."
        , 30, y + 28, 300, 22, 12, RL.ink, 0, 10)
    RLTZones["ex:rec"] := [sx, y + 14, 112, 28]
    RLBox(g, sx, y + 14, 112, 28, RLTHz = "ex:rec" ? "hover" : CMRec.on ? "selected" : "normal")
    RLText(g, CMRec.on ? "STOP" : "RECORD", sx, y + 14, 112, 28, 12, RL.ink)
    pon := CMPanelIsOn()
    RLTZones["ex:panel"] := [sx - 84, y + 14, 76, 28]
    RLBox(g, sx - 84, y + 14, 76, 28, RLTHz = "ex:panel" ? "hover" : pon ? "selected" : "normal")
    RLText(g, "PANEL", sx - 84, y + 14, 76, 28, 12, pon ? RL.green : RL.ink)
    y += 64
    for e in list
        seen .= FileExist(EXPathOf(e)) != "" && EXRunning(EXPathOf(e), titles)
    rows := EXRows(list, EXClosed())
    global EXScroll := Max(0, Min(EXScroll, rows.Length - 1))
    shown := 0
    for k, r in rows {
        if k <= EXScroll
            continue
        h := r.HasOwnProp("head") ? 36 : 64
        if y + h - 8 > RLTH - 24
            break
        shown := k
        if r.HasOwnProp("head") {                    ; a group: ▼ open / ▶ shut, and how many of its macros are ON
            z := "ex:grp:" r.head, closed := EXHas(EXClosed(), r.head), on := 0
            for e in list
                if EXGroupOf(e) = r.head && FileExist(EXPathOf(e)) && EXRunning(EXPathOf(e), titles)
                    on++
            RLTZones[z] := [16, y, RLTW - 32, 30]
            RLBox(g, 16, y, RLTW - 32, 30, RLTHz = z ? "hover" : "normal")
            RLPixelArt(g, closed ? ["K...", "KK..", "KKK.", "KK..", "K..."] : ["KKKKK", ".KKK.", "..K.."], 28, y + 11, 2, Map("K", RL.ink))
            RLText(g, StrUpper(r.head), 46, y, 300, 30, 13, RL.ink, 0)
            RLText(g, r.n " macro" (r.n = 1 ? "" : "s") " · " on " ON", RLTW - 232, y, 200, 30, 11, RL.disText, 2)
            y += 36
            continue
        }
        i := r.i, e := list[i], path := EXPathOf(e)
        there := FileExist(path) != "", on := there && EXRunning(path, titles)
        x0 := r.HasOwnProp("grp") ? 30 : 16          ; a group's macros sit a little in
        RLBox(g, x0, y, RLTW - 16 - x0, 56)
        EXRowYs.Push([y, y + 56, i])
        sx := RLTW - 32 - 84, sy := y + 14
        tw := sx - 84 - 72 - 30 - 24 - x0            ; the name stops before MORE, the arrows and REMOVE
        RLTZones["ex:row:" i] := [x0, y, tw + 14, 56]
        RLText(g, EXName(path), x0 + 14, y + 6, tw, 24, 16, RL.ink, 0)
        RLText(g, !there ? "File not found: " path : EXInside(EXStored(e)) ? "In RLTools (moved in)" : EXFolder(path)
            , x0 + 14, y + 28, tw, 22, 11, there ? RL.disText : 0xFFBA0000, 0)
        ax := sx - 84 - 72 - 30                       ; ▲ over ▼
        RLTZones["ex:up:" i] := [ax, sy - 2, 24, 15], RLBox(g, ax, sy - 2, 24, 15, RLTHz = "ex:up:" i ? "hover" : "normal")
        RLPixelArt(g, ["...K...", "..KKK..", ".KKKKK."], ax + 8, sy + 4, 1, Map("K", RL.ink))
        RLTZones["ex:dn:" i] := [ax, sy + 15, 24, 15], RLBox(g, ax, sy + 15, 24, 15, RLTHz = "ex:dn:" i ? "hover" : "normal")
        RLPixelArt(g, [".KKKKK.", "..KKK..", "...K..."], ax + 8, sy + 21, 1, Map("K", RL.ink))
        RLTZones["ex:more:" i] := [sx - 84 - 72, sy, 66, 28]
        RLBox(g, sx - 84 - 72, sy, 66, 28, RLTHz = "ex:more:" i ? "hover" : "normal")
        RLText(g, "MORE ▾", sx - 84 - 72, sy, 66, 28, 12, RL.ink)
        RLTZones["ex:rm:" i] := [sx - 84, sy, 76, 28]
        RLBox(g, sx - 84, sy, 76, 28, RLTHz = "ex:rm:" i ? "hover" : "normal")
        RLText(g, "REMOVE", sx - 84, sy, 76, 28, 12, RL.ink)
        if there {
            RLTZones["ex:sw:" i] := [sx, sy, 72, 28]
            RLBox(g, sx, sy, 72, 28, RLTHz = "ex:sw:" i ? "hover" : on ? "selected" : "normal")
            RLText(g, on ? "ON" : "OFF", sx, sy, 72, 28, 13, on ? RL.green : RL.ink)
        }
        y += 64
    }
    if !list.Length
        RLText(g, "No macros yet. Each runs on its own: exiting RLTools leaves them running."
            , 24, y, RLTW - 48, 40, 12, 0xFFC9B79C, 0)
    else if EXScroll > 0 || shown < rows.Length
        RLText(g, "Showing rows " EXScroll + 1 "-" shown " of " rows.Length ". The mouse wheel scrolls."
            , 24, RLTH - 24, RLTW - 48, 18, 11, 0xFFC9B79C, 0)
    if list.Length && (EXScroll > 0 || shown < rows.Length) {     ; the slim scroll bar, as on the other tabs (user, 2026-12-10)
        vis := Max(1, shown - EXScroll), most := Max(1, rows.Length - vis)
        trackH := RLTH - RLTTop - 16, barH := Max(24, trackH * vis // rows.Length)
        by := RLTTop + 4 + (trackH - barH) * Min(EXScroll, most) // most
        RLChamfer(g, RLTW - 12, RLTTop + 4, 4, trackH, 0, 0x40E6AB71)
        RLChamfer(g, RLTW - 12, by, 4, barH, 0, RL.copper)
    }
    EXSeen := seen
}

; a click in the tab (z without the "ex:" prefix)
EXZone(z) {
    list := EXList()
    if z = "rec"
        return CMRec.on ? CMRecStop(true) : CMRecord()
    if z = "panel"
        return CMPanelSwitch()
    if z = "add" {
        RLTMenu.Opt("+OwnDialogs")                   ; the file box sits above the always-on-top menu
        files := FileSelect("M1", , "Pick macros (.ahk): Ctrl or Shift for several", "AutoHotkey scripts (*.ahk)")
        if !files.Length
            return
        MouseGetPos &mx, &my
        RLTDropdown(["KEEP " (files.Length = 1 ? "IT" : "THEM") " WHERE " (files.Length = 1 ? "IT IS" : "THEY ARE")
            , "MOVE INTO RLTOOLS"], mx, my, 260, (it) => EXAddFiles(files, InStr(it, "MOVE")))
    } else if SubStr(z, 1, 4) = "grp:" {             ; fold a group open / shut
        grp := SubStr(z, 5), closed := EXClosed(), out := ""
        for c in closed
            if c != "" && c != grp
                out .= (out = "" ? "" : "|") c
        if !EXHas(closed, grp)
            out .= (out = "" ? "" : "|") grp
        IniWrite out, RLTINI, "RLTools", "ExternalClosed"
    } else if RegExMatch(z, "^(sw|rm|more|up|dn|row):(\d+)$", &m) && m[2] <= list.Length {
        i := Integer(m[2]), e := list[i], path := EXPathOf(e)
        if m[1] = "more" {
            items := CMMenu(EXStored(e))             ; (SETTINGS, EDIT, HOTKEY, RENAME, DELETE ...)
            if !EXInside(EXStored(e))
                items[items.Length] := "MOVE INTO RLTOOLS"       ; (REMOVE is its own button here)
            items.Push("GROUP…")
            if EXGroupOf(e) != ""
                items.Push("TAKE OUT OF " StrUpper(EXGroupOf(e)))
            MouseGetPos &mx, &my
            return RLTDropdown(items, mx, my, 240, EXMore.Bind(i))
        } else if m[1] = "up" || m[1] = "dn" {
            EXMove(list, i, m[1] = "up" ? i - 1 : i + 1)
            EXSave(list)
        } else if m[1] = "row" {
            EXRowDrag(list, i)
        } else if m[1] = "rm" {
            list.RemoveAt(i)
            EXSave(list), CMKeyMoved(EXStored(e), "")
        } else {
            CMPlay(EXStored(e))                      ; start or stop it (a recorded one lines up first)
            SetTimer () => RLTRenderMenu(), -800        ; show the new state once it has started / exited
            SetTimer () => RLTRenderMenu(), -2500
        }
    }
}

; ADD MACRO's files: added where they are, or moved into RLTools first
EXAddFiles(files, move) {
    list := EXList(), skipped := 0, moved := 0
    for f in files {
        if f = A_ScriptFullPath || !(f ~= "i)\.ahk$") {
            skipped++
            continue
        }
        if move && EXInList(list, f) {               ; already listed from where it is: move that one in instead
            for i, e in list
                if EXStored(e) = f
                    moved += EXMoveIn(list, i) != ""
            continue
        }
        if move {
            if (st := EXMoveFileIn(f)) = ""
                skipped++
            else if !EXAdd(list, st)
                skipped++
            else
                moved++
        } else
            skipped += !EXAdd(list, f)
    }
    EXSave(list)
    RLTRenderMenu(), CMPRender()
    if skipped
        EXTip(skipped " skipped (already in the list, RLTools itself, running, or not an .ahk file).")
    else if moved
        EXTip("Moved into RLTools. If a macro #Includes other files from its old folder, move those too.")
}

EXInList(list, path) {
    for e in list
        if EXStored(e) = path
            return true
    return false
}

; moves a file into the macros folder (a free name); "" if it couldn't (running, or the move failed)
EXMoveFileIn(path) {
    if EXRunning(path, EXTitles())
        return ""
    DirCreate EXMacroDir
    nm := EXFreeName(EXName(path))
    try FileMove path, EXMacroDir "\" nm ".ahk"
    catch
        return ""
    return "macros\" nm ".ahk"
}

EXFreeName(nm) {
    out := nm, k := 2
    while FileExist(EXMacroDir "\" out ".ahk")
        out := nm " (" k++ ")"
    return out
}

; list[i] moved into RLTools: returns its new stored path ("" if it couldn't); ON lists follow it
EXMoveIn(list, i) {
    e := list[i], old := EXStored(e)
    if EXInside(old)
        return ""
    if (st := EXMoveFileIn(old)) = "" {
        EXTip("Turn it OFF first (a running macro can't be moved).")
        return ""
    }
    list[i] := EXWithGroup(st, EXGroupOf(e))
    PRRenameMacro(old, st), CMKeyMoved(old, st)
    return st
}

EXMore(i, item) {
    list := EXList()
    if i > list.Length
        return
    e := list[i], path := EXPathOf(e)
    if item = "SETTINGS" || item = "EDIT THE STEPS" || item = "DELETE" || item = "COPY THE RLTOOLS KEY LINE" || SubStr(item, 1, 7) = "HOTKEY:"
        return CMPick(EXStored(e), item)
    switch {
        case item = "EDIT":                          ; open it in your editor (the .ahk "Edit" action)
            try Run '*edit "' path '"'
            catch
                try Run 'notepad.exe "' path '"'
            return
        case item = "RENAME":
            return RLTAsk("Rename " EXName(path), EXName(path), EXRenamed.Bind(i))
        case item = "MOVE INTO RLTOOLS":
            if EXMoveIn(list, i) != ""
                EXTip("Moved into RLTools. If it #Includes other files from its old folder, move those too.")
        case item = "GROUP…":
            names := EXGroups(list)
            names.Push("NEW GROUP…")
            MouseGetPos &mx, &my
            return RLTDropdown(names, mx, my, 220, EXGroupPicked.Bind(i), EXGroupOf(e))
        case SubStr(item, 1, 12) = "TAKE OUT OF ":
            list[i] := EXWithGroup(e, "")
    }
    EXSave(list)
    RLTRenderMenu(), CMPRender()
}

EXGroupPicked(i, item) {
    if item = "NEW GROUP…"
        return RLTAsk("Name the new group", "", EXGroupNamed.Bind(i))
    EXGroupNamed(i, item)
}
EXGroupNamed(i, text) {
    list := EXList()
    if i > list.Length || (text := Trim(StrReplace(text, "|"))) = ""
        return
    list[i] := EXWithGroup(list[i], text)
    EXSave(list)
    RLTRenderMenu(), CMPRender()
}

; a moved-in macro gets a new file name (only those: a file elsewhere is yours to rename)
EXRenamed(i, text) {
    list := EXList()
    if i > list.Length
        return
    e := list[i], old := EXStored(e), path := EXPathOf(e)
    nm := PRSafeName(RegExReplace(text, "i)\.ahk$"))
    if nm = "" || nm = EXName(path) || !EXInside(old)
        return
    if EXRunning(path, EXTitles())
        return EXTip("Turn it OFF first (a running macro can't be renamed).")
    nm := EXFreeName(nm)
    try FileMove path, EXMacroDir "\" nm ".ahk"
    catch
        return EXTip("Couldn't rename it.")
    list[i] := EXWithGroup("macros\" nm ".ahk", EXGroupOf(e))
    PRRenameMacro(old, "macros\" nm ".ahk"), CMKeyMoved(old, "macros\" nm ".ahk")
    EXSave(list)
    RLTRenderMenu()
    if CMEdit.stored = old                           ; its settings window stays open on the new name
        CMEditLoad("macros\" nm ".ahk")
    CMRefresh()
}

EXTip(msg) {
    ToolTip msg
    SetTimer () => ToolTip(), -2500
}

; while the EXTERNAL tab is open, redraw when a macro starts or exits on its own (e.g. its tray Exit)
EXWatch() {
    if !RLTMenuOpen() || RLTTab != "EXTERNAL"
        return
    titles := EXTitles(), seen := ""
    for e in EXList()
        seen .= FileExist(EXPathOf(e)) != "" && EXRunning(EXPathOf(e), titles)
    if seen != EXSeen
        RLTRenderMenu()
}

; the mouse wheel over the menu's EXTERNAL tab scrolls the list
EXWheel(wParam, lParam, msg, hwnd) {
    global EXScroll
    if hwnd != RLTMenu.Hwnd && hwnd != RLTMenuPic.Hwnd || RLTTab != "EXTERNAL"
        return
    EXScroll += (wParam << 32 >> 48) > 0 ? -1 : 1
    SetTimer RLTP(RLTRenderMenu), -1                 ; a fast wheel: one redraw for several steps
    return 0
}

; hold the mouse on a macro's name and drag: it moves to where you let go (onto a grouped macro: it joins that
; group; onto an ungrouped one: it leaves its group)
EXRowDrag(list, i) {
    WinGetPos , &py, , , RLTMenu
    while GetKeyState("LButton", "P") {
        Sleep 20
        MouseGetPos , &my
        for r in EXRowYs
            if my - py >= r[1] && my - py < r[2] && r[3] != i {
                grp := EXGroupOf(list[r[3]])
                list[i] := EXWithGroup(list[i], grp)
                EXMove(list, i, r[3]), i := r[3]
                EXSave(list)
                RLTRenderMenu()
                break
            }
    }
}
