global YALX, YALW, YAPX, YAPW, YADim := 0xFFC9B79C
YALWide(list, side) {
    global YALX := 16, YALW := 372 + list, YAPX := 402 + list, YAPW := 346 + side
}
global YASpots := []
global YATags := {art: 0xFF2E7A74, race: 0xFF4A6E8A, class: 0xFF8A3A2A, sub: 0xFF4E7A3A, flag: 0xFF7A4E9A, bank: 0xFFA8781E, shared: 0xFFB8487E, edict: "gold", castle: 0xFF8A6A44, none: 0xFF4A3A28}
global YAColors := [["RED", 0xFFD0402E], ["ORANGE", 0xFFE88A2E], ["YELLOW", 0xFFF2D04A], ["GREEN", 0xFF4E9A3A], ["TEAL", 0xFF3AA89A], ["BLUE", 0xFF4A86D8], ["PURPLE", 0xFF9A5AD0], ["PINK", 0xFFE87AB0], ["WHITE", 0xFFFFF8EE]]
global YATwo := ["................................","................................","...................KKKKKK.......","..................KKKKKKKK......"
    , "..........KKKK...KKBBBBBBKK.....","........KKKKKKKKKKBCCCBBBBKK....",".......KKKMMMMKKKBCCCCCBBBBKK...","......KKMMMMMMMMKKCCCCCBBBBKK..."
    , ".....KKMMLLLMMMMMKKCCCCBBBBKK...",".....KKMLLLLLMMMMKKCCCBBBBDKK...","....KKMMLLLLLMMMMMKKBBBBBDDKK...","....KKMMLLLLLMMMMMKKBBBBDDDKK..."
    , "....KKMMMLLLMMMMMNKKBBBDDDKK....","....KKMMMMMMMMMMNNKKBBDDDKK.....",".....KKMMMMMMMMNNKKKKKKKKK......",".....KKMMMMMMMNNNKKKKKKKK......."
    , "......KKMMMMMNNNKK.KKKKKK.......",".......KKKMMNNKKK.KKKKKKKK......","........KKKKKKKK.KKCCCBBBKK.....","........KKKKKKKKKKCBBBBBBBKK...."
    , "......KKKKKKKKKKKKBBBBBBBBBKK...",".....KKKLLLLMMMMKKKBBBBBBBBDKK..","....KKLLMMMMMMMMMNKKBBBBBBBDDKK.","...KKLMMMMMMMMMMMNNKKBBBBBBDDKK."
    , "...KKMMMMMMMMMMMMNNKKBBBBBBDDKK.","..KKLMMMMMMMMMMMMNNNKKBBBBBDDDKK",".KKLMMMMMMMMMMMMMNNNNKKBBBBDDDKK",".KKMMMMMMMMMMMMMMNNNNKKBBBBDDDKK"
    , ".KKNNNNNNNNNNNNNNNNNNKKDDDDDDDKK",".KKNNNNNNNNNNNNNNNNNNKKDDDDDDDKK","..KKKKKKKKKKKKKKKKKKKKKKKKKKKKK.","...KKKKKKKKKKKKKKKKKKKKKKKKKKK.."]
global YAStar := ["....K....", "...KKK...", "KKKKKKKKK", ".KKKKKKK.", "..KKKKK..", ".KKK.KKK.", ".K.....K."]

