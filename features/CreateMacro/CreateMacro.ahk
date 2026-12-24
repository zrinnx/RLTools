#Include %A_LineFile%\..\MacroLogic.ahk
#Include %A_LineFile%\..\PanelLogic.ahk

global CMDir := RegExReplace(A_LineFile, "\\[^\\]+$")
global CMRec := {on: false, pid: 0, hwnd: 0, at: 0, shot: "", size: "", redo: "", marks: 0, saving: false, zoom: 0, file: A_Temp "\rlt-macro-recording.txt"}
global CMPid := 0
global CMAl := {on: false, path: "", note: "", size: "", bmp: 0, view: "GHOST", armed: false, mana: "", now: "", at: 0}
global CMKeysOn := []
global CMIsCache := Map()
global CMKeyLine := "OnMessage(0x8090, (*) => SetTimer(YourFunction, -1))   `; RLTools' hotkey for this macro runs YourFunction()`r`n"
#Include %A_LineFile%\..\MacroPanel.ahk
OnMessage(0x8081, CMRecReady), OnMessage(0x8082, CMRecMarked), OnMessage(0x8083, CMRecSaved)

CMInit() {
    if A_Args.Length && A_Args[1] = "--preview"
        return
    RLTRun("Macros", CMWatch, 100, () => CMPid || CMRec.on || CMAl.on || DllCall("IsWindowVisible", "ptr", CMPanel.Hwnd) || DllCall("IsWindowVisible", "ptr", CMEWin.Hwnd))
    CMBindKeys()
    OnExit((*) => (CMRecStop(false), 0))
    CMPanelBack()
}
CMPanelBack() {
    if !CMPanelIsOn()
        return
    if !RLTShownNow
        return SetTimer(CMPanelBack, -500)
    CMPanelShow()
}

CMBusy() => CMRec.on || CMPid != 0

CMIs(path) {
    try key := path "|" FileGetTime(path)
    catch
        return false
    if !CMIsCache.Has(key) {
        try CMIsCache[key] := MLIs(FileOpen(path, "r", "UTF-8").Read(200))
        catch
            return false
    }
    return CMIsCache[key]
}
CMStoredPath(stored) => EXResolve(stored, EXDir)
CMHasKeyLine(path) {
    try return InStr(FileRead(path), "0x8090") > 0
    return false
}
CMWrite(path, text) {
    f := FileOpen(path ".new", "w", "UTF-8")
    f.Write(text), f.Close()
    FileMove path ".new", path, 1
}
CMSet(stored, key, val) {
    path := CMStoredPath(stored)
    try CMWrite(path, MLSetText(FileRead(path, "UTF-8"), key, val))
    catch
        EXTip("Couldn't change the macro's file.")
    CMEditLoad(stored)
}

CMKeys() {
    if IsObject(CMDemo)
        return CMDemo["keys"]
    m := Map(), m.CaseSense := false, body := ""
    try body := IniRead(RLTINI, "MacroKeys")
    loop parse body, "`n", "`r"
        if RegExMatch(A_LoopField, "^K\d+=([^|]+|\|)\|(.+)$", &r)
            m[r[2]] := r[1]
    return m
}
CMKeyOf(stored) => (m := CMKeys()).Has(stored) ? m[stored] : ""
CMSaveKeys(m) {
    try IniDelete RLTINI, "MacroKeys"
    i := 0
    for st, key in m
        if key != ""
            i++, IniWrite(key "|" st, RLTINI, "MacroKeys", "K" i)
    CMBindKeys()
}
CMKeyMoved(old, new) {
    CMPinsFollow(old, new)
    m := CMKeys()
    if !m.Has(old)
        return
    key := m.Delete(old)
    if new != ""
        m[new] := key
    CMSaveKeys(m)
}
CMHIKey(*) => RLTCanAct() && !CMRec.on
CMBindKeys() {
    global CMKeysOn
    HotIf CMHIKey
    for k in CMKeysOn
        try Hotkey k, "Off"
    CMKeysOn := []
    for st, key in CMKeys()
        try Hotkey(key, CMPlay.Bind(st), "On"), CMKeysOn.Push(key)
    HotIf
}

