; ============================================================================
;  ClassLogic - the "Custom" checklists: classes (with how many skills, for how many accounts), potions and your own lines, and
;  all the maths behind them. Pure logic on ClassData.ahk, tested by tests\test_class.ahk.
;    state.goals   [{gid, kind: "class", cls, via, sk: Map(class -> skills)} | {gid, kind: "potion", name, n}
;                   | {gid, kind: "line", text, max}]      (0 skills of a class = you already have it)
;    state.tally   ac accounts, dn accounts done, gear 1 = with armour and weapons, x2 1 = your Alchemist makes two a brew,
;                  mob 1 - 3 the monster to count in, and how many you have of everything ("silver", "p_...", "i_...")
;    CLNewGoal(cls)          a class goal: the whole path, each earlier class with just the skills the next one needs
;    CLPath(cls, via)        ["Thief", "Spy", "Whisperer"]
;    CLNeeded(cls, via, of)  how many skills of class "of" the rest of the path needs
;    CLCalc(state)           one account: {silver, insight, potions: Map, items: Map, zs: [a number per class], grips, steps}
;    CLRows(state)           everything the checklist shows, top to bottom ("check" and "tally" rows can be done)
;    CLItems(state)          only those
;    CLNext(state)           an account is done: its steps clear, what it used comes off what you have
;    CLBack(state)           UNDO of that
;    CLPut(state, id, n)     sets how many you have; potions you make take their ingredients
;    CLPack / CLUnpack       a goal as one line of text
; ============================================================================
#Include %A_LineFile%\..\ClassData.ahk

global CLMobs := [{name: "Zombie Scroom", x: 1}, {name: "Shrieker", x: 1.6}, {name: "Evil Eye", x: 1.28}]   ; (by their health: 320, 200, 250)

CLId(s) => RegExReplace(s, "\W")
CLT(state, id, def := 0) => state.tally.Has(id) ? state.tally[id] : def
CLNum(n) => RegExReplace(Integer(n) "", "\B(?=(\d{3})+$)", ",")          ; 12,340
CLMany(n, name) => CLNum(n) " " name (n = 1 || name ~= "i)(s|silver|Valu|Insight|\))$" ? "" : "s")
CLAccounts(state) => Max(1, CLT(state, "ac", 1))
CLLeft(state) => Max(0, CLAccounts(state) - CLT(state, "dn"))

CLNeeds(cls, via) {                                  ; what this class builds on, with your choice of the first one
    need := CLClass[cls].need.Clone()
    if CLClass[cls].alt.Length && via != "" && via != need[1][1]
        for a in CLClass[cls].alt
            if a = via
                need[1] := [a, CLClass[a].n]
    return need
}

CLPath(cls, via := "", out := "") {
    if !IsObject(out)
        out := []
    for n in CLNeeds(cls, via)
        CLPath(n[1], via, out)
    for c in out
        if c = cls
            return out
    out.Push(cls)
    return out
}

CLNeeded(cls, via, of) {
    most := 0
    for c in CLPath(cls, via)
        for n in CLNeeds(c, via)
            if n[1] = of
                most := Max(most, n[2])
    return most
}

CLNewGoal(cls, via := "") {
    sk := Map()
    for c in CLPath(cls, via)
        sk[c] := c = cls ? CLClass[c].n : CLNeeded(cls, via, c)
    return {gid: 0, kind: "class", cls: cls, via: via, sk: sk}
}

CLAddGoal(state, goal) {
    top := 0
    for o in state.goals
        top := Max(top, o.gid)
    goal.gid := top + 1
    state.goals.Push(goal)
    return goal
}

; the skills of one class in a goal; having a class already means having everything before it too
CLSetSkills(goal, cls, n) {
    c := CLClass[cls], goal.sk[cls] := Max(cls = goal.cls ? 1 : 0, Min(c.n, n))
    if !goal.sk[cls]
        for p in CLPath(cls, goal.via)
            goal.sk[p] := 0
}

CLSetVia(goal, via) {
    keep := goal.sk[goal.cls], fresh := CLNewGoal(goal.cls, via)
    goal.via := via, goal.sk := fresh.sk, goal.sk[goal.cls] := keep
}

