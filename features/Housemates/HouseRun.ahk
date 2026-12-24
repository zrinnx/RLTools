#Requires AutoHotkey v2.0
#SingleInstance Off
#Include %A_LineFile%\..\..\..\core\OneOnly.ahk
#NoTrayIcon
OnError((*) => ExitApp(1))
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
#DllLoad winhttp.dll
#DllLoad bcrypt.dll
#Include %A_LineFile%\..\..\..\core\Overlay.ahk
#Include %A_LineFile%\..\..\..\core\Screen.ahk
#Include %A_LineFile%\..\..\..\core\GradientLogic.ahk
#Include %A_LineFile%\..\..\..\core\RLStyle.ahk
#Include %A_LineFile%\..\..\..\core\HealthBar.ahk
#Include %A_LineFile%\..\..\BarOverlay\HotbarLogic.ahk
#Include %A_LineFile%\..\..\BarOverlay\BarLiveLogic.ahk
#Include %A_LineFile%\..\..\Cooldowns\ShadeDraw.ahk
#Include %A_LineFile%\..\HouseLogic.ahk
#Include %A_LineFile%\..\HouseDraw.ahk
global HNHost := A_Args.Length ? Integer(A_Args[1]) : 0
if !DllCall("IsWindow", "ptr", HNHost)
    ExitApp
DllCall("LoadLibrary", "str", "gdiplus")
hnSi := Buffer(24, 0), NumPut("uint", 1, hnSi), hnTok := 0
DllCall("gdiplus\GdiplusStartup", "ptr*", &hnTok, "ptr", hnSi, "ptr", 0)
global HNServers := [["broker.emqx.io", 8084], ["broker.hivemq.com", 8884], ["mqtt.eclipseprojects.io", 443]]
global HN := {code: "", name: "", side: 0, top: 30, big: 0, show: 0}, HNKeys := [], HNUse := ""
global HNet := {ses: 0, con: 0, ws: 0, buf: Buffer(131072), n: 0, at: 0, since: 0}, HNMe := {id: "", seq: 0, hp: "", seenAt: 0}, HNAll := Map(), HNOv := RLTOverlayNew(), HNWas := ""
HNMe.id := Format("{:08x}", NumGet(HMRandom(4), "uint"))
OnMessage(0x4A, HNTake), OnMessage(0x80D7, (*) => ExitApp()), OnExit((*) => HNShut())
DllCall("PostMessage", "ptr", HNHost, "uint", 0x80D5, "ptr", A_ScriptHwnd, "ptr", 0)
SetTimer () => DllCall("IsWindow", "ptr", HNHost) ? 0 : ExitApp(), 500
SetTimer HNLoop, -1