CMAskKey(stored) {
    ToolTip "Press the key for " EXName(stored) ".`nEsc: no key.  Wait 8 seconds: it stays as it is."
    key := RLTCaptureKey()
    ToolTip()
    if key = -1
        return
    if (why := KMWhy(key, "mac:" stored)) != ""
        return EXTip(why)
    m := CMKeys(), m[stored] := key
    CMSaveKeys(m), CMRefresh()
}

CMPlay(stored, byKey := "", *) {
    if RLTSuspended
        return EXTip("PAUSE ALL is on: press it again first.")
    path := CMStoredPath(stored)
    if CMAl.on {
        if CMAl.path = path
            return CMAlignGo()
        CMAlignEnd()
    }
    if !FileExist(path)
        return EXTip("That macro's file is gone.")
    if EXRunning(path, EXTitles()) {
        if byKey != "" && !CMIs(path) && CMHasKeyLine(path)
            return CMSendRun(path)
        EXStop(path)
        if !CMIs(path)
            PRRecordMacro(stored, false)
        return CMSoon()
    }
    if !CMIs(path) {
        EXStart(path), PRRecordMacro(stored, true)
        return CMSoon()
    }
    if CMRec.on
        return EXTip("Stop the recording first.")
    if CMPid
        return EXTip("Another recorded macro is still playing.")
    try m := MLParse(FileRead(path, "UTF-8"))
    catch
        m := ""
    if !IsObject(m) || !m.events.Length
        return EXTip("There's nothing recorded in this macro.")
    if m.set["align"] && m.shot != ""
        return CMAlign(path, m)
    CMLaunch(path)
}
CMSendRun(path) {
    old := A_DetectHiddenWindows
    DetectHiddenWindows true
    for hwnd in WinGetList("ahk_class AutoHotkey")
        try if EXTitleIs(WinGetTitle(hwnd), path)
            PostMessage 0x8090, 0, 0, , hwnd
    DetectHiddenWindows old
}
CMLaunch(path) {
    global CMPid
    try WinActivate "ahk_group Roblox"
    try Run('"' A_AhkPath '" "' path '"', EXFolder(path), , &pid), CMPid := pid
    catch
        EXTip("The macro couldn't start.")
    CMSoon()
}
CMSoon() {
    SetTimer CMRefresh, -150
    SetTimer () => CMRefresh(), -900
}
CMRefresh() {
    CMPRender()
    if DllCall("IsWindowVisible", "ptr", CMEWin.Hwnd)
        CMERender()
    if RLTMenuOpen() && RLTTab = "EXTERNAL"
        RLTRenderMenu()
}

