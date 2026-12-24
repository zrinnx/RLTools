
global TGSame := [["homeless", "i)\bhomeless man\b"], ["sickgirl", "i)\b(sick girl|Ellie's mother)\b"], ["scroomgirl", "i)\b(Scroom girl|Lachesis|Scroom quest)\b"], ["fanari", "i)\bFanari's flower\b"], ["toilet", "i)\bToilet Hand\b"]
    , ["reneri", "i)\bReneri\b"], ["rita", "i)\bRita\b"], ["helmet", "i)\bKyley's promise\b"], ["rem", "i)^Rem's Training"], ["dragonspeech", "i)\bDragon Speech\b"], ["khei", "i)^Go to Khei\b"]]

TGListRows(l) => l.type = "Custom" || l.type = "Build" ? CLRows(l.state) : ECItems(l.type)
TGKey(id, text) {
    if RegExMatch(id, "^s_\d+_(\w+?)_((?:al|or)\d*)$") || !(id ~= "^s_\d+_")
        for s in TGSame
            if text ~= s[2] && !(text ~= "i)then .*then ")
                return "same_" s[1]
    if text ~= TGSame[8][2]
        return "same_helmet"
    if RegExMatch(id, "^s_0_Quest_(\w+)$", &m)
        return "same_" m[1]
    return RegExMatch(id, "^s_\d+_(\w+)$", &m) ? m[1] : id
}
TGSteps(type, state, n) {
    out := [], cls := ""
    for it in TGListRows({type: type, state: state}) {
        if it.kind = "cls"
            cls := it.text
        if it.HasOwnProp("page") && it.page != "steps" || !(it.kind ~= "^(check|tally|spells)$")
            continue
        own := it.max || it.kind != "check" || SubStr(it.id, 1, 2) = "l_"
        out.Push({key: own ? n "|" it.id : TGKey(it.id, it.text), text: it.text, cls: cls = "" ? StrUpper(type) : cls, max: it.max, kind: it.kind, hits: [{l: n, id: it.id}]})
    }
    return out
}
TGMerge(a, b) {
    n := a.Length, m := b.Length, len := []
    loop n + 1
        one := [], one.Length := m + 1, len.Push(one)
    i := n + 1
    while i >= 1 {
        j := m + 1
        while j >= 1 {
            if i > n || j > m
                len[i][j] := (n + 1 - i) + (m + 1 - j)
            else if a[i].key = b[j].key
                len[i][j] := len[i + 1][j + 1] + 1
            else
                len[i][j] := Min(len[i + 1][j], len[i][j + 1]) + 1
            j--
        }
        i--
    }
    out := [], i := j := 1
    while i <= n || j <= m {
        if i <= n && j <= m && a[i].key = b[j].key {
            x := a[i], one := {key: x.key, text: StrLen(b[j].text) > StrLen(x.text) ? b[j].text : x.text, cls: x.cls, max: x.max, kind: x.kind, hits: x.hits.Clone()}
            one.hits.Push(b[j].hits*), out.Push(one), i++, j++
        } else if j > m || i <= n && len[i + 1][j] <= len[i][j + 1]
            out.Push(a[i++])
        else
            out.Push(b[j++])
    }
    return out
}
TGRows(lists) {
    all := [], need := Map(), order := [], rows := []
    for n, l in lists {
        steps := TGSteps(l.type, l.state, n), all := n = 1 ? steps : TGMerge(all, steps)
        if l.type = "Custom" || l.type = "Build"
            for it in CLRows(l.state)
                if it.page = "need" && it.kind = "tally" && !it.HasOwnProp("sub") {
                    if !need.Has(it.id)
                        need[it.id] := {kind: "tally", id: it.id, text: RegExReplace(it.text, " \(\d+ more \w+\)$"), max: 0, page: "need", who: "", step: it.step, bank: it.HasOwnProp("bank") ? it.bank : "", hits: []}, order.Push(it.id)
                    need[it.id].max += it.max, need[it.id].hits.Push({l: n, id: it.id, max: it.max})
                }
    }
    Row(kind, text, page, id := "") => rows.Push({kind: kind, id: id, text: text, page: page, who: "", max: 0})
    Row("sec", "ALL OF THEM TOGETHER", "need")
    for id in order
        rows.Push(need[id])
    Row("sec", "STEPS", "steps"), cls := ""
    for s in all {
        if s.cls != cls
            cls := s.cls, Row("cls", cls, "steps")
        who := ""
        for h in s.hits
            who .= (who = "" ? "" : " + ") lists[h.l].title
        rows.Push({kind: "check", id: "t_" s.hits[1].l "_" s.hits[1].id, text: s.text, page: "steps", who: "", max: s.max, hits: s.hits, names: who})
    }
    Row("sec", "THE LISTS IN IT", "setup")
    for n, l in lists
        rows.Push({kind: "goal", id: n, text: l.title, via: "", page: "setup", who: "", max: 0})
    Row("addl", "", "setup")
    Row("info", "Every list keeps its own order. What two of them need at the same place is one stop. Ticks count on the lists themselves, so they always agree.", "setup")
    return rows
}
TGOne(l, id) {
    for it in TGListRows(l)
        if it.id = id
            return it
    return ""
}
TGState(lists, rows) {
    st := {checked: Map(), tally: Map(), spells: [], goals: []}, own := []
    for l in lists {
        m := Map()
        for it in TGListRows(l)
            if it.id != ""
                m[it.id] := it
        own.Push(m)
    }
    for r in rows {
        if !r.HasOwnProp("hits")
            continue
        if r.kind = "tally" {
            sum := 0
            for h in r.hits
                sum += Min(h.max, CLT(lists[h.l].state, h.id))
            st.tally[r.id] := sum
            continue
        }
        done := true, left := ""
        for h in r.hits {
            ok := own[h.l].Has(h.id) && ECIsDone(own[h.l][h.id], lists[h.l].state)
            if !ok
                done := false, left .= (left = "" ? "" : " + ") lists[h.l].title
            if r.max
                st.tally[r.id] := CLT(lists[h.l].state, h.id)
        }
        if done
            st.checked[r.id] := 1
        else
            r.names := left
    }
    return st
}
TGPut(lists, row, n) {
    now := 0
    for h in row.hits
        now += Min(h.max, CLT(lists[h.l].state, h.id))
    d := Max(0, Min(row.max, n)) - now, up := d > 0
    loop row.hits.Length {
        h := row.hits[up ? A_Index : row.hits.Length + 1 - A_Index], st := lists[h.l].state, has := Min(h.max, CLT(st, h.id))
        by := up ? Min(d, h.max - has) : Max(d, -has)
        if by
            CLPut(st, h.id, has + by), d -= by
    }
}
