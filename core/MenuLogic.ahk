global MNPages := [["YOU"], ["ACCOUNTS", "ACCOUNTS", "Every account you play, and the one you're on."], ["DASH", "DASHBOARD", "Your open accounts as tiles, over the game."], ["BANK", "BANK", "What's banked on which account."], ["BUILDS", "BUILDS", "Plan a whole character."], ["LISTS", "CHECKLISTS", "Edicts, classes, builds and your own."], ["DEATHS", "DEATH LOG", "Every death, as a short clip."], ["TRACKING", "TRACKING", "Your kills, checklists and deaths."], ["PRESETS", "PRESETS", "Save whole setups and switch between them."]
    , ["IN GAME"], ["COMBAT", "GENERAL", "Things that help while you play."], ["CRAFTING", "CRAFTING", "Potions, weapons and training for your subclass."]
    , ["GUI", "OVERLAYS", "Your own look over the game's bars."], ["EXTERNAL", "MACROS", "Your own macros, and recording new ones."]
    , ["RLTOOLS"], ["SETTINGS", "SETTINGS", "Keys, options, sync and updates."], ["KEYS", "HOTKEYS & REBINDS", "Every key on a keyboard: RLTools' keys and your rebinds, and what's free."], ["SETUP", "SETUP", "Show RLTools your game, once."], ["CLIPS", "CLIPS", "Your own short clips, with a hotkey."]]
global MNBasicRows := ["ManaOverlay", "Rebinds", "AutoClicker", "GateAutofill"], MNBasicPages := ["COMBAT", "GUI", "SETTINGS", "KEYS", "SETUP"]
MNRowShows(key, basics, on) => !basics || on || MNIn(MNBasicRows, key)
MNPageShows(key, basics) => !basics || MNIn(MNBasicPages, key)
MNIn(list, x) {
    for y in list
        if y = x
            return true
    return false
}
MNSide(basics) {
    out := [], head := ""
    for p in MNPages
        if p.Length = 1
            head := p
        else if MNPageShows(p[1], basics)
            (head != "" ? (out.Push(head), head := "") : 0), out.Push(p)
    return out
}
global EDPW := 420, EDPH := 185, EDTab := 34, EDLap := 3

MNTab(saved) {
    for p in MNPages
        if p.Length > 1 && p[1] = saved
            return p[1]
    return "COMBAT"
}
MNPage(key) {
    for p in MNPages
        if p.Length > 1 && p[1] = key
            return p
    return ["", "", ""]
}
MNHit(query, text) {
    any := false
    for word in StrSplit(Trim(query), " ")
        if word != "" {
            if !InStr(text, word)
                return false
            any := true
        }
    return any
}
MNSection(marks, sc, most) {
    if !marks.Length
        return ""
    if most > 0 && sc >= most
        return marks[marks.Length].name
    now := marks[1].name
    for m in marks
        if m.y <= sc + 24
            now := m.name
    return now
}

EDSnap(x, y, w, h, l, t, r, b, least := -99999) {
    best := "", most := 6
    for e in [["L", x - l], ["R", r - x - w], ["T", y - t], ["B", b - y - h]]
        if e[2] < most && e[2] >= least
            best := e[1], most := e[2]
    return best
}
EDNear(x, y, l, t, r, b, cur) {
    best := ""
    for e in [["L", x - l], ["R", r - x], ["T", y - t], ["B", b - y]] {
        d := e[2] - (e[1] = cur ? 40 : 0)
        if best = "" || d < best[2]
            best := [e[1], d]
    }
    return best[1]
}
EDFit(side, x, y, l, t, r, b) {
    lap := EDTab - EDLap
    if side = "L" || side = "R" {
        top := Max(t, Min(b - EDPH, y - EDPH // 2))
        return {win: [side = "L" ? l : r - EDPW - lap, top, EDPW + lap, EDPH], tab: [side = "L" ? EDPW - EDLap : 0, 0, EDTab, EDPH], body: [side = "L" ? 0 : lap, 0, EDPW, EDPH]}
    }
    lft := Max(l, Min(r - EDPW, x - EDPW // 2)), tx := Max(0, Min(EDPW - EDPH, x - EDPH // 2 - lft))
    return {win: [lft, side = "T" ? t : b - EDPH - lap, EDPW, EDPH + lap], tab: [tx, side = "T" ? EDPH - EDLap : 0, EDPH, EDTab], body: [0, side = "T" ? 0 : lap, EDPW, EDPH]}
}
EDWhere(saved) => RegExMatch(saved, "^(-?\d+),(-?\d+),([LRTB])$", &m) ? {x: Integer(m[1]), y: Integer(m[2]), side: m[3]} : ""
