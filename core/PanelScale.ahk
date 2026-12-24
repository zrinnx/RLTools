global PS := {win: Map(), pic: Map(), any: false, own: Map(), from: 0, held: 0, at: 0, force: PSForce()}
OnMessage(0x201, PSDown), OnMessage(0x203, PSDown), OnMessage(0x204, PSDown), OnMessage(0x232, PSMoved)

PSForce() => IsNumber(v := EnvGet("RLT_PANELSCALE")) ? Max(1, Min(3, Number(v))) : 0
PSOf(w, h) {
    k := Min(h / 1080, w / 1080)
    return k < 1.2 ? 1 : Min(3, k)
}
PSAt(x, y) {
    if PS.force
        return PS.force
    try {
        MonitorGet(MonitorUnder(x, y), &l, &t, &r, &b)
        return PSOf(r - l, b - t)
    }
    return 1
}
PSk(hwnd) => PS.win.Has(hwnd) ? PS.win[hwnd].k : PS.own.Get(hwnd, 1)
PSPic(pic) => IsObject(pic) && PS.pic.Has(pic.Hwnd) ? PSk(PS.pic[pic.Hwnd]) : 1
PSN(n, x, y) => Round(n * PSAt(x, y))

PSOn(win, pic := "", draw := "", boxes := true) {
    k := PS.force ? PS.force : 1
    if !(A_Args.Length && A_Args[1] = "--preview")
        k := PSAt(0, 0)
    PS.win[win.Hwnd] := {win: win, k: k, w: 0, h: 0, draw: draw, rgn: 0, ctl: boxes ? Map() : ""}
    RLTSquare(win.Hwnd)
    PS.any := PS.any || PSk(win.Hwnd) != 1
    if IsObject(pic)
        PS.pic[pic.Hwnd] := win.Hwnd
    win.DefineProp("Show", {call: PSShow}), win.DefineProp("Move", {call: PSMove})
}
PSSet(hwnd, k) {
    p := PS.win[hwnd]
    if p.k = k
        return false
    p.k := k, PS.any := PS.any || k != 1
    return true
}
PSShow(win, opts := "") {
    p := PS.win[win.Hwnd], now := false, x := y := ""
    if RegExMatch(opts, "i)(?:^|\s)x(-?[\d.]+)", &a) && RegExMatch(opts, "i)(?:^|\s)y(-?[\d.]+)", &b) {
        x := Round(a[1]), y := Round(b[1])
        if RLTPreviewFile = ""
            now := PSSet(win.Hwnd, PSAt(x + 20, y + 20))
    }
    if RegExMatch(opts, "i)(?:^|\s)w(\d+)", &a) && RegExMatch(opts, "i)(?:^|\s)h(\d+)", &b) {
        p.w := Integer(a[1]), p.h := Integer(b[1])
        if p.k != 1 {
            w := Round(p.w * p.k), h := Round(p.h * p.k), opts := RegExReplace(opts, "i)(^|\s)[wh]\d+", "$1") " w" w " h" h
            if x != "" && PSOnScreen(x, y) {
                try {
                    MonitorGetWorkArea(MonitorUnder(x + 20, y + 20), &l, &t, &r, &b)
                    opts := RegExReplace(opts, "i)(^|\s)[xy]-?[\d.]+", "$1") " x" Max(l, Min(x, r - w)) " y" Max(t, Min(y, b - h))
                }
            }
        }
    }
    PSBoxes(p)
    Gui.Prototype.Show.Call(win, opts)
    if now
        PSAgain(p)
}
PSOnScreen(x, y) {
    MonitorGet MonitorUnder(x, y), &l, &t, &r, &b
    return x >= l && x < r && y >= t && y < b
}
PSMove(win, x?, y?, w?, h?) {
    p := PS.win[win.Hwnd]
    if IsSet(w)
        p.w := w, w := Round(w * p.k)
    if IsSet(h)
        p.h := h, h := Round(h * p.k)
    Gui.Prototype.Move.Call(win, x?, y?, w?, h?)
}
PSAgain(p) {
    if p.rgn
        PSRgnPut(p)
    if IsObject(p.draw)
        SetTimer p.draw, -1
}
PSMoved(wParam, lParam, msg, hwnd) {
    if PS.win.Has(hwnd)
        SetTimer PSRefit.Bind(hwnd), -1
}
PSRefit(hwnd) {
    p := PS.win[hwnd]
    try {
        WinGetPos &x, &y, , , "ahk_id " hwnd
        if !p.w || !PSSet(hwnd, PSAt(x + 20, y + 20))
            return
        PSBoxes(p), Gui.Prototype.Move.Call(p.win, , , Round(p.w * p.k), Round(p.h * p.k)), PSAgain(p)
    }
}

