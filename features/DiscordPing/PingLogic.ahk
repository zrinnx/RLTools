global PGRares := ["Snarvindur", "Hoppa", "Percutiens"]
PGHook(text) => RegExMatch(Trim(text, " `t`r`n<>"), "i)^https://(?:(?:ptb|canary)\.)?discord(?:app)?\.com/api/(?:v\d+/)?webhooks/(\d{15,22})/([\w-]{40,100})/?$", &m) ? "https://discord.com/api/webhooks/" m[1] "/" m[2] : ""
PGMask(hook) => RegExMatch(hook, "webhooks/\d*(\d{4})/", &m) ? "SET (..." m[1] ")" : "NOT SET"
PGJson(s) {
    s := StrReplace(StrReplace(s, "\", "\\"), '"', '\"')
    return RegExReplace(StrReplace(StrReplace(s, "`r"), "`n", "\n"), "[\x00-\x1F]")
}
PGSays(name, what, mention := 0) {
    name := RegExReplace(Trim(name), "[*_~``|@#<>]"), who := name = "" ? "Someone" : name
    at := mention = 1 ? "@here " : mention = 2 ? "@everyone " : ""
    return '{"username":"RLTools","content":"' PGJson(at "**" who "** " what) '","allowed_mentions":{"parse":[' (mention ? '"everyone"' : "") "]}}"
}
PGRare(names, list := "") {
    out := []
    for n in names
        for r in IsObject(list) ? list : PGRares
            if InStr(n, r) {
                out.Push(r)
                break
            }
    return out
}
