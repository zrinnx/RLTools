#Include %A_LineFile%\..\PingLogic.ahk
global PGEnabled := IniRead(RLTINI, "Features", "GankPing", 0) = 1, PG := {at: 0, busy: false}
PGIsOn() => PGEnabled
PGSet(on) {
    global PGEnabled := on
    IniWrite on ? 1 : 0, RLTINI, "Features", "GankPing"
    if on && PGOf("Gank") = "" && PGOf("Spell") = ""
        SetTimer PGSetup, -50
}
PGOn() => PGSet(true)
PGOff() => PGSet(false)
PGName() => IniRead(RLTINI, "Ping", "Name", "")
PGOf(kind) => PGHook(RMUnlock(IniRead(RLTINI, "Ping", kind, "")))
PGBlurb() => !PGEnabled ? "" : PGOf("Gank") = "" && PGOf("Spell") = "" ? "SETUP: it needs a Discord webhook." : PGOf("Gank") != "" && RLTHotkeyName("GankPing") = "" ? "SETUP: it needs a key." : ""
PGExtras() => [{zone: "x:GankPing:setup", label: "SETUP"}]
PGExtra(action) => PGSetup()
PGMentions() => Integer(IniRead(RLTINI, "Ping", "Mention", 0))

PGSetup() {
    static names := ["NOBODY", "@HERE", "@EVERYONE"]
    PSMouse &x, &y
    m := PGMentions(), key := RLTHotkeyName("GankPing")
    RLTDropdown(["YOUR NAME: " (PGName() = "" ? "NOT SET" : PGName()), "GANK PING KEY: " (key = "" ? "NONE" : StrUpper(key)), "GANK PING WEBHOOK: " PGMask(PGOf("Gank"))
        , "SPELL ALERT WEBHOOK: " PGMask(PGOf("Spell")), "GANK PING ALSO PINGS: " names[m + 1], "TEST THE GANK PING", "TEST THE SPELL ALERT", "HOW TO GET A WEBHOOK"], x, y, 330, Pick)
    Pick(t) {
        if InStr(t, "YOUR NAME") = 1
            PGAskName()
        else if InStr(t, "GANK PING KEY") = 1
            PGKeyFor("GankPing")
        else if InStr(t, "GANK PING WEBHOOK") = 1
            PGAskHook("Gank")
        else if InStr(t, "SPELL ALERT WEBHOOK") = 1
            PGAskHook("Spell")
        else if InStr(t, "GANK PING ALSO") = 1
            IniWrite(Mod(m + 1, 3), RLTINI, "Ping", "Mention"), PGSetup()
        else if InStr(t, "TEST THE GANK") = 1
            PGSend("Gank", "is testing the gank ping.", true)
        else if InStr(t, "TEST THE SPELL") = 1
            PGSend("Spell", "is testing the spell alert.", false)
        else
            PGGuide()
    }
}
PRTipLong(msg) => (ToolTip(msg), SetTimer(() => ToolTip(), -12000))
PGAskName(done := "") => RLTAsk("YOUR NAME (how Discord pings and housemates show you)", PGName(), PGTakeName.Bind(done), , , 330)
PGTakeName(done, t) {
    IniWrite SubStr(Trim(RegExReplace(t, "[\x00-\x1F|]")), 1, 24), RLTINI, "Ping", "Name"
    if IsObject(done)
        done.Call()
    RLTMenuOpen() ? RLTRenderMenu() : 0
}
PGGuide() => PRTipLong(PGGuideText())
PGGuideText() => "GETTING A DISCORD WEBHOOK (2 minutes):`n"
    . "1. In Discord, pick the server and channel the pings should go to. No server of your own? The + at the left > Create My Own.`n"
    . "2. Hover the channel's name and click its wheel (Edit Channel).`n"
    . "3. Integrations > Webhooks > New Webhook. (No Integrations? You need Manage Webhooks on that server: ask its owner.)`n"
    . "4. Click the new webhook, then Copy Webhook URL.`n"
    . "5. Back here: Discord pings > SETUP > GANK PING WEBHOOK (or SPELL ALERT), paste it (Ctrl+V), Enter. Then TEST THE GANK PING.`n"
    . "Whoever has that address can post in the channel: don't share it. RLTools keeps it locked and never shows it."
PGAskHook(kind) {
    if PGOf(kind) = ""
        PGGuide()
    RLTAsk((kind = "Gank" ? "GANK PING" : "SPELL ALERT") ": PASTE THE WEBHOOK URL (empty = none)", "", Take, , , 420)
    Take(t) {
        if Trim(t) = "" {
            if PGOf(kind) != ""
                IniWrite("", RLTINI, "Ping", kind), PRTip("No webhook any more.")
        } else if PGHook(t) = ""
            PRTipLong("That isn't a Discord webhook address (https://discord.com/api/webhooks/...).")
        else
            IniWrite(RMLock(PGHook(t)), RLTINI, "Ping", kind), PRTip("Saved. SETUP > TEST sends a first message.")
        RLTMenuOpen() ? RLTRenderMenu() : 0
    }
}
PGKeyFor(name) {
    ToolTip "Press the key now (Esc: no key)."
    key := RLTCaptureKey(), ToolTip()
    if key = -1
        return false
    if (why := KMWhy(key, "rlt:" name)) != ""
        return (PRTipLong(why), false)
    KMPut("rlt:" name, key), RLTMenuOpen() ? RLTRenderMenu() : 0
    return true
}

