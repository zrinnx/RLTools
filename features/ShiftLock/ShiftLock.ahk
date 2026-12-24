SLState(mana, reg, snap) {
    inR(r) => IsObject(r) && mana >= r[1] && mana <= r[2]
    return {on: mana < 0 || inR(reg) || inR(snap), snap: mana >= 0 && inR(snap)}
}
SLText(secs) => secs <= 0 ? "" : secs >= 60 ? Ceil(secs / 60) "m" : secs >= 10 ? Ceil(secs) "" : Format("{:.1f}", secs)
