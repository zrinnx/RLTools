#Requires AutoHotkey v2.0
#SingleInstance Off
#Include %A_LineFile%\..\..\..\core\OneOnly.ahk
#NoTrayIcon
OnError((*) => ExitApp(1))
GroupAdd "Roblox", "ahk_exe RobloxPlayerBeta.exe"
GroupAdd "Roblox", "ahk_exe Windows10Universal.exe"
#Include %A_LineFile%\..\..\..\core\Screen.ahk
#Include %A_LineFile%\..\..\..\core\Overlay.ahk
#Include %A_LineFile%\..\SlotLogic.ahk
#Include %A_LineFile%\..\ShapeMatch.ahk
#Include %A_LineFile%\..\Watch.ahk

global SRHost := A_Args.Length ? Integer(A_Args[1]) : 0, RLTINI := A_Args.Length > 1 ? A_Args[2] : ""
global SWDir := RegExReplace(A_LineFile, "\\[^\\]+$")
global SRPaused := true, SRSpeed := 0, SRSelId := "", SRNextLook := 0, SRSaid := "-", SRKeyCleared := false, SRKeyAt := 0
if !DllCall("IsWindow", "ptr", SRHost)
    ExitApp
ProcessSetPriority "AboveNormal"
DllCall("winmm\timeBeginPeriod", "uint", 1)
DllCall("LoadLibrary", "str", "gdiplus")
srSi := Buffer(24, 0), NumPut("uint", 1, srSi), srTok := 0
DllCall("gdiplus\GdiplusStartup", "ptr*", &srTok, "ptr", srSi, "ptr", 0)
global SWSpells := SPLoad(SWDir "\spells.ini"), SWTaught := Map(), SWPotionPics := Map()
SRReload()
OnMessage(0x8052, SRState)
OnMessage(0x8053, (*) => ExitApp())
OnMessage(0x8054, (*) => (SetTimer(SRReload, -1), 0))
DllCall("PostMessage", "ptr", SRHost, "uint", 0x8051, "ptr", A_ScriptHwnd, "ptr", 0)
SetTimer () => DllCall("IsWindow", "ptr", SRHost) ? 0 : ExitApp(), 500
SetTimer SRTick, 100

SRState(wParam, lParam, *) {
    global SRPaused, SRSpeed, SRNextLook, SRKeyCleared, SRKeyAt
    SRPaused := (wParam & 1) != 0, SRKeyCleared := SRKeyCleared || (wParam & 2) != 0
    if wParam & 2
        SRKeyAt := A_TickCount
    if lParam != SRSpeed
        SRSpeed := Max(0, Min(2, lParam)), SRNextLook := 0, SetTimer(SRTick, [100, 50, 16][SRSpeed + 1])
    return 0
}
SRReload() {
    global SWTaught := SWLoadTaught(), SWPotionPics := SWLoadPotions(), SRNextLook := 0, SRSaid := "-"
    SWIniText(true), SWSeen.Clear(), SWQuickAt.Clear(), SWLearned.Length := 0
}
SRLookAgainMs(found) => SRSpeed = 0 ? 1000 : SRSpeed = 1 ? (found ? 500 : 150) : (found ? 100 : 30)

SRSay(said, t0 := 0, extra := "") {
    global SRSaid
    if said == SRSaid
        return
    text := (said = "" ? "||||" : said "|") t0 "|" (t0 ? A_TickCount - t0 : 0) (extra = "" ? "" : "|" extra)
    buf := Buffer(StrPut(text, "UTF-16") * 2), StrPut(text, buf, "UTF-16")
    cds := Buffer(A_PtrSize * 3, 0)
    NumPut("uptr", 0x5357, cds, 0), NumPut("uint", buf.Size, cds, A_PtrSize), NumPut("ptr", buf.Ptr, cds, A_PtrSize * 2)
    res := 0
    if DllCall("SendMessageTimeout", "ptr", SRHost, "uint", 0x4A, "ptr", A_ScriptHwnd, "ptr", cds, "uint", 0x2, "uint", 300, "ptr*", &res)
        SRSaid := said
}

SRTick() {
    global SRSelId, SRNextLook, SRKeyCleared, SWSrc
    t0 := A_TickCount, SWSrc := ""
    if SRPaused
        return (SRSelId := "", SRSay(""))
    hb := SWBox("Hotbar")
    if !IsObject(hb)
        return (SRSelId := "", SRSay(""))
    rects := SWSlotRects(hb.x, hb.y, hb.w, hb.h)
    pad := 30, big := RLTGrab(hb.x - pad, hb.y - pad, hb.w + 2 * pad, hb.h + 2 * pad)
    SWSrc := {gr: big, x: hb.x - pad, y: hb.y - pad}
    gr := {w: hb.w, h: hb.h, buf: ""}
    Shares(list) {
        s := []
        for r in list {
            pts := []
            loop 6 {
                px := r.x - hb.x + Round(r.w * A_Index / 7)
                loop 6
                    pts.Push(RLTGrabPix(big, pad + Max(0, Min(gr.w - 1, px)), pad + Min(gr.h - 1, Round(r.h * A_Index / 7))))
            }
            s.Push(SWCreamShare(pts))
        }
        return s
    }
    odd := SWSlotRects(hb.x, hb.y, hb.w, hb.h, true)
    pick := SWPickGrid(Shares(rects), Shares(odd)), slot := pick[2]
    if pick[1]
        rects := odd
    invKey := "", invRect := ""
    if !slot && SWFindInvSlot(hb, &invRect)
        invKey := "i" invRect.x // 8 "," invRect.y // 8
    switch SWWhich(slot, invKey, SRKeyCleared || A_TickCount - SRKeyAt < 1500) {
        case "hot":
            id := (pick[1] ? "h" : "") slot, rect := rects[slot], SRKeyCleared := false
        case "inv":
            id := invKey, rect := invRect, SRKeyCleared := false
        case "keep":
            return
        default:
            return (SRSelId := "", SRSay("", t0))
    }
    if id != SRSelId || A_TickCount >= SRNextLook {
        SRSelId := id, r := SWLook(rect, SubStr(id, 1, 1) = "i" ? "i" : "h")
        SRNextLook := A_TickCount + SRLookAgainMs(r.found)
        SRSay(id "|" slot "|" r.cur "|" r.pot, t0, SubStr(id, 1, 1) = "i" ? rect.x "|" rect.y "|" rect.w "|" rect.h : "")
    }
}
