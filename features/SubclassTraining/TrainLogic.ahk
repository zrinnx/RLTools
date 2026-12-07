; ============================================================================
;  TrainLogic - Subclass Training's numbers and plans. Pure logic (no screen, no globals but the tables below),
;  tested by tests\test_training.ahk. Design: docs/FEATURES.md §3 (the user's design + wiki requirements).
;    TRSkills[class]                 [[skill name, how many for it], ...] (counted from the previous skill)
;    TRUnit(class)                   "brew" | "weapon" | "prosthetic" | "meat"
;    TRAlchemyPlan(recipes, order, have, need, doubling)
;        -> {jobs: [[potion, amount], ...], count: brews planned}. Switch Witch first, then Health Potion, then
;           any other potion you have enough for (user). Counted in BREWS: with Potion Efficiency a brew makes 2
;           potions but counts once (wiki), so a job's amount is 2 x brews when doubling.
;    TRSmithAllow(skillFor, glitch)  Map(metal -> allowed): Bronze always; Steel once you have skill 2 (training
;                                    for 3 or 4); Mythril only with the 1-Mythril-ore glitch (skill 4 is the
;                                    last one trained) [P]
;    TRSmithPlan(have, need, allow, prices, path)
;        -> {jobs, count, silver, bars}. path "money": the most silver from exactly `need` weapons (or as many as
;           the bars make); "bars": the fewest bars (daggers, cheapest metal first).
; ============================================================================

global TRClasses := ["Alchemist", "Blacksmith", "Prosthetist", "Chef"]
global TRSkills := Map(
    "Alchemist", [["Herbivore", 21], ["Green Thumb", 41], ["Potion Efficiency", 61], ["Snake Blood", 81]],
    "Blacksmith", [["Double Ores", 21], ["Steel Weapons", 42], ["Double Bars", 63], ["Mythril Weapons", 84]],
    "Prosthetist", [["Skill 1", 26], ["Armor Brush", 30], ["Reinforced Metal Arm", 30], ["Advanced Prosthetic Arm", 30]],
    "Chef", [["Tasty", 21], ["Savory", 51], ["Delicious", 81], ["Mouth-Watering", 111]])
TRUnit(cls) => cls = "Alchemist" ? "brew" : cls = "Blacksmith" ? "weapon" : cls = "Prosthetist" ? "prosthetic" : "meat"

; how many brews of a recipe these ingredients make
TRCanMake(recipe, have) {
    n := 1000000
    for ing in recipe
        n := Min(n, ing[2] > 0 ? (have.Has(ing[1]) ? have[ing[1]] : 0) // ing[2] : n)
    return n = 1000000 ? 0 : n
}

TRAlchemyPlan(recipes, order, have, need, doubling := false) {
    left := Map()
    for k, v in have
        left[k] := v
    list := ["Switch Witch", "Health Potion"]
    for name in order
        if name != "---" && name != "Switch Witch" && name != "Health Potion"
            list.Push(name)
    jobs := [], count := 0
    for name in list {
        if count >= need || !recipes.Has(name)
            continue
        b := Min(need - count, TRCanMake(recipes[name], left))
        if b <= 0
            continue
        for ing in recipes[name]
            left[ing[1]] -= ing[2] * b
        jobs.Push([name, doubling ? b * 2 : b])
        count += b
    }
    return {jobs: jobs, count: count}
}

TRSmithAllow(skillFor, glitch) => Map("Bronze", true, "Steel", skillFor >= 3, "Mythril", glitch ? true : false)

; bars each weapon uses: Dagger = 1 Copper + 1 metal ingot; Sword = +1 metal ingot; Spear = +1 Copper;
; Bronze -> Tin, Steel -> Iron, Mythril -> Iron + 1 Mythril (smithing.ini)
TRBars(metal, kind) {
    b := Map("Copper Bar", 1 + (kind = "Spear"), "Tin Bar", 0, "Iron Bar", 0, "Mythril Bar", 0)
    ing := metal = "Bronze" ? "Tin Bar" : "Iron Bar"
    b[ing] := 1 + (kind = "Sword")
    if metal = "Mythril"
        b["Mythril Bar"] := 1
    return b
}

TRSmithPlan(have, need, allow, prices, path := "money") {
    H(k) => have.Has(k) ? Max(0, have[k]) : 0
    A(m) => allow.Has(m) && allow[m]
    V(w) => prices.Has(w) ? prices[w] : 0
    if path = "bars" {                               ; daggers, Bronze then Steel then Mythril
        C := H("Copper Bar"), T := H("Tin Bar"), I := H("Iron Bar"), M := H("Mythril Bar")
        cnt := Map(), count := 0
        for metal in ["Bronze", "Steel", "Mythril"] {
            if !A(metal)
                continue
            n := metal = "Bronze" ? Min(C, T) : metal = "Steel" ? Min(C, I) : Min(C, I, M)
            n := Min(n, need - count)
            if n <= 0
                continue
            C -= n
            if metal = "Bronze"
                T -= n
            else
                I -= n
            if metal = "Mythril"
                M -= n
            cnt[metal " Dagger"] := n, count += n
        }
        return TRPlanOut(cnt, prices)
    }
    ; most silver from exactly n weapons: try every split of n between Bronze / Steel / Mythril, then spend the
    ; spare bars on the best upgrades (sword: +1 metal ingot, spear: +1 copper; one upgrade per weapon)
    best := "", bestV := -1
    C0 := H("Copper Bar"), T0 := H("Tin Bar"), I0 := H("Iron Bar"), M0 := H("Mythril Bar")
    n := need
    loop {                                           ; fewer weapons when the bars can't make n
        found := false
        kb := 0
        while kb <= (A("Bronze") ? n : 0) {
            km := 0
            while km <= (A("Mythril") ? n - kb : 0) {
                ks := n - kb - km
                if ks > 0 && !A("Steel") {
                    km++
                    continue
                }
                spC := C0 - n, spT := T0 - kb, spI := I0 - ks - km, spM := M0 - km
                if spC >= 0 && spT >= 0 && spI >= 0 && spM >= 0 {
                    found := true
                    plan := TRUpgrade(Map("Bronze", kb, "Steel", ks, "Mythril", km), spC, spT, spI, V)
                    if plan.v > bestV
                        bestV := plan.v, best := plan.cnt
                }
                km++
            }
            kb++
        }
        if found || n <= 0
            break
        n--
    }
    return TRPlanOut(IsObject(best) ? best : Map(), prices)
}

; k = weapons per metal (all daggers); spend spare copper / tin / iron on the upgrades worth most
TRUpgrade(k, c, t, i, Val) {
    cnt := Map(), total := 0
    for metal, n in k
        if n
            cnt[metal " Dagger"] := n, total += n * Val(metal " Dagger")
    opts := []
    for metal in ["Bronze", "Steel", "Mythril"]
        if k[metal] {
            opts.Push({metal: metal, kind: "Sword", gain: Val(metal " Sword") - Val(metal " Dagger"), res: metal = "Bronze" ? "t" : "i"})
            opts.Push({metal: metal, kind: "Spear", gain: Val(metal " Spear") - Val(metal " Dagger"), res: "c"})
        }
    ; best gain first (a simple sort: few options)
    loop opts.Length - 1 {
        loop opts.Length - A_Index
            if opts[A_Index].gain < opts[A_Index + 1].gain
                t0 := opts[A_Index], opts[A_Index] := opts[A_Index + 1], opts[A_Index + 1] := t0
    }
    free := Map("Bronze", k["Bronze"], "Steel", k["Steel"], "Mythril", k["Mythril"]), res := Map("c", c, "t", t, "i", i)
    for o in opts {
        if o.gain <= 0
            continue
        u := Min(free[o.metal], res[o.res])
        if u <= 0
            continue
        free[o.metal] -= u, res[o.res] -= u, total += u * o.gain
        cnt[o.metal " Dagger"] -= u
        cnt[o.metal " " o.kind] := (cnt.Has(o.metal " " o.kind) ? cnt[o.metal " " o.kind] : 0) + u
    }
    return {cnt: cnt, v: total}
}

TRPlanOut(cnt, prices) {
    jobs := [], count := 0, silver := 0, bars := 0
    for metal in ["Mythril", "Steel", "Bronze"]
        for kind in ["Sword", "Spear", "Dagger"] {
            w := metal " " kind
            if !cnt.Has(w) || cnt[w] <= 0
                continue
            jobs.Push([w, cnt[w]]), count += cnt[w]
            silver += cnt[w] * (prices.Has(w) ? prices[w] : 0)
            for ing, n in TRBars(metal, kind)
                bars += n * cnt[w]
        }
    return {jobs: jobs, count: count, silver: silver, bars: bars}
}
