#NoTrayIcon
SendMode "Event"
SetKeyDelay -1, -1
CoordMode "Mouse", "Screen"
CoordMode "ToolTip", "Screen"
ProcessSetPriority "High"
InstallKeybdHook
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
#Include %A_LineFile%\..\MacroLogic.ahk
#Include %A_LineFile%\..\AlignLogic.ahk
#Include %A_LineFile%\..\..\..\core\Screen.ahk
#Include %A_LineFile%\..\..\..\core\Overlay.ahk

global MPLoaded := true
global MPHeld := Map(), MPStop := "", MPOff := 0.0, MPTimer := 0, MPFreq := 0
global MPTest := A_Args.Length && A_Args[1] = "--test"
global MPStopKey := "F8", MPOwn := Map(), MPNextLook := 0, MPSet := Map(), MPPics := Map(), MPScale := {x: 1, y: 1}, MPWin := {x: 0, y: 0, w: 0, h: 0}, MPRest := [0.0, 0.0]
global MPLate := 0.0, MPAligned := "no"
global MPShot := "", MPBumps := false, MPIni := A_LineFile "\..\..\..\settings.ini"
DllCall("QueryPerformanceFrequency", "int64*", &MPFreq)
MPTimer := DllCall("CreateWaitableTimerExW", "ptr", 0, "ptr", 0, "uint", 2, "uint", 0x1F0003, "ptr")
OnExit((*) => (MPRelease(), 0))
OnError((e, *) => (MPEnd("Macro stopped: a step couldn't be played (" e.Message ")."), 1))
SetTimer MPRun, -1

MPNow() {
    c := 0
    DllCall("QueryPerformanceCounter", "int64*", &c)
    return c * 1000 / MPFreq
}

MPRun() {
    global MPSet, MPPics, MPStopKey, MPOff, MPShot
    m := MLParse(FileRead(A_ScriptFullPath, "UTF-8"))
    if !IsObject(m) || !m.events.Length
        return MPEnd("There's nothing recorded in this macro.")
    MPSet := m.set
    MPSet["extra"] := 0
    MPSet["ping"] += MPSet["extra"]
    for k, p in m.pics
        MPPics[k] := {x: p.x, y: p.y, px: MLUnpack(MLUnB64(p.b64), p.w, p.h)}
    MPShot := m.set["align"] && m.set["camera"] != "off" ? m.shot : ""
    MPStopKey := IniRead(MPIni, "Hotkeys", "MacroStop", "F8")
    plan := MLPlan(m.events, MPSet)
    if !plan.Length
        return MPEnd("Nothing is left to play with these settings.")
    if !MPTest {
        if !WinExist("ahk_group Roblox")
            return MPEnd("Roblox isn't open.")
        if !WinActive("ahk_group Roblox") {
            WinActivate "ahk_group Roblox"
            if !WinWaitActive("ahk_group Roblox", , 3)
                return MPEnd("Click Roblox first, then run the macro.")
            Sleep 200
        }
        if MPSet["camera"] = "locked"
            BlockInput("MouseMove"), MPWatchMouse()
        if MPSet["anykey"]
            MPAnyKey()
    }
    for k in ["w", "a", "s", "d"]
        MPOwn[k] := GetKeyState(k, "P")
    last := m.events.Length ? MLLength(m.events) : 0, n := MPSet["repeat"], round := 0
    if MPTest && A_Args.Length > 1
        Sleep Integer(A_Args[2])
    while !n || round < n {
        round++, MPFit(), MPRest[1] := MPRest[2] := 0.0
        start := MPNow(), MPOff := 0.0
        for e in plan {
            if !MPWait(start + e.t)
                return MPEnd(MPStop)
            global MPLate := Max(MPLate, MPNow() - start - e.t - MPOff)
            MPDo(e)
            if MPStop != ""
                return MPEnd(MPStop)
        }
        if (!n || round < n) && !MPWait(start + Max(last, plan[plan.Length].t) + MPSet["ping"])
            return MPEnd(MPStop)
        MPRelease()
    }
    MPEnd("")
}

