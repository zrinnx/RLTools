; ============================================================================
;  PanelLogic - what the macro panel lists, and moving things in it (user, 2026-12-15). Pure logic, tested by
;  tests\test_macro.ahk. The macros and their groups are the EXTERNAL tab's own list (ExternalLogic.ahk: "path|group");
;  the panel adds pins and groups that are still empty.
;    pins = ["m:" stored path, "g:" group, ...]   shown first, in that order
;    none = [group, ...]                          groups you made that have no macro (yet)
;    CPRows(list, closed, pins, none)   -> [{i, grp, pin}, {head, n, pin, shut}, ...]   i = its place in list
;    CPArrow(list, pins, none, row, dir)            the row one place up (-1) or down (1); true = something moved
;    CPDrop(list, pins, none, from, to, after)      a row dropped above / below another row (to = "": at the very end)
;    CPPin(pins, row, list)                         pinned <-> not pinned
;    CPRenameGroup(list, pins, none, old, new)      new "" = taken apart (its macros stay)
;    CPFollow(pins, old, new)                       a macro's file was renamed, moved or removed (new = "")
; ============================================================================

CPKey(row, list) => row.HasOwnProp("head") ? "g:" row.head : "m:" EXStored(list[row.i])
CPFind(arr, s) {
    for i, x in arr
        if x = s
            return i
    return 0
}
CPCut(arr, s) {
    if i := CPFind(arr, s)
        arr.RemoveAt(i)
    return i
}

CPRows(list, closed, pins, none) {
    rows := [], groups := EXGroups(list)
    for g in none
        if !CPFind(groups, g)
            groups.Push(g)
    Group(g, pin) {
        shut := CPFind(closed, g) > 0, in_ := [], n := 0
        for i, e in list
            if EXGroupOf(e) = g {
                n++
                if !CPFind(pins, "m:" EXStored(e))
                    in_.Push(i)
            }
        rows.Push({head: g, n: n, pin: pin, shut: shut})
        if !shut
            for i in in_
                rows.Push({i: i, grp: g, pin: false})
    }
    for p in pins {
        if SubStr(p, 1, 2) = "g:" {
            if k := CPFind(groups, SubStr(p, 3))
                Group(groups[k], true)
        } else
            for i, e in list
                if "m:" EXStored(e) = p {
                    rows.Push({i: i, grp: "", pin: true})
                    break
                }
    }
    done := []
    for i, e in list {
        g := EXGroupOf(e)
        if g = "" {
            if !CPFind(pins, "m:" EXStored(e))
                rows.Push({i: i, grp: "", pin: false})
        } else if !CPFind(done, g) {
            done.Push(g)
            if !CPFind(pins, "g:" g)
                Group(g, false)
        }
    }
    for g in groups
        if !CPFind(done, g) && !CPFind(pins, "g:" g)
            Group(g, false)
    return rows
}

