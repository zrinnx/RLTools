
global BMQuests := [{id: "homeless", name: "Homeless Man", o: 5, silver: 1, potion: "", lvl: "easy", again: 2, mins: 2, text: "Homeless Man: give Dormin in Oresfall 1 silver."}
    , {id: "scroomgirl", name: "Scroom girl", o: 5, silver: 0, potion: "", lvl: "easy", mins: 3, text: "Scroom girl: tell Lachesis in Southern Sanctuary that a Scroom goes in a Tespian Elixir."}
    , {id: "sickgirl", name: "Sick Girl", o: 5, silver: 0, potion: "Health Potion", lvl: "easy", mins: 3, text: "Sick Girl: give her mother Alana in Oresfall a Health Potion."}
    , {id: "fanari", name: "Fanari's flower", o: 5, silver: -50, potion: "", lvl: "medium", mins: 4, text: "Fanari's flower: take it from the Sky Castle's entrance to Ria in Flowerlight Town (day 1; pays 50 silver)."}
    , {id: "toilet", name: "Toilet Hand", o: 4, silver: 0, potion: "", lvl: "easy", mins: 4, text: "Toilet Hand: give the hand in Flowerlight Town a love letter."}
    , {id: "reneri", name: "Reneri's painting", o: 2, silver: 0, potion: "", lvl: "easy", mins: 2, text: "Reneri's painting: compliment it, in the Sky Castle."}
    , {id: "rita", name: "Rita", o: 2, silver: 0, potion: "", lvl: "easy", mins: 2, text: "Rita: gaze at the sky with her on the Sky Castle's bridge."}
    , {id: "ice", name: "Ice Protection guard", o: 4, silver: -25, potion: "Ice Protection", lvl: "medium", again: 2, mins: 6, text: "Ice Protection: give one to Lerase at the tundra gate in Oresfall (day 1; pays 25 silver)."}
    , {id: "wisdom", name: "Liquid Wisdom scholar", o: 5, silver: -100, potion: "Liquid Wisdom", lvl: "hard", mins: 8, text: "Liquid Wisdom: give one to the scholar in Central Sanctuary's library (pays 100 silver)."}
    , {id: "brom", name: "Brom's broken cart", o: 2, silver: 0, potion: "", lvl: "easy", mins: 6, text: "Brom's broken cart: meet him at Emerald Shore, then tell Fir in Santorini the truth (2 Orderly; it used to be 5)."}
    , {id: "turnip", name: "Hendrick's Turnip", o: 2, silver: -10, potion: "", lvl: "easy", again: 2, mins: 6, text: "Hendrick's Turnip: buy one in Flowerlight Town or Castle Sanctuary and bring it to Alana (day 1; pays 10 silver)."}
    , {id: "dagger", name: "Reynauld's dagger", o: 4, silver: 0, potion: "", lvl: "hard", mins: 12, sup: 1, text: "Reynauld's dagger: take it from Reynauld in the Tundra to Hespe at the Tower on the Wall (you need a super class)."}]
global BMPrefs := Map("easy", 1, "medium", 1, "hard", 0), BMPrefsN := 0
BMQuestOn(q) => BMPrefs.Has(q.id) ? BMPrefs[q.id] : BMPrefs[q.lvl]
global BMMins := {elixir: 1.5, rot: 8, grip: 4}

global BMBases := ["Warrior", "Scholar", "Thief", "Pit Fighter", "Journeyman"]
global BMBaseOn := Map("Warrior", 1, "Scholar", 1, "Thief", 1, "Pit Fighter", 0, "Journeyman", 0)
global BMWantOn := Map("Helmet", 1, "Tomeless", 1, "Rem", 1, "Gate", 1, "Vampire", 0, "Dragon", 0, "Arm", 0)
global BMSnapList := ["Gate", "Armis", "Celeritas", "Contrarium", "Fimbulvetr", "Gelidus", "Hoppa", "Hystericus", "Ignis", "Manus Dei", "Mori", "Nocere", "Percutiens", "Pondus", "Sagitta Sol", "Snarvindur"
    , "Telorum", "Tenebris", "Trickstus", "Velo", "Viribus"]
