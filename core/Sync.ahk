
global SYOn := IniRead(RLTINI, "Sync", "On", 0) = 1 && !(A_Args.Length && A_Args[1] = "--preview")
global SYRun := {hwnd: 0, started: 0, want: false, asked: false}, SYLog := RLTSyncDir() "\restarts.txt"
RLTSyncDir() => A_ScriptDir "\sync"
if SYOn
    SYStart()

SYStart() {
    DirCreate RLTSyncDir()
    ms := IniRead(RLTINI, "Sync", "Join", "") != "" ? 60000 : 7000
    if ms = 60000
        ToolTip "RLTools: syncing for the first time..."
    pid := 0
    try Run '"' RLTAhk("Sync") '" "' A_ScriptDir '\core\SyncRun.ahk" once ' ms, , , &pid
    if pid
        ProcessWaitClose pid, ms / 1000 + 3
    ToolTip
    OnMessage(0x8078, RLTP(SYSaid))
    SetTimer SYWatch, -1500
}
SYWatch() {
    if !SYOn
        return
    SetTimer SYWatch, -61000
    if SYRun.hwnd && DllCall("IsWindow", "ptr", SYRun.hwnd)
        return
    if A_TickCount - SYRun.started > 60000 || !SYRun.started {
        SYRun.started := A_TickCount
        try Run '"' RLTAhk("Sync") '" "' A_ScriptDir '\core\SyncRun.ahk" watch ' A_ScriptHwnd
    }
}

SYSaid(wParam, lParam, *) {
    switch wParam {
        case 0: SYRun.hwnd := lParam
        case 1: SetTimer(SYLive.Bind(lParam), -1)
        case 2:
            SYRun.want := true
            SetTimer SYRestartWhenFree, 2000
        case 3:
            if RLTMenuOpen() && RLTTab = "SETTINGS"
                SetTimer(RLTP(RLTRenderMenu), -1)
        case 4: SetTimer(SYNewApp, -1)
    }
    return 0
}
SYLive(bits) {
    if bits & 1
        keep := IsObject(l := ECCur()) ? l.file : "", BMFresh(), ECLoad(), SYSelect(keep), (EL.side != "" ? ECRender() : 0), ECRefresh()
    if bits & 2
        ABLoad(), ABRefresh()
    if bits & 4
        KCFresh()
    if bits & 16
        YAFresh()
    if bits & 8 && RLTMenuOpen()
        RLTRenderMenu()
}
SYSelect(file) {
    for i, l in ECLists
        if l.file = file
            ECSelect(i)
}

SYBusy() {
    if SABusy() || CMBusy() || ACActive || RLTTyping || RLTAskOpen || RLTCapturing != "" || RLTPickPrompt != "" || PRLeaving
        return true
    if A_TimeIdlePhysical > 20000
        return false
    for p in RLTPanelsZ()
        if p != CMPanel && !(p = ECWin && EL.side != "" && !EL.open)
            return true
    return A_TimeIdlePhysical < 3000
}
SYRestartWhenFree() {
    if !SYOn || !SYRun.want
        return SetTimer(SYRestartWhenFree, 0)
    if SYBusy() || !SYMay()
        return
    SYRestart()
}
SYMay() {
    now := A_Now, n := 0, last := 999
    try for t in StrSplit(FileRead(SYLog), "`n", "`r")
        if t ~= "^\d{14}$" && (ago := DateDiff(now, t, "Seconds")) < 600
            n++, last := Min(last, ago)
    return n < 4 && last > 60
}
SYRestart(count := true) {
    global PRLeaving := true
    if count {
        keep := ""
        try for t in StrSplit(FileRead(SYLog), "`n", "`r")
            if t ~= "^\d{14}$" && DateDiff(A_Now, t, "Seconds") < 600
                keep .= t "`n"
        try FileDelete SYLog
        try FileAppend keep A_Now "`n", SYLog
    }
    Reload
}

SYNewApp() {
    f := RLTSyncDir() "\RLTools-new.zip"
    if SYRun.asked || !FileExist(f)
        return
    SYRun.asked := true, tmp := A_Temp "\RLTools-update"
    try DirDelete tmp, 1
    DirCreate tmp
    RunWait '"' A_WinDir '\System32\tar.exe" -x -f "' f '" -C "' tmp '"', , "Hide"
    try FileDelete f
    v := ""
    try v := UPVersionOf(FileRead(tmp "\RLTools.ahk", "UTF-8"))
    if v = "" || !UPNewer(v, RLTVersion)
        return UPClean(tmp)
    while SYBusy()
        Sleep 3000
    if MsgBox("Your other computer has RLTools " v ", this one has " RLTVersion ".`n`nUpdate this one too? Your settings stay. RLTools restarts."
        . (DirExist(A_ScriptDir "\.git") ? "`n`nThis is a development folder: its program files are replaced." : ""), "RLTools sync", "YesNo Icon? 0x40000") = "Yes"
        UPApply(tmp, tmp, v)
    else
        UPClean(tmp)
}

