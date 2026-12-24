IKBest(cards, name) {
    best := 0, bestD := 99, want := LNClean(name)
    for i, c in cards {
        if c.name = "" || LNMatch(RegExReplace(c.name, "i)\s*\bx?\d+$"), [name]) = ""
            continue
        d := LNDist(LNClean(RegExReplace(c.name, "i)\s*\bx?\d+$")), want)
        if d < bestD
            best := i, bestD := d
    }
    return best
}
IKSig(gr, px, py) {
    crc := 0
    loop 54
        crc := DllCall("ntdll\RtlComputeCrc32", "uint", crc, "ptr", gr.buf.Ptr + ((py + 3 + A_Index) * gr.w + px + 4) * 4, "uint", 216, "uint")
    return crc
}