global BMRareGacha := ["Snarvindur", "Percutiens", "Hoppa", "Fimbulvetr", "Manus Dei", "Gelidus", "Sraunus"]
BMScrollItem(s) => s = "Gelidus" ? "Ice Essence" : s = "Shrieker" ? "Scroll of Shrieker Summoning" : "Scroll of " s
global BMScrolls := ["Celeritas", "Trickstus", "Sagitta Sol", "Viribus", "Velo", "Telorum", "Armis", "Snarvindur", "Ignis", "Gelidus", "Nocere", "Manus Dei", "Fimbulvetr", "Contrarium", "Hoppa", "Percutiens"]
global BMNoVampire := ["Gaian", "Metascroom", "Fischeran", "Vind", "Scroom", "Dullahan", "Cameo", "Seraph", "Lich", "Azael", "Desendra", "Mannequin"]
BMTierNow(b) {
    best := ""
    for t in b.edict = "Blademaster" ? ["1", "1.5", "2", "3"] : ["1", "2", "3"]
        if Integer(b.wipes) >= BMTiers[t][1]
            best := t
    return best
}
global BMTiers := Map("1", [1, 3], "1.5", [3, 6], "2", [5, 9], "3", [10, 15])

BMV(v, k, def := "") => v.Has(k) && v[k] != "" ? v[k] : def
BMHas(list, x) {
    for v in list
        if v = x
            return true
    return false
}
BMList(text) {
    out := []
    for s in StrSplit(text, ";")
        if Trim(s) != ""
            out.Push(Trim(s))
    return out
}

BMCodeKeeps(k) => k ~= "^(Build\|(Name|Race|Class|Via|Super2|Sub)|Base\|[A-Z][A-Za-z ]+|Want\|[A-Z][A-Za-z]+|Skills\|[A-Z][A-Za-z ]+|Snaps\|List|Art\|List|Edict\|(Name|Tier|Wipes))$"
BMCode(v) {
    s := ""
    for k, x in v
        if BMCodeKeeps(k) && (x != "" || k = "Snaps|List") {
            x := RegExReplace(x, "[\r\n]+", " ")
            s .= (s = "" ? "" : "`n") k "=" (k = "Snaps|List" ? RegExReplace(x, "=1(?=;|$)") : x)
        }
    s := Format("{:08x}", BMCodeSum(s)) s, n := StrPut(s, "UTF-8") - 1, b := Buffer(n + 1), StrPut(s, b, "UTF-8"), len := 0
    DllCall("crypt32\CryptBinaryToStringW", "ptr", b, "uint", n, "uint", 0x40000001, "ptr", 0, "uint*", &len)
    o := Buffer(len * 2), DllCall("crypt32\CryptBinaryToStringW", "ptr", b, "uint", n, "uint", 0x40000001, "ptr", o, "uint*", &len)
    return "RLB1-" RTrim(StrReplace(StrReplace(StrGet(o), "+", "-"), "/", "_"), "=")
}
BMCodeSum(s) {
    h := 5381
    loop parse s
        h := (h * 33 + Ord(A_LoopField)) & 0xFFFFFFFF
    return h
}
BMFromCode(text) {
    if StrLen(text) > 20000 || !RegExMatch(text, "RLB1-([A-Za-z0-9_-]{12,4000})", &m)
        return ""
    s := StrReplace(StrReplace(m[1], "-", "+"), "_", "/"), n := 0
    s .= SubStr("===", 1, Mod(4 - Mod(StrLen(s), 4), 4))
    if !DllCall("crypt32\CryptStringToBinaryW", "str", s, "uint", 0, "uint", 1, "ptr", 0, "uint*", &n, "ptr", 0, "ptr", 0)
        return ""
    b := Buffer(n + 1, 0), DllCall("crypt32\CryptStringToBinaryW", "str", s, "uint", 0, "uint", 1, "ptr", b, "uint*", &n, "ptr", 0, "ptr", 0)
    t := StrGet(b, "UTF-8"), v := Map()
    if SubStr(t, 1, 8) != Format("{:08x}", BMCodeSum(SubStr(t, 9)))
        return ""
    for l in StrSplit(SubStr(t, 9), "`n")
        if (i := InStr(l, "=")) && BMCodeKeeps(k := SubStr(l, 1, i - 1)) {
            x := SubStr(l, i + 1)
            if StrLen(x) > 400 || k ~= "^(Base|Want|Skills)\||\|Wipes$" && !(x ~= "^\d{1,3}$") || x ~= "[\x00-\x1F\[\]]"
                continue
            v[k] := x
        }
    return v.Count ? v : ""
}

