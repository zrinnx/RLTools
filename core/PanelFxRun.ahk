#Requires AutoHotkey v2.0
#SingleInstance Off
#Include %A_LineFile%\..\OneOnly.ahk
#NoTrayIcon
#DllLoad gdiplus.dll
#DllLoad d3d11.dll
#DllLoad dcomp.dll
#DllLoad dwmapi.dll
#DllLoad combase.dll
#Include %A_LineFile%\..\TiltLogic.ahk
#Include %A_LineFile%\..\HideAll.ahk
#Include %A_LineFile%\..\LiveCapture.ahk
OnError((*) => ExitApp(4))

global FXHost := A_Args.Length ? Integer(A_Args[1]) : 0, FXAmt := TLAmts[A_Args.Length > 1 ? Max(1, Min(4, Integer(A_Args[2]) + 1)) : 2]
global FXMargin := 56, FXPanels := Map(), FXDev := 0, FXCtx := 0, FXDc := 0, FXGloss := 0
global FXStill := 0
global FXFreq := 0, FXLast := 0, FXProbe := ""
if !DllCall("IsWindow", "ptr", FXHost)
    ExitApp
DllCall("QueryPerformanceFrequency", "int64*", &FXFreq)
FXGdi()
FXStart()
OnMessage(0x8073, (*) => ExitApp())
OnMessage(0x8075, FXPicture)
OnMessage(0x8077, (w, *) => (FXSetAmt(w), 0))
OnMessage(0x807C, FXLeaveOut)
OnMessage(0x807D, FXFlat), OnMessage(0x8079, FXEdge), OnMessage(0x807A, FXEdge), OnMessage(0x807B, FXEdge)
OnMessage(0x4A, FXLiveSet)
OnExit((*) => (FXEnd(), 0))
DllCall("PostMessage", "ptr", FXHost, "uint", 0x8076, "ptr", 0, "ptr", A_ScriptHwnd)
SetTimer FXLoop, -1

FXSetAmt(n) {
    global FXAmt := TLAmts[Max(1, Min(4, n + 1))]
}
FXGdi() {
    si := Buffer(24, 0), NumPut("uint", 1, si), t := 0
    DllCall("gdiplus\GdiplusStartup", "ptr*", &t, "ptr", si, "ptr", 0)
}
FXIID(s) {
    b := Buffer(16)
    DllCall("ole32\CLSIDFromString", "wstr", s, "ptr", b)
    return b
}

