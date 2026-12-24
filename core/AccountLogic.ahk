global YACastleSecs := 1800, YAOwnFlags := ["MAIN", "ALT", "BANK", "GRIP", "SCROOM GRIP ACC", "ILLU ALT"], YASubRaces := ["VAMPIRE"]
global YAEdicts := ["Seer", "Healer", "Blade"]
global YAArts := Map("gaia", ["Fairfrozen", "Howler Friend", "Lannis' Amulet", "Nightstone", "Philosopher's Stone", "Spider Cloak"]
    , "khei", ["Fairfrozen", "Baima's Mask", "Dienis' Locket", "Heirloom", "Phoenix Bloom", "Pocketwatch", "Staff of Pain", "Unwavering Focus"])
global YAArtsNoMore := ["Azael Horns", "Mysterious Artifact", "Scroom Key", "Amulet of the White King", "Ice Essence", "Phoenix Down"]
YAMaxLives(v) => (r := YAV(v, "Account|Race")) = "Azael" ? 2 : r = "Kasparan" ? 4 : r = "Cameo" ? 9 : 3
YAMissing(v) => YAKhei(v) || YAV(v, "Life|Lives") = "" ? 0 : Max(0, YAMaxLives(v) - YAN(v, "Life|Lives"))
YAIsArt(f) => YAIsOneOf(YAArts["gaia"], f) || YAIsOneOf(YAArts["khei"], f) || YAIsOneOf(YAArtsNoMore, f)
YAFlagKind(f) => f = "SHARED" ? "shared" : YAIsOneOf(YAOwnFlags, f) ? "for" : YAIsOneOf(YASubRaces, f) ? "vampire" : YAIsArt(f) ? "art" : "own"
global YARaces := Map("gaia", ["Haseldan", "Rigan", "Ashiin", "Castellan", "Kasparan", "Scroom", "Gaian", "Navaran", "Madrasian", "Desendra", "Morvid", "Dinakeri", "Dzin", "Vind", "Fischeran"
        , "Cameo", "Construct", "Azael", "Metascroom", "Dullahan", "Mannequin", "Dhampir", "Seraph", "Greater Navaran", "Lich"]
    , "khei", ["Tsorian", "Raullan", "Askarian", "Menulisian", "Godstruck", "Ilyrian", "Iqaran", "Homunculus", "Ascended Vind", "Ascended Kasparan"])
global YAHybrids := ["Necromancer + Dragon Knight", "Necromancer + Samurai", "Necromancer + Assassin", "Necromancer + Church Knight", "Necromancer + Sigil Knight"
    , "Akuma + Warlord", "Akuma + Assassin", "Akuma + Dragon Knight", "Akuma + Church Knight", "Akuma + Sigil Knight", "Akuma + Monk"
    , "Spearfisher + Dragon Knight", "Spearfisher + Church Knight", "Spearfisher + Akuma", "Monk + Warlord", "Monk + Church Knight", "Monk + Spy"]

YANew(name) => Map("Account|Name", name, "Account|World", "gaia")
YAV(v, k) => v.Has(k) ? v[k] : ""
YAN(v, k) => v.Has(k) && IsInteger(v[k]) ? Integer(v[k]) : 0
YASet(v, k, x) => x = "" ? (v.Has(k) ? v.Delete(k) : 0) : v[k] := x
YAName(v) => YAV(v, "Account|Name") != "" ? YAV(v, "Account|Name") : YAV(v, "Account|Game") != "" ? YAV(v, "Account|Game") : "(no name)"
YAKhei(v) => YAV(v, "Account|World") = "khei"
YAColor(v) => YAV(v, "Account|Color") ~= "i)^[0-9a-f]{6}$" ? 0xFF000000 | Integer("0x" YAV(v, "Account|Color")) : 0
YABuild(v) => SubStr(YAV(v, "Account|Build") != "" ? v["Account|Build"] : YAV(v, "Account|Class"), 1, 50)
YAAlias(v) => YAV(v, "Account|Alias") != "" ? YAV(v, "Account|Alias") : YABuild(v)
YAPutAlias(v, text) => (t := YALine(text), YASet(v, "Account|Alias", t == YABuild(v) ? "" : t))
YALine(text) => Trim(SubStr(Trim(RegExReplace(text, "[\r\n\t]+", " ")), 1, 50))
YAFromNamed(v, old, nm) {
    s := ""
    for f in StrSplit(YAV(v, "Account|From"), ";")
        s .= (s = "" ? "" : ";") (f = "profile:" old ? "profile:" nm : f)
    YASet(v, "Account|From", s)
}

