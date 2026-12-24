#Include %A_LineFile%\..\TrainLogic.ahk

global TREnabled := IniRead(RLTINI, "Features", "SubclassTraining", 0) = 1
global TRClass := IniRead(RLTINI, "SubclassTraining", "Class", "Alchemist")
global TRSkill := Integer(IniRead(RLTINI, "SubclassTraining", "Skill", 1))
global TRPath := IniRead(RLTINI, "SubclassTraining", "Path", "money")
global TRGlitch := IniRead(RLTINI, "SubclassTraining", "MythrilGlitch", 0) = 1
global TRPlan := "", TRMsg := "", TRMsgCol := 0xFFC9B79C, TRArmed := false
global TRW := 400, TRH := 600, TRZones := Map()
global TRPanel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x02000000", "Subclass Training")
TRPanel.BackColor := "2A1F14", TRPanel.MarginX := 0, TRPanel.MarginY := 0
global TRPic := TRPanel.AddPicture("x0 y0 w" TRW " h" TRH " +0xE")
OnMessage(0x201, RLTP(PSMsg(TRClick)))
if !TRSkills.Has(TRClass)
    TRClass := "Alchemist"
TRSkill := Max(1, Min(4, TRSkill))

TRIsOn() => TREnabled
TROn() {
    global TREnabled := true
}
TROff() {
    global TREnabled := false, TRArmed := false
    TRPanel.Hide()
}
TRExtras() => [{zone: "x:SubclassTraining:open", label: "TRAIN"}]
TRExtra(action) {
    if action = "open"
        TROpen()
}
TRBlurb() => TRClass " · for " TRSkills[TRClass][TRSkill][1] " (" TRNeed() " " TRUnit(TRClass) "s)" (TRArmed ? " · this run: " TRRun : "")

TRNeed() => TRSkills[TRClass][TRSkill][2]
global TRRun := 0
TRLive(cls) => cls != "Chef"
TRSAMode(cls) => cls = "Alchemist" ? "Alchemist" : "Blacksmith"

TROpen() {
    if !TREnabled
        TROn(), IniWrite(1, RLTINI, "Features", "SubclassTraining")
    WinGetPos &mx, &my, &mw, , RLTMenu
    TRPanel.Show("x" (mx + mw + 8) " y" my " w" TRW " h" TRH)
    PSRgn(TRPanel.Hwnd, RLRgn(0, 0, TRW, TRH))
    RLTFront(TRPanel)
    TRRender()
}

TRRefresh() {
    if DllCall("IsWindowVisible", "ptr", TRPanel.Hwnd)
        TRRender()
    if RLTMenuOpen()
        RLTRenderMenu()
}

TRSay(msg, col := 0xFFC9B79C) {
    global TRMsg := msg, TRMsgCol := col
    TRRefresh()
}

