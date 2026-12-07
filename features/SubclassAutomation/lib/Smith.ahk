; ============================================================================
;  Smith - works out which weapons to forge from the ingots you have.
;
;  Every weapon is "<Metal> <Kind>":
;     Dagger = 1 Copper + 1 of the metal          (the base item)
;     Sword  = a dagger with 1 more of the metal  (Tin / Iron)
;     Spear  = a dagger with 1 more Copper
;  Bronze uses Tin, Steel uses Iron, Mythril uses Iron + 1 Mythril.
;  So a plan = how many Bronze / Steel / Mythril weapons, plus which of them
;  get "upgraded" to a sword or spear with the spare ingots.
;
;  SmithMax(have, allow, values)       -> best plan for the most silver
;  SmithTarget(have, allow, values, n) -> plan that reaches n silver, taken
;                                  out of the best plan, so whatever is left
;                                  over can still make the rest of the max.
;  have   = Map("Copper Bar" -> n, "Tin Bar", "Iron Bar", "Mythril Bar")
;  allow  = Map("Bronze" -> true/false, ...)   (missing = allowed)
;  values = Map(weapon -> silver EACH). The caller passes the prices WITH the
;           smith skill already applied and rounded down per weapon
;           (Prices() in PotionMacro.ahk): rounding changes the gaps between
;           weapons, so the plan can differ per skill.
;  A plan is {counts: Map(weapon -> n), silver: total, forges: n}.
;  Pure logic: no GUI, no globals besides the two lists below. Tested by
;  tests\test_smith.ahk against a brute-force search.
; ============================================================================

global SmithMetals := ["Bronze", "Steel", "Mythril"]
global SmithKinds := ["Sword", "Dagger", "Spear"]

; values: Map("Bronze Sword" -> 8, ...). Missing weapons count as 0 (never made).
SmithMax(have, allow, values) {
    Hv(k) => have.Has(k) ? Max(0, have[k]) : 0
    Al(k) => !allow.Has(k) || allow[k]
    ValOf(name) => values.Has(name) ? values[name] : 0
    C := Hv("Copper Bar"), T := Hv("Tin Bar"), I := Hv("Iron Bar"), M := Hv("Mythril Bar")
    d := Map(), sw := Map(), sp := Map()
    for metal in SmithMetals {
        d[metal] := ValOf(metal " Dagger")
        sw[metal] := ValOf(metal " Sword") - d[metal]          ; extra for a sword
        sp[metal] := ValOf(metal " Spear") - d[metal]          ; extra for a spear
    }
    ; Mythril adds value on top of the same Copper+Iron a steel weapon needs,
    ; so always make as many mythril weapons as possible.
    nm := Al("Mythril") && d["Mythril"] > 0 ? Min(C, I, M) : 0
    ; the search below is the same sum as SmithEval, kept in plain numbers so
    ; big inventories stay fast
    dB := d["Bronze"], dS := d["Steel"], dM := d["Mythril"]
    wB := Max(0, sw["Bronze"]), wS := Max(0, sw["Steel"]), wM := Max(0, sw["Mythril"])
    pB := Max(0, sp["Bronze"]), pS := Max(0, sp["Steel"]), pM := Max(0, sp["Mythril"])
    mythFirst := wM >= wS
    best := -1, bNb := 0, bNs := 0
    nsMax := Al("Steel") && dS > 0 ? Min(C - nm, I - nm) : 0
    ns := 0
    while ns <= nsMax {
        nbMax := Al("Bronze") && dB > 0 ? Min(C - nm - ns, T) : 0
        ie0 := I - ns - nm
        ; iron swords don't depend on bronze
        if mythFirst
            xm := wM ? Min(nm, ie0) : 0, xs := wS ? Min(ns, ie0 - xm) : 0
        else
            xs := wS ? Min(ns, ie0) : 0, xm := wM ? Min(nm, ie0 - xs) : 0
        vBase := ns * dS + nm * dM + xm * wM + xs * wS
        fm := pM ? nm - xm : 0, fs := pS ? ns - xs : 0       ; plain ones left
        nb := 0
        while nb <= nbMax {
            ce := C - nb - ns - nm
            xb := wB ? Min(nb, T - nb) : 0
            fb := pB ? nb - xb : 0
            v := vBase + nb * dB + xb * wB
            ; spare copper -> spears, biggest extra first (3 slots, so inline)
            a1 := fm, a2 := fs, a3 := fb, v1 := pM, v2 := pS, v3 := pB
            if v2 > v1
                sx := a1, a1 := a2, a2 := sx, sx := v1, v1 := v2, v2 := sx
            if v3 > v1
                sx := a1, a1 := a3, a3 := sx, sx := v1, v1 := v3, v3 := sx
            if v3 > v2
                sx := a2, a2 := a3, a3 := sx, sx := v2, v2 := v3, v3 := sx
            k := Min(a1, ce), v += k * v1, ce -= k
            k := Min(a2, ce), v += k * v2, ce -= k
            k := Min(a3, ce), v += k * v3
            if v > best
                best := v, bNb := nb, bNs := ns
            nb++
        }
        ns++
    }
    r := SmithEval(C, T, I, bNb, bNs, nm, d, sw, sp)
    counts := Map()
    for metal in SmithMetals
        for kind in SmithKinds
            counts[metal " " kind] := 0
    for k, n in r.c
        counts[k] := n
    return SmithPlan(counts, values)
}

