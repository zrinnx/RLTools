#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
OnError((*) => ExitApp(1))
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
#Include %A_LineFile%\..\..\..\core\FullSpeed.ahk
#Include %A_LineFile%\..\..\..\core\Overlay.ahk
#Include %A_LineFile%\..\..\..\core\Screen.ahk
#Include %A_LineFile%\..\..\..\core\GradientLogic.ahk
#Include %A_LineFile%\..\..\..\core\RLStyle.ahk
#Include %A_LineFile%\..\BarLiveLogic.ahk
#Include %A_LineFile%\..\HotbarLogic.ahk
#Include %A_LineFile%\..\InvColourLogic.ahk
#Include %A_LineFile%\..\InvColourDraw.ahk
#Include %A_LineFile%\..\MenuBtnLogic.ahk
#Include %A_LineFile%\..\..\..\core\HealthBar.ahk

global BLHost := A_Args.Length ? Integer(A_Args[1]) : 0, BODefFrame := A_Args.Length > 1 ? A_Args[2] : ""
global BLPart := A_Args.Length > 2 && (A_Args[3] = "1" || A_Args[3] = "2") ? Integer(A_Args[3]) : 0
global BLNow := {on: 0, dim: 0, speed: 0, rec: 0, typing: 0, hold: 0, hide: 0, live: []}, BLWins := [], BLOff := 0, BLSaid := "", BLArt := Map(), BLVer := 0
global HBGr := "", HBHold := Map(), HBBurst := 0, HBKeysDown := Map(), HBKeyCell := Map(), HBLastKey := {k: 0, t: 0}
global HBHook := "", HBHolding := false, HBTypedAt := 0
global HBLooks := Map()
global HBOff := 0, HBPh := 0, HBTurn := 0, HBWas := "", HBOut := Buffer(864 * 78 * 4, 0), HBInks := Map(), HBKinds := [], HBDc := 0, HBBits := 0
if !DllCall("IsWindow", "ptr", BLHost)
    ExitApp
if !DllCall("GetModuleHandle", "str", "gdiplus", "ptr")
    DllCall("LoadLibrary", "str", "gdiplus")
blSi := Buffer(24, 0), NumPut("uint", 1, blSi), blTok := 0
DllCall("gdiplus\GdiplusStartup", "ptr*", &blTok, "ptr", blSi, "ptr", 0)
DllCall("winmm\timeBeginPeriod", "uint", 1)
OnMessage(0x4A, BLTake)
OnMessage(0x8023, (*) => ExitApp())
DllCall("PostMessage", "ptr", BLHost, "uint", 0x8021, "ptr", A_ScriptHwnd, "ptr", BLPart)
SetTimer () => DllCall("IsWindow", "ptr", BLHost) ? 0 : ExitApp(), 500
SetTimer BLPart = 2 ? IVLoop : BLTick, 15
if BLPart = 2
    IVKeyHook()
if BLPart = 1
    HBKeysHook()

BLTake(wParam, lParam, *) {
    global BLNow, BLVer
    if wParam != BLHost || NumGet(lParam, "ptr") != 0x524C
        return 0
    was := BLNow.HasOwnProp("rec") ? BLNow.rec : 0
    BLNow := BLStateRead(StrGet(NumGet(lParam, 2 * A_PtrSize, "ptr"), "UTF-16")), BLVer++
    if BLNow.rec != was
        for w in BLWins
            w.key := "", w.ok := BLNow.rec ? (DllCall("SetWindowDisplayAffinity", "ptr", w.hwnd, "uint", 0), true) : RLTExclude(w)
    for l in BLNow.live
        st := BLGet(l.file), st.cover := l.cover, st.row := l.row
    return 1
}