BMRead(v, class := "", race := "") {
    b := {name: BMV(v, "Build|Name"), race: BMV(v, "Build|Race"), raceNow: race, cls: BMV(v, "Build|Class"), via: BMV(v, "Build|Via"), super2: BMV(v, "Build|Super2"), sub: BMV(v, "Build|Sub"), now: BMV(v, "Build|Now")
        , bases: Map(), want: Map(), snaps: [], got: Map(), sk: Map(), arts: BMList(BMV(v, "Art|List")), own: BMList(BMV(v, "Own|List"))
        , edict: BMV(v, "Edict|Name"), tier: BMV(v, "Edict|Tier", "1"), wipes: BMV(v, "Edict|Wipes", "0")}
    for k in ["cls", "super2", "sub", "via"]
        if !CLClass.Has(b.%k%)
            b.%k% := ""
    if b.cls = "" || CLClass[b.cls].tier != "Super"
        b.super2 := ""
    if !BMTiers.Has(b.tier) || b.tier = "1.5" && b.edict != "Blademaster"
        b.tier := "1"
    b.wipes := IsInteger(b.wipes) ? Integer(b.wipes) : 0, b.now := IsInteger(b.now) ? Integer(b.now) : ""
    for c, on in BMBaseOn
        b.bases[c] := Integer(BMV(v, "Base|" c, on))
    for k, on in BMWantOn
        b.want[k] := Integer(BMV(v, "Want|" k, on))
    for s in BMList(v.Has("Snaps|List") ? v["Snaps|List"] : "Gate") {
        p := StrSplit(s, "=")
        if BMHas(BMSnapList, p[1])
            b.snaps.Push(p[1]), p.Length > 1 ? b.got[p[1]] := 1 : 0
    }
    for k, n in v
        if SubStr(k, 1, 7) = "Skills|" && CLClass.Has(c := SubStr(k, 8)) && IsInteger(n)
            b.sk[c] := Max(0, Min(CLClass[c].n, Integer(n)))
    b.has := Map()
    for part in StrSplit(class, " + ")
        if CLClass.Has(part)
            for c in CLPath(part)
                b.has[c] := 1
    b.azael := b.race = "Azael" || BMHas(b.arts, "Azael Horns") ? 1 : 0
    b.khei := 0
    for c in BMPaths(b)
        if CLClass[c].tier = "Uber"
            b.khei := 1
    return b
}
BMPaths(b) {
    out := []
    if b.cls != ""
        CLPath(b.cls, b.via, out)
    if b.super2 != ""
        CLPath(b.super2, "", out)
    return out
}
BMSkillsNeeded(b, cls) {
    most := 0
    for end in [b.cls, b.super2]
        if end != ""
            most := end = cls ? CLClass[cls].n : Max(most, CLNeeded(end, A_Index = 1 ? b.via : "", cls))
    return most
}
BMClasses(b) {
    path := BMPaths(b), all := [], out := [], plate := false
    for c in path
        if CLClass[c].tier = "Base"
            all.Push(c)
    for c in BMBases
        if b.bases[c] && !BMHas(all, c)
            all.Push(c)
    for c in path
        if CLClass[c].tier = "Subclass"
            all.Push(c)
    if b.sub != "" && !BMHas(all, b.sub)
        all.Push(b.sub)
    for c in path
        if !BMHas(all, c)
            all.Push(c)
    for c in all {
        full := CLClass[c].n, n := BMHas(path, c) ? BMSkillsNeeded(b, c) : full, less := 0
        if b.bases.Has(c) && b.bases[c] = 1 || c = b.sub
            n := full
        if b.sk.Has(c)
            n := b.sk[c]
        else if b.has.Has(c) || b.bases.Has(c) && b.bases[c] = 2
            n := 0
        if c = "Warrior" && b.race = "Ashiin" && n = full
            less := 1
        if c ~= "^(Warrior|Pit Fighter|Journeyman)$" {
            if plate && n = full
                less++
            plate := plate || !n || n = full
        }
        out.Push({cls: c, n: n, less: less})
    }
    return out
}

