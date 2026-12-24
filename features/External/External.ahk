#Include %A_LineFile%\..\ExternalLogic.ahk

global EXSeen := ""
global EXDemo := ""
global EXScroll := 0, EXBar := ""
OnMessage(0x20A, RLTP(PSMsg(EXWheel)))
RLTRun("Macros page", EXWatch, 2000, () => RLTMenuOpen() && RLTView() = "EXTERNAL")
global EXOnlyRoblox := IniRead(RLTINI, "RLTools", "ExternalOnlyRoblox", 1) = 1
global EXHeld := Map()
global EXHoldWant := false, EXHoldNext := 0
if !(A_Args.Length && A_Args[1] = "--preview")
    RLTRun("Macros held", EXFocusWatch, 200, EXNeed)
EXNeed() {
    static has := false, at := 0
    if !at || A_TickCount - at > 2000
        has := EXList().Length > 0, at := A_TickCount
    return has || EXHeld.Count > 0
}
if !(A_Args.Length && A_Args[1] = "--preview")
    RLTTypingFns.Push((on) => EXNeed() ? SetTimer(RLTP(EXFocusWatch), -1) : 0)
OnExit((*) => EXRelease())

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
    static at := Map()
    if A_TickCount - at.Get(path, -99999) < 5000
        return
    if EXRunning(path, EXTitles())
        return
    if (exe := EXExe(path)) = ""
        return PRTip(RegExReplace(path, "^.*\\") " is written for AutoHotkey v1, and that isn't installed here.")
    at[path] := A_TickCount, pid := 0
    try Run('"' exe '" "' path '"', EXFolder(path), , &pid), SetTimer(() => EXNoSecond(pid), -1500), SetTimer(() => EXNoSecond(pid), -5000)
    catch
        PRTip RegExReplace(path, "^.*\\") " couldn't be started."
}
EXNoSecond(pid) {
    if !pid
        return
    for h in WinGetList("ahk_class #32770 ahk_pid " pid)
        try if InStr(WinGetText("ahk_id " h), "older instance")
            ControlClick "Button2", "ahk_id " h
}
EXExe(path) {
    static one := -1
    try text := FileRead(path)
    catch
        return A_AhkPath
    v := EXVersion(text)
    if !v
        try v := RunWait('"' A_AhkPath '" /ErrorStdOut /validate "' path '"', EXFolder(path), "Hide") ? 1 : 2
        catch
            v := 2
    if v = 2
        return A_AhkPath
    if one == -1 {
        one := "", dirs := [RegExReplace(A_AhkPath, "\\[^\\]+$"), RegExReplace(A_AhkPath, "(\\[^\\]+){2}$")]
        for root in ["HKLM", "HKCU"]
            try dirs.Push(RegRead(root "\SOFTWARE\AutoHotkey", "InstallDir"))
        dirs.Push(A_ProgramFiles "\AutoHotkey", EnvGet("LOCALAPPDATA") "\Programs\AutoHotkey")
        for d in dirs {
            subs := [d]
            loop files d "\v1*", "D"
                subs.Push(A_LoopFileFullPath)
            for s in subs
                for f in ["AutoHotkeyU64.exe", "AutoHotkey.exe", "AutoHotkeyU32.exe"]
                    try if SubStr(FileGetVersion(s "\" f), 1, 2) = "1." {
                        one := s "\" f
                        break 3
                    }
        }
    }
    return one
}

EXStop(path) {
    old := A_DetectHiddenWindows
    DetectHiddenWindows true
    for hwnd in WinGetList("ahk_class AutoHotkey")
        try if EXTitleIs(WinGetTitle(hwnd), path)
            PostMessage 0x111, 65307, , , hwnd
    DetectHiddenWindows old
}

EXGetOnlyRoblox() => EXOnlyRoblox
EXSetOnlyRoblox(on) {
    global EXOnlyRoblox := on
    IniWrite on ? 1 : 0, RLTINI, "RLTools", "ExternalOnlyRoblox"
}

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

EXSuspended(hwnd) {
    m := DllCall("GetMenu", "ptr", hwnd, "ptr")
    return m && (DllCall("GetMenuState", "ptr", m, "uint", 65404, "uint", 0, "uint") & 8) != 0
}

EXToggleSuspend(hwnd) {
    old := A_DetectHiddenWindows
    DetectHiddenWindows true
    try SendMessage 0x111, 65305, , , hwnd, , , , 200
    DetectHiddenWindows old
}

EXFocusWatch() {
    global EXHoldWant, EXHoldNext
    want := RLTTyping || EXOnlyRoblox && !RLTRobloxActive()
    if want = EXHoldWant && (want ? A_TickCount < EXHoldNext : !EXHeld.Count)
        return
    EXHoldWant := want, EXHoldNext := A_TickCount + 1000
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
            else if A_TickCount - EXHeld.Get(hwnd, 0) < 1500
                continue
            if EXSuspended(hwnd)
                continue
        }
        if EXHeld.Has(hwnd)
            EXHeld.Delete(hwnd)
    }
    DetectHiddenWindows old
}