PSRgn(hwnd, rgn) {
    if !PS.win.Has(hwnd) {
        k := PSk(hwnd), DllCall("SetWindowRgn", "ptr", hwnd, "ptr", k = 1 ? rgn : PSRgnAt(rgn, k), "int", 1)
        return k = 1 ? 0 : DllCall("DeleteObject", "ptr", rgn)
    }
    p := PS.win[hwnd]
    if p.rgn
        DllCall("DeleteObject", "ptr", p.rgn)
    p.rgn := rgn, PSRgnPut(p)
}
PSRgnPut(p) => DllCall("SetWindowRgn", "ptr", p.win.Hwnd, "ptr", PSRgnAt(p.rgn, p.k), "int", 1)
PSRgnAt(rgn, k) {
    n := DllCall("GetRegionData", "ptr", rgn, "uint", 0, "ptr", 0, "uint"), b := Buffer(n, 0), DllCall("GetRegionData", "ptr", rgn, "uint", n, "ptr", b)
    m := Buffer(24, 0), NumPut("float", k, "float", 0, "float", 0, "float", k, m)
    return DllCall("ExtCreateRegion", "ptr", k = 1 ? 0 : m, "uint", n, "ptr", b, "ptr")
}

PSBoxes(p) {
    if !IsObject(p.ctl)
        return
    for h, c in p.win {
        if c.Type = "Pic"
            continue
        if !p.ctl.Has(h) {
            if p.k = 1
                continue
            c.GetPos(&x, &y, &w, &ht), f := Buffer(92, 0)
            DllCall("GetObjectW", "ptr", SendMessage(0x31, 0, 0, c), "int", 92, "ptr", f)
            p.ctl[h] := {x: x, y: y, w: w, h: ht, f: f, font: 0, k: 1}
        }
        o := p.ctl[h]
        if o.k = p.k && !o.font
            continue
        c.Move(Round(o.x * p.k), Round(o.y * p.k), Round((o.x + o.w) * p.k) - Round(o.x * p.k), Round((o.y + o.h) * p.k) - Round(o.y * p.k))
        f := Buffer(92), DllCall("RtlMoveMemory", "ptr", f, "ptr", o.f, "uptr", 92), NumPut("int", Round(NumGet(f, 0, "int") * p.k), f)
        old := o.font, o.font := DllCall("CreateFontIndirectW", "ptr", f, "ptr"), o.k := p.k
        SendMessage 0x30, o.font, 1, c
        if old
            DllCall("DeleteObject", "ptr", old)
    }
}

PSCtl(win, c, x, y, w, h) {
    k := PSk(win.Hwnd), p := PS.win[win.Hwnd], PSBoxes(p)
    if IsObject(p.ctl) && p.ctl.Has(c.Hwnd)
        o := p.ctl[c.Hwnd], o.x := x, o.y := y, o.w := w, o.h := h
    c.Move(Round(x * k), Round(y * k), Round(w * k), Round(h * k))
}
PSCtlH(pic, c) => (c.GetPos(, , , &h), Round(h / PSPic(pic)))

PSKeepOn(&x, &y, w, h) {
    try {
        MonitorGetWorkArea(MonitorUnder(x, y), &l, &t, &r, &b)
        x := Max(l, Min(x, r - PSN(w, x, y))), y := Max(t, Min(y, b - PSN(h, x, y)))
    }
}

PSDown(wParam, lParam, msg, hwnd) {
    if !PS.any
        return
    PS.held := DllCall("GetAncestor", "ptr", hwnd, "uint", 2, "ptr")
    if IsSet(RLTDrop) && PS.held != RLTDrop.Hwnd
        PS.from := PS.held
    PS.at := A_TickCount
}
PSMouse(&x?, &y?, &win?) {
    MouseGetPos &x, &y, &win
    if PS.any && PS.win.Has(h := PS.held && GetKeyState("LButton", "P") ? PS.held : win)
        PSIn(h, &x, &y)
}
PSIn(hwnd, &x, &y) {
    k := PSk(hwnd), rc := Buffer(16, 0)
    if k != 1 && DllCall("GetWindowRect", "ptr", hwnd, "ptr", rc)
        l := NumGet(rc, 0, "int"), t := NumGet(rc, 4, "int"), x := l + Floor((x - l) / k), y := t + Floor((y - t) / k)
}
PSReal(&x, &y) {
    if !PS.any || !PS.from || (k := PSk(PS.from)) = 1 || A_TickCount - PS.at > 3000 || !IsNumber(x) || !IsNumber(y)
        return
    rc := Buffer(16, 0), DllCall("GetWindowRect", "ptr", PS.from, "ptr", rc), l := NumGet(rc, 0, "int"), t := NumGet(rc, 4, "int")
    x := Round(l + (x - l) * k), y := Round(t + (y - t) * k)
}
PSMsg(fn) {
    return Say
    Say(wParam, lParam, msg, hwnd) => fn(wParam, PS.any ? PSL(lParam, msg, hwnd) : lParam, msg, hwnd)
}
PSL(lParam, msg, hwnd) {
    root := DllCall("GetAncestor", "ptr", hwnd, "uint", 2, "ptr"), k := PSk(root)
    if k = 1
        return lParam
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    if msg = 0x20A
        PSIn(root, &x, &y)
    else
        x := Floor(x / k), y := Floor(y / k)
    return (y & 0xFFFF) << 16 | x & 0xFFFF
}
