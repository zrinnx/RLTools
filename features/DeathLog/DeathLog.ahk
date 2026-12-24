#Include %A_LineFile%\..\DeathLogLogic.ahk
#Include %A_LineFile%\..\DeathLogFile.ahk
global DLEnabled := IniRead(RLTINI, "Features", "DeathLog", 0) = 1
global DLOthersFile := A_LineFile "\..\DeathLogOthers.ahk"
global DL := {from: "", recs: "", hwnd: 0, runAt: 0, ohwnd: 0, orunAt: 0, opend: [], fights: [], pend: [], last: Map(), zones: Map(), hz: "", top: 0, page: "cards", press: ""}
global DLDir := EnvGet("USERPROFILE") "\Videos\RLTools Death Log", DLRunFile := A_LineFile "\..\DeathLogRun.ahk", DLPlayFile := A_LineFile "\..\DeathLogPlayRun.ahk"
OnMessage(0x80A0, RLTP(DLHello)), OnMessage(0x80A1, RLTP(DLMade)), OnMessage(0x80A7, RLTP(DLOthersHello)), OnMessage(0x80A6, RLTP(DLOthersMade))
OnMessage(0x80A5, RLTP(YASawOther))
#Include %A_LineFile%\..\Clips.ahk
RLTRun("Death Log", DLSync, 1000, () => DLEnabled || VCEnabled)
DLRunEnd() {
    if DL.hwnd
        DllCall("PostMessage", "ptr", DL.hwnd, "uint", 0x80A3, "ptr", 0, "ptr", 0), DL.hwnd := 0
}

DLIsOn() => DLEnabled
DLOn() {
    global DLEnabled := true
    DLSync()
}
DLOff() {
    global DLEnabled := false
    if !VCEnabled
        DLRunEnd()
    if DL.ohwnd
        DllCall("PostMessage", "ptr", DL.ohwnd, "uint", 0x80A3, "ptr", 0, "ptr", 0), DL.ohwnd := 0
}
DLExtras() => [{zone: "x:DeathLog:open", label: "OPEN"}]
DLExtra(action) {
    if action = "open"
        DLOpen()
}
DLBlurb() => (n := DLRecords().Length) ? CLMany(n, "death") " recorded" (YARead ? "" : " · turn on ACCOUNTS' reading from the game") : "Records a short video each time you die." (YARead ? "" : " Needs ACCOUNTS' reading from the game.")

DLSet() {
    s := DLSetDefaults()
    for k in ["before", "after", "fightBefore", "gap", "least", "most"]
        if IsInteger(v := IniRead(RLTINI, "DeathLog", k, ""))
            s.%k% := Max(0, Integer(v))
    s.most := Max(s.most, 20)
    return s
}
DLNum(k, def) => IsInteger(v := IniRead(RLTINI, "DeathLog", k, "")) ? Integer(v) : def
DLKeep() => Max(0, DLNum("Keep", DLNum("Cards", 15)))
DLShowMost() => DLKeep() || 100
DLPrune(dir) {
    names := []
    loop files dir "\*.ini"
        names.Push(A_LoopFileFullPath)
    for f in DLPastKeep(names, DLKeep()) {
        b := SubStr(f, 1, -4)
        for e in [".mp4", " overlays.mp4", ".jpg", ".ini"]
            if FileExist(b e)
                try FileDelete b e
    }
}