BMWarn(b) {
    out := []
    if b.cls = ""
        return ["Pick a class first."]
    subs := []
    for c in BMPaths(b)
        if CLClass[c].tier = "Subclass"
            subs.Push(c)
    if subs.Length > 1
        out.Push("These two need two subclasses (" subs[1] " and " subs[2] "), and a character can only have one.")
    else if subs.Length && b.sub != "" && b.sub != subs[1]
        out.Push(b.cls " needs " subs[1] " as its subclass. You can only have one, so " b.sub " won't go.")
    if b.super2 != "" {
        a := CLClass[b.cls].weapon, z := CLClass[b.super2].weapon
        if a != z && a != "Mage" && z != "Mage"
            out.Push("Two weapons (" StrLower(a) " and " StrLower(z) "): you can only use one at a time.")
        if a != z && (a = "Mage" || z = "Mage") && !b.want["Tomeless"]
            out.Push("A mage with a weapon needs Tomeless: without it you hold the Tome.")
        if BMHas([b.cls, b.super2], "Necromancer") && BMHas([b.cls, b.super2], "Sigil Knight")
            out.Push("The wiki isn't sure this pair works: one page says a Necromancer only gets one Sigil Knight skill and a Sigil Knight can't become one.")
    }
    if b.want["Vampire"] = 1 || b.want["Vampire"] = 3
        if BMHas(BMNoVampire, b.race)
            out.Push(StrUpper(SubStr(b.race, 1, 1)) SubStr(b.race, 2) "s can't become a vampire.")
    if BMHas(BMPaths(b), "Abyss Walker") && b.want["Tomeless"] = 1
        out.Push("An Abyss Walker keeps Chaotic Tomeless for good. For Orderly Tomeless the wiki doesn't say.")
    if b.snaps.Length && !BMScholar(b)
        out.Push("Snaps need every Scholar skill: turn Scholar on.")
    if b.arts.Length > 1 && !b.khei
        out.Push("In Gaia you can only use one artifact until you wipe.")
    if b.azael && b.race != "Azael" && b.want["Gate"] = 1
        out.Push("Azael Horns: the wiki's artifact page has them; if they give you Gate, turn Gate off.")
    return out
}
BMScholar(b) {
    for c in BMClasses(b)
        if c.cls = "Scholar"
            return !c.n || c.n = CLClass["Scholar"].n
    return false
}

BMSnaps(b) {
    o := {free: [], plain: [], soul: [], hp: 1}, slots := b.race = "Castellan" ? 2 : 1, gone := 0
    for pass in [1, 0]
        for s in b.snaps {
            if b.got.Has(s) != pass
                continue
            if s = "Gate" && b.race = "Azael"
                o.free.Push(s)
            else if o.plain.Length < slots
                o.plain.Push(s)
            else
                o.soul.Push(s), gone += !b.got.Has(s)
        }
    o.hp := (b.race = "Castellan" ? 0.97 : 0.95) ** o.soul.Length, o.buy := gone
    return o
}

