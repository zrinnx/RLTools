; ============================================================================
;  InvHighlightRun - Inventory Highlighting's looking and drawing, as a small program of its own (InvHighlight.ahk starts
;  and stops it).
;  Why on its own (user, 2026-12-10: "make inventory highlighting faster"): every 0.4 s RLTools searched the whole inventory
;  once per copy of each taught item, and each search waits for a screen frame: with a few items that was a second or more,
;  and everything else in RLTools waited for it. Here nothing else waits, and:
;    - each look is one copy of the inventory; the frames already drawn are checked in it (a few of each name's pixels), so
;      one that went away goes at once;
;    - the inventory opened again: what was found last time is checked first and drawn at once, the full search after;
;    - the full search (ImageSearch, as before) runs every half second while it's open, every quarter second while it isn't.
;  Started with RLTools' window and settings.ini as its arguments. Messages: it sends 0x8061 (its window) to RLTools; RLTools
;  sends 0x8062 (wParam: 1 = paused), 0x8064 (the items changed: read them again), 0x8065 (the inventory key was pressed)
;  and 0x8063 (exit). It ends by itself with RLTools.
; ============================================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
OnError((*) => ExitApp(1))                           ; never a box over the game; RLTools starts it again
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
#Include %A_LineFile%\..\..\..\core\RLStyle.ahk
#Include %A_LineFile%\..\..\..\core\Screen.ahk
#Include %A_LineFile%\..\..\..\core\Overlay.ahk
#Include %A_LineFile%\..\..\SpellWatch\SlotLogic.ahk
#Include %A_LineFile%\..\..\SpellWatch\ShapeMatch.ahk
#Include %A_LineFile%\..\..\SpellWatch\Watch.ahk
#Include %A_LineFile%\..\InvHighlightLogic.ahk
#Include %A_LineFile%\..\InvHighlightLook.ahk

global IRHost := A_Args.Length ? Integer(A_Args[1]) : 0, RLTINI := A_Args.Length > 1 ? A_Args[2] : ""
global IHDir := RegExReplace(A_LineFile, "\\[^\\]+$") "\items"
global SWDir := RegExReplace(A_LineFile, "\\[^\\]+\\[^\\]+$") "\SpellWatch", SWSpells := Map(), SWTaught := Map(), SWPotionPics := Map()
global IRPaused := true, IHItems := [], IRKnown := [], IRRemember := [], IRNextFull := 0, IRHoldUntil := 0, IRLast := ""
if !DllCall("IsWindow", "ptr", IRHost)
    ExitApp
DllCall("LoadLibrary", "str", "gdiplus")
irSi := Buffer(24, 0), NumPut("uint", 1, irSi), irTok := 0
DllCall("gdiplus\GdiplusStartup", "ptr*", &irTok, "ptr", irSi, "ptr", 0)
DllCall("winmm\timeBeginPeriod", "uint", 1)
global IHWin := RLTOverlayNew()
SetTimer(() => RLTExclude(IHWin), -1)               ; left out of screen copies: a fill never hides an item from a search
IRReload()
OnMessage(0x8062, IRState)
OnMessage(0x8063, (*) => ExitApp())
OnMessage(0x8064, (*) => (SetTimer(IRReload, -1), 0))
OnMessage(0x8065, (*) => (SetTimer(IRKey, -1), 0))
DllCall("PostMessage", "ptr", IRHost, "uint", 0x8061, "ptr", A_ScriptHwnd, "ptr", 0)
SetTimer () => DllCall("IsWindow", "ptr", IRHost) ? 0 : ExitApp(), 500
SetTimer IRTick, 50

IRState(wParam, *) {
    global IRPaused := (wParam & 1) != 0
    return 0
}
IRReload() {
    global IHItems, IRKnown := [], IRRemember := [], IRNextFull := 0, IRLast := ""
    try IHItems := IHParse(IniRead(RLTINI, "InvHighlight"))
    catch
        IHItems := []
}
; the inventory key: shown = it's closing (hidden at once, nothing for half a second); else it's opening: look now
IRKey() {
    global IRHoldUntil, IRNextFull, IRKnown
    if IHWin.shown
        return (IRHide(), IRHoldUntil := A_TickCount + 500)
    IRHoldUntil := 0, IRNextFull := 0
}
IRHide() {
    global IRKnown := [], IRLast := ""
    if IHWin.shown
        RLTOverlayHide(IHWin)
}

IRTick() {
    global IRKnown, IRRemember, IRNextFull, IHSrc
    if IRPaused || !IHItems.Length || A_TickCount < IRHoldUntil || !IsObject(a := IHArea())
        return IRHide()
    pad := 40                                        ; (the card checks look a little outside the area)
    IHSrc := {gr: RLTGrab(a.x - pad, a.y - pad, a.w + 2 * pad, a.h + 2 * pad), x: a.x - pad, y: a.y - pad}
    try {
        base := IRKnown.Length ? IRKnown : IRRemember, keep := []
        for b in base
            if b.it.on && SWPicAt(IHSrc.gr, SWPicSamples(IHFile(b.it.name)), b.x - IHSrc.x, b.y - IHSrc.y, 50)
                keep.Push(b)
        moved := IRKnown.Length && keep.Length < IRKnown.Length
        opened := !IRKnown.Length && keep.Length
        if keep.Length
            IRDraw(keep, a)                          ; what's still there (or there again) at once
        else if IRKnown.Length
            IRHide()
        IRKnown := keep
        if moved || opened || A_TickCount >= IRNextFull {
            boxes := IRFindAll(a)
            if boxes.Length
                IRDraw(boxes, a), IRRemember := boxes
            else
                IRHide()
            IRKnown := boxes, IRNextFull := A_TickCount + (boxes.Length ? 500 : 250)
        }
    } finally IHSrc := ""
}

; every taught item in the inventory: [{x, y, it, tp, key}] (as RLTools did it before 2026-12-10)
IRFindAll(a) {
    boxes := []
    for it in IHItems
        if it.on && (IsObject(tp := IHTemplate(it)) || IsObject(it.frame))
            for h in IHFindAll(IHFile(it.name), a) {
                if IsObject(tp) && !IHSameCard(tp, h.x, h.y)
                    continue
                bd := IsObject(tp) ? IHBadgeAt(tp, h.x, h.y) : ""
                t := IsObject(bd) ? IHTemplate(it, bd) : tp          ; with a count tab: the outline that goes round it
                boxes.Push({x: h.x, y: h.y, it: it, tp: t, key: h.x "," h.y "," it.color it.fill (IsObject(bd) ? "b" bd.w : "")})
            }
    return boxes
}

IRDraw(boxes, a) {
    global IRLast
    key := a.x "," a.y "|"
    for b in boxes
        key .= b.key ";"
    if key = IRLast && IHWin.shown
        return
    IRLast := key
    m := 16                                          ; room round the area for frames outside its cards
    bmp := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", a.w + 2 * m, "int", a.h + 2 * m, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &g)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 3)
    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", 0)
    for b in boxes
        if IsObject(b.tp)                            ; the outline of the taught card (+ its count tab)
            DllCall("gdiplus\GdipDrawImageI", "ptr", g, "ptr", b.tp.bmp, "int", b.x + b.tp.x - a.x + m, "int", b.y + b.tp.y - a.y + m)
        else                                         ; no card picture: a plain frame round its frame box
            f := b.it.frame, IHDrawFrame(g, b.x + f.x - a.x + m, b.y + f.y - a.y + m, f.w, f.h, b.it.color | 0xFF000000, b.it.fill)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    RLTOverlayDraw(IHWin, bmp, a.x - m, a.y - m, 1)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
}
