#Include %A_LineFile%\..\OBLogic.ahk
#Include %A_LineFile%\..\OBDraw.ahk

global OBMode := IniRead(RLTINI, "ManaOverlay", "Mode", "basic")
global OBLayers := OBLoad()
global OBScreenWin := RLTOverlayNew()
global OBLiveKey := ""
global OBFill := Map("Reg", IniRead(RLTINI, "ManaOverlay", "FillReg", ""), "Snap", IniRead(RLTINI, "ManaOverlay", "FillSnap", ""))
global OBFillAlpha := Map("Reg", Integer(IniRead(RLTINI, "ManaOverlay", "FillRegAlpha", 40))
    , "Snap", Integer(IniRead(RLTINI, "ManaOverlay", "FillSnapAlpha", 40)))
RLTRun("ManaOverlay builder", OBTick, 50, () => MOEnabled || OBEdOpen())

OBAdvanced() => OBMode = "advanced"
OBReread() {
    global OBMode := IniRead(RLTINI, "ManaOverlay", "Mode", "basic"), OBLayers := OBLoad(), OBLiveKey := "", OBAdjMem := ""
    global OBDynHidden := IniRead(RLTINI, "ManaOverlay", "DynHidden", 0) = 1
    for k in ["Reg", "Snap"]
        OBFill[k] := IniRead(RLTINI, "ManaOverlay", "Fill" k, ""), OBFillAlpha[k] := Integer(IniRead(RLTINI, "ManaOverlay", "Fill" k "Alpha", 40))
}

OBLoad() {
    try return OBParse(IniRead(RLTINI, "ManaOverlay"))
    return []
}

OBSave() {
    try body := IniRead(RLTINI, "ManaOverlay")
    catch
        body := ""
    old := Map()
    for line in StrSplit(body, "`n", "`r")
        if RegExMatch(line, "^(OB\d+)=", &m)
            old[m[1]] := 1
    for line in StrSplit(OBIniText(OBLayers), "`n") {
        if (eq := InStr(line, "=")) < 2
            continue
        k := SubStr(line, 1, eq - 1)
        IniWrite SubStr(line, eq + 1), RLTINI, "ManaOverlay", k
        if old.Has(k)
            old.Delete(k)
    }
    for k in old
        try IniDelete RLTINI, "ManaOverlay", k
}

OBAssetDir() {
    cur := ""
    try cur := PRSafeName(PRActive("mana"))
    return MODir "\overlays\builder\" (cur = "" ? "My overlay" : cur)
}

