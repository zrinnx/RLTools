
global MLHead := "; A macro recorded with RLTools (MACROS > RECORD). Keep it in RLTools' features\External\macros folder.`r`n"
    . "; Its settings are in RLTools: MACROS > MORE > SETTINGS. The steps are below, one a line, and can be changed by hand.`r`n"
    . "#Requires AutoHotkey v2.0`r`n#SingleInstance Force`r`n#Include *i %A_ScriptDir%\..\..\CreateMacro\MacroPlay.ahk`r`n"
    . 'if !IsSet(MPLoaded)`r`n    MsgBox "This macro needs RLTools: use MACROS > ADD MACRO > MOVE INTO RLTOOLS."`r`n`r`n'
global MLKeys := ["camera", "clicks", "wasd", "ping", "repeat", "align", "note", "size", "turn", "anykey", "zoom", "move"]

MLIs(text) => SubStr(text, 1, 120) ~= "^\x{FEFF}?; A macro recorded with RLTools"
MLClean(s) => StrReplace(StrReplace(StrReplace(s, "*/", "* /"), "`r"), "`n", " ")

MLBuild(set, events, pics := "", shot := "") {
    s := MLHead "/*RLTMACRO`r`n"
    for k in MLKeys
        s .= k "=" MLClean(set.Has(k) ? set[k] "" : "") "`r`n"
    return s "[events]`r`n" MLLines(events) "[pics]`r`n" MLLines(pics) "[shot]`r`n" MLLines(shot) "*/`r`n"
}
MLLines(s) => (s := Trim(StrReplace(s, "`r"), "`n")) = "" ? "" : StrReplace(s, "`n", "`r`n") "`r`n"

MLParse(text) {
    if !(p := InStr(text, "/*RLTMACRO"))
        return ""
    body := StrReplace(SubStr(text, p), "`r"), ev := InStr(body, "`n[events]`n"), pc := InStr(body, "`n[pics]`n"), sh := InStr(body, "`n[shot]`n")
    if !ev || !pc || !sh
        return ""
    out := {set: Map("camera", "recorded", "clicks", 1, "wasd", 1, "ping", 100, "repeat", 1, "align", 0, "note", "", "size", "", "turn", 100, "anykey", 0, "zoom", 0, "move", 1)
        , events: [], pics: Map(), shot: ""}
    loop parse SubStr(body, 1, ev), "`n"
        if RegExMatch(A_LoopField, "^(\w+)=(.*)$", &m)
            out.set[m[1]] := m[2]
    out.set["zoom"] := Min(20, MLInt(out.set["zoom"], 0))
    for k in ["clicks", "wasd", "align", "anykey", "move"]
        out.set[k] := out.set[k] = 1 ? 1 : 0
    out.set["ping"] := MLInt(out.set["ping"], 100), out.set["repeat"] := MLInt(out.set["repeat"], 1), out.set["turn"] := MLTurn(out.set["turn"])
    loop parse SubStr(body, ev + 10, pc - ev - 9), "`n" {
        f := StrSplit(Trim(A_LoopField), " ")
        if f.Length < 2 || !IsNumber(f[1]) || SubStr(f[1], 1, 1) = "-"
            continue
        out.events.Push({dt: f[1] + 0, c: f[2], a: f.Length > 2 ? f[3] : "", b: f.Length > 3 ? f[4] : "", d: f.Length > 4 ? f[5] : ""})
    }
    loop parse SubStr(body, pc + 8, sh - pc - 7), "`n" {
        f := StrSplit(Trim(A_LoopField), " ")
        if f.Length = 6
            out.pics[f[1]] := {x: f[2] + 0, y: f[3] + 0, w: f[4] + 0, h: f[5] + 0, b64: f[6]}
    }
    out.shot := Trim(StrReplace(StrSplit(SubStr(body, sh + 8), "*/")[1], "`n"))
    return out
}
MLInt(v, def) => IsInteger(v) && v >= 0 ? Integer(v) : def
MLTurn(v) => IsNumber(v := Trim(v "", " %")) && v > 0 ? Max(10, Min(500, Round(v))) : 100
MLTurned(dx, dy, turn, rest) {
    x := dx * turn / 100 + rest[1], y := dy * turn / 100 + rest[2], out := [Round(x), Round(y)]
    rest[1] := x - out[1], rest[2] := y - out[2]
    return out
}