TRRender() {
    global TRZones := Map()
    if !DllCall("IsWindowVisible", "ptr", TRPanel.Hwnd) && RLTPreviewFile = ""
        return
    bmp := RLTCanvas(TRW, TRH, &g, , TRPic)
    RLFrame(g, 0, 0, TRW, TRH)
    RLText(g, "SUBCLASS TRAINING", 18, 12, 300, 26, 18, RL.gold, 0)
    TRZones["close"] := [TRW - 40, 12, 26, 26]
    RLText(g, "✕", TRW - 40, 12, 26, 26, 16, RL.gold)
    Btn(z, label, x, y, w, h, kind := "normal", size := 12) {
        TRZones[z] := [x, y, w, h]
        RLBox(g, x, y, w, h, kind)
        RLTextFit(g, label, x, y, w, h, size, kind = "disabled" ? RL.disText : RL.ink)
    }
    RLText(g, "CLASS", 20, 46, 200, 20, 13, RL.gold, 0)
    for i, c in TRClasses
        Btn("class:" c, StrUpper(c), 20 + (i - 1) * 91, 68, 87, 28, c = TRClass ? "selected" : TRLive(c) ? "normal" : "disabled", 11)
    unit := TRUnit(TRClass)
    RLText(g, "TRAINING FOR", 20, 106, 200, 20, 13, RL.gold, 0)
    for i, s in TRSkills[TRClass]
        Btn("skill:" i, i " · " StrUpper(s[1]) " (" s[2] ")", 20 + Mod(i - 1, 2) * 182, 128 + (i - 1) // 2 * 34, 178, 30
            , i = TRSkill ? "selected" : "normal", 11)
    y := 204
    left := TRNeed()
    RLText(g, "NEEDS " left " " unit "s" (TRClass = "Alchemist" ? " (a brew counts once, even when it makes 2)"
        : TRClass = "Prosthetist" ? " (weapons count; the cheapest are planned)" : ""), 20, y, TRW - 40, 22, 12, RL.fill, 0)
    if TRArmed
        RLText(g, "THIS RUN: " TRRun " / " left "  ·  it stops by itself at " left, 20, y + 22, TRW - 40, 20, 12, RL.green, 0)
    y += 50
    if !TRLive(TRClass) {
        OBWrapText(g, "Chef comes later: it needs the frying pan's cooldown and how a cook starts."
            , 20, y, TRW - 40, 60, 12, 0xFFC9B79C)
    } else {
        if TRClass = "Prosthetist" {
            RLText(g, "Bronze daggers first (fewest bars); the Mythril glitch can be ticked too.", 20, y, TRW - 40, 20, 11, 0xFFC9B79C, 0)
            y += 24
            Btn("glitch", "1 MYTHRIL ORE IN THE INVENTORY (GLITCH): " (TRGlitch ? "YES" : "NO"), 20, y, TRW - 40, 30, TRGlitch ? "selected" : "normal", 11)
            y += 40
        }
        if TRClass = "Blacksmith" {
            RLText(g, "PATH", 20, y, 60, 30, 13, RL.gold, 0)
            Btn("path:money", "MOST SILVER", 80, y, 146, 30, TRPath = "money" ? "selected" : "normal")
            Btn("path:bars", "FEWEST BARS", 232, y, 148, 30, TRPath = "bars" ? "selected" : "normal")
            y += 36
            Btn("glitch", "1 MYTHRIL ORE IN THE INVENTORY (GLITCH): " (TRGlitch ? "YES" : "NO"), 20, y, TRW - 40, 30, TRGlitch ? "selected" : "normal", 11)
            y += 34
            al := TRSmithAllow(TRSkill, TRGlitch), can := ""
            for m in ["Bronze", "Steel", "Mythril"]
                if al[m]
                    can .= (can = "" ? "" : ", ") m
            RLText(g, "Can make: " can "  (Steel from skill 2; Mythril needs the glitch)", 20, y, TRW - 40, 20, 11, 0xFFC9B79C, 0)
            y += 26
        }
        Btn("plan", "PLAN  (open your inventory first)", 20, y, TRW - 40, 34, "normal", 13)
        y += 42
        if IsObject(TRPlan) {
            RLText(g, "PLAN", 20, y, 100, 20, 13, RL.gold, 0)
            y += 22
            for i, j in TRPlan.jobs {
                if i > 7 {
                    RLText(g, "… and " TRPlan.jobs.Length - 7 " more", 30, y, TRW - 60, 18, 11, RL.fill, 0), y += 18
                    break
                }
                n := TRClass = "Alchemist" && Doubling() ? Ceil(j[2] / 2) : j[2]
                RLText(g, j[2] " × " j[1] (TRClass = "Alchemist" ? " (" n " brew" (n = 1 ? "" : "s") ")" : ""), 30, y, TRW - 60, 18, 12, RL.fill, 0)
                y += 18
            }
            sum := TRPlan.count " of " left " " unit "s"
            if TRClass = "Blacksmith"
                sum .= "  ·  " TRPlan.silver " silver  ·  " TRPlan.bars " bars"
            if TRPlan.count < left
                sum .= "  ·  short by " left - TRPlan.count
            RLText(g, sum, 20, y + 4, TRW - 40, 20, 11, TRPlan.count < left ? RL.gold : 0xFFC9B79C, 0)
            y += 30
            if TRPlan.jobs.Length
                Btn("start", "START  (Subclass Automation asks to CONFIRM)", 20, y, TRW - 40, 34, "selected", 12)
        }
    }
    if TRMsg != ""
        OBWrapText(g, TRMsg, 20, TRH - 56, TRW - 40, 44, 11, TRMsgCol)
    RLTShow(bmp, g, TRPic)
}