YARolled(v) => (r := YAV(v, "Roll|Day")) != "" && r == (YAV(v, "Life|Day") = "" ? "?" : YAV(v, "Life|Day"))
YARoll(v) {
    if YARolled(v)
        YASet(v, "Roll|Day", ""), YASet(v, "Roll|Count", Max(0, YAN(v, "Roll|Count") - 1))
    else
        v["Roll|Day"] := YAV(v, "Life|Day") = "" ? "?" : YAV(v, "Life|Day"), v["Roll|Count"] := YAN(v, "Roll|Count") + 1
}
YASetDay(v, text) {
    if !YANum(text, &n)
        return false
    if YAV(v, "Life|Day") = "" && YAV(v, "Roll|Day") = "?" && n != ""
        v["Roll|Day"] := n ""
    YASet(v, "Life|Day", n "")
    return true
}
YANum(text, &n) {
    t := Trim(StrReplace(text, ",")), n := ""
    if t = ""
        return true
    if !(t ~= "^\d{1,9}$")
        return false
    n := Integer(t)
    return true
}
YACastle(v, now) {
    if !((at := YAV(v, "Castle|At")) ~= "^\d{14}$")
        return 0
    try return Max(0, Min(YACastleSecs, YACastleSecs - DateDiff(now, at, "Seconds")))
    return 0
}
YAClock(s) => s // 60 ":" Format("{:02}", Mod(s, 60))

YADie(v) {
    was := Map()
    for k in ["Life|Lives", "Life|Deaths", "Kills|Life", "Kills|Best"]
        was[k] := YAV(v, k)
    if YAV(v, "Account|Race") = "Cameo" && !YAKhei(v) && YAN(v, "Life|Lives") > 1
        return (v["Life|Lives"] := YAN(v, "Life|Lives") - 1, was)
    v["Life|Deaths"] := YAN(v, "Life|Deaths") + 1
    if YAN(v, "Kills|Life") > YAN(v, "Kills|Best")
        v["Kills|Best"] := YAN(v, "Kills|Life")
    v["Kills|Life"] := 0
    if !YAKhei(v) && YAN(v, "Life|Lives") > 0
        v["Life|Lives"] := YAN(v, "Life|Lives") - 1
    return was
}
YAKD(kills, deaths) => Format("{:.2f}", kills / Max(1, deaths))
YAKDCounts(v) => YATagged(v, "ULTRA") || YATagged(v, "UBER") || YATagged(v, "MAIN")
YAKDTotal(list) {
    k := 0, d := 0
    for a in list
        k += YAN(a.v, "Kills|Total"), d += YAKDCounts(a.v) ? YAN(a.v, "Life|Deaths") : 0
    return {kills: k, deaths: d}
}
YAWipe(v) {
    was := Map()
    for k in ["Account|Class", "Account|Sub", "Account|Flags", "Life|Lives", "Life|Day", "Life|Chance", "Kills|Life", "Roll|Day", "Castle|At"]
        was[k] := YAV(v, k)
    flags := ""
    for f in YAFlags(v)
        if !YAIsArt(f)
            flags .= (flags = "" ? "" : ";") f
    for k, x in Map("Account|Class", "", "Account|Sub", "", "Account|Flags", flags, "Life|Day", "", "Life|Chance", "", "Kills|Life", "", "Roll|Day", "", "Castle|At", "")
        YASet(v, k, x)
    YASet(v, "Life|Lives", YAKhei(v) ? "" : YAMaxLives(v) "")
    return was
}
YANewLineage(wasLives, lives) => IsInteger(wasLives) && IsInteger(lives) && wasLives = 0 && lives >= 3
YALastLife(v) => !YAKhei(v) && YAV(v, "Life|Lives") = "1" && YAMaxLives(v) > 1
YALog(v, kind, now, text) {
    n := 1
    while v.Has(key := "Log|" now "-" Format("{:02}", n))
        n++
    v[key] := kind "|" YAV(v, "Life|Day") "|" text
    return key
}
YALogOf(v) {
    out := []
    for k, x in v
        if RegExMatch(k, "^Log\|(\d{14})-\d+$", &m) && (p := StrSplit(x, "|", , 3)).Length = 3
            out.InsertAt(1, {at: m[1], kind: p[1], day: p[2], text: p[3]})
    return out
}
YAPutBack(v, was) {
    for k, x in was
        YASet(v, k, x)
}