MPWait(at) {
    static due := Buffer(8)
    loop {
        if !MPGo()
            return false
        left := at + MPOff - MPNow()
        if left <= 0
            return true
        if left > 2 {
            ms := Min(left - 1.5, 8)
            if MPTimer {
                NumPut("int64", -Round(ms * 10000), due)
                DllCall("SetWaitableTimer", "ptr", MPTimer, "ptr", due, "int", 0, "ptr", 0, "ptr", 0, "int", 0)
                DllCall("WaitForSingleObject", "ptr", MPTimer, "uint", 30)
            } else
                DllCall("Sleep", "uint", 1)
        }
    }
}

MPGo() {
    global MPStop, MPNextLook
    static nextWin := 0
    if MPStop != ""
        return false
    now := MPNow()
    if now < MPNextLook
        return true
    MPNextLook := now + 4
    down := (k) => GetKeyState(k, "P")
    try if MLKeyDown(MPStopKey, down)
        return (MPStop := "Macro stopped.", false)
    if MPSet["wasd"]
        for k in ["w", "a", "s", "d"] {
            d := GetKeyState(k, "P")
            if d && !MPOwn[k]
                return (MPStop := "Macro stopped: you pressed " StrUpper(k) ".", false)
            MPOwn[k] := d
        }
    if now >= nextWin {
        nextWin := now + 30
        Sleep -1
        if !MPTest && !WinActive("ahk_group Roblox")
            return (MPStop := "Macro stopped: Roblox isn't the active window.", false)
    }
    return true
}

MPFit() {
    global MPWin, MPScale
    if MPTest
        return
    try {
        WinGetClientPos &x, &y, &w, &h, "ahk_group Roblox"
        MPWin := {x: x, y: y, w: w, h: h}
        if RegExMatch(MPSet["size"], "^(\d+)x(\d+)$", &m) && m[1] > 0 && m[2] > 0
            MPScale := {x: w / m[1], y: h / m[2]}
    }
}