TRClick(wParam, lParam, msg, hwnd) {
    if hwnd != TRPanel.Hwnd && hwnd != TRPic.Hwnd
        return
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    for k, r in TRZones
        if x >= r[1] && x < r[1] + r[3] && y >= r[2] && y < r[2] + r[4] {
            SetTimer(TRZone.Bind(k), -1)
            return 0
        }
    PostMessage 0xA1, 2, , , TRPanel
    return 0
}

TRZone(z) {
    global TRClass, TRSkill, TRPath, TRGlitch, TRPlan
    p := StrSplit(z, ":")
    switch p[1] {
        case "close": return TRPanel.Hide()
        case "class":
            TRClass := p[2], TRPlan := "", TRSay("")
            IniWrite TRClass, RLTINI, "SubclassTraining", "Class"
        case "skill":
            TRSkill := Integer(p[2]), TRPlan := "", TRSay("")
            IniWrite TRSkill, RLTINI, "SubclassTraining", "Skill"
        case "path":
            TRPath := p[2], TRPlan := ""
            IniWrite TRPath, RLTINI, "SubclassTraining", "Path"
        case "glitch":
            TRGlitch := !TRGlitch, TRPlan := ""
            IniWrite TRGlitch ? 1 : 0, RLTINI, "SubclassTraining", "MythrilGlitch"
        case "plan": return TRMakePlan()
        case "start": return TRStart()
    }
    TRRefresh()
}

TRMakePlan() {
    global TRPlan := ""
    if !SAIsOn()
        return TRSay("Turn Subclass Automation ON (FEATURES) first: training uses its setups and item pictures.", RL.gold)
    if Running
        return TRSay("Subclass Automation is busy: wait for it (F8 stops it).", RL.gold)
    if Mode != TRSAMode(TRClass)
        SetMacroMode(TRSAMode(TRClass))
    TRSay("Counting your " (TRClass = "Alchemist" ? "ingredients" : "ingots") "…")
    err := UpdateCounts()
    RLTFront(TRPanel)
    if err != ""
        return TRSay(err, RL.gold)
    have := Map(), unread := ""
    for name in AllIngredients()
        if Counts.Has(name) && Counts[name].state = "ok"
            have[name] := Counts[name].n
        else
            have[name] := 0, unread .= (unread = "" ? "" : ", ") name
    b := Books[TRSAMode(TRClass)]
    if TRClass = "Alchemist"
        TRPlan := TRAlchemyPlan(b.recipes, b.order, have, TRNeed(), Doubling())
    else if TRClass = "Prosthetist"
        TRPlan := TRSmithPlan(have, TRNeed(), Map("Bronze", true, "Steel", false, "Mythril", TRGlitch), Prices(), "bars")
    else
        TRPlan := TRSmithPlan(have, TRNeed(), TRSmithAllow(TRSkill, TRGlitch), Prices(), TRPath)
    TRSay(!TRPlan.jobs.Length ? "Nothing can be made from what you have." : unread != ""
        ? "Couldn't read " unread " (counted as 0: fix it in the " Wd.bag " tab)." : "", TRPlan.jobs.Length && unread = "" ? 0xFFC9B79C : RL.gold)
}

TRStart() {
    global TRArmed := true, PlanInfo := "", TRRun := 0
    if !IsObject(TRPlan) || !TRPlan.jobs.Length
        return
    if Mode != TRSAMode(TRClass)
        SetMacroMode(TRSAMode(TRClass))
    TRSay("Confirm in Subclass Automation. Every " TRUnit(TRClass) " it makes counts here.")
    OpenConfirm(TRPlan.jobs, false)
}

TROnBrew() {
    global TRArmed, TRPlan, TRRun, StopReq
    if !TRArmed || Mode != TRSAMode(TRClass)
        return
    TRRun += 1
    TRRefresh()
    if TRRun >= TRNeed() {
        StopReq := true
        TRArmed := false, TRPlan := ""
        SoundBeep 880, 120
        ToolTip "Subclass Training: " TRSkills[TRClass][TRSkill][1] " is ready. Visit the trainer!"
        SetTimer () => ToolTip(), -6000
        TRSay("Done! Visit the trainer for " TRSkills[TRClass][TRSkill][1] ", then pick the next skill.", RL.green)
    }
}
