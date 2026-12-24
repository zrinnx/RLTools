#Include %A_LineFile%\..\DodgeLogic.ahk
#Include %A_LineFile%\..\DodgeBar.ahk
global CSDg := {st: DWNew(false), name: "", who: ""}

CSAuto(name) => name = "Wind Shield"
CSDodgeRing() {
    for c in CDList
        if c.HasOwnProp("skill") && (c.skill.name = "Wind Shield" || c.skill.name = "Awakened") {
            if CSDg.name != c.skill.name || CSDg.who != CSWho
                CSDg.name := c.skill.name, CSDg.who := CSWho, CSDg.st := DWNew(c.skill.name = "Wind Shield")
            return c
        }
    return ""
}
CSDodgeWant() => CDEnabled && IsObject(CSDodgeRing()) ? 1 : 0
CSDodgeSaw(wParam, lParam, *) {
    if !CDEnabled || !IsObject(c := CSDodgeRing())
        return 0
    CSDodgeDid(c, wParam = 0 ? DWGone(CSDg.st, A_TickCount) : DWSaw(CSDg.st, wParam = 100 ? "" : wParam - 1, A_TickCount))
    return 0
}
CSDodgeClick(c) => CSDodgeDid(c, c.until > A_TickCount ? false : DWClick(CSDg.st, A_TickCount))
CSDodgeDid(c, cooling) {
    if cooling
        c.until := A_TickCount + c.secs * 1000, CRTell(c.skill.name, "", c.until, c.secs)
    else if CSDg.st.on
        c.until := 0
    SetTimer RLTP(CDTick), 33
}
CSDodgeShow(c) {
    if !c.HasOwnProp("skill") || c.skill.name != CSDg.name || !IsObject(CSDodgeRing())
        return false
    if DWTick(CSDg.st, A_TickCount)
        CSDodgeDid(c, true)
    DOBShow(CSDg.st, c.until)
    return true
}
CSDodgeOn() => CSDg.st.on && CSDodgeWant()
