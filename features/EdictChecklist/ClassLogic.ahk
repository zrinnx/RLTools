#Include %A_LineFile%\..\ClassData.ahk
#Include %A_LineFile%\..\BuildLogic.ahk

global CLBoundsMax := 50
global CLMobs := [{name: "Zombie Scroom", x: 1}, {name: "Shrieker", x: 1.6}, {name: "Evil Eye", x: 1.28}]

CLId(s) => RegExReplace(s, "\W")
CLT(state, id, def := 0) => state.tally.Has(id) ? state.tally[id] : def
CLNum(n) => RegExReplace(Integer(n) "", "\B(?=(\d{3})+$)", ",")
CLMany(n, name) => CLNum(n) " " name (n = 1 || name ~= "i)(s|silver|Valu|Insight|\))$" ? "" : "s")
CLAccounts(state) => Max(1, CLT(state, "ac", 1))
CLLeft(state) => Max(0, CLAccounts(state) - CLT(state, "dn"))

CLSplit(text) => RegExMatch(text, "^([^:.]{3,46}): (.+)$", &m) ? {head: m[1], more: StrUpper(SubStr(m[2], 1, 1)) SubStr(m[2], 2)} : {head: text, more: ""}
CLHasKeep(goal) {
    for c in CLPath(goal.cls, goal.via)
        if c = "Master Necromancer"
            return true
    return false
}
CLKhei(goal) {
    if goal.HasOwnProp("khei")
        return goal.khei
    for c in CLPath(goal.cls, goal.via) {
        if InStr(CLClass[c].where, "in Khei")
            return 1
        for s in CLClass[c].steps
            if InStr(s, "Go to Khei")
                return 1
    }
    return 0
}
CLArtis(goal) => CLGoalVal(goal, "arti") = "" ? [] : StrSplit(goal.arti, ";")
CLAzael(goal) => CLGoalVal(goal, "azael", 0) || InStr(CLGoalVal(goal, "arti"), "Azael Horns") ? 1 : 0
CLGate(goal) => CLGoalVal(goal, "gate", 0) && !CLAzael(goal) ? 1 : 0
CLHelm(goal) {
    if CLClass[goal.cls].plan.Length
        return 0
    if goal.HasOwnProp("helm")
        return goal.helm
    if CLClass[goal.cls].tier = "Subclass"
        return 0
    for c, n in goal.sk
        if !n
            return 0
    return 1
}
CLPays(step, silver) => (silver ? step.silver := silver : 0, step)
CLDone(it, state) => state.checked.Has(it.id) || it.max && CLT(state, it.id) >= it.max
CLGoalVal(goal, k, def := "") => goal.HasOwnProp(k) ? goal.%k% : def

