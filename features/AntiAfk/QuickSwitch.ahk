global AAHold := {hook: 0, cb: 0, eat: false, keys: Map(), held: Map(), sent: []}
global AAHoldKeys := ["w", "a", "s", "d", "g", "Up", "Down", "Left", "Right"]
AAOurs(h) {
    pid := 0
    try pid := WinGetPID("ahk_id " h)
    return pid = DllCall("GetCurrentProcessId")
}
AAMain(prev) {
    if prev && !AAOurs(prev)
        return prev
    return (h := AAFrontRoblox()) ? h : prev
}
AAFrontRoblox() {
    for h in WinGetList("ahk_group Roblox")
        try if WinGetMinMax("ahk_id " h) != -1
            return h
    return 0
}
AAFront(h, ms := 700) {
    try WinActivate "ahk_id " h
    t := A_TickCount
    while DllCall("GetForegroundWindow", "ptr") != h {
        if A_TickCount - t > ms
            return false
        Sleep 5
    }
    return true
}
AAInto(jobs, keep := true) {
    if AA.busy || !jobs.Length
        return 0
    AA.busy := true, n := 0, went := Map(), wd := A_WinDelay, kd := A_KeyDelay, kp := A_KeyDuration
    prev := WinExist("A"), main := AAMain(prev), rob := AAFrontRoblox()
    keep := keep && main = rob
    CoordMode("Mouse", "Screen"), MouseGetPos(&mx, &my), SetWinDelay(-1), SetKeyDelay(-1, -1)
    try {
        if STT.on && STT.hwnd {
            DllCall("PostMessage", "ptr", STT.hwnd, "uint", 0x80C1, "ptr", 3, "ptr", 0)
            Sleep 40
        }
        if keep
            AAHoldOn()
        for j in jobs {
            j.ok := false, cur := WinExist("A")
            if went.Count && !went.Has(cur)
                break
            if AAFront(j.h) {
                went[j.h] := 1, n += 1
                Sleep 45
                j.ok := j.fn.Call(j.h)
            }
        }
    } finally {
        MouseGetPos &nx, &ny
        if nx != mx || ny != my
            MouseMove mx, my, 0
        cur := WinExist("A")
        if main && cur != main && (!cur || went.Has(cur) || AAOurs(cur))
            AAFront(main)
        if rob && rob != main && !went.Has(rob)
            for h in went
                DllCall("SetWindowPos", "ptr", h, "ptr", rob, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
        if keep
            AAHoldOff(DllCall("GetForegroundWindow", "ptr") = main)
        SetWinDelay(wd), SetKeyDelay(kd, kp), AA.busy := false
    }
    return n
}
AAHoldOn() {
    SetTimer AAHoldCheck, 0
    AAHoldLoose(), AAHold.sent := []
    AAHold.keys := Map()
    for k in AAHoldKeys {
        phys := GetKeyState(k, "P")
        AAHold.keys[k] := {phys: phys, log: GetKeyState(k)}, AAHold.held[k] := phys
    }
    AAHold.eat := true
    if !AAHold.cb
        AAHold.cb := CallbackCreate(AAHoldHook, "F", 3)
    if !AAHold.hook
        AAHold.hook := DllCall("SetWindowsHookExW", "int", 13, "ptr", AAHold.cb, "ptr", DllCall("GetModuleHandleW", "ptr", 0, "ptr"), "uint", 0, "ptr")
}
AAHoldHook(n, wp, lp) {
    static names := AAHoldNames()
    if n >= 0 && !(NumGet(lp, 8, "uint") & 0x10) && names.Has(vk := NumGet(lp, 0, "uint")) {
        down := wp = 0x100 || wp = 0x104, AAHold.held[names[vk]] := down
        if down && AAHold.eat
            return 1
    }
    return DllCall("CallNextHookEx", "ptr", 0, "int", n, "ptr", wp, "ptr", lp, "ptr")
}
AAHoldNames() {
    m := Map()
    for k in AAHoldKeys
        m[GetKeyVK(k)] := k
    return m
}
AAHoldOff(back) {
    if back
        Sleep 15
    AAHold.eat := false, AAHold.sent := back ? AFHeld(AAHold.keys, AAHold.held, (k) => GetKeyState(k)) : []
    for k in AAHold.sent
        SendEvent "{Blind}{" k " down}"
    AAHold.n := 0
    SetTimer AAHoldCheck, 40
}
AAHoldLoose() {
    for k in AAHold.sent {
        own := AAHold.keys[k].log && !AAHold.keys[k].phys ? AAHold.held["s"] : AAHold.held[k]
        if !own && GetKeyState(k)
            SendEvent "{Blind}{" k " up}"
    }
}
AAHoldCheck() {
    AAHoldLoose()
    if ++AAHold.n < 6
        return
    SetTimer AAHoldCheck, 0
    if AAHold.hook
        DllCall("UnhookWindowsHookEx", "ptr", AAHold.hook), AAHold.hook := 0
}
OnExit((*) => AAHold.hook ? DllCall("UnhookWindowsHookEx", "ptr", AAHold.hook) & 0 : 0)