YAFlags(v) {
    out := []
    for f in StrSplit(YAV(v, "Account|Flags"), ";", " ")
        if f != ""
            out.Push(f)
    return out
}
YAHasFlag(v, f) {
    for x in YAFlags(v)
        if x = f
            return true
    return false
}
YAFlagFlip(v, f) {
    s := "", had := false
    for x in YAFlags(v)
        x = f ? had := true : YAIsArt(f) && YAIsArt(x) ? 0 : s .= (s = "" ? "" : ";") x
    YASet(v, "Account|Flags", had ? s : s (s = "" ? "" : ";") f)
}
YAClean(text, most := 24) => Trim(SubStr(Trim(RegExReplace(text, "[;|\r\n\t]", " ")), 1, most))
YAAllFlags(list) {
    out := YAOwnFlags.Clone(), out.Push("SHARED"), known := Map()
    known.CaseSense := false
    for f in out
        known[f] := 1
    for a in list
        for f in YAFlags(a.v)
            if !known.Has(f)
                known[f] := 1, out.Push(f)
    return out
}
YAIsOneOf(list, f) {
    for x in list
        if x = f
            return true
    return false
}
YATagged(v, t) {
    for k in ["Account|Edict", "Account|Race", "Account|Class", "Account|Sub"]
        if t != "" && YAV(v, k) = t
            return true
    return YAHasFlag(v, t)
}
YATagsInUse(list, key) {
    known := Map(), out := []
    known.CaseSense := false
    for a in list
        if (x := YAV(a.v, key)) != ""
            known[x] := 1
    for x in known
        out.Push(x)
    return out
}
YAMoved(list, what, by, after := false) {
    out := [], put := false
    for x in list {
        if x = what
            continue
        if x = by && !after
            out.Push(what), put := true
        out.Push(x)
        if x = by && after
            out.Push(what), put := true
    }
    if !put
        out.Push(what)
    return out
}
YATitle(v) => YAV(v, "Account|Game") != "" ? YAV(v, "Account|Game") : YAName(v)
YAUnder(v) => YAV(v, "Account|Game") != "" && YAV(v, "Account|Name") != "" ? "@" YAV(v, "Account|Name") : YAKhei(v) ? "Khei" : "Gaia"
YAFolders(list, made := []) {
    known := Map(), had := Map(), out := []
    known.CaseSense := had.CaseSense := false
    for f in made
        if !had.Has(f)
            had[f] := 1, out.Push(f)
    for a in list
        if (f := YAV(a.v, "Account|Folder")) != "" && !had.Has(f)
            known[f] := f
    for k, f in known
        out.Push(f)
    return out
}

