global OPPacks := ["ROGUE LINEAGE", "ASSISTANT"]

OPKnown(look) {
    for p in OPPacks
        if p = look
            return p
    return "ROGUE LINEAGE"
}
OPSize(pack) => pack = "ASSISTANT" ? {w: 340, h: 96} : {w: 48, h: 48}
OPDefault(pack, l, t, r, b) {
    s := OPSize(pack)
    if pack = "ASSISTANT"
        return {x: l + (r - l - s.w) // 2, y: t - s.h // 6}
    return {x: r - 56, y: b - 56}
}
OPMenuAt(pack, x, y, w, h, mw, mh, l, t, r, b) {
    pad := pack = "ASSISTANT" ? h // 6 : 0
    mx := x + w // 2 - mw // 2, my := y + h - pad + 4
    if my + mh > b
        my := y + pad - mh - 6
    if my < t
        my := t
    return {x: Max(l, Min(mx, r - mw)), y: Max(t, Min(my, b - mh))}
}
OPPulse(ms) => 0.5 - 0.5 * Cos(Mod(ms, 2400) / 2400 * 6.2831853)
OPSkullY(ms) => Round(2 * Sin(Mod(ms, 1600) / 1600 * 6.2831853))