CLCost(c, n) {                                       ; the first n skills
    sum := 0
    loop n
        sum += IsObject(c.cost) ? c.cost[A_Index] : c.cost
    return sum
}
CLZs(c, n) {
    if !IsObject(c.zs)
        return c.zs < 0 ? 0 : c.zs * n
    sum := 0
    loop n
        sum += c.zs[A_Index]
    return sum
}
CLKills(zs, mob) => Ceil(Round(zs * CLMobs[mob].x, 3))

CLPlus(m, k, n) => m[k] := (m.Has(k) ? m[k] : 0) + n

; from this alignment (+ Orderly, - Chaotic) to what a class wants: {text, pos, silver, grips} and the potions it takes
CLAlign(pos, want, potions, used) {
    r := {text: "", pos: pos, silver: 0, grips: 0}
    if want = ""
        return r
    if want = "orderly" || want = "neutral" {
        if want = "orderly" && pos >= 0 || want = "neutral" && (pos = 0 || pos = 1)
            r.text := pos ? "" : want = "orderly" ? "Don't go Chaotic: it has to be Neutral or Orderly." : "Stay Neutral (0 or 1 Orderly)."
        else if pos < 0 {
            n := Ceil(-pos / 2), CLPlus(potions, "Tespian Elixir", n), r.pos := 0
            r.text := "Back to Neutral: drink " CLMany(n, "Tespian Elixir") "."
        } else
            r.pos := 0, r.text := "Back to Neutral: " CLMany(Ceil(pos / 2), "grip") " (2 Chaotic each).", r.grips := Ceil(pos / 2)
        return r
    }
    if want < 0 {
        if pos <= want
            return r
        r.grips := Ceil((pos - want) / 2), r.pos := pos - 2 * r.grips
        r.text := "Get to " (-want) " Chaotic: " CLMany(r.grips, "grip") " (2 each). A Master Assassin target counts for 10."
        return r
    }
    if pos >= want
        return r
    n := 0, how := ""
    while r.pos < Min(10, want)
        r.pos := Min(10, r.pos + 2), n++
    if n
        CLPlus(potions, "Tespian Elixir", n), how := "drink " CLMany(n, "Tespian Elixir")
    for q in CLQuests
        if r.pos < want && !used.Has(q[1]) {
            used[q[1]] := 1, r.pos += q[2], r.silver += q[3], how .= (how = "" ? "" : ", then ") q[1]
            if q[4] != ""
                CLPlus(potions, q[4], 1)
        }
    if r.pos < want {
        rots := Ceil((want - r.pos) / 4), how .= (how = "" ? "" : ", then ") CLMany(rots, "rot") " (4 each; or " CLMany(Ceil((want - r.pos) / 3), "Shrieker") " to the Monster Officer)"
        r.pos += rots * 4
    }
    r.text := "Get to " want " Orderly: " how "."
    return r
}