YASays(v) {
    s := ""
    for x in [YAV(v, "Account|Class"), YAV(v, "Account|Race"), YAV(v, "Account|Sub"), YAKhei(v) ? "Khei" : "Gaia"]
        if x != ""
            s .= (s = "" ? "" : " · ") x
    return s
}
YANums(v) {
    s := ""
    for x in [YAKhei(v) ? (YAV(v, "Life|Chance") = "" ? "" : YAV(v, "Life|Chance") "% death chance") : YAV(v, "Life|Lives") = "" ? "" : YAMany(YAN(v, "Life|Lives"), "life", "lives")
            , YAV(v, "Life|Day") = "" ? "" : "day " YAV(v, "Life|Day"), YAN(v, "Kills|Total") ? YAMany(YAN(v, "Kills|Total"), "kill", "kills") : ""]
        if x != ""
            s .= (s = "" ? "" : " · ") x
    return s
}
YAMany(n, one, more) => n " " (n = 1 ? one : more)
YAText(v) {
    s := YASays(v) (YAV(v, "Account|Edict") = "" ? "" : " edict " YAV(v, "Account|Edict")) " " StrReplace(YAV(v, "Account|Flags"), ";", " ")
    for k in ["Account|Name", "Account|Game", "Account|Folder", "Account|Alias", "Account|Notes", "Account|Profile"]
        s .= " " YAV(v, k)
    return s
}
YAGroups(list, show, sort, made := [], order := "") {
    at := Map(), out := [], rest := {folder: "", items: []}
    at.CaseSense := false
    for f in YAFolders(list, made)
        out.Push(at[f] := {folder: f, items: []})
    for a in list
        if show = "" || show = "NOT ROLLED TODAY" && !YARolled(a.v) || show = "Gaia" && !YAKhei(a.v) || show = "Khei" && YAKhei(a.v) || YATagged(a.v, show)
            (at.Has(f := YAV(a.v, "Account|Folder")) ? at[f] : rest).items.Push(a)
    out.Push(rest), full := []
    for g in out
        if g.items.Length || show = "" && g.folder != ""
            g.items := YASort(g.items, sort, order), full.Push(g)
    return full
}
YASort(items, how, order := "") {
    keys := Map()
    if how = "MY ORDER" {
        for i, a in items
            keys[Format("{:07}", IsObject(order) && order.Has(a.id) ? order[a.id] : 999999) StrLower(YATitle(a.v)) "|" Format("{:05}", i)] := a
        items := []
        for k, a in keys
            items.Push(a)
        return items
    }
    for i, a in items {
        n := how = "KILLS" ? YAN(a.v, "Kills|Total") : how = "DAY" ? YAN(a.v, "Life|Day") : how = "LIVES" ? YAN(a.v, "Life|Lives") : 0
        keys[(YAV(a.v, "Account|Star") = 1 ? 0 : 1) Format("{:010}", 999999999 - n) (how = "CLASS" ? (YAV(a.v, "Account|Class") = "" ? "~" : StrLower(YAV(a.v, "Account|Class"))) "|" : "") StrLower(YAName(a.v)) "|" Format("{:05}", i)] := a
    }
    out := []
    for k, a in keys
        out.Push(a)
    return out
}
YANames(text) {
    out := [], known := Map()
    known.CaseSense := false
    for t in StrSplit(text, [",", ";", "`n", "`r", "`t"])
        if (t := Trim(YAClean(t, 30), " @[]=")) != "" && !known.Has(t)
            known[t] := 1, out.Push(t)
    return out
}
YAFind(list, name) {
    for a in list
        if name != "" && YAV(a.v, "Account|Name") = name
            return a
    return ""
}

