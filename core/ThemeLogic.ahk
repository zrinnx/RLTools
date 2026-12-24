global TMRoles := [["panel", "PANELS", 0x2A1F14], ["border", "BORDERS", 0xE6AB71], ["button", "BUTTONS", 0xF4D4AC], ["ink", "BUTTON TEXT", 0x2F2912]
    , ["head", "HEADINGS", 0xFFDDA2], ["text", "SMALL TEXT", 0xC9B79C], ["on", "SWITCHED ON", 0xFAECDA]]
global TMPairs := [["panel", "border", [0x423529, 0x322619, 0x2C2116, 0x33271C, 0x3A2D20, 0x3A2D22, 0x3A2C1E, 0x3E2F1F, 0x46341F, 0x4A3522, 0x4A3821, 0x4A3822, 0x4A3A28
        , 0x4A3B2C, 0x423222, 0x46351F, 0x5C4530, 0x5A452E, 0x5A4C3C, 0x574633, 0x6B5038, 0x6B5A47, 0x7A6746, 0x33240C
        , 0x7E5E40, 0xA67E4E, 0x9A7448, 0x8A6A44]]
    , ["panel", "black", [0x1A130C, 0x1B130B, 0x17110B, 0x120D08, 0x0C0805, 0x1E160E, 0x1E150D, 0x1C120A, 0x160F08, 0x231910, 0x21180F, 0x231A11, 0x241A10]]
    , ["panel", "text", [0x8A7656, 0x8F7F6E, 0x9C8B74, 0x9A8B78, 0x8A7A66, 0xB8A488, 0xB9A88F]]
    , ["text", "white", [0xD9C7A8, 0xE8D9C0, 0xE6D6C0, 0xE0CBA8, 0xD2BFA0, 0xF1E6CF, 0xE8DCC8, 0xFFF1DC, 0xFFF8EE, 0xFFF3E2, 0xC9B89A]]
    , ["border", "black", [0xC99764]], ["border", "head", [0xDDB98A, 0xE5B779]]
    , ["button", "ink", [0xDFC29D, 0xC9AF8E, 0xE9C9A2, 0xD3B791, 0xBFA584, 0xAB9478, 0x8D7A63, 0xC9B8A0, 0x7A6A55, 0x5A4A36, 0x4F4234]]
    , ["on", "ink", [0xE3CBAE]]
    , ["head", "white", [0xFFE9BE]]]
global TMReady := [["ROGUE LINEAGE", ""]
    , ["BLOOD", "panel:1A1214/border:B8383C/button:D9C2B8/ink:2A1012/head:E8484A/text:B8A6A2/on:F06A5A"]
    , ["NIGHT", "panel:10131C/border:5A7CC8/button:C8D2E6/ink:141C30/head:F2C46A/text:9AA4BC/on:7FA8FF"]
    , ["FOREST", "panel:121812/border:6E9E50/button:D8D0B0/ink:1E2414/head:E0B860/text:A6B096/on:9ED46A"]
    , ["VOID", "panel:120E1C/border:8A5CDC/button:D6CCE8/ink:1E1430/head:4FE0C8/text:A79CC0/on:C08AFF"]
    , ["FROST", "panel:101A20/border:6AAFC8/button:E6F0F4/ink:12242C/head:FFFFFF/text:9DB4BE/on:8FE0FF"]
    , ["TIDE", "panel:0C171A/border:2AA898/button:D8E8E2/ink:0E2624/head:FF9A6A/text:8FB0AA/on:3FD6C0"]
    , ["ROSE", "panel:1E1418/border:C8708F/button:F0DCE2/ink:3A1A26/head:FFD08A/text:C2A6B0/on:FF8FB8"]
    , ["IRON", "panel:18191B/border:8C9199/button:C9CDD3/ink:1E2125/head:E8833A/text:A3A8AF/on:F0A060"]
    , ["MIDNIGHT", "panel:0E0E12/border:55565E/button:2E2F38/ink:ECECF2/head:FFFFFF/text:A6A7B2/on:4E5A9C"]
    , ["PAPER", "panel:EFE4CE/border:A8794A/button:FFF8EA/ink:3A2A16/head:6E4418/text:7A6446/on:E6C48E"]]

global TMWas := Map("panel:0E0E12/border:55565E/button:2E2F38/ink:ECECF2/head:FFFFFF/text:A6A7B2/on:3C3E4C", "MIDNIGHT"
    , "panel:1E0A0C/border:C23A3A/button:E8B4A8/ink:3A0A0C/head:FFB09A/text:D0A098/on:FFE6DE", "BLOOD"
    , "panel:101828/border:6F8FE0/button:C9D8F0/ink:14203A/head:BFD4FF/text:9FB2D6/on:F2F6FF", "NIGHT"
    , "panel:142016/border:7FB468/button:D2E4BC/ink:1C3018/head:D6F0A8/text:A8C098/on:F4FAE8", "FOREST"
    , "panel:180C2C/border:9A5FE8/button:D8C4F4/ink:2A1448/head:E4CCFF/text:B49CD4/on:F8F0FF", "VOID"
    , "panel:12242C/border:78C8E0/button:CDEAF2/ink:12323E/head:C4F4FF/text:98BCC8/on:F2FCFF", "FROST"
    , "panel:0B1F24/border:2FB5A5/button:BFEDE6/ink:0C2E2B/head:8FF5E4/text:8FBFB8/on:F0FFFC", "TIDE"
    , "panel:2A141E/border:E889AE/button:F6CBDA/ink:481828/head:FFC2D8/text:D6A4B6/on:FFF0F5", "ROSE"
    , "panel:1C1D20/border:9AA0A8/button:D4D7DC/ink:24272C/head:F0F2F5/text:AEB3BA/on:FFFFFF", "IRON")