global EXDir := RegExReplace(A_LineFile, "\\[^\\]+$"), EXMacroDir := EXDir "\macros"
global EXRowYs := []
EXPathOf(e) => EXResolve(EXStored(e), EXDir)
EXColKey(st) => RegExReplace(st, "[=\[\]]", "_")
EXColor(st) => (c := IniRead(RLTINI, "ExternalColors", EXColKey(st), "")) ~= "i)^[0-9a-f]{6}$" ? 0xFF000000 | Integer("0x" c) : 0
EXColorAsk(st) {
    items := ["NONE"]
    for c in YATagInks
        items.Push(c[1])
    items.Push("CUSTOM…")
    Pick(t) {
        c := 0
        for k in YATagInks
            if k[1] = t
                c := k[2]
        if t = "CUSTOM…" && !(c := OBAskColor(EXColor(st) || YATagInks[1][2], RLTMenu.Hwnd))
            return
        if c
            IniWrite Format("{:06X}", c & 0xFFFFFF), RLTINI, "ExternalColors", EXColKey(st)
        else
            try IniDelete RLTINI, "ExternalColors", EXColKey(st)
        RLTRenderMenu(), CMPRender()
    }
    PSMouse &mx, &my
    RLTDropdown(items, mx, my, 160, Pick, "")
}
EXClosed() => StrSplit(IniRead(RLTINI, "RLTools", "ExternalClosed", ""), "|")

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
    RLTZones["ex:help"] := [sx - 40, sy, 32, 28]
    RLBox(g, sx - 40, sy, 32, 28, RLTHz = "ex:help" ? "hover" : "normal")
    RLText(g, "?", sx - 40, sy, 32, 28, 14, RL.ink)
    y += 64
    RLBox(g, 16, y, RLTW - 32, 56)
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
    room := RLTH - 16 - y, most := rows.Length
    while most && (room -= rows[most].HasOwnProp("head") ? 36 : 64) >= 0
        most--
    global EXScroll := Max(0, Min(EXScroll, most))
    shown := 0
    for k, r in rows {
        if k <= EXScroll
            continue
        h := r.HasOwnProp("head") ? 36 : 64
        if y + h - 8 > RLTH - 24
            break
        shown := k
        if r.HasOwnProp("head") {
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
        x0 := r.HasOwnProp("grp") ? 30 : 16
        RLBox(g, x0, y, RLTW - 16 - x0, 56)
        if col := EXColor(EXStored(e))
            RLChamfer(g, x0 + 4, y + 4, RLTW - 24 - x0, 48, 0, 0x26000000 | col & 0xFFFFFF), RLChamfer(g, x0 + 4, y + 6, 4, 44, 0, col)
        EXRowYs.Push([y, y + 56, i])
        sx := RLTW - 32 - 84, sy := y + 14
        tw := sx - 84 - 72 - 30 - 24 - x0
        RLTZones["ex:row:" i] := [x0, y, tw + 14, 56]
        RLText(g, EXName(path), x0 + 14, y + 6, tw, 24, 16, RL.ink, 0)
        RLText(g, !there ? "File not found: " path : EXInside(EXStored(e)) ? "In RLTools (moved in)" : EXFolder(path)
            , x0 + 14, y + 28, tw, 22, 11, there ? RL.disText : 0xFFBA0000, 0)
        ax := sx - 84 - 72 - 30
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
    if list.Length && (EXScroll > 0 || shown < rows.Length) {
        trackH := RLTH - RLTTop - 16, barH := Max(24, trackH * (rows.Length - most) // rows.Length)
        by := RLTTop + 4 + (trackH - barH) * EXScroll // Max(1, most)
        global EXBar := {y: RLTTop + 4, h: trackH, ty: by, th: barH, most: most}
        RLTZones["ex:abar"] := [RLTW - 16, RLTTop + 4, 12, trackH]
        RLChamfer(g, RLTW - 12, RLTTop + 4, 4, trackH, 0, 0x40E6AB71)
        RLChamfer(g, RLTW - 12, by, 4, barH, 0, RLTHz = "ex:abar" ? RL.gold : RL.copper)
    }
    EXSeen := seen
}

EXZone(z) {
    if z = "abar"
        return RLTBarDrag(RLTMenu, EXBar, EXSlideTo)
    list := EXList()
    if z = "rec"
        return CMRec.on ? CMRecStop(true) : CMRecord()
    if z = "panel"
        return CMPanelSwitch()
    if z = "help" {
        HPOpen()
        for i, t in HPTopics
            if t.title = "YOUR OWN MACROS WITH RLTOOLS"
                return HPGo(i)
        return
    }
    if z = "add" {
        RLTMenu.Opt("+OwnDialogs")
        files := FileSelect("M1", , "Pick macros (.ahk): Ctrl or Shift for several", "AutoHotkey scripts (*.ahk)")
        if !files.Length
            return
        PSMouse &mx, &my
        RLTDropdown(["KEEP " (files.Length = 1 ? "IT" : "THEM") " WHERE " (files.Length = 1 ? "IT IS" : "THEY ARE")
            , "MOVE INTO RLTOOLS"], mx, my, 260, (it) => EXAddFiles(files, InStr(it, "MOVE")))
    } else if SubStr(z, 1, 4) = "grp:" {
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
            items := CMMenu(EXStored(e))
            if !EXInside(EXStored(e))
                items[items.Length] := "MOVE INTO RLTOOLS"
            items.Push("GROUP…", "COLOUR…")
            if EXGroupOf(e) != ""
                items.Push("TAKE OUT OF " StrUpper(EXGroupOf(e)))
            PSMouse &mx, &my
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
            CMPlay(EXStored(e))
            SetTimer () => RLTRenderMenu(), -800
            SetTimer () => RLTRenderMenu(), -2500
        }
    }
}

EXAddFiles(files, move) {
    list := EXList(), skipped := 0, moved := 0
    for f in files {
        if f = A_ScriptFullPath || !(f ~= "i)\.ahk$") {
            skipped++
            continue
        }
        if move && EXInList(list, f) {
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
    if item = "SETTINGS" || item = "EDIT THE STEPS" || item = "DELETE" || item = "COPY THE RLTOOLS KEY LINE" || SubStr(item, 1, 7) = "HOTKEY:" || SubStr(item, 1, 6) = "MODE: "
        return CMPick(EXStored(e), item)
    switch {
        case item = "EDIT":
            try Run '*edit "' path '"'
            catch
                try Run 'notepad.exe "' path '"'
            return
        case item = "RENAME":
            return RLTAsk("Rename " EXName(path), EXName(path), EXRenamed.Bind(i))
        case item = "MOVE INTO RLTOOLS":
            if EXMoveIn(list, i) != ""
                EXTip("Moved into RLTools. If it #Includes other files from its old folder, move those too.")
        case item = "COLOUR…":
            return EXColorAsk(EXStored(e))
        case item = "GROUP…":
            names := EXGroups(list)
            names.Push("NEW GROUP…")
            PSMouse &mx, &my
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
    if CMEdit.stored = old
        CMEditLoad("macros\" nm ".ahk")
    CMRefresh()
}

EXTip(msg) {
    ToolTip msg
    SetTimer () => ToolTip(), -2500
}

EXWatch() {
    if !RLTMenuOpen() || RLTView() != "EXTERNAL"
        return
    titles := EXTitles(), seen := ""
    for e in EXList()
        seen .= FileExist(EXPathOf(e)) != "" && EXRunning(EXPathOf(e), titles)
    if seen != EXSeen
        RLTRenderMenu()
}

EXSlideTo(to) {
    global EXScroll := to
    RLTRenderMenu()
}
EXWheel(wParam, lParam, msg, hwnd) {
    global EXScroll
    if hwnd != RLTMenu.Hwnd && hwnd != RLTMenuPic.Hwnd || RLTView() != "EXTERNAL"
        return
    EXScroll += (wParam << 32 >> 48) > 0 ? -1 : 1
    SetTimer RLTP(RLTRenderMenu), -1
    return 0
}

EXRowDrag(list, i) {
    WinGetPos , &py, , , RLTMenu
    while GetKeyState("LButton", "P") {
        Sleep 20
        PSMouse , &my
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
