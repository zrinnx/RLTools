global KMTaken := KMMap("w", "Roblox: walking", "a", "Roblox: walking", "s", "Roblox: walking", "d", "Roblox: walking", "Up", "Roblox: walking", "Down", "Roblox: walking"
    , "Space", "Roblox: jump", "Escape", "Roblox: its menu", "/", "Roblox: chat", "i", "Roblox: zoom in", "o", "Roblox: zoom out"
    , "Left", "Roblox: turns the camera", "Right", "Roblox: turns the camera", "LShift", "Roblox: shift lock", "RShift", "Roblox: shift lock"
    , "F9", "Roblox: developer console", "F11", "Roblox: full screen", "LWin", "Windows", "RWin", "Windows", "PrintScreen", "Windows: screenshot")
for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "="]
    KMTaken[k] := "Rogue Lineage: the hotbar"
global KMRows := [
    [["Escape", 1, "Esc"], ["", 1], ["F1", 1], ["F2", 1], ["F3", 1], ["F4", 1], ["", .5], ["F5", 1], ["F6", 1], ["F7", 1], ["F8", 1], ["", .5], ["F9", 1], ["F10", 1], ["F11", 1], ["F12", 1], ["", .25], ["PrintScreen", 1, "PrtSc"], ["ScrollLock", 1, "ScrLk"], ["Pause", 1]],
    [["``", 1], ["1", 1], ["2", 1], ["3", 1], ["4", 1], ["5", 1], ["6", 1], ["7", 1], ["8", 1], ["9", 1], ["0", 1], ["-", 1], ["=", 1], ["Backspace", 2, "Back"], ["", .25], ["Insert", 1, "Ins"], ["Home", 1], ["PgUp", 1], ["", .25], ["NumLock", 1, "Num"], ["NumpadDiv", 1, "/"], ["NumpadMult", 1, "*"], ["NumpadSub", 1, "-"]],
    [["Tab", 1.5], ["q", 1], ["w", 1], ["e", 1], ["r", 1], ["t", 1], ["y", 1], ["u", 1], ["i", 1], ["o", 1], ["p", 1], ["[", 1], ["]", 1], ["\", 1.5], ["", .25], ["Delete", 1, "Del"], ["End", 1], ["PgDn", 1], ["", .25], ["Numpad7", 1, "7"], ["Numpad8", 1, "8"], ["Numpad9", 1, "9"], ["NumpadAdd", 1, "+"]],
    [["CapsLock", 1.75, "Caps"], ["a", 1], ["s", 1], ["d", 1], ["f", 1], ["g", 1], ["h", 1], ["j", 1], ["k", 1], ["l", 1], [";", 1], ["'", 1], ["Enter", 2.25], ["", 3.5], ["Numpad4", 1, "4"], ["Numpad5", 1, "5"], ["Numpad6", 1, "6"]],
    [["LShift", 2.25, "Shift"], ["z", 1], ["x", 1], ["c", 1], ["v", 1], ["b", 1], ["n", 1], ["m", 1], [",", 1], [".", 1], ["/", 1], ["RShift", 2.75, "Shift"], ["", 1.25], ["Up", 1, "▲"], ["", 1.25], ["Numpad1", 1, "1"], ["Numpad2", 1, "2"], ["Numpad3", 1, "3"], ["NumpadEnter", 1, "Ent"]],
    [["LCtrl", 1.25, "Ctrl"], ["LWin", 1.25, "Win"], ["LAlt", 1.25, "Alt"], ["Space", 6.25], ["RAlt", 1.25, "Alt"], ["RWin", 1.25, "Win"], ["AppsKey", 1.25, "Menu"], ["RCtrl", 1.25, "Ctrl"], ["", .25], ["Left", 1, "◄"], ["Down", 1, "▼"], ["Right", 1, "►"], ["", .25], ["Numpad0", 2, "0"], ["NumpadDot", 1, "."]],
    [["MButton", 2, "Mouse mid"], ["XButton1", 2, "Mouse back"], ["XButton2", 2, "Mouse fwd"]]]

KMMap(a*) {
    m := Map(), m.CaseSense := "Off"
    loop a.Length // 2
        m[a[A_Index * 2 - 1]] := a[A_Index * 2]
    return m
}
KMGame() {
    m := KMMap()
    for k in StrSplit(IniRead(RLTINI, "Hotkeys", "GameKeys", ""), "|")
        if k != ""
            m[k] := 1
    return m
}
KMBase(key) => RegExReplace(key, "^[~*$^!+#<>]+")
KMMods(key) => (m := "", InStr(key, "^") ? m .= "Ctrl+" : 0, InStr(key, "!") ? m .= "Alt+" : 0, InStr(key, "+") && StrLen(KMBase(key)) < StrLen(key) ? m .= "Shift+" : 0, InStr(key, "#") ? m .= "Win+" : 0, m)
KMBinds() {
    out := [], mk := CMKeys()
    for name, h in RLTHotkeyFns
        out.Push({id: "rlt:" name, label: h.label, key: RLTBound.Has(name) ? RLTBound[name].key : IniRead(RLTINI, "Hotkeys", name, h.def)})
    for e in EXList()
        st := EXStored(e), out.Push({id: "mac:" st, label: "Macro: " EXName(st), key: mk.Has(st) ? mk[st] : ""})
    return out
}
KMWhy(key, me := "") {
    if key = ""
        return ""
    b := KMBase(key)
    if b = key {
        if KMTaken.Has(b)
            return StrUpper(b) " is taken: " KMTaken[b] "."
        if KMGame().Has(b)
            return StrUpper(b) " is one your game uses (you marked it on HOTKEYS)."
    }
    for x in KMBinds()
        if x.id != me && x.key = key
            return StrUpper(key) " is already used: " x.label "."
    return ""
}
KMPut(id, key) {
    if SubStr(id, 1, 4) = "rlt:" {
        name := SubStr(id, 5)
        IniWrite key, RLTINI, "Hotkeys", name
        RLTBindHotkey(name, RLTHotkeyFns[name].fn, RLTHotkeyFns[name].def)
    } else {
        m := CMKeys(), m[SubStr(id, 5)] := key
        CMSaveKeys(m)
    }
}

KMSub() => "RLTools' keys and your rebinds on your keyboard. Click a key: put something on it, or rebind it."
KMRender(g, y) {
    x0 := 16, w := RLTW - 32, u := w / 23.25, kh := 30, binds := KMBinds(), on := KMMap(), game := KMGame()
    for b in binds
        if b.key != ""
            k := KMBase(b.key), on[k] := (on.Has(k) ? on[k] "`n" : "") KMMods(b.key) b.label
    rb := Map()
    for r in RBList()
        rb[GetKeyName(r.from)] := r.to
    for r, row in KMRows {
        x := x0, yy := y + (r - 1) * (kh + 3) + (r > 1 ? 6 : 0) + (r = 7 ? 6 : 0)
        for k in row {
            kw := Round(k[2] * u) - 3
            if k[1] != "" {
                z := "km:k:" k[1], RLTZones[z] := [Round(x), yy, kw, kh]
                taken := KMTaken.Has(k[1]), mine := game.Has(k[1]), used := on.Has(k[1])
                reb := rb.Has(gk := GetKeyName(k[1])) ? rb[gk] : "", two := used || reb != ""
                if reb != ""
                    on[k[1]] := (used ? on[k[1]] "`n" : "") "Rebind: gives " RBName(reb)
                RLBox(g, Round(x), yy, kw, kh, RLTHz = z ? "hover" : two ? "selected" : taken || mine ? "disabled" : "normal")
                if taken || mine || reb != ""
                    RLChamfer(g, Round(x) + 3, yy + kh - 5, kw - 6, 2, 0, reb != "" ? 0xFF4F8FD0 : taken ? 0xFFB02A1E : 0xFFE0A050)
                lab := k.Length > 2 ? k[3] : StrUpper(k[1])
                RLTextFit(g, lab, Round(x) + 2, yy + (two ? 1 : 0), kw - 4, two ? 16 : kh, 11, used ? RL.green : reb != "" ? 0xFF2F5F99 : RL.ink, 1, 7)
                if two
                    RLTextFit(g, reb != "" ? "> " RBName(reb) : StrSplit(on[k[1]], "`n")[1], Round(x) + 2, yy + 15, kw - 4, 13, 8, RL.ink, 1, 6)
            }
            x += k[2] * u
        }
    }
    y += 7 * (kh + 3) + 22
    for i, l in [[0xFF6BBF59, "an RLTools key"], [0xFF4F8FD0, "a rebind (gives another key)"], [0xFFB02A1E, "taken: the game, Roblox or Windows"], [0xFFE0A050, "your game uses it (you marked it)"]] {
        lx := x0 + (i - 1) * (w // 4)
        RLChamfer(g, lx, y + 8, 18, 6, 0, l[1]), RLTextFit(g, l[2], lx + 24, y, w // 4 - 30, 22, 11, 0xFFD9C7A8, 0, 8)
    }
    y += 30
    RLTextFit(g, KMSaid != "" ? KMSaid : "Click a key: what to put on it, or mark it as one your game uses. Ctrl, Alt or Win with a key is always free. Mouse over a key: what's on it.", x0, y, w, 20, 11, KMSaid != "" ? 0xFFE8A0A0 : 0xFFC9B79C, 0)
    y += 30
    y += 10, RLChamfer(g, x0, y, w, 1, 0, 0x80E6AB71), y += 12
    RLText(g, "KEY REBINDS", x0 + 6, y, 300, 28, 15, 0xFFE6D6C0, 0)
    for b in [["onoff", RBEnabled ? "REBINDS: ON" : "REBINDS: OFF", w - 380], ["add", "+ ADD A REBIND", w - 180]] {
        z := "km:r:" b[1], RLTZones[z] := [x0 + b[3], y, 180, 28]
        RLBox(g, x0 + b[3], y, 180, 28, b[1] = "onoff" && RBEnabled ? "selected" : RLTHz = z ? "hover" : "normal")
        RLText(g, b[2], x0 + b[3], y, 180, 28, 12, RL.ink)
    }
    y += 34
    RLTextFit(g, "The key you press > the key the game gets. Only while Rogue Lineage is in front, never while you type. Esc, Enter, /, the left and right mouse buttons and RLTools' keys can't be taken.", x0 + 6, y, w - 12, 20, 11, 0xFFD9C7A8, 0, 8)
    y += 28, list := RBList()
    if !list.Length
        RLTextFit(g, "None yet: + ADD A REBIND, or click a key above.", x0 + 6, y, w - 12, 28, 12, 0xFFB8A68A, 0, 8), y += 32
    for i, r in list {
        RLTextFit(g, RBName(r.from) "   >   " RBName(r.to), x0 + 6, y, w - 400, 28, 12, 0xFFE6D6C0, 0, 8)
        for b in [["c", "CHANGE THE KEY", w - 380], ["x", "REMOVE", w - 180]] {
            z := "km:r:" b[1] i, RLTZones[z] := [x0 + b[3], y, 180, 28]
            RLBox(g, x0 + b[3], y, 180, 28, RLTHz = z ? "hover" : "normal"), RLText(g, b[2], x0 + b[3], y, 180, 28, 12, RL.ink)
        }
        y += 32
    }
    y += 6, RLChamfer(g, x0, y, w, 1, 0, 0x80E6AB71), y += 12
    RLText(g, "RLTOOLS KEYS", x0 + 6, y, 300, 28, 15, 0xFFE6D6C0, 0), y += 34
    for i, b in binds {
        z := "km:b:" i
        RLTextFit(g, b.label, x0 + 6, y, w - 200, 28, 12, 0xFFE6D6C0, 0, 8)
        RLTZones[z] := [x0 + w - 180, y, 180, 28]
        RLBox(g, x0 + w - 180, y, 180, 28, KMCapturing = b.id ? "selected" : RLTHz = z ? "hover" : "input")
        RLText(g, KMCapturing = b.id ? "PRESS A KEY" : b.key = "" ? "NONE" : StrUpper(KMMods(b.key) KMBase(b.key)), x0 + w - 180, y, 180, 28, 12, RL.ink)
        y += 32
    }
    static tipAt := ""
    if RLTHz != tipAt {
        tipAt := RLTHz
        if RLTHz ~= "^km:k:" && on.Has(SubStr(RLTHz, 6))
            ToolTip(on[SubStr(RLTHz, 6)]), SetTimer(KMTipOff, -2500)
    }
    return y + 8
}
global KMSaid := "", KMCapturing := ""
KMTipOff() => ToolTip()
KMZone(z) {
    global KMSaid := "", KMCapturing
    p := StrSplit(z, ":", , 2)
    if p[1] = "b" {
        b := KMBinds()[Integer(p[2])], KMCapturing := b.id, RLTRenderMenu()
        key := RLTCaptureKey(), KMCapturing := ""
        if key != -1 {
            if (why := KMWhy(key, b.id)) != ""
                KMSaid := why
            else
                KMPut(b.id, key)
        }
        return RLTRenderMenu()
    }
    if p[1] = "r" {
        a := p[2], list := RBList()
        if a = "onoff"
            return RLTDoZone("sw:Rebinds")
        if a = "add"
            return (RBEnabled ? 0 : RLTDoZone("sw:Rebinds"), SetTimer(RBAdd, -50))
        if !(a ~= "^[cx]\d+$") || Integer(SubStr(a, 2)) > list.Length
            return
        r := list[Integer(SubStr(a, 2))]
        return SubStr(a, 1, 1) = "x" ? RBSave(RBDrop(list, r.from)) : SetTimer(() => RBAdd(r.from), -50)
    }
    if p[1] != "k"
        return
    key := p[2], items := [], rbFrom := ""
    for r in RBList()
        if GetKeyName(r.from) = GetKeyName(key)
            rbFrom := r.from
    reb := rbFrom != "" ? ["CHANGE ITS REBIND", "REMOVE ITS REBIND"] : RBNo.Has(GetKeyName(key)) || RBNo.Has(key) ? [] : ["REBIND IT: IT GIVES ANOTHER KEY"]
    if KMTaken.Has(key) && !reb.Length
        return (KMSaid := StrUpper(key) " is taken: " KMTaken[key] ". Ctrl, Alt or Win with it is free (use the list below).", RLTRenderMenu())
    if KMTaken.Has(key) {
        PSMouse &mx, &my
        return RLTDropdown(reb, mx - 160, my + 12, 360, KMPicked.Bind(key))
    }
    for t in reb
        items.Push(t)
    game := KMGame()
    items.Push(game.Has(key) ? "MY GAME DOESN'T USE IT" : "MY GAME USES IT")
    for b in KMBinds()
        if KMBase(b.key) = key
            items.Push("TAKE OFF: " b.label)
    if !game.Has(key)
        for b in KMBinds()
            if b.key != key
                items.Push("PUT ON IT: " b.label)
    PSMouse &mx, &my
    RLTDropdown(items, mx - 160, my + 12, 360, KMPicked.Bind(key))
}
KMPicked(key, item) {
    global KMSaid := ""
    if InStr(item, "REBIND") {
        from := GetKeyName(key)
        for r in RBList()
            if GetKeyName(r.from) = from
                from := r.from
        if InStr(item, "REMOVE") = 1
            return RBSave(RBDrop(RBList(), from))
        RBEnabled ? 0 : RLTDoZone("sw:Rebinds")
        return SetTimer(() => RBAdd(from), -50)
    }
    game := KMGame()
    if item = "MY GAME USES IT" || item = "MY GAME DOESN'T USE IT" {
        game.Has(key) ? game.Delete(key) : game[key] := 1
        s := ""
        for k in game
            s .= (s = "" ? "" : "|") k
        IniWrite s, RLTINI, "Hotkeys", "GameKeys"
    } else
        for b in KMBinds()
            if item = "TAKE OFF: " b.label && KMBase(b.key) = key {
                KMPut(b.id, "")
                break
            } else if item = "PUT ON IT: " b.label && b.key != key {
                (why := KMWhy(key, b.id)) != "" ? KMSaid := why : KMPut(b.id, key)
                break
            }
    RLTRenderMenu()
}
