global RLTRunList := []

RLTRun(name, fn, ms, need, last := false) => RLTRunList.Push({name: name, need: need, on: false, flip: RLTRunTimer.Bind(RLTP(fn).Bind(), ms, last)})
RLTRunTimer(fn, ms, last, on) {
    SetTimer fn, on ? ms : 0
    if !on && last
        SetTimer fn, -1
}
RLTRunKeys(name, hi, keys, fn, need, opt := "") {
    for k in keys {
        RLTRunKeysHI(k, hi)
        Hotkey k, SubStr(k, 1, 1) = "~" ? RLTRunKeyFn.Bind(hi, fn) : fn, "Off " opt
        RLTRunKeysHI("", "")
    }
    RLTRunList.Push({name: name, need: need, on: false, flip: RLTRunKeysFlip.Bind(hi, keys)})
}
RLTRunKeysHI(k, hi) => k = "" ? HotIf() : SubStr(k, 1, 1) = "~" ? HotIfWinActive("ahk_group Roblox") : HotIf(hi)
RLTRunKeyFn(hi, fn, hk) => hi.Call(hk) ? fn.Call(hk) : 0
RLTRunKeysFlip(hi, keys, on) {
    for k in keys
        RLTRunKeysHI(k, hi), Hotkey(k, on ? "On" : "Off"), RLTRunKeysHI("", "")
}
RLTRunSync() {
    for r in RLTRunList {
        want := r.need.Call() ? true : false
        if want != r.on
            r.on := want, r.flip.Call(want)
    }
}
RLTRunsOn() {
    out := []
    for r in RLTRunList
        if r.on
            out.Push(r.name)
    return out
}