DLSync() {
    if RLTPreviewFile != "" || A_Args.Length && A_Args[1] = "--preview" || !DLEnabled && !VCEnabled
        return
    if DL.hwnd && !DllCall("IsWindow", "ptr", DL.hwnd)
        DL.hwnd := 0
    if !DL.hwnd && A_TickCount - DL.runAt > 5000 {
        DL.runAt := A_TickCount
        try Run '"' RLTAhk("Death Log") '" "' DLRunFile '" ' A_ScriptHwnd ' "' RLTINI '"'
    }
    if WinActive("ahk_group Roblox")
        DLFightAdd(DL.fights, MMInCombat(), A_TickCount)
    if DL.hwnd && (from := DLFightFrom(DL.fights, A_TickCount, DLSet())) "|" DL.hwnd != DL.from
        DL.from := from "|" DL.hwnd, DllCall("PostMessage", "ptr", DL.hwnd, "uint", 0x80A4, "ptr", from, "ptr", 0)
    DLOthersSync()
    if DLEnabled || DBOn()
        DLCombatAt()
}
DLCombatAt() {
    if !IsObject(MMAt) || !(h := WinActive("ahk_group Roblox"))
        return
    try {
        WinGetClientPos , , &cw, &ch, h
        static was := ""
        at := MMAt[1] "," MMAt[2] "," MMAt[3] "," MMAt[4] "," cw "," ch
        if at "|" MMCombatPng = was
            return
        was := at "|" MMCombatPng
        if at != IniRead(RLTINI, "DeathLog", "CombatAt", "") || IniRead(RLTINI, "DeathLog", "CombatPng", "") != MMCombatPng
            IniWrite(at, RLTINI, "DeathLog", "CombatAt"), IniWrite(MMCombatPng, RLTINI, "DeathLog", "CombatPng"), DLTell(), RLTHud.othOn := -1
    }
}
DLOthersOn() => DLEnabled && (DLNum("Others", 0) = 1 || DBLive())
DLOthersSync() {
    if DL.ohwnd && !DllCall("IsWindow", "ptr", DL.ohwnd)
        DL.ohwnd := 0
    if !DLOthersOn() {
        if DL.ohwnd
            DllCall("PostMessage", "ptr", DL.ohwnd, "uint", 0x80A3, "ptr", 0, "ptr", 0), DL.ohwnd := 0
        return
    }
    if !DL.ohwnd && A_TickCount - DL.orunAt > 5000 {
        DL.orunAt := A_TickCount
        try Run '"' RLTAhk("Death Log Others") '" "' DLOthersFile '" ' A_ScriptHwnd ' "' RLTINI '"'
    }
}
DLOthersHello(wParam, *) {
    DL.ohwnd := wParam
    for base in DL.opend
        IniWrite "no", base ".ini", "Death", "Made"
    DL.opend := []
    return 0
}
DLOthersMade(wParam, *) {
    if DL.opend.Length
        IniWrite wParam ? 1 : "no", DL.opend.RemoveAt(1) ".ini", "Death", "Made"
    SetTimer DLRefresh, -50
    return 0
}
DLHello(wParam, *) {
    DL.hwnd := wParam
    for base in DL.pend
        IniWrite "no", base ".ini", "Death", "Made"
    DL.pend := []
    return 0
}

DLKnown(id, hwnd) {
    static seen := Map()
    k := id "|" hwnd, was := seen.Has(k), seen[k] := 1
    return was
}