MLSetText(text, key, value) {
    ev := InStr(text, "`n[events]"), p := InStr(text, "/*RLTMACRO")
    if !ev || !p
        return text
    head := SubStr(text, p, ev - p), line := key "=" MLClean(value "")
    if RegExMatch(head, "m)^" key "=[^\r\n]*", &m)
        head := SubStr(head, 1, m.Pos - 1) line SubStr(head, m.Pos + m.Len)
    else
        head := RTrim(head, "`r`n") "`r`n" line "`r"
    return SubStr(text, 1, p - 1) head SubStr(text, ev)
}
MLSetShot(text, shot) {
    if !(p := InStr(text, "`n[shot]")) || !(e := InStr(text, "*/", , p))
        return text
    return SubStr(text, 1, p) "[shot]`r`n" MLLines(shot) SubStr(text, e)
}
MLSetSteps(text, events, pics := "") {
    ev := InStr(text, "`n[events]"), sh := InStr(text, "`n[shot]")
    return ev && sh ? SubStr(text, 1, ev) "[events]`r`n" MLLines(events) "[pics]`r`n" MLLines(pics) SubStr(text, sh + 1) : text
}

MLPlan(events, set) {
    camera := set["camera"], clicks := set["clicks"], ping := set["ping"]
    turns := Map(), open := 0
    for i, e in events {
        if e.c = "press" && e.a = "R"
            open := i
        else if e.c = "look" && open
            turns[open] := 1
        else if e.c = "release" && e.a = "R"
            open := 0
    }
    out := [], t := 0.0, add := 0, held := Map(), did := false, freeAt := 0.0, turnR := false
    for i, e in events {
        t += e.dt
        if e.c = "press" && e.a = "R"
            turnR := turns.Has(i)
        keep := true
        switch e.c {
            case "look", "lock": keep := camera != "off"
            case "press", "release": keep := e.a = "R" && turnR ? camera != "off" : clicks
            case "wheel", "at": keep := clicks
        }
        if !keep
            continue
        if (e.c = "down" || e.c = "press") && !held.Count {
            if did && t - freeAt >= 150
                add += ping
        }
        if e.c = "down" || e.c = "press"
            held[e.a] := 1, did := true
        else if e.c = "up" || e.c = "release" {
            if held.Has(e.a)
                held.Delete(e.a)
            if !held.Count
                freeAt := t
        }
        out.Push({t: t + add, c: e.c, a: e.a, b: e.b, d: e.d})
    }
    return out
}

MLPinned() {
    static r := Buffer(16)
    return DllCall("GetClipCursor", "ptr", r) && NumGet(r, 8, "int") - NumGet(r, 0, "int") <= 2 && NumGet(r, 12, "int") - NumGet(r, 4, "int") <= 2
}
MLLocked(rx, ry, cx, cy, ox, oy, was) {
    if Abs(ox) > 90 || Abs(oy) > 90
        return false
    if Abs(rx) + Abs(ry) < 6
        return was
    return Abs(cx) + Abs(cy) <= 0.5 * (Abs(rx) + Abs(ry))
}