FXStart() {
    global FXDev, FXCtx, FXDc, FXGloss
    for driver in [1, 5] {
        d := 0, c := 0, fl := 0
        if !DllCall("d3d11\D3D11CreateDevice", "ptr", 0, "int", driver, "ptr", 0, "uint", 0x20, "ptr", 0, "uint", 0, "uint", 7, "ptr*", &d, "uint*", &fl, "ptr*", &c, "int") {
            FXDev := d, FXCtx := c
            break
        }
    }
    if !FXDev
        ExitApp 5
    dx := 0, dc := 0
    ComCall(0, FXDev, "ptr", FXIID("{54ec77fa-1377-44e6-8c32-88fd5f44c84c}"), "ptr*", &dx)
    if DllCall("dcomp\DCompositionCreateDevice", "ptr", dx, "ptr", FXIID("{C37EA93A-E7AA-450D-B16F-9746CB0407F3}"), "ptr*", &dc, "int")
        ExitApp 6
    ObjRelease(dx), FXDc := dc, FXGloss := FXGlow()
}
FXVisual() {
    v := 0
    ComCall(7, FXDc, "ptr*", &v)
    return v
}
FXPut(v, sx, sy, x, y) {
    m := Buffer(24, 0)
    NumPut("float", sx, "float", 0, "float", 0, "float", sy, "float", x, "float", y, m)
    ComCall(8, v, "ptr", m)
}
FXSurface(w, h) {
    s := 0
    ComCall(8, FXDc, "uint", w, "uint", h, "uint", 87, "uint", 1, "ptr*", &s)
    return s
}
FXUpload(s, bits, stride, w, h, y0 := 0) {
    tex := 0, at := Buffer(8, 0), box := Buffer(24, 0), rc := Buffer(16, 0)
    NumPut("int", 0, "int", y0, "int", w, "int", y0 + h, rc)
    ComCall(3, s, "ptr", rc, "ptr", FXIID("{6f15aaf2-d208-4e89-9ab4-489535d34f9c}"), "ptr*", &tex, "ptr", at)
    x := NumGet(at, 0, "int"), y := NumGet(at, 4, "int")
    NumPut("uint", x, "uint", y, "uint", 0, "uint", x + w, "uint", y + h, "uint", 1, box)
    ComCall(48, FXCtx, "ptr", tex, "uint", 0, "ptr", box, "ptr", bits, "uint", stride, "uint", 0, "int")
    ObjRelease(tex)
    ComCall(4, s)
}
FXGlow() {
    n := 64, b := Buffer(n * n * 4, 0)
    loop n {
        y := A_Index - 1
        loop n {
            x := A_Index - 1, r := Sqrt((x - 31.5) ** 2 + (y - 31.5) ** 2) / 32
            if r < 1
                a := (1 - r * r) ** 2 * 34, NumPut("uint", Round(a) << 24 | Round(a) << 16 | Round(a * 0.93) << 8 | Round(a * 0.78), b, (y * n + x) * 4)
        }
    }
    s := FXSurface(n, n), FXUpload(s, b, n * 4, n, n)
    return s
}
FXShade(w, h, rects) {
    sw := (w + 64) // 8 + 1, sh := (h + 64) // 8 + 1, b := Buffer(sw * sh * 4, 0)
    loop sh {
        y := A_Index * 8 - 36
        loop sw {
            x := A_Index * 8 - 36, d := 1
            for r in rects
                dx := Max(r[1] + 12 - x, x - (r[1] + r[3] - 12), 0), dy := Max(r[2] + 12 - y, y - (r[2] + r[4] - 12), 0), d := Min(d, Sqrt(dx * dx + dy * dy) / 42)
            if d < 1
                NumPut("uint", Round((1 - d) ** 2 * 130) << 24, b, ((A_Index - 1) + (y + 28) // 8 * sw) * 4)
        }
    }
    s := FXSurface(sw, sh), FXUpload(s, b, sw * 4, sw, sh)
    return s
}

FXPanel(hwnd) {
    if !FXPanels.Has(hwnd)
        FXPanels[hwnd] := {hwnd: hwnd, n: 0, map: 0, view: 0, dirty: false, w: 0, h: 0, k: 1.0, shown: false, told: false, tilt: TLNew(), gui: 0
            , target: 0, root: 0, shadow: 0, shade: 0, pic: 0, surf: 0, light: 0, lamp: 0, m3: 0, was: 0, x: "", y: ""
            , pins: 0, dx: 0, dy: 0, shut: 0, tab: "", body: "", shape: false, posed: false, lean: 1.0, flat: false
            , live: 0, tiles: Map(), want: Map(), clip: ""}
    return FXPanels[hwnd]
}
FXLeaveOut(on, *) {
    for hwnd, p in FXPanels
        if p.gui
            DllCall("SetWindowDisplayAffinity", "ptr", p.gui.Hwnd, "uint", on ? 0x11 : 0)
    return 1
}
FXEdge(wParam, lParam, msg, *) {
    p := FXPanel(wParam), v := TLOpen(lParam)
    if msg = 0x8079 {
        if v[1] != p.pins
            p.x := ""
        p.pins := v[1], p.dx := v[2], p.dy := v[3], p.shut := v[4]
    } else if msg = 0x807A
        p.tab := v, p.shape := true
    else
        p.body := v, p.shape := true
    p.posed := true
    return 0
}
FXPicture(wParam, lParam, *) {
    p := FXPanel(wParam)
    if lParam && lParam != p.n {
        FXUnmap(p)
        p.map := DllCall("OpenFileMapping", "uint", 4, "int", 0, "str", "Local\RLTFx_" wParam "_" lParam, "ptr")
        p.view := p.map ? DllCall("MapViewOfFile", "ptr", p.map, "uint", 4, "uint", 0, "uint", 0, "uptr", 0, "ptr") : 0
        p.n := p.view ? lParam : 0
    }
    p.dirty := p.view != 0
    return 0
}
FXFlat(wParam, lParam, *) {
    p := FXPanel(wParam), w := lParam & 0xFFFF, h := lParam >> 16 & 0xFFFF
    if !p.gui
        FXMake(p), ComCall(11, p.shadow, "int", 0)
    if w != p.w || h != p.h
        p.w := w, p.h := h, p.shape := true, p.x := ""
    p.flat := true
    return 0
}
FXRing(w, h) {
    sw := (w + 112) // 4, sh := (h + 112) // 4, b := Buffer(sw * sh * 4, 0)
    loop sh {
        y := A_Index * 4 - 58, dy := Max(12 - y, y - (h - 12), 0), mid := y > -2 && y < h, row := (A_Index - 1) * sw - 1, x := 1
        while x <= sw {
            if mid && x = 15
                x := 15 + w // 4
            px := x * 4 - 58, dx := Max(12 - px, px - (w - 12), 0)
            if !(mid && px > -2 && px < w) && (d := Sqrt(dx * dx + dy * dy) / 42) < 1
                NumPut("uint", Round((1 - d) ** 2 * 130) << 24, b, (row + x) * 4)
            x += 1
        }
    }
    s := FXSurface(sw, sh), FXUpload(s, b, sw * 4, sw, sh)
    return s
}
FXUnmap(p) {
    if p.view
        DllCall("UnmapViewOfFile", "ptr", p.view)
    if p.map
        DllCall("CloseHandle", "ptr", p.map)
    p.view := 0, p.map := 0, p.n := 0
}
FXMake(p) {
    p.gui := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x8280020", "RLTools animation")
    DllCall("SetLayeredWindowAttributes", "ptr", p.gui.Hwnd, "uint", 0, "uchar", 255, "uint", 2)
    DllCall("dwmapi\DwmSetWindowAttribute", "ptr", p.gui.Hwnd, "uint", 33, "int*", 1, "uint", 4, "int")
    t := 0, m := 0
    ComCall(6, FXDc, "ptr", p.gui.Hwnd, "int", 1, "ptr*", &t), p.target := t
    p.root := FXVisual(), p.shadow := FXVisual(), p.pic := FXVisual(), p.light := FXVisual(), p.lamp := FXVisual()
    ComCall(21, FXDc, "ptr*", &m), p.m3 := m
    ComCall(10, p.root, "ptr", p.m3)
    ComCall(11, p.root, "int", 1), ComCall(12, p.root, "int", 0)
    ComCall(16, p.root, "ptr", p.shadow, "int", 1, "ptr", 0)
    ComCall(16, p.root, "ptr", p.pic, "int", 1, "ptr", p.shadow)
    ComCall(16, p.root, "ptr", p.light, "int", 1, "ptr", p.pic)
    p.live := FXVisual(), ComCall(16, p.root, "ptr", p.live, "int", 1, "ptr", p.shadow)
    ComCall(16, p.light, "ptr", p.lamp, "int", 1, "ptr", 0)
    ComCall(15, p.lamp, "ptr", FXGloss)
    ComCall(3, p.target, "ptr", p.root)
}
FXDraw(p) {
    w2 := NumGet(p.view, 0, "int"), h2 := NumGet(p.view, 4, "int"), k := NumGet(p.view, 12, "int") / 10000, w := Round(w2 / 2 * k), h := Round(h2 / 2 * k)
    if NumGet(p.view, 8, "int") || w < 16 || h < 16 || w > 8000 || h > 8000
        return false
    if !p.gui
        FXMake(p)
    p.dirty := false
    top := 0, bot := h2 - 1, src := p.view + 16, row := w2 * 4
    if w != p.w || h != p.h || k != p.k {
        FXFree(p, "surf"), FXFree(p, "shade")
        p.w := w, p.h := h, p.k := k, p.surf := FXSurface(w2, h2), p.x := "", p.was := Buffer(w2 * h2 * 4), p.shape := true
        ComCall(15, p.pic, "ptr", p.surf)
    } else {
        while top < h2 && DllCall("ntdll\RtlCompareMemory", "ptr", src + top * row, "ptr", p.was.Ptr + top * row, "uptr", row, "uptr") = row
            top += 1
        if top = h2
            return false
        while bot > top && DllCall("ntdll\RtlCompareMemory", "ptr", src + bot * row, "ptr", p.was.Ptr + bot * row, "uptr", row, "uptr") = row
            bot -= 1
    }
    n := bot - top + 1
    DllCall("RtlMoveMemory", "ptr", p.was.Ptr + top * row, "ptr", src + top * row, "uptr", n * row)
    FXUpload(p.surf, p.was.Ptr + top * row, row, w2, n, top)
    return true
}
FXFree(p, k) {
    if p.%k%
        ObjRelease(p.%k%)
    p.%k% := 0
}
FXShape(p) {
    rects := [], lit := [0, 0, p.w, p.h], p.shape := false
    if IsObject(p.tab) {
        rects.Push(lit := p.tab)
        if IsObject(p.body) && p.body[3]
            rects.Push(lit := p.body)
    } else
        rects.Push(lit)
    FXFree(p, "shade"), p.shade := p.flat ? FXRing(p.w, p.h) : FXShade(p.w, p.h, rects), ComCall(15, p.shadow, "ptr", p.shade)
    clip := Buffer(16), NumPut("float", lit[1] + 2, "float", lit[2] + 2, "float", lit[1] + lit[3] - 2, "float", lit[2] + lit[4] - 2, clip)
    ComCall(14, p.light, "ptr", clip)
}
FXRoom(p) => {x: p.pins & 1 ? 0 : FXMargin, y: p.pins & 2 ? 0 : FXMargin, r: p.pins & 4 ? 0 : FXMargin, b: p.pins & 8 ? 0 : FXMargin}
FXPose(p) {
    o := FXRoom(p), t := p.tilt, m := Buffer(64, 0), x := o.x + p.dx, y := o.y + p.dy, p.posed := false
    c := TLCoef({a: t.a, b: t.b, mx: t.mx + o.x, my: t.my + o.y}, 0, 0, o.x + (p.pins & 1 ? 0 : p.pins & 4 ? p.w : p.w / 2), o.y + (p.pins & 2 ? 0 : p.pins & 8 ? p.h : p.h / 2))
    for i, v in c
        c[i] := v * 2
    NumPut("float", c[1], "float", c[4], "float", 0, "float", c[7], "float", c[2], "float", c[5], "float", 0, "float", c[8]
        , "float", 0, "float", 0, "float", 2, "float", 0, "float", c[3], "float", c[6], "float", 0, "float", c[9], m)
    ComCall(3, p.m3, "ptr", m)
    FXPut(p.pic, 0.5 * p.k, 0.5 * p.k, x, y), FXPut(p.light, 1, 1, x, y), p.live ? FXPut(p.live, 0.5 * p.k, 0.5 * p.k, x, y) : 0
    FXPut(p.lamp, 7 * t.gl + 0.001, 7 * t.gl + 0.001, t.gx - p.dx - 224 * t.gl, t.gy - p.dy - 224 * t.gl)
    if p.flat
        return FXPut(p.shadow, 4, 4, x - 56, y - 56)
    FXPut(p.shadow, 8, 8, x - 32 - t.a / p.lean * 130, y - 28 - t.b / p.lean * 130)
}
FXStep(p, mx, my, inside, dt) {
    box := p.shut && IsObject(p.tab) ? {x: p.tab[1] + p.dx, y: p.tab[2] + p.dy, w: p.tab[3], h: p.tab[4]} : ""
    lean := IsObject(box) ? 1040 / Max(box.w, box.h) : 1.0
    if lean != p.lean
        p.tilt.a *= lean / p.lean, p.tilt.b *= lean / p.lean, p.lean := lean
    return TLStep(p.tilt, mx, my, inside, dt, p.w, p.h, p.flat ? 0 : FXAmt * lean, box)
}

FXLoop() {
    loop {
        if !DllCall("IsWindow", "ptr", FXHost)
            ExitApp
        Critical
        any := FXFrame()
        Critical "Off"
        if any && FXNow() < FXStill
            DllCall("dwmapi\DwmFlush")
        else if any
            Sleep 25
        else
            Sleep 50
        Sleep -1
    }
}
FXNow() {
    c := 0
    DllCall("QueryPerformanceCounter", "int64*", &c)
    return c / FXFreq
}
FXFrame() {
    global FXLast, FXStill
    now := FXNow(), dt := FXLast ? now - FXLast : 0.016, FXLast := now, any := false, commit := false, under := 0, pt := Buffer(8, 0)
    for hwnd, p in FXPanels.Clone() {
        if !DllCall("IsWindow", "ptr", hwnd) {
            FXDrop(p), FXPanels.Delete(hwnd), commit := true
            continue
        }
        if !DllCall("IsWindowVisible", "ptr", hwnd) {
            if p.shown
                p.gui.Hide(), p.shown := false, p.tilt := TLNew()
            if p.tiles.Count
                FXTilesOff(p), commit := true
            continue
        }
        if !p.view && !p.flat {
            if p.shown
                p.gui.Hide(), p.shown := false
            if p.told
                p.told := 0, DllCall("PostMessage", "ptr", FXHost, "uint", 0x8076, "ptr", hwnd, "ptr", 2)
            continue
        }
        any := true
        if p.dirty && FXDraw(p)
            commit := true
        if p.gui && (p.want.Count || p.tiles.Count) && FXTiles(p)
            commit := true, FXStill := now + 0.3
        if !p.w
            continue
        if p.shape
            FXShape(p), p.posed := true
        if !under {
            if IsObject(FXProbe)
                NumPut("int", FXProbe.x, "int", FXProbe.y, pt)
            else
                DllCall("GetCursorPos", "ptr", pt)
            under := DllCall("GetAncestor", "ptr", DllCall("WindowFromPoint", "int64", NumGet(pt, 0, "int64"), "ptr"), "uint", 2, "ptr") || 1
        }
        rc := Buffer(16, 0), DllCall("GetWindowRect", "ptr", hwnd, "ptr", rc)
        x := NumGet(rc, 0, "int"), y := NumGet(rc, 4, "int")
        if FXStep(p, NumGet(pt, 0, "int") - x, NumGet(pt, 4, "int") - y, under = hwnd, dt) || !p.shown || p.posed || p.x = ""
            FXPose(p), commit := true
        if under = hwnd || x != p.x || y != p.y
            FXStill := now + 0.3
        above := DllCall("GetWindow", "ptr", hwnd, "uint", 3, "ptr")
        if !p.shown || x != p.x || y != p.y || above != p.gui.Hwnd {
            if commit && !p.shown
                ComCall(3, FXDc)
            o := FXRoom(p)
            DllCall("SetWindowPos", "ptr", p.gui.Hwnd, "ptr", above = p.gui.Hwnd ? 0 : above ? above : -1, "int", x - o.x, "int", y - o.y
                , "int", p.w + o.x + o.r, "int", p.h + o.y + o.b, "uint", 0x250 | (above = p.gui.Hwnd ? 4 : 0))
            p.x := x, p.y := y, p.shown := true
        }
        if p.flat
            continue
        if !p.told
            p.told := 1
        else if p.told = 1
            p.told := 2, DllCall("PostMessage", "ptr", FXHost, "uint", 0x8076, "ptr", hwnd, "ptr", 1)
    }
    if commit
        ComCall(3, FXDc), FXStill := now + 0.3
    return any
}
FXLiveSet(wParam, lParam, *) {
    if NumGet(lParam, "ptr") != 0x4C56
        return 0
    f := StrSplit(StrGet(NumGet(lParam, 2 * A_PtrSize, "ptr"), "UTF-16"), "|")
    if f.Length < 2 || !IsInteger(f[1])
        return 0
    p := FXPanel(Integer(f[1])), p.want := Map(), c := StrSplit(f[2], ",")
    p.clip := c.Length = 4 ? c : ""
    loop f.Length - 2
        if (t := StrSplit(f[A_Index + 2], ",")).Length = 4
            p.want[Integer(t[1])] := {x: Number(t[2]), y: Number(t[3]), s: Number(t[4])}
    return 1
}
FXTiles(p) {
    static fails := Map()
    new := false
    for h, t in p.tiles.Clone()
        if !p.want.Has(h) || !DllCall("IsWindow", "ptr", h)
            FXTileOff(p, h), new := true
    for h, w in p.want {
        if !p.tiles.Has(h) {
            if A_TickCount - fails.Get(h, -9999) < 5000 || !LCInit(FXDev, FXCtx)
                continue
            if !IsObject(c := LCStart(h)) {
                fails[h] := A_TickCount, DllCall("PostMessage", "ptr", FXHost, "uint", 0x80E2, "ptr", h, "ptr", 0)
                continue
            }
            v := FXVisual(), ComCall(16, p.live, "ptr", v, "int", 1, "ptr", 0)
            p.tiles[h] := {c: c, vis: v, surf: 0, q: 0, said: false, seen: A_TickCount}
        }
        t := p.tiles[h]
        if !IsObject(fr := LCFrame(t.c)) {
            if A_TickCount - t.seen > 3000 && t.said
                t.said := false, DllCall("PostMessage", "ptr", FXHost, "uint", 0x80E2, "ptr", h, "ptr", 0)
            continue
        }
        if IsObject(cr := LCCrop(h, fr.w, fr.h)) {
            if cr.q != t.q {
                if t.surf
                    ObjRelease(t.surf)
                t.surf := FXSurface(cr.q, cr.q), t.q := cr.q, ComCall(15, t.vis, "ptr", t.surf)
            }
            tex := 0, at := Buffer(8, 0), rc := Buffer(16, 0), box := Buffer(24, 0)
            NumPut("int", 0, "int", 0, "int", t.q, "int", t.q, rc)
            if !ComCall(3, t.surf, "ptr", rc, "ptr", LCIID("{6f15aaf2-d208-4e89-9ab4-489535d34f9c}"), "ptr*", &tex, "ptr", at, "int") {
                NumPut("uint", cr.x, "uint", cr.y, "uint", 0, "uint", cr.x + t.q, "uint", cr.y + t.q, "uint", 1, box)
                ComCall(46, FXCtx, "ptr", tex, "uint", 0, "uint", NumGet(at, 0, "int"), "uint", NumGet(at, 4, "int"), "uint", 0, "ptr", fr.tex, "uint", 0, "ptr", box, "int")
                ObjRelease(tex), ComCall(4, t.surf, "int")
                FXPut(t.vis, 2 * w.s / t.q, 2 * w.s / t.q, 2 * w.x, 2 * w.y), new := true, t.seen := A_TickCount
                if !t.said
                    t.said := true, DllCall("PostMessage", "ptr", FXHost, "uint", 0x80E2, "ptr", h, "ptr", 1)
            }
        }
        LCDone(fr)
    }
    if new && IsObject(p.clip) {
        cl := Buffer(16), NumPut("float", 2 * p.clip[1], "float", 2 * p.clip[2], "float", 2 * (p.clip[1] + p.clip[3]), "float", 2 * (p.clip[2] + p.clip[4]), cl)
        ComCall(14, p.live, "ptr", cl, "int")
    }
    return new
}
FXTileOff(p, h) {
    t := p.tiles[h], p.tiles.Delete(h)
    LCStop(t.c), ComCall(17, p.live, "ptr", t.vis, "int"), ObjRelease(t.vis)
    if t.surf
        ObjRelease(t.surf)
    if t.said
        DllCall("PostMessage", "ptr", FXHost, "uint", 0x80E2, "ptr", h, "ptr", 0)
}
FXTilesOff(p) {
    for h in p.tiles.Clone()
        FXTileOff(p, h)
}
FXDrop(p) {
    FXTilesOff(p), FXFree(p, "live")
    FXUnmap(p)
    for k in ["surf", "shade", "lamp", "light", "pic", "shadow", "root", "m3", "target"]
        FXFree(p, k)
    if p.gui
        p.gui.Destroy(), p.gui := 0
}
FXEnd() {
    for hwnd, p in FXPanels
        FXDrop(p)
    if FXHost
        DllCall("PostMessage", "ptr", FXHost, "uint", 0x8076, "ptr", A_ScriptHwnd, "ptr", 0)
}
