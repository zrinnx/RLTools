
global UPKeepDirs := ["presets\", "features\ManaOverlay\overlays\builder\", "features\ManaOverlay\art\"
    , "features\EdictChecklist\checklists\", "features\ArtifactBank\banks\", "features\SpellWatch\taught\", "features\SubclassAutomation\items\"
    , "features\External\macros\", "features\InvHighlight\items\", "data\accounts\", "data\builds\", "data\folders\", "data\history\", "data\companions\"]
global UPKeepFiles := ["features\GateAutofill\gate-title.png", "features\SpellWatch\status.txt"]

UPKeep(rel) {
    rel := StrReplace(rel, "/", "\")
    if RegExMatch(rel, "i)(^|\\)settings\.ini$")
        return true
    for d in UPKeepDirs
        if SubStr(rel, 1, StrLen(d)) = d
            return true
    for f in UPKeepFiles
        if rel = f
            return true
    return false
}

UPReleaseOf(json) {
    if !RegExMatch(json, '"tag_name"\s*:\s*"([^"]+)"', &t)
        return ""
    if !RegExMatch(json, '"browser_download_url"\s*:\s*"([^"]*/RLTools\.zip)"', &u)
        return ""
    return {tag: t[1], version: RegExReplace(t[1], "i)^v"), url: u[1]}
}

UPVersionOf(text) => RegExMatch(text, 'm)^global RLTVersion := "([^"]+)"', &m) ? m[1] : ""

UPShowsChanges(seen, now, fresh) => !fresh && (seen = "" || UPNewer(now, seen))
UPBigNews(seen, now, fresh) => !fresh && UPMajor(now) >= 3 && (seen = "" || UPMajor(seen) < 3)
UPMajor(v) => IsInteger(m := StrSplit(v, ".")[1]) ? Integer(m) : 0
UPNewer(a, b) {
    pa := StrSplit(a, "."), pb := StrSplit(b, ".")
    loop Max(pa.Length, pb.Length) {
        x := A_Index <= pa.Length && IsInteger(pa[A_Index]) ? Integer(pa[A_Index]) : 0
        y := A_Index <= pb.Length && IsInteger(pb[A_Index]) ? Integer(pb[A_Index]) : 0
        if x != y
            return x > y
    }
    return false
}