CLCalc(state) {
    r := {silver: 0, insight: 0, potions: Map(), items: Map(), zs: [], grips: 0, steps: []}
    gear := CLT(state, "gear", 1), mob := CLT(state, "mob", 1)
    for goal in state.goals {
        if goal.kind != "class"
            continue
        pos := 0, used := Map(), path := CLPath(goal.cls, goal.via)
        for cls in path {
            c := CLClass[cls], n := goal.sk.Has(cls) ? goal.sk[cls] : c.n, steps := [], pre := "s_" goal.gid "_" CLId(cls) "_"
            if c.plan.Length {                       ; a method: its own steps
                r.silver += c.pay
                for o in c.pots
                    CLPlus(r.potions, o[1], o[2])
                for b in c.bring
                    CLPlus(r.items, b[1], b[2])
                for i, s in c.plan
                    steps.Push(["p" i, s])
                r.steps.Push({cls: cls, n: n, pre: pre, steps: steps})
                continue
            }
            if !n {                                  ; you have it: its alignment as well
                if IsNumber(c.align)
                    pos := c.align > 0 ? Max(pos, c.align) : Min(pos, c.align)
                continue
            }
            a := CLAlign(pos, c.align, r.potions, used)
            pos := a.pos, r.silver += a.silver, r.grips += a.grips
            if a.text != ""
                steps.Push(["al", a.text])
            if z := CLZs(c, n) {
                r.zs.Push(z)
                steps.Push(["xp", "Kill " CLMany(CLKills(z, mob), CLMobs[mob].name) " with " (c.weapon = "Fist" ? "your fists" : c.weapon = "Axe" ? "an axe" : cls = "Samurai" || cls = "Ashigaru" ? "the katana" : "a " StrLower(c.weapon)) " (experience)."])
            } else if IsNumber(c.zs) && c.zs < 0
                steps.Push(["xp", "Get " StrLower(c.weapon) " experience (the wiki has no number for it yet)."])
            for i, s in c.steps
                steps.Push(["q" i, s])
            for i, s in c.each
                if i <= n
                    steps.Push(["e" i, s])
            brought := ""
            for b in c.bring {
                k := b[3] = "each" ? b[2] * n : b[3] <= n ? b[2] : 0
                if k
                    CLPlus(r.items, b[1], k), brought .= (brought = "" ? "" : ", ") CLNum(k) " " b[1]
            }
            if brought != ""
                steps.Push(["br", "Bring " brought "."])
            sum := CLCost(c, n)
            if c.cur = "Insight"
                r.insight += sum
            else
                r.silver += sum
            for o in c.once
                r.silver += o[2], steps.Push(["o" A_Index, "Pay for: " o[1] " (" CLNum(o[2]) " silver)."])
            all := c.n = 1 ? "Get all its skills" : n = c.n ? "Buy all " n " skills" : "Buy " CLMany(n, "skill")
            steps.Push(["buy", all ": " c.where (sum ? " (" CLNum(sum) " " c.cur ")" : "") "."])
            if gear
                for o in c.gear
                    r.silver += o[2], steps.Push(["g" A_Index, "Buy its " o[1] " (" CLNum(o[2]) " silver)."])
            if c.unsure != ""
                steps.Push(["", c.unsure])
            r.steps.Push({cls: cls, n: n, pre: pre, steps: steps})
        }
    }
    return r
}

; how many potions and ingredients are still needed: {potions: Map(name -> to have), brews: Map(name -> brews left), items: Map}
CLStuff(state, calc) {
    left := CLLeft(state), x2 := CLT(state, "x2"), o := {potions: Map(), brews: Map(), items: Map()}
    for name, n in calc.potions
        if n * left
            CLPlus(o.potions, name, n * left)
    for goal in state.goals
        if goal.kind = "potion"
            CLPlus(o.potions, goal.name, goal.n)
    for name, n in o.potions {
        b := CLBrews(n - CLT(state, "p_" CLId(name)), x2), o.brews[name] := b
        for i in CLPotions[name]
            if b
                CLPlus(o.items, i[1], i[2] * b)
    }
    for name, n in calc.items
        if n * left
            CLPlus(o.items, name, n * left)
    return o
}
CLBrews(n, x2) => Max(0, Ceil(n / (x2 ? 2 : 1)))

