#Include %A_LineFile%\..\..\..\core\Native.ahk
global IVCard := 66, IVStep := 70, IVEdge := 5, IVGems := ["red", "blue", "yellow", "tan", "green", "purple", "white"]
IVBox(cx, cy, cw, ch) => {x: cx + cw // 4 - 1 - IVEdge, y: cy + ch - 81 - ch // 2 - IVEdge, w: cw // 2 + 2 + 2 * IVEdge, h: ch // 2 + 1 + 2 * IVEdge}
IVInks(text, w, h) {
    m := HBRead(text), list := [], any := false
    for k in [["card"], ["name"], ["border"], ["scard"], ["sname", "name"], ["sborder", "border"], ["frame", "border"], ["red"], ["blue"], ["yellow"], ["tan"], ["green"], ["purple"], ["white"]] {
        v := ""
        for name in k
            if m.Has(name) {
                v := m[name]
                break
            }
        if v = "" {
            list.Push({how: 0, p: 0})
            continue
        }
        any := true
        if v is Integer
            list.Push({how: 1, p: v & 0xFFFFFFFF | 0xFF000000})
        else
            buf := IVGradient(v, w, h), list.Push({how: 2, p: buf.Ptr, buf: buf})
    }
    return any ? list : ""
}
IVGradient(v, w, h) {
    ink := HBInk(v, w, h), buf := Buffer(w * h * 4)
    loop (h + 3) // 4 {
        y := (A_Index - 1) * 4, row := buf.Ptr + y * w * 4
        loop (w + 3) // 4 {
            x := (A_Index - 1) * 4, c := HBAt(ink, x + 1.5, y + 1.5)
            loop Min(4, w - x)
                NumPut("uint", c, row + (x + A_Index - 1) * 4)
        }
        loop Min(4, h - y) - 1
            DllCall("RtlMoveMemory", "ptr", row + A_Index * w * 4, "ptr", row, "uptr", w * 4)
    }
    return buf
}
IVLook(gr, inks, none := 0, gap := "", out := "") {
    static p := Buffer(8 * 80), list := Buffer(16 * 600)
    r := {open: false, l: 0, t: 0, r: 0, b: 0, phase: -1, cards: [], out: ""}
    if !(fn := NVFn("InvPaint")) || gr.w < 120 || gr.h < 120
        return r
    DllCall("RtlZeroMemory", "ptr", p, "uptr", p.Size)
    if IsObject(inks) {
        r.out := IsObject(out) && out.Size = gr.w * gr.h * 4 ? out : Buffer(gr.w * gr.h * 4)
        for i, k in inks
            NumPut("int64", k.how, "int64", k.p, p, (38 + 2 * i) * 8)
    }
    NumPut("int64", gr.buf.Ptr, "int64", gr.w, "int64", gr.h, "int64", IsObject(inks) ? r.out.Ptr : 0, "int64", none, "int64", IVEdge, "int64", IVEdge
        , "int64", gr.w - 1 - IVEdge, "int64", gr.h - 1 - IVEdge, p)
    NumPut("int64", IsObject(gap) ? gap[1] : -1, "int64", IsObject(gap) ? gap[2] : -2, "int64", list.Ptr, "int64", 600, "int64", IsObject(inks) ? 0 : 1, p, 12 * 8)
    r.open := DllCall(fn, "ptr", p, "int") = 1
    if !r.open
        return r
    r.l := NumGet(p, 5 * 8, "int64"), r.t := NumGet(p, 6 * 8, "int64"), r.r := NumGet(p, 7 * 8, "int64"), r.b := NumGet(p, 8 * 8, "int64"), r.phase := NumGet(p, 10 * 8, "int64")
    loop Min(600, NumGet(p, 11 * 8, "int64"))
        o := (A_Index - 1) * 16, r.cards.Push({x: NumGet(list, o, "int"), y: NumGet(list, o + 4, "int"), sel: NumGet(list, o + 8, "int") = 1, gem: (g := NumGet(list, o + 12, "int")) ? IVGems[g] : ""})
    return r
}
