; ============================================================================
;  ItemPicture - capture a screen box and keep ONLY the item's name text.
;  The beige card interior is found first, then the dark name text inside it
;  (the count badge at the bottom and anything around the card are dropped).
;  Requires GDI+ to be started by the caller.
; ============================================================================

; Captures x,y,w,h from the screen, trims it to the name text, saves a PNG.
; Returns true on success, false if no card text was found in the box.
SaveItemPicture(x, y, w, h, file) {
    pBmp := CaptureBitmap(x, y, w, h)
    ok := SaveTrimmed(pBmp, file)
    DllCall("gdiplus\GdipDisposeImage", "ptr", pBmp)
    return ok
}

; screen rectangle -> GDI+ bitmap (caller disposes it)
CaptureBitmap(x, y, w, h) {
    hdc := DllCall("GetDC", "ptr", 0, "ptr")
    mdc := DllCall("CreateCompatibleDC", "ptr", hdc, "ptr")
    hbm := DllCall("CreateCompatibleBitmap", "ptr", hdc, "int", w, "int", h, "ptr")
    obm := DllCall("SelectObject", "ptr", mdc, "ptr", hbm, "ptr")
    DllCall("BitBlt", "ptr", mdc, "int", 0, "int", 0, "int", w, "int", h, "ptr", hdc, "int", x, "int", y, "uint", 0x00CC0020)
    DllCall("SelectObject", "ptr", mdc, "ptr", obm)
    DllCall("DeleteDC", "ptr", mdc)
    DllCall("ReleaseDC", "ptr", 0, "ptr", hdc)
    pBmp := 0
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "ptr", hbm, "ptr", 0, "ptr*", &pBmp)
    DllCall("DeleteObject", "ptr", hbm)
    return pBmp
}

; Trims a GDI+ bitmap to the name text and saves it as PNG.
SaveTrimmed(pBmp, file) {
    if !TrimToName(pBmp, &tx, &ty, &tw, &th)
        return false
    pOut := 0
    DllCall("gdiplus\GdipCloneBitmapAreaI", "int", tx, "int", ty, "int", tw, "int", th, "int", 0x26200A, "ptr", pBmp, "ptr*", &pOut)
    clsid := Buffer(16)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    r := DllCall("gdiplus\GdipSaveImageToFile", "ptr", pOut, "wstr", file, "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", pOut)
    return r = 0
}

TrimToName(pBmp, &ox, &oy, &ow, &oh) {
    w := 0, h := 0
    DllCall("gdiplus\GdipGetImageWidth", "ptr", pBmp, "uint*", &w)
    DllCall("gdiplus\GdipGetImageHeight", "ptr", pBmp, "uint*", &h)
    rect := Buffer(16, 0), NumPut("int", 0, "int", 0, "int", w, "int", h, rect)
    bd := Buffer(32, 0)
    DllCall("gdiplus\GdipBitmapLockBits", "ptr", pBmp, "ptr", rect, "uint", 1, "int", 0x26200A, "ptr", bd)
    stride := NumGet(bd, 8, "int"), scan := NumGet(bd, 16, "ptr")
    IsBeige(x, y) {
        c := NumGet(scan, y * stride + x * 4, "uint")
        return Abs(((c >> 16) & 0xFF) - 215) < 26 && Abs(((c >> 8) & 0xFF) - 203) < 26 && Abs((c & 0xFF) - 191) < 26
    }

    ; 1) start from the beige pixel nearest the middle of the box, and
    ; 2) flood-fill it to find the card interior's edges (stops at the frame,
    ;    goes around the letters, never leaks into the count badge).
    ;    Tiny regions (the inside of an "o") are skipped and the next is tried.
    seen := Buffer(w * h, 0), mx := w // 2, my := h // 2, found := false
    loop 8 {
        sx := -1, sy := -1, best := 999999
        loop h {
            y := A_Index - 1
            loop w {
                x := A_Index - 1
                d := (x - mx) ** 2 + (y - my) ** 2
                if d < best && !NumGet(seen, y * w + x, "uchar") && IsBeige(x, y)
                    best := d, sx := x, sy := y
            }
        }
        if sx < 0
            break
        stack := [sy * w + sx]
        NumPut("uchar", 1, seen, sy * w + sx)
        ix0 := sx, ix1 := sx, iy0 := sy, iy1 := sy
        while stack.Length {
            i := stack.Pop(), x := Mod(i, w), y := i // w
            ix0 := Min(ix0, x), ix1 := Max(ix1, x), iy0 := Min(iy0, y), iy1 := Max(iy1, y)
            for d in [[1, 0], [-1, 0], [0, 1], [0, -1]] {
                nx := x + d[1], ny := y + d[2]
                if nx < 0 || ny < 0 || nx >= w || ny >= h
                    continue
                j := ny * w + nx
                if NumGet(seen, j, "uchar") || !IsBeige(nx, ny)
                    continue
                NumPut("uchar", 1, seen, j)
                stack.Push(j)
            }
        }
        if ix1 - ix0 >= 20 && iy1 - iy0 >= 20 {    ; big enough to be the card
            found := true
            break
        }
    }
    ; no whole card in the box = the user boxed just the name: use the box itself
    tight := !found
    if tight
        ix0 := 0, ix1 := w - 1, iy0 := 0, iy1 := h - 1

    ; 2) dark grey text inside it, skipping the bottom where the count badge sits
    yEnd := tight ? iy1 : iy0 + Floor((iy1 - iy0) * 0.78)
    tx0 := 99999, ty0 := 99999, tx1 := -1, ty1 := -1
    yy := iy0
    while yy <= yEnd {
        xx := ix0
        while xx <= ix1 {
            if !tight && yy - iy0 < 10 && (xx - ix0 < 10 || ix1 - xx < 10) {   ; skip corner ornaments
                xx++
                continue
            }
            c := NumGet(scan, yy * stride + xx * 4, "uint")
            r := (c >> 16) & 0xFF, g := (c >> 8) & 0xFF, b := c & 0xFF
            if (r + g + b) / 3 < 150 && Max(r, g, b) - Min(r, g, b) < 45
                tx0 := Min(tx0, xx), tx1 := Max(tx1, xx), ty0 := Min(ty0, yy), ty1 := Max(ty1, yy)
            xx++
        }
        yy++
    }
    DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", pBmp, "ptr", bd)
    if tx1 < 0
        return false
    ox := Max(ix0, tx0 - 1), oy := Max(iy0, ty0 - 1)
    ow := Min(ix1, tx1 + 1) - ox + 1, oh := Min(iy1, ty1 + 1) - oy + 1
    return ow >= 16 && oh >= 8          ; a real name is at least a few letters wide
}
