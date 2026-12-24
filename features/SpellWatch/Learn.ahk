#Include %A_LineFile%\..\LearnLogic.ahk
#Include %A_LineFile%\..\InvRead.ahk
global SWLearning := false

SWTeachItems(*) {
    global SWLearning
    if SWLearning
        return
    if !WinExist("ahk_group Roblox")
        return PRTip("Open Roblox and get in game first.")
    if !IsObject(hb := SWBox("Hotbar"))
        return PRTip("Set up the HOTBAR first (SETUP page).")
    if RLTMenuOpen()
        RLTToggleMenu()
    SWLearning := true, said := [], inv := []
    try {
        WinActivate "ahk_group Roblox"
        Sleep 300
        CoordMode "ToolTip", "Screen"
        ToolTip "Teaching RLTools your items: don't press anything for a few seconds...", hb.x, hb.y - 60
        SWLearnHotbar(hb, said)
        if WinActive("ahk_group Roblox")
            inv := SWLearnInv(, said)
    } finally {
        SWLearning := false, ToolTip()
    }
    msg := ""
    for s in said
        msg .= s "`n"
    if inv.Length {
        msg .= "Ingredient pictures:"
        for nm in inv
            msg .= (A_Index = 1 ? " " : ", ") nm
        msg .= "`n"
    }
    CoordMode "ToolTip", "Screen"
    ToolTip msg = "" ? "Nothing read on the hotbar or in the inventory." : "Learnt:`n" msg, hb.x, Max(0, hb.y - 80 - 22 * (said.Length + 1))
    SetTimer () => ToolTip(), -9000
    try RLTRenderMenu()
}

SWLearnHotbar(hb, said) {
    global SWTeachName, SWTeachKind
    spells := [], skills := Map(), names := []
    for k, s in SWSpells
        spells.Push(s.name)
    potions := SWPotionNames()
    for k in CSAll()
        skills[k.name] := k.secs
    try for o in CSOwners(IsObject(a := YACur()) ? a.v : "")
        for k in CSOf(o)
            skills[k.name] := k.secs
    for n in skills
        names.Push(n)
    list := CSSkills(), slotNames := ""
    ToolTip()
    for i, key in CSSlots() {
        if !WinActive("ahk_group Roblox")
            break
        SendEvent "{" key "}"
        Sleep 260
        if !IsObject(r := SWLearnCream(hb))
            continue
        t := OCRRead(RLTGrab(r.x, r.y, r.w, r.h)), text := IsObject(t) ? StrReplace(t.text, "`n", " ") : ""
        for k in list
            if k.HasOwnProp("by") && k.by = i ""
                k.by := ""
        text := ACCleanName(text)
        if (sn := SubStr(Trim(RegExReplace(text, "[|=;]")), 1, 40)) != ""
            slotNames .= (slotNames = "" ? "" : "|") i "=" (LNMatch(text, spells) || LNMatch(text, potions) || LNMatch(text, names) || sn)
        if (nm := LNMatch(text, spells)) != "" {
            SWTeachName := nm, SWTeachKind := "spell", SWTeachBoxed(r.x, r.y, r.w, r.h), said.Push(key ": " nm " (spell)")
        } else if (nm := LNMatch(text, potions)) != "" {
            SWTeachName := nm, SWTeachKind := "potion", SWTeachBoxed(r.x, r.y, r.w, r.h), said.Push(key ": " nm " (potion)")
        } else if (nm := LNMatch(text, names)) != "" {
            found := false
            for k in list
                if k.name = nm
                    k.by := i "", found := true
            if !found && list.Length < CSMax
                list.Push({name: nm, secs: skills[nm], by: i ""})
            said.Push(key ": " nm " (skill)")
        } else if text != ""
            said.Push(key ": " text " (not known)")
        SendEvent "{" key "}"
        Sleep 160
    }
    CSSave(list)
    try ACItemsPut("Slots", slotNames)
    try {
        known := ACKnownNames(), out := ""
        for nm in known
            out .= (out = "" ? "" : "|") nm
        ACItemsPut("Known", LNKeepNewest(Trim(out, "|"), 4000))
    }
}
SWLearnCream(hb) {
    for odd in [false, true]
        for r in SWSlotRects(hb.x, hb.y, hb.w, hb.h, odd)
            if SWBoxIsCream(r.x, r.y, r.w, r.h)
                return r
    return ""
}

