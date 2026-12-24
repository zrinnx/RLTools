global PFOn := IniRead(RLTINI, "Performance", "On", 0) = 1
PFGet() => PFOn ? 1 : 0
PFParts() => [["Animated", ANGet, ANSet, 0], ["HotbarSpeed", BLGetSpeed, BLSetSpeed, 0], ["FadeSpeed", RLTGetFade, RLTSetFade, 0]
    , ["ShowInRecordings", BLGetRec, BLSetRec, 0]]
PFSet(n) {
    global PFOn
    if (on := Mod(n, 2) = 1) = PFOn
        return
    for p in PFParts()
        if on
            IniWrite(p[2].Call() + 0, RLTINI, "Performance", p[1]), p[3].Call(p[4])
        else
            p[3].Call(IniRead(RLTINI, "Performance", p[1], p[2].Call()) + 0)
    PFOn := on, IniWrite(on ? 1 : 0, RLTINI, "Performance", "On")
}
