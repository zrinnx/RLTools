global VCEnabled := IniRead(RLTINI, "Features", "Clips", 0) = 1
global VCDir := EnvGet("USERPROFILE") "\Videos\RLTools Clips", VC := {recs: "", at: 0}
VCSecs() => Max(10, Min(120, DLNum("ClipSecs", 30)))
VCAfter() => Max(0, Min(30, DLNum("ClipAfter", 0)))
VCSet(on) {
    global VCEnabled := on ? true : false
    IniWrite VCEnabled ? 1 : 0, RLTINI, "Features", "Clips"
    if VCEnabled
        DLSync()
    else if !DLEnabled
        DLRunEnd()
    DLTell()
}
VCRecords() => IsObject(VC.recs) ? VC.recs : VC.recs := DLReadDir(VCDir, DLShowMost())
VCKey(*) {
    if !VCEnabled
        return PRTip("CLIPS is off: turn it on on its page (RLTOOLS > CLIPS).")
    if !(h := WinActive("ahk_group Roblox"))
        return PRTip("A clip needs Roblox to be the active window.")
    if !DL.hwnd
        return PRTip("The recorder is only just starting: try again in a few seconds.")
    if A_TickCount - VC.at < 1500
        return
    VC.at := A_TickCount, v := ""
    for a in YAAll()
        if RMWindow(a.v) = h
            v := a.v
    if !IsObject(v) && IsObject(a := YACur())
        v := a.v
    DirCreate VCDir
    base := VCDir "\" FormatTime(, "yyyyMMdd-HHmmss") "-" A_MSec
    for k, s in Map("Account", IsObject(v) ? YAName(v) : "Roblox", "Game", IsObject(v) ? YAV(v, "Account|Game") : "", "Time", A_Now, "Before", "", "After", "", "Kind", "clip", "Made", "", "Window", "")
        IniWrite s, base ".ini", "Death", k
    DLPrune(VCDir)
    span := VCClipSpan(VC.at, DL.fights, DLSet(), VCSecs(), VCAfter())
    SetTimer(DLSend.Bind(base, span, VC.at - 1000), -(Max(0, span.to - A_TickCount) + 400))
    PRTip(span.fight ? "Clip: the whole fight (" Round((VC.at - span.from) / 1000) " s)" (VCAfter() ? " and " VCAfter() " s more" : "") ". It's on the page CLIPS in a moment."
        : "Clip: the last " VCSecs() " s. It's on the page CLIPS in a moment."), DLRefresh()
}
VCOpen() {
    global RLTTab := "CLIPS", RLTSearch := ""
    VC.recs := "", MNSearchShut(), IniWrite(RLTTab, RLTINI, "RLTools", "Tab")
    if RLTMenuOpen()
        RLTRenderMenu()
    else
        RLTToggleMenu()
}
VCSub() => (n := VCRecords().Length) ? CLMany(n, "clip") ", newest first. Click one to watch it, or drag it into Discord." : "Your own short clips, with a hotkey."
VCBtn(g, z, t, x, y, w, kind := "normal") {
    RLTZones["vc:" z] := [x, y, w, 28]
    RLBox(g, x, y, w, 28, RLTHz = "vc:" z ? "hover" : kind), RLTextFit(g, t, x + 3, y, w - 6, 28, 12, RL.ink, 1, 8)
}
VCDrawHead(g) => VCBtn(g, "folder", "OPEN FOLDER", RLTWinW - 16 - 108, 56, 108)
VCRender(g, y) {
    x := 16, w := RLTW - 32
    VCBtn(g, "on", VCEnabled ? "CLIPS: ON" : "CLIPS: OFF", x, y, 110, VCEnabled ? "selected" : "normal")
    key := RLTBound.Has("ClipSave") ? RLTBound["ClipSave"].key : ""
    RLTextFit(g, "HOTKEY", x + 124, y, 56, 28, 12, RL.gold, 2, 8)
    RLTZones["hk:ClipSave"] := [x + 188, y, 130, 28]
    RLBox(g, x + 188, y, 130, 28, RLTCapturing = "ClipSave" ? "selected" : RLTHz = "hk:ClipSave" ? "hover" : "input")
    RLTextFit(g, RLTCapturing = "ClipSave" ? "PRESS A KEY" : key = "" ? "NONE: CLICK" : StrUpper(key), x + 190, y, 126, 28, 12, RL.ink, 1, 8)
    RLTextFit(g, "LENGTH", x + 330, y, 56, 28, 12, RL.gold, 2, 8)
    VCBtn(g, "dn", "−", x + 394, y, 26), VCBtn(g, "up", "+", x + 474, y, 26)
    RLBox(g, x + 422, y, 50, 28, "input"), RLText(g, VCSecs() " s", x + 422, y, 50, 28, 12, RL.ink)
    RLTextFit(g, "AFTER", x + 512, y, 50, 28, 12, RL.gold, 2, 8)
    VCBtn(g, "adn", "−", x + 570, y, 26), VCBtn(g, "aup", "+", x + 650, y, 26)
    RLBox(g, x + 598, y, 50, 28, "input"), RLText(g, VCAfter() " s", x + 598, y, 50, 28, 12, RL.ink), y += 34
    RLTextFit(g, "In a fight the clip goes back to its start (the Death Log's seconds before a fight), and AFTER keeps that many seconds after the key.", x, y, w, 18, 10, 0xFFC9B79C, 0, 8), y += 26
    recs := VCRecords()
    if !recs.Length {
        for s in ["Turn it on, give it a hotkey and press that in the game: the last " VCSecs() " s of the Roblox window you're in become a video here, with the PC's sound."
                , "RLTools keeps those last seconds all the time while it's on and Roblox is active (the Death Log does the same: both together cost no more). It's only kept on this PC; nothing is saved until you press the key."
                , "Frames, video size and sound: DEATH LOG > SETTINGS."]
            OBWrapText(g, s, x, y, w, 40, 11, 0xFFC9B79C), y += 38
        return y
    }
    cols := 3, gap := 12, cw := (w - gap * (cols - 1)) // cols, ch := Round(cw * 0.78)
    for i, r in recs {
        col := Mod(i - 1, cols)
        DLCard(g, r, x + col * (cw + gap), y, i, cw, ch)
        if col = cols - 1 || i = recs.Length
            y += ch + gap
    }
    if recs.Length >= 30
        RLText(g, "Older clips stay in the folder (OPEN FOLDER).", x, y, w, 20, 10, 0xFFC9B79C, 0), y += 26
    return y
}
VCZone(z) {
    switch z {
        case "on": VCSet(!VCEnabled)
        case "folder": return (DirCreate(VCDir), Run('explorer.exe "' VCDir '"'))
        case "up", "dn": IniWrite(Max(10, Min(120, VCSecs() + (z = "up" ? 10 : -10))), RLTINI, "DeathLog", "ClipSecs"), DLTell()
        case "aup", "adn": IniWrite(Max(0, Min(30, VCAfter() + (z = "aup" ? 1 : -1))), RLTINI, "DeathLog", "ClipAfter")
    }
    RLTRenderMenu()
}
