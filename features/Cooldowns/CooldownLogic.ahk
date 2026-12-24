
CDSnapTrigger(sel) => IsObject(sel) && sel.hasSnap ? true : false

CDCanStart(endTick, now) => endTick <= now

global CDDrinkMs := 1500

CDPotionNew() => {pending: false, start: 0, slot: 0}

CDPotionClick(st, now, isPotion, slot, onHotbar, cooling) {
    if st.pending || cooling || !isPotion || onHotbar || !slot
        return false
    st.pending := true, st.start := now, st.slot := slot
    return true
}

CDPotionSelection(st, slot) {
    if !st.pending || slot = st.slot || slot = "" || slot = 0
        return false
    CDPotionCancel(st)
    return true
}

CDPotionKey(st) {
    if !st.pending
        return false
    CDPotionCancel(st)
    return true
}

CDPotionTick(st, now) {
    if !st.pending || now - st.start < CDDrinkMs
        return false
    CDPotionCancel(st)
    return true
}

CDPotionCancel(st) {
    st.pending := false, st.start := 0, st.slot := 0
}

CDPressEdge(cs, down) {
    was := cs.down, cs.down := down ? true : false
    return cs.down && !was
}

CDShade(c, part, cool) {
    Ch(v) {
        v := part = "P" ? v + (255 - v) * 0.45 : part = "B" ? v * 0.3 : v
        return Round(v * (cool ? part = "B" ? 0.7 : 0.5 : 1))
    }
    return 0xFF000000 | Ch(c >> 16 & 255) << 16 | Ch(c >> 8 & 255) << 8 | Ch(c & 255)
}
