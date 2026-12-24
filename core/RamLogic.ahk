
RMAccounts(json) {
    at := 1
    try data := RMValue(json, &at)
    catch
        return ""
    if !(data is Array)
        return ""
    out := []
    for a in data {
        if !(a is Map) || !a.Has("Username") || !a.Has("UserID") || !(a["UserID"] ~= "^\d+$") || a["Username"] = ""
            continue
        out.Push({rid: a["UserID"] "", name: a["Username"], alias: RMText(a, "Alias"), desc: RMText(a, "Description"), group: RMText(a, "Group")})
    }
    return out
}
RMText(a, k) => a.Has(k) && !IsObject(a[k]) ? a[k] "" : ""
RMValue(s, &at) {
    static esc := Map("n", "`n", "r", "`r", "t", "`t", "b", "`b", "f", "`f")
    Skip() {
        while InStr(" `t`r`n", c := SubStr(s, at, 1)) && c != ""
            at++
        return c
    }
    c := Skip()
    if c = "{" || c = "[" {
        list := c = "[", out := list ? [] : Map(), at++
        if Skip() = (list ? "]" : "}")
            return (at++, out)
        loop {
            if !list {
                Skip(), key := RMValue(s, &at)
                if Skip() != ":"
                    throw Error("JSON")
                at++
            }
            val := RMValue(s, &at), list ? out.Push(val) : out[key] := val, c := Skip(), at++
            if c = (list ? "]" : "}")
                return out
            if c != ","
                throw Error("JSON")
        }
    }
    if c = '"' {
        out := "", at++
        loop {
            if !RegExMatch(s, 's)\G[^"\\]*', &m, at)
                throw Error("JSON")
            out .= m[0], at += m.Len, c := SubStr(s, at, 1)
            if c = '"'
                return (at++, out)
            if c = ""
                throw Error("JSON")
            e := SubStr(s, at + 1, 1), at += 2
            if e == "u"
                out .= Chr(Integer("0x" SubStr(s, at, 4))), at += 4
            else
                out .= esc.Has(e) ? esc[e] : e
        }
    }
    if !RegExMatch(s, "\G(true|false|null|-?[\d.]+(?:[eE][+-]?\d+)?)", &m, at)
        throw Error("JSON")
    at += m.Len
    return m[0] = "null" ? "" : m[0]
}

RMFolder(group) => (g := Trim(RegExReplace(group, "^\d{1,3}\s?"))) = "" && group != "" ? YAClean(group) : g = "Default" ? "" : YAClean(g)

RMMerge(list, ram) {
    news := [], changes := [], byRid := Map(), byName := Map(), seen := Map()
    byName.CaseSense := false
    for a in list
        if (rid := YAV(a.v, "Account|Rid")) != ""
            byRid[rid] := a
        else if YAV(a.v, "Account|Name") != ""
            byName[YAV(a.v, "Account|Name")] := a
    for r in ram {
        group := RMFolder(r.group), a := byRid.Has(r.rid) ? byRid[r.rid] : byName.Has(r.name) ? byName[r.name] : ""
        if !IsObject(a) {
            v := YANew(r.name), v["Account|Rid"] := r.rid, v["Account|Ram"] := "1", v["Account|From"] := "ram"
            YASet(v, "Account|Folder", group), YASet(v, "Account|RamGroup", group), YASet(v, "Account|Alias", YALine(r.alias)), YASet(v, "Account|Notes", RMOwnText(r.desc))
            news.Push(v)
            continue
        }
        seen[a.id] := 1, set := Map()
        Want(k, x) {
            if !(YAV(a.v, k) == x)
                set[k] := x
        }
        Want("Account|Name", r.name), Want("Account|Rid", r.rid), Want("Account|Ram", "1")
        if YAV(a.v, "Account|Folder") == YAV(a.v, "Account|RamGroup")
            Want("Account|Folder", group)
        Want("Account|RamGroup", group)
        if set.Count
            changes.Push({id: a.id, set: set})
    }
    for a in list
        if YAV(a.v, "Account|Ram") = "1" && !seen.Has(a.id)
            changes.Push({id: a.id, set: Map("Account|Ram", "0")})
    return {news: news, changes: changes}
}