PGKey() {
    if !PGEnabled
        return
    if A_TickCount - PG.at < 3000
        return
    PG.at := A_TickCount, PGSend("Gank", "is getting ganked!", true)
}
PGRolled(id, v, got) {
    for s in PGEnabled && PGOf("Spell") != "" ? PGRare(got) : []
        PGSend("Spell", "just rolled **" s "** on " ((n := YAV(v, "Account|Name")) = "" ? "an account" : n) "!", false)
}
PGSend(kind, what, picture) {
    if (hook := PGOf(kind)) = ""
        return PRTip("No webhook yet: Discord pings > SETUP.")
    jpg := "", say := PGSays(PGName(), what, kind = "Gank" && !InStr(what, "testing") ? PGMentions() : 0)
    if picture && (h := WinActive("ahk_group Roblox") ? WinActive("ahk_group Roblox") : WinExist("ahk_group Roblox")) {
        try {
            WinGetClientPos &x, &y, &w, &hh, h
            jpg := PGJpeg(RLTGrabWindow(h, x, y, w, hh))
        }
    }
    PGPost(hook, say, jpg, (ok, why) => PRTip(ok ? (kind = "Gank" ? "Gank ping sent." : "Spell alert sent.") : "Discord didn't take it: " why))
}
PGJpeg(gr) {
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", gr.w, "int", gr.h, "int", gr.w * 4, "int", 0x22009, "ptr", gr.buf, "ptr*", &bmp := 0)
    DllCall("ole32\CreateStreamOnHGlobal", "ptr", 0, "int", 1, "ptr*", &st := 0)
    clsid := Buffer(16), DllCall("ole32\CLSIDFromString", "wstr", "{557CF401-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    q := Buffer(4), NumPut("uint", 88, q), p := Buffer(8 + 24 + A_PtrSize, 0), NumPut("uint", 1, p)
    DllCall("ole32\CLSIDFromString", "wstr", "{1D5BE4B5-FA4A-452D-9CDD-5DB35105E7EB}", "ptr", p.Ptr + 8), NumPut("uint", 1, "uint", 4, "ptr", q.Ptr, p, 24)
    bad := DllCall("gdiplus\GdipSaveImageToStream", "ptr", bmp, "ptr", st, "ptr", clsid, "ptr", p), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp), out := ""
    if !bad {
        DllCall("ole32\GetHGlobalFromStream", "ptr", st, "ptr*", &hg := 0), ComCall(5, st, "int64", 0, "uint", 1, "uint64*", &n := 0)
        out := Buffer(n), DllCall("RtlMoveMemory", "ptr", out, "ptr", DllCall("GlobalLock", "ptr", hg, "ptr"), "uptr", n), DllCall("GlobalUnlock", "ptr", hg)
    }
    ObjRelease(st)
    return out
}
PGBody(json, jpg, edge) {
    head := "--" edge '`r`nContent-Disposition: form-data; name="payload_json"`r`nContent-Type: application/json`r`n`r`n' json "`r`n"
    if IsObject(jpg)
        head .= "--" edge '`r`nContent-Disposition: form-data; name="files[0]"; filename="gank.jpg"`r`nContent-Type: image/jpeg`r`n`r`n'
    tail := (IsObject(jpg) ? "`r`n" : "") "--" edge "--`r`n"
    a := StrPut(head, "UTF-8") - 1, n := IsObject(jpg) ? jpg.Size : 0, z := StrPut(tail, "UTF-8") - 1, b := Buffer(a + n + z + 1)
    StrPut(head, b, "UTF-8"), n ? DllCall("RtlMoveMemory", "ptr", b.Ptr + a, "ptr", jpg, "uptr", n) : 0, StrPut(tail, b.Ptr + a + n, "UTF-8")
    return {buf: b, n: a + n + z}
}
PGPost(hook, json, jpg, done) {
    edge := "rltools" A_TickCount Random(100000, 999999), b := PGBody(json, jpg, edge), since := A_TickCount
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.Open("POST", hook "?wait=true", true), req.Option[6] := false, req.SetTimeouts(5000, 5000, 30000, 20000)
        req.SetRequestHeader("Content-Type", "multipart/form-data; boundary=" edge), req.SetRequestHeader("User-Agent", "RLTools")
        arr := ComObjArray(0x11, b.n), DllCall("RtlMoveMemory", "ptr", NumGet(ComObjValue(arr), 8 + A_PtrSize, "ptr"), "ptr", b.buf, "uptr", b.n), req.Send(arr)
    } catch
        return done.Call(false, "no internet?")
    SetTimer Poll, 50
    Poll() {
        ready := false, st := 0
        try ready := req.WaitForResponse(0)
        catch
            return (SetTimer(, 0), req := "", done.Call(false, "no internet?"))
        if !ready && A_TickCount - since < 45000
            return
        SetTimer , 0
        try st := req.Status
        req := "", done.Call(st >= 200 && st < 300, st = 404 || st = 401 ? "that webhook is gone (SETUP)." : st = 429 ? "too many messages, wait a moment." : st = 413 ? "the picture is too big." : "error " st ".")
    }
}