CLRows(state) {
    rows := [], lines := 0, real := false, calc := CLCalc(state), left := CLLeft(state), ac := CLAccounts(state), mob := CLT(state, "mob", 1), hasClass := false
    Row(kind, id, text, more := "") {
        o := {kind: kind, id: id, text: text, max: 0}
        if IsObject(more)
            for k, v in more.OwnProps()
                o.%k% := v
        rows.Push(o)
    }
    Row("sec", "", "WHAT YOU WANT")
    for goal in state.goals
        switch goal.kind {
            case "class":
                hasClass := true, alt := [], real := real || !CLClass[goal.cls].plan.Length
                for cls in CLPath(goal.cls, goal.via)
                    if CLClass[cls].alt.Length
                        alt := CLClass[cls].alt
                Row("goal", goal.gid, goal.cls, {via: alt.Length ? "VIA " StrUpper(goal.via = "" ? alt[1] : goal.via) : ""})
                for cls in CLPath(goal.cls, goal.via) {
                    if CLClass[cls].plan.Length
                        continue
                    c := CLClass[cls], n := goal.sk.Has(cls) ? goal.sk[cls] : c.n, need := cls = goal.cls ? 0 : CLNeeded(goal.cls, goal.via, cls)
                    Row("opt", "sk_" goal.gid "_" CLId(cls), cls " skills", {val: n ? n " / " c.n : "GOT IT", low: n && n < need ? need : 0})
                }
            case "potion":
                Row("goal", goal.gid, goal.name, {via: ""}), Row("opt", "n_" goal.gid, "How many", {val: CLNum(goal.n), low: 0})
        }
    Row("add", "", "")
    if hasClass {
        Row("opt", "ac", "For how many accounts", {val: CLNum(ac), low: 0})
        if real
            Row("tog", "gear", "Armour and weapons too", {val: CLT(state, "gear", 1) ? "ON" : "OFF", on: CLT(state, "gear", 1)})
        if calc.zs.Length
            Row("tog", "mob", "Count experience in", {val: StrUpper(CLMobs[mob].name) "S", on: 0})
    }
    stuff := CLStuff(state, calc)
    if stuff.potions.Count
        Row("tog", "x2", "Your Alchemist makes 2 a brew", {val: CLT(state, "x2") ? "ON" : "OFF", on: CLT(state, "x2")})
    if calc.silver * left || calc.insight * left || stuff.potions.Count || stuff.items.Count {
        Row("sec", "", !hasClass ? "WHAT YOU NEED" : left > 1 ? "WHAT YOU NEED FOR " left " ACCOUNTS" : "WHAT YOU NEED")
        info := ""
        if left > 1 {
            info := "Each account: "
            for p in [[calc.silver, "silver"], [calc.insight, "Insight"]]
                if p[1]
                    info .= (A_Index = 2 && calc.silver ? ", " : "") CLNum(p[1]) " " p[2]
            for name, n in calc.potions
                info .= ", " CLMany(n, name)
            info := StrReplace(info, ": , ", ": ") "."
        }
        kills := 0
        for z in calc.zs
            kills += CLKills(z, mob)
        if kills && left
            info .= (info = "" ? "" : " ") "Experience: about " CLMany(kills * left, CLMobs[mob].name) (left > 1 ? " in all" : "") "."
        if calc.grips && left
            info .= (info = "" ? "" : " ") "Grips for Chaotic: " CLNum(calc.grips * left) "."
        if info != ""
            Row("info", "", info)
        if calc.silver * left
            Row("tally", "silver", "Silver", {max: calc.silver * left, step: 50})
        if calc.insight * left
            Row("tally", "insight", "Insight", {max: calc.insight * left, step: 10})
        for name, n in stuff.potions
            Row("tally", "p_" CLId(name), name ": made" (stuff.brews[name] && CLT(state, "x2") ? " (" stuff.brews[name] " more " (stuff.brews[name] = 1 ? "brew)" : "brews)") : ""), {max: n, step: 1})
        for name, n in stuff.items
            Row("tally", "i_" CLId(name), name, {max: n, step: name = "Valu" ? 50 : 1})
    }
    if hasClass {
        Row("sec", "", ac = 1 ? "STEPS" : left ? "STEPS FOR ACCOUNT " Min(ac, CLT(state, "dn") + 1) " OF " ac : "ALL " ac " ACCOUNTS DONE")
        if left
            for part in calc.steps {
                Row("cls", "", StrUpper(part.cls))
                for s in part.steps
                    s[1] = "" ? Row("info", "", s[2]) : Row("check", part.pre s[1], s[2])
            }
        if ac > 1
            Row("btn", "next", left ? "THIS ACCOUNT IS DONE  (" CLT(state, "dn") " / " ac ")" : "", {back: CLT(state, "dn") > 0})
    }
    for goal in state.goals
        if goal.kind = "line" {
            if !lines
                lines := 1, Row("sec", "", "YOUR OWN LINES")
            Row(goal.max ? "tally" : "check", "l_" goal.gid, goal.text, {max: goal.max, step: 1, own: goal.gid})
        }
    return rows
}

CLItems(state) {
    out := []
    for r in CLRows(state)
        if r.kind = "check" || r.kind = "tally"
            out.Push(r)
    return out
}