YAPlan(banks, profiles, list) {
    rows := [], known := Map(), was := Map()
    known.CaseSense := was.CaseSense := false
    for a in list {
        known[YAV(a.v, "Account|Name")] := "have:" a.id
        for f in StrSplit(YAV(a.v, "Account|From") ";profile:" YAV(a.v, "Account|Profile"), ";")
            was[f] := 1
    }
    for a in list {
        if (nm := YAV(a.v, "Account|Game")) != "" && !known.Has(nm)
            known[nm] := "have:" a.id
    }
    for b in banks
        for acc in b.accounts
            if !known.Has(acc.name)
                known[acc.name] := "bank:" acc.name, rows.Push({kind: "bank", name: acc.name, to: "new", khei: acc.items.Has("Rift Gem (Khei)") && !acc.items.Has("Rift Gem (Gaia)"), total: 0, life: 0, best: 0})
    for p in profiles
        if !was.Has("profile:" p.name)
            rows.Push({kind: "profile", name: p.name, to: known.Has(p.name) ? known[p.name] : "new", khei: false, total: p.total, life: p.life, best: p.best})
    return rows
}
YABring(rows) {
    adds := [], at := Map(), made := 0, kills := 0
    at.CaseSense := false
    for r in rows
        if r.kind = "bank"
            v := YANew(r.name), v["Account|From"] := "bank", v["Account|Flags"] := "BANK", r.khei ? v["Account|World"] := "khei" : 0
                , adds.Push(at["bank:" r.name] := {id: "", v: v}), made++
    for r in rows
        if r.kind = "profile" && r.to = "new"
            adds.Push(at["profile:" r.name] := {id: "", v: YANew(r.name)}), made++
    for r in rows {
        if r.kind != "profile" || r.to = "none"
            continue
        if r.to = "new"
            x := at["profile:" r.name]
        else if at.Has(r.to)
            x := at[r.to]
        else if SubStr(r.to, 1, 5) = "have:"
            adds.Push(x := at[r.to] := {id: SubStr(r.to, 6), v: Map()})
        else
            continue
        YAAdd(x.v, Map("Account|From", "profile:" r.name, "Account|Profile", r.name, "Kills|Total", r.total, "Kills|Life", r.life, "Kills|Best", r.best)), kills += r.total
    }
    return {adds: adds, made: made, kills: kills}
}
YAAdd(v, more) {
    for k, x in more
        if k = "Kills|Total"
            v[k] := YAN(v, k) + x
        else if k = "Kills|Life" || k = "Kills|Best"
            v[k] := Max(YAN(v, k), x)
        else if k = "Account|From"
            v[k] := YAV(v, k) (YAV(v, k) = "" ? "" : ";") x
        else if YAV(v, k) = ""
            v[k] := x
}

QJLists(accs, n := 5) {
    keys := [Map(), Map()]
    for i, a in accs
        keys[YAV(a.v, "Account|Star") = 1 ? 1 : 2][Format("{:014}", 99999999999999 - (YAV(a.v, "Account|Played") ~= "^\d{14}$" ? Integer(YAV(a.v, "Account|Played")) : 0)) Format("{:05}", i)] := a
    out := [[], []]
    for j, m in keys
        for k, a in m
            if out[j].Length < n
                out[j].Push(a)
    return out
}
QJIlluList(accs, isOpen, world := "") {
    keyed := []
    for a in accs {
        tagged := false
        for f in YAFlags(a.v)
            if RegExReplace(StrUpper(f), "[^A-Z]") ~= "^ILLUALT(ACC(OUNT)?)?S?$"
                tagged := true
        if !tagged || world != "" && (YAKhei(a.v) ? "khei" : "gaia") != world
            continue
        lives := YAV(a.v, "Life|Lives") = "" ? 0 : YAN(a.v, "Life|Lives") + 1
        ns := YAHasFlag(a.v, "Nightstone") && lives != 2
        keyed.Push({a: a, key: (isOpen.Call(a) ? 0 : 1) (ns ? 1 : 0) Format("{:03}", lives)})
    }
    loop keyed.Length - 1
        loop keyed.Length - A_Index
            if StrCompare(keyed[A_Index].key, keyed[A_Index + 1].key) < 0
                t := keyed[A_Index], keyed[A_Index] := keyed[A_Index + 1], keyed[A_Index + 1] := t
    out := []
    for k in keyed
        out.Push(k.a)
    return out
}
QJIlluPick(accs, isOpen, world := "") => (l := QJIlluList(accs, isOpen, world)).Length ? l[1].id : ""