HNTake(wParam, lParam, *) {
    if NumGet(lParam, "ptr") != 0x484D
        return 0
    for line in StrSplit(StrGet(NumGet(lParam, 2 * A_PtrSize, "ptr"), "UTF-16"), "`n")
        if (kv := StrSplit(line, "=", , 2)).Length = 2 && HN.HasOwnProp(kv[1])
            HN.%kv[1]% := kv[1] = "code" || kv[1] = "name" ? kv[2] : Integer(kv[2])
    return 1
}
HNLoop() {
    tries := 0
    loop {
        if HN.code != HNUse {
            global HNUse := HN.code, HNKeys := []
            for c in StrSplit(HN.code, ",")
                if c != ""
                    HNKeys.Push(HMKey(c))
            HNShut(), HNAll.Clear()
        }
        if HNUse = "" {
            HNDraw(), Sleep(200)
            continue
        }
        HNLook()
        if !HNet.ws {
            DllCall("PostMessage", "ptr", HNHost, "uint", 0x80D6, "ptr", 0xFFFF, "ptr", 0)
            if !HNJoin(Mod(tries, HNServers.Length) + 1) {
                HNShut(), HNDraw(), tries++
                Sleep tries < HNServers.Length ? 200 : Min(30000, 2000 * (tries // HNServers.Length))
                continue
            }
            tries := 0
        } else if HNet.at > 1 && A_TickCount - HNet.since > 60000 {
            HNShut()
            continue
        }
        t := A_TickCount
        try HNRound()
        catch
            HNShut()
        HNDraw()
        Sleep Max(20, 500 - (A_TickCount - t))
    }
}
HNLook() {
    h := WinActive("ahk_group Roblox")
    if !h
        h := WinExist("ahk_group Roblox")
    if h {
        try {
            WinGetClientPos &cx, &cy, &cw, &ch, h
            f := RLTHealthLookBox(cx, cy, cw, ch)
            if cw > 400 && RLTHealthFrameIn(RLTGrabWindow(h, f.x, f.y, f.w, f.h))
                if (p := HMHealth(RLTGrabWindow(h, cx + cw // 2 - 200, cy + ch - 130, 400, 24))) != ""
                    return (HNMe.hp := p, HNMe.seenAt := A_TickCount)
        }
    }
    if A_TickCount - HNMe.seenAt > 60000
        HNMe.hp := ""
}
HNJoin(i) {
    s := HNServers[i], HNet.at := i, HNet.n := 0, HNet.since := A_TickCount
    HNet.ses := DllCall("winhttp\WinHttpOpen", "wstr", "RLTools", "uint", 4, "ptr", 0, "ptr", 0, "uint", 0, "ptr")
    if !HNet.ses
        return false
    DllCall("winhttp\WinHttpSetTimeouts", "ptr", HNet.ses, "int", 4000, "int", 4000, "int", 4000, "int", 4500)
    HNet.con := DllCall("winhttp\WinHttpConnect", "ptr", HNet.ses, "wstr", s[1], "ushort", s[2], "uint", 0, "ptr")
    req := DllCall("winhttp\WinHttpOpenRequest", "ptr", HNet.con, "wstr", "GET", "wstr", "/mqtt", "ptr", 0, "ptr", 0, "ptr", 0, "uint", 0x800000, "ptr")
    ok := req && DllCall("winhttp\WinHttpSetOption", "ptr", req, "uint", 114, "ptr", 0, "uint", 0)
        && DllCall("winhttp\WinHttpSendRequest", "ptr", req, "wstr", "Sec-WebSocket-Protocol: mqtt", "uint", -1, "ptr", 0, "uint", 0, "uint", 0, "uptr", 0)
        && DllCall("winhttp\WinHttpReceiveResponse", "ptr", req, "ptr", 0)
    if ok {
        code := Buffer(4, 0), DllCall("winhttp\WinHttpQueryHeaders", "ptr", req, "uint", 0x20000013, "ptr", 0, "ptr", code, "uint*", &n := 4, "ptr", 0)
        if NumGet(code, "uint") = 101
            HNet.ws := DllCall("winhttp\WinHttpWebSocketCompleteUpgrade", "ptr", req, "uptr", 0, "ptr")
    }
    if req
        DllCall("winhttp\WinHttpCloseHandle", "ptr", req)
    if !HNet.ws
        return false
    try {
        HNSend(HMConnect("rlt" HNMe.id Format("{:06x}", Random(0, 0xFFFFFF))))
        p := HNNext()
        if p.kind != 2 || p.body.Size < 2 || NumGet(p.body, 1, "uchar")
            return false
        acks := 0
        for k in HNKeys
            HNSend(HMSubscribe(k.topic))
        loop 10 * HNKeys.Length
            if HNNext().kind = 9 && ++acks >= HNKeys.Length
                return true
    }
    return false
}
HNShut() {
    for k in ["ws", "con", "ses"]
        if HNet.%k%
            DllCall("winhttp\WinHttpCloseHandle", "ptr", HNet.%k%), HNet.%k% := 0
    HNet.n := 0
}
HNSend(b) {
    if DllCall("winhttp\WinHttpWebSocketSend", "ptr", HNet.ws, "uint", 0, "ptr", b, "uint", b.Size, "uint")
        throw Error("gone")
}
HNNext() {
    loop {
        if IsObject(p := HMTake(HNet))
            return p
        if HNet.n > 65000
            throw Error("too much")
        if DllCall("winhttp\WinHttpWebSocketReceive", "ptr", HNet.ws, "ptr", HNet.buf.Ptr + HNet.n, "uint", HNet.buf.Size - HNet.n, "uint*", &got := 0, "uint*", &kind := 0, "uint") || kind = 4
            throw Error("gone")
        HNet.n += got
    }
}
HNRound() {
    HNMe.seq++, wait := Map()
    for k in HNKeys
        HNSend(HMPublish(k.topic, HMLock(k, HMSay({id: HNMe.id, seq: HNMe.seq, hp: HNMe.hp, name: HN.name})))), wait[k.topic] := k
    t := A_TickCount, keys := wait.Clone()
    loop {
        p := HNNext()
        if p.kind = 3 && keys.Has(p.topic) && IsObject(m := HMRead(HMOpen(keys[p.topic], p.body))) {
            if m.id = HNMe.id {
                if m.seq >= HNMe.seq && wait.Has(p.topic) && (wait.Delete(p.topic), !wait.Count)
                    break
            } else if HNAll.Has(m.id) || HNAll.Count < 16 {
                if !HNAll.Has(m.id) || m.seq > HNAll[m.id].seq
                    m.at := A_TickCount, HNAll[m.id] := m
            }
        }
        if A_TickCount - t > 5000
            throw Error("my own never came")
    }
    for id, m in HNAll.Clone()
        if A_TickCount - m.at > 8000
            HNAll.Delete(id)
    DllCall("PostMessage", "ptr", HNHost, "uint", 0x80D6, "ptr", HNAll.Count, "ptr", 0)
}
HNDraw() {
    global HNWas
    h := WinActive("ahk_group Roblox")
    if !HN.show || !h || !HNAll.Count {
        if HNOv.shown
            RLTOverlayHide(HNOv)
        HNWas := ""
        return
    }
    try WinGetClientPos &cx, &cy, &cw, &ch, h
    catch
        return
    list := HMOrder(HNAll), key := cx "," cy "," cw "," ch "," HN.side "," HN.top "," HN.big
    for m in list
        key .= "|" m.name "," m.hp
    if key == HNWas && HNOv.shown
        return
    HNWas := key, bmp := HMPicture(list, HN.big ? 2 : 1, &w, &hh)
    RLTOverlayDraw(HNOv, bmp, HN.side ? cx + cw - w - 12 : cx + 12, Min(cy + ch - hh - 8, cy + ch * HN.top // 100), 1), DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}
