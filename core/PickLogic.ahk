
RLTPickRect(sx, sy, cx, cy) => {x: Min(sx, cx), y: Min(sy, cy), w: Abs(cx - sx) + 1, h: Abs(cy - sy) + 1}

RLTPickBigEnough(r) => r.w >= 6 && r.h >= 6

RLTPickXY(lp) {
    x := lp & 0xFFFF, y := (lp >> 16) & 0xFFFF
    return {x: x >= 0x8000 ? x - 0x10000 : x, y: y >= 0x8000 ? y - 0x10000 : y}
}