SYDefault() {
    for e in ["OneDriveConsumer", "OneDrive", "OneDriveCommercial"]
        if (d := EnvGet(e)) != "" && DirExist(d)
            return d "\RLTools Sync"
    return ""
}
SYStatus() {
    if !SYOn
        return "Off. Turn it on here and on your other computer, with the same OneDrive."
    try {
        p := StrSplit(FileRead(RLTSyncDir() "\status.txt", "UTF-8"), "|", , 2)
        return FormatTime(p[1], "H:mm:ss") "  " p[2]
    }
    return "Starting..."
}
SYRender(g, y, w, hz) {
    RLHeader(g, "SYNC BETWEEN COMPUTERS", 22, y, w - 44)
    y += 24
    note := RLTWrap(g, ["Settings, profiles, pictures, macros, checklists, artifact bank, kills and the version stay the same on your computers, through OneDrive.", SYStatus()], w - 64, 11)
    h := 54 + 16 * note.Length
    RLBox(g, 16, y, w - 32, h)
    RLTextFit(g, "Sync through OneDrive", 30, y, 190, 48, 15, RL.ink, 0, 11)
    x := w - 32 - 72
    for b in [["sy:on", SYOn ? "ON" : "OFF", 76], ["sy:folder", "FOLDER", 76], ["sy:now", "SYNC NOW", 92]] {
        if !SYOn && b[1] = "sy:now"
            continue
        RLTZones[b[1]] := [x, y + 10, b[3], 28], RLBox(g, x, y + 10, b[3], 28, hz = b[1] ? "hover" : b[1] = "sy:on" && SYOn ? "selected" : "normal")
        RLText(g, b[2], x, y + 10, b[3], 28, 12, b[1] = "sy:on" && SYOn ? RL.green : RL.ink)
        x -= b[1] = "sy:on" ? 84 : 100
    }
    for i, line in note
        RLText(g, line, 30, y + 42 + 16 * (i - 1), w - 60, 18, 11, RL.sub, 0)
    return 24 + h + 12
}
SYZone(z) {
    switch z {
        case "on":
            if SYOn {
                IniWrite 0, RLTINI, "Sync", "On"
                global SYOn := false
                SYRun.want := false
                return
            }
            SYTurnOn(IniRead(RLTINI, "Sync", "Folder", ""))
        case "folder":
            RLTMenu.Opt("+OwnDialogs")
            d := DirSelect("*" RegExReplace(SYFolderNow(), "\\[^\\]+$"), 3, "Pick a folder in OneDrive (the same one on every computer). RLTools makes a folder 'RLTools Sync' in it.")
            if d = ""
                return
            d := RTrim(d, "\"), d := d ~= "i)\\RLTools Sync$" ? d : d "\RLTools Sync"
            if !SYOn || d != SYFolderNow()
                SYTurnOn(d)
        case "now":
            if SYRun.hwnd && DllCall("IsWindow", "ptr", SYRun.hwnd)
                DllCall("PostMessage", "ptr", SYRun.hwnd, "uint", 0x8079, "ptr", 0, "ptr", 0)
            else
                SYRun.started := 0, SYWatch()
            if SYRun.want
                SYRestart()
    }
}
SYFolderNow() => (d := IniRead(RLTINI, "Sync", "Folder", "")) != "" ? d : SYDefault()
SYTurnOn(d) {
    if d = "" && (d := SYDefault()) = ""
        return (PRTip("OneDrive wasn't found on this PC: click FOLDER and pick a folder that's on both computers."), 0)
    n := 0, me := ""
    try me := FileRead(RLTSyncDir() "\id.txt")
    loop files d "\pc\*.txt"
        n += A_LoopFileName != me ".txt"
    if !n
        return SYGo(d, "mine")
    PSMouse &mx, &my
    RLTDropdown(["USE THE OTHER COMPUTER'S SETTINGS HERE", "USE THIS COMPUTER'S SETTINGS ON BOTH", "CANCEL"], mx - 280, my, 340
        , (t) => t = "CANCEL" ? 0 : SYGo(d, InStr(t, "THE OTHER") ? "theirs" : "mine"))
}
SYGo(d, join) {
    for k, v in Map("Folder", d, "Join", join, "On", 1)
        IniWrite v, RLTINI, "Sync", k
    try FileDelete RLTSyncDir() "\base.txt"
    PRTip(join = "mine" ? "Sync is on. RLTools restarts..." : "Taking over the other computer's settings. RLTools restarts...")
    SetTimer(() => SYRestart(false), -700)
}
