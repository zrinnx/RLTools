RLTFullSpeed()
A_MaxHotkeysPerInterval := 1000
RLTFullSpeed() {
    st := Buffer(12, 0), me := DllCall("GetCurrentProcess", "ptr")
    for mask in [0x5, 0x1]
        if NumPut("uint", 1, "uint", mask, "uint", 0, st) && DllCall("SetProcessInformation", "ptr", me, "int", 4, "ptr", st, "uint", 12)
            return true
    return false
}
