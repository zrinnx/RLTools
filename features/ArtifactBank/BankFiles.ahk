global ABDir := RegExReplace(A_LineFile, "\\[^\\]+$") "\banks"

ABLoad() => ABMoveIn()
ABDone(bank, add := false) {
    s := IniRead(RLTINI, "ArtifactBank", "Moved", "")
    if add
        IniWrite Trim(s ";" bank, ";"), RLTINI, "ArtifactBank", "Moved"
    return InStr(";" s ";", ";" bank ";")
}
ABMoveIn() {
    global ABSaid
    n := 0
    if RLTPreviewFile != ""
        return
    loop files ABDir "\*.ini" {
        bank := IniRead(A_LoopFileFullPath, "Bank", "ID", "")
        if bank = "" || ABDone(bank)
            continue
        n += ABTakeOld(bank, IniRead(A_LoopFileFullPath, "Accounts", , "")), ABDone(bank, true)
    }
    if n
        ABSaid := YAMany(n, "account", "accounts") " came over from your old bank. Its file is still there.", ABRefresh()
}
ABTakeOld(bank, lines) {
    n := 0, YALoad()
    for line in StrSplit(lines, "`n", "`r") {
        if (kv := StrSplit(line, "=", , 2)).Length < 2
            continue
        old := ABOldLine(kv[2])
        if (id := ABNamed(kv[1], old.khei)) = ""
            continue
        moves := [], n++
        for item, k in old.items
            moves.Push({id: id, item: ABClean(item), n: k})
        if moves.Length && STHistory("moved-" bank "-" id, ABLine("from the old bank", moves))
            YAChange(id, (v) => ABPut(v, moves))
    }
    return n
}
ABPackAll() {
    v := Map("Bank|Version", 3, "Bank|ID", RLTNewId("bank"), "Bank|Title", "Bank", "Bank|Changed", A_NowUTC)
    for acc in ABAccs() {
        k := "Account " Format("{:04}", A_Index) "|", nm := YAV(YAGet(acc.id).v, "Account|Name"), v[k "Name"] := nm = "" ? acc.name : nm, v[k "World"] := acc.khei ? "khei" : "gaia"
        if acc.info != ""
            v[k "Info"] := acc.info
        for item, n in acc.items
            v[k "+" item] := n
    }
    return STText(v)
}
ABExport() {
    RLTMenu.Opt("+OwnDialogs")
    if (f := FileSelect("S16", A_Desktop "\RLTools bank.ini", "Export your bank (it has your accounts' names in it)", "RLTools bank (*.ini)")) = ""
        return
    try SHWrite(f ~= "i)\.ini$" ? f : f ".ini", ABPackAll()), PRTip("Exported your bank.")
    catch
        PRTip("Export failed.")
}
ABImport(src, oldName := "") {
    text := ""
    try text := SHRead(src)
    if (bank := SHValue(text, "Bank", "ID")) = "" || !(bank ~= "^[\w-]{5,60}$")
        return ""
    if SHValue(text, "Bank", "Version") != "3" {
        if ABDone(bank)
            return "same"
        ABTakeOld(bank, IniRead(src, "Accounts", , "")), ABDone(bank, true), ABRefresh()
        return "new"
    }
    YALoad(), accs := Map(), clash := [], fresh := [], took := false
    for k, x in STParse(text)
        if RegExMatch(k, "^(Account \d+)\|(.+)$", &m) {
            if !accs.Has(m[1])
                accs[m[1]] := Map()
            accs[m[1]][m[2]] := x
        }
    for k, x in accs {
        if !x.Has("Name") || !(nm := YANames(x["Name"])).Length
            continue
        if !IsObject(a := YAFind(YAAll(), nm[1])) || !ABInBank(a.v)
            fresh.Push(x)
        else if ABMoves(x, a.id).Length
            clash.Push(x)
    }
    if !fresh.Length && !clash.Length
        return "same"
    if clash.Length && MsgBox(YAMany(clash.Length, "account is", "accounts are") " in your bank already, with other things on " (clash.Length = 1 ? "it" : "them") ".`n`nYes: what's on them becomes as in the file.`nNo: yours stay as they are" (fresh.Length ? ", the new ones are added" : "") ".", "Import a bank", "YesNo Icon? 0x40000") = "Yes"
        fresh.Push(clash*), took := true
    for x in fresh {
        if (id := ABNamed(x["Name"], x.Has("World") && x["World"] = "khei")) = ""
            continue
        if x.Has("Info") && x["Info"] != ""
            YAChange(id, (v) => YASet(v, "Bank|Info", x["Info"]))
        if (mv := ABMoves(x, id)).Length
            ABDo("imported", mv, , true)
    }
    ABRefresh()
    return took ? "updated" : fresh.Length ? "new" : "kept"
}
ABMoves(x, id) {
    acc := ABOne(id), moves := [], seen := Map()
    seen.CaseSense := false
    for k, n in x
        if SubStr(k, 1, 1) = "+" && IsInteger(n) && n > 0 && (item := ABClean(SubStr(k, 2))) != "" && !seen.Has(item) {
            seen[item] := 1
            if d := Min(Integer(n), 99999) - ABHas1(acc, item)
                moves.Push({id: id, item: item, n: d})
        }
    for item, n in acc.items
        if !seen.Has(item)
            moves.Push({id: id, item: item, n: -n})
    return moves
}
