global EYName := "Local\RLToolsEye", EYMax := 3840 * 2160 * 4, EYHead := 64
global EY := {map: 0, view: 0, tried: 0}, EYOff := InStr(A_ScriptName, "test_") = 1
EYView() {
    if EY.view
        return EY.view
    if A_TickCount - EY.tried < 1000
        return 0
    EY.tried := A_TickCount
    if !(m := DllCall("OpenFileMapping", "uint", 0x6, "int", 0, "str", EYName, "ptr"))
        return 0
    if !(v := DllCall("MapViewOfFile", "ptr", m, "uint", 0x6, "uint", 0, "uint", 0, "uptr", 0, "ptr")) {
        DllCall("CloseHandle", "ptr", m)
        return 0
    }
    EY.map := m, EY.view := v
    return v
}
EYGrab(x, y, w, h, hwnd := 0) {
    if EYOff || !(v := EYView()) || NumGet(v, 0, "uint") != 0x59454C52
        return ""
    now := DllCall("GetTickCount64", "int64")
    NumPut("int64", now, v, 40)
    if now - NumGet(v, 32, "int64") > 150
        return ""
    rw := NumGet(v, 24, "int64")
    if hwnd ? hwnd != rw : DllCall("GetForegroundWindow", "ptr") != rw
        return ""
    w := Max(1, Round(w)), h := Max(1, Round(h)), out := Buffer(w * h * 4, 0)
    i := NumGet(v, 4, "int"), cw := NumGet(v, 8, "int"), ch := NumGet(v, 12, "int")
    bits := v + EYHead + i * EYMax, x := Round(x) - NumGet(v, 16, "int"), y := Round(y) - NumGet(v, 20, "int")
    x0 := Max(0, x), x1 := Min(cw, x + w)
    if cw * ch * 4 > EYMax || cw < 1 || ch < 1
        return ""
    if x1 > x0
        loop h {
            sy := y + A_Index - 1
            if sy >= 0 && sy < ch
                DllCall("RtlMoveMemory", "ptr", out.Ptr + ((A_Index - 1) * w + x0 - x) * 4, "ptr", bits + (sy * cw + x0) * 4, "uptr", (x1 - x0) * 4)
        }
    if NumGet(v, 8, "int") != cw || NumGet(v, 12, "int") != ch || now - NumGet(v, 32, "int64") > 150
        return ""
    return {w: w, h: h, buf: out}
}
