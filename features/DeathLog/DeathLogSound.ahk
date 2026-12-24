global DS := {want: false, on: false, client: 0, cap: 0, chunks: [], retryAt: 0, freq: 0, ever: false}

DSWant(on) {
    DS.want := on
    if !on
        DSStop(), DS.chunks := [], DS.ever := false
}
DSStart() {
    cl := 0, cap := 0, dev := 0
    try {
        en := ComObject("{BCDE0395-E52F-467C-8E3D-C4579291692E}", "{A95664D2-9614-4F35-A746-DE8DB63617E6}")
        ComCall(4, en, "int", 0, "int", 1, "ptr*", &dev)
        ComCall(3, dev, "ptr", DRGuid("{1CB9AD4C-DBFA-4c32-B178-C2F568A703B2}"), "uint", 23, "ptr", 0, "ptr*", &cl)
        wf := Buffer(18, 0), NumPut("ushort", 1, wf, 0), NumPut("ushort", 2, wf, 2), NumPut("uint", 48000, wf, 4), NumPut("uint", 192000, wf, 8)
        NumPut("ushort", 4, wf, 12), NumPut("ushort", 16, wf, 14)
        ComCall(3, cl, "int", 0, "uint", 0x00020000 | 0x80000000 | 0x08000000, "int64", 10000000, "int64", 0, "ptr", wf, "ptr", 0)
        ComCall(14, cl, "ptr", DRGuid("{C8ADBD64-E71E-48a0-A4DE-185C395CD317}"), "ptr*", &cap)
        ComCall(10, cl)
        DllCall("QueryPerformanceFrequency", "int64*", &f := 0), DllCall("QueryPerformanceCounter", "int64*", &q0 := 0)
        DS.tick0 := A_TickCount, DS.qpc0 := f = 10000000 ? q0 : q0 / f * 10000000
        DS.client := cl, DS.cap := cap, DS.freq := f, DS.on := true, DS.ever := true, cl := 0, cap := 0
    } catch
        DS.retryAt := A_TickCount + 10000
    for o in [cap, cl, dev]
        if o
            ObjRelease(o)
}
DSStop() {
    if DS.client
        try ComCall(11, DS.client)
    for o in [DS.cap, DS.client]
        if o
            ObjRelease(o)
    DS.cap := 0, DS.client := 0, DS.on := false
}
DSPoll() {
    if !DS.on {
        if DS.want && A_TickCount >= DS.retryAt
            DSStart()
        return
    }
    try loop {
        ComCall(5, DS.cap, "uint*", &n := 0)
        if !n
            break
        ComCall(3, DS.cap, "ptr*", &p := 0, "uint*", &fr := 0, "uint*", &fl := 0, "int64*", &dp := 0, "int64*", &qpc := 0)
        b := Buffer(fr * 4, 0)
        if p && !(fl & 2)
            DllCall("RtlMoveMemory", "ptr", b, "ptr", p, "uptr", fr * 4)
        ComCall(4, DS.cap, "uint", fr)
        if !qpc {
            DllCall("QueryPerformanceCounter", "int64*", &now := 0)
            qpc := DS.freq = 10000000 ? now : now / DS.freq * 10000000
        }
        DS.chunks.Push({t: DS.tick0 + (qpc - DS.qpc0) / 10000.0, b: b, n: fr})
    } catch
        DSStop(), DS.retryAt := A_TickCount + 5000
}
DSPrune(keepMs) {
    now := A_TickCount
    while DS.chunks.Length && now - DS.chunks[1].t > keepMs
        DS.chunks.RemoveAt(1)
}
DSPcm(from, ms) {
    if !DS.ever || ms <= 0
        return ""
    n := ms * 48, out := Buffer(n * 4, 0)
    for c in DS.chunks.Clone() {
        off := Round((c.t - from) * 48), a := Max(0, -off), z := Min(c.n, n - off)
        if z > a
            DllCall("RtlMoveMemory", "ptr", out.Ptr + (off + a) * 4, "ptr", c.b.Ptr + a * 4, "uptr", (z - a) * 4)
    }
    return {b: out, n: n}
}
DSWrite(writer, ai, pcm, &pos, upTo) {
    upTo := Min(upTo, pcm.n)
    while pos < upTo {
        n := Min(48000, upTo - pos), ab := 0, smp := 0, ap := 0
        DllCall("mfplat\MFCreateMemoryBuffer", "uint", n * 4, "ptr*", &ab)
        ComCall(3, ab, "ptr*", &ap, "ptr", 0, "ptr", 0)
        DllCall("RtlMoveMemory", "ptr", ap, "ptr", pcm.b.Ptr + pos * 4, "uptr", n * 4)
        ComCall(4, ab), ComCall(6, ab, "uint", n * 4)
        DllCall("mfplat\MFCreateSample", "ptr*", &smp), ComCall(42, smp, "ptr", ab)
        ComCall(36, smp, "int64", pos * 10000000 // 48000), ComCall(38, smp, "int64", n * 10000000 // 48000)
        try ComCall(6, writer, "uint", ai, "ptr", smp)
        finally ObjRelease(smp), ObjRelease(ab)
        pos += n
    }
}
