global HRGlyphs := Map("1", "..+##+..|..###+..|...+#...|...+#+..|...+#+..|...+#+..|..+##++.|..#####.", "2", "..###+..|.+#+##..|....+#+.|....+#..|....##..|...##...|..###++.|.+#####."
    , "3", "..+##+..|..#+##+.|....+#+.|...###..|...+##+.|.....##.|.+#+##+.|..###+..", "4", "...+##..|...###..|..+###..|..##+#..|.+#.+#..|.######.|..++##+.|....+#.."
    , "5", "..####+.|..##++..|..#+....|..####..|..+++#+.|.....##.|.+#+##+.|..###+..", "6", "...###+.|..##+#+.|.+#+....|.+####..|.+##+##.|.+#+.##.|..##+#+.|..+###.."
    , "7", ".+#####.|.++++#+.|....##..|....#+..|...+#...|...##...|...##...|...##...", "8", "..+##+..|..##+#+.|..#+.#+.|..####..|..####+.|.+#..##.|.+#++##.|..+###.."
    , "9", "..+##+..|.+#+##+.|.+#..#+.|.+#++##.|..#####.|.....#+.|...#+##.|..###+..", "0", "..+##+..|..##+#+.|.+#+.##.|.+#..##.|.+#..##.|.+#+.##.|..##+#+.|..+##+.."
    , "-", "........|........|........|........|..+##+..|........|........|........", "=", "........|........|.+#####.|..++....|........|.+#####.|...+....|........")

HRBox(cx, cy, cw, ch) => {x: cx + cw // 2 - 431, y: cy + ch - 81, w: 864, h: 80}
HRNew() => {shift: 0, phase: 0, keys: Map()}
HRCrc(gr, x, y, w, h) {
    c := 0, x1 := Max(0, x), x2 := Min(gr.w, x + w)
    if x2 <= x1
        return 0
    loop h
        if y + A_Index <= gr.h
            c := DllCall("ntdll\RtlComputeCrc32", "uint", c, "ptr", gr.buf.Ptr + ((y + A_Index - 1) * gr.w + x1) * 4, "uint", (x2 - x1) * 4, "uint")
    return c
}
HRLook(gr, st, x0 := 0, x1 := 864) {
    out := [], st.shift := HBShift(gr, 0, 0, st.shift), st.phase := HBPhase(gr, 0, st.shift, st.phase)
    loop HBCells(st.phase) {
        x := st.phase + (A_Index - 1) * HBW
        if (s := HBState(gr, x, st.shift, x0, x1)) < 0
            continue
        k := HRCrc(gr, x + 28, st.shift + 4, 14, 13)
        if !st.keys.Has(k) {
            if st.keys.Count > 300
                st.keys.Clear()
            st.keys[k] := HRKey(gr, x, st.shift)
        }
        out.Push({x: x, y: st.shift, sel: s = 1, key: st.keys[k], sig: HRCrc(gr, x + 8, st.shift + 20, 56, 43) "|" s})
    }
    return out
}
HRKey(gr, x, y) {
    ink := Map(), best := "", bad := 99, second := 99
    loop 14 {
        r := A_Index + 2
        loop 12 {
            c := A_Index + 28, p := RLTGrabPix(gr, x + c, y + r)
            ink[r * 100 + c] := (p >> 16 & 255) < 165
        }
    }
    for key, g in HRGlyphs {
        rows := StrSplit(g, "|"), one := 99
        for dy in [0, -1, 1, -2, 2]
            for dx in [0, -1, 1] {
                n := 0
                for ry, row in rows
                    loop parse row
                        if A_LoopField != "+" && ink.Get((6 + ry + dy) * 100 + 30 + A_Index + dx, 0) != (A_LoopField = "#")
                            if ++n >= one
                                break 2
                one := Min(one, n)
            }
        if one < bad
            second := bad, bad := one, best := key
        else if one < second
            second := one
    }
    return bad <= 6 && second > bad ? best : ""
}
HRRead(gr, x, y) {
    x1 := Max(0, x + 5), x2 := Min(gr.w, x + 67), w := x2 - x1, h := 45, one := {w: w, h: h, buf: Buffer(w * h * 4)}
    if w < 30
        return ""
    loop h
        DllCall("RtlMoveMemory", "ptr", one.buf.Ptr + (A_Index - 1) * w * 4, "ptr", gr.buf.Ptr + ((y + 18 + A_Index) * gr.w + x1) * 4, "uptr", w * 4)
    return IsObject(r := OCRRead(one, 3)) ? Trim(StrReplace(StrReplace(r.text, "`r"), "`n", " ")) : ""
}
HRName(text, names) => (n := LNMatch(text, names)) != "" ? n : StrLen(LNClean(text)) < 2 ? "" : Trim(RegExReplace(text, "[|~;=\r\n]"))