; nb / ns / nm weapons of each metal; spare ingots turn some into swords/spears
SmithEval(C, T, I, nb, ns, nm, d, sw, sp) {
    ce := C - nb - ns - nm, te := T - nb, ie := I - ns - nm
    n := Map("Bronze", nb, "Steel", ns, "Mythril", nm)
    swords := Map("Bronze", 0, "Steel", 0, "Mythril", 0)
    spears := Map("Bronze", 0, "Steel", 0, "Mythril", 0)
    ; spare tin only makes bronze swords
    if sw["Bronze"] > 0
        swords["Bronze"] := Min(nb, te)
    ; spare iron -> swords, best extra first
    order := sw["Mythril"] >= sw["Steel"] ? ["Mythril", "Steel"] : ["Steel", "Mythril"]
    for metal in order
        if sw[metal] > 0 {
            k := Min(n[metal], ie)
            swords[metal] := k, ie -= k
        }
    ; spare copper -> spears on the weapons still plain, best extra first
    left := []
    for metal in SmithMetals
        if sp[metal] > 0
            left.Push(metal)
    if left.Length > 1                           ; tiny sort, biggest extra first
        loop left.Length - 1 {
            loop left.Length - 1
                if sp[left[A_Index]] < sp[left[A_Index + 1]]
                    tmp := left[A_Index], left[A_Index] := left[A_Index + 1], left[A_Index + 1] := tmp
        }
    for metal in left {
        k := Min(n[metal] - swords[metal], ce)
        spears[metal] := k, ce -= k
    }
    v := 0, c := Map()
    for metal in SmithMetals {
        v += n[metal] * d[metal] + swords[metal] * sw[metal] + spears[metal] * sp[metal]
        c[metal " Sword"] := swords[metal]
        c[metal " Spear"] := spears[metal]
        c[metal " Dagger"] := n[metal] - swords[metal] - spears[metal]
    }
    return {v: v, c: c}
}

SmithPlan(counts, values) {
    s := 0, f := 0
    for k, n in counts
        s += n * (values.Has(k) ? values[k] : 0), f += n
    return {counts: counts, silver: s, forges: f}
}

; The smallest part of the max plan that reaches `need` base silver (least
; extra silver, then fewest forges). Returns "" if even the max isn't enough.
SmithTarget(have, allow, values, need) {
    full := SmithMax(have, allow, values)
    if full.silver < need
        return ""
    ; 0/1 knapsack over the max plan's weapons (split 1,2,4.. so it stays small)
    pieces := [], maxV := 0
    for name, n in full.counts {
        v := values.Has(name) ? values[name] : 0
        if n < 1 || v < 1
            continue
        maxV := Max(maxV, v)
        k := 1
        while n > 0 {
            take := Min(k, n)
            pieces.Push({name: name, n: take, v: take * v})
            n -= take, k *= 2
        }
    }
    cap := need + maxV                       ; never need to overshoot by a whole weapon
    INF := 0x3FFFFFFF
    dp := Buffer((cap + 1) * 4, 0)
    loop cap
        NumPut("int", INF, dp, A_Index * 4)
    pick := Buffer(pieces.Length * (cap + 1), 0)    ; 1 = piece used to reach v
    for pi, p in pieces {
        v := cap
        while v >= p.v {
            prev := NumGet(dp, (v - p.v) * 4, "int")
            if prev < INF && prev + p.n < NumGet(dp, v * 4, "int") {
                NumPut("int", prev + p.n, dp, v * 4)
                NumPut("uchar", 1, pick, (pi - 1) * (cap + 1) + v)
            }
            v--
        }
    }
    at := -1
    v := need
    while v <= cap {
        if NumGet(dp, v * 4, "int") < INF {
            at := v
            break
        }
        v++
    }
    if at < 0
        return full
    counts := Map()
    for name in full.counts
        counts[name] := 0
    pi := pieces.Length
    while pi >= 1 && at > 0 {
        if NumGet(pick, (pi - 1) * (cap + 1) + at, "uchar") {
            p := pieces[pi]
            counts[p.name] += p.n, at -= p.v
        }
        pi--
    }
    return SmithPlan(counts, values)
}

; ingots a plan uses: Map(ingot -> n)
SmithUses(counts, recipes) {
    use := Map()
    for name, n in counts
        if n > 0 && recipes.Has(name)
            for ing in recipes[name]
                use[ing[1]] := (use.Has(ing[1]) ? use[ing[1]] : 0) + ing[2] * n
    return use
}
