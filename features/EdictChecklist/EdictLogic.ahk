
#Include %A_LineFile%\..\ClassLogic.ahk

global ECTypes := ["Seer", "Healer", "Blademaster"]

ECItems(type, state := "") {
    if type = "Custom"
        return IsObject(state) ? CLItems(state) : []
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
            wp := ECWipes(state)
            return [I("b1", "Obtain an Uber Title." (wp > 1 ? " (" wp " wipes)" : ""))
                , I("b2", "Grip " 150 * wp "+ other Uber players (150 a wipe; only grips from pressing B; kill credit alone doesn't count).", "tally", 150 * wp)
                , I("b3", "Obtain Rank 25 or higher in Khei.")
                , I("b4", "Wipe (preferably not to another player: it can affect your rank).")]
    }
    return []
}

ECWipes(state) => IsObject(state) && state.HasOwnProp("tally") && state.tally.Has("wp") ? Max(1, state.tally["wp"]) : 1
ECHave(it, state) => (state.tally.Has(it.id) ? state.tally[it.id] : 0) + (it.id = "b2" && state.tally.Has("ext") ? state.tally["ext"] : 0)
ECShare(type, state) {
    if type = "Custom"
        return CLShare(state)
    items := ECItems(type, state), sum := 0
    for it in items
        sum += ECIsDone(it, state) ? 1 : it.kind = "tally" ? Min(1, ECHave(it, state) / it.max) : it.kind = "spells" ? Min(1, state.spells.Length / it.max) : 0
    return items.Length ? sum / items.Length : 0
}
ECIsDone(it, state) {
    switch it.kind {
        case "tally": return ECHave(it, state) >= it.max || state.checked.Has(it.id)
        case "spells": return state.spells.Length >= it.max || state.checked.Has(it.id)
    }
    return CLDone(it, state)
}

ECProgress(type, state) {
    items := ECItems(type, state), done := 0
    for it in items
        done += ECIsDone(it, state)
    return {done: done, total: items.Length}
}

ECBoost(grips, flowers, trick, accounts := 0, need := 150) {
    left := Max(0, need - grips - flowers), per := 3 + (trick ? 1 : 0), usual := per + ECBoostMore()
    out := {left: left, per: per, sure: Ceil(left / per), avg: Ceil(left / usual), pace: "", mine: ""}
    if accounts > 0
        out.pace := Round(grips / accounts, 1), out.mine := Ceil(left / ((grips + 3 * usual) / (accounts + 3)))
    return out
}
ECBoostMore() {
    static more := 0
    if !more {
        e := 1 / 0.9
        loop 6
            c := 9 - A_Index, e := 1 + (1 - c / 10) * e
        more := e - 1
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
        if n = name
            return false
    names.Push(name)
    return true
}
