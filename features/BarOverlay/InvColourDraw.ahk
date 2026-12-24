global IV := {win: "", on: false, inks: "", colours: "-", out: "", last: "", lastAt: 0, box: "", holdTill: 0, guessTill: 0, seen: 0, dc: 0, bits: 0, size: "", ver: -1, sink: 0, hook: ""}

IVLoop() {
    static busy := false
    if busy
        return
    busy := true
    try {
        while BLNow.on && BLNow.live.Length {
            IVTick(BLNow)
            Sleep A_TickCount < Max(IV.guessTill, IV.holdTill) ? 1 : 4
        }
        IVShow(false)
    } finally
        busy := false
}
IVFrameNo() => (v := EYView()) ? NumGet(v, 48, "int") : 0

IVTick(now) {
    if !WinActive("ahk_group Roblox") && !IV.on
        return
    n := IVFrameNo()
    if n && n = IV.seen && IV.ver = BLVer && A_TickCount - IV.lastAt < 60
        return
    IV.seen := n, IV.lastAt := A_TickCount
    if now.cw < 400 || now.ch < 300
        return IVShow(false)
    if !IV.on && A_TickCount >= IV.guessTill {
        f := RLTInvFrameBox(now.cx, now.cy, now.cw, now.ch)
        if !RLTInvFrameIn(IVGrab(f.x, f.y, f.w, f.h))
            return (IV.holdTill := 0, 0)
    }
    if A_TickCount < IV.holdTill
        return
    b := IVBox(now.cx, now.cy, now.cw, now.ch), text := now.live[1].grad
    if text != IV.colours || !IsObject(IV.box) || IV.box.w != b.w || IV.box.h != b.h
        IV.colours := text, IV.inks := IVInks(text, b.w, b.h), IV.out := "", IV.last := ""
    IV.box := b
    if !IsObject(IV.inks)
        return IVShow(false)
    r := IVLook(IVGrab(b.x, b.y, b.w, b.h), IV.inks, IVPlain() ? 0xFF000000 | RLTKey : 0, "", IV.out)
    if !r.open {
        if A_TickCount >= IV.guessTill
            IVShow(false)
        return
    }
    IV.guessTill := 0
    if !(IsObject(IV.last) && IV.ver = BLVer && IV.last.Size = r.out.Size && DllCall("ntdll\RtlCompareMemory", "ptr", r.out, "ptr", IV.last, "uptr", r.out.Size, "uptr") = r.out.Size)
        IVPresent(r.out, b), IV.out := IV.last, IV.last := r.out, IV.ver := BLVer
    else
        IV.out := r.out
    IVShow(true)
}
IVGrab(x, y, w, h) => RLTGrabWindow("ahk_group Roblox", x, y, w, h)
IVPlain() => (IVWindow(), IV.win.HasOwnProp("pic"))
IVWindow() {
    if IsObject(IV.win) && IV.win.rec = BLNow.rec
        return
    if !IsObject(IV.win)
        IV.win := RLTOverlayNew(false)
    w := IV.win, w.rec := BLNow.rec, w.alpha := IV.on ? 255 : 0, IV.last := ""
    if BLNow.rec
        DllCall("SetWindowDisplayAffinity", "ptr", w.hwnd, "uint", 0)
    else
        RLTExclude(w)
}
IVPresent(out, b) {
    IVWindow(), w := IV.win
    if IV.size != b.w "x" b.h {
        if IV.dc
            DllCall("DeleteObject", "ptr", DllCall("SelectObject", "ptr", IV.dc, "ptr", IV.old, "ptr")), DllCall("DeleteDC", "ptr", IV.dc)
        bi := Buffer(40, 0), NumPut("uint", 40, "int", b.w, "int", -b.h, "ushort", 1, "ushort", 32, bi), bits := 0
        IV.dc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr")
        IV.old := DllCall("SelectObject", "ptr", IV.dc, "ptr", DllCall("CreateDIBSection", "ptr", IV.dc, "ptr", bi, "uint", 0, "ptr*", &bits, "ptr", 0, "uint", 0, "ptr"), "ptr")
        IV.bits := bits, IV.size := b.w "x" b.h
    }
    DllCall("RtlMoveMemory", "ptr", IV.bits, "ptr", out, "uptr", out.Size)
    if !w.shown
        w.gui.Show("NA x" b.x " y" b.y " w" b.w " h" b.h), w.shown := true, IV.sink := 0
    sdc := DllCall("GetDC", "ptr", 0, "ptr")
    if w.HasOwnProp("pic") {
        if w.x != b.x || w.y != b.y || w.w != b.w || w.h != b.h
            DllCall("SetWindowPos", "ptr", w.hwnd, "ptr", 0, "int", b.x, "int", b.y, "int", b.w, "int", b.h, "uint", 0x14), w.pic.Move(0, 0, b.w, b.h)
        cdc := DllCall("CreateCompatibleDC", "ptr", sdc, "ptr"), ddb := DllCall("CreateCompatibleBitmap", "ptr", sdc, "int", b.w, "int", b.h, "ptr")
        ob := DllCall("SelectObject", "ptr", cdc, "ptr", ddb, "ptr")
        DllCall("BitBlt", "ptr", cdc, "int", 0, "int", 0, "int", b.w, "int", b.h, "ptr", IV.dc, "int", 0, "int", 0, "uint", 0xCC0020)
        DllCall("SelectObject", "ptr", cdc, "ptr", ob), DllCall("DeleteDC", "ptr", cdc)
        old := DllCall("SendMessage", "ptr", w.pic.Hwnd, "uint", 0x172, "ptr", 0, "ptr", ddb, "ptr")
        if old
            DllCall("DeleteObject", "ptr", old)
        if w.bmp && w.bmp != old
            DllCall("DeleteObject", "ptr", w.bmp)
        w.bmp := ddb, DllCall("RedrawWindow", "ptr", w.pic.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x101)
    } else {
        pt := Buffer(8), sz := Buffer(8), from := Buffer(8, 0), NumPut("int", b.x, "int", b.y, pt), NumPut("int", b.w, "int", b.h, sz)
        DllCall("UpdateLayeredWindow", "ptr", w.hwnd, "ptr", sdc, "ptr", pt, "ptr", sz, "ptr", IV.dc, "ptr", from, "uint", 0, "uint*", 0x01000000 | (RLTOverlayAlphaOf(w) << 16), "uint", 2)
    }
    DllCall("ReleaseDC", "ptr", 0, "ptr", sdc)
    w.x := b.x, w.y := b.y, w.w := b.w, w.h := b.h
}
IVShow(on) {
    if on && A_TickCount >= IV.sink
        IV.sink := A_TickCount + 500, IVSink()
    if !IsObject(IV.win) || on = IV.on || on && !IV.win.shown
        return
    IV.on := on, IV.win.alpha := on ? 255 : 0, RLTOverlayReblend(IV.win)
    DllCall("PostMessage", "ptr", BLHost, "uint", 0x8025, "ptr", on, "ptr", 0)
}
IVSink() {
    h := IV.win.hwnd, low := 0
    while h := DllCall("GetWindow", "ptr", h, "uint", 2, "ptr") {
        if !(DllCall("GetWindowLongPtr", "ptr", h, "int", -20, "ptr") & 8)
            break
        if DllCall("IsWindowVisible", "ptr", h)
            low := h
    }
    if low
        DllCall("SetWindowPos", "ptr", IV.win.hwnd, "ptr", low, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
}
IVKeyHook() {
    IV.hook := InputHook("V L0"), IV.hook.KeyOpt("{vkC0}", "N"), IV.hook.OnKeyDown := IVKey, IV.hook.Start()
}
IVKey(ih, vk, sc) {
    static at := 0
    if A_TickCount - at < 40 || !BLNow.on || BLNow.typing || !BLNow.live.Length || !WinActive("ahk_group Roblox")
        return at := A_TickCount
    at := A_TickCount
    if IV.on
        return (IV.holdTill := A_TickCount + 150, IV.guessTill := 0, IVShow(false))
    b := IVBox(BLNow.cx, BLNow.cy, BLNow.cw, BLNow.ch), w := IV.win
    if IsObject(IV.last) && IsObject(w) && w.shown && IV.ver = BLVer && w.x = b.x && w.y = b.y && w.w = b.w && w.h = b.h
        IV.holdTill := 0, IV.guessTill := A_TickCount + 160, IVShow(true)
}