MPDo(e) {
    switch e.c {
        case "down", "up":
            if !(e.a ~= "i)^sc[0-9A-F]{3}$")
                return
            if !MPSet["move"] && e.a ~= "i)^sc0(11|1E|1F|20)$"
                return
            SendEvent "{Blind}{" e.a (e.c = "down" ? " down}" : " up}")
            if e.c = "down"
                MPHeld[e.a] := "key"
            else if MPHeld.Has(e.a)
                MPHeld.Delete(e.a)
        case "press":
            if e.b != "" && e.d != ""
                MPMove(e.b, e.d)
            MPButton(e.a, true)
            MPHeld[e.a] := "btn"
        case "release":
            MPButton(e.a, false)
            if MPHeld.Has(e.a)
                MPHeld.Delete(e.a)
        case "at": MPMove(e.a, e.b)
        case "look":
            d := MLTurned(Integer(e.a), Integer(e.b), MPSet["turn"], MPRest)
            if d[1] || d[2]
                DllCall("mouse_event", "uint", 1, "int", d[1], "int", d[2], "uint", 0, "uptr", 0)
        case "lock":
            MPLock(e.a = 1)
            if MPStop = ""
                MPZoom(MPSet["zoom"])
            if e.a = 1 && MPStop = ""
                MPAlign()
        case "wheel": DllCall("mouse_event", "uint", 0x800, "int", 0, "int", 0, "int", Integer(e.a), "uptr", 0)
        case "wait": MPWaitPic(e.a)
    }
}
MPButton(b, down) {
    static f := Map("L", [2, 4, 0], "R", [8, 16, 0], "M", [32, 64, 0], "X1", [128, 256, 1], "X2", [128, 256, 2])
    if f.Has(b)
        DllCall("mouse_event", "uint", f[b][down ? 1 : 2], "int", 0, "int", 0, "uint", f[b][3], "uptr", 0)
}
MPLock(want) {
    global MPStop, MPOff
    if MPTest || MLPinned() = want
        return
    t0 := MPNow(), said := false
    while MLPinned() != want {
        if MPNow() - t0 > 15000
            return MPStop := "Macro stopped: shift lock (or first person) wasn't as it was when recorded."
        if !said && MPNow() - t0 > 300
            said := true, ToolTip("Turn shift lock " (want ? "ON" : "OFF") ", as it was when you recorded. Then it starts.", A_ScreenWidth // 2 - 180, 60)
        if !MPWait(MPNow() - MPOff + 20)
            return ToolTip()
    }
    if said
        ToolTip(), MPWait(MPNow() - MPOff + 500)
    MPOff += MPNow() - t0
}
MPZoom(n) {
    global MPOff
    static did := false
    if did || MPTest || !n
        return
    did := true, t0 := MPNow()
    for st in MLZoom(n) {
        if !MPWait(MPNow() - MPOff + st[1])
            return
        DllCall("mouse_event", "uint", 0x800, "int", 0, "int", 0, "int", st[2], "uptr", 0)
    }
    MPWait(MPNow() - MPOff + 600)
    MPOff += MPNow() - t0
}
MPAnyKey() {
    static ih := 0, held := Map()
    loop 247
        if A_Index > 7 && GetKeyState(Format("vk{:02X}", A_Index), "P")
            held[A_Index] := 1
    ih := InputHook("V L0"), ih.MinSendLevel := 1, ih.KeyOpt("{All}", "N")
    ih.OnKeyUp := (h, vk, sc) => held.Has(vk) ? held.Delete(vk) : 0
    ih.OnKeyDown := Down, ih.Start()
    Down(h, vk, sc) {
        global MPStop
        if held.Has(vk) || InStr(" 57 41 53 44 ", Format(" {:X} ", vk)) || MPStop != ""
            return
        MPStop := "Macro stopped: you pressed " StrUpper(GetKeyName(Format("vk{:x}sc{:x}", vk, sc))) "."
    }
}
MPLog(msg) {
    if MPTest || !MPSet.Count
        return
    try {
        f := A_LineFile "\..\last-runs.txt", old := FileExist(f) ? FileRead(f, "UTF-8") : "", lines := StrSplit(RTrim(old, "`n"), "`n"), s := ""
        for i, l in lines
            if i > lines.Length - 59
                s .= l "`n"
        s .= FormatTime(, "yyyy-MM-dd HH:mm:ss") "  " RegExReplace(A_ScriptName, "\.ahk$") "  latest step " Round(MPLate, 1) " ms late  ping " MPSet["ping"] "  zoom " MPSet["zoom"]
            . "  camera " MPSet["camera"] " " MPSet["turn"] "%  line up: " MPAligned "  " (msg = "" ? "played to the end" : msg) "`n"
        o := FileOpen(f, "w", "UTF-8"), o.Write(s), o.Close()
    }
}
MPAlign() {
    global MPShot, MPOff
    if MPTest || MPShot = "" || MPHeld.Count || !MLPinned()
        return
    t0 := MPNow(), shot := MPShot, MPShot := ""
    tok := 0, si := Buffer(24, 0), NumPut("uint", 1, si)
    DllCall("LoadLibrary", "str", "gdiplus"), DllCall("gdiplus\GdiplusStartup", "ptr*", &tok, "ptr", si, "ptr", 0)
    buf := MLUnB64(shot), bmp := 0
    if !IsObject(buf) || !(stm := DllCall("shlwapi\SHCreateMemStream", "ptr", buf, "uint", buf.Size, "ptr"))
        return
    DllCall("gdiplus\GdipCreateBitmapFromStream", "ptr", stm, "ptr*", &bmp)
    if !bmp
        return ObjRelease(stm)
    ToolTip "Lining up the camera…", A_ScreenWidth // 2 - 80, 60
    ref := ALRef(ALPic(bmp)), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp), ObjRelease(stm)
    gain := IniRead(MPIni, "MacroPanel", "TurnGain", ""), gain := IsNumber(gain) && gain > 0.00005 && gain < 0.02 ? gain + 0 : 0.0012
    was := "", sent := [0, 0], first := "", best := "", learnt := false
    loop 12 {
        gr := RLTGrabWindow("ahk_group Roblox", MPWin.x, MPWin.y, MPWin.w, MPWin.h), bmp := 0
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", gr.w, "int", gr.h, "int", gr.w * 4, "int", 0x22009, "ptr", gr.buf, "ptr*", &bmp)
        off := ALFind(ref, ALPic(bmp)), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
        if !IsObject(off) || off.fit < 0.3
            break
        if IsObject(was) && Abs(was.n) >= 4 && (g := (was.x - off.x) / was.n) > 0.00005 && g < 0.02
            gain := learnt ? (gain + g) / 2 : g, learnt := true
        size := Abs(off.x) + Abs(off.y)
        if best = "" || size < best.size
            best := {size: size, at: sent.Clone()}
        st := ALStep(off, gain), st := [Max(-150, Min(150, st[1])), Max(-80, Min(80, st[2]))]
        if !st[1] && !st[2] || Abs(sent[1] + st[1]) > 600 || Abs(sent[2] + st[2]) > 300
            break
        MPTurn(st[1], st[2]), sent[1] += st[1], sent[2] += st[2], was := {x: off.x, n: st[1]}
        if !MPWait(MPNow() - MPOff + 90)
            return ToolTip()
    }
    if best != "" && (sent[1] != best.at[1] || sent[2] != best.at[2])
        MPTurn(best.at[1] - sent[1], best.at[2] - sent[2])
    else if best = ""
        MPTurn(-sent[1], -sent[2])
    global MPAligned := best = "" ? "not found" : Format("{:.4f} off, turned {} {}", best.size, best.at[1], best.at[2])
    if learnt
        IniWrite(Round(gain, 6), MPIni, "MacroPanel", "TurnGain")
    ToolTip()
    MPWait(MPNow() - MPOff + 120)
    MPOff += MPNow() - t0
}
MPTurn(dx, dy) => dx || dy ? DllCall("mouse_event", "uint", 1, "int", dx, "int", dy, "uint", 0, "uptr", 0) : 0