CMWatch() {
    global CMPid
    static sec := -1
    if CMPid && !ProcessExist(CMPid)
        CMPid := 0, CMRefresh()
    if CMRec.on && !CMRec.saving {
        if !ProcessExist(CMRec.pid) && A_TickCount - CMRec.at > 1000
            CMRecClear(), EXTip("The recorder closed by itself.")
        else if CMRec.hwnd && sec != (s := (A_TickCount - CMRec.at) // 1000)
            sec := s, CMSignDraw()
    }
    if CMAl.on
        CMAlignWatch()
    CMWinWatch()
}

CMRecordKey() {
    if CMAl.on
        return CMAlignGo()
    if CMPre.on
        return CMPre.step = "lock" ? (CMPre.skip := true) : CMPreEnd()
    if CMRec.on
        CMRecStop(true)
    else
        CMRecord()
}
CMRecord(redo := "", route := false) {
    if CMRec.on || CMPre.on
        return
    if !route && redo != ""
        try route := (m := MLParse(FileRead(CMStoredPath(redo), "UTF-8"))).set["align"] && m.shot != ""
    if CMPid
        return EXTip("Stop the macro that's playing first.")
    if !WinExist("ahk_group Roblox")
        return EXTip("Open Roblox first, then record.")
    CMAlignEnd(), CMEWin.Hide()
    try WinActivate "ahk_group Roblox"
    CMPre.on := true, CMPre.step := "lock", CMPre.at := A_TickCount, CMPre.redo := redo, CMPre.skip := false, CMPre.next := A_TickCount + 250
    CMPre.zoom := route ? CMZooms[CMGetZoom() + 1] : 0, CMPre.steps := MLZoom(CMPre.zoom)
    SetTimer RLTP(CMPreTick), 15
}
global CMPre := {on: false, step: "", at: 0, redo: "", skip: false, next: 0, zoom: 0, steps: []}
global CMZooms := [0, 2, 4, 6, 8, 10, 12, 15]
CMGetZoom() => Max(0, Min(7, Integer(IniRead(RLTINI, "MacroPanel", "Zoom", 3))))
CMSetZoom(n) => IniWrite(Mod(n, 8), RLTINI, "MacroPanel", "Zoom")
CMPreTick() {
    if !CMPre.on
        return SetTimer(RLTP(CMPreTick), 0)
    if A_TickCount < CMPre.next
        return
    key := RLTHotkeyName("MacroRecord"), key := key = "" ? "" : StrUpper(key)
    if !WinActive("ahk_group Roblox") {
        if A_TickCount - CMPre.at > 20000
            return (CMPreEnd(), EXTip("Roblox has to be the active window to record."))
        return
    }
    if CMPre.step = "lock" {
        if !CMPre.skip && !(MLPinned() && !GetKeyState("RButton", "P")) {
            if A_TickCount - CMPre.at > 20000
                return (CMPreEnd(), EXTip("Not recorded: shift lock stayed off."))
            CMPre.next := A_TickCount + 60
            return CMPreSay("Turn shift lock ON to record." (key = "" ? "" : " " key " again: record without it."))
        }
        CMPre.step := "zoom"
        CMPreSay(CMPre.steps.Length ? "Setting the zoom: don't scroll…" : "")
    }
    if CMPre.steps.Length {
        st := CMPre.steps.RemoveAt(1)
        DllCall("mouse_event", "uint", 0x800, "int", 0, "int", 0, "int", st[2], "uptr", 0)
        CMPre.next := A_TickCount + (CMPre.steps.Length ? CMPre.steps[1][1] : 600)
        return
    }
    redo := CMPre.redo, CMPreEnd(), CMRecGo(redo, CMPre.zoom)
}
CMPreSay(text) {
    c := KCClient()
    CoordMode "ToolTip", "Screen"
    ToolTip text, c.x + c.w // 2 - 160, c.y + 60, 8
}
CMPreEnd() {
    CMPre.on := false
    SetTimer(RLTP(CMPreTick), 0), CMPreSay("")
}
CMRecGo(redo, zoom) {
    CMRec.zoom := zoom, CMRec.on := true, CMRec.hwnd := 0, CMRec.at := A_TickCount, CMRec.redo := redo, CMRec.marks := 0
    CMRec.shot := "", CMRec.size := "", CMRec.saving := false
    CMEWin.Hide()
    try FileDelete CMRec.file
    args := A_ScriptHwnd ' "' CMRec.file '" "' CMArg(RLTHotkeyName("MacroRecord")) '" "' CMArg(RLTHotkeyName("MacroMark")) '"'
    try Run('"' RLTAhk("Macro Recorder") '" "' CMDir '\MacroRecord.ahk" ' args, CMDir, , &pid), CMRec.pid := pid
    catch
        return (CMRecClear(), EXTip("The recorder couldn't start."))
    CMRefresh()
}
CMArg(s) => RegExReplace(StrReplace(s, '"', '\"'), "\\$", "\\")

CMRecReady(wParam, *) {
    CMRec.hwnd := wParam, CMRec.at := A_TickCount
    if !CMRec.on {
        DllCall("PostMessage", "ptr", wParam, "uint", 0x8085, "ptr", 0, "ptr", 0)
        return 0
    }
    SetTimer CMRecShot, -1
    return 0
}
CMRecShot() {
    try {
        WinGetClientPos , , &w, &h, "ahk_group Roblox"
        CMRec.size := w "x" h, CMRec.shot := CMTakeShot()
    }
    CMSignDraw()
}
CMRecMarked(wParam, *) {
    CMRec.marks := wParam
    SetTimer CMSignDraw, -1
    return 0
}
CMRecStop(keep) {
    if !CMRec.on || CMRec.saving
        return
    if CMRec.hwnd
        DllCall("PostMessage", "ptr", CMRec.hwnd, "uint", keep ? 0x8084 : 0x8085, "ptr", 0, "ptr", 0)
    if keep && CMRec.hwnd
        CMRec.saving := true, SetTimer(CMRecLost, -5000)
    else
        CMRecClear()
}
CMRecLost() => CMRec.on && CMRec.saving ? (CMRecClear(), EXTip("The recording wasn't saved.")) : 0
CMRecClear() {
    CMRec.on := false, CMRec.hwnd := 0, CMRec.pid := 0, CMRec.saving := false
    RLTOverlayHide(CMSign)
    CMRefresh()
}
CMRecSaved(*) {
    CMRec.saving := true
    SetTimer CMRecKeep, -20
    return 0
}

CMRecKeep() {
    SetTimer CMRecLost, 0
    shot := CMRec.shot, size := CMRec.size, redo := CMRec.redo
    CMRecClear()
    try text := FileRead(CMRec.file, "UTF-8")
    catch
        return EXTip("The recording couldn't be read.")
    try FileDelete CMRec.file
    parts := StrSplit(StrReplace(text, "`r"), "[pics]`n", , 2)
    if RegExReplace(parts[1], "^\S+ lock \d\n") = ""
        return EXTip("Nothing was recorded. Roblox has to be the active window.")
    pics := parts.Length > 1 ? parts[2] : ""
    set := MLDefaults(MLParse(MLBuild(Map(), parts[1])).events), set["size"] := size, set["zoom"] := CMRec.zoom
    if shot = ""
        set["align"] := 0
    try {
        if redo != "" && FileExist(CMStoredPath(redo)) {
            stored := redo
            text := MLSetText(MLSetText(MLSetSteps(FileRead(CMStoredPath(redo), "UTF-8"), parts[1], pics), "size", size), "zoom", CMRec.zoom)
            CMWrite(CMStoredPath(redo), shot = "" ? text : MLSetShot(text, MLFold(shot)))
        } else {
            DirCreate EXMacroDir
            stored := "macros\" EXFreeName("New Macro") ".ahk"
            CMWrite(CMStoredPath(stored), MLBuild(set, parts[1], pics, MLFold(shot)))
            list := EXList()
            EXAdd(list, stored), EXSave(list)
        }
    } catch as e
        return EXTip("The macro couldn't be saved: " e.Message)
    CMOpenEdit(stored)
    CMRefresh()
    if RegExMatch(parts[1], "^\S+ lock 0\n") && InStr(parts[1], " look ")
        EXTip("Tip: turn shift lock ON before you record. Then RLTools lines up the camera by itself each time.")
}

CMTakeShot() {
    WinGetClientPos &x, &y, &w, &h, "ahk_group Roblox"
    if w < 100 || h < 100
        return ""
    gr := RLTGrabWindow("ahk_group Roblox", x, y, w, h), lit := 0
    loop 200
        lit += (NumGet(gr.buf, Mod(A_Index * 7919, w * h) * 4, "uint") & 0xFFFFFF) != 0
    if lit < 10
        gr := RLTGrab(x, y, w, h)
    bmp := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", w * 4, "int", 0x22009, "ptr", gr.buf, "ptr*", &bmp)
    if w > 1920 {
        small := 0, g := 0, sh := Round(h * 1920 / w)
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", 1920, "int", sh, "int", 0, "int", 0x22009, "ptr", 0, "ptr*", &small)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", small, "ptr*", &g)
        DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 7)
        DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", bmp, "int", 0, "int", 0, "int", 1920, "int", sh)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp), bmp := small
    }
    out := CMJpeg(bmp)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    return out
}
CMJpeg(bmp) {
    clsid := Buffer(16), stm := 0, hg := 0, n := 0, out := ""
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF401-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    DllCall("ole32\CreateStreamOnHGlobal", "ptr", 0, "int", 1, "ptr*", &stm)
    if !stm
        return ""
    if !DllCall("gdiplus\GdipSaveImageToStream", "ptr", bmp, "ptr", stm, "ptr", clsid, "ptr", 0) {
        ComCall(5, stm, "int64", 0, "uint", 2, "uint64*", &n)
        DllCall("ole32\GetHGlobalFromStream", "ptr", stm, "ptr*", &hg)
        if n && (p := DllCall("GlobalLock", "ptr", hg, "ptr")) {
            buf := Buffer(n), DllCall("RtlMoveMemory", "ptr", buf, "ptr", p, "uptr", n)
            DllCall("GlobalUnlock", "ptr", hg)
            out := MLB64(buf)
        }
    }
    ObjRelease(stm)
    return out
}
CMShotBitmap(b64) {
    bmp := 0
    if !IsObject(buf := MLUnB64(b64)) || !(stm := DllCall("shlwapi\SHCreateMemStream", "ptr", buf, "uint", buf.Size, "ptr"))
        return 0
    DllCall("gdiplus\GdipCreateBitmapFromStream", "ptr", stm, "ptr*", &bmp)
    ObjRelease(stm)
    return bmp
}

