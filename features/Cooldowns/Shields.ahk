global MHEnabled := IniRead(RLTINI, "Features", "Shields", 0) = 1, MHVir := true, MHIgn := true
MHIsOn() => MHEnabled
MHOn() => MHSet(true)
MHOff() => MHSet(false)
MHSet(on) {
    global MHEnabled := on
    IniWrite on ? 1 : 0, RLTINI, "Features", "Shields"
}
MHFAt() => Max(0, Min(3000, Integer(IniRead(RLTINI, "Shields", "FAt", 500))))
MHPing() => Max(0, Min(1000, Integer(IniRead(RLTINI, "Shields", "Ping", 75))))
MHFAtNow() => Max(0, Min(3000, MHFAt() + MHPing() - 75))
MHFFor() => Max(50, Min(5000, Integer(IniRead(RLTINI, "Shields", "FFor", 700))))
MHExtras() => [{zone: "x:Shields:key", label: (k := RLTHotkeyName("VirShield")) = "" ? "SET KEY" : "KEY: " StrUpper(k)}
    , {zone: "x:Shields:time", label: "VIRIBUS F: " MHFAt() " MS, " MHFFor() " MS"}, {zone: "x:Shields:ping", label: "YOUR PING: " MHPing() " MS"}
    , {zone: "x:Shields:how", label: "HOW"}]
MHTime() {
    MouseGetPos &x, &y
    RLTAsk("F STARTS: MS AFTER THE CAST", MHFAt(), (s) => IsInteger(s := Trim(s)) ? (IniWrite(Max(0, Min(3000, Integer(s))), RLTINI, "Shields", "FAt")
        , RLTAsk("F IS HELD FOR: MS", MHFFor(), (t) => IsInteger(t := Trim(t)) ? (IniWrite(Max(50, Min(5000, Integer(t))), RLTINI, "Shields", "FFor"), RLTRenderMenu()) : 0, x, y, 240)) : 0
        , x, y, 240)
}
MHExtra(action) {
    if action = "key"
        PGKeyFor("VirShield")
    else if action = "time"
        MHTime()
    else if action = "ping" {
        MouseGetPos &x, &y
        MHAskPing(x, y)
    }
    else
        PRTipLong("MANA SHIELD TECH`nViribus in your hand: press its key. RLTools casts it and holds F (the mana shield) right as it backfires (500 ms after the cast, for 0.7 s; change it with VIRIBUS F).`nYOUR PING: set it! Your ping now (Roblox's Shift+F3). VIRIBUS F is the timing at 75 ping; RLTools moves it by the difference itself. Each server has its own ping: on a SUPER, ULTRA or UBER account a note under Menu asks you to check it each time you join another server.`nIgnis in your hand: press its key (or snap it yourself with a right click). Right after the snap RLTools presses G and holds F.`nThe key does whichever of the two is in your hand. Both need the spell taught (SETUP) and Selection Watching on.")
}
MHAskPing(x, y) => RLTAsk("YOUR PING NOW (MS): Roblox's Shift+F3", MHPing(), (s) => (s := Trim(s)) = "" || IsInteger(s) ? (IniWrite(s = "" ? 75 : Max(0, Min(1000, Integer(s))), RLTINI, "Shields", "Ping"), RLTRenderMenu()) : 0, x, y, 260)
global MHNote := ""
MHSuperUp(v) {
    c := YAV(v, "Account|Class")
    return InStr(c, " + ") || IsSet(CLClass) && CLClass.Has(c) && RegExMatch(CLClass[c].tier, "i)^(Super|Ultra|Uber)$")
}
MHServerNote(h, job) {
    global MHNote
    place := (p := StrSplit(job, "|")).Length > 1 ? p[2] : ""
    if !MHEnabled || RLTSuspended || place = RMPlace || !WinExist("ahk_id " h)
        return
    who := ""
    for a in YAAll()
        if RMWindow(a.v) = h
            who := a
    if !IsObject(who) || !MHSuperUp(who.v)
        return
    if IniRead(RLTINI, "Shields", "Server-" who.id, "") = job
        return
    IniWrite job, RLTINI, "Shields", "Server-" who.id
    MHNoteGone()
    try WinGetClientPos &cx, &cy, &cw, &ch, h
    catch
        return
    k := PSAt(cx + cw // 2, cy + 40), w := Round(200 * k)
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +Border -DPIScale +E0x08000000", "RLTools")
    g.BackColor := "2A1F14", g.MarginX := Round(6 * k), g.MarginY := Round(3 * k)
    g.SetFont("s" Round(7 * k) " bold cDDB98A", RLFont.name != "" ? RLFont.name : "Segoe UI")
    t1 := g.AddText("w" w, "NEW SERVER: PING " MHPing() " MS?")
    g.SetFont("s" Round(7 * k) " norm cC9B79C")
    t2 := g.AddText("w" w " y+0", "Shift+F3 shows yours. Click to change it.")
    for c in [t1, t2]
        c.OnEvent("Click", (*) => (MouseGetPos(&mx, &my), MHNoteGone(), MHAskPing(mx, my)))
    g.Show("NoActivate Hide AutoSize"), g.GetPos(, , &gw, &gh)
    mx := cx + cw - Round(224 + 0.051 * cw)
    x := Max(cx, Min(Round(mx - gw / 2), cx + cw - gw)), y := cy + MMBtnY + 26
    g.Show("NoActivate x" x " y" y), MHNote := g
    SetTimer MHNoteGone, -20000
}
MHNoteGone() {
    global MHNote
    SetTimer MHNoteGone, 0
    if IsObject(MHNote)
        try MHNote.Destroy()
    MHNote := ""
}
MHBlurb() => !MHEnabled ? "" : RLTHotkeyName("VirShield") = "" ? "Set its key: SET KEY." : "Viribus or Ignis in hand, then " StrUpper(RLTHotkeyName("VirShield")) "."
MHKeyName() => MHEnabled ? RLTHotkeyName("VirShield") : ""