MPWatchMouse() {
    global MPBumps
    if MPBumps
        return
    MPBumps := Gui(), OnMessage(0xFF, MPInput)
    rid := Buffer(8 + A_PtrSize, 0), NumPut("ushort", 1, "ushort", 2, "uint", 0x100, "ptr", MPBumps.Hwnd, rid)
    DllCall("RegisterRawInputDevices", "ptr", rid, "uint", 1, "uint", 8 + A_PtrSize)
}
MPInput(wParam, lParam, *) {
    static raw := Buffer(128), hdr := 8 + 2 * A_PtrSize
    size := 128
    if DllCall("GetRawInputData", "ptr", lParam, "uint", 0x10000003, "ptr", raw, "uint*", &size, "uint", hdr, "uint") > 128 || NumGet(raw, 0, "uint") != 0
        return
    if !NumGet(raw, 8, "ptr") || NumGet(raw, hdr, "ushort") & 1 || !MLPinned()
        return
    MPTurn(-NumGet(raw, hdr + 12, "int"), -NumGet(raw, hdr + 16, "int"))
}
MPMove(x, y) {
    if !MPTest && MLPinned()
        return
    vx := SysGet(76), vy := SysGet(77), vw := SysGet(78), vh := SysGet(79)
    px := MPWin.x + Round(x * MPScale.x), py := MPWin.y + Round(y * MPScale.y)
    DllCall("mouse_event", "uint", 0xC001, "int", Ceil((px - vx) * 65536 / vw), "int", Ceil((py - vy) * 65536 / vh), "uint", 0, "uptr", 0)
}

MPWaitPic(k) {
    global MPOff, MPStop
    if !MPPics.Has(k) || !IsObject((p := MPPics[k]).px)
        return
    t0 := MPNow()
    loop {
        x := MPWin.x + Round((p.x + p.px.w / 2) * MPScale.x - p.px.w / 2), y := MPWin.y + Round((p.y + p.px.h / 2) * MPScale.y - p.px.h / 2)
        if MLPicMatch(RLTGrab(x, y, p.px.w, p.px.h), p.px) >= 0.7
            break
        if MPNow() - t0 > 20000
            return MPStop := "Macro stopped: what it was waiting for didn't show up."
        if !MPWait(MPNow() - MPOff + 40)
            return
    }
    MPOff += MPNow() - t0 + MPSet["extra"]
}

MPRelease() {
    for k, kind in MPHeld.Clone()
        if kind = "key"
            SendEvent "{Blind}{" k " up}"
        else
            MPButton(k, false)
    MPHeld.Clear()
}

MPEnd(msg) {
    MPRelease()
    MPLog(msg)
    BlockInput "MouseMoveOff"
    if MPTest && A_Args.Length > 2
        FileAppend msg = "" ? "done" : msg, A_Args[3]
    else if msg != "" {
        ToolTip msg, A_ScreenWidth // 2 - 120, 60
        Sleep StrLen(msg) > 60 ? 4000 : 1800
    }
    ExitApp
}