CMAlign(path, m) {
    CMAl.on := true, CMAl.path := path, CMAl.note := m.set["note"], CMAl.size := m.set["size"], CMAl.armed := false
    CMAl.bmp := CMShotBitmap(m.shot), CMAl.mana := CMManaShot(CMAl.bmp), CMAl.now := "", CMAl.at := 0
    try WinActivate "ahk_group Roblox"
    CMAlignDraw()
}
CMAlignWatch() {
    stop := false
    try stop := MLKeyDown(RLTHotkeyName("MacroStop"), (k) => GetKeyState(k, "P"))
    if !stop
        CMAl.armed := true
    if stop && CMAl.armed || !RLTShownNow
        return CMAlignEnd()
    if CMAl.mana != "" && A_TickCount - CMAl.at > 500 {
        CMAl.at := A_TickCount, now := CMManaNow()
        if now != CMAl.now
            CMAl.now := now, CMAlignDraw()
    }
}
CMManaNow() {
    c := KCClient(), b := RLTManaBarRule(c.h), gr := RLTGrabWindow("ahk_group Roblox", c.x + b.x + b.w // 2, c.y + b.y, 1, b.h)
    return CMManaOf(b.h, (y) => RLTGrabPix(gr, 0, y))
}
CMManaShot(bmp) {
    w := h := 0
    DllCall("gdiplus\GdipGetImageWidth", "ptr", bmp, "uint*", &w), DllCall("gdiplus\GdipGetImageHeight", "ptr", bmp, "uint*", &h)
    if !h || CMAl.size != w "x" h
        return ""
    b := RLTManaBarRule(h)
    Pix(y) {
        c := 0
        DllCall("gdiplus\GdipBitmapGetPixel", "ptr", bmp, "int", b.x + b.w // 2, "int", b.y + y, "uint*", &c)
        return c & 0xFFFFFF
    }
    return CMManaOf(b.h, Pix)
}
CMManaOf(h, pix) {
    n := h - 24, lo := black := 0
    loop n
        if (c := pix.Call(11 + A_Index), Abs((c >> 16 & 255) - 0x57) + Abs((c >> 8 & 255) - 0x44) + Abs((c & 255) - 0x4D) < 36)
            lo++
        else
            black += !c
    return black > n // 2 ? "" : Round(20 * (1 - lo / n)) * 5
}
CMAlignGo() {
    path := CMAl.path
    CMAlignEnd()
    CMLaunch(path)
}
CMAlignEnd() {
    if !CMAl.on
        return
    CMAl.on := false
    CMAWin.Hide(), RLTOverlayHide(CMGhost)
    if CMAl.bmp
        DllCall("gdiplus\GdipDisposeImage", "ptr", CMAl.bmp), CMAl.bmp := 0
}

CMExtra(path) => (v := IniRead(RLTINI, "MacroWait", CMModeKey(path), 0), IsInteger(v) ? Max(0, Integer(v)) : 0)
CMExtraAsk(path) => RLTAsk("Time added to every RLWait in this macro, in ms (0 = none). More helps when the game or PC is slow.", CMExtra(path) "", (t) => IsInteger(Trim(t)) ? (IniWrite(Max(0, Min(5000, Integer(Trim(t)))), RLTINI, "MacroWait", CMModeKey(path)), CMPRender(), RLTRenderMenu()) : 0)
CMModeKey(path) => StrLower(RegExReplace(path, "[=\[\]]", "_"))
CMModes(path) {
    static kept := Map()
    try t := FileGetTime(path)
    catch
        return []
    if kept.Has(path) && kept[path].t = t
        return kept[path].modes
    modes := []
    try if RegExMatch(FileRead(path), "im)^\s*;\s*@modes\s+(.+)$", &r)
        for m in StrSplit(r[1], "|")
            if Trim(m) != ""
                modes.Push(Trim(m))
    kept[path] := {t: t, modes: modes}
    return modes
}
CMModeOf(path) => (m := IniRead(RLTINI, "MacroModes", CMModeKey(path), "")) != "" ? m : (ms := CMModes(path)).Length ? ms[1] : ""
CMMenu(st) {
    path := CMStoredPath(st), key := CMKeyOf(st), items := []
    if CMModes(path).Length
        items.Push("MODE: " CMModeOf(path))
    if CMIs(path)
        items.Push("SETTINGS")
    items.Push(CMIs(path) ? "EDIT THE STEPS" : "EDIT", "HOTKEY: " (key = "" ? "NONE" : StrUpper(key)))
    if EXInside(st)
        items.Push("RENAME")
    if !CMIs(path)
        items.Push("EXTRA WAIT: " CMExtra(path) " MS…", "COPY THE RLTOOLS KEY LINE", "COPY THE RLTOOLS API LINE")
    items.Push(EXInside(st) ? "DELETE" : "REMOVE FROM THE LIST")
    return items
}
CMPick(st, item) {
    list := EXList(), i := 0
    for k, e in list
        if EXStored(e) = st
            i := k
    if !i
        return
    switch {
        case SubStr(item, 1, 6) = "MODE: ":
            path := CMStoredPath(st)
            PSMouse &mx, &my
            return RLTDropdown(CMModes(path), mx - 100, my + 8, 180, (m) => (IniWrite(m, RLTINI, "MacroModes", CMModeKey(path)), CMPRender(), RLTRenderMenu()), CMModeOf(path))
        case item = "SETTINGS": CMOpenEdit(st)
        case item = "EDIT" || item = "EDIT THE STEPS": EXMore(i, "EDIT")
        case SubStr(item, 1, 7) = "HOTKEY:": CMAskKey(st)
        case SubStr(item, 1, 11) = "EXTRA WAIT:": CMExtraAsk(CMStoredPath(st))
        case item = "RENAME": EXMore(i, "RENAME")
        case item = "GROUP…" || item = "COLOUR…" || SubStr(item, 1, 12) = "TAKE OUT OF ": EXMore(i, item)
        case item = "COPY THE RLTOOLS API LINE":
            A_Clipboard := '#Include "' A_ScriptDir '\features\External\RLToolsAPI.ahk"'
            return PRTip("Copied: put it near the top of your macro (AutoHotkey v2). Then RLWait and RLMode work in it.")
        case item = "COPY THE RLTOOLS KEY LINE":
            A_Clipboard := CMKeyLine
            EXTip("Copied. Paste it near the top of your macro and put your own function's name in it.")
        case item = "DELETE": CMDelete(st)
        case item = "REMOVE FROM THE LIST":
            list.RemoveAt(i), EXSave(list), CMKeyMoved(st, ""), CMRefresh()
    }
}
CMDelete(st) {
    path := CMStoredPath(st)
    if EXRunning(path, EXTitles())
        return EXTip("Turn it OFF first.")
    if MsgBox("Delete the macro " EXName(st) "? Its file goes to the Recycle Bin.", "RLTools", "YesNo Icon? 0x40000") != "Yes"
        return
    if FileExist(path)
        try FileRecycle path
        catch
            return EXTip("Couldn't delete it.")
    list := EXList()
    for i, e in list
        if EXStored(e) = st {
            list.RemoveAt(i)
            break
        }
    EXSave(list), PRRecordMacro(st, false), CMKeyMoved(st, "")
    if CMEdit.stored = st
        CMEWin.Hide()
    CMRefresh()
}