DLDeath(id, before, after, kind, how, hwnd := 0) {
    if !DLEnabled || !IsObject(a := YAGet(id))
        return
    if DL.last.Has(id) && A_TickCount - DL.last[id] < 90000
        return
    DL.last[id] := A_TickCount
    if how = "other" {
        if !DLOthersOn()
            return
        at := A_TickCount - 5000, secs := Max(5, DLNum("OthersSecs", 15)), span := {from: at - (secs - 3) * 1000, to: at + 3000}
    } else
        at := A_TickCount - (how = "counter" ? 5000 : 0), span := DLClipSpan(at, DL.fights, DLSet())
    DirCreate DLDir
    stamp := FormatTime(, "yyyyMMdd-HHmmss") "-" A_MSec, base := DLDir "\" stamp
    for k, v in Map("Account", YAName(a.v), "Game", YAV(a.v, "Account|Game"), "Time", A_Now, "Before", before, "After", after, "Kind", kind, "Made", "", "Window", how = "other" ? "other" : "")
        IniWrite v, base ".ini", "Death", k
    DLPrune(DLDir)
    SetTimer(DLSend.Bind(base, span, at, hwnd), -(Max(0, span.to - A_TickCount) + 400))
    DLRefresh()
}
DLSend(base, span, at, hwnd := 0) {
    to := hwnd ? DL.ohwnd : DL.hwnd, pend := hwnd ? DL.opend : DL.pend
    if !to
        return IniWrite("no", base ".ini", "Death", "Made")
    text := "save|" span.from "|" span.to "|" at "|" base ".mp4|" base ".jpg" (hwnd ? "|" hwnd : "")
    buf := Buffer(StrPut(text, "UTF-16") * 2), StrPut(text, buf, "UTF-16"), cds := Buffer(A_PtrSize * 3, 0)
    NumPut("uptr", hwnd ? 0x444F : 0x444C, cds, 0), NumPut("uint", buf.Size, cds, A_PtrSize), NumPut("ptr", buf.Ptr, cds, A_PtrSize * 2)
    pend.Push(base), res := 0
    if !DllCall("SendMessageTimeout", "ptr", to, "uint", 0x4A, "ptr", A_ScriptHwnd, "ptr", cds, "uint", 0x2, "uint", 3000, "ptr*", &res) || !res
        pend.Pop(), IniWrite("no", base ".ini", "Death", "Made"), DLRefresh()
}
DLMade(wParam, *) {
    if DL.pend.Length
        IniWrite wParam ? 1 : "no", DL.pend.RemoveAt(1) ".ini", "Death", "Made"
    SetTimer DLRefresh, -50
    return 0
}