CLNext(state) {
    if !CLLeft(state)
        return
    calc := CLCalc(state), state.back := {tally: state.tally.Clone(), checked: state.checked.Clone()}
    Take(id, n) => state.tally[id] := Max(0, CLT(state, id) - n)
    Take("silver", calc.silver), Take("insight", calc.insight)
    for name, n in calc.potions
        Take("p_" CLId(name), n)
    for name, n in calc.items
        Take("i_" CLId(name), n)
    CLClearSteps(state)
    state.tally["dn"] := CLT(state, "dn") + 1
}
CLBack(state) {                                      ; not done after all: right after CLNext everything is as it was, later only the count
    b := state.HasOwnProp("back") ? state.back : "", state.back := ""
    if IsObject(b) && CLT({tally: b.tally}, "dn") = CLT(state, "dn") - 1 && CLT({tally: b.tally}, "ac", 1) = CLT(state, "ac", 1)
        state.tally := b.tally, state.checked := b.checked
    else
        state.tally["dn"] := Max(0, CLT(state, "dn") - 1)
}

CLClearSteps(state) {
    for id in state.checked.Clone()
        if SubStr(id, 1, 2) = "s_"
            state.checked.Delete(id)
}

CLPut(state, id, n) {
    top := 0
    for it in CLItems(state)
        if it.id = id
            top := it.max
    n := Max(0, Min(top, n)), was := CLT(state, id)
    if SubStr(id, 1, 2) = "p_" && n > was {          ; made some: their ingredients are used up
        before := CLStuff(state, calc := CLCalc(state)).brews, state.tally[id] := n, after := CLStuff(state, calc).brews
        for name, b in before
            if "p_" CLId(name) = id
                for i in CLPotions[name]
                    k := "i_" CLId(i[1]), state.tally[k] := Max(0, CLT(state, k) - i[2] * (b - after[name]))
    }
    state.tally[id] := n
}

CLPack(goal) {
    switch goal.kind {
        case "class":
            s := ""
            for c in CLPath(goal.cls, goal.via)
                s .= (s = "" ? "" : ",") c "=" goal.sk[c]
            return "class|" goal.cls "|" goal.via "|" s
        case "potion": return "potion|" goal.name "|" goal.n
    }
    return "line|" goal.max "|" goal.text
}

CLUnpack(gid, s) {                                   ; "" when it isn't one (or a class / potion that's gone)
    if !InStr(s, "|")
        return ""
    p := StrSplit(s, "|", , 4)
    switch p[1] {
        case "class":
            if p.Length < 4 || !CLClass.Has(p[2]) || p[3] != "" && !CLClass.Has(p[3])
                return ""
            goal := CLNewGoal(p[2], p[3]), goal.gid := gid
            for kv in StrSplit(p[4], ",")
                if RegExMatch(kv, "^(.+)=(\d+)$", &m) && goal.sk.Has(m[1])
                    goal.sk[m[1]] := Min(CLClass[m[1]].n, Integer(m[2]))
            return goal
        case "potion":
            if p.Length < 3 || !CLPotions.Has(p[2]) || !IsInteger(p[3])
                return ""
            return {gid: gid, kind: "potion", name: p[2], n: Integer(p[3])}
        case "line":
            if p.Length < 3 || !IsInteger(p[2])
                return ""
            return {gid: gid, kind: "line", max: Integer(p[2]), text: p[3] (p.Length > 3 ? "|" p[4] : "")}
    }
    return ""
}

; your own line: "50 Scrooms" counts to 50, anything else is a line to tick
CLOwnLine(text) {
    text := Trim(text)
    if RegExMatch(text, "i)^(\d{1,6})\s*x?\s+(\S.*)$", &m) && Integer(m[1]) > 1
        return {gid: 0, kind: "line", max: Integer(m[1]), text: m[2]}
    return {gid: 0, kind: "line", max: 0, text: text}
}

; a line's text in a short list of classes: "Spy  (super)"
CLList(weapon) {
    out := []
    for name in CLOrder
        if CLClass[name].weapon = weapon
            out.Push(CLClass[name].plan.Length ? name : name "  (" StrLower(CLClass[name].tier) ")")
    return out
}
CLWeapons() {
    out := [], seen := Map()
    for name in CLOrder
        if !seen.Has(w := CLClass[name].weapon)
            seen[w] := 1, out.Push(w)
    return out
}