OBAdopt(f) {
    if f = "" || !FileExist(f) || InStr(f, MODir "\overlays\") = 1 || InStr(f, MODir "\art\") = 1
        return f
    dir := OBAssetDir()
    DirCreate dir
    name := RegExReplace(f, "^.*\\"), base := RegExReplace(name, "\.[^.]*$"), ext := SubStr(name, StrLen(base) + 1)
    dest := dir "\" name, n := 2
    while FileExist(dest) {
        if FileGetSize(dest) = FileGetSize(f)
            return dest
        dest := dir "\" base " (" n++ ")" ext
    }
    try FileCopy f, dest
    catch
        return f
    return dest
}

OBAdoptAll() {
    changed := false
    for l in OBLayers
        for k, v in l.OwnProps()
            if (k = "file" || RegExMatch(k, "_file$")) && v != "" && (nv := OBAdopt(v)) != v
                l.%k% := nv, changed := true
    if changed
        OBSave()
    for k in DMBrKeys
        if DMBr[k] != "" && (nv := OBAdopt(DMBr[k])) != DMBr[k]
            DMSetBracket(k, nv)
    for w in ["Reg", "Snap"]
        if SubStr(OBFill[w], 1, 6) = "image:" && (nv := OBAdopt(SubStr(OBFill[w], 7))) != SubStr(OBFill[w], 7)
            OBSetFill(w, "image:" nv)
    if changed {
        global OBLiveKey := ""
        MODraw()
    }
}

OBExportImage(f := "") {
    bar := OBLiveBar(), client := OBClient()
    if !IsObject(bar)
        bar := OBEdBar()
    list := [], parts := []
    for l in OBLayers
        if !l.hidden && OBOnBar(l)
            list.Push(l)
    for l in list
        for pt in OBParts(l, bar, client)
            parts.Push(pt)
    b := OBBounds(parts)
    quiet := f != ""
    if !IsObject(b)
        return quiet ? 0 : MsgBox("There's nothing on the bar to export yet.", "Export image", "Owner" OBEd.Hwnd)
    if !quiet {
        cur := ""
        try cur := PRSafeName(PRActive("mana"))
        OBEd.Opt("+OwnDialogs")
        f := FileSelect("S16", A_Desktop "\" (cur = "" ? "mana overlay" : cur) ".png", "Export the overlay as one picture"
            , "PNG picture (*.png)")
        if f = ""
            return
    }
    f := RegExMatch(f, "i)\.png$") ? f : f ".png"
    bmp := RLTCanvas(b.w, b.h, &g, 0)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    i := list.Length
    while i >= 1
        OBDrawLayer(g, list[i], bar, client, b.x, b.y), i--
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    clsid := Buffer(16)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    r := DllCall("gdiplus\GdipSaveImageToFile", "ptr", bmp, "wstr", f, "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    if quiet
        return r = 0
    if r
        return MsgBox("The picture couldn't be saved to " f ".", "Export image", "Owner" OBEd.Hwnd)
    gif := false
    for l in list
        for fl in OBLayerFiles(l)
            gif := gif || BOAnim(fl).delays.Length > 1
    MsgBox "Saved " RegExReplace(f, "^.*\\") " (" b.w " x " b.h ").`n`n"
        . "Place it so its top-left corner is " (bar.x - b.x) " px left of and " (bar.y - b.y) " px above the top-left of the "
        . "mana bar's inside (in Custom Desktop Logo: x = bar x - " (bar.x - b.x) ", y = bar y - " (bar.y - b.y) ").`n`n"
        . "Not in the picture: the spell ranges, brackets and fills (they need RLTools), and layers stuck to the screen."
        . (gif ? "`nAnimated (GIF) layers are saved as one frame." : ""), "Export image", "Owner" OBEd.Hwnd
}

OBSetMode(m) {
    global OBMode := m
    IniWrite m, RLTINI, "ManaOverlay", "Mode"
    OBHideLive()
    global MOLast := "", OBLiveKey := ""
    MODraw()
}

OBSetFill(which, v) {
    global DMLastKey := ""
    OBFill[which] := v
    IniWrite v, RLTINI, "ManaOverlay", "Fill" which
}

global OBDynHidden := IniRead(RLTINI, "ManaOverlay", "DynHidden", 0) = 1
OBSetDynHidden(on) {
    global OBDynHidden := on, DMLastKey := ""
    IniWrite on ? 1 : 0, RLTINI, "ManaOverlay", "DynHidden"
}

OBSetFillAlpha(which, pct) {
    global DMLastKey := ""
    OBFillAlpha[which] := Max(0, Min(100, Round(pct)))
    IniWrite OBFillAlpha[which], RLTINI, "ManaOverlay", "Fill" which "Alpha"
}

OBHideLive() {
    if OBScreenWin.shown
        RLTOverlayHide(OBScreenWin)
}

OBClient() {
    MOClient(&cx, &cy, &cw, &ch)
    return {x: cx, y: cy, w: cw, h: ch}
}

OBBar() {
    try return SWBox("ManaBar")
    return ""
}

global OBAdjMem := ""
OBAdj() {
    c := OBClient()
    if IsObject(OBAdjMem) && OBAdjMem.k = c.w "x" c.h
        return OBAdjMem.a
    v := StrSplit(IniRead(RLTINI, "ManaOverlay", "BPos_" c.w "x" c.h, ""), ",")
    if v.Length = 4 && IsNumber(v[1]) && IsNumber(v[2]) && IsNumber(v[3]) && IsNumber(v[4])
        return {dx: Number(v[1]), dy: Number(v[2]), sx: Max(5, Number(v[3])), sy: Max(5, Number(v[4]))}
    body := "", best := "", bestD := 0
    try body := IniRead(RLTINI, "ManaOverlay")
    for line in StrSplit(body, "`n", "`r")
        if RegExMatch(line, "^BPos_(\d+)x(\d+)=(-?[\d.]+),(-?[\d.]+),([\d.]+),([\d.]+)$", &m)
            && (!IsObject(best) || Abs(m[2] - c.h) < bestD)
            best := {a: {dx: Number(m[3]), dy: Number(m[4]), sx: Number(m[5]), sy: Number(m[6])}, w: Integer(m[1]), h: Integer(m[2])}
                , bestD := Abs(m[2] - c.h)
    return IsObject(best) ? OBCarryAdj(best.a, SWManaBarAt(best.w, best.h).h, SWManaBarAt(c.w, c.h).h) : {dx: 0, dy: 0, sx: 100, sy: 100}
}
OBSetAdj(a, save := true) {
    global OBLiveKey := "", OBAdjMem
    c := OBClient()
    OBAdjMem := save ? "" : {k: c.w "x" c.h, a: a}
    if save
        IniWrite Round(a.dx) "," Round(a.dy) "," Round(a.sx, 1) "," Round(a.sy, 1), RLTINI, "ManaOverlay", "BPos_" c.w "x" c.h
}
OBResetAdj() {
    global OBLiveKey := "", OBAdjMem := ""
    c := OBClient()
    IniWrite "0,0,100,100", RLTINI, "ManaOverlay", "BPos_" c.w "x" c.h
}

OBLiveBar() {
    bar := OBBar()
    if !IsObject(bar)
        return ""
    a := OBAdj()
    return {x: bar.x + Round(a.dx), y: bar.y + Round(a.dy), w: Max(4, Round(bar.w * a.sx / 100)), h: Max(4, Round(bar.h * a.sy / 100))}
}

OBOnBar(l) => !(OBFree(l.kind) && l.anchor = "screen")

OBInBarWin(l, bar, client) {
    if OBOnBar(l)
        return true
    if !IsObject(bar)
        return false
    b := OBBounds(OBParts(l, bar, client))
    return IsObject(b) && b.x < bar.x + bar.w && b.x + b.w > bar.x && b.y < bar.y + bar.h && b.y + b.h > bar.y
}

global OBLiveCache := Map(), OBLiveCacheBytes := 0
OBLiveCacheClear() {
    global OBLiveCacheBytes := 0
    for k, c in OBLiveCache
        if c.bmp
            DllCall("gdiplus\GdipDisposeImage", "ptr", c.bmp)
    OBLiveCache.Clear()
    MOWin.ck := "", OBScreenWin.ck := ""
}
OBDrawLive(posKey := "") {
    global MODrawn, MOLast, OBLiveCacheBytes
    wasCritical := Critical("On")
    if posKey = "" || MOEditing
        OBLiveCacheClear(), posKey := ""
    bar := OBLiveBar(), client := OBClient()
    for grp in [1, 2] {
        win := grp = 1 ? MOWin : OBScreenWin
        list := [], parts := []
        if grp = 2 || IsObject(bar)
            for l in OBLayers
                if !l.hidden && OBInBarWin(l, bar, OBClient()) = (grp = 1)
                    list.Push(l)
        ck := posKey = "" ? "" : grp "|" posKey "|" OBFramesKey(list)
        if ck != "" {
            if win.HasOwnProp("ck") && win.ck = ck && (win.shown || OBLiveCache.Has(ck) && !OBLiveCache[ck].bmp)
                continue
            if OBLiveCache.Has(ck) {
                c := OBLiveCache[ck], win.ck := ck
                if !c.bmp {
                    if win.shown
                        RLTOverlayHide(win)
                    if grp = 1
                        MODrawn := ""
                    continue
                }
                RLTOverlayDraw(win, c.bmp, c.x, c.y, 1)
                if grp = 1 && !MODragging
                    MODrawn := {px: c.px, x: win.x, y: win.y}
                continue
            }
            if OBLiveCache.Count >= 96 || OBLiveCacheBytes > 150000000
                OBLiveCacheClear()
            win.ck := ck
        } else
            win.ck := ""
        refBar := IsObject(bar) ? bar : {x: 0, y: 0, w: 34, h: 300}
        for l in list
            for pt in OBParts(l, refBar, client)
                parts.Push(pt)
        b := OBBounds(parts)
        if !IsObject(b) || b.w < 1 || b.h < 1 {
            if win.shown
                RLTOverlayHide(win)
            if grp = 1
                MODrawn := ""
            if ck != ""
                OBLiveCache[ck] := {bmp: 0}
            continue
        }
        if grp = 1 && MOEditing
            b := {x: Min(b.x, refBar.x - 6), y: Min(b.y, refBar.y - 6), w: 0, h: 0, x2: Max(b.x + b.w, refBar.x + refBar.w + 6)
                , y2: Max(b.y + b.h, refBar.y + refBar.h + 6)}, b.w := b.x2 - b.x, b.h := b.y2 - b.y
        bmp := RLTCanvas(b.w, b.h, &g, 0)
        DllCall("gdiplus\GdipSetInterpolationMode", "ptr", g, "int", 5)
        DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
        i := list.Length
        global OBEditDim := MOEditing
        while i >= 1
            OBDrawLayer(g, list[i], refBar, client, b.x, b.y), i--
        OBEditDim := false
        if grp = 1 && MOEditing
            MODrawHandles(g, b.w, b.h)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
        RLTOverlayDraw(win, bmp, b.x, b.y, 1)
        px := grp = 1 && (!MODragging || ck != "") ? RLTBitmapPixels(bmp) : ""
        if grp = 1 && !MODragging
            MODrawn := {px: px, x: win.x, y: win.y}
        if ck != ""
            OBLiveCache[ck] := {bmp: bmp, x: b.x, y: b.y, px: px}, OBLiveCacheBytes += b.w * b.h * (grp = 1 ? 8 : 4)
        else
            DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
    }
    MOLast := "adv"
    Critical wasCritical
}

global OBEdFrames := ""
OBTick() {
    global OBLiveKey, OBEdFrames
    if OBEdOpen() && !IsObject(OBDrag) {
        k := OBFramesKey(OBLayers) "|" DMBrFrames()
        if k != OBEdFrames && k != "|"
            OBEdFrames := k, OBEdRender()
    }
    if !OBAdvanced() || !MOEnabled || !(RLTOverlayNow || MOEditing && RLTShownNow) || MOImageOff() || MODragging
        return
    bar := OBLiveBar(), c := OBClient()
    key := (IsObject(bar) ? bar.x "," bar.y "," bar.w "," bar.h : "-") "|" c.x "," c.y "," c.w "," c.h "|" OBFramesKey(OBLayers)
    if key != OBLiveKey
        OBLiveKey := key, MOEditing ? MODraw() : OBDrawLive(IsObject(bar) ? bar.x "," bar.y "," bar.w "," bar.h "|" c.x "," c.y "," c.w "," c.h : "-")
}

OBDrawFills(g, items, bar, ox, oy) {
    if !IsObject(bar)
        return
    for snap in [false, true] {
        v := OBFill[snap ? "Snap" : "Reg"], a := Min(OBFillAlpha[snap ? "Snap" : "Reg"], OBCap)
        if v = ""
            continue
        y1 := "", y2 := ""
        for it in items
            if it.kind = "sword" && it.snap = snap
                y1 := y1 = "" ? it.y : Min(y1, it.y), y2 := y2 = "" ? it.y : Max(y2, it.y)
        if y1 = "" || y2 <= y1
            continue
        inn := OBInner(bar)
        if SubStr(v, 1, 6) = "color:"
            RLChamfer(g, inn.x - ox, y1 - oy, inn.w, y2 - y1, 0, BOFade(Integer(SubStr(v, 7)), a))
        else if SubStr(v, 1, 6) = "image:" && FileExist(SubStr(v, 7))
            BODrawPic(g, SubStr(v, 7), inn.x - ox, y1 - oy, inn.w, y2 - y1, a)
    }
}
