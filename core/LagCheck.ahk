; ============================================================================
;  LagCheck - what keeps RLTools busy (2026-12-10: scrolling and Subclass Automation's box setup felt laggy on the user's PC).
;  Tray > "Lag check (60 s)" restarts RLTools with [RLTools] LagCheck=1. Then every timer and message handler registered
;  through RLTP() (all of RLTools' own SetTimer / OnMessage) is timed, and a 10 ms probe counts how often RLTools was busy.
;  After 60 s it writes lag-report.txt (RLTools' folder), opens it, and the next start is normal again.
;  Off (always, but for the check): RLTP(fn) gives fn itself back, so nothing changes.
; ============================================================================

RLTP(fn) {
    static wrapped := Map()
    if !RLTLagOn || !IsObject(fn)
        return fn
    if wrapped.Has(fn)
        return wrapped[fn]
    name := "?"
    try name := fn.Name
    return wrapped[fn] := RLTLagWrap.Bind(fn, name)
}

RLTLagWrap(fn, name, args*) {
    t := RLTLagNow()
    try
        return fn(args*)
    finally
        RLTLagAdd(name, RLTLagNow() - t)
}

RLTLagNow() {
    static f := 0
    if !f
        DllCall("QueryPerformanceFrequency", "int64*", &f)
    DllCall("QueryPerformanceCounter", "int64*", &c := 0)
    return c * 1000 / f
}

global RLTLagStats := Map(), RLTLagProbe := {last: 0, n: 0, over30: 0, over60: 0, over120: 0, max: 0, start: 0}
RLTLagAdd(name, ms) {
    if !RLTLagStats.Has(name)
        RLTLagStats[name] := {n: 0, total: 0, max: 0, over30: 0}
    s := RLTLagStats[name]
    s.n += 1, s.total += ms, s.max := Max(s.max, ms), s.over30 += ms > 30
}

RLTLagStart() {
    if !RLTLagOn
        return
    IniDelete RLTINI, "RLTools", "LagCheck"           ; (the next start is normal)
    RLTLagProbe.start := RLTLagProbe.last := RLTLagNow()
    SetTimer RLTLagTick, 10
    SetTimer RLTLagReport, -60000
    TrayTip "Lag check running for 60 s. Use RLTools as usual (scroll, set up boxes, play).", "RLTools"
}

; a 10 ms timer: a longer gap = RLTools was busy (or Windows' timer was slow)
RLTLagTick() {
    p := RLTLagProbe, now := RLTLagNow(), gap := now - p.last, p.last := now, p.n += 1
    p.over30 += gap > 30, p.over60 += gap > 60, p.over120 += gap > 120, p.max := Max(p.max, gap)
}

RLTLagReport() {
    SetTimer RLTLagTick, 0
    p := RLTLagProbe, secs := Round((RLTLagNow() - p.start) / 1000)
    rows := []
    for name, s in RLTLagStats
        rows.Push({name: name, s: s})
    loop rows.Length - 1 {                            ; most total time first
        i := A_Index
        loop rows.Length - i
            if rows[A_Index].s.total < rows[A_Index + 1].s.total
                t := rows[A_Index], rows[A_Index] := rows[A_Index + 1], rows[A_Index + 1] := t
    }
    out := "RLTools " RLTVersion " lag check, " secs " s, " A_OSVersion "`r`n"
    out .= "Busy (a 10 ms check came late): " p.over30 " times over 30 ms, " p.over60 " over 60 ms, " p.over120
        . " over 120 ms; longest " Round(p.max) " ms (" p.n " checks)`r`n`r`n"
    out .= Format("{:-28} {:7} {:10} {:8} {:8} {:7}`r`n", "what", "runs", "total ms", "avg ms", "max ms", ">30ms")
    for r in rows
        out .= Format("{:-28} {:7} {:10} {:8} {:8} {:7}`r`n", SubStr(r.name, 1, 28), r.s.n, Round(r.s.total)
            , Round(r.s.total / r.s.n, 1), Round(r.s.max), r.s.over30)
    out .= "`r`n" RLTLagWindowCopy() "`r`n"
    f := A_ScriptDir "\lag-report.txt"
    try FileDelete f
    FileAppend out, f, "UTF-8"
    try Run 'notepad.exe "' f '"'
}

RLTLagBegin() {
    IniWrite 1, RLTINI, "RLTools", "LagCheck"
    Reload
}

; For "show the live recolours in recordings" (user, 2026-12-10): can RLTools copy only the Roblox window? Such a copy never
; holds our own windows, so the recolours could then stay visible to recorders. Times 5 copies (PrintWindow, full content) and
; saves the last as window-copy-test.png beside the report: if it shows the game (not black) without our overlays, it works.
RLTLagWindowCopy() {
    if !(hwnd := WinExist("ahk_group Roblox"))
        return "Window copy test: Roblox wasn't open."
    try WinGetClientPos , , &w, &h, hwnd
    catch
        return "Window copy test: no window size."
    if w < 50 || h < 50
        return "Window copy test: Roblox was minimised."
    hdc := DllCall("GetDC", "ptr", 0, "ptr"), mdc := DllCall("CreateCompatibleDC", "ptr", hdc, "ptr")
    hbm := DllCall("CreateCompatibleBitmap", "ptr", hdc, "int", w, "int", h, "ptr"), obm := DllCall("SelectObject", "ptr", mdc, "ptr", hbm, "ptr")
    times := "", ok := 0
    loop 5 {
        t := RLTLagNow()
        ok := DllCall("PrintWindow", "ptr", hwnd, "ptr", mdc, "uint", 3)      ; PW_CLIENTONLY | PW_RENDERFULLCONTENT
        times .= (times = "" ? "" : ", ") Round(RLTLagNow() - t) " ms"
    }
    DllCall("SelectObject", "ptr", mdc, "ptr", obm)
    bmp := 0, clsid := Buffer(16), f := A_ScriptDir "\window-copy-test.png"
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "ptr", hbm, "ptr", 0, "ptr*", &bmp)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    try FileDelete f
    saved := bmp && !DllCall("gdiplus\GdipSaveImageToFile", "ptr", bmp, "wstr", f, "ptr", clsid, "ptr", 0)
    if bmp
        DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    DllCall("DeleteObject", "ptr", hbm), DllCall("DeleteDC", "ptr", mdc), DllCall("ReleaseDC", "ptr", 0, "ptr", hdc)
    return "Window copy test (" w "x" h "): " (ok ? "copied" : "FAILED") ", " times (saved ? "; saved window-copy-test.png" : "")
}
