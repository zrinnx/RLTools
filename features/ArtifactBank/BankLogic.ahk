global ABMax := 2, ABMostSilver := 10000, ABMostFlowers := 10
global ABPhoenix := "Phoenix Down", ABFlower := "Phoenix Flower", ABSilver := "Silver"
global ABArts := ["Rift Gem", "Mysterious Artifact", "Lannis' Amulet", "Amulet of the White King", "Howler Friend", "Nightstone"], ABKheiArts := ["Rift Gem"]
global ABSpecials := ["Scroll of Telorum", "Scroll of Trahere", "Ice Essence"]
ABScrolls(list) {
    for i, s in list
        list[i] := s = "Gelidus" ? "Ice Essence" : "Scroll of " s
    return list
}
global ABPicks := Map("SCROLLS", ABScrolls(["Celeritas", "Trickstus", "Sagitta Sol", "Scrupus", "Viribus", "Velo", "Telorum", "Armis", "Snarvindur", "Ignis", "Gelidus", "Trahere", "Nocere"
        , "Manus Dei", "Fimbulvetr", "Contrarium", "Hoppa", "Percutiens", "Sraunus", "Shrieker Summoning"])
    , "POTIONS", ["Health Potion", "Feather Feet", "Fire Protection", "Tespian Elixir", "Bone Growth", "Clot Control", "Flora Flourish", "Forlara's Blood", "Ice Protection", "Inner Fire"
        , "Kingsbane", "Liquid Life", "Liquid Locks", "Liquid Wisdom", "Lordsbane", "Quiet Vial", "Shifting Serum", "Silver Sun", "Switch Witch", "Transfiguring Elixir", "Vulture Egg", "Crystal Extract"]
    , "OTHER", ["Ice Essence", "Uncooked Meat", "Meat", "Tasty Meat", "Savory Meat", "Delicious Meat", "Mouth-Watering Meat", "Super Salad"])

