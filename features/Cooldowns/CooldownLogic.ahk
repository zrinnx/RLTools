; ============================================================================
;  CooldownLogic - when a cooldown starts. Pure logic, tested by tests\test_cooldowns.ahk.
;    CDSnapTrigger(sel)        a right click starts the global snap cooldown? sel = SWSelected() (or "")
;    CDCanStart(endTick, now)  ready to start (not still cooling)?
;  Potion drinking (user, 2026-11-29): st := CDPotionNew(), then feed it events. Only a finished drink counts.
;    CDPotionClick(st, now, isPotion, slot, onHotbar, cooling)  a left click; true = a drink started
;    CDPotionSelection(st, slot)   the selected slot now (0 = none); true = the drink was cancelled
;    CDPotionKey(st)               a hotbar key was pressed; true = the drink was cancelled
;    CDPotionTick(st, now)         true once, when 1.5 s of drinking finished: start the potion cooldown
;    CDPressEdge(cs, down)         the left button's state, polled; true once per press (when it goes down)
; ============================================================================

; snap = right click (docs/GAME-HUD.md); only a taught spell that has a snap range
CDSnapTrigger(sel) => IsObject(sel) && sel.hasSnap ? true : false

CDCanStart(endTick, now) => endTick <= now

global CDDrinkMs := 1500                             ; the interruption window (user, 2026-11-29)

CDPotionNew() => {pending: false, start: 0, slot: 0}

; a click drinks only if a potion was ALREADY the selected item (selecting it isn't drinking), the click isn't on
; the hotbar (that click is a selection), and no drink or potion cooldown is already running (no doubles)
CDPotionClick(st, now, isPotion, slot, onHotbar, cooling) {
    if st.pending || cooling || !isPotion || onHotbar || !slot
        return false
    st.pending := true, st.start := now, st.slot := slot
    return true
}

; another item got selected = the potion was put away. "Nothing selected" doesn't count: a hotbar slot can stop
; reading as cream for a moment while drinking (user, test run 9: hotbar potions never started); a hotbar key
; (CDPotionKey) or a click on the hotbar (CDPotionClicked) still cancels.
CDPotionSelection(st, slot) {
    if !st.pending || slot = st.slot || slot = "" || slot = 0
        return false
    CDPotionCancel(st)
    return true
}

; any hotbar key: another slot, or the same key again (that puts the potion away)
CDPotionKey(st) {
    if !st.pending
        return false
    CDPotionCancel(st)
    return true
}

CDPotionTick(st, now) {
    if !st.pending || now - st.start < CDDrinkMs
        return false
    CDPotionCancel(st)                               ; done: clear it, the caller starts the cooldown
    return true
}

CDPotionCancel(st) {
    st.pending := false, st.start := 0, st.slot := 0
}

; no LButton hotkey for this: next to the teach box's *LButton hotkey it locked the mouse (2026-11-30)
CDPressEdge(cs, down) {
    was := cs.down, cs.down := down ? true : false
    return cs.down && !was
}

; a medallion cell in the General Overlay frame's colour (ARGB): C = the ring, P = the lighter ring, B = the centre.
; Cooling dims them all; the dark rim and the icon keep their own colours.
CDShade(c, part, cool) {
    Ch(v) {
        v := part = "P" ? v + (255 - v) * 0.45 : part = "B" ? v * 0.3 : v
        return Round(v * (cool ? part = "B" ? 0.7 : 0.5 : 1))
    }
    return 0xFF000000 | Ch(c >> 16 & 255) << 16 | Ch(c >> 8 & 255) << 8 | Ch(c & 255)
}
