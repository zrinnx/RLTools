ABSub() {
    accs := ABAccs(ABTab = "TOTAL" ? "" : ABTab = "KHEI"), room := 0
    for acc in accs
        room += Max(0, ABMax - ABUsed(acc))
    return YAMany(accs.Length, "account", "accounts") (accs.Length ? ", room for " YAMany(room, "artifact", "artifacts") : "")
}
ABDrawHead(g) {
    x := RLTWinW - 16
    for b in [["add", "+ ADD ACCOUNT", 112, "normal"], ["more", "MORE ▾", 64, "normal"], ["log", "HISTORY", 74, ABSide = "log" ? "selected" : "normal"]]
        x -= b[3], ABBtn(g, b[1], b[2], x, 56, b[3], 28, b[4], 12), x -= 6
}
ABBtn(g, z, label, x, y, w, h, kind := "normal", size := 11) {
    RLTZones["ab:" z] := [x, y, w, h]
    RLBox(g, x, y, w, h, RLTHz = "ab:" z && kind != "disabled" ? "hover" : kind), RLTextFit(g, label, x + 3, y, w - 6, h, size, RL.ink, 1, 8)
}
ABDrawNum(g, id, item, n, x, y, w, plus := true) {
    ABBtn(g, "dn:" id "|" item, "−", x, y, 22, 22, n ? "normal" : "disabled", 12)
    ABBtn(g, "n:" id "|" item, ABNum(n), x + 25, y, w - 50, 22, "input", 12)
    ABBtn(g, "up:" id "|" item, "+", x + w - 22, y, 22, 22, plus ? "normal" : "disabled", 12)
}
ABRender(g, y) {
    x := YALX, w := YALW, y -= 4, total := ABTab = "TOTAL"
    for i, t in ["GAIA", "KHEI", "TOTAL"]
        ABBtn(g, "t:" t, t, x + (i - 1) * (w + 4) // 3, y, (w - 8) // 3, 28, ABTab = t ? "selected" : "normal", 13)
    y += 36
    if ABSaid != "" {
        for line in RLTWrap(g, [ABSaid], w - 12, 12)
            RLText(g, line, x + 4, y, w, 18, 12, RL.gold, 0), y += 18
        y += 6
    }
    gaia := ABTab = "KHEI" ? [] : ABAccs(false), khei := ABTab = "GAIA" ? [] : ABAccs(true), both := gaia.Clone(), both.Push(khei*)
    Row(item, label, accs, all := "") {
        many := ABCount(accs, item), z := "ab:f:" label, hot := RLTHz = z, shut := !ABOpenRows.Has(label)
        RLChamfer(g, x, y, w, 30, 3, hot ? 0xFF9A7448 : 0xFF5C4530), RLChamfer(g, x + 1, y + 1, w - 2, 28, 2, hot ? 0xFF3E2F1F : 0xFF2A1F14)
        RLTZones[z] := [x, y, w - (total ? 0 : 66), 30]
        RLPixelArt(g, shut ? ["K...", "KK..", "KKK.", "KK..", "K..."] : ["KKKKK", ".KKK.", "..K.."], x + 10, y + (shut ? 10 : 12), 2, Map("K", RL.gold))
        RLTextFit(g, label, x + 28, y, 170, 30, 13, many ? RL.fill : YADim, 0, 9)
        if all != "" && all > many
            RLTextFit(g, ABNum(many) " banked (" ABNum(all) " total)", x + 100, y, w - (total ? 12 : 72) - 100, 30, 13, RL.gold, 2, 9)
        else
            RLTextFit(g, ABNum(many), x + w - (total ? 12 : 72) - 100, y, 100, 30, 14, many ? RL.gold : 0xFF8F7F6E, 2, 10)
        if total && gaia.Length && khei.Length && many && item != ABSilver
            RLText(g, "Gaia " ABNum(ABCount(gaia, item)) " · Khei " ABNum(ABCount(khei, item)), x + 200, y, 110, 30, 10, YADim, 0)
        if !total
            ABBtn(g, "am:" item, "−", x + w - 62, y + 4, 26, 22, many ? "normal" : "disabled", 13), ABBtn(g, "ap:" item, "+", x + w - 32, y + 4, 26, 22, , 13)
        y += 33
        if shut
            return
        for acc in ABHolders(accs, item) {
            z := "ab:o:" acc.id "|" label, RLTZones[z] := [x + 14, y, w - 148, 24], on := RLTHz = z, n := ABHas1(acc, item)
            RLChamfer(g, x + 14, y, w - 14, 24, 2, on ? 0x40FFDDA2 : 0x30000000)
            RLTextFit(g, acc.name (acc.info = "" ? "" : "  (" acc.info ")"), x + 22, y, w - 162 - (total ? 40 : 0), 24, 12, on ? RL.gold : 0xFFD9C7A8, 0, 9)
            if total
                RLText(g, acc.khei ? "Khei" : "Gaia", x + w - 186, y, 44, 24, 10, YADim, 2)
            if ABKind(item) ~= "art|pd|special" {
                if n > 1
                    RLText(g, n "x", x + w - 124, y, 40, 24, 12, RL.gold, 2)
                ABBtn(g, "dn:" acc.id "|" item, "TAKE OFF", x + w - 76, y + 2, 70, 20, , 10)
            } else
                ABDrawNum(g, acc.id, item, n, x + w - 130, y + 1, 124, ABRoom(acc, item) > 0)
            y += 27
        }
        if !many
            RLText(g, "None banked.", x + 24, y, 200, 22, 11, 0xFF8F7F6E, 0), y += 24
        y += 3
    }
    AllOf(accs, khei) {
        n := ABCount(accs, ABSilver)
        for r in ABOtherSilver(YAAll(), khei, true)
            n += r.n
        return n
    }
    Others(khei) {
        label := khei ? "VALU ON NON-BANK ACCOUNTS" : "SILVER ON NON-BANK ACCOUNTS", z := "ab:f:" label, shut := !ABOpenRows.Has(label)
        all := ABOtherSilver(YAAll(), khei, true), sum := 0
        for r in all
            sum += r.n
        RLTZones[z] := [x + 14, y, w - 14, 24], hot := RLTHz = z
        RLChamfer(g, x + 14, y, w - 14, 24, 2, hot ? 0x40FFDDA2 : 0x30000000)
        RLPixelArt(g, shut ? ["K...", "KK..", "KKK.", "KK..", "K..."] : ["KKKKK", ".KKK.", "..K.."], x + 22, y + (shut ? 7 : 9), 2, Map("K", RL.gold))
        RLTextFit(g, label, x + 38, y, w - 232, 24, 11, all.Length ? 0xFFD9C7A8 : YADim, 0, 9)
        if all.Length
            RLTextFit(g, YAMany(all.Length, "account", "accounts") ":", x + w - 190, y, 90, 24, 10, YADim, 2, 8), RLTextFit(g, ABNum(sum), x + w - 98, y, 88, 24, 12, RL.gold, 2, 9)
        else
            RLText(g, "none seen yet", x + w - 160, y, 150, 24, 10, YADim, 2)
        y += 27
        if shut
            return
        more := ABOpenRows.Has(label " more")
        for i, r in all {
            if i > 10 && !more
                break
            RLTextFit(g, r.name, x + 30, y, w - 150, 20, 11, 0xFFD9C7A8, 0, 9)
            RLText(g, ABNum(r.n), x + w - 120, y, 110, 20, 11, RL.gold, 2), y += 21
        }
        if all.Length > 10 {
            z := "ab:f:" label " more", RLTZones[z] := [x + 30, y, 120, 20]
            RLText(g, more ? "Less" : "More...", x + 30, y, 120, 20, 11, RLTHz = z ? RL.gold : 0xFFC9B79C, 0), y += 22
        }
        y += 4
    }
    if ABTab != "KHEI"
        Row(ABSilver, "SILVER", gaia, AllOf(gaia, false)), Others(false)
    if ABTab != "GAIA"
        Row(ABSilver, "VALU", khei, AllOf(khei, true)), Others(true)
    if ABTab != "KHEI"
        Row(ABPhoenix, "PHOENIX DOWNS", both)
    if ABTab != "GAIA"
        Row(ABFlower, "PHOENIX FLOWERS", both)
    list := ABTab = "KHEI" ? ABKheiArts.Clone() : ABArts.Clone(), shown := Map(), rest := ""
    shown.CaseSense := false
    for s in list
        shown[s] := 1
    shown[ABSilver] := 1, shown[ABTab = "KHEI" ? ABFlower : ABPhoenix] := 1
    if total
        shown[ABFlower] := 1
    if ABTab != "GAIA"
        shown["Scroll of Sraunus"] := 1, rest := "Scroll of Sraunus`n"
    for acc in both
        for item in acc.items
            if !shown.Has(item) {
                shown[item] := 1
                if ABKind(item) = "art"
                    list.Push(item)
                else
                    rest .= item "`n"
            }
    RLHeader(g, "ARTIFACTS", x + 2, y + 2, w - 4, 12), y += 24
    for item in list
        Row(item, item, both)
    RLHeader(g, "OTHER", x + 2, y + 2, w - (total ? 4 : 120), 12)
    if !total
        ABBtn(g, "other", "+ ADD AN ITEM", x + w - 108, y - 2, 108, 24, , 11)
    y += 28
    for item in StrSplit(Sort(RTrim(rest, "`n")), "`n")
        if item != ""
            Row(item, item, both)
    if rest = ""
        RLText(g, "Scrolls, potions, meat, anything: click + ADD AN ITEM.", x + 8, y, w, 22, 11, YADim, 0), y += 24
    ABDrawSide(g)
    return y + 6
}

ABDrawSide(g) {
    x := YAPX, y := 92, w := YAPW, h := RLTH - 108
    YACard(g, x, y, w, h)
    if ABSide = "acc" && IsObject(acc := ABOne(ABAccId))
        return ABDrawAcc(g, acc, x, y, w, h)
    if ABSide = "plan" && IsObject(ABPlan)
        return ABDrawPlan(g, x, y, w, h)
    if ABSide = "log"
        return ABDrawLog(g, x, y, w, h)
    if ABSide = "items"
        return ABDrawItems(g, x, y, w, h)
    ABDrawAccs(g, x, y, w, h)
}
ABDrawMore(g, left, x, y, w) {
    global ABSideTop := Max(0, Min(ABSideTop, left))
    if left > 0
        RLTextFit(g, left - ABSideTop ? "The wheel scrolls: " left - ABSideTop " more." : "The wheel scrolls back up.", x + 14, y, w - 28, 18, 10, YADim, 0)
}
ABDrawAccs(g, x, y, w, h) {
    accs := ABSort(ABAccs(ABTab = "TOTAL" ? "" : ABTab = "KHEI"), (a) => 0), most := (h - 74) // 46
    RLTextFit(g, "BANK ACCOUNTS (" accs.Length ")", x + 14, y + 8, w - 28, 26, 17, RL.gold, 0)
    if !accs.Length
        for i, s in ["None in " (ABTab = "KHEI" ? "Khei" : ABTab = "GAIA" ? "Gaia" : "your bank") " yet.", "+ ADD ACCOUNT takes a Roblox name. On ACCOUNTS, the tag", "BANK does the same for an account you have."]
            RLText(g, s, x + 14, y + 24 + i * 18, w - 28, 18, 12, YADim, 0)
    ABDrawMore(g, accs.Length - most, x, y + h - 24, w)
    yy := y + 40
    loop Min(most, accs.Length) {
        acc := accs[ABSideTop + A_Index], z := "ab:o:" acc.id, hot := RLTHz = z, RLTZones[z] := [x + 10, yy, w - 20, 42], used := ABUsed(acc)
        RLChamfer(g, x + 10, yy, w - 20, 42, 3, hot ? RL.copper : 0xFF5C4530), RLChamfer(g, x + 11, yy + 1, w - 22, 40, 2, hot ? 0xFF46351F : 0xFF2A1F14)
        YADot(g, x + 18, yy + 7, RMWindow(YAGet(acc.id).v)), RLTextFit(g, acc.name (acc.info = "" ? "" : "  (" acc.info ")"), x + 34, yy + 2, w - 130, 20, 13, RL.fill, 0, 9)
        says := ABSays(acc), RLTextFit(g, says = "" ? "empty" : says, x + 34, yy + 21, w - 60, 18, 11, says = "" ? 0xFF8F7F6E : YADim, 0, 8)
        RLText(g, used " / " ABMax, x + w - 92, yy + 2, 74, 20, 12, used >= ABMax ? RL.green : RL.gold, 2), yy += 46
    }
}
ABDrawAcc(g, acc, x, y, w, h) {
    id := acc.id, v := YAGet(id).v
    RLTextFit(g, acc.name, x + 14, y + 8, w - 176, 28, 18, RL.gold, 0, 10)
    ABBtn(g, "back", "BACK", x + w - 152, y + 10, 52, 28, , 11)
    if RMWindow(v)
        YABtn(g, "launch:" id, "SHOW", x + w - 96, y + 10, 82, 28, "selected", 12)
    else if RMAsked(id)
        YABtn(g, "launch:" id, "ASKED...", x + w - 96, y + 10, 82, 28, "disabled", 12)
    else
        YALaunchBtn(g, "launch:" id, "how:" id, x + w - 96, y + 10, 82, 28, 12)
    yy := y + 46
    RLTZones["ab:info"] := [x + 14, yy, w - 28, 26], RLBox(g, x + 14, yy, w - 28, 26, RLTHz = "ab:info" ? "hover" : "input")
    RLTextFit(g, acc.info = "" ? "Info beside its name, if you like..." : acc.info, x + 22, yy, w - 44, 26, 12, acc.info = "" ? 0xFF8A7656 : RL.ink, 0, 8), yy += 34
    Label(s) => RLText(g, s, x + 14, yy, 130, 24, 11, RL.gold, 0)
    Label("WORLD"), ABBtn(g, "world:gaia", "GAIA", x + w - 160, yy, 71, 24, acc.khei ? "normal" : "selected", 11), ABBtn(g, "world:khei", "KHEI", x + w - 85, yy, 71, 24, acc.khei ? "selected" : "normal", 11), yy += 32
    Label(acc.khei ? "VALU" : "SILVER"), RLText(g, "of " ABNum(ABMostSilver), x + 110, yy, 72, 24, 10, YADim, 0)
    ABDrawNum(g, id, ABSilver, ABHas1(acc, ABSilver), x + w - 160, yy + 1, 146, ABRoom(acc, ABSilver) > 0), yy += 30
    it := acc.khei ? ABFlower : ABPhoenix
    Label(acc.khei ? "PHOENIX FLOWERS" : "PHOENIX DOWN"), ABDrawNum(g, id, it, ABHas1(acc, it), x + w - 160, yy + 1, 146, ABRoom(acc, it) > 0), yy += 34
    RLHeader(g, "ARTIFACTS  " ABUsed(acc) " / " ABMax, x + 14, yy, w - 124, 12), ABBtn(g, "art", "+ ADD ▾", x + w - 96, yy - 3, 82, 24, ABRoom(acc, "Rift Gem") ? "normal" : "disabled", 11), yy += 28
    n := 0, rest := []
    for item, k in acc.items
        if ABKind(item) ~= "art|special"
            n++, RLTextFit(g, (k > 1 ? k "x " : "") item, x + 22, yy, w - 120, 24, 12, RL.fill, 0), ABBtn(g, "dn:" id "|" item, "TAKE OFF", x + w - 88, yy + 1, 74, 22, , 10), yy += 26
        else if item != ABSilver && item != it
            rest.Push(item)
    if !n
        RLText(g, "None.", x + 22, yy, 100, 22, 11, 0xFF8F7F6E, 0), yy += 24
    yy += 8, RLHeader(g, "OTHER", x + 14, yy, w - 146, 12), ABBtn(g, "items", "+ ADD AN ITEM", x + w - 118, yy - 3, 104, 24, , 11), yy += 28
    most := (y + h - 66 - yy) // 26, ABDrawMore(g, rest.Length - most, x, y + h - 60, w)
    loop Min(most, rest.Length)
        item := rest[ABSideTop + A_Index], RLTextFit(g, item, x + 22, yy, w - 170, 24, 12, RL.fill, 0, 9), ABDrawNum(g, id, item, acc.items[item], x + w - 138, yy + 1, 124), yy += 26
    if !rest.Length
        RLText(g, "Nothing.", x + 22, yy, 100, 22, 11, 0xFF8F7F6E, 0)
    bw := (w - 34) // 2, ABBtn(g, "open", "OPEN ON ACCOUNTS", x + 14, y + h - 38, bw, 26, , 11), ABBtn(g, "gone", "OUT OF THE BANK", x + 20 + bw, y + h - 38, bw, 26, , 11)
}
ABDrawPlan(g, x, y, w, h) {
    p := ABPlan, money := ABSaid1(ABSilver, 2, p.khei), new := 0, real := 0
    for r in p.rows
        if r.id != ""
            real += Abs(r.add)
    RLTextFit(g, (p.into ? "PUT AWAY " : "TAKE ") ABNum(p.n) " " StrUpper(money), x + 14, y + 8, w - 104, 28, 17, RL.gold, 0, 10), ABBtn(g, "back", "CANCEL", x + w - 82, y + 10, 68, 26, , 11)
    RLTextFit(g, p.into ? "The fullest account first. Nothing counts until you click." : "The account with the least first. Nothing counts until you click.", x + 14, y + 38, w - 28, 20, 11, YADim, 0, 8)
    yy := y + 66, most := (h - 190) // 30, ABDrawMore(g, p.rows.Length - most, x, y + h - 118, w)
    loop Min(most, p.rows.Length) {
        r := p.rows[ABSideTop + A_Index], RLChamfer(g, x + 12, yy, w - 24, 27, 2, Mod(A_Index, 2) ? 0xFF2C2116 : 0xFF322619)
        RLTextFit(g, r.name, x + 20, yy, 110, 27, 12, r.id = "" ? 0xFFE8A36B : RL.fill, 0, 8), RLText(g, (r.add > 0 ? "+" : "−") ABNum(Abs(r.add)), x + 128, yy, 62, 27, 12, RL.gold, 2)
        RLText(g, "now " ABNum(r.now), x + 198, yy, 70, 27, 11, YADim, 0)
        if r.id = "" {
            if !new
                ABBtn(g, "pnew", "ADD IT", x + w - 78, yy + 3, 62, 21, "selected", 10), new := 1
        } else if ABPkRam(r.id)
            YABtn(g, "launch:" r.id, RMWindow(YAGet(r.id).v) ? "SHOW" : RMAsked(r.id) ? "ASKED..." : "LAUNCH", x + w - 78, yy + 3, 62, 21, , 10)
        yy += 30
    }
    note := p.left ? "You only have " ABNum(p.n - p.left) " banked: " ABNum(p.left) " is missing." : real < p.n ? "Not enough room: " ABNum(p.n - real) " needs a new account. ADD IT names one." : ""
    RLTextFit(g, note, x + 14, y + h - 100, w - 28, 20, 11, 0xFFE8A36B, 0, 8)
    ABBtn(g, "pok", real ? "DONE: " ABNum(real) (p.into ? " PUT AWAY" : " TAKEN") : "NOTHING TO DO", x + 14, y + h - 76, w - 28, 32, real ? "selected" : "disabled", 13)
    ABBtn(g, "pone", p.into ? "ALL ON ONE ACCOUNT..." : "ALL FROM ONE ACCOUNT...", x + 14, y + h - 38, w - 28, 26, p.n > ABMostSilver ? "disabled" : "normal", 11)
}
ABDrawLog(g, x, y, w, h) {
    list := ABHistory(), most := (h - 70) // 48
    RLTextFit(g, "HISTORY", x + 14, y + 8, w - 100, 26, 17, RL.gold, 0), ABBtn(g, "back", "BACK", x + w - 82, y + 10, 68, 26, "selected", 11)
    if !list.Length
        RLText(g, "Every change of the bank gets a line here, with UNDO.", x + 14, y + 44, w - 28, 20, 12, YADim, 0)
    ABDrawMore(g, list.Length - most, x, y + h - 24, w), yy := y + 44
    loop Min(most, list.Length) {
        e := list[ABSideTop + A_Index], s := "", off := e.undone
        for i, m in e.moves
            if i < 4
                s .= (i = 1 ? "" : ", ") (m.n > 0 ? "+" : "−") ABNum(Abs(m.n)) " " ABSaid1(m.item, Abs(m.n), IsObject(a := YAGet(m.id)) && YAKhei(a.v))
        RLChamfer(g, x + 10, yy, w - 20, 44, 2, Mod(A_Index, 2) ? 0xFF2C2116 : 0xFF322619)
        RLTextFit(g, StrUpper(SubStr(e.why, 1, 1)) SubStr(e.why, 2), x + 18, yy + 2, w - 126, 20, 12, off ? 0xFF8F7F6E : RL.fill, 0, 8)
        RLTextFit(g, s (e.moves.Length > 3 ? " ..." : ""), x + 18, yy + 22, w - 110, 18, 11, off ? 0xFF8F7F6E : RL.gold, 0, 8)
        RLText(g, FormatTime(e.at, "MMM d, H:mm"), x + w - 106, yy + 2, 88, 20, 10, YADim, 2)
        if off
            RLText(g, "undone", x + w - 84, yy + 21, 64, 20, 10, 0xFF8F7F6E, 2)
        else if !(e.op ~= "^(undo|moved)-")
            ABBtn(g, "undo:" e.op, "UNDO", x + w - 78, yy + 21, 60, 20, , 10)
        yy += 48
    }
}
ABDrawItems(g, x, y, w, h) {
    who := IsObject(acc := ABOne(ABItemsFor)) ? acc.name : ""
    RLTextFit(g, who = "" ? "WHICH ITEM?" : "ADD TO " StrUpper(who), x + 14, y + 8, w - 104, 26, 17, RL.gold, 0, 10), ABBtn(g, who = "" ? "back" : "o:" ABItemsFor, "BACK", x + w - 82, y + 10, 68, 26, , 11)
    for i, t in ["SCROLLS", "POTIONS", "OTHER"]
        ABBtn(g, "it:" t, t, x + 14 + (i - 1) * ((w - 24) // 3), y + 44, (w - 36) // 3, 26, ABItemsTab = t ? "selected" : "normal", 12)
    bw := (w - 34) // 2
    for i, s in ABPicks[ABItemsTab]
        ABBtn(g, "i:" s, ABItemsTab = "SCROLLS" ? SubStr(s, 11) : s, x + 14 + Mod(i - 1, 2) * (bw + 6), y + 80 + (i - 1) // 2 * 30, bw, 26, , 12)
    ABBtn(g, "itype", "SOMETHING ELSE: TYPE IT...", x + 14, y + h - 62, w - 28, 28, "selected", 12)
    if ABItemsTab != "POTIONS"
        RLTextFit(g, "Telorum, Trahere, Ice Essence: one an account, and it takes 1 of its " ABMax " artifact places.", x + 14, y + h - 28, w - 28, 18, 10, YADim, 0, 8)
}