BMCount() => {elixirs: 0, quests: 0, rots: 0, grips: 0}
BMAlign(pos, want, used, byQuest := false, sup := false) {
    r := {pos: pos, want: want, elixirs: 0, quests: [], rots: 0, grips: 0, mins: 0, stay: ""}
    if want = ""
        return r
    if want = "orderly" || want = "neutral" {
        if pos < 0
            r.elixirs := Ceil(-pos / 2), r.pos := 0
        else if want = "neutral" && pos > 1
            r.grips := Ceil(pos / 2), r.pos := 0
        if !r.elixirs && !r.grips
            r.stay := want = "neutral" ? "Stay Neutral (0 or 1 Orderly)." : pos ? "" : "Don't go Chaotic: it has to be Neutral or Orderly."
    } else if want < 0 {
        if pos > want
            r.grips := Ceil((pos - want) / 2), r.pos := pos - 2 * r.grips
    } else if pos < want {
        if !byQuest || want > 10 || pos < 0
            while r.pos < Min(10, want)
                r.pos := Min(10, r.pos + 2), r.elixirs++
        free := []
        for q in BMQuests
            if BMQuestOn(q) && !used.Has(q.id) && (sup || !q.HasOwnProp("sup"))
                free.Push(q)
        while r.pos < want && free.Length {
            best := 0, at := 0, short := want - r.pos
            for i, q in free
                if (worth := Min(q.o, short) / q.mins) > best
                    best := worth, at := i
            q := free.RemoveAt(at), r.quests.Push(q), r.pos += q.o
        }
        while r.quests.Length {
            at := 0
            for i, q in r.quests
                if r.pos - q.o >= want && (!at || q.mins > r.quests[at].mins)
                    at := i
            if !at
                break
            r.pos -= r.quests.RemoveAt(at).o
        }
        if r.pos < want && r.pos < 10
            while r.pos < Min(10, want)
                r.pos := Min(10, r.pos + 2), r.elixirs++
        if r.pos < want
            r.rots := Ceil((want - r.pos) / 4), r.pos += 4 * r.rots
    }
    for q in r.quests
        used[q.id] := 1, r.mins += q.mins
    r.mins += r.elixirs * BMMins.elixir + r.rots * BMMins.rot + r.grips * BMMins.grip
    return r
}