BLTick() {
    static busy := false, next := 0
    if busy || A_TickCount < next
        return
    busy := true
    try {
        RLTOverlaySetDimTo(BLWins, BLNow.hide ? 0 : 0.2)
        RLTOverlaySetDim(BLNow.dim != 0)
        if BLPart
            HBHoldSync()
        for i, w in BLWins
            if w.shown && (!BLNow.on || i > BLNow.live.Length)
                RLTOverlayHide(w), w.key := ""
        if BLPart && BLNow.speed < 2 && A_TickCount >= HBBurst {
            t := A_TickCount
            if BLNow.on && BLNow.live.Length
                HBTick()
            took := Max(0, A_TickCount - t)
            next := A_TickCount + (BLNow.speed ? Max(20, took) : Max(50, 3 * took))
            return
        }
        next := !BLPart && BLNow.live.Length = 1 && (BLNow.live[1].file = "menu" || BLNow.live[1].file = "temp" || BLNow.live[1].file = "pct" && BLOver = "") ? A_TickCount + 40 : 0
        until_ := Max(A_TickCount + 1, BLPart ? HBBurst : 0)
        while BLNow.on && BLNow.live.Length && A_TickCount < until_ {
            if BLPart ? HBTick() : BLLook()
                until_ := A_TickCount + 300
            Sleep 1
        }
    } finally
        busy := false
}

BLGrab(x, y, w, h) => BLNow.rec ? RLTGrabWindow("ahk_group Roblox", x, y, w, h) : RLTGrab(x, y, w, h)

global BLOver := ""
BLMouseOver(now) {
    static pt := Buffer(8)
    DllCall("GetCursorPos", "ptr", pt), mx := NumGet(pt, 0, "int") - now.cx - now.cw // 2, my := now.cy + now.ch + BLOff - NumGet(pt, 4, "int")
    for key in ["hunger", "tox"]
        if (s := BLSpots()[key]) && mx >= s.dx && mx < s.dx + s.w && my <= s.yb + (key = "tox" ? 1 : 4) && my > s.yb - s.h - (key = "tox" ? 4 : 2)
            return key
    return ""
}

