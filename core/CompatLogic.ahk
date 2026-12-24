CCJudge(i) {
    out := []
    Add(label, text, warn := false) => out.Push({label: label, text: text, warn: warn})
    Add("WINDOWS", (i.build >= 22000 ? "Windows 11" : "Windows 10") " (build " i.build ")"
        . (i.build < 18362 ? ". The dashboard's live windows need Windows 10 version 1903 or newer: Windows Update." : ""), i.build < 18362)
    for n, m in i.mons
        Add(i.mons.Length = 1 ? "MONITOR" : "MONITOR " n, m.w "x" m.h ", Windows scaling " Round(m.dpi / 96 * 100) "%, RLTools' panels x" CCScale(m.w, m.h)
            . (i.roblox.found && i.roblox.mon = n ? "  (Roblox is here)" : ""))
    r := i.roblox
    if !r.found
        Add("ROBLOX", "Not open. Open Rogue Lineage and look again.")
    else if r.min
        Add("ROBLOX", "Minimized. Bring it back and look again.")
    else
        Add("ROBLOX", r.w "x" r.h (r.full ? ", full screen" : ", in a window")
            . (r.w < 800 || r.h < 600 ? ". Small: what RLTools reads off the screen (hotbar, bars, the inventory) may be missed. A bigger window works best." : ""), r.w < 800 || r.h < 600)
    Add("ACCOUNT MANAGER", i.ram = "running" ? "Connected and running." : i.ram = "on" ? "Connected, not running. ACCOUNTS starts it when needed." : "Not connected. Only needed for several accounts.")
    Add("SYNC", i.sync = "" ? "Off. Only needed with two computers." : i.sync)
    Add("RLTOOLS", i.progs " program" (i.progs = 1 ? "" : "s") " running (RLTools and the small programs of the features that are on).")
    return out
}
CCScale(w, h) => (k := Min(h / 1080, w / 1080)) < 1.2 ? 1 : RegExReplace(Round(Min(3, k), 2), "\.?0+$")