TMRead(text) {
    if TMWas.Has(text)
        for r in TMReady
            if r[1] = TMWas[text]
                text := r[2]
    out := Map()
    for r in TMRoles
        out[r[1]] := r[3]
    for p in StrSplit(text, "/")
        if RegExMatch(Trim(p), "i)^(\w+):([0-9A-F]{6})$", &m) && out.Has(StrLower(m[1]))
            out[StrLower(m[1])] := Integer("0x" m[2])
    return out
}
TMText(roles) {
    s := ""
    for r in TMRoles
        if roles[r[1]] != r[3]
            s .= (s = "" ? "" : "/") r[1] ":" Format("{:06X}", roles[r[1]])
    return s
}
TMMix(a, b, t) {
    c := 0
    for sh in [16, 8, 0]
        c |= Max(0, Min(255, Round((a >> sh & 255) + ((b >> sh & 255) - (a >> sh & 255)) * t))) << sh
    return c
}
TMShare(c, a, b) {
    n := 0, d := 0
    for sh in [16, 8, 0]
        u := (b >> sh & 255) - (a >> sh & 255), n += ((c >> sh & 255) - (a >> sh & 255)) * u, d += u * u
    return d ? Max(0, Min(1, n / d)) : 0
}
TMLight(c) => ((c >> 16 & 255) * 299 + (c >> 8 & 255) * 587 + (c & 255) * 114) // 1000
global TMSteps := Map("panel|border", [0, 0.16, 0.36, 0.62, 1], "panel|black", [0, 0.5, 1], "panel|text", [0.6, 1], "text|white", [0, 0.5, 1]
    , "border|black", [0.25], "border|head", [0.5], "button|ink", [0, 0.2, 0.45, 1], "on|ink", [0.15], "head|white", [0.3])
TMStep(t, steps) {
    best := steps[1]
    for s in steps
        if Abs(s - t) < Abs(best - t)
            best := s
    return best
}
TMApart(a, b, t, far := 14) {
    if t <= 0 || t >= 1
        return TMMix(a, b, t)
    loop 6 {
        m := TMMix(a, b, t)
        if Abs(TMLight(m) - TMLight(a)) >= far && Abs(TMLight(m) - TMLight(b)) >= far || Abs(TMLight(a) - TMLight(b)) < 2 * far
            return m
        t := Abs(TMLight(m) - TMLight(a)) < far ? Min(0.9, t + 0.08) : Max(0.1, t - 0.08)
    }
    return TMMix(a, b, t)
}
TMTable(roles, steps := true) {
    if TMText(roles) = ""
        return ""
    was := Map("black", 0, "white", 0xFFFFFF), now := Map("black", 0, "white", TMLight(roles["panel"]) > 128 ? 0 : 0xFFFFFF), out := Map()
    for r in TMRoles
        was[r[1]] := r[3], now[r[1]] := roles[r[1]], out[r[3]] := roles[r[1]]
    if TMLight(roles["panel"]) > 128
        out["light"] := true
    for p in TMPairs
        for c in p[3]
            t := TMShare(c, was[p[1]], was[p[2]]), out[c] := steps ? TMApart(now[p[1]], now[p[2]], TMStep(t, TMSteps[p[1] "|" p[2]])) : TMMix(now[p[1]], now[p[2]], t)
    return out
}
TMWords(roles) {
    out := Map()
    if TMText(roles) = ""
        return out
    for r in TMRoles
        if (r[1] = "button" || r[1] = "on") && !TMReads(roles[r[1]], roles["panel"], 110)
            out[r[3]] := roles["head"]
    return out
}
TMReads(a, b, far := 60) => Abs(TMLight(a) - TMLight(b)) >= far
TMClear(c, back) {
    loop 10
        if Abs(TMLight(m := TMMix(c, back > 128 ? 0 : 0xFFFFFF, (A_Index - 1) / 10)) - back) >= 85
            return m
    return back > 128 ? 0 : 0xFFFFFF
}
TMWarn(roles) {
    for p in [["ink", "button"], ["ink", "on"], ["head", "panel"], ["text", "panel"]]
        if !TMReads(roles[p[1]], roles[p[2]]) {
            for r in TMRoles
                a := r[1] = p[1] ? r[2] : a ?? "", b := r[1] = p[2] ? r[2] : b ?? ""
            return a " is hard to read on " b
        }
    return ""
}