BLLook() {
    global BLOff, BLSaid, BLOver
    now := BLNow, ver := BLVer, ox := 203, top := 133, moved := false, BLOver := ""
    for l in now.live
        if l.file = "pct"
            BLOver := BLMouseOver(now)
    if now.live.Length = 1 && now.live[1].file = "pct" && BLOver = ""
        return (BLGet("pct").over := "", 0) || BLPut(1, now.live[1], BLSpots()["pct"], false, "-", BLOff, now, ver)
    only := true
    for i, l in now.live
        if l.file = "menu"
            BLMenuLook(i, l, now, ver)
        else
            only := false
    if only
        return false
    gr := BLGrab(now.cx + now.cw // 2 - ox, now.cy + now.ch - top, 406, 49)
    if (d := BLShift(gr, ox + 118, top - 102)) != ""
        BLOff := d
    if BLOff != BLSaid
        BLSaid := BLOff, DllCall("PostMessage", "ptr", BLHost, "uint", 0x8024, "ptr", BLOff + 1, "ptr", 0)
    for i, l in now.live {
        if l.file = "menu"
            continue
        s := BLSpots()[l.file], st := BLGet(l.file), x := ox + s.dx, y := top - s.yb + BLOff
        if l.file = "pct" {
            show := false, key := "-", was := st.HasOwnProp("over") ? st.over : "", st.over := BLOver
            if BLOver != "" {
                b := BLSpots()[BLOver], tox := BLOver = "tox", cov := StrSplit(l.cover "/", "/")[tox ? 2 : 1], row := tox ? Mod(l.row, 100) : l.row // 100
                bx := ox + b.dx, by := top - b.yb + BLOff + row
                st.level := BLLevel(BLCells(BLOver, gr, bx, by, b.w, cov), was = BLOver ? st.level : "")
                if show := st.level != ""
                    st.pc := SubStr(cov, st.level, 2) ~= "c" ? BLHalf(st.level / b.w) : BLPct(gr, bx, by, b.w, st.level), key := BLOver st.pc
            }
        } else if l.kind = "bar" && l.file != "temp" {
            row := Buffer(s.w * 4), sig := st.cover "|" st.row
            DllCall("RtlMoveMemory", "ptr", row, "ptr", gr.buf.Ptr + ((y + st.row) * gr.w + x) * 4, "uptr", s.w * 4)
            if !IsObject(st.pix) || st.sig != sig || DllCall("ntdll\RtlCompareMemory", "ptr", row, "ptr", st.pix, "uptr", s.w * 4, "uptr") != s.w * 4
                st.level := BLLevel(BLCells(l.file, gr, x, y + st.row, s.w, st.cover), st.level), st.pix := row, st.sig := sig
            colour := l.tint || l.grad != "", txt := ""
            if l.file = "health" && (colour || l.div)
                txt := BLTextLook(st, gr, x, y, s)
            show := st.level != "" && (st.level > 0 && colour || IsObject(txt)), key := show ? st.level "|" (IsObject(txt) ? st.txtN : "") : "-"
        } else {
            if show := d != "" || l.file = "temp" {
                pix := Buffer(s.w * s.h * 4)
                loop s.h
                    DllCall("RtlMoveMemory", "ptr", pix.Ptr + (A_Index - 1) * s.w * 4, "ptr", gr.buf.Ptr + ((y + A_Index - 1) * gr.w + x) * 4, "uptr", s.w * 4)
                if !IsObject(st.pix) || DllCall("ntdll\RtlCompareMemory", "ptr", pix, "ptr", st.pix, "uptr", pix.Size, "uptr") != pix.Size
                    st.pix := pix, st.n := (st.HasOwnProp("n") ? st.n : 0) + 1
            }
            key := show ? st.n : "-"
        }
        if BLPut(i, l, s, show, key, BLOff, now, ver)
            moved := true
    }
    return moved
}

BLMenuLook(i, l, now, ver) {
    st := BLGet("menu")
    if A_TickCount < (st.HasOwnProp("next") ? st.next : 0) && st.ver = ver
        return
    st.next := A_TickCount + 100, st.ver := ver, b := RLTMenuLookBox(now.cx, now.cy, now.cw, now.ch), gr := BLGrab(b.x, b.y, b.w, b.h), at := MBFind(gr)
    if IsObject(at) && at.x + MBW <= gr.w && at.y + MBH <= gr.h {
        pix := Buffer(MBW * MBH * 4)
        loop MBH
            DllCall("RtlMoveMemory", "ptr", pix.Ptr + (A_Index - 1) * MBW * 4, "ptr", gr.buf.Ptr + ((at.y + A_Index - 1) * gr.w + at.x) * 4, "uptr", MBW * 4)
        if !IsObject(st.pix) || DllCall("ntdll\RtlCompareMemory", "ptr", pix, "ptr", st.pix, "uptr", pix.Size, "uptr") != pix.Size
            st.pix := pix, st.n := (st.HasOwnProp("n") ? st.n : 0) + 1
        st.s := {dx: b.x + at.x - now.cx - now.cw // 2, yb: now.cy + now.ch - b.y - at.y, w: MBW, h: MBH}
    }
    show := IsObject(at)
    BLPut(i, l, st.HasOwnProp("s") ? st.s : BLSpots()["menu"], show, show ? st.n "," st.s.dx : "-", 0, now, ver)
}

BLPut(i, l, s, show, key, off, now, ver) {
    while BLWins.Length < i {
        w := RLTOverlayNew(true), w.key := ""
        w.ok := BLNow.rec || RLTExclude(w)
        BLWins.Push(w)
    }
    w := BLWins[i], key := l.file "|" key "|" off "|" ver
    if !w.ok && w.key != key && !BLNow.rec
        w.ok := RLTExclude(w)
    if !w.ok || w.key = key
        return false
    w.key := key, was := w.shown
    bmp := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", s.w, "int", s.h, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bmp)
    if show
        DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g), BLPaint(g, l, s), DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    w.alpha := Round(255 * l.alpha / 100), w.dim := l.kind != "hotbar" && l.kind != "button"
    RLTOverlayDraw(w, bmp, now.cx + now.cw // 2 + s.dx, now.cy + now.ch - s.yb + off, 1)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    aff := 0
    if !was && !BLNow.rec && DllCall("GetWindowDisplayAffinity", "ptr", w.hwnd, "uint*", &aff) && aff != 0x11
        RLTExclude(w), w.key := ""
    if !was
        DllCall("PostMessage", "ptr", BLHost, "uint", 0x8022, "ptr", i + 1000 * BLPart, "ptr", w.hwnd)
    return true
}

HBTick() {
    now := BLNow, ver := BLVer, s := BLSpots()["hotbar"]
    global HBGr := gr := BLGrab(now.cx + now.cw // 2 + s.dx - 2, now.cy + now.ch - s.yb - 2, s.w + 4, s.h + 4)
    moved := false
    for i, l in now.live {
        if l.kind = "inventory"
            continue
        HBLook(gr, 2, 2, l.grad)
        if BLPut(i, l, s, true, HBTurn, HBOff, now, ver)
            moved := true
    }
    return moved
}

HBLook(gr, x, y, text) {
    global HBOff, HBPh, HBTurn, HBWas, HBInks, HBKinds, HBDc, HBBits
    static colours := "-", w := 864, size := 864 * 78 * 4, bi := Buffer(40, 0), sbi := Buffer(40, 0)
    all := false
    if text != colours {
        colours := text, HBInks := Map(), all := true
        for k, v in HBRead(text)
            HBInks[k] := HBInk(v, w, 78)
    }
    if (d := HBShift(gr, x, y, HBOff)) != HBOff
        HBOff := d, all := true
    y += HBOff
    static settle := 0
    if (ph := HBPhase(gr, x, y, HBPh)) != HBPh {
        HBPh := ph, all := true, HBKinds := [], settle := A_TickCount + 500
        DllCall("RtlZeroMemory", "ptr", HBOut, "uptr", HBOut.Size)
    }
    if A_TickCount < settle
        all := true
    if !HBDc {
        NumPut("uint", 40, "int", w, "int", -78, "ushort", 1, "ushort", 32, bi)
        HBDc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr")
        DllCall("SelectObject", "ptr", HBDc, "ptr", DllCall("CreateDIBSection", "ptr", HBDc, "ptr", bi, "uint", 0, "ptr*", &HBBits, "ptr", 0, "uint", 0, "ptr"))
    }
    NumPut("uint", 40, "int", gr.w, "int", -78, "ushort", 1, "ushort", 32, sbi)
    DllCall("RtlMoveMemory", "ptr", HBBits, "ptr", HBMask(HBPh), "uptr", size)
    DllCall("StretchDIBits", "ptr", HBDc, "int", 0, "int", 0, "int", w, "int", 78, "int", x, "int", 0, "int", w, "int", 78
        , "ptr", gr.buf.Ptr + y * gr.w * 4, "ptr", sbi, "uint", 0, "uint", 0x8800C6)
    DllCall("GdiFlush")
    if !all && !HBHold.Count && IsObject(HBWas) && DllCall("ntdll\RtlCompareMemory", "ptr", HBBits, "ptr", HBWas, "uptr", size, "uptr") = size
        return
    did := false
    loop HBCells(HBPh) {
        i := A_Index, cx := HBPh + (i - 1) * HBW
        if !all && IsObject(HBWas) && HBSame(cx, w) && !HBHold.Has(i)
            continue
        sel := HBState(gr, x + cx, y, x + w // 2 - 1 - BLNow.cw // 2, x + w // 2 - 1 + (BLNow.cw + 1) // 2)
        if HBHold.Has(i) {
            if sel != HBHold[i] && A_TickCount < HBHold[i "t"]
                continue
            HBHold.Delete(i), HBHold.Delete(i "t")
        }
        if sel = -1 {
            if !all && HBKinds.Length >= i && HBKinds[i] = -1
                continue
            loop 78
                DllCall("RtlZeroMemory", "ptr", HBOut.Ptr + ((A_Index - 1) * w + cx) * 4, "uptr", HBW * 4)
        } else {
            HBPaint(gr, x + cx, y, HBPick(HBInks, sel, sel ? "" : HBGem(gr, x + cx, y)), sel, HBOut, w, cx)
            HBKeep(i, cx, sel, w)
        }
        was := HBKinds.Length >= i ? HBKinds[i] : ""
        while HBKinds.Length < i
            HBKinds.Push("")
        HBKinds[i] := sel, did := true
        if sel = 1 && was != 1 && HBLastKey.k && A_TickCount - HBLastKey.t < 600 && HBLastKey.cell != i
            (HBKeyCell.Count > 300 ? HBKeyCell.Clear() : 0), HBKeyCell[HBLayout() "|" HBLastKey.k] := i, HBLastKey.k := 0
    }
    if !IsObject(HBWas)
        HBWas := Buffer(size)
    DllCall("RtlMoveMemory", "ptr", HBWas, "ptr", HBBits, "uptr", size)
    if did
        HBTurn++
}
HBLayout() {
    t := HBPh ":"
    for v in HBKinds
        t .= v = -1 ? "." : "c"
    return t
}
HBKeep(i, cx, sel, w) {
    static colours := ""
    if colours != HBInksKey()
        HBLooks.Clear(), colours := HBInksKey()
    if !HBLooks.Has(i)
        HBLooks[i] := {sig: "", on: "", off: ""}
    k := HBLooks[i], buf := Buffer(HBW * 78 * 4)
    loop 78
        DllCall("RtlMoveMemory", "ptr", buf.Ptr + (A_Index - 1) * HBW * 4, "ptr", HBOut.Ptr + ((A_Index - 1) * w + cx) * 4, "uptr", HBW * 4)
    if sel {
        k.on := buf, k.onSig := k.sig
    } else {
        crc := 0
        loop 44
            crc := DllCall("ntdll\RtlComputeCrc32", "uint", crc, "ptr", HBBits + ((A_Index + 18) * w + cx + 8) * 4, "uint", 54 * 4, "uint")
        if crc != k.sig
            k.on := ""
        k.sig := crc, k.off := buf
    }
}
HBInksKey() => HBInks.Count ":" ObjPtr(HBInks)
HBPut(i, cx, buf, w) {
    loop 78
        DllCall("RtlMoveMemory", "ptr", HBOut.Ptr + ((A_Index - 1) * w + cx) * 4, "ptr", buf.Ptr + (A_Index - 1) * HBW * 4, "uptr", HBW * 4)
}
HBSame(cx, w) {
    static cmp := DllCall("GetProcAddress", "ptr", DllCall("GetModuleHandle", "str", "ntdll", "ptr"), "astr", "RtlCompareMemory", "ptr")
    loop 65 {
        o := ((A_Index + 6) * w + cx) * 4
        if DllCall(cmp, "ptr", HBBits + o, "ptr", HBWas.Ptr + o, "uptr", HBW * 4, "uptr") != HBW * 4
            return false
    }
    return true
}

BLPaint(g, l, s) {
    st := BLGet(l.file)
    if l.kind = "hotbar" {
        b := 0
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", s.w, "int", s.h, "int", s.w * 4, "int", 0x26200A, "ptr", HBOut, "ptr*", &b)
        DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", b, "int", 0, "int", 0, "int", s.w, "int", s.h)
        return DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    }
    if l.file = "menu"
        return IsObject(st.pix) ? BLPutPixels(g, MBPaint(st.pix, (f := BLInk(l.tint, l.grad, s.w, s.h)) ? f : (*) => "", l.div), s) : 0
    if l.file = "temp" {
        if !IsObject(st.pix) || !IsObject(at := BLTempTick(st.pix, s.w, s.h))
            return
        return BLPutPixels(g, BLTempPaint(st.pix, s.w, s.h, at, BLInk(l.div, l.cover, 416, 56, s.dx + 208, 139 - s.yb), BLInk(l.tint, l.grad, s.w, s.h)), s)
    }
    if l.file = "pct" {
        y := s.yb - BLSpots()[st.over].yb + 3 - 10, t := st.pc "%"
        for p in [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1], [0, 2], [1, 2]]
            RLText(g, t, p[1], y + p[2], s.w, 20, 14, 0xFF160F08)
        return RLText(g, t, 0, y, s.w, 20, 14, l.tint ? l.tint | 0xFF000000 : 0xFFFFFFFF)
    }
    if l.kind = "bar" {
        if st.level = ""
            return
        art := l.tint || l.grad != "" ? BLBarArt(l, s) : 0
        if art && st.level > 0
            DllCall("gdiplus\GdipDrawImageRectRectI", "ptr", g, "ptr", art, "int", 0, "int", 0, "int", st.level, "int", s.h
                , "int", 0, "int", 0, "int", st.level, "int", s.h, "int", 2, "ptr", 0, "ptr", 0, "ptr", 0)
        if l.file = "health" && st.HasOwnProp("txt") && IsObject(st.txt)
            BLPaintText(g, l, s, st, art)
        return
    }
    if !IsObject(st.pix)
        return
    o := l.grad != "" ? GRParse(l.grad) : "", geo := IsObject(o) ? GRGeo(o, s.w, s.h) : "", hole := BLHoles(l.file)
    out := Buffer(s.w * s.h * 4, 0)
    loop s.h {
        y := A_Index - 1
        loop s.w {
            x := A_Index - 1
            if hole[y * s.w + x + 1] || Mod(x, 13) = 12
                continue
            num := IsObject(o) ? GRAt(o, GRSpot(geo, x, y)) : l.tint
            NumPut("uint", BLTint(NumGet(st.pix, (y * s.w + x) * 4, "uint") & 0xFFFFFF, num, l.div, BLEdge(x, y, s.h)), out, (y * s.w + x) * 4)
        }
    }
    BLPutPixels(g, out, s)
}
BLTextLook(st, gr, x, y, s) {
    if st.level = ""
        return (st.txtSig := "", st.txt := "")
    pix := Buffer(s.w * s.h * 4), a := BLTextArea(), same := st.HasOwnProp("txtPix") && st.txtSig = (sig := st.cover "|" st.row)
    if !st.HasOwnProp("txtPix")
        st.txtN := 0, st.txt := "", sig := st.cover "|" st.row
    loop s.h
        DllCall("RtlMoveMemory", "ptr", pix.Ptr + (A_Index - 1) * s.w * 4, "ptr", gr.buf.Ptr + ((y + A_Index - 1) * gr.w + x) * 4, "uptr", s.w * 4)
    if same
        loop a.h
            if DllCall("ntdll\RtlCompareMemory", "ptr", pix.Ptr + (at := ((a.y + A_Index - 1) * s.w + a.x) * 4), "ptr", st.txtPix.Ptr + at, "uptr", a.w * 4, "uptr") != a.w * 4 {
                same := false
                break
            }
    if same && (!IsObject(st.txt) || st.txtLevel = st.level)
        return st.txt
    txt := BLTextRead(pix, s.w, s.h, st.level, st.cover)
    if IsObject(txt) {
        for r in [4, 21]
            loop st.row != r ? s.w - st.level : 0
                if BLIsFill("health", NumGet(pix, (r * s.w + s.w - A_Index) * 4, "uint")) {
                    st.level := s.w - A_Index + 1
                    break
                }
        txt := BLTextRead(pix, s.w, s.h, st.level, st.cover)
    }
    st.txtPix := pix, st.txtSig := sig, st.txtLevel := st.level
    if IsObject(txt) || IsObject(st.txt)
        st.txtN++
    return st.txt := txt
}
BLPaintText(g, l, s, st, art) {
    ink := l.div ? l.div : 0xFFFFFFFF, out := Buffer(s.w * s.h * 4, 0), argb := 0
    for p in st.txt {
        if p[1] < st.level {
            if art
                DllCall("gdiplus\GdipBitmapGetPixel", "ptr", art, "int", p[1], "int", p[2], "uint*", &argb)
            else
                argb := NumGet(st.txtPix, (p[2] * s.w + 20) * 4, "uint")
        } else if l.div
            argb := 0x57444D
        else
            continue
        NumPut("uint", BLTextMix(argb, p[3], p[4], ink), out, (p[2] * s.w + p[1]) * 4)
    }
    BLPutPixels(g, out, s)
}
BLPutPixels(g, buf, s) {
    b := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", s.w, "int", s.h, "int", s.w * 4, "int", 0x26200A, "ptr", buf, "ptr*", &b)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", b, "int", 0, "int", 0, "int", s.w, "int", s.h)
    DllCall("gdiplus\GdipDisposeImage", "ptr", b)
}

BLInk(tint, grad, w, h, ox := 0, oy := 0) {
    if IsObject(o := grad != "" ? GRParse(grad) : "")
        return (geo => (x, y) => GRAt(o, GRSpot(geo, ox + x, oy + y)))(GRGeo(o, w, h))
    return tint ? (x, y) => tint | 0xFF000000 : ""
}

BLBarArt(l, s) {
    key := l.file "|" l.tint "|" l.grad
    if BLArt.Has(key)
        return BLArt[key]
    if BLArt.Count >= 12 {
        for k, b in BLArt
            DllCall("gdiplus\GdipDisposeImage", "ptr", b)
        BLArt.Clear()
    }
    o := l.grad != "" ? GRParse(l.grad) : "", geo := IsObject(o) ? GRGeo(o, s.w, s.h) : "", hole := BLHoles(l.file), lut := []
    if IsObject(o)
        loop 256
            lut.Push(GRAt(o, (A_Index - 1) / 255))
    buf := Buffer(s.w * s.h * 4, 0)
    loop s.h {
        y := A_Index - 1, k := s.shade[A_Index]
        loop s.w {
            x := A_Index - 1
            if hole[y * s.w + x + 1]
                continue
            c := IsObject(o) ? lut[Round(GRSpot(geo, x, y) * 255) + 1] : l.tint
            NumPut("uint", 0xFF000000 | Min(255, Round((c >> 16 & 255) * k)) << 16 | Min(255, Round((c >> 8 & 255) * k)) << 8 | Min(255, Round((c & 255) * k))
                , buf, (y * s.w + x) * 4)
        }
    }
    b := 0, art := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", s.w, "int", s.h, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &art)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", art, "ptr*", &g)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", s.w, "int", s.h, "int", s.w * 4, "int", 0x26200A, "ptr", buf, "ptr*", &b)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", b, "int", 0, "int", 0, "int", s.w, "int", s.h)
    DllCall("gdiplus\GdipDisposeImage", "ptr", b), DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    return BLArt[key] := art
}