; the list as units: a macro by itself, or a group with its macros (so a group's macros are always together)
CPUnits(list) {
    out := [], at := Map(), at.CaseSense := false
    for e in list {
        g := EXGroupOf(e)
        if g != "" && at.Has(g)
            out[at[g]].has.Push(e)
        else {
            out.Push({grp: g, has: [e]})
            if g != ""
                at[g] := out.Length
        }
    }
    return out
}
CPPut(list, units) {
    list.Length := 0
    for u in units
        for e in u.has
            list.Push(e)
}
CPShown(u, pins) => u.grp = "" ? !CPFind(pins, "m:" EXStored(u.has[1])) : !CPFind(pins, "g:" u.grp)
; which unit, and which macro of it: {u, k}
CPWhere(units, e) {
    for u, x in units
        if k := CPFind(x.has, e)
            return {u: u, k: k}
    return {u: 0, k: 0}
}
CPUnitOf(units, g) {
    for u, x in units
        if x.grp != "" && x.grp = g
            return u
    return 0
}
; a macro leaves its unit; a group it was the last of stays, empty
CPTake(units, none, e) {
    w := CPWhere(units, e)
    if !w.u
        return
    units[w.u].has.RemoveAt(w.k)
    if !units[w.u].has.Length {
        if units[w.u].grp != "" && !CPFind(none, units[w.u].grp)
            none.Push(units[w.u].grp)
        units.RemoveAt(w.u)
    }
}

CPArrow(list, pins, none, row, dir) {
    if row.pin {                                     ; among the pinned ones (past any that are gone)
        i := CPFind(pins, CPKey(row, list)), j := i + dir
        while j >= 1 && j <= pins.Length && !CPLives(pins[j], list, none)
            j += dir
        if j < 1 || j > pins.Length
            return false
        p := pins.RemoveAt(i), pins.InsertAt(j, p)
        return true
    }
    units := CPUnits(list)
    if row.HasOwnProp("head")
        u := CPUnitOf(units, row.head)
    else {
        w := CPWhere(units, e := list[row.i]), u := w.u
        if row.grp != "" {
            has := units[u].has, k := w.k + dir
            while k >= 1 && k <= has.Length && CPFind(pins, "m:" EXStored(has[k]))
                k += dir
            if k >= 1 && k <= has.Length
                has.RemoveAt(w.k), has.InsertAt(k, e)
            else {                                   ; at its group's end: out of the group
                if CPFind(pins, "g:" row.grp)
                    return false
                last := has.Length = 1, CPTake(units, none, e)
                units.InsertAt(dir < 0 || last ? u : u + 1, {grp: "", has: [EXWithGroup(e, "")]})
            }
            CPPut(list, units)
            return true
        }
    }
    if !u
        return false
    v := u + dir
    while v >= 1 && v <= units.Length && !CPShown(units[v], pins)
        v += dir
    if v < 1 || v > units.Length
        return false
    x := units.RemoveAt(u), units.InsertAt(v, x), CPPut(list, units)
    return true
}
CPLives(pin, list, none) {
    nm := SubStr(pin, 3)
    if SubStr(pin, 1, 2) = "g:"
        return CPFind(none, nm) || CPFind(EXGroups(list), nm)
    for e in list
        if EXStored(e) = nm
            return true
    return false
}

CPDrop(list, pins, none, from, to, after) {
    key := CPKey(from, list), head := from.HasOwnProp("head")
    if IsObject(to) && CPKey(to, list) = key
        return
    toHead := IsObject(to) && to.HasOwnProp("head"), toIn := IsObject(to) && !toHead && to.grp != ""
    ; onto a pinned one (beside it, or for a group also beside a pinned group's macro): pinned there
    beside := IsObject(to) ? (toIn ? (head && CPFind(pins, "g:" to.grp) ? "g:" to.grp : "") : to.pin ? CPKey(to, list) : "") : ""
    if beside = "g:" (head ? from.head : "")
        return
    if beside != "" && (head || !toHead || !after) {
        CPCut(pins, key)
        pins.InsertAt(CPFind(pins, beside) + (after ? 1 : 0), key)
        return
    }
    units := CPUnits(list)
    if head {
        CPCut(pins, key)
        if !(u := CPUnitOf(units, from.head))        ; (an empty group is only listed at the end)
            return
        goal := ""
        if IsObject(to)
            goal := toHead ? (v := CPUnitOf(units, to.head)) ? units[v] : "" : units[CPWhere(units, list[to.i]).u]
        x := units[u]
        if goal = x
            return
        units.RemoveAt(u), v := units.Length + 1
        if IsObject(goal)
            for i, y in units
                if y = goal
                    v := i + (after ? 1 : 0)
        units.InsertAt(v, x), CPPut(list, units)
        return
    }
    e := list[from.i], mate := IsObject(to) && !toHead ? list[to.i] : ""
    CPCut(pins, key)
    g := toIn ? to.grp : toHead && after ? to.head : ""
    had := EXGroupOf(e), e2 := EXWithGroup(e, g)
    if g != "" && had = g && units[CPUnitOf(units, g)].has.Length = 1        ; its only macro, back onto its own group
        return
    CPTake(units, none, e)
    if g != "" {
        if !(u := CPUnitOf(units, g)) {              ; the empty group's first macro
            units.Push({grp: g, has: [e2]}), CPCut(none, g)
        } else if toIn && (k := CPFind(units[u].has, mate))
            units[u].has.InsertAt(k + (after ? 1 : 0), e2)
        else
            units[u].has.InsertAt(1, e2)
    } else {
        v := units.Length + 1
        if toHead
            v := (u := CPUnitOf(units, to.head)) ? u : v
        else if mate != "" && (w := CPWhere(units, mate)).u
            v := w.u + (after ? 1 : 0)
        units.InsertAt(v, {grp: "", has: [e2]})
    }
    CPPut(list, units)
}

CPPin(pins, row, list) {
    key := CPKey(row, list)
    if !CPCut(pins, key)
        pins.Push(key)
}
CPRenameGroup(list, pins, none, old, new) {
    new := Trim(StrReplace(new, "|"))
    for i, e in list
        if EXGroupOf(e) = old
            list[i] := EXWithGroup(e, new)
    i := CPCut(none, old)
    if new != "" && i && !CPFind(EXGroups(list), new) && !CPFind(none, new)
        none.Push(new)
    if i := CPCut(pins, "g:" old)
        if new != "" && !CPFind(pins, "g:" new)
            pins.InsertAt(Min(i, pins.Length + 1), "g:" new)
}
CPFollow(pins, old, new) {
    i := CPCut(pins, "m:" old)
    if i && new != ""
        pins.InsertAt(Min(i, pins.Length + 1), "m:" new)
    return i > 0
}
