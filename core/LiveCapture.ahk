global LC := {wdev: 0, interop: 0, pools: 0, borderless: ""}
LCIID(s) {
    b := Buffer(16)
    DllCall("ole32\CLSIDFromString", "wstr", s, "ptr", b)
    return b
}
LCQuery(p, iid) {
    q := 0
    return p && !ComCall(0, p, "ptr", LCIID(iid), "ptr*", &q, "int") ? q : 0
}
LCFactory(cls, iid) {
    hs := 0, f := 0
    DllCall("combase\WindowsCreateString", "wstr", cls, "uint", StrLen(cls), "ptr*", &hs)
    r := DllCall("combase\RoGetActivationFactory", "ptr", hs, "ptr", LCIID(iid), "ptr*", &f, "int")
    DllCall("combase\WindowsDeleteString", "ptr", hs)
    return r ? 0 : f
}
LCClose(p) {
    if !p
        return
    if c := LCQuery(p, "{30D5A829-7FA4-4026-83BB-D75BAE4EA99E}")
        ComCall(6, c, "int"), ObjRelease(c)
    ObjRelease(p)
}
LCInit(dev, ctx) {
    if LC.wdev
        return true
    if mt := LCQuery(ctx, "{9B7E4E00-342C-4106-A19F-4F2704F689F0}")
        ComCall(5, mt, "int", 1, "int"), ObjRelease(mt)
    if !(dx := LCQuery(dev, "{54ec77fa-1377-44e6-8c32-88fd5f44c84c}"))
        return false
    insp := 0, r := DllCall("d3d11\CreateDirect3D11DeviceFromDXGIDevice", "ptr", dx, "ptr*", &insp, "int")
    ObjRelease(dx)
    if r || !insp
        return false
    LC.wdev := LCQuery(insp, "{A37624AB-8D5F-4650-9D3E-9EAE3D9BC670}"), ObjRelease(insp)
    LC.interop := LCFactory("Windows.Graphics.Capture.GraphicsCaptureItem", "{3628E81B-3CAC-4C60-B7F4-23CE0E0C3356}")
    LC.pools := LCFactory("Windows.Graphics.Capture.Direct3D11CaptureFramePool", "{589B103F-6BBC-5DF5-A991-02E28B3B66D5}")
    return LC.wdev && LC.interop && LC.pools
}
LCBorderless() {
    if LC.borderless != ""
        return LC.borderless
    LC.borderless := false
    if !(acc := LCFactory("Windows.Graphics.Capture.GraphicsCaptureAccess", "{743ED370-06EC-5040-A58A-901F0F757095}"))
        return false
    op := 0
    if !ComCall(6, acc, "int", 0, "ptr*", &op, "int") && op {
        if info := LCQuery(op, "{00000036-0000-0000-C000-000000000046}") {
            loop 100 {
                st := 0, ComCall(7, info, "int*", &st, "int")
                if st
                    break
                Sleep 10
            }
            LC.borderless := st = 1
            ObjRelease(info)
        }
        ObjRelease(op)
    }
    ObjRelease(acc)
    return LC.borderless
}
LCStart(win) {
    item := 0, pool := 0, sess := 0, sz := Buffer(8, 0)
    if !LC.wdev || ComCall(3, LC.interop, "ptr", win, "ptr", LCIID("{79C3F95B-31F7-4EC2-A464-632EF5D30760}"), "ptr*", &item, "int") || !item
        return ""
    ComCall(7, item, "ptr", sz, "int")
    w := NumGet(sz, 0, "int"), h := NumGet(sz, 4, "int")
    if w < 1 || h < 1 || ComCall(6, LC.pools, "ptr", LC.wdev, "int", 87, "int", 2, "int64", w | h << 32, "ptr*", &pool, "int") || !pool {
        ObjRelease(item)
        return ""
    }
    if ComCall(10, pool, "ptr", item, "ptr*", &sess, "int") || !sess {
        LCClose(pool), ObjRelease(item)
        return ""
    }
    if s2 := LCQuery(sess, "{2C39AE40-7D2E-5044-804E-8B6799D4CF9E}")
        ComCall(7, s2, "int", 0, "int"), ObjRelease(s2)
    if LCBorderless() && (s3 := LCQuery(sess, "{F2CDD966-22AE-5EA1-9596-3A289344C3BE}"))
        ComCall(7, s3, "int", 0, "int"), ObjRelease(s3)
    if ComCall(6, sess, "int") {
        LCClose(sess), LCClose(pool), ObjRelease(item)
        return ""
    }
    return {win: win, item: item, pool: pool, sess: sess, w: w, h: h}
}
LCFrame(c) {
    last := 0
    loop 8 {
        f := 0
        if ComCall(7, c.pool, "ptr*", &f, "int") || !f
            break
        if last
            LCClose(last)
        last := f
    }
    if !last
        return ""
    sz := Buffer(8, 0), ComCall(8, last, "ptr", sz, "int")
    cw := NumGet(sz, 0, "int"), ch := NumGet(sz, 4, "int")
    if cw > 0 && ch > 0 && (cw != c.w || ch != c.h)
        ComCall(6, c.pool, "ptr", LC.wdev, "int", 87, "int", 2, "int64", cw | ch << 32, "int"), c.w := cw, c.h := ch
    surf := 0, tex := 0
    if ComCall(6, last, "ptr*", &surf, "int") || !surf || !(acc := LCQuery(surf, "{A9B3D012-3DF2-4EE3-B8D1-8695F457D3C1}")) {
        surf ? ObjRelease(surf) : 0, LCClose(last)
        return ""
    }
    ObjRelease(surf), ComCall(3, acc, "ptr", LCIID("{6f15aaf2-d208-4e89-9ab4-489535d34f9c}"), "ptr*", &tex, "int"), ObjRelease(acc)
    if !tex {
        LCClose(last)
        return ""
    }
    d := Buffer(44, 0), ComCall(10, tex, "ptr", d, "int")
    return {frame: last, tex: tex, w: Min(cw, NumGet(d, 0, "uint")), h: Min(ch, NumGet(d, 4, "uint"))}
}
LCDone(fr) {
    ObjRelease(fr.tex), LCClose(fr.frame)
}
LCStop(c) {
    if !IsObject(c)
        return
    LCClose(c.sess), LCClose(c.pool), ObjRelease(c.item)
}
LCCrop(win, tw, th) {
    old := DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")
    fr := Buffer(16, 0), pt := Buffer(8, 0), rc := Buffer(16, 0)
    ok := !DllCall("dwmapi\DwmGetWindowAttribute", "ptr", win, "uint", 9, "ptr", fr, "uint", 16, "int")
        && DllCall("ClientToScreen", "ptr", win, "ptr", pt) && DllCall("GetClientRect", "ptr", win, "ptr", rc)
    old ? DllCall("SetThreadDpiAwarenessContext", "ptr", old, "ptr") : 0
    if !ok
        return ""
    x := NumGet(pt, 0, "int") - NumGet(fr, 0, "int"), y := NumGet(pt, 4, "int") - NumGet(fr, 4, "int")
    cw := Min(NumGet(rc, 8, "int"), tw - x), ch := Min(NumGet(rc, 12, "int"), th - y), q := Min(cw, ch)
    if q < 16 || x < 0 || y < 0
        return ""
    return {x: x + (cw - q) // 2, y: y + (ch - q) // 2, q: q}
}