BLHoles(key) {
    static kept := Map()
    if kept.Has(key)
        return kept[key]
    s := BLSpots()[key], list := [], px := ""
    if b := RLTLoadImage(BODefFrame)
        px := RLTBitmapPixels(b), DllCall("gdiplus\GdipDisposeImage", "ptr", b)
    loop s.h {
        y := A_Index - 1
        loop s.w
            list.Push(IsObject(px) && RLTPixARGB(px, s.dx + 208 + A_Index - 1, 139 - s.yb + y) >> 24 > 0)
    }
    return kept[key] := list
}

HBKeysHook() {
    global HBHook := InputHook("V L0")
    HBHook.MinSendLevel := 1
    HBHook.KeyOpt("{1}{2}{3}{4}{5}{6}{7}{8}{9}{0}{-}{=}{/}{Enter}{NumpadEnter}{Escape}", "N")
    HBHook.OnKeyDown := HBKeyDown, HBHook.OnKeyUp := HBKeyUp
    HBHook.Start()
}
HBHoldSync() {
    global HBHolding
    want := BLNow.hold && BLNow.on && BLNow.live.Length && !HBIsTyping() && WinActive("ahk_group Roblox")
    if want = HBHolding || !IsObject(HBHook)
        return
    HBHolding := want
    HBHook.KeyOpt("{1}{2}{3}{4}{5}{6}{7}{8}{9}{0}{-}{=}", want ? "+S" : "-S")
}
HBSend(vk, how) {
    SendLevel 0
    SetKeyDelay -1, -1
    SendEvent "{Blind}{vk" Format("{:02X}", vk) " " how "}"
}
HBKeyUp(ih, vk, sc) {
    if !InStr("|30|31|32|33|34|35|36|37|38|39|BD|BB|", "|" Format("{:02X}", vk) "|")
        return
    if HBHolding || HBKeysDown.Has(vk) && HBKeysDown[vk] = 2
        HBSend(vk, "up")
    HBKeysDown.Delete(vk)
}
HBIsTyping() => BLNow.typing || HBTypedAt && A_TickCount - HBTypedAt < 1500
HBKeyDown(ih, vk, sc) {
    global HBTypedAt
    if vk = 0xBF
        return (HBTypedAt := WinActive("ahk_group Roblox") ? A_TickCount : 0, HBHoldSync())
    if vk = 0x0D || vk = 0x1B
        return (HBTypedAt := 0, HBHoldSync())
    held := HBHolding
    try HBKeyPaint(vk)
    finally if held {
        HBKeysDown[vk] := 2, HBSend(vk, "down")
    }
}
HBKeyPaint(vk) {
    global HBBurst, HBTurn, HBLastKey
    if HBKeysDown.Has(vk)
        return
    HBKeysDown[vk] := 1
    if !BLNow.on || HBIsTyping() || !BLNow.live.Length || !WinActive("ahk_group Roblox")
        return
    HBBurst := A_TickCount + 400
    k := InStr("1234567890-=", Chr(DllCall("MapVirtualKey", "uint", vk, "uint", 2)))
    if !k || !HBKinds.Length
        return
    old := 0
    for i, sel in HBKinds
        if sel = 1
            old := i
    lk := HBLayout() "|" k
    spam := HBLastKey.HasOwnProp("at") && A_TickCount - HBLastKey.at < 600 && HBLastKey.key != k
    HBLastKey := {k: spam ? 0 : k, t: A_TickCount, cell: old, at: A_TickCount, key: k}
    if !HBKeyCell.Has(lk)
        return
    new := HBKeyCell[lk], w := 864
    states := Map(new, old = new ? 0 : 1)
    if old && old != new
        states[old] := 0
    for i, want in states {
        if !HBLooks.Has(i) || !IsObject(look := want ? HBLooks[i].on : HBLooks[i].off)
            || want && (HBLooks[i].onSig != HBLooks[i].sig || !IsObject(HBLooks[i].off))
            continue
        HBPut(i, HBPh + (i - 1) * HBW, look, w)
        HBKinds[i] := want, HBHold[i] := want, HBHold[i "t"] := A_TickCount + 180
    }
    HBTurn++
    HBFastShow()
}

