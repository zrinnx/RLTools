global RBNo := Map("Escape", "Esc is Roblox's menu and your way out", "Enter", "Enter sends chat and closes boxes", "NumpadEnter", "Enter sends chat and closes boxes"
    , "/", "/ opens the chat", "LButton", "the left mouse button stays yours", "RButton", "the right mouse button stays yours"
    , "LWin", "the Windows key is your way out of the game", "RWin", "the Windows key is your way out of the game")
global RBMost := 24

RBParse(text) {
    out := []
    for part in StrSplit(text, "|") {
        if (i := InStr(part, ">", , 2)) < 2
            continue
        from := SubStr(part, 1, i - 1), to := SubStr(part, i + 1)
        if from = "" || to = "" || RBNo.Has(from) || RBMouse(to) || to = "LWin" || to = "RWin" || RBFind(out, from)
            continue
        out.Push({from: from, to: to})
    }
    return out
}
RBText(list) {
    s := ""
    for r in list
        s .= (s = "" ? "" : "|") r.from ">" r.to
    return s
}
RBFind(list, from) {
    for i, r in list
        if r.from = from
            return i
    return 0
}
RBMouse(k) => k ~= "i)^(LButton|RButton|MButton|XButton1|XButton2|WheelUp|WheelDown|WheelLeft|WheelRight)$"
RBWhy(from, to, list, taken) {
    if from = "" || to = ""
        return "Pick both keys."
    if RBNo.Has(from)
        return "That key can't be rebound: " RBNo[from] "."
    if from = to
        return "That's the same key."
    if RBMouse(to)
        return "Rebinds give keyboard keys, not mouse buttons."
    if to = "LWin" || to = "RWin"
        return "A rebind can't press the Windows key."
    if taken.Has(from)
        return RBName(from) " is RLTools' key for " taken[from] ". Give that another key first."
    if !RBFind(list, from) && list.Length >= RBMost
        return "At most " RBMost " rebinds."
    return ""
}
RBPut(list, from, to) {
    out := [], put := false
    for r in list
        if r.from = from
            out.Push({from: from, to: to}), put := true
        else out.Push(r)
    if !put
        out.Push({from: from, to: to})
    return out
}
RBDrop(list, from) {
    out := []
    for r in list
        if r.from != from
            out.Push(r)
    return out
}
RBName(k) {
    static names := Map("LAlt", "LEFT ALT", "RAlt", "RIGHT ALT", "LControl", "LEFT CTRL", "RControl", "RIGHT CTRL", "LShift", "LEFT SHIFT"
        , "RShift", "RIGHT SHIFT", "XButton1", "MOUSE 4", "XButton2", "MOUSE 5", "MButton", "MIDDLE CLICK", "CapsLock", "CAPS LOCK")
    return names.Has(k) ? names[k] : StrUpper(k)
}
