RSDays(fromUtc, nowUtc) {
    if fromUtc = "" || !IsInteger(fromUtc)
        return -1
    try return DateDiff(nowUtc, fromUtc, "Days")
    catch
        return -1
}
RSDue(last, since, nowUtc) {
    d := RSDays(last != "" ? last : since, nowUtc)
    return d >= 30
}
RSMinutes(n) => Max(1, Ceil(Ceil(n / 2) * 50 / 60))
RSLoaded(winMs, seenLoading, loadingNow) {
    if winMs >= 90000
        return "late"
    return seenLoading && !loadingNow || !seenLoading && winMs >= 25000 ? "loaded" : "wait"
}