SWLearnIngredients() {
    out := [], seen := Map()
    try for mode, b in Books
        for rec, ings in b.recipes
            for ing in ings
                if !seen.Has(ing[1])
                    seen[ing[1]] := 1, out.Push(ing[1])
    return out
}
SWInvShown(cx, cy, cw, ch) {
    b := RLTInvFrameBox(cx, cy, cw, ch)
    return RLTInvFrameIn(RLTGrab(b.x, b.y, b.w, b.h))
}
SWLearnInv(only := "", said := "") {
    saved := []
    try WinGetClientPos &cx, &cy, &cw, &ch, "ahk_group Roblox"
    catch
        return saved
    opened := false
    if !SWInvShown(cx, cy, cw, ch) {
        Send "{vkC0}"
        loop 12 {
            Sleep 100
            if opened := SWInvShown(cx, cy, cw, ch)
                break
        }
        if !opened
            return saved
    }
    MouseGetPos &mx, &my
    g := IRGrid(cx, cy, cw, ch)
    MouseMove g.x + g.w + 10, g.y + g.h + 20, 0
    Sleep opened ? 450 : 150
    try {
        want := IsObject(only) ? only : SWLearnIngredients()
        ToolTip()
        Sleep 60
        cards := IRSee(RLTGrab, cx, cy, cw, ch)
        if IsObject(said)
            SWLearnInvItems(cards, said, g)
        for c in cards
            if (nm := LNMatch(c.name, want)) != "" && SaveItemPicture(c.x, c.y, c.w, c.h, ITEMDIR "\" nm ".png")
                saved.Push(nm)
        try ImgCache.Clear()
    } finally {
        MouseMove mx, my, 0
        if opened && WinActive("ahk_group Roblox")
            Send "{vkC0}"
    }
    return saved
}
SWLearnInvItems(cards, said, g) {
    global SWTeachName, SWTeachKind
    spells := []
    for k, s in SWSpells
        spells.Push(s.name)
    potions := SWPotionNames(), moves := []
    for k in CSAll()
        moves.Push(k.name)
    done := Map(), names := ""
    for c in cards {
        if c.name = ""
            continue
        kind := (nm := LNMatch(c.name, spells)) != "" ? "spell" : (nm := LNMatch(c.name, potions)) != "" ? "potion" : (nm := LNMatch(c.name, moves)) != "" ? "skill" : ""
        if kind = ""
            continue
        if !InStr("|" ACItems("Known") names "|", "|" nm "|")
            names .= "|" nm
        if kind = "skill" {
            said.Push("inventory: " nm " (skill: put it in the hotbar, then teach again)")
            continue
        }
        if done.Has(nm)
            continue
        done[nm] := 1
        if !WinActive("ahk_group Roblox")
            break
        if SWLearnPick(c, g) {
            SWTeachName := nm, SWTeachKind := kind, SWTeachBoxed(c.x, c.y, c.w, c.h), ToolTip()
            said.Push("inventory: " nm " (" kind ")")
            if WinActive("ahk_group Roblox")
                SWLearnPick(c, g, false)
        } else
            said.Push("inventory: " nm " (" kind ": couldn't be selected)")
    }
    try if names != ""
        ACItemsPut("Known", LNKeepNewest(Trim(ACItems("Known") names, "|"), 4000))
}
LNKeepNewest(s, most) {
    while StrLen(s) > most && (p := InStr(s, "|"))
        s := SubStr(s, p + 1)
    return StrLen(s) > most ? "" : s
}
SWLearnPick(c, g, on := true) {
    SendMode "Event"
    SetMouseDelay 10
    loop 2 {
        if !WinActive("ahk_group Roblox")
            return false
        x := c.x + c.w // 2, y := c.y + c.h // 2
        MouseMove x - 3, y - 3, 0
        Sleep 90
        MouseMove x, y, 0
        Sleep 90
        Click "Down"
        Sleep 70
        Click "Up"
        Sleep 60
        MouseMove g.x + g.w + 10, g.y + g.h + 20, 0
        loop 10 {
            Sleep 60
            if SWBoxIsCream(c.x, c.y, c.w, c.h) = on
                return true
        }
    }
    return false
}