RMOwnText(desc) => Trim(RegExReplace(StrReplace(desc, "`r"), "s)\n*\[RLTools\].*?\[/RLTools\]\n*", "`n"), " `t`n")
RMIsName(t) => t ~= "^\w{3,20}$" ? true : false
RMNames(text) {
    out := []
    for nm in StrSplit(text, ",", " ")
        if RMIsName(nm) && out.Length < 6
            out.Push(nm)
    return out
}
RMUsed(text, name) {
    s := name, n := 1
    for nm in RMNames(text)
        if nm != name && n < 6
            s .= "," nm, n++
    return s
}
RMSum(s) {
    b := Buffer(StrPut(s, "UTF-16")), StrPut(s, b, "UTF-16")
    return StrLen(s) "-" DllCall("ntdll\RtlComputeCrc32", "uint", 0, "ptr", b, "uint", b.Size, "uint")
}
RMTexts(v, r, was) {
    set := Map(), send := Map()
    Two(mine, theirs, w, Both) {
        if mine == theirs || w == RMSum(theirs)
            return mine
        return mine = "" || w == RMSum(mine) ? theirs : Both(mine, theirs)
    }
    theirs := YALine(r.alias), own := YAV(v, "Account|Alias"), x := Two(YAAlias(v), theirs, was[1], (m, t) => own = "" && t != "" ? t : m)
    if !(x == YAAlias(v)) {
        v := v.Clone(), YAPutAlias(v, x)
        if !(YAV(v, "Account|Alias") == own)
            set["Account|Alias"] := YAV(v, "Account|Alias")
    }
    if !((x := YAAlias(v)) == theirs)
        send["SetAlias"] := x
    theirs2 := RMOwnText(r.desc), notes := RMOwnText(YAV(v, "Account|Notes")), mine := RMJoinDesc(notes, YAV(v, "Account|Flags"))
    Both2(m, t) {
        a := RMSplitDesc(m), b := RMSplitDesc(t)
        body := InStr(a.body, b.body, true) ? a.body : InStr(b.body, a.body, true) ? b.body : a.body "`n`n" b.body
        return RMJoinDesc(body, RMFlagsBoth(a.flags, b.flags))
    }
    x := Two(mine, theirs2, was[2], Both2), sx := RMSplitDesc(x)
    if !(sx.body == notes)
        set["Account|Notes"] := sx.body
    if !(sx.flags == YAV(v, "Account|Flags"))
        set["Account|Flags"] := sx.flags
    if !(x == theirs2)
        send["SetDescription"] := x
    return {set: set, send: send, was: [RMSum(theirs), RMSum(theirs2)]}
}
RMSplitDesc(desc) {
    desc := Trim(StrReplace(desc, "`r"), " `t`n")
    at := InStr(desc, "`n", , -1), last := SubStr(desc, at + 1)
    if !(last ~= "^(__[^_\n]+)+$")
        return {body: desc, flags: ""}
    flags := ""
    for t in StrSplit(last, "__", " `t")
        if t != ""
            flags .= (flags = "" ? "" : ";") t
    return {body: Trim(SubStr(desc, 1, Max(0, at - 1)), " `t`n"), flags: flags}
}
RMJoinDesc(body, flags) {
    line := ""
    for t in StrSplit(flags, ";", " ")
        if t != ""
            line .= "__" t
    return body = "" ? line : line = "" ? body : body "`n`n" line
}
RMFlagsBoth(a, b) {
    out := a, have := Map(), have.CaseSense := false
    for t in StrSplit(a, ";", " ")
        have[t] := 1
    for t in StrSplit(b, ";", " ")
        if t != "" && !have.Has(t)
            out .= (out = "" ? "" : ";") t, have[t] := 1
    return out
}
RMFits(text) => StrLen(StrReplace(text, "`n", "`r`n")) <= 5000

RMLogTime(name) => RegExMatch(name, "i)_(\d{8})T(\d{6})Z_Player_[0-9A-F]+_last\.log$", &m) ? m[1] m[2] : ""
RMLogTid(text) => RegExMatch(text, "m)^\d{4}-\d\d-\d\dT[\d:.]+Z,[\d.]+,([0-9a-fA-F]{1,8}),", &m) ? Integer("0x" m[1]) : 0
RMPair(procs, logs) {
    gap(p, l) => Abs(DateDiff(l.at, p.start, "Seconds"))
    out := Map()
    for p in procs {
        best := "", tie := false
        for l in logs {
            d := DateDiff(l.at, p.start, "Seconds")
            if d < -2 || d > 10
                continue
            if best = "" || gap(p, l) < gap(p, best)
                best := l, tie := false
            else if gap(p, l) = gap(p, best)
                tie := true
        }
        if best = "" || tie
            continue
        for q in procs
            if q.pid != p.pid && gap(q, best) <= gap(p, best)
                tie := true
        if !tie
            out[p.pid] := best.file
    }
    return out
}
RMJobOf(text) {
    j := "", at := InStr(text, "Joining game '") ? 1 : 0
    while at && at := RegExMatch(text, "(?:^|\n)([^\n,]{0,40}),?[^\n]*?Joining game '([0-9a-fA-F-]{8,40})' place (\d{3,20})", &m, at)
        j := StrLower(m[2]) "|" m[3] "|" Trim(m[1]), at += m.Len
    return j
}
RMUserOf(text) {
    id := "", at := InStr(text, "GameJoinLoadTime]") ? 1 : 0
    while at && at := RegExMatch(text, "GameJoinLoadTime\][^\n]*?\buserid:(\d{2,20})(?=[^\d])", &m, at)
        id := m[1], at += m.Len
    return id
}