CLNeeds(cls, via) {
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

CLGripWays() {
    One(cls, sk*) {
        g := CLNewGoal(cls), g.helm := 0
        loop sk.Length // 2
            g.sk[sk[A_Index * 2 - 1]] := sk[A_Index * 2]
        return g
    }
    Sigil() => One("Pilgrim Knight", "Sigil Knight Commander", 1, "Pilgrim Knight", 1)
    return [["GRIPS: DUELIST", "with Necromancers", [CLNewGoal("Uber grip account")]]
        , ["GRIPS: SIGIL KNIGHT", "without", [Sigil()]]
        , ["+ SEER: DUELIST", "with Necromancers", [CLNewGoal("Grip account + Seer")]]
        , ["+ SEER: SIGIL KNIGHT", "without", [CLNewGoal("Sigil Knight grip + Seer")]]
        , ["+ HEALER: DUELIST", "has innate or event spells", [CLNewGoal("Uber grip account"), CLNewGoal("Healer edict quest")]]
        , ["+ HEALER: ILLUSIONIST", "no spells of its own", [One("Judicar of Teisumas", "Judicar of Teisumas", 1), CLNewGoal("Healer edict quest")]]]
}
CLGripText(way) {
    st := {checked: Map(), tally: Map("gear", 0), spells: [], goals: way[3]}, c := CLCalc(st)
    return way[1] "  (" CLNum(c.silver) " silver" (c.items.Has("Bound Book") ? ", " CLNum(c.items["Bound Book"]) " books" : "") "; " way[2] ")"
}

CLAddGoal(state, goal) {
    top := 0
    for o in state.goals
        top := Max(top, o.gid)
    goal.gid := top + 1
    state.goals.Push(goal)
    return goal
}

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

CLCost(c, n) {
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
            r.pos := 0, r.text := "Back to Neutral: " CLMany(Ceil(pos / 2), "grip") " (2 chaotic each).", r.grips := Ceil(pos / 2)
        return r
    }
    if want < 0 {
        if pos <= want
            return r
        r.grips := Ceil((pos - want) / 2), r.pos := pos - 2 * r.grips
        r.text := "Get to " (-want) " Chaotic: " CLMany(r.grips, "grip") " (2 chaotic each). A Master Assassin target counts for 10."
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

CLCalcNew() => {corrupt: 0, silver: 0, insight: 0, potions: Map(), items: Map(), zs: [], grips: 0, steps: []}
CLClassSteps(r, state, goal, cls, n, steps, less := 0) {
    c := CLClass[cls], book := CLT(state, "ily") ? 6 : 4, sac := CLT(state, "sac"), gear := CLT(state, "gear", 1), mob := CLT(state, "mob", 1), insight := 0
    if z := CLZs(c, n - less) {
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
    if c.corrupt {
        r.corrupt := 1
        if !sac
            insight += c.corrupt
        steps.Push(["co", sac ? "Tier 3 Corruption: 10 sacrifices at Baima's Well." : "Tier 3 Corruption: use " Ceil(c.corrupt / book) " Bound Books and trade the " c.corrupt " Insight at Baima's Well (20 at a time)."])
    }
    sum := CLCost(c, n - less)
    if c.cur = "Insight"
        insight += sum
    else
        r.silver += sum
    for o in c.once
        r.silver += o[2], steps.Push(CLPays(["o" A_Index, "Pay for the " RegExReplace(o[1], "^the ") " (" CLNum(o[2]) " silver)."], o[2]))
    all := c.n = 1 ? "Get all its skills" : n = c.n ? "Buy all " n " skills" : "Buy " CLMany(n, "skill")
    if less
        all := "Buy " CLMany(n - less, "skill") " (you know the other " (less = 1 ? "one" : less) " already)"
    steps.Push(CLPays(["buy", all ": " c.where (sum ? " (" CLNum(sum) " " c.cur ")" : "") "."], c.cur = "Insight" ? 0 : sum))
    if gear
        for o in c.gear
            r.silver += o[2], steps.Push(CLPays(["g" A_Index, "Buy its " o[1] " (" CLNum(o[2]) " silver)."], o[2]))
    if c.unsure != ""
        steps.Push(["", c.unsure])
    if cls = "Master Necromancer" && keep := CLGoalVal(goal, "keep", 0)
        CLPlus(r.items, "Bound Shriekers to keep", keep), steps.Push(["kb", "Make " keep " Bound Shriekers to keep: knock a player of day 1 or more, Inferi, then Reditus. Only after the last skill: the quest took the others."])
    return insight
}
CLArtSteps(r, goal, steps) {
    if CLKhei(goal) {
        for art in CLArtis(goal)
            if art = "Fairfrozen"
                CLPlus(r.items, art, 1), steps.Push(["ar", "Use your Fairfrozen: before you go to Khei. You need a super class, and you can pick it from a Mysterious Artifact."])
            else
                steps.Push(["ar" A_Index, "Get " art ": in Khei, make a deal with The Collector. Each deal takes 5 % of your max health; you can have as many as you want."])
    } else
        for art in CLArtis(goal)
            CLPlus(r.items, art, 1), steps.Push([A_Index = 1 ? "ar" : "ar" A_Index, "Use your " art ": you need a super class" (art ~= "^(Fairfrozen|Scroom Key|Philosopher's Stone|Spider Cloak)$" ? ". You can pick it from a Mysterious Artifact" : "") ". You can only use one artifact until you wipe."])
}
CLPlanSteps(r, c, steps) {
    r.silver += c.pay
    for o in c.pots
        CLPlus(r.potions, o[1], o[2])
    for b in c.bring
        CLPlus(r.items, b[1], b[2])
    for i, s in c.plan
        steps.Push(IsObject(s) ? ["p" s[1], s[2]] : ["p" i, s])
}
CLCalc(state) {
    if state.HasOwnProp("build")
        return BMCalc(state)
    book := CLT(state, "ily") ? 6 : 4, r := CLCalcNew(), helms := Map()
    for goal in state.goals {
        if goal.kind != "class"
            continue
        pos := 0, used := Map(), path := CLPath(goal.cls, goal.via), who := CLGoalVal(goal, "who"), insight := 0, helm := false
        if CLHelm(goal) && !(who != "" && helms.Has(who)) {
            helm := true, helms[who] := 1, steps := []
            if n := Ceil(Max(0, -CLPosOf(goal, path)) / 2)
                CLPlus(r.potions, "Tespian Elixir", n), steps.Push(["al", "Back to Neutral: drink " CLMany(n, "Tespian Elixir") "."])
            used[CLQuests[1][1]] := 1, r.silver += CLQuests[1][3], CLPlus(r.items, "Howler Fang", 1), pos := CLQuests[1][2] + 5
            steps.Push(["or", "Orderly for the helmet: give the Homeless Man in Oresfall 1 silver (5 Orderly; the quest needs 3)."])
            steps.Push(["dr", "Howler Fang: give one to Draug, left of the entrance in Castle Sanctuary (Tundra). He takes every fang you hold. A Sigil Knight needs none."])
            steps.Push(["ky", "Sigil Helmet quest: take Kyley's Promise from Kyley by the flowers, put it on the grave with the sword (the statue at the Dragon Sage trainer) and go back to her. Don't leave the game on the way, or it starts over. It gives about 5 Orderly too."])
            r.steps.Push({cls: "Sigil Helmet", n: 1, pre: "s_" goal.gid "_SigilHelmet_", steps: steps, who: who})
        }
        for cls in path {
            c := CLClass[cls], n := goal.sk.Has(cls) ? goal.sk[cls] : c.n, steps := [], pre := "s_" goal.gid "_" CLId(cls) "_"
            if c.plan.Length {
                CLPlanSteps(r, c, steps), r.steps.Push({cls: cls, n: n, pre: pre, steps: steps, who: who})
                continue
            }
            if !n {
                if IsNumber(c.align) && !(helm && c.align < 0)
                    pos := c.align > 0 ? Max(pos, c.align) : Min(pos, c.align)
                continue
            }
            a := CLAlign(pos, c.align, r.potions, used)
            pos := a.pos, r.silver += a.silver, r.grips += a.grips
            if a.text != ""
                steps.Push(["al", a.text, a.grips])
            insight += CLClassSteps(r, state, goal, cls, n, steps)
            r.steps.Push({cls: cls, n: n, pre: pre, steps: steps, who: who})
        }
        if CLGate(goal) || CLArtis(goal).Length {
            steps := []
            if CLGate(goal)
                CLPlus(r.items, "Rift Gem", 1), steps.Push(["gt", "Get Gate: give a Rift Gem to Adralik at the obelisk in the Sea of Dust, then touch the obelisk behind him. You need a Tome or Tomeless, and max Fallion training. Using it leaves your one artifact free; in the bank it counts as an artifact."])
            CLArtSteps(r, goal, steps)
            r.steps.Push({cls: "Gate and artifact", n: 1, pre: "s_" goal.gid "_Extras_", steps: steps, who: who})
        }
        r.insight += insight
        if insight
            CLPlus(r.items, "Bound Book", Ceil(insight / book))
    }
    return r
}

CLPosOf(goal, path) {
    pos := 0
    for cls in path
        if goal.sk.Has(cls) && !goal.sk[cls] && IsNumber(CLClass[cls].align)
            pos := Min(pos, CLClass[cls].align)
    return pos
}

CLStuff(state, calc) {
    left := CLLeft(state), x2 := CLT(state, "x2", 1), o := {potions: Map(), brews: Map(), ings: Map(), all: Map(), items: Map()}
    for name, n in calc.potions
        if n * left
            CLPlus(o.potions, name, n * left)
    for goal in state.goals
        if goal.kind = "potion"
            CLPlus(o.potions, goal.name, goal.n)
    for name, n in o.potions {
        b := CLBrews(n - CLT(state, "p_" CLId(name)), x2), o.brews[name] := b, o.ings[name] := []
        for i in CLPotions[name] {
            if b
                o.ings[name].Push([i[1], i[2] * b]), CLPlus(o.all, i[1], i[2] * b)
            if b && state.tally.Has(old := "i_" CLId(i[1])) && !calc.items.Has(i[1])
                state.tally[CLIng(name, i[1])] := CLT(state, CLIng(name, i[1])) + state.tally[old], state.tally.Delete(old)
        }
    }
    for name, n in calc.items
        if n * left
            CLPlus(o.items, name, n * left)
    return o
}
CLIng(potion, name) => "q_" CLId(potion) "_" CLId(name)
CLBrews(n, x2) => Max(0, Ceil(n / (x2 ? 2 : 1)))

CLRows(state) {
    page := "setup", who := "", rows := [], lines := 0, real := false, calc := CLCalc(state), left := CLLeft(state), ac := CLAccounts(state), mob := CLT(state, "mob", 1), hasClass := state.HasOwnProp("build"), build := hasClass
    Row(kind, id, text, more := "") {
        o := {kind: kind, id: id, text: text, max: 0, page: page, who: who}
        if IsObject(more)
            for k, v in more.OwnProps()
                o.%k% := v
        rows.Push(o)
    }
    Row("sec", "", build ? "THIS LIST COMES FROM A BUILD" : "WHAT YOU WANT"), told := false, real := build
    if build
        Row("info", "", "Change the build and this list changes along. What you ticked stays ticked."), Row("bmo", "", "")
    for goal in state.goals
        switch goal.kind {
            case "class":
                hasClass := true, alt := [], real := real || !CLClass[goal.cls].plan.Length
                for cls in CLPath(goal.cls, goal.via)
                    if CLClass[cls].alt.Length
                        alt := CLClass[cls].alt
                Row("goal", goal.gid, (CLGoalVal(goal, "who") = "" || goal.who = goal.cls ? "" : goal.who ": ") goal.cls, {via: alt.Length ? "VIA " StrUpper(goal.via = "" ? alt[1] : goal.via) : ""})
                if !told && !CLClass[goal.cls].plan.Length
                    told := true, Row("info", "", "How many skills you'll buy of each class. GOT IT: you have that class already.")
                for cls in CLPath(goal.cls, goal.via) {
                    if CLClass[cls].plan.Length
                        continue
                    c := CLClass[cls], n := goal.sk.Has(cls) ? goal.sk[cls] : c.n, need := cls = goal.cls ? 0 : CLNeeded(goal.cls, goal.via, cls)
                    if CLClass[goal.cls].HasOwnProp("least") && CLClass[goal.cls].need[1][1] = cls
                        need := CLClass[goal.cls].least
                    Row("opt", "sk_" goal.gid "_" CLId(cls), cls " skills", {val: n ? n " / " c.n : "GOT IT", low: n && n < need ? need : 0})
                }
                if CLHasKeep(goal) && goal.sk["Master Necromancer"]
                    Row("opt", "kb_" goal.gid, "Bounds to keep after the quest", {val: CLGoalVal(goal, "keep", 0) "", low: 0})
                if !CLClass[goal.cls].plan.Length && CLClass[goal.cls].tier != "Subclass" {
                    Row("cls", "", "ALSO FOR THIS ONE")
                    Row("tog", "hl_" goal.gid, "Sigil Helmet first", {val: CLHelm(goal) ? "ON" : "OFF", on: CLHelm(goal)})
                    Row("tog", "az_" goal.gid, "An Azael (has Gate)", {val: CLAzael(goal) ? "ON" : "OFF", on: CLAzael(goal)})
                    if !CLAzael(goal)
                        Row("tog", "gt_" goal.gid, "Gate (a Rift Gem)", {val: CLGoalVal(goal, "gate", 0) ? "ON" : "OFF", on: CLGoalVal(goal, "gate", 0)})
                    Row("tog", "kh_" goal.gid, "Goes to Khei", {val: CLKhei(goal) ? "ON" : "OFF", on: CLKhei(goal)})
                    art := CLArtis(goal), Row("pick", "ar_" goal.gid, CLKhei(goal) ? "Artifacts" : "Artifact", {val: !art.Length ? "NONE" : art.Length > 1 ? art.Length " PICKED" : art[1]})
                }
            case "potion":
                Row("goal", goal.gid, goal.name, {via: ""}), Row("opt", "n_" goal.gid, "How many", {val: CLNum(goal.n), low: 0})
        }
    if !build
        Row("add", "", "")
    if hasClass {
        Row("sec", "", "FOR THE WHOLE LIST")
        if !build || state.copies
            Row("opt", "ac", "For how many accounts", {val: CLNum(ac), low: 0})
        if real
            Row("tog", "gear", "Armour and weapons too", {val: CLT(state, "gear", 1) ? "ON" : "OFF", on: CLT(state, "gear", 1)})
        if calc.zs.Length
            Row("tog", "mob", "Count experience in", {val: StrUpper(CLMobs[mob].name) "S", on: 0})
        if calc.corrupt
            Row("tog", "sac", "Corruption with", {val: CLT(state, "sac") ? "SACRIFICES" : "BOUND BOOKS", on: 0})
        if calc.insight
            Row("tog", "ily", "You're an Ilyrian (6 Insight a book)", {val: CLT(state, "ily") ? "ON" : "OFF", on: CLT(state, "ily")})
    }
    stuff := CLStuff(state, calc)
    if stuff.potions.Count
        Row("tog", "x2", "2x potions alch skill", {val: CLT(state, "x2", 1) ? "ON" : "OFF", on: CLT(state, "x2", 1)})
    page := "need"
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
            for name, n in calc.items
                info .= ", " CLMany(n, name)
            info := StrReplace(info, ": , ", ": ") "."
        }
        kills := 0
        for z in calc.zs
            kills += CLKills(z, mob)
        if kills && left
            info .= (info = "" ? "" : " ") "Experience: about " CLMany(kills * left, CLMobs[mob].name) (left > 1 ? " in all" : "") "."
        if calc.grips && left
            info .= (info = "" ? "" : " ") CLMany(calc.grips * left, "grip") " (2 chaotic each)" (left > 1 ? " in all" : "") "."
        if info != ""
            Row("info", "", info)
        spent := 0
        for part in calc.steps
            for s in part.steps
                if s.HasOwnProp("silver") && state.checked.Has(SubStr(s[1], 1, 1) = "@" ? "s_0_" SubStr(s[1], 2) : part.pre s[1])
                    spent += s.silver
        if need := Max(0, calc.silver * left - spent) {
            have := state.HasOwnProp("silverHave") ? state.silverHave : ""
            Row("tally", "silver", IsInteger(have) ? "Silver: " CLNum(have) " / " CLNum(need) : "Silver", {max: need, step: 50, bank: "Silver"})
        }
        crafts := []
        for name, n in stuff.potions
            if (left := n - CLT(state, "p_" CLId(name))) > 0
                crafts.Push([name, left])
        if crafts.Length
            Row("craft", "craftall", "CRAFT ALL POTIONS", {jobs: crafts})
        for name, n in stuff.potions {
            Row("tally", "p_" CLId(name), name ": made" (stuff.brews[name] && CLT(state, "x2", 1) ? " (" stuff.brews[name] " more " (stuff.brews[name] = 1 ? "brew)" : "brews)") : ""), {max: n, step: 1, bank: name})
            for i in stuff.ings[name]
                Row("tally", CLIng(name, i[1]), i[1] (stuff.all[i[1]] > i[2] ? " (" CLNum(stuff.all[i[1]]) " for all potions)" : ""), {max: i[2], step: 1, sub: true, bank: i[1], last: A_Index = stuff.ings[name].Length})
        }
        if stuff.potions.Count > 1 && stuff.all.Count {
            Row("info", "", "ALL INGREDIENTS TOGETHER (what's ticked above counts):")
            for ing, total in stuff.all {
                got := 0
                for pot, list in stuff.ings
                    for i in list
                        if i[1] = ing
                            got += Min(i[2], CLT(state, CLIng(pot, ing)))
                Row("info", "", "   " ing ": " CLNum(got) " / " CLNum(total) (got >= total ? "  ✓" : ""))
            }
        }
        for name, n in stuff.items
            Row("tally", "i_" CLId(name), name, {max: n, step: name = "Valu" ? 50 : 1, bank: name})
    }
    page := "steps"
    if hasClass {
        Row("sec", "", ac = 1 ? "STEPS" : left ? "STEPS FOR ACCOUNT " Min(ac, CLT(state, "dn") + 1) " OF " ac : "ALL " ac " ACCOUNTS DONE")
        if left
            for part in calc.steps {
                who := part.who, Row("cls", "", StrUpper(part.cls))
                for s in part.steps
                    s[1] = "" ? Row("info", "", s[2]) : Row("check", SubStr(s[1], 1, 1) = "@" ? "s_0_" SubStr(s[1], 2) : part.pre s[1], s[2], {max: s.Length > 2 ? s[3] : 0, unit: s.Length > 3 ? s[4] : "grips"})
            }
        who := ""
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

CLPart(it, state) => it.kind = "tally" ? Min(1, it.max ? CLT(state, it.id) / it.max : 1) : state.checked.Has(it.id) ? 1 : it.max ? Min(1, CLT(state, it.id) / it.max) : 0
CLShare(state) {
    a := [], b := []
    for it in CLRows(state)
        if it.kind = "check" || it.kind = "tally"
            (it.page = "steps" ? a : b).Push(CLPart(it, state))
    hasClass := state.HasOwnProp("build")
    for goal in state.goals
        hasClass := hasClass || goal.kind = "class"
    if !hasClass
        a.Push(b*)
    sum := 0
    for v in a
        sum += v
    here := a.Length ? sum / a.Length : 0
    return hasClass ? Min(1, (CLT(state, "dn") + (CLLeft(state) ? here : 0)) / CLAccounts(state)) : here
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
CLBack(state) {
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
    for id in state.tally.Clone()
        if SubStr(id, 1, 2) = "s_"
            state.tally.Delete(id)
}

CLPut(state, id, n, made := true) {
    top := 0
    for it in CLItems(state)
        if it.id = id
            top := it.max
    n := Max(0, Min(top, n)), was := CLT(state, id)
    if made && SubStr(id, 1, 2) = "p_" && n > was {
        before := CLStuff(state, calc := CLCalc(state)).brews, state.tally[id] := n, after := CLStuff(state, calc).brews
        for name, b in before
            if "p_" CLId(name) = id
                for i in CLPotions[name]
                    k := CLIng(name, i[1]), state.tally[k] := Max(0, CLT(state, k) - i[2] * (b - after[name]))
    }
    state.tally[id] := n
}

CLPack(goal) {
    switch goal.kind {
        case "class":
            s := ""
            for c in CLPath(goal.cls, goal.via)
                s .= (s = "" ? "" : ",") c "=" goal.sk[c]
            s .= (k := CLGoalVal(goal, "keep", 0)) ? ",@keep=" k : "", s .= goal.HasOwnProp("helm") ? ",@helm=" goal.helm : ""
            s .= CLGoalVal(goal, "gate", 0) ? ",@gate=1" : "", s .= CLGoalVal(goal, "azael", 0) ? ",@azael=1" : "", s .= goal.HasOwnProp("khei") ? ",@khei=" goal.khei : "", s .= (k := CLGoalVal(goal, "arti")) = "" ? "" : ",@arti=" k
            s .= (k := CLGoalVal(goal, "who")) = "" ? "" : ",@who=" k
            return "class|" goal.cls "|" goal.via "|" s
        case "potion": return "potion|" goal.name "|" goal.n
    }
    return "line|" goal.max "|" goal.text
}

CLUnpack(gid, s) {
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
                else if RegExMatch(kv, "^@keep=(\d+)$", &m)
                    goal.keep := Min(CLBoundsMax, Integer(m[1]))
                else if RegExMatch(kv, "^@(helm|gate|azael|khei)=([01])$", &m)
                    goal.%m[1]% := Integer(m[2])
                else if RegExMatch(kv, "^@arti=(.+)$", &m)
                    goal.arti := m[1]
                else if RegExMatch(kv, "^@who=(.+)$", &m)
                    goal.who := m[1]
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

CLDeathGrips(was, lives, kind, race := "", text := "") {
    n := kind = "life" ? Max(1, was - lives) : kind = "wiped" ? 1 : 0
    return n * (race = "Dinakeri" && text ~= "i)chaotic" ? 3 : 1)
}
CLOwnLine(text) {
    text := Trim(text)
    if RegExMatch(text, "i)^(\d{1,6})\s*x?\s+(\S.*)$", &m) && Integer(m[1]) > 1
        return {gid: 0, kind: "line", max: Integer(m[1]), text: m[2]}
    return {gid: 0, kind: "line", max: 0, text: text}
}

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