DLRecords() {
    if IsObject(DL.recs)
        return DL.recs
    return DL.recs := DLReadDir(DLDir, DLShowMost())
}
DLShownRecs() => RLTView() = "CLIPS" ? VCRecords() : DLRecords()
DLReadDir(dir, most) {
    out := []
    if !DirExist(dir)
        return out
    names := []
    loop files dir "\*.ini"
        names.Push(A_LoopFileFullPath)
    i := names.Length
    while i >= 1 && out.Length < most {
        f := names[i--], R(k) => IniRead(f, "Death", k, "")
        out.Push({path: SubStr(f, 1, -4), account: R("Account"), game: R("Game"), time: R("Time"), before: R("Before"), after: R("After"), kind: R("Kind"), made: R("Made"), window: R("Window")})
    }
    return out
}
DLThumb(base) {
    static kept := Map()
    if kept.Has(base)
        return kept[base]
    if !FileExist(base ".jpg") || !(img := RLTLoadImage(base ".jpg"))
        return 0
    if kept.Count > 60 {
        for k, b in kept
            DllCall("gdiplus\GdipDisposeImage", "ptr", b)
        kept := Map()
    }
    return kept[base] := img
}
DLOpen() {
    global RLTTab := "DEATHS", RLTSearch := ""
    if !DLEnabled
        DLOn(), IniWrite(1, RLTINI, "Features", "DeathLog")
    DL.page := "cards", DL.recs := ""
    MNSearchShut(), IniWrite(RLTTab, RLTINI, "RLTools", "Tab")
    if RLTMenuOpen()
        RLTRenderMenu()
    else
        RLTToggleMenu()
}
DLRefresh() {
    DL.recs := "", VC.recs := ""
    if RLTMenuOpen()
        RLTRenderMenu()
}
DLSub() => DL.page = "set" ? "How long the clips are, and how they're made." : (n := DLRecords().Length) ? CLMany(n, "death") ", newest first. Click one to watch it, or drag it into Discord." : "Every death, as a short clip."
DLBtn(g, z, t, x, y, w, h := 28, kind := "normal") {
    RLTZones["dl:" z] := [x, y, w, h]
    RLBox(g, x, y, w, h, RLTHz = "dl:" z && kind != "disabled" ? "hover" : kind), RLTextFit(g, t, x + 3, y, w - 6, h, 12, RL.ink, 1, 8)
}
DLDrawHead(g) {
    x := RLTWinW - 16
    for b in [DL.page = "set" ? ["page", "BACK TO CARDS", 120, "normal"] : ["page", "SETTINGS", 92, "normal"], ["folder", "OPEN FOLDER", 108, "normal"]]
        x -= b[3], DLBtn(g, b[1], b[2], x, 56, b[3], 28, b[4]), x -= 6
}
DLRender(g, y) {
    x := 16, w := RLTW - 32
    if !DLEnabled {
        RLText(g, "The Death Log is off: nothing is recorded.", x, y, w - 120, 28, 13, RL.gold, 0)
        DLBtn(g, "on", "TURN ON", x + w - 110, y, 110), y += 40
    } else if !YARead {
        OBWrapText(g, "Deaths are seen from your lives in the game: turn on ACCOUNTS > reading from the game. Until then only I DIED records one.", x, y, w, 36, 11, 0xFFE8A0A0), y += 40
    }
    if DL.page = "set"
        return DLRenderSet(g, x, y, w)
    recs := DLRecords()
    if !recs.Length {
        RLText(g, "No deaths yet.", x, y + 4, w, 24, 13, 0xFFD9C7A8, 0), y += 34
        for s in ["When you die, the last moments become a clip here: 30 s before and 10 s after, or the whole fight if you were IN DANGER.", "IN DANGER needs Menu Macro's SET UP once (COMBAT > Menu Macro). Without it every clip is 30 s + 10 s.", "Clips only show Roblox while it's the active window, and without RLTools' overlays unless SETTINGS > WITH OVERLAYS is on."]
            OBWrapText(g, s, x, y, w, 40, 11, 0xFFC9B79C), y += 30
        return y
    }
    cols := 3, gap := 12, cw := (w - gap * (cols - 1)) // cols, ch := Round(cw * 0.78)
    for i, r in recs {
        col := Mod(i - 1, cols)
        DLCard(g, r, x + col * (cw + gap), y, i, cw, ch)
        if col = cols - 1 || i = recs.Length
            y += ch + gap
    }
    if !DLKeep() && recs.Length >= DLShowMost()
        RLText(g, "The newest 100 are shown: older clips are in the folder (OPEN FOLDER). SETTINGS > KEEP: ALL keeps every one.", x, y, w, 20, 10, 0xFFC9B79C, 0), y += 26
    return y
}
DLCard(g, r, x, y, i, cw, ch) {
    z := "dl:card:" i, wiped := r.kind = "wiped", RLTZones[z] := [x, y, cw, ch]
    RLChamfer(g, x, y, cw, ch, 4, wiped ? 0xFFBA0000 : RLTHz = z ? RL.copper : 0xFF6B5038)
    RLChamfer(g, x + 2, y + 2, cw - 4, ch - 4, 3, 0xFF1E160E)
    th := ch * 2 // 3
    if img := DLThumb(r.path) {
        DllCall("gdiplus\GdipGetImageWidth", "ptr", img, "uint*", &iw := 0), DllCall("gdiplus\GdipGetImageHeight", "ptr", img, "uint*", &ih := 0)
        sw := iw, sh := Round(iw * th / (cw - 4))
        if sh > ih
            sh := ih, sw := Round(ih * (cw - 4) / th)
        DllCall("gdiplus\GdipDrawImageRectRectI", "ptr", g, "ptr", img, "int", x + 2, "int", y + 2, "int", cw - 4, "int", th
            , "int", (iw - sw) // 2, "int", (ih - sh) // 2, "int", sw, "int", sh, "int", 2, "ptr", 0, "ptr", 0, "ptr", 0)
        p1 := Buffer(8), p2 := Buffer(8), NumPut("float", x, "float", y + th // 3, p1), NumPut("float", x, "float", y + th + 2, p2), br := 0
        DllCall("gdiplus\GdipCreateLineBrush", "ptr", p1, "ptr", p2, "uint", 0x001E160E, "uint", 0xFF1E160E, "int", 0, "ptr*", &br)
        DllCall("gdiplus\GdipFillRectangleI", "ptr", g, "ptr", br, "int", x + 2, "int", y + 2 + th // 3, "int", cw - 4, "int", th - th // 3 + 1)
        DllCall("gdiplus\GdipDeleteBrush", "ptr", br)
        RLPixelArt(g, ["K...", "KK..", "KKK.", "KKKK", "KKK.", "KK..", "K..."], x + cw - 22, y + 10, 2, Map("K", RLTHz = z ? 0xFFFFFFFF : 0xC0FFFFFF))
    } else
        RLTextFit(g, r.made = "" ? "Making the clip…" : r.made = "no" ? (r.HasOwnProp("window") && r.window = "other" ? "No clip: that account wasn't IN DANGER" : "No clip: Roblox wasn't the active window") : "", x + 8, y + th // 2 - 10, cw - 16, 20, 10, 0xFFC9B79C, 1)
    t := r.time ~= "^\d{14}$" ? FormatTime(r.time, "d MMM  HH:mm") : ""
    RLTextFit(g, r.account, x + 10, y + th - 8, cw - 20, 20, 13, RL.gold, 0)
    RLTextFit(g, (r.game != "" && r.game != r.account ? r.game "  ·  " : "") t (r.HasOwnProp("window") && r.window = "other" ? "  ·  other window" : ""), x + 10, y + th + 12, cw - 20, 16, 10, 0xFFC9B79C, 0)
    lives := r.before != "" ? "Lives " r.before " → " (wiped ? 0 : r.after) : ""
    RLTextFit(g, lives, x + 10, y + th + 30, cw / 2, 20, 12, 0xFFE8A0A0, 0)
    if wiped {
        RLChamfer(g, x + cw - 86, y + th + 28, 76, 22, 2, 0xFFBA0000), RLChamfer(g, x + cw - 84, y + th + 30, 72, 18, 1, 0xFF3A0A06)
        RLTextFit(g, "WIPED", x + cw - 86, y + th + 28, 76, 22, 12, 0xFFFF5040, 1)
    }
}
global DLRows := [["before", "BEFORE", "seconds kept before a death, out of a fight", 30, 5], ["after", "AFTER", "seconds kept after a death", 10, 1]
    , ["fightBefore", "FIGHT START", "seconds kept from before the fight began (IN DANGER)", 15, 5], ["gap", "FIGHT BREAK", "seconds out of danger that still count as the same fight", 15, 5]
    , ["least", "FIGHT LEAST", "a death in a fight keeps at least this many seconds before it", 30, 5], ["most", "LONGEST CLIP", "seconds at most in one clip", 180, 30]
    , ["Fps", "FRAMES", "pictures a second, up to 60 (as many as your PC manages; smaller VIDEO SIZE helps)", 60, 10], ["Keep", "KEEP", "clips kept, here and in CLIPS: older ones are deleted. Past 300: ALL (never deleted)", 15, 5]]
global DLOthRows := [["OthersFps", "THEIR FRAMES", "pictures a second of another window (30 at first: as many as your PC manages)", 30, 5], ["OthersSecs", "THEIR LENGTH", "seconds in a clip of another window", 15, 5]]
DLRenderSet(g, x, y, w) {
    for r in DLRows {
        RLText(g, r[2], x, y, 124, 28, 12, RL.gold, 0)
        DLBtn(g, "dn:" r[1] ":" r[5], "−", x + 128, y, 26), DLBtn(g, "up:" r[1] ":" r[5], "+", x + 202, y, 26)
        RLBox(g, x + 156, y, 44, 28, "input"), RLText(g, r[1] = "Keep" ? (DLKeep() ? DLKeep() "" : "ALL") : DLNum(r[1], r[4]) "", x + 156, y, 44, 28, 12, RL.ink)
        RLTextFit(g, r[3], x + 238, y, w - 238, 28, 11, 0xFFC9B79C, 0), y += 34
    }
    RLText(g, "VIDEO SIZE", x, y, 124, 28, 12, RL.gold, 0)
    cur := DLNum("Width", 0)
    for i, s in [[0, "AS PLAYED"], [1920, "1920 WIDE"], [1280, "1280 WIDE"], [960, "960 WIDE"]]
        DLBtn(g, "width:" s[1], s[2], x + 128 + (i - 1) * 100, y, 94, 28, cur = s[1] ? "selected" : "normal")
    y += 34
    RLTextFit(g, "Smaller: smaller files and less work for the PC. AS PLAYED = the size of your Roblox window.", x + 128, y, w - 128, 20, 10, 0xFFC9B79C, 0), y += 30
    ov := DLNum("Overlays", 0)
    RLText(g, "WITH OVERLAYS", x, y, 124, 28, 12, RL.gold, 0)
    DLBtn(g, "ov", ov ? "ON" : "OFF", x + 128, y, 100, 28, ov ? "selected" : "normal")
    OBWrapText(g, "A second clip of the screen itself, with RLTools' overlays on it. It's a second screen recording: more work for the PC, so it's off at first.", x + 238, y - 2, w - 238, 40, 10, ov ? 0xFFE8A0A0 : 0xFFC9B79C), y += 48
    sd := DLNum("Sound", 1)
    RLText(g, "SOUND", x, y, 124, 28, 12, RL.gold, 0)
    DLBtn(g, "snd", sd ? "ON" : "OFF", x + 128, y, 100, 28, sd ? "selected" : "normal")
    OBWrapText(g, "The clips' sound: what your PC plays, so Discord or music too. (Clips from OTHER WINDOWS have none: the sound is all your windows at once.)", x + 238, y - 2, w - 238, 40, 10, 0xFFC9B79C), y += 48
    ot := DLNum("Others", 0)
    RLText(g, "OTHER WINDOWS", x, y, 124, 28, 12, RL.gold, 0)
    DLBtn(g, "oth", ot ? "ON" : "OFF", x + 128, y, 100, 28, ot ? "selected" : "normal")
    OBWrapText(g, "Clips of deaths on your accounts in the Roblox windows you're not playing in. Each other window is copied only while that account is IN DANGER. Needs Account Manager (which account is in which window) and IN DANGER set up.", x + 238, y - 2, w - 238, 54, 10, ot ? 0xFFE8A0A0 : 0xFFC9B79C), y += 58
    if ot {
        for r in DLOthRows {
            RLText(g, r[2], x, y, 124, 28, 12, RL.gold, 0)
            DLBtn(g, "dn:" r[1] ":" r[5], "−", x + 128, y, 26), DLBtn(g, "up:" r[1] ":" r[5], "+", x + 202, y, 26)
            RLBox(g, x + 156, y, 44, 28, "input"), RLText(g, DLNum(r[1], r[4]) "", x + 156, y, 44, 28, 12, RL.ink)
            RLTextFit(g, r[3], x + 238, y, w - 238, 28, 11, 0xFFC9B79C, 0), y += 34
        }
        RLText(g, "THEIR AREA", x, y, 124, 28, 12, RL.gold, 0)
        cur := DLNum("OthersArea", 100)
        for i, s in [[100, "ALL"], [75, "MIDDLE 3/4"], [50, "MIDDLE 1/2"], [33, "MIDDLE 1/3"]]
            DLBtn(g, "area:" s[1], s[2], x + 128 + (i - 1) * 100, y, 94, 28, cur = s[1] ? "selected" : "normal")
        y += 34
        RLTextFit(g, "How much of each other window is kept, from its middle: less = less work for the PC.", x + 128, y, w - 128, 20, 10, 0xFFC9B79C, 0), y += 30
    }
    for s in ["Clips are saved in " DLDir " (not synced to OneDrive).", "They're made from the copy of the Roblox window RLTools already takes for its other features, so only while Roblox is the active window.", "A death is seen from your lives in the game about 5 s late (the clip allows for it), or at once with I DIED."]
        OBWrapText(g, s, x, y, w, 36, 11, 0xFFC9B79C), y += 36
    return y
}
DLZone(z) {
    p := StrSplit(z, ":")
    switch p[1] {
        case "page": DL.page := DL.page = "cards" ? "set" : "cards"
        case "on": DLOn(), IniWrite(1, RLTINI, "Features", "DeathLog")
        case "folder": return (DirCreate(DLDir), Run('explorer.exe "' DLDir '"'))
        case "up", "dn":
            if p[2] = "Keep" {
                k := DLKeep(), k := p[1] = "up" ? (k = 0 || k + 5 > 300 ? 0 : k + 5) : (k = 0 ? 300 : Max(5, k - 5))
                IniWrite(k, RLTINI, "DeathLog", "Keep"), DLPrune(DLDir), DLPrune(VCDir), DL.recs := "", VC.recs := ""
                return DLRefresh()
            }
            def := 0
            for list in [DLRows, DLOthRows]
                for r in list
                    if r[1] = p[2]
                        def := r[4]
            lo := p[2] ~= "^(Fps|OthersFps)$" ? 1 : p[2] = "Cards" ? 3 : p[2] = "OthersSecs" ? 5 : 0
            hi := p[2] = "Fps" ? 60 : p[2] = "OthersFps" ? 30 : p[2] = "OthersSecs" ? 120 : 600
            v := Max(lo, Min(hi, DLNum(p[2], def) + (p[1] = "up" ? 1 : -1) * Integer(p[3])))
            IniWrite(v, RLTINI, "DeathLog", p[2]), DLTell()
        case "width": IniWrite(p[2], RLTINI, "DeathLog", "Width"), DLTell()
        case "ov": IniWrite(DLNum("Overlays", 0) ? 0 : 1, RLTINI, "DeathLog", "Overlays"), DLTell()
        case "oth": IniWrite(DLNum("Others", 0) ? 0 : 1, RLTINI, "DeathLog", "Others"), DLOthersSync()
        case "snd": IniWrite(DLNum("Sound", 1) ? 0 : 1, RLTINI, "DeathLog", "Sound"), DLTell()
        case "area": IniWrite(p[2], RLTINI, "DeathLog", "OthersArea"), DLTell()
        case "card":
            PSMouse &mx, &my
            DL.press := {i: Integer(p[2]), x: mx, y: my}
            return SetTimer(RLTP(DLPressWatch), 15)
    }
    DL.recs := "", RLTRenderMenu()
}
DLTell() {
    for h in [DL.hwnd, DL.ohwnd]
        if h
            DllCall("PostMessage", "ptr", h, "uint", 0x80A2, "ptr", 0, "ptr", 0)
}
DLPressWatch() {
    if !IsObject(p := DL.press)
        return SetTimer(RLTP(DLPressWatch), 0)
    PSMouse &mx, &my
    recs := DLShownRecs()
    if !GetKeyState("LButton", "P") {
        DL.press := "", SetTimer(RLTP(DLPressWatch), 0)
        return p.i <= recs.Length ? DLClipOpen(recs[p.i]) : 0
    }
    if Abs(mx - p.x) + Abs(my - p.y) > 8 {
        DL.press := "", SetTimer(RLTP(DLPressWatch), 0)
        if p.i <= recs.Length && FileExist(recs[p.i].path ".mp4")
            DLDragFile(recs[p.i].path ".mp4")
    }
}

DLClipOpen(r) {
    if !FileExist(r.path ".mp4")
        return PRTip(r.made = "" ? "The clip is still being made: it's ready a few seconds after the death." : r.HasOwnProp("window") && r.window = "other" ? "There's no clip of this death: that window is only recorded while its account is IN DANGER." : "There's no clip of this death: Roblox wasn't the active window.")
    WinGetPos &wx, &wy, &ww, &wh, RLTMenu
    try Run '"' RLTAhk("Clip Player") '" "' DLPlayFile '" ' A_ScriptHwnd ' "' RLTINI '" "' r.path '" ' wx + ww // 2 ' ' wy + wh // 2
}

DLDragFile(file) {
    DllCall("ole32\OleInitialize", "ptr", 0)
    if data := DLFileData(file)
        DllCall("shell32\SHDoDragDrop", "ptr", RLTMenu.Hwnd, "ptr", data, "ptr", 0, "uint", 1, "uint*", &eff := 0), ObjRelease(data)
}