BMRoute(b) {
    easy := [], one := [], two := [], tail := [], plan := BMClasses(b), path1 := b.cls = "" ? [] : CLPath(b.cls, b.via), sup := false, pos := 0
    if b.want["Helmet"] = 1
        easy.Push({kind: "helmet", cls: "Sigil Helmet", want: 3})
    tome := b.want["Tomeless"]
    if tome = 1
        easy.Push({kind: "tomeless", cls: "Tomeless", want: 5})
    if tome = 3
        tail.Push({kind: "chaotic", cls: "Chaotic Tomeless", want: ""})
    if b.want["Rem"] = 1
        (tome = 3 ? tail : easy).Push({kind: "rem", cls: "Rem's Training", want: tome ? "" : 25})
    for c in plan {
        k := CLClass[c.cls]
        if k.tier = "Base" || k.tier = "Subclass" || k.tier = "Uber"
            continue
        if !c.n {
            sup := true
            if IsNumber(k.align)
                pos := k.align > 0 ? Max(pos, k.align) : Min(pos, k.align)
            continue
        }
        (BMHas(path1, c.cls) ? one : two).Push({kind: "class", cls: c.cls, want: k.align})
    }
    if b.now != ""
        pos := b.now
    best := Map(), lists := [easy, one, two], at := [1, 1, 1]
    Walk(at, pos, used, sup, cost, order, dir, byQuest) {
        if dir != "" && best.Has(dir) && cost >= best[dir].cost
            return
        done := true
        for i, l in lists
            if at[i] <= l.Length {
                done := false, t := l[at[i]], mine := used.Clone(), a := BMAlign(pos, t.want, mine, byQuest && t.kind = "helmet", sup)
                next := at.Clone(), next[i]++, o := order.Clone(), o.Push({kind: t.kind, cls: t.cls, al: a})
                Walk(next, a.pos + (t.kind = "helmet" ? 5 : 0), mine, sup || t.kind = "class", cost + a.mins, o, dir != "" ? dir : t.kind = "class" ? "class" : "orderly", byQuest)
            }
        if done
            best[dir = "" ? "orderly" : dir] := {cost: cost, order: order, end: pos}
    }
    for how in [true, false]
        Walk(at, pos, Map(), sup, 0, [], "", how)
    win := !best.Has("class") || best.Has("orderly") && best["orderly"].cost <= best["class"].cost ? "orderly" : "class", lose := win = "class" ? "orderly" : "class"
    r := best[win], r.dir := win, r.count := BMSum(r.order), r.other := ""
    if best.Has(lose)
        r.other := best[lose], r.other.dir := lose, r.other.count := BMSum(best[lose].order)
    for t in tail
        r.order.Push({kind: t.kind, cls: t.cls, al: BMAlign(r.end, "", Map())})
    return r
}
BMSum(order) {
    c := BMCount()
    for t in order
        c.elixirs += t.al.elixirs, c.quests += t.al.quests.Length, c.rots += t.al.rots, c.grips += t.al.grips
    return c
}
BMCountText(c) {
    s := ""
    for p in [[c.elixirs, "Tespian Elixir"], [c.quests, "quest"], [c.rots, "rot"], [c.grips, "grip"]]
        if p[1]
            s .= (s = "" ? "" : ", ") CLMany(p[1], p[2])
    return s = "" ? "nothing to do" : s
}
BMWhy(b, r) {
    names := Map("orderly", "The Orderly things first, then the class", "class", "The class first, then the Orderly things"), out := []
    if !IsObject(r.other)
        return ["It takes " BMCountText(r.count) "."]
    out.Push(names[r.dir] ": " BMCountText(r.count) ".")
    if BMCountText(r.other.count) = BMCountText(r.count)
        out.Push("The other way round takes just as much.")
    else
        out.Push("The other way round: " BMCountText(r.other.count) ". That's " (r.other.cost >= r.cost * 1.5 ? "a lot " : "") "slower.")
    if r.dir = "orderly" && b.want["Tomeless"] = 1 && b.want["Rem"] = 1
        out.Push("Once you're Tomeless, Rem teaches you at any alignment: you never have to get to 25.")
    return out
}
BMEarn(r, al, steps) {
    if al.stay != ""
        steps.Push(["al", al.stay])
    if al.elixirs {
        CLPlus(r.potions, "Tespian Elixir", al.elixirs), to := IsNumber(al.want) ? Min(10, al.want) : 0
        steps.Push(["te", (to ? "Get to " to " Orderly" : "Back to Neutral") ": drink " CLMany(al.elixirs, "Tespian Elixir") ".", al.elixirs, "elixirs"])
    }
    for q in al.quests {
        steps.Push(CLPays(["@Quest_" q.id, q.text], q.silver)), r.silver += q.silver
        if q.potion != ""
            CLPlus(r.potions, q.potion, 1)
    }
    if al.rots
        steps.Push(["ro", "Get to " al.want " Orderly: rot " CLMany(al.rots, "time") " (4 each), or take Shriekers to the Monster Officer in Oresfall (3 each).", al.rots, "rots"])
    if al.grips
        r.grips += al.grips, steps.Push(["gr", (IsNumber(al.want) ? "Get to " (-al.want) " Chaotic" : "Back to Neutral") ": " CLMany(al.grips, "grip") " (2 chaotic each)." (IsNumber(al.want) ? " A Master Assassin target counts for 10." : ""), al.grips])
}