MLDefaults(events) {
    look := false, walk := false
    for e in events {
        if e.c = "look"
            look := true
        else if e.c = "down" && (e.a = "sc011" || e.a = "sc01E" || e.a = "sc01F" || e.a = "sc020")
            walk := true
    }
    return Map("camera", walk ? "locked" : look ? "recorded" : "off", "clicks", 1, "wasd", 1, "ping", walk ? 0 : 100, "repeat", 1, "turn", 100
        , "align", walk || look ? 1 : 0, "note", "", "anykey", 0, "zoom", 0, "move", 1)
}
MLZoom(n) {
    out := []
    if n
        loop 30
            out.Push([30, 120])
    loop n
        out.Push([A_Index = 1 ? 600 : 300, -120])
    return out
}
MLLength(events) {
    t := 0.0
    for e in events
        t += e.dt
    return t
}
MLTime(ms) => Format("{}:{:02}", (s := Integer(ms / 1000)) // 60, Mod(s, 60))

MLKeyDown(key, state) {
    if key = ""
        return false
    mods := "", k := key
    while StrLen(k) > 1 && InStr("^!+#~*$", SubStr(k, 1, 1))
        mods .= SubStr(k, 1, 1), k := SubStr(k, 2)
    for m in [["^", "Ctrl"], ["!", "Alt"], ["+", "Shift"]]
        if InStr(mods, m[1]) && !state.Call(m[2])
            return false
    return state.Call(k) ? true : false
}
MLBareKey(key) => StrLen(key) > 1 ? RegExReplace(key, "^[\^!+#~*$]+(?=.)") : key

MLPicMatch(a, b, tol := 24) {
    if a.w != b.w || a.h != b.h || !(n := a.w * a.h)
        return 0
    hit := 0
    loop n {
        c := NumGet(a.buf, (A_Index - 1) * 4, "uint"), d := NumGet(b.buf, (A_Index - 1) * 4, "uint")
        hit += Abs((c & 255) - (d & 255)) <= tol && Abs((c >> 8 & 255) - (d >> 8 & 255)) <= tol && Abs((c >> 16 & 255) - (d >> 16 & 255)) <= tol
    }
    return hit / n
}

MLB64(buf, n := "") {
    n := n = "" ? buf.Size : n, len := 0
    DllCall("crypt32\CryptBinaryToStringW", "ptr", buf, "uint", n, "uint", 0x40000001, "ptr", 0, "uint*", &len)
    out := Buffer(len * 2)
    DllCall("crypt32\CryptBinaryToStringW", "ptr", buf, "uint", n, "uint", 0x40000001, "ptr", out, "uint*", &len)
    return StrGet(out, "UTF-16")
}
MLUnB64(s) {
    n := 0
    if !DllCall("crypt32\CryptStringToBinaryW", "wstr", s, "uint", 0, "uint", 1, "ptr", 0, "uint*", &n, "ptr", 0, "ptr", 0) || !n
        return ""
    buf := Buffer(n)
    DllCall("crypt32\CryptStringToBinaryW", "wstr", s, "uint", 0, "uint", 1, "ptr", buf, "uint*", &n, "ptr", 0, "ptr", 0)
    return buf
}
MLPack(px) {
    out := Buffer(px.w * px.h * 3)
    loop px.w * px.h
        c := NumGet(px.buf, (A_Index - 1) * 4, "uint")
        , NumPut("uchar", c & 255, "uchar", c >> 8 & 255, "uchar", c >> 16 & 255, out, (A_Index - 1) * 3)
    return out
}
MLUnpack(buf, w, h) {
    if !IsObject(buf) || buf.Size < w * h * 3
        return ""
    out := Buffer(w * h * 4)
    loop w * h
        o := (A_Index - 1) * 3
        , NumPut("uint", NumGet(buf, o, "uchar") | NumGet(buf, o + 1, "uchar") << 8 | NumGet(buf, o + 2, "uchar") << 16, out, (A_Index - 1) * 4)
    return {w: w, h: h, buf: out}
}
MLFold(s) {
    out := ""
    loop Ceil(StrLen(s) / 8000)
        out .= SubStr(s, (A_Index - 1) * 8000 + 1, 8000) "`n"
    return out
}