HBFastShow() {
    static mdc := 0, bits := 0, size := 0, old0 := 0
    s := BLSpots()["hotbar"]
    if !mdc || size != s.w "x" s.h {
        if mdc
            DllCall("DeleteObject", "ptr", DllCall("SelectObject", "ptr", mdc, "ptr", old0, "ptr")), DllCall("DeleteDC", "ptr", mdc)
        bi := Buffer(40, 0)
        NumPut("uint", 40, "int", s.w, "int", -s.h, "ushort", 1, "ushort", 32, bi)
        mdc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr")
        old0 := DllCall("SelectObject", "ptr", mdc, "ptr", DllCall("CreateDIBSection", "ptr", mdc, "ptr", bi, "uint", 0, "ptr*", &bits, "ptr", 0, "uint", 0, "ptr"))
        size := s.w "x" s.h
    }
    DllCall("RtlMoveMemory", "ptr", bits, "ptr", HBOut, "uptr", s.w * s.h * 4)
    x := BLNow.cx + BLNow.cw // 2 + s.dx, y := BLNow.cy + BLNow.ch - s.yb + HBOff
    for j, l in BLNow.live {
        if l.kind = "inventory"
            continue
        if BLWins.Length < j || !(w := BLWins[j]).ok || !w.shown || w.x != x || w.y != y || w.w != s.w || w.h != s.h {
            BLPut(j, l, s, true, HBTurn, HBOff, BLNow, BLVer)
            continue
        }
        w.key := l.file "|" HBTurn "|" HBOff "|" BLVer
        if w.HasOwnProp("pic") {
            sdc := DllCall("GetDC", "ptr", 0, "ptr"), cdc := DllCall("CreateCompatibleDC", "ptr", sdc, "ptr")
            ddb := DllCall("CreateCompatibleBitmap", "ptr", sdc, "int", s.w, "int", s.h, "ptr"), ob := DllCall("SelectObject", "ptr", cdc, "ptr", ddb, "ptr")
            br := DllCall("CreateSolidBrush", "uint", (RLTKey & 0xFF) << 16 | (RLTKey & 0xFF00) | RLTKey >> 16, "ptr"), rc := Buffer(16, 0)
            NumPut("int", s.w, "int", s.h, rc, 8), DllCall("FillRect", "ptr", cdc, "ptr", rc, "ptr", br), DllCall("DeleteObject", "ptr", br)
            DllCall("msimg32\AlphaBlend", "ptr", cdc, "int", 0, "int", 0, "int", s.w, "int", s.h, "ptr", mdc, "int", 0, "int", 0, "int", s.w, "int", s.h, "uint", 0x01FF0000)
            DllCall("SelectObject", "ptr", cdc, "ptr", ob), DllCall("DeleteDC", "ptr", cdc), DllCall("ReleaseDC", "ptr", 0, "ptr", sdc)
            old := DllCall("SendMessage", "ptr", w.pic.Hwnd, "uint", 0x172, "ptr", 0, "ptr", ddb, "ptr")
            if old
                DllCall("DeleteObject", "ptr", old)
            if w.bmp && w.bmp != old
                DllCall("DeleteObject", "ptr", w.bmp)
            w.bmp := ddb
            DllCall("RedrawWindow", "ptr", w.pic.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x101)
        } else {
            sz := Buffer(8), src := Buffer(8, 0)
            NumPut("int", s.w, "int", s.h, sz)
            DllCall("UpdateLayeredWindow", "ptr", w.hwnd, "ptr", 0, "ptr", 0, "ptr", sz, "ptr", mdc, "ptr", src
                , "uint", 0, "uint*", 0x01000000 | (RLTOverlayAlphaOf(w) << 16), "uint", 2)
        }
    }
}
