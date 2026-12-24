global CTShapes := [
    "00000000000000000000002BEE800000CE9BF60003F600BD0006F1007F0007F0006F2006F1007F1004F500BD0000CE9BF700002BEE80000000000000",
    "000000000000001650000007EFD000000DBED00000030DD00000000DD00000000DD00000000DD00000000DD00000000DD00000000550000000000000",
    "000000000000000000000008EE9100009FA9EB000076007F00000002CC0000006ED2000009F80000006F50000000CD88881001FFFFFF100000000000",
    "00000000000003773000008FFFF600008B35FC00000002FB000002FFD10000019BF900001000AF1001B934DF1000BFFFF70000047730000000000000",
    "00000000000000000000000009F40000007FF4000005F9F400004F83F40003EA14F50007FFFFFF20024446F700000003F400000003F4000000000000",
    "0000000000000000000000DFFFF50000EB77720000FDED600000FE9AF500001200BB00000000AC00000003E80000A9AFD10002CEEA20000000000000",
    "000000000000005820000003FC0000000CF20000007FB9810001EFDEFB0005F900BF2005F6008F3002FD55EE00006FFFF50000025510000000000000",
    "0000000000006666650000FFFFFD00004444FC00000006F50000000DD00000005F70000000BE10000004F80000000AF2000000064000000000000000",
    "00000000000004773000008FFFF70000FE34FD0000ED11EC00003EEEE20000BFABFA0005F800AF3004FC23CF3000BFFFFA0000047740000000000000",
    "00000000000004772000009FFFF50003FC34EE0006F6009F2005F901CF1000CFFFFB0000167DF30000006F90000002ED100000036300000000000000"]

CTTile(gr, x, y) {
    ink := []
    loop 12 {
        yy := y + 1 + A_Index
        loop 10
            ink.Push(Max(0, Min(15, Round((0xF3 - (RLTGrabPix(gr, x + A_Index, yy) >> 8 & 255)) / 13.4))))
    }
    return ink
}
CTDigit(ink) {
    static seen := Map(), shapes := CTMoved()
    key := ""
    for c in ink
        key .= Format("{:X}", c)
    if seen.Has(key)
        return seen[key]
    best := 1.0e9, next := 1.0e9, d := ""
    for i, ways in shapes {
        low := 1.0e9
        for p in ways {
            far := 0
            for k, c in ink
                far += (c - p[k]) * (c - p[k])
            if far < low
                low := far
        }
        if low < best
            next := best, best := low, d := i - 1
        else
            next := Min(next, low)
    }
    if seen.Count > 200
        seen.Clear()
    return seen[key] := best / 225 < 6 && next > best * 1.6 ? d : ""
}
CTMoved() {
    out := []
    for s in CTShapes {
        p := StrSplit(s), ways := []
        At(x, y) => x >= 0 && x < 10 && y >= 0 && y < 12 ? Integer("0x" p[y * 10 + x + 1]) : 0
        for dx in [0, -0.5, 0.5, -1, 1]
            for dy in [0, -0.5, 0.5] {
                x0 := Floor(dx), y0 := Floor(dy), fx := dx - x0, fy := dy - y0, way := []
                loop 120
                    x := Mod(A_Index - 1, 10) + x0, y := (A_Index - 1) // 10 + y0
                        , way.Push(At(x, y) * (1 - fx) * (1 - fy) + At(x + 1, y) * fx * (1 - fy) + At(x, y + 1) * (1 - fx) * fy + At(x + 1, y + 1) * fx * fy)
                ways.Push(way)
            }
        out.Push(ways)
    }
    return out
}
CTPrivate(text, was := "") => RegExMatch(text, "i)Server\s*Name\s*[:;.]?\s*(\S+)", &m) ? (m[1] ~= "i)^Priv" ? true : false) : InStr(text, "Private") ? true : ""
CTRead(gr, x, y) {
    if (d := BLShift(gr, x, y)) = ""
        return ""
    n := []
    for ox in [0, 19, 32, 45] {
        if (c := CTDigit(CTTile(gr, x + ox, y + d))) = ""
            return ""
        n.Push(c)
    }
    return {lives: n[1], day: n[2] * 100 + n[3] * 10 + n[4]}
}

CTSilverBox(cx, cy, cw, ch) => {x: cx + 32, y: cy + ch - 36, w: 150, h: 30}
CTRuneBox(cx, cy, cw, ch) => {x: cx + 32, y: cy + ch - 66, w: 150, h: 30}
CTSilverText(text, glyphs) {
    t := RegExReplace(text, "[\s,.]")
    return t ~= "^\d{1,7}$" && StrLen(t) = glyphs.Length && glyphs[1].x <= 14 ? Integer(t) : -1
}