BMCalc(state) {
    b := state.build, key := BMPrefsN "|" CLT(state, "gear", 1) "|" CLT(state, "ily") "|" CLT(state, "sac") "|" CLT(state, "mob", 1)
    if b.HasOwnProp("kept") && b.kept.key = key
        return b.kept.r
    r := CLCalcNew(), plan := BMClasses(b), by := Map()
    for c in plan
        by[c.cls] := c
    Part(title, id, steps) => steps.Length ? r.steps.Push({cls: title, n: 1, pre: "s_1_" id "_", steps: steps, who: ""}) : 0
    insight := 0
    ClassPart(c, al := "") {
        steps := []
        if IsObject(al)
            BMEarn(r, al, steps)

        insight += CLClassSteps(r, state, {}, c.cls, c.n, steps, c.less), Part(c.cls, CLId(c.cls), steps)
    }
    if b.edict != "" && (left := BMTiers[b.tier][1] - b.wipes) > 0 {
        steps := [["ed", b.edict " edict: do its whole quest, then wipe" (left > 1 ? ", " left " times in all" : "") " (tier " b.tier " takes " CLMany(BMTiers[b.tier][1], "wipe") (b.wipes ? ", you have " b.wipes : "") ").", left, "wipes"]]
        steps.Push(["", "Every wipe takes the whole quest again, and the build's classes with it: so this comes first. Its steps: + NEW > " b.edict ". Its ability comes on day " BMTiers[b.tier][2] " of a life."])
        Part("Edict: " b.edict, "Edict", steps)
    }
    if b.race != "" && b.race != b.raceNow
        Part("Race", "Race", [["rc", "Be a " b.race ": on a new lineage, or with another race at the Ferryman."]])
    for c in plan
        if c.n && CLClass[c.cls].tier ~= "^(Base|Subclass)$"
            ClassPart(c)
    snapSteps := [], rareSteps := [], snaps := BMSnaps(b), steps := snapSteps
    if b.want["Gate"] = 1 && b.race != "Azael" || BMHas(b.snaps, "Gate") && !b.got.Has("Gate") && b.want["Gate"] != 2 && b.race != "Azael"
        CLPlus(r.items, "Rift Gem", 1), steps.Push(["gt", "Gate: give a Rift Gem to Adralik at the obelisk in the Sea of Dust, then touch the obelisk behind him. You need a Tome or Tomeless, and every Scholar skill."])
    for kind in ["plain", "soul"]
        for s in snaps.%kind% {
            if b.got.Has(s)
                continue
            steps := BMHas(BMRareGacha, s) ? rareSteps : snapSteps
            if BMHas(BMScrolls, s)
                CLPlus(r.items, BMScrollItem(s), 1), steps.Push(["sp" CLId(s), "Learn " s ": use " (s = "Gelidus" ? "an Ice Essence." : "its scroll.")])
            else if s != "Gate"
                steps.Push(["sp" CLId(s), "Learn " s "."])
            cost := kind = "plain" ? 250 : 1000, r.silver += cost
            steps.Push(["sn" CLId(s), "Snap " s ": cast " s " until it's trained (by luck, 10 to 30 minutes), then " (kind = "plain" ? "ask Quinno on the 2nd floor of the Snap Tower (gate to Tundra 1). 250 silver."
                : "go to the Soul Master at the end of the Sunken Passage: a soul snap, 1,000 silver and " (b.race = "Castellan" ? 3 : 5) " % of your max health.")])
            steps[steps.Length].silver := cost
        }
    for t in BMRoute(b).order {
        steps := []
        switch t.kind {
            case "class": ClassPart(by[t.cls], t.al)
            case "helmet":
                BMEarn(r, t.al, steps), CLPlus(r.items, "Howler Fang", 1)
                steps.Push(["dr", "Howler Fang: give one to Draug, left of the entrance in Castle Sanctuary (Tundra). He takes every fang you hold. A Sigil Knight needs none."])
                steps.Push(["ky", "Sigil Helmet quest: take Kyley's Promise from Kyley by the flowers, put it on the grave with the sword (the statue at the Dragon Sage trainer) and go back to her. Don't leave the game on the way, or it starts over. It gives about 5 Orderly too."])
                Part("Sigil Helmet", "SigilHelmet", steps)
            case "tomeless":
                BMEarn(r, t.al, steps)
                steps.Push(["fr", "Get ready for the Lunar Keep: be on day 3 or more, " (b.want["Vampire"] ? "at night if you're a vampire, " : "") "and bring 4 players of 4 different races out of Dzin, Construct, Castellan, Scroom, Ashiin, Haseldan and Kasparan to sacrifice."])
                steps.Push(["tl", "Tomeless: through the Lunar Keep's gate (it shuts after about 2 minutes), the 4 into the white fire, then touch the orb. If it goes wrong you wipe. One try every 30 minutes on a server."])
                Part("Tomeless (Orderly)", "Tomeless", steps)
            case "chaotic":
                CLPlus(r.items, "Quiet Vial", 1)
                steps.Push(["fr", "Get ready for the Vessel's Mausoleum: 3 players or more, with a Whisperer who picked The Shadow, an Abyss Walker with Wrathful Leap, and two who have Ignis. Use a Quiet Vial at its door."])
                steps.Push(["tl", "Chaotic Tomeless: light the braziers, The Shadow on the plate, break the statues, beat the monsters, then try the 56 codes of three platforms in order (1 2 3, 1 2 4 ...). The altar on the last floor gives it: any alignment, any day."])
                Part("Tomeless (Chaotic)", "Tomeless", steps)
            case "rem":
                BMEarn(r, t.al, steps)
                steps.Push(["@Quest_rem", "Rem's Training: talk to Rem in Sentinel Library. It's free: " (b.want["Tomeless"] ? "once you're Tomeless at any alignment." : "from 25 Orderly (the wiki had to have 30 in October 2026).")])
                Part("Rem's Training", "Rem", steps)
        }
    }
    steps := []
    if b.want["Vampire"] = 1 || b.want["Vampire"] = 3 {
        steps.Push(["va", "Become a vampire: pick up a Blood Thorn nobody picked yet, or be fed on at your last life. Silver Sun cures it."])
        if b.want["Vampire"] = 3 {
            steps.Push(["fe", "Feed 105 times: 35 for each of the three skills. Quickest on one friend you keep giving food (not a Scroom or a Gaian).", 105, "feeds"])
            steps.Push(["el", "Elder vampire: talk to the trainer in the secret room behind the wall you climb in Sanguine Shrine. One skill from day 1, two from day 4, all three from day 7."])
        }
    }
    if b.want["Dragon"] = 1 && b.race != "Kasparan"
        r.silver += 100, steps.Push(CLPays(["@Quest_dragonspeech", "Dragon Speech: from Kai, by the tall tree near the Sleeping Snail in the Tundra (100 silver)."], 100))
    if b.want["Arm"] = 1
        CLPlus(r.items, "Prosthetic Arm", 1), steps.Push(["pa", "Prosthetic arm: have a Prosthetist make and fit one. You can block blades with your fists then."])
    Part("Also on this build", "Also", steps)
    Part("Gate and snaps", "Snaps", snapSteps)
    if b.arts.Length {
        goal := {cls: b.cls = "" ? "Warrior" : b.cls, via: b.via, gate: 0, khei: b.khei, arti: ""}, steps := []
        for a in b.arts
            goal.arti .= (goal.arti = "" ? "" : ";") a
        CLArtSteps(r, goal, steps), Part(b.khei && b.arts.Length > 1 ? "Artifacts" : "Artifact", "Extras", steps)
    }
    for c in plan
        if c.n && CLClass[c.cls].tier = "Uber"
            ClassPart(c)
    if b.own.Length {
        steps := []
        for s in b.own
            steps.Push(["ow" BMHash(s), s])
        Part("Your own", "Own", steps)
    }
    Part("Rare gacha spells", "Snaps", rareSteps)
    r.insight := insight
    if insight
        CLPlus(r.items, "Bound Book", Ceil(insight / (CLT(state, "ily") ? 6 : 4)))
    r.silver := Max(0, r.silver), b.kept := {key: key, r: r}
    return r
}
BMHash(s) {
    h := 5381
    loop parse s
        h := (h * 33 + Ord(A_LoopField)) & 0x7FFFFFFF
    return h
}
BMState(b) => {checked: Map(), tally: Map(), spells: [], goals: [], build: b, copies: 0}
BMTitle(b, who := "") => (who = "" ? "" : who ": ") (b.name != "" ? b.name : (a := BMAutoName(b)) = "" ? "New build" : a)
BMAutoName(b) {
    s := ""
    for p in [b.edict, b.race, b.cls = "" ? "" : b.cls (b.super2 = "" ? "" : " + " b.super2), b.arts.Length ? b.arts[1] : ""]
        s .= p = "" ? "" : (s = "" ? "" : " ") p
    return s
}
