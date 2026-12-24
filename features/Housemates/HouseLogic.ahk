global HMSigns := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
HMRandom(n) => (b := Buffer(n), DllCall("bcrypt\BCryptGenRandom", "ptr", 0, "ptr", b, "uint", n, "uint", 2), b)
HMNewCode() {
    b := HMRandom(16), s := ""
    loop 16
        s .= SubStr(HMSigns, (NumGet(b, A_Index - 1, "uchar") & 31) + 1, 1) (Mod(A_Index, 4) || A_Index = 16 ? "" : "-")
    return s
}
HMCode(text) {
    t := RegExReplace(StrUpper(text), "[^A-Z0-9]")
    return StrLen(t) = 16 && !(t ~= "[IO01]") ? RegExReplace(t, "(.{4})(?=.)", "$1-") : ""
}
HMKey(code) {
    s := StrReplace(code, "-"), pw := Buffer(StrPut(s, "UTF-8")), StrPut(s, pw, "UTF-8"), salt := Buffer(32), n := StrPut("RLTools housemates 1", salt, "UTF-8") - 1
    DllCall("bcrypt\BCryptOpenAlgorithmProvider", "ptr*", &alg := 0, "wstr", "SHA256", "ptr", 0, "uint", 8), out := Buffer(48, 0)
    bad := DllCall("bcrypt\BCryptDeriveKeyPBKDF2", "ptr", alg, "ptr", pw, "uint", pw.Size - 1, "ptr", salt, "uint", n, "int64", 100000, "ptr", out, "uint", 48, "uint", 0)
    DllCall("bcrypt\BCryptCloseAlgorithmProvider", "ptr", alg, "uint", 0), aes := Buffer(32), t := ""
    if bad
        throw Error("no key")
    DllCall("RtlMoveMemory", "ptr", aes, "ptr", out, "uptr", 32)
    loop 16
        t .= Format("{:02x}", NumGet(out, 31 + A_Index, "uchar"))
    return {aes: aes, topic: "rltools/house/" t}
}
HMCrypt(key, enc, nonce, src, n, dst, tag) {
    static alg := 0
    if !alg {
        DllCall("bcrypt\BCryptOpenAlgorithmProvider", "ptr*", &alg, "wstr", "AES", "ptr", 0, "uint", 0), mode := "ChainingModeGCM"
        DllCall("bcrypt\BCryptSetProperty", "ptr", alg, "wstr", "ChainingMode", "wstr", mode, "uint", (StrLen(mode) + 1) * 2, "uint", 0)
    }
    DllCall("bcrypt\BCryptGenerateSymmetricKey", "ptr", alg, "ptr*", &k := 0, "ptr", 0, "uint", 0, "ptr", key.aes, "uint", 32, "uint", 0)
    i := Buffer(88, 0), NumPut("uint", 88, "uint", 1, "ptr", nonce, i), NumPut("uint", 12, i, 16), NumPut("ptr", tag, i, 40), NumPut("uint", 16, i, 48)
    bad := DllCall("bcrypt\" (enc ? "BCryptEncrypt" : "BCryptDecrypt"), "ptr", k, "ptr", src, "uint", n, "ptr", i, "ptr", 0, "uint", 0, "ptr", dst, "uint", n, "uint*", &got := 0, "uint", 0)
    DllCall("bcrypt\BCryptDestroyKey", "ptr", k)
    return !bad && got = n
}
HMLock(key, text) {
    n := StrPut(text, "UTF-8") - 1, t := Buffer(n + 1), StrPut(text, t, "UTF-8"), out := Buffer(12 + n + 16), r := HMRandom(12)
    DllCall("RtlMoveMemory", "ptr", out, "ptr", r, "uptr", 12)
    return HMCrypt(key, true, out.Ptr, t.Ptr, n, out.Ptr + 12, out.Ptr + 12 + n) ? out : ""
}
HMOpen(key, b) {
    n := b.Size - 28
    if n < 1 || n > 2000
        return ""
    out := Buffer(n + 1, 0)
    return HMCrypt(key, false, b.Ptr, b.Ptr + 12, n, out.Ptr, b.Ptr + 12 + n) ? StrGet(out, n, "UTF-8") : ""
}
HMSay(m) => "1|" m.id "|" m.seq "|" m.hp "|" SubStr(RegExReplace(m.name, "[\x00-\x1F|]"), 1, 24)
HMRead(text) {
    f := StrSplit(text, "|", , 5)
    if f.Length < 5 || f[1] != "1" || !(f[2] ~= "^[0-9a-f]{8}$") || !(f[3] ~= "^\d{1,12}$") || !(f[4] = "" || f[4] ~= "^\d{1,3}$" && f[4] <= 100)
        return ""
    return {id: f[2], seq: Integer(f[3]), hp: f[4] = "" ? "" : Integer(f[4]), name: SubStr(RegExReplace(f[5], "[\x00-\x1F]"), 1, 24)}
}
HMPacket(first, body, n) {
    len := [], v := n
    loop {
        d := v & 127, v >>= 7, len.Push(v ? d | 128 : d)
    } until !v
    out := Buffer(1 + len.Length + n), NumPut("uchar", first, out)
    for i, d in len
        NumPut("uchar", d, out, i)
    n ? DllCall("RtlMoveMemory", "ptr", out.Ptr + 1 + len.Length, "ptr", body, "uptr", n) : 0
    return out
}
HMText(b, at, s) {
    n := StrPut(s, "UTF-8") - 1, NumPut("uchar", n >> 8, "uchar", n & 255, b, at), t := Buffer(n + 1), StrPut(s, t, "UTF-8")
    DllCall("RtlMoveMemory", "ptr", b.Ptr + at + 2, "ptr", t, "uptr", n)
    return at + 2 + n
}
HMConnect(id) {
    b := Buffer(80), at := HMText(b, 0, "MQTT"), NumPut("uchar", 4, "uchar", 2, "uchar", 0, "uchar", 60, b, at), n := HMText(b, at + 4, id)
    return HMPacket(0x10, b, n)
}
HMSubscribe(topic) {
    b := Buffer(StrLen(topic) + 8), NumPut("uchar", 0, "uchar", 1, b), at := HMText(b, 2, topic), NumPut("uchar", 0, b, at)
    return HMPacket(0x82, b, at + 1)
}
HMPublish(topic, buf) {
    b := Buffer(StrLen(topic) + 2 + buf.Size), at := HMText(b, 0, topic), DllCall("RtlMoveMemory", "ptr", b.Ptr + at, "ptr", buf, "uptr", buf.Size)
    return HMPacket(0x30, b, at + buf.Size)
}
HMTake(st) {
    if st.n < 2
        return ""
    len := 0, at := 1
    loop {
        if at >= st.n
            return ""
        d := NumGet(st.buf, at, "uchar"), len |= (d & 127) << 7 * (at - 1), at++
        if d < 128
            break
        if at > 4
            throw Error("not MQTT")
    }
    if len > 60000
        throw Error("too long")
    if st.n < at + len
        return ""
    out := {kind: NumGet(st.buf, 0, "uchar") >> 4, topic: "", body: Buffer(0)}, p := at, end := at + len
    if out.kind = 3 && len >= 2 {
        q := NumGet(st.buf, 0, "uchar") >> 1 & 3, tn := NumGet(st.buf, at, "uchar") << 8 | NumGet(st.buf, at + 1, "uchar"), p := at + 2 + tn + (q ? 2 : 0)
        if p <= end
            out.topic := StrGet(st.buf.Ptr + at + 2, tn, "UTF-8")
    }
    if end > p
        out.body := Buffer(end - p), DllCall("RtlMoveMemory", "ptr", out.body, "ptr", st.buf.Ptr + p, "uptr", end - p)
    st.n -= end, st.n ? DllCall("RtlMoveMemory", "ptr", st.buf, "ptr", st.buf.Ptr + end, "uptr", st.n) : 0
    return out
}
HMHealth(gr) {
    at := []
    for y in [7, 11, 15] {
        n := 0
        loop gr.w
            if BLIsFill("health", NumGet(gr.buf, (y * gr.w + A_Index - 1) * 4, "uint"))
                n := A_Index
        at.Push(n)
    }
    lo := Min(at*), hi := Max(at*)
    return hi - lo > 12 ? "" : Min(100, Ceil(hi * 100 / gr.w))
}