ABAcc(id, v) {
    acc := {id: id, name: YATitle(v), khei: YAKhei(v), info: YAV(v, "Bank|Info"), items: Map()}
    acc.items.CaseSense := false
    for k, n in v
        if SubStr(k, 1, 6) = "Items|" && IsInteger(n) && n > 0
            acc.items[SubStr(k, 7)] := Integer(n)
    return acc
}
ABInBank(v) {
    if YAHasFlag(v, "BANK")
        return true
    for k, n in v
        if SubStr(k, 1, 6) = "Items|"
            return true
    return false
}
ABKind(item) => item = ABSilver ? "money" : item = ABPhoenix ? "pd" : item = ABFlower ? "flower" : YAIsOneOf(ABArts, item) ? "art" : YAIsOneOf(ABSpecials, item) ? "special" : "other"
ABHas1(acc, item) => acc.items.Has(item) ? acc.items[item] : 0
ABUsed(acc) {
    n := 0
    for item, k in acc.items
        n += ABKind(item) ~= "art|special" ? k : 0
    return n
}
ABRoom(acc, item) {
    has := ABHas1(acc, item)
    switch ABKind(item) {
        case "money": return Max(0, ABMostSilver - has)
        case "pd": return acc.khei ? 0 : Max(0, 1 - has)
        case "flower": return acc.khei ? Max(0, ABMostFlowers - has) : 0
        case "art": return Max(0, ABMax - ABUsed(acc))
        case "special":
            for s in ABSpecials
                if ABHas1(acc, s)
                    return 0
            return Max(0, Min(1, ABMax - ABUsed(acc)))
    }
    return Max(0, 99999 - has)
}
ABCount(accs, item) {
    n := 0
    for acc in accs
        n += ABHas1(acc, item)
    return n
}
ABSort(list, key) {
    out := []
    for acc in list {
        at := out.Length + 1, k := key(acc)
        while at > 1 && ((c := key(out[at - 1]) - k) > 0 || !c && StrCompare(out[at - 1].name, acc.name) > 0)
            at--
        out.InsertAt(at, acc)
    }
    return out
}
ABHolders(accs, item) {
    out := []
    for acc in accs
        if ABHas1(acc, item)
            out.Push(acc)
    return ABSort(out, (a) => item = ABSilver ? ABHas1(a, item) : 0)
}
ABFree(accs, item) {
    out := []
    for acc in accs
        if ABRoom(acc, item)
            out.Push(acc)
    k := ABKind(item)
    return ABSort(out, (a) => k ~= "money|flower" ? -ABHas1(a, item) : k ~= "art|special" ? ABUsed(a) : 0)
}
ABPlanIn(accs, n) {
    rows := []
    for acc in ABFree(accs, ABSilver) {
        if n <= 0
            break
        add := Min(n, ABRoom(acc, ABSilver)), n -= add
        rows.Push({id: acc.id, name: acc.name, add: add, now: ABHas1(acc, ABSilver) + add})
    }
    while n > 0
        add := Min(n, ABMostSilver), n -= add, rows.Push({id: "", name: "a new account", add: add, now: add})
    return rows
}
ABPlanOut(accs, n) {
    rows := []
    for acc in ABHolders(accs, ABSilver) {
        if n <= 0
            break
        take := Min(n, ABHas1(acc, ABSilver)), n -= take
        rows.Push({id: acc.id, name: acc.name, add: -take, now: ABHas1(acc, ABSilver) - take})
    }
    return {rows: rows, left: n}
}
ABCan(accs, moves) {
    at := Map()
    for acc in accs
        at[acc.id] := {id: acc.id, name: acc.name, khei: acc.khei, items: acc.items.Clone()}
    for pass in [-1, 1]
        for m in moves {
            if m.n * pass <= 0
                continue
            if !at.Has(m.id)
                return "That account isn't here any more."
            acc := at[m.id], has := ABHas1(acc, m.item)
            if m.n < 0 && has < -m.n
                return acc.name " has only " ABNum(has) " " ABSaid1(m.item, has, acc.khei) "."
            if m.n > 0 && ABRoom(acc, m.item) < m.n
                return acc.name " has no room for " (m.n = 1 ? "it" : ABNum(m.n)) "."
            if has + m.n
                acc.items[m.item] := has + m.n
            else
                acc.items.Delete(m.item)
        }
    return ""
}
ABOpposite(moves) {
    out := []
    for m in moves
        out.Push({id: m.id, item: m.item, n: -m.n})
    return out
}
ABClean(text) {
    t := Trim(SubStr(Trim(RegExReplace(text, "[\[\]=;|\s]+", " ")), 1, 40))
    for list in [[ABSilver, ABPhoenix, ABFlower], ABArts, ABSpecials, ABPicks["SCROLLS"], ABPicks["POTIONS"], ABPicks["OTHER"]]
        for s in list
            if s = t || s = "Scroll of " t
                return s
    return t
}
ABNumber(text) => IsInteger(t := RegExReplace(text, "[\s,.']")) && StrLen(t) < 10 ? Max(0, Integer(t)) : ""
ABNum(n) => RegExReplace(n, "\B(?=(\d{3})+$)", ",")
ABSaid1(item, n := 2, khei := false) {
    if item = ABSilver
        return khei ? "Valu" : "silver"
    if n = 1
        return item
    if SubStr(item, 1, 10) = "Scroll of "
        return "Scrolls" SubStr(item, 7)
    return item ~= "(Potion|Elixir|Down|Flower|Gem|Artifact|Amulet|Essence|Nightstone|Friend)$" ? item "s" : item
}
ABSays(acc) {
    s := ""
    Add(t) => s .= (s = "" ? "" : ", ") t
    if n := ABHas1(acc, ABSilver)
        Add(ABNum(n) " " ABSaid1(ABSilver, n, acc.khei))
    for item, n in acc.items
        if item != ABSilver
            Add((n > 1 ? ABNum(n) " " : "") ABSaid1(item, n))
    return s
}
ABMatch(accs, text) {
    first := [], rest := []
    for acc in accs
        if text = "" || (at := InStr(acc.name, text)) = 1
            first.Push(acc)
        else if at || InStr(acc.info, text)
            rest.Push(acc)
    first.Push(rest*)
    return first
}
ABLine(why, moves) {
    s := "bank`t" RegExReplace(why, "[\t\r\n]+", " ")
    for m in moves
        s .= "`t" m.id "|" m.item "|" m.n
    return s
}
ABUnline(text) {
    p := StrSplit(text, "`t"), moves := []
    if p.Length < 3 || p[1] != "bank"
        return ""
    loop p.Length - 2
        if (q := StrSplit(p[A_Index + 2], "|")).Length = 3 && IsInteger(q[3])
            moves.Push({id: q[1], item: q[2], n: Integer(q[3])})
    return {why: p[2], moves: moves}
}
ABOldLine(text) {
    items := Map()
    for part in StrSplit(text, ",")
        if RegExMatch(part, "^(.+):(\d+)$", &m)
            nm := Trim(m[1]), nm := InStr(nm, "Rift Gem (") = 1 ? "Rift Gem" : nm, items[nm] := (items.Has(nm) ? items[nm] : 0) + Integer(m[2])
    return {items: items, khei: InStr(text, "Rift Gem (Khei)") && !InStr(text, "Rift Gem (Gaia)")}
}

ABOtherSilver(accs, khei, all := false) {
    out := []
    for a in accs
        if !ABInBank(a.v) && YAKhei(a.v) = khei && (n := Integer("0" RegExReplace(YAV(a.v, "Account|Silver"), "\D"))) > 0
            out.Push({id: a.id, name: YATitle(a.v), n: n})
    loop out.Length - 1 {
        i := A_Index
        loop out.Length - i
            if out[A_Index].n < out[A_Index + 1].n
                t := out[A_Index], out[A_Index] := out[A_Index + 1], out[A_Index + 1] := t
    }
    if !all && out.Length > 10
        out.Length := 10
    return out
}