YABtn(g, z, label, x, y, w, h, kind := "normal", size := 11) {
    RLTZones["ya:" z] := [x, y, w, h]
    RLBox(g, x, y, w, h, RLTHz = "ya:" z ? "hover" : kind), RLTextFit(g, label, x + 3, y, w - 6, h, size, RL.ink, 1, 8)
}
YACard(g, x, y, w, h, lit := false, hot := false) {
    RLChamfer(g, x + 3, y + 4, w, h, 4, 0x60000000), RLChamfer(g, x + 1, y + 2, w, h, 4, 0x50000000)
    RLChamfer(g, x, y, w, h, 4, lit ? RL.copper : hot ? 0xFFA67E4E : 0xFF7E5E40), RLChamfer(g, x + 1, y + 1, w - 2, h - 2, 3, lit ? 0xFF4A3821 : hot ? 0xFF423222 : 0xFF3A2C1E)
    for i, a in [0x22, 0x18, 0x10, 0x0A, 0x05]
        RLChamfer(g, x + 2, y + 1 + i, w - 4, 1, 0, a << 24 | 0xFFE9BE)
    RLChamfer(g, x + 4, y + 1, w - 8, 1, 0, 0x50FFE9BE), RLChamfer(g, x + 2, y + h - 14, w - 4, 12, 2, 0x22000000), RLChamfer(g, x + 3, y + h - 2, w - 6, 1, 0, 0x50000000)
}
YATagW(g, s, how := "") => Round(RLTextWidth(g, s, how = "" ? 10 : how[1])) + (how = "" ? 14 : how[2])
YATag(g, s, x, y, c, hot := false, how := "") {
    w := YATagW(g, s, how), gold := c = "gold"
    RLChamfer(g, x, y, w, 18, 3, hot ? (gold ? 0xFFFFFFFF : RL.gold) : RL.dark)
    if gold {
        RLChamfer(g, x + 1, y + 1, w - 2, 16, 2, 0xFF9A6412)
        for i, b in [0xFFFFF6C8, 0xFFFFE88A, 0xFFFBD75A, 0xFFF5C93F, 0xFFEBB82F, 0xFFDDA424, 0xFFCC901B]
            RLChamfer(g, x + 2, y + i * 2, w - 4, 2, 0, b)
        loop 7
            RLChamfer(g, x + w - 8 - A_Index, y + A_Index * 2, 3, 2, 0, 0xA0FFFFFF)
        RLChamfer(g, x + 4, y + 3, 1, 3, 0, 0xFFFFFFFF), RLChamfer(g, x + 3, y + 4, 3, 1, 0, 0xFFFFFFFF)
    } else {
        if !hot && YADark(c)
            RLChamfer(g, x, y, w, 18, 3, 0xFF9C8B74)
        RLChamfer(g, x + 1, y + 1, w - 2, 16, 2, c), RLChamfer(g, x + 3, y + 1, w - 6, 1, 0, 0x50FFFFFF)
    }
    RLText(g, s, x, y, w, 18, how = "" ? 10 : how[1], gold ? 0xFF3A2206 : 0xFFFFF8EE)
    return x + w + (how = "" ? 5 : how[3])
}
YAFit(g, tags, w) {
    for how in [[10, 14, 5], [10, 9, 4], [9, 8, 3], [9, 6, 2]] {
        rows := [[]], x := 0, used := how
        for t in tags {
            tw := YATagW(g, t[1], how)
            if x && x + tw > w
                rows.Push([]), x := 0
            rows[rows.Length].Push(t), x += tw + how[3]
        }
        if rows.Length = 1
            break
    }
    return {how: used, rows: rows}
}
YADark(c) => IsInteger(c) && ((c >> 16 & 255) * 3 + (c >> 8 & 255) * 6 + (c & 255)) < 450
YATagRows(g, fit, x, y, step) {
    for row in fit.rows {
        tx := x
        for t in row
            tx := YATag(g, t[1], tx, y, t[2], , fit.how)
        y += step
    }
}
YAIconTwo(g, x, y, size) {
    static bmp := 0
    if RLCut(g, y, size)
        return
    if !bmp {
        pal := Map("K", 0xFF1C120A, "M", YATags.shared, "L", 0xFFF2A0C4, "N", 0xFF8A2E5C, "B", 0xFF94396A, "C", 0xFFC96C9A, "D", 0xFF6B2449)
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", 32, "int", 32, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bmp)
        for ry, row in YATwo
            loop parse row
                if pal.Has(A_LoopField)
                    DllCall("gdiplus\GdipBitmapSetPixel", "ptr", bmp, "int", A_Index - 1, "int", ry - 1, "uint", pal[A_LoopField])
    }
    im := 0, pm := 0, DllCall("gdiplus\GdipGetInterpolationMode", "ptr", g, "int*", &im), DllCall("gdiplus\GdipGetPixelOffsetMode", "ptr", g, "int*", &pm)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 7), DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", g, "ptr", bmp, "int", x, "int", y, "int", size, "int", size)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", im), DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", pm)
}
YANamed(g, v, x, y, w, h, size, argb, least := 10) {
    two := YAHasFlag(v, "SHARED"), room := w - (two ? 20 : 0), s := YATitle(v), nw := Min(room, Round(RLTextWidth(g, s, size)) + 5)
    RLTextFit(g, s, x, y, nw, h, size, argb, 0, least)
    if two
        YAIconTwo(g, x + nw + 1, y + (h - 16) // 2, 16)
    return x + nw + (two ? 20 : 0)
}
YAScreenIcon(g, x, y) => RLPixelArt(g, ["KKKKKKKKKKKKK", "KGGGGGGGGGGGK", "KGWWGGGGGGGGK", "KGWGGGGGGGGGK", "KGGGGGGGGGGGK", "KGGGGGGGGGGGK", "KKKKKKKKKKKKK", ".....KKK.....", "...KKKKKKK..."], x, y, 1, Map("K", 0xFF7BE06C, "G", 0xFF2E6B2A, "W", 0xFFD8FFD0))
YAFoldHead(g, k, s, x, y, w, &yy) {
    open := InStr("," IniRead(RLTINI, "Accounts", "Open", "") ",", "," k ",")
    z := "ya:s:fold:" k, RLTZones[z] := [x + 10, y, w - 20, 22]
    if RLTHz = z
        RLChamfer(g, x + 10, y, w - 20, 22, 2, 0x18FFFFFF)
    RLHeader(g, (open ? "▾ " : "▸ ") s, x + 14, y + 1, w - 28, 12), yy := y + (open ? 25 : 28)
    return open
}
YADot(g, x, y, on) => (RLChamfer(g, x, y, 10, 10, 2, RL.dark), RLChamfer(g, x + 1, y + 1, 8, 8, 2, on ? 0xFF55B84A : 0xFF6B5A47))
YATick(g, x, y, on, hot) {
    RLBox(g, x, y, 18, 18, hot ? "hover" : "input")
    if on
        RLText(g, "✓", x, y - 1, 18, 18, 13, 0xFF2E6B1E)
}
YADrawStar(g, z, v, x, y) => (RLTZones["ya:" z] := [x - 5, y - 6, 28, 26]
    , RLPixelArt(g, YAStar, x, y, 2, Map("K", YAV(v, "Account|Star") = 1 ? RL.gold : RLTHz = "ya:" z ? 0xFFB9A88F : 0xFF6B5038)))
YATagsOf(v, castle := false) {
    out := []
    if YAV(v, "Account|Edict") != ""
        out.Push([StrUpper(YAV(v, "Account|Edict")), YATags.edict, "edict"])
    if (t := YACastleText(v)) != "" && castle
        out.Push(["CASTLE " t, YATags.castle, ""])
    for t in [["Account|Race", YATags.race, "race"], ["Account|Class", YATags.class, "class"], ["Account|Sub", YATags.sub, "sub"]]
        if YAV(v, t[1]) != ""
            out.Push([StrUpper(YAV(v, t[1])), t[2], t[3]])
    for what in ["shared", "art", "vampire", "for", "own"]
        for f in YAFlags(v)
            if YAFlagKind(f) = what
                out.Push([StrUpper(f), f = "BANK" ? YATags.bank : what = "vampire" ? YATags.race : what = "art" ? YATags.art : what = "shared" ? YATags.shared : what = "own" ? YATagColor(f) : YATags.flag, "tag:" what (what = "own" ? ":" f : "")])
    return out
}
YALives(v) => YAKhei(v) ? (YAV(v, "Life|Chance") = "" ? "" : YAV(v, "Life|Chance") " % death") : YAV(v, "Life|Lives") = "" ? "" : YAMany(YAN(v, "Life|Lives"), "life", "lives")
YACastleText(v) => (s := YACastle(v, A_NowUTC)) ? YAClock(s) : ""

YASub() => YAMany(YAAll().Length, "account", "accounts") (RMOn() ? ", " RMOpenCount() " open" : "")
global YARings := [".....OOO.....", "...OO...OO...", "..O.......O..", ".O..YYYYY..O.", ".O.Y.....Y.O.", "O..Y.III.Y..O", "O..Y.I.I.Y..O", "O..Y.III.Y..O", ".O.Y.....Y.O.", ".O..YYYYY..O.", "..O.......O..", "...OO...OO...", ".....OOO....."]
YADrawHead(g) {
    if IsObject(YAPlanned)
        return
    x := RLTWinW - 16
    for b in [["add", "+ ADD ▾", 68, "normal"], ["view", "VIEW ▾", 56, YASmall ? "selected" : "normal"], ["sort", "SORT: " YASortBy " ▾", 104, "normal"], ["show", "SHOW: " (YAShow = "" ? "ALL" : StrUpper(YAShow)) " ▾", 92, YAShow = "" ? "normal" : "selected"], ["fnew", "+ FOLDER", 72, "normal"]]
        if !RLTSimple || b[1] != "view" && b[1] != "fnew"
            x -= b[3], YABtn(g, b[1], b[2], x, 56, b[3], 28, b[4], 12), x -= 6
    if (n := YAPds().Length) || ABAccs(false).Length {
        s := "PDs: " n, pw := 27 + Round(RLTextWidth(g, s, 12)), px := Min(x - pw - 2, RLTSide + 40 + Round(RLTextWidth(g, "ACCOUNTS", 19)) + Round(RLTextWidth(g, YASub(), 12)))
        YAPlate(g, px, 60, pw, 20, 0xFF8A5A22, 0xFF2A1608), RLPixelArt(g, YARings, px + 5, 63, 1, YAFire), RLText(g, s, px + 21, 60, pw - 20, 20, 12, 0xFFFFC46A, 0)
    }
}
YADrawPlaying(g, x, y, w) {
    if !IsObject(a := YACur())
        return
    RLTZones["ya:play"] := [x, y, w, 28], hot := RLTHz = "ya:play"
    on := RMOn() ? RMWindow(a.v) : WinExist("ahk_exe RobloxPlayerBeta.exe")
    RLText(g, "Playing:", x, y, 56, 28, 12, YADim, 0), YADot(g, x + 54, y + 9, on)
    RLTextFit(g, on ? YATitle(a.v) : "nobody", x + 70, y, w - 70, 28, 14, hot ? 0xFFFFFFFF : on ? RL.gold : YADim, 0, 9)
}

YARender(g, y, sc := 0) {
    if IsObject(YAPlanned)
        return YADrawPlan(g, y)
    list := YAAll(), y -= 4, x := YALX, w := YALW
    if RLTPreviewFile = ""
        SetTimer RMKeepFresh, -10
    if !RMOn() && (!RLTSimple || !list.Length)
        YABtn(g, "bring", "BRING OVER YOUR ACCOUNTS", x, y, w, 30, "selected", 12), y += 38
    else if RMOn() && left := YASources().Length
        YABtn(g, "bring", "BRING OVER WHAT RLTOOLS HAS (" left ")", x, y, w, 30, "normal", 12), y += 38
    if (due := RSDueLine()) != ""
        RLTextFit(g, due, x + 4, y, w - 8, 18, 11, RL.gold, 0, 8), y += 22
    if !RLTSimple && ((kd := YAKDTotal(YAAll())).kills || kd.deaths)
        RLTextFit(g, "All accounts: " YAMany(kd.kills, "kill", "kills") ", " YAMany(kd.deaths, "death", "deaths") " (ULTRA, UBER, MAIN)  ·  K/D " YAKD(kd.kills, kd.deaths), x + 4, y, w - 8, 18, 11, RL.sub, 0, 8), y += 22
    says := YASaid != "" ? YASaid : YABad ? YAMany(YABad, "account's file is", "accounts' files are") " damaged and can't be shown. The one from before is beside it in data\accounts (.bak)." : ""
    if says != "" {
        for line in RLTWrap(g, [says], w - 12, 12)
            RLText(g, line, x + 4, y, w, 18, 12, YASaid != "" ? RL.gold : 0xFFE8836B, 0), y += 18
        y += 6
    }
    groups := YAGroups(list, YAShow, YASortBy, YAMade(), YAOrder())
    global YASpots := []
    for grp in groups {
        head := {kind: "folder", key: grp.folder, folder: "", y: y, all: 34}
        if grp.folder != "" || groups.Length > 1
            YASpots.Push(head), YADrawFolder(g, x, y, w, grp), y += 34
        if YAIsShut(grp.folder) && groups.Length > 1
            continue
        for a in grp.items
            YASpots.Push({kind: "card", key: a.id, folder: grp.folder, y: y, all: high := YALay(g, a.v, w).all}), YADrawRow(g, y, a, x, w), y += high
        if !grp.items.Length
            RLText(g, "Empty. Drag accounts onto it, or click +.", x + 12, y - 2, w - 24, 20, 12, YADim, 0), y += 24
        head.all := y - head.y
    }
    YADrawDrag(g, x, w)
    if !list.Length
        for line in ["Your accounts live here: class, lives, kills, the day's", "gacha roll, Castle Rock and a description.", "Connect Roblox Account Manager and they come in by", "themselves, or click + ADD and type their names."]
            RLText(g, line, x + 4, y, w, 20, 12, YADim, 0), y += 20
    else if !groups.Length
        RLText(g, "No account has that.", x + 4, y, w, 22, 12, YADim, 0), y += 24
    YADrawSheet(g)
    return y
}
YADrawDrag(g, x, w) {
    if !IsObject(d := YADragging)
        return
    Edge(y, h) => (RLChamfer(g, x, y, w, 2, 0, RL.gold), RLChamfer(g, x, y + h - 2, w, 2, 0, RL.gold), RLChamfer(g, x, y, 2, h, 0, RL.gold), RLChamfer(g, x + w - 2, y, 2, h, 0, RL.gold))
    for s in YASpots {
        if (s.key = d.id || d.what != "folder" && YASel.Has(d.id) && YASel.Has(s.key)) && s.kind = (d.what = "folder" ? "folder" : "card")
            Edge(s.y, s.kind = "folder" ? 28 : s.all - (YASmall ? 4 : 6))
        if !IsObject(d.to)
            continue
        if d.to.by != "" && s.key = d.to.by && s.kind = (d.what = "folder" ? "folder" : "card")
            ly := d.to.after ? s.y + s.all - 5 : s.y - 5, RLChamfer(g, x - 4, ly - 1, w + 8, 6, 2, RL.dark), RLChamfer(g, x - 3, ly, w + 6, 4, 1, RL.gold)
        else if d.to.by = "" && s.kind = "folder" && s.key = d.to.folder
            Edge(s.y, 28)
    }
}
YADrawFolder(g, x, y, w, grp) {
    f := grp.folder, z := "ya:folder:" f, hot := RLTHz = z, shut := YAIsShut(f), RLTZones[z] := [x, y, w, 28]
    col := f = "" ? 0 : YAFolderColor(f)
    RLChamfer(g, x, y, w, 28, 3, hot ? RL.copper : col ? col : 0xFF6B5038), RLChamfer(g, x + 1, y + 1, w - 2, 26, 2, hot ? 0xFF3E2F1F : 0xFF241A10)
    if col
        RLChamfer(g, x + 1, y + 1, w - 2, 26, 2, 0x30000000 | col & 0xFFFFFF), RLChamfer(g, x + 3, y + 4, 3, 20, 0, col)
    RLPixelArt(g, shut ? ["K..", "KK.", "KKK", "KK.", "K.."] : ["KKKKK", ".KKK.", "..K.."], x + 10, shut ? y + 9 : y + 11, 2, Map("K", RL.gold))
    nm := f = "" ? "NO FOLDER" : StrUpper(f), rw := (f = "" ? 10 : RLTSimple ? 34 : 136) + (go := RMOn() && grp.items.Length ? 82 : 0)
    if go
        YALaunchBtn(g, "flaunch:" f, "fhow:" f, x + w - (f = "" ? 80 : RLTSimple ? 112 : 214), y + 3, 78, 22, 10, , "normal")
    RLTextFit(g, nm "  (" grp.items.Length ")", x + 28, y, w - 34 - rw, 28, 13, RL.gold, 0, 9)
    if f = ""
        return
    if RLTSimple
        return YABtn(g, "fmore:" f, "...", x + w - 30, y + 3, 26, 22, , 12)
    YABtn(g, "fcol:" f, "", x + w - 132, y + 3, 22, 22), RLChamfer(g, x + w - 126, y + 9, 10, 10, 1, col ? col : 0xFF6B5038)
    YABtn(g, "fadd:" f, "+", x + w - 108, y + 3, 22, 22, , 13), YABtn(g, "fname:" f, "RENAME", x + w - 84, y + 3, 56, 22, , 10), YABtn(g, "fdel:" f, "✕", x + w - 26, y + 3, 22, 22, , 10)
}
YALay(g, v, w) {
    if RLTSimple
        return {fit: {rows: []}, al: 0, ch: 44, all: 48}
    tags := YATagsOf(v, true)
    if !YASmall
        return {fit: f := YAFit(g, tags, w - 24), al: 0, ch: 100 + (f.rows.Length - 1) * 20, all: 106 + (f.rows.Length - 1) * 20}
    al := YAV(v, "Account|Alias") = "" ? 0 : Min(150, Round(RLTextWidth(g, YAAlias(v), 11)) + 8), f := YAFit(g, tags, w - 25 - al)
    if f.rows.Length > 1 && al > 70
        f := YAFit(g, tags, w - 25 - al := 70)
    return {fit: f, al: al, ch: 42 + (f.rows.Length - 1) * 19, all: 46 + (f.rows.Length - 1) * 19}
}
YADrawRow(g, y, a, x := 16, w := 0) {
    w := w ? w : YALW
    v := a.v, id := a.id, z := "ya:z:" id, lit := RLTView() = "ACCOUNTS" && (YASel.Count > 1 ? YASel.Has(id) : id = YAId && YASide = ""), lay := YALay(g, v, w), ch := lay.ch, RLTZones[z] := [x, y, w, ch]
    if RLCut(g, y, ch + 4)
        return
    YACard(g, x, y, w, ch, lit, RLTHz = z)
    zc := "ya:c:" id, c := YAColor(v), RLTZones[zc] := [x, y, 8, ch]
    if c && YAShade
        RLChamfer(g, x + 2, y + 2, w - 4, ch - 4, 3, c & 0xFFFFFF | (YADark(c) ? 0x80000000 : 0x30000000))
    if RLTHz = zc
        RLChamfer(g, x + 2, y + 5, 6, ch - 10, 1, RL.gold)
    else if c && YADark(c)
        RLChamfer(g, x + 2, y + 5, 6, ch - 10, 1, 0xFF9C8B74)
    RLChamfer(g, x + 3, y + 6, 4, ch - 12, 0, c ? c : 0xFF6B5A47)
    if seen := RMSeen(v) {
        gx := x, gy := y, gw := w, gh := ch
        for r in [[gx + 4, gy, gw - 8, 2], [gx + 4, gy + gh - 2, gw - 8, 2], [gx, gy + 4, 2, gh - 8], [gx + gw - 2, gy + 4, 2, gh - 8], [gx + 2, gy + 2, 3, 3], [gx + gw - 5, gy + 2, 3, 3], [gx + 2, gy + gh - 5, 3, 3], [gx + gw - 5, gy + gh - 5, 3, 3]]
            RLChamfer(g, r[1], r[2], r[3], r[4], 0, 0xFF63D455)
    }
    if RLTSimple
        return YADrawSimple(g, x, y, w, v, id, lit)
    if YASmall
        return YADrawSmall(g, x, y, w, v, id, lit, lay)
    YADrawStar(g, "star:" id, v, x + 12, y + 12)
    r1 := YADrawState(g, v, id, x + w - 9, y + 5), r2 := YADrawLife(g, v, x + w - 9, y + 25)
    YANamed(g, v, x + 40, y + 5, r1 - x - 46, 24, 15, lit ? RL.selFill : RL.fill), RLTextFit(g, YAUnder(v), x + 40, y + 25, r2 - x - 46, 20, 11, YADim, 0, 9)
    YATagRows(g, lay.fit, x + 12, y + 47, 20), ly := y + ch - 31
    line := YAAlias(v), own := YAV(v, "Account|Alias") != "", z := "ya:line:" id, RLTZones[z] := [x + 10, ly, w - 20, 25]
    RLBox(g, x + 10, ly, w - 20, 25, RLTHz = z ? "hover" : "input"), RLTextFit(g, line = "" ? "Give it an alias..." : line, x + 19, ly, w - 38, 25, 11, own ? RL.ink : 0xFF8A7656, 0, 9)
}

global YAFire := Map("O", 0xFFE89A2C, "Y", 0xFFF5B83A, "I", 0xFFFFD25A)
global YAHeart := ["..RR...RR..", ".RWWR.RRRR.", "RWWRRRRRRRD", "RWRRRRRRRRD", "RRRRRRRRRRD", ".RRRRRRRRD.", "..RRRRRRD..", "...RRRRD...", "....RRD....", ".....D....."]
global YASkull := ["..WWWWWWW..", ".WWWWWWWWW.", ".WKKWWWKKW.", ".WKKWWWKKW.", ".WWWWKWWWW.", "..WWWWWWW..", "...W.W.W...", "...W.W.W..."]
global YASun := [".....Y.....", ".Y...Y...Y.", "..Y.....Y..", "....YYY....", "...YYYYY...", "YY.YYYYY.YY", "...YYYYY...", "....YYY....", "..Y.....Y..", ".Y...Y...Y.", ".....Y....."]
YAPlate(g, x, y, w, h, edge, fill) => (RLChamfer(g, x, y, w, h, 3, edge), RLChamfer(g, x + 1, y + 1, w - 2, h - 2, 2, fill), RLChamfer(g, x + 3, y + 1, w - 6, 1, 0, 0x22FFFFFF))
YADrawState(g, v, id, right, y, small := false) {
    on := id = YACurId, run := RMWindow(v), seen := RMSeen(v)
    if !seen && !on && !RMOn()
        return right
    s := seen ? "ON SCREEN" : on ? "PLAYING" : run ? "RUNNING" : "CLOSED", live := run || on && !RMOn()
    c := seen ? [0xFF63D455, 0xFF12300F, 0xFFB8F7AC] : on ? [0xFFC79A3E, 0xFF33240C, RL.gold] : run ? [0xFF4E7A3A, 0xFF1B2A12, 0xFFBFE0A8] : [0xFF574633, 0xFF231910, 0xFF9C8B74]
    iw := seen ? 13 : 10, w := small ? iw + 10 : iw + 19 + Round(RLTextWidth(g, s, 10)), x := right - w, h := 18
    YAPlate(g, x, y, w, h, c[1], c[2])
    seen ? YAScreenIcon(g, x + 5, y + 5) : YADot(g, x + 5, y + 4, live)
    if !small
        RLText(g, s, x + iw + 9, y, w - iw - 11, h, 10, c[3], 0)
    return x
}
YADrawLife(g, v, right, y) {
    day := YAV(v, "Life|Day"), khei := YAKhei(v), n := khei ? YAV(v, "Life|Chance") : YAV(v, "Life|Lives"), last := YALastLife(v)
    if day = "" && n = ""
        return right
    s := n = "" ? "" : khei ? n "%" : n = 0 ? "NO LIVES" : (n = 1 ? "LIFE: " : "LIVES: ") n, sw := s = "" ? 0 : Round(RLTextWidth(g, s, 11)) + 5
    lw := n = "" ? 0 : 13 + sw, ds := "DAY " day, dw := day = "" ? 0 : 14 + Round(RLTextWidth(g, ds, 11)) + 3
    w := 10 + lw + dw + (lw && dw ? 11 : 0), x := right - w, h := 18
    YAPlate(g, x, y, w, h, last ? 0xFFE0503A : 0xFF6B5038, last ? 0xFF4A120C : 0xFF1E150D), tx := x + 6
    if n != "" {
        if khei || n = 0
            RLPixelArt(g, YASkull, tx, y + 5, 1, Map("W", 0xFFE8DCC8, "K", 0xFF1E150D))
        else
            RLPixelArt(g, YAHeart, tx, y + 4, 1, Map("R", 0xFFE0402E, "W", 0xFFFFC2B0, "D", 0xFF8E1E14))
        RLText(g, s, tx + 14, y, sw + 4, h, 11, last ? 0xFFFFB09A : RL.fill, 0), tx += 13 + sw
    }
    if dw {
        if lw
            RLChamfer(g, tx + 3, y + 4, 1, h - 8, 0, last ? 0xFF9A3A2A : 0xFF6B5038), tx += 9
        RLPixelArt(g, YASun, tx, y + 4, 1, Map("Y", 0xFFF2C94A)), RLText(g, ds, tx + 14, y, dw, h, 11, last ? 0xFFFFD9A0 : RL.gold, 0)
    }
    return x
}

YADrawSimple(g, x, y, w, v, id, lit) {
    YADrawStar(g, "star:" id, v, x + 13, y + 6), on := id = YACurId
    right := YADrawState(g, v, id, YADrawLife(g, v, x + w - 8, y + 4) - 2, y + 4, true)
    YANamed(g, v, x + 39, y + 2, right - x - 46, 22, 14, on ? RL.gold : lit ? RL.selFill : RL.fill)
    al := YAAlias(v), what := Trim(YAV(v, "Account|Race") " " YAV(v, "Account|Class")), aw := 0
    if al != "" {
        z := "ya:line:" id, aw := Min(w - 60, Round(RLTextWidth(g, al, 11)) + 8), RLTZones[z] := [x + 39, y + 23, aw, 18]
        RLTextFit(g, al, x + 39, y + 23, aw, 18, 11, RLTHz = z ? 0xFFFFFFFF : 0xFFE0CBA8, 0, 8)
    }
    if what != "" && (left := w - 52 - aw) > 40
        RLTextFit(g, (al != "" ? "·  " : "") what, x + 39 + aw, y + 23, left, 18, 11, YADim, 0, 8)
}
YADrawSmall(g, x, y, w, v, id, lit, lay) {
    YADrawStar(g, "star:" id, v, x + 13, y + 5), on := id = YACurId
    right := YADrawState(g, v, id, YADrawLife(g, v, x + w - 6, y + 3) - 2, y + 3, true)
    un := YAUnder(v), nx := YANamed(g, v, x + 39, y + 1, right - x - 46, 21, 14, on ? RL.gold : lit ? RL.selFill : RL.fill) + 6
    if (left := right - 8 - nx) > 44
        RLTextFit(g, un, nx, y + 2, left, 20, 10, YADim, 0, 8)
    if aw := lay.al {
        z := "ya:line:" id, RLTZones[z] := [x + w - 10 - aw, y + 21, aw, 18]
        RLTextFit(g, YAAlias(v), x + w - 10 - aw, y + 21, aw, 18, 11, RLTHz = z ? 0xFFFFFFFF : 0xFFE0CBA8, 2, 8)
    }
    YATagRows(g, lay.fit, x + 13, y + 21, 19)
}

YADrawSheet(g) {
    x := YAPX, y := 92, w := YAPW, h := RLTH - 108
    if YASide = "ram"
        return YADrawRam(g, x, y, w, h)
    if (ids := YAPicked()).Length
        return YADrawMany(g, ids, x, y, w, h)
    YACard(g, x, y, w, h)
    if !IsObject(a := YAShown()) {
        RLText(g, "Pick an account and everything about it is here.", x + 14, y + 10, w - 28, 24, 12, YADim, 0), YAConnectBar(g, x, y, w, h)
        return
    }
    v := a.v, id := a.id
    if YASide = "edit"
        return YADrawEdit(g, v, id, x, y, w, h)
    if YASide = "log"
        return YADrawLog(g, v, x, y, w, h)
    run := RMWindow(v), on := id = YACurId
    YADrawStar(g, "mystar:" id, v, x + 14, 106)
    YANamed(g, v, x + 42, 99, w - 146, 26, 18, RL.gold, 11)
    under := YAUnder(v), khei := YAKhei(v)
    worlds := [["gaia", "GAIA", !khei], ["khei", "KHEI", khei]]
    if under = "Gaia" || under = "Khei"
        under := ""
    both := [["edit", "EDIT"], ["log", "HISTORY"], ["build", "BUILD"]], bw := 0, bhow := [9, 8, 3], bx := x + 42
    if YAV(v, "Account|Game") = ""
        both.InsertAt(1, ["gamename", "SET IN-GAME NAME"])
    for b in both
        bw += YATagW(g, b[2], bhow) + 3
    if under != ""
        uw := Max(0, Min(Round(RLTextWidth(g, under, 11)) + 4, w - 146 - bw)), RLTextFit(g, under, bx, 121, uw, 20, 11, YADim, 0, 7), bx += uw
    for b in both
        RLTZones["ya:s:" b[1]] := [bx, 122, YATagW(g, b[2], bhow), 18], bx := YATag(g, b[2], bx, 122, YATags.none, RLTHz = "ya:s:" b[1], bhow)
    if run
        YABtn(g, "launch:" id, "SHOW", x + w - 96, 102, 40, 32, "selected", 11), YABtn(g, "stop:" id, RMSure(id) ? "SURE?" : "STOP", x + w - 54, 102, 40, 32, RMSure(id) ? "selected" : "normal", 11)
    else if RMAsked(id)
        YABtn(g, "launch:" id, "ASKED...", x + w - 96, 102, 82, 32, "disabled", 13)
    else
        YALaunchBtn(g, "launch:" id, "how:" id, x + w - 96, 102, 82, 32, 13)
    YABtn(g, "on:" id, on ? "✓ PLAYING" : "I'M ON THIS", x + w - 96, 138, 82, 24, on ? "selected" : "normal", 10)
    for b in worlds
        YABtn(g, "s:" b[1], b[2], x + w - 96 + (A_Index - 1) * 42, 166, 40, 20, b[3] ? "selected" : "normal", 9)
    tx := x + 14, ty := 148, right := x + w - 104
    Wrap(tw) {
        if tx + tw > right && tx > x + 14
            tx := x + 14, ty += 22, right := ty < 186 ? x + w - 104 : x + w - 12
    }
    tags := YATagsOf(v), how := tags.Length > 5 ? [9, 8, 3] : [10, 14, 5]
    for t in tags {
        Wrap(tw := YATagW(g, t[1], how))
        z := t[3] ":" A_Index, RLTZones["ya:s:" z] := [tx, ty, tw, 18]
        tx := YATag(g, t[1], tx, ty, t[2], RLTHz = "ya:s:" z, how)
    }
    for b in [["flags+", "+ TAG ▾"]] {
        Wrap(tw := YATagW(g, b[2]) + 4), RLTZones["ya:s:" b[1]] := [tx, ty, tw, 18]
        tx := YATag(g, b[2], tx, ty, YATags.none, RLTHz = "ya:s:" b[1])
    }
    yy := Max(204, ty + 24)
    Row(label, what, text, note) {
        RLText(g, label, x + 14, yy, 90, 26, 11, RL.gold, 0), z := "ya:type:" what ":" id, RLTZones[z] := [x + 106, yy, 48, 26]
        RLBox(g, x + 106, yy, 48, 26, RLTHz = z ? "hover" : "input"), RLTextFit(g, text = "" ? "?" : text, x + 108, yy, 44, 26, 13, text = "" ? 0xFF8A7656 : RL.ink, 1, 8)
        YABtn(g, "less:" what ":" id, "−", x + 160, yy, 24, 26, , 13), YABtn(g, "more:" what ":" id, "+", x + 187, yy, 24, 26, , 13)
        RLTextFit(g, note, x + 218, yy, w - 228, 26, 10, YADim, 0, 8)
    }
    if YAKhei(v)
        Row("DEATH %", "chance", YAV(v, "Life|Chance"), ""), yy += 30
    else
        Row("LIVES", "lives", YAV(v, "Life|Lives"), YAMissing(v) ? "" : "of " YAMaxLives(v) " at most"), YADrawPD(g, v, id, x + 218, yy, w - 232), yy += 30
    Row("DAY", "day", YAV(v, "Life|Day"), "")
    if !YAKhei(v) && YAGame.ask = id
        YABtn(g, "s:readuse", "GAME: DAY " YAGame.day ". USE IT", x + 218, yy, w - 232, 26, "selected", 10)
    else if !YAKhei(v)
        z := "ya:s:read", RLTZones[z] := [x + 218, yy, w - 232, 26], RLBox(g, x + 218, yy, w - 232, 26, RLTHz = z ? "hover" : "normal"), YATick(g, x + 223, yy + 4, YARead, false), RLTextFit(g, "FROM THE GAME", x + 244, yy, w - 262, 26, 10, RL.ink, 0, 8)
    yy += 30
    if !YAFoldHead(g, "more", "KILLS, DEATHS, GACHA, CASTLE ROCK", x, yy, w, &yy)
        goto YASheetGoes
    Row("KILLS", "total", YAN(v, "Kills|Total"), YAN(v, "Kills|Life") " this life, best " YAN(v, "Kills|Best") "  ·  K/D " YAKD(YAN(v, "Kills|Total"), YAN(v, "Life|Deaths"))), yy += 30
    Row("DEATHS", "deaths", YAN(v, "Life|Deaths"), "")
    if IsObject(YADead) && YADead.id = id
        YABtn(g, "undied", "UNDO DEATH", x + 218, yy, w - 232, 26, , 11)
    else
        YABtn(g, "died:" id, "I DIED", x + 218, yy, w - 232, 26, , 11)
    yy += 30
    if IsObject(YAWipeWas) && YAWipeWas.id = id {
        RLText(g, "LINEAGE", x + 14, yy, 110, 26, 11, RL.gold, 0)
        YABtn(g, "unwiped", "UNDO WIPE", x + 126, yy, w - 140, 26, "selected", 11), yy += 30
    } else if YAV(v, "Life|NewAsk") = 1 {
        RLTextFit(g, "NEW LINEAGE?", x + 14, yy, 110, 26, 11, 0xFFFF9050, 0, 8), bw := (w - 148) // 3
        YABtn(g, "newyes:" id, "YES", x + 126, yy, bw, 26, "selected", 11), YABtn(g, "newno:" id, "NO", x + 130 + bw, yy, bw, 26, , 11)
        YABtn(g, "newoff:" id, "DON'T ASK AGAIN", x + 134 + bw * 2, yy, bw, 26, , 9), yy += 30
    }
    sn := PRSnapsOf(v), RLText(g, "SNAPS", x + 14, yy, 110, 26, 11, RL.gold, 0)
    YABtn(g, "snaps:" id, (sn = "-" ? "NONE" : sn = "" ? "ALL" : StrUpper(StrReplace(sn, ",", ", "))) " ▾", x + 126, yy, w - 140, 26, , 11)
    yy += 30
    Row("GACHA ROLLS", "rolls", YAN(v, "Roll|Count"), ""), z := "ya:roll:" id, RLTZones[z] := [x + 218, yy, w - 232, 26]
    RLBox(g, x + 218, yy, w - 232, 26, RLTHz = z ? "hover" : "normal"), YATick(g, x + 223, yy + 4, YARolled(v), false), RLTextFit(g, "ROLLED TODAY", x + 244, yy, w - 262, 26, 10, RL.ink, 0, 8), yy += 30
    t := YACastleText(v), RLText(g, "CASTLE ROCK", x + 14, yy, 90, 26, 11, RL.gold, 0), RLBox(g, x + 106, yy, 48, 26, t = "" ? "input" : "selected"), RLTextFit(g, t = "" ? "ready" : t, x + 108, yy, 44, 26, 12, RL.ink, 1, 8)
    YABtn(g, (t = "" ? "castle:" : "castlex:") id, t = "" ? "START" : "STOP", x + 160, yy, 51, 26, , 11), RLText(g, "30 minutes", x + 218, yy, 110, 26, 10, YADim, 0), yy += 32
YASheetGoes:
    if !YAFoldHead(g, "goes", "GOES WITH THIS ACCOUNT", x, yy, w, &yy)
        goto YASheetText
    prof := YAV(v, "Account|Profile"), loads := prof != "" && prof != PRActive("global")
    for r in [["FOLDER", "folder", YAV(v, "Account|Folder"), w - 140], ["GLOBAL PROFILE", "profile", prof, w - 140 - (loads ? 60 : 0)]] {
        z := "ya:s:" r[2], RLTZones[z] := [x + 126, yy, r[4], 26]
        RLText(g, r[1], x + 14, yy, 110, 26, 11, RL.gold, 0), RLBox(g, x + 126, yy, r[4], 26, RLTHz = z ? "hover" : "normal"), RLTextFit(g, (r[3] = "" ? "none" : r[3]) " ▾", x + 134, yy, r[4] - 16, 26, 11, RL.ink, 0, 8)
        if r[2] = "profile" && loads
            YABtn(g, "s:load", "LOAD", x + w - 70, yy, 56, 26, "selected", 11)
        yy += 30
    }
    RLText(g, "OVERLAYS", x + 14, yy, 110, 26, 11, RL.gold, 0), half := (w - 146) // 2
    for r in [["lookm", "mana"], ["lookg", "general"]] {
        z := "ya:s:" r[1], xx := x + 126 + (A_Index - 1) * (half + 6), RLTZones[z] := [xx, yy, half, 26], own := LKOwn(v, r[2])
        RLBox(g, xx, yy, half, 26, RLTHz = z ? "hover" : own = "" ? "normal" : "selected"), RLTextFit(g, (r[2] = "mana" ? "MANA: " : "GENERAL: ") LKSays(v, r[2]) " ▾", xx + 6, yy, half - 12, 26, 11, RL.ink, 0, 7)
    }
    yy += 30
    al := YAAlias(v), z := "ya:s:alias", RLTZones[z] := [x + 126, yy, w - 140, 26], RLText(g, "ALIAS", x + 14, yy, 110, 26, 11, RL.gold, 0)
    RLBox(g, x + 126, yy, w - 140, 26, RLTHz = z ? "hover" : "input"), RLTextFit(g, al = "" ? "none yet" : al, x + 134, yy, w - 156, 26, 11, YAV(v, "Account|Alias") = "" ? 0xFF8A7656 : RL.ink, 0, 8), yy += 29
YASheetText:
    RLHeader(g, "DESCRIPTION", x + 14, yy + 1, w - 28, 12), yy += 24
    foot := [], held := YABankSays(v)
    if IsObject(YAPd) && YAPd.id = id
        foot.Push(YAPd.here ? "Use its Phoenix Down, then click USED IT" : "Bring the Phoenix Down from " YAPd.name ", use it, then click USED IT")
    if on && !run && IsObject(other := RMElse(id))
        foot.Push("Your Roblox window is " YATitle(other.v) ": its lives and day go there")
    if held != ""
        foot.Push("Banked on it: " held)
    if RM.same && RMOn() && YAV(v, "Account|Ram") = "1"
        foot.Push(!RMMayEdit() ? "Comes from Account Manager. To send yours too: + ADD, ROBLOX ACCOUNT MANAGER" : RMFits(YAV(v, "Account|Notes")) ? "Alias and description: the same in Account Manager" : "Too long for Account Manager (5000 letters): not sent there")
    bh := y + h - yy - 10 - foot.Length * 18 - (RM.auto ? 0 : 44), RLTZones["ya:s:notes"] := [x + 14, yy, w - 28, bh]
    RLBox(g, x + 14, yy, w - 28, bh, RLTHz = "ya:s:notes" ? "hover" : "input")
    notes := YAV(v, "Account|Notes"), ny := yy + 4, most := (bh - 8) // 17
    said := RLTWrap(g, notes = "" ? ["Write as much as you like..."] : StrSplit(notes, "`n", "`r"), w - 52, 12)
    for i, s in said {
        if i > most
            break
        RLText(g, i = most && said.Length > most ? s " ..." : s, x + 24, ny, w - 46, 18, 12, notes = "" ? 0xFF8A7656 : RL.ink, 0), ny += 17
    }
    for i, s in foot
        RLTextFit(g, s, x + 14, yy + bh + 4 + (i - 1) * 18, w - 28, 18, 10, YADim, 0, 8)
    YAConnectBar(g, x, y, w, h)
}
YARamRight(sw) {
    for s in sw
        if !s.right
            return false
    return true
}
YAConnectBar(g, x, y, w, h) {
    if RM.auto
        return
    by := y + h - 44, YAPlate(g, x + 10, by, w - 20, 36, RL.gold, 0xFF3A2A12)
    RLTextFit(g, "Bring in and launch your accounts:", x + 20, by + 2, w - 160, 16, 10, YADim, 0, 8), RLTextFit(g, "ROBLOX ACCOUNT MANAGER", x + 20, by + 16, w - 160, 18, 12, RL.gold, 0, 9)
    YABtn(g, "s:ram", "CONNECT IT", x + w - 128, by + 5, 108, 26, "selected", 11)
}
YADrawPD(g, v, id, x, y, w) {
    if !YAMissing(v)
        return
    if IsObject(YAPd) && YAPd.id = id
        return (YABtn(g, "pdused:" id, "USED IT: +1 LIFE", x, y, w - 28, 26, "selected", 10), YABtn(g, "pdno:" id, "✕", x + w - 24, y, 24, 26, , 11))
    n := YAPds().Length, YABtn(g, "pd:" id, n ? "PDs BANKED: " n " ▾" : "NO PDs BANKED", x, y, w, 26, n ? "normal" : "disabled", 10)
}
YABankSays(v) => ABSays(ABAcc("", v))
global YALogTop := 0
YADrawLog(g, v, x, y, w, h) {
    global YALogTop
    static what := Map("died", ["DIED", 0xFF8A3A2A], "life", ["LOST A LIFE", 0xFF8A3A2A], "pd", ["PHOENIX DOWN", 0xFFB0661E])
    list := YALogOf(v), most := 14, YALogTop := Max(0, Min(YALogTop, list.Length - most)), n := Map("died", 0, "life", 0, "pd", 0)
    for e in list
        n.Has(e.kind) ? n[e.kind]++ : 0
    RLTextFit(g, YATitle(v), x + 14, y + 7, w - 120, 28, 18, RL.gold, 0, 11), YABtn(g, "s:done", "BACK", x + w - 96, y + 10, 82, 28, "selected", 12), yy := y + 40
    RLTextFit(g, YAMany(n["died"], "death", "deaths") ", " YAMany(n["pd"], "Phoenix Down", "Phoenix Downs") " used", x + 14, yy, w - 28, 20, 12, YADim, 0), yy += 28
    if !list.Length
        for s in ["Nothing yet. Every I DIED and every Phoenix Down you", "use from here on gets a line, with the date and the day."]
            RLText(g, s, x + 14, yy, w - 28, 18, 12, YADim, 0), yy += 18
    for i, e in list {
        if i <= YALogTop || i > YALogTop + most
            continue
        t := what.Has(e.kind) ? what[e.kind] : [StrUpper(e.kind), YATags.flag], at := DateAdd(e.at, DateDiff(A_Now, A_NowUTC, "Minutes"), "Minutes")
        RLChamfer(g, x + 12, yy, w - 24, 28, 2, Mod(i, 2) ? 0xFF2C2116 : 0xFF322619)
        tx := YATag(g, t[1], x + 17, yy + 5, t[2]), RLTextFit(g, e.text, tx + 2, yy, x + w - 104 - tx, 28, 11, RL.fill, 0, 8)
        RLTextFit(g, (e.day = "" ? "" : "day " e.day "  ·  ") FormatTime(at, "MMM d"), x + w - 100, yy, 84, 28, 10, YADim, 2, 8), yy += 30
    }
    if YALogTop > 0
        YABtn(g, "s:newer", "NEWER", x + 14, y + h - 36, 80, 26, , 11)
    if list.Length > YALogTop + most
        YABtn(g, "s:older", "OLDER", x + w - 94, y + h - 36, 80, 26, , 11)
}
YADrawEdit(g, v, id, x, y, w, h) {
    RLTextFit(g, YATitle(v), x + 14, y + 7, w - 120, 28, 18, RL.gold, 0, 11), YABtn(g, "s:done", "DONE", x + w - 96, y + 10, 82, 28, "selected", 12), yy := y + 46
    Field(z, title, text, empty, pick := false) {
        k := "ya:s:" z, RLTZones[k] := [x + 112, yy, w - 126, 28], RLText(g, title, x + 14, yy, 96, 28, 11, RL.gold, 0)
        RLBox(g, x + 112, yy, w - 126, 28, RLTHz = k ? "hover" : pick ? "normal" : "input"), RLTextFit(g, (text = "" ? empty : text) (pick ? " ▾" : ""), x + 121, yy, w - 144, 28, 12, text = "" ? 0xFF8A7656 : RL.ink, 0, 9), yy += 33
    }
    Field("name", "ROBLOX NAME", YAV(v, "Account|Name"), "its username"), Field("game", "IN THE GAME", YAV(v, "Account|Game"), "its name in Rogue Lineage")
    RLText(g, "WORLD", x + 14, yy, 96, 28, 11, RL.gold, 0), hw := (w - 132) // 2
    YABtn(g, "s:gaia", "GAIA", x + 112, yy, hw, 28, YAKhei(v) ? "normal" : "selected", 12), YABtn(g, "s:khei", "KHEI", x + 118 + hw, yy, hw, 28, YAKhei(v) ? "selected" : "normal", 12), yy += 33
    Field("edict", "EDICT", YAV(v, "Account|Edict"), "none", true), Field("race", "RACE", YAV(v, "Account|Race"), "none", true), Field("class", "CLASS", YAV(v, "Account|Class"), "none", true), Field("sub", "SUBCLASS", YAV(v, "Account|Sub"), "none", true)
    for r in [["life", "KILLS THIS LIFE", YAN(v, "Kills|Life")], ["best", "BEST LIFE", YAN(v, "Kills|Best")]] {
        z := "ya:type:" r[1] ":" id, bx := x + 14 + (A_Index - 1) * 166, RLTZones[z] := [bx + 98, yy, 54, 28]
        RLText(g, r[2], bx, yy, 98, 28, 11, RL.gold, 0), RLBox(g, bx + 98, yy, 54, 28, RLTHz = z ? "hover" : "input"), RLTextFit(g, r[3], bx + 100, yy, 50, 28, 13, RL.ink, 1, 8)
    }
    yy += 33, k := "ya:s:color", c := YAColor(v), RLTZones[k] := [x + 112, yy, w - 126, 28], RLText(g, "COLOR", x + 14, yy, 96, 28, 11, RL.gold, 0), RLBox(g, x + 112, yy, w - 126, 28, RLTHz = k ? "hover" : "normal")
    RLChamfer(g, x + 120, yy + 8, 30, 12, 1, RL.dark), RLChamfer(g, x + 121, yy + 9, 28, 10, 0, c ? c : 0xFFB9A88F), RLText(g, c ? "▾" : "none ▾", x + 158, yy, 100, 28, 12, RL.ink, 0)
    yy += 36, RLHeader(g, "TAGS", x + 14, yy, w - 28, 12), yy += 26, bx := x + 14
    all := YAAllFlags(YAAll()), all.Push("+ TAG ▾")
    for i, f in all {
        fw := Round(RLTextWidth(g, StrUpper(f), 11)) + 20, own := i = all.Length
        if bx + fw > x + w - 14
            bx := x + 14, yy += 29
        if yy > y + h - 66
            break
        YABtn(g, own ? "s:flags+" : "s:flag:" f, StrUpper(f), bx, yy, fw, 26, !own && YAHasFlag(v, f) ? "selected" : "normal"), bx += fw + 4
    }
    YABtn(g, "s:delete", "DELETE THIS ACCOUNT", x + w - 164, y + h - 36, 150, 26, , 11)
    YABtn(g, "wiped:" id, "A NEW LINEAGE", x + 14, y + h - 36, 150, 26, , 11)
}


YADrawRam(g, x, y, w, h) {
    YACard(g, x, y, w, h), up := RMRunning(), sw := RMSwitches(), yy := y + 8
    RLTextFit(g, "ROBLOX ACCOUNT MANAGER", x + 14, yy, w - 110, 28, 16, RL.gold, 0, 11), YABtn(g, "s:done", "BACK", x + w - 84, yy + 2, 70, 26, , 11), yy += 34
    YADot(g, x + 14, yy + 6, up), RLText(g, up ? "It's running" : "It isn't running", x + 30, yy, 150, 22, 12, YADim, 0)
    if !up
        YABtn(g, "s:ramstart", "START IT", x + w - 104, yy - 2, 90, 26, , 11)
    yy += 28
    Line(s, c := 0, size := 12) => (RLTextFit(g, s, x + 14, yy, w - 28, 18, size, c ? c : YADim, 0, 9), yy += 18)
    RLHeader(g, "1. SWITCHES IN ACCOUNT MANAGER", x + 14, yy, w - 28, 12), yy += 24
    YABtn(g, "s:ramsetup", "SET IT ALL UP FOR ME", x + 14, yy, w - 28, 30, IsObject(sw) && RM.key != "" && YARamRight(sw) ? "normal" : "selected", 12), yy += 34
    Line("Or by hand: its settings button, then the Developer tab:")
    if !IsObject(sw)
        Line("Start it once, then RLTools can look at them.", 0xFFE8836B)
    else
        for s in sw
            RLText(g, s.right ? "✓" : "✕", x + 16, yy, 16, 19, 12, s.right ? 0xFF7BC96F : 0xFFE8836B), RLTextFit(g, s.name ": " (s.want ? "ON" : "OFF"), x + 36, yy, w - 50, 19, 12, s.right ? YADim : RL.fill, 0, 9), yy += 19
    if IsObject(sw) && sw.cookie
        Line(sw[2].right ? "⚠ GetCookie is on: RLTools doesn't need it, off is safer." : "⚠ GetCookie is on: without the second switch any program can take your logins!", 0xFFE8B46B)
    Line("Webserver Password: 6+ letters and numbers. Then restart it."), yy += 4
    RLHeader(g, "2. THE SAME PASSWORD HERE", x + 14, yy, w - 28, 12), yy += 25
    YABtn(g, "s:ramkey", RM.key = "" ? "TYPE IT" : "✓ TYPE IT AGAIN", x + 14, yy, 140, 28, RM.key = "" ? "selected" : "normal", 11), RLTextFit(g, "Locked by Windows, only on this PC", x + 162, yy, w - 174, 28, 10, YADim, 0, 8), yy += 35
    RLHeader(g, "3. YOUR ACCOUNTS", x + 14, yy, w - 28, 12), yy += 25
    YABtn(g, "s:ramcheck", RM.busy ? "ASKING..." : "CHECK", x + 14, yy, 90, 28, RM.key = "" || RM.busy ? "disabled" : "normal", 11)
    if !RM.auto
        YABtn(g, "s:ramin", "BRING THEM IN", x + 110, yy, 130, 28, IsObject(RM.list) ? "selected" : "disabled", 11)
    else
        YABtn(g, "s:ramfold", "USE ITS FOLDERS", x + 110, yy, 130, 28, , 11), YABtn(g, "s:ramgone", "DISCONNECT", x + 246, yy, w - 260, 28, , 10)
    yy += 33
    if RM.said != ""
        for s in RLTWrap(g, [RM.said], w - 30, 12)
            Line(s, RM.bad ? 0xFFE8836B : RL.gold)
    if !RM.auto
        return
    yy += 4
    for r in [["ramfollow", "Follow the Roblox window I'm in", RM.follow], ["ramsame", "Same aliases and descriptions in both", RM.same]] {
        z := "ya:s:" r[1], RLTZones[z] := [x + 14, yy, w - 28, 22], YATick(g, x + 14, yy + 2, r[3], RLTHz = z), RLTextFit(g, r[2], x + 38, yy, w - 52, 22, 12, YADim, 0, 9), yy += 23
    }
    if RM.same && !RMMayEdit()
        Line("To send yours there: Allow Account Modification Methods ON.", 0xFFE8836B, 11)
    yy += 4
    if RMShared()
        Line("✓ Its folder is in OneDrive: the same accounts on your other PC. Open it on one PC at a time.", RL.green, 11)
    else
        Line("Two computers? Move its folder into OneDrive (HELP > ROBLOX ACCOUNT MANAGER).", 0, 11)
}

YADrawPlan(g, y) {
    todo := YABring(YAPlanned), bank := 0, names := "", all := 0
    for r in YAPlanned
        if r.kind = "bank"
            bank++, names .= (names = "" ? "" : ", ") r.name (r.khei ? " (Khei)" : "")
        else
            all += r.total
    RLHeader(g, "FROM ROBLOX ACCOUNT MANAGER", 22, y, RLTW - 44), y += 26
    news := IsObject(RM.list) ? RMMerge(YAAll(), RM.list).news.Length : 0
    if RM.key = "" || !RMOn() && !IsObject(RM.list)
        RLText(g, "Connect it once, then every account in it comes in by itself, with its folder.", 24, y, RLTW - 220, 30, 12, YADim, 0), YABtn(g, "bringcon", "CONNECT IT", RLTW - 32 - 164, y, 168, 28, "selected", 12)
    else if RM.busy
        RLText(g, "Asking Account Manager...", 24, y, RLTW - 48, 30, 12, YADim, 0)
    else if news
        RLText(g, YAMany(news, "account isn't", "accounts aren't") " here yet.", 24, y, RLTW - 220, 30, 12, RL.fill, 0), YABtn(g, "bringram", "BRING IN " news, RLTW - 32 - 164, y, 168, 28, "selected", 12)
    else
        RLTextFit(g, IsObject(RM.list) ? "All " RM.list.Length " of its accounts are here." : RMRunning() ? RM.said : "It isn't running. Start it, and what's new in it comes in by itself.", 24, y, RLTW - 48, 30, 12, YADim, 0, 9)
    y += 40
    if !YAPlanned.Length {
        RLText(g, "Nothing else in RLTools is left to bring over.", 24, y, RLTW - 48, 20, 12, YADim, 0), y += 30
        YABtn(g, "bringno", "DONE", 16, y, 120, 34, , 13)
        return y + 44
    }
    if bank {
        RLHeader(g, "FROM YOUR ARTIFACT BANK", 22, y, RLTW - 44), y += 26
        RLText(g, YAMany(bank, "account", "accounts") " with the flag BANK. What's on them stays in the Artifact Bank.", 24, y, RLTW - 48, 20, 12, YADim, 0), y += 22
        for line in RLTWrap(g, [names], RLTW - 60, 12)
            RLText(g, line, 24, y, RLTW - 48, 18, 12, RL.fill, 0), y += 18
        y += 10
    }
    if YAPlanned.Length > bank {
        RLHeader(g, "YOUR GLOBAL PROFILES: WHAT IS EACH ONE?", 22, y, RLTW - 44), y += 26
        for i, r in YAPlanned {
            if r.kind = "bank"
                continue
            YACard(g, 16, y, RLTW - 32, 44)
            RLTextFit(g, r.name, 30, y, 240, 44, 16, RL.fill, 0), RLText(g, YAMany(r.total, "kill", "kills"), 280, y, 130, 44, 12, YADim, 0)
            to := r.to = "new" ? "AN ACCOUNT OF ITS OWN" : r.to = "none" ? "ONLY SETTINGS" : "THE SAME AS " YAToName(r.to)
            YABtn(g, "what:" i, to " ▾", RLTW - 32 - 300, y + 8, 304, 28, r.to = "none" ? "normal" : "selected", 12), y += 50
        }
        y += 6
        RLText(g, "Kills in your profiles: " all ".  Going onto accounts: " todo.kills "." (all = todo.kills ? "" : "  " all - todo.kills " are in a profile that's only settings."), 24, y, RLTW - 48, 20, 12, YADim, 0), y += 22
    }
    RLText(g, "A copy of your old files is made first, and the old ones stay where they are.", 24, y, RLTW - 48, 20, 12, YADim, 0), y += 32
    YABtn(g, "bringit", "BRING THEM OVER", 16, y, 200, 34, "selected", 13), YABtn(g, "bringno", "NOT NOW", 226, y, 120, 34, , 13)
    return y + 44
}
YAToName(to) {
    p := StrSplit(to, ":", , 2)
    return StrUpper(p[1] = "have" ? (IsObject(a := YAGet(p[2])) ? YAName(a.v) : "?") : p[2])
}
