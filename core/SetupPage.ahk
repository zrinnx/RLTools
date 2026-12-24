SURows() {
    Ings() {
        all := SWLearnIngredients(), n := 0
        for nm in all
            n += FileExist(ITEMDIR "\" nm ".png") != ""
        return {n: n, of: all.Length}
    }
    Go(tab, z) => (*) => (RLTDoZone("tab:" tab), RLTDoZone(z))
    return [
        {title: "HOTBAR", about: "Where your hotbar is, for spells, potions, cooldowns and the hotbar recolour. FIND IT looks by itself."
            , done: () => IsObject(SWBox("Hotbar")), buttons: [["FIND IT", (*) => SWHotbarAsk()]]},
        {title: "MANA BAR", about: "Where the game's mana bar is, for the spell ranges and backfire protection. Two lines show: check they're on its top and bottom."
            , short: "Where the game's mana bar is. Check the two lines sit on its top and bottom."
            , done: () => IsObject(SWBox("ManaBar")), buttons: [["FIND IT", (*) => (MBEditing ? MBDone() : MBAsk())]]},
        {title: "TEACH RLTOOLS: ITEMS", about: "Teach again on each build: it adds what's new and never removes what it learnt before. Reads your hotbar and inventory by itself: every spell and potion is taught, your race and class skills go on Cd indicators, and Subclass Automation gets its ingredient pictures. About 6 seconds in game: don't press anything meanwhile. Needs the HOTBAR above."
            , short: "Shows RLTools your spells and potions (about 6 seconds in game: don't press anything). Again after each new build."
            , done: () => "", note: () => (SWTaught.Count + SWPotionPics.Count ? SWTaught.Count " spells, " SWPotionPics.Count " potions, " : "") (i := Ings(), i.n " of " i.of " ingredients")
            , buttons: [["TEACH ITEMS", (*) => SetTimer(RLTP(SWTeachItems), -1)]]},
        {title: "SUBCLASS AUTOMATION: THE TWO SPOTS", about: "Where it clicks: the cauldron's water and its handle (ALCHEMIST), or the anvil and its hammer (BLACKSMITH). Set in its own window (Set Cauldron, Set Handle). Stand still afterwards: if you or the camera move, set them again."
            , short: "Only for Alchemists and Blacksmiths: where it clicks. Set again if you or the camera move."
            , done: () => SUSpots("Cauldron", "Handle") || SUSpots("Anvil", "Hammer")
            , note: () => SUSpots("Cauldron", "Handle") ? "alchemist set" : SUSpots("Anvil", "Hammer") ? "blacksmith set" : ""
            , buttons: [["OPEN ITS WINDOW", (*) => SAIsOn() ? SAView(true) : RLTDoZone("sw:SubclassAutomation")]]},
        {title: "SKILL COOLDOWNS", about: "Your class and race skills with their hotbar slot, for Cd indicators. TEACH RLTOOLS: ITEMS puts them in too."
            , done: () => CSSkills().Length > 0, buttons: [["SETTINGS", "x:Cooldowns:open"]]},
        {title: "ACCOUNTS", about: "Every account you play. Lives, days and silver are read from the game for the one you're on."
            , done: () => YAAll().Length > 0, buttons: [["OPEN", "tab:ACCOUNTS"]]},
        {title: "ROBLOX ACCOUNT MANAGER", about: "Brings your accounts in, launches them, and knows which account each Roblox window is."
            , done: () => RMOn() && RM.at && !RM.bad, buttons: [["CONNECT", Go("ACCOUNTS", "ya:ram")]]},
        {title: "IN DANGER (FIGHTS)", about: "The game's yellow IN DANGER text, boxed once while in combat. Menu Macro waits it out; the Death Log, the companion and ASSISTANT's red orb know you're in a fight by it. RLTools comes with one that may already work on your screen: box your own to be sure."
            , short: "Box the game's yellow IN DANGER text once, so RLTools knows when you're in a fight."
            , done: () => MMTaught(), buttons: [["SET UP", "su:MenuMacro"]]},
        {title: "MENU MACRO", about: "Its key: one press opens the game's menu, or waits out combat first (needs IN DANGER above)."
            , done: () => RLTHotkeyName("MenuMacro") != "", buttons: [["KEY", Go("SETTINGS", "hk:MenuMacro")]]},
        {title: "GATE AUTOFILL", about: "Shown the Gate box once (cast Gate, then box it)."
            , done: () => FileExist(GATitlePng) != "", buttons: [["SET UP", "su:GateAutofill"]]},
        {title: "INVENTORY HIGHLIGHTING", about: "The items it frames in your inventory."
            , done: () => IHItems.Length > 0, buttons: [["OPEN", "x:InvHighlight:open"]]},
        {title: "TWO COMPUTERS", about: "Sync keeps RLTools the same on all your computers, through OneDrive. Only if you play on more than one."
            , done: () => "", buttons: [["SYNC", "go:SETTINGS:SYNC"]]},
        {title: "THE TUTORIAL", about: "Walks you through every feature, one step at a time."
            , done: () => "", buttons: [["START", "help"]]}
    ]
}
SUSpots(a, b) => IsObject(Pos[a]) && IsObject(Pos[b])
SURender(g, y) {
    x := 22, w := RLTW - 44
    RLText(g, "A tick = done. Everything can be done again any time.", x + 2, y, w, 22, 12, 0xFFC9B79C, 0), y += 30
    for i, r in SURows() {
        d := "", note := ""
        try d := r.done.Call()
        try note := r.HasProp("note") ? r.note.Call() : ""
        lines := RLTWrap(g, [RLTSimple && r.HasOwnProp("short") ? r.short : r.about], w - 200, 11), h := Max(56, 32 + 16 * lines.Length)
        RLChamfer(g, x, y, w, h, 3, 0xFF5C4530), RLChamfer(g, x + 1, y + 1, w - 2, h - 2, 2, 0xFF2A1F14)
        RLText(g, r.title, x + 12, y + 6, w - 200, 22, 13, RL.gold, 0)
        if d != ""
            RLText(g, d ? "✓ DONE" : "NOT YET", x + w - 168 - 90, y + 6, 84, 22, 11, d ? 0xFF9CF07A : 0xFFE0A080, 2)
        if note != ""
            RLTextFit(g, note, x + 12 + (tw := Round(RLTextWidth(g, r.title, 13))) + 10, y + 7, w - 290 - tw, 22, 11, 0xFFC9B79C, 0, 8)
        ly := y + 28
        for line in lines
            RLText(g, line, x + 12, ly, w - 170, 16, 11, 0xFFD9C7A8, 0), ly += 16
        bx := x + w - 12, by := y + 8
        loop r.buttons.Length {
            j := r.buttons.Length - A_Index + 1, b := r.buttons[j], bw := Max(70, Round(RLTextWidth(g, b[1], 11)) + 20), bx -= bw
            z := "stp:" i ":" j, RLTZones[z] := [bx, by, bw, 26]
            RLBox(g, bx, by, bw, 26, RLTHz = z ? "hover" : "normal"), RLTextFit(g, b[1], bx + 3, by, bw - 6, 26, 11, RL.ink, 1, 8), bx -= 6
        }
        y += h + 6
    }
    return CCRender(g, y + 10)
}
SUZone(z) {
    p := StrSplit(z, ":"), rows := SURows()
    if p.Length < 2 || !rows.Has(Integer(p[1])) || !rows[Integer(p[1])].buttons.Has(Integer(p[2]))
        return
    act := rows[Integer(p[1])].buttons[Integer(p[2])][2]
    if IsObject(act)
        return act.Call()
    return RLTDoZone(act)
}
