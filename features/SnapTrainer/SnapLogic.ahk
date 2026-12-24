STNew() => {g: 0, click: 0, key: 0, had: 0, gone: 0, casts: 0, re: 0, keep: false}
global STClass := Map()
for n_ in ["Custos", "Claritum", "Globus", "Intermissum", "Dominus", "Fons Vitae", "Verdien", "Perflora", "Floresco", "Mirgeti", "Krusa", "Spindulys", "Inferi", "Reditus"
    , "Ligans", "Secare", "Furantur", "Howler", "Shrieker", "Mana Fly", "Worm Bombs", "Worm Blast", "Call of The Dead", "Duobe", "Compress", "Terra Rebus"]
    STClass[StrLower(n_)] := 1
STSpell(name, reg, snap := "") => STClass.Has(StrLower(name)) ? name " is a class spell." : !IsObject(snap) ? name " has no snap." : !IsObject(reg) ? name " has no left click range." : ""
SnapNames(spells) {
    names := ""
    for k, s in spells
        if STSpell(s.name, s.reg, s.snap) = ""
            names .= (names = "" ? "" : "|") s.name
    return StrSplit(Sort(names, "D|"), "|")
}
STStep(st, mana, lo, hi, has, now, cool := 0) {
    if mana < 0 || has < 0
        return (st.g := 0, {g: 0, act: ""})
    if !has {
        st.re := 0, st.had := 0, st.gone := st.gone ? st.gone : now
        if now - st.gone >= 60 && now - st.click > 150 && now - st.key > 400
            return (st.g := 0, st.key := now, {g: 0, act: "equip"})
        return (st.g := 0, {g: 0, act: ""})
    }
    st.gone := 0
    if st.re && !st.keep && now - st.click >= 120 && now - st.key > 150
        return (st.re := 0, st.g := 0, st.key := now, st.had := 0, {g: 0, act: "equip"})
    if !st.had
        st.had := now
    in_ := Min(1.5, (hi - lo) / 6), mid := lo + (hi - lo) * 0.5
    if mana >= lo + in_ && mana <= hi - in_ && now - st.click >= Max(300, cool) && now - st.had >= 60
        return (st.g := 0, st.click := now, st.casts += 1, st.re := 1, {g: 0, act: "click"})
    if now - st.click < 80
        return (st.g := 0, {g: 0, act: ""})
    st.g := st.g ? mana < mid : mana < lo + in_
    return {g: st.g, act: ""}
}
