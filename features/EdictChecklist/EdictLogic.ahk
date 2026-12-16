; ============================================================================
;  EdictLogic - the edict checklists' items and progress. Pure logic, tested by tests\test_edict.ahk.
;  Items are the Rogue Lineage wiki's requirement lists (rogue-lineage.fandom.com, Seer_Edict / Healer_Edict /
;  Blademaster_Edict, read 2026-12-01), in the wiki's order. The wiki itself calls the lists theories.
;    ECTypes                       ["Seer", "Healer", "Blademaster"]
;    ECItems(type)                 [{id, text, kind: "check" | "tally" | "spells", max}]
;    ECIsDone(item, state)         state = {checked: Map(id -> 1), tally: Map(id -> n), spells: [names]}
;    ECProgress(type, state)       {done, total}
;    ECSpellList(names)            "1. Ignis`n2. Gelidus ..." (numbered, as the user asked)
;    ECBoost(grips, flowers, trick)  Blademaster: {left, per, sure, avg}: grips still to go, and how many accounts that takes
;    ECAddSpell(names, name)       adds it once (case-insensitive); returns true when added
; ============================================================================

global ECTypes := ["Seer", "Healer", "Blademaster"]

ECItems(type) {
    I(id, text, kind := "check", max := 0) => {id: id, text: text, kind: kind, max: max}
    switch type {
        case "Seer":
            return [I("s1", "Deliver Fanari's flower to the dye packet merchant at Flowerlight Town, Ria.")
                , I("s2", "Compliment the painting Reneri is admiring at the castle in the sky.")
                , I("s3", "Sky gaze with Rita at the castle in the sky.")
                , I("s4", "Give a Health Potion to Ellie's mother, named Alana, at Oresfall.")
                , I("s5", "Give one silver to the homeless man named Dormin in Oresfall.")
                , I("s6", "Tell Lachesis at Southern Sanctuary that a Scroom is the missing ingredient for a Tespian Elixir.")
                , I("s7", "Give the scholar in Central Sanctuary's library a Liquid Wisdom.")
                , I("s8", "Give the Toilet Hand at Flowerlight Town a love letter.")
                , I("s9", "Give Hendrick a Turnip at Alana.")
                , I("s10", "Give Lerase an Ice Protection at Oresfall.")
                , I("s11", "Give Reynauld's dagger to Hespe at the tower on the wall.")
                , I("s12", "Deliver Kyley's promise to her brother's gravestone in the Tundra and obtain a Sigil Helmet.")
                , I("s13", "Speak with Merrith in the Last Bastion, then retrieve the paper from the corpse in the jail cell.")
                , I("s14", "Enter Castle Rock.")
                , I("s15", "Learn or possess Dragon Speech (Kai outside the Sleeping Snail, or by being a Kasparan).")
                , I("s16", "Go to Khei.")
                , I("s17", "Speak with Sayana at the Grand Archive, then Kisov; return to him with three Crystal Roots.")
                , I("s18", "Deliver Volker's amulet (Gulnir's Keep) to Aurelija in the Morokh Reservoir, then speak with Volker again.")
                , I("s19", "Obtain an Uber Title.")
                , I("s20", "Achieve Day 12+ and wipe.")]
        case "Healer":
            return [I("h1", "50 Health Potion force-feeds.", "tally", 50)
                , I("h2", "15 total spells (innate and from scrolls; not class spells or Mederi).", "spells", 15)
                , I("h3", "Give the Sick Girl at Oresfall a Health Potion (Gaia).")
                , I("h4", "Rem's Training (Gaia).")
                , I("h5", "Uber Title (Khei).")
                , I("h6", "5 sacrifices total to the Flagellant's Spire (Khei).", "tally", 5)
                , I("h7", "Wipe in any way.")]
        case "Blademaster":
            return [I("b1", "Obtain an Uber Title.")
                , I("b2", "Grip 150+ other Uber players (only grips from pressing B; kill credit alone doesn't count).", "tally", 150)
                , I("b3", "Obtain Rank 25 or higher in Khei.")
                , I("b4", "Wipe (preferably not to another player: it can affect your rank).")]
    }
    return []
}

ECIsDone(it, state) {
    switch it.kind {
        case "tally": return (state.tally.Has(it.id) ? state.tally[it.id] : 0) >= it.max || state.checked.Has(it.id)
        case "spells": return state.spells.Length >= it.max || state.checked.Has(it.id)
    }
    return state.checked.Has(it.id)
}

ECProgress(type, state) {
    items := ECItems(type), done := 0
    for it in items
        done += ECIsDone(it, state)
    return {done: done, total: items.Length}
}

; Blademaster boosting (the user's rules, 2026-12-15; the odds also on the wiki's Lives page). Each account to grip counts as 3 for
; sure. In Khei a death adds 10 % to the chance to wipe, which only counts once it has died 3 times (30 % on the next, 40 %,
; ... at most 90 %): on average 1.44 more. trick: grip it once, let it grip you once (its death is gone), then grip it till it
; wipes: 1 more, once per account. A Phoenix Flower takes one death off an account: 1 grip each, only as many as you have.
ECBoost(grips, flowers, trick, need := 150) {
    left := Max(0, need - grips - flowers), per := 3 + (trick ? 1 : 0)
    return {left: left, per: per, sure: Ceil(left / per), avg: Ceil(left / (per + ECBoostMore()))}
}
ECBoostMore() {
    static more := 0
    if !more {
        e := 1 / 0.9                                 ; how many more deaths from 9 deaths on, then 8, 7 ... 3
        loop 6
            c := 9 - A_Index, e := 1 + (1 - c / 10) * e
        more := e - 1                                ; (the last one is the wipe: not counted, like the 3)
    }
    return more
}

ECSpellList(names) {
    s := ""
    for i, n in names
        s .= (i > 1 ? "`n" : "") i ". " n
    return s
}

ECAddSpell(names, name) {
    name := Trim(name)
    if name = ""
        return false
    for n in names
        if n = name                                   ; (= is case-insensitive)
            return false
    names.Push(name)
    return true
}
