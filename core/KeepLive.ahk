KVKeep(list) {
    static win := "", have := Map(), props := Buffer(48, 0)
    want := Map()
    for h in list
        want[h] := 1
    for h, id in have.Clone()
        if !want.Has(h)
            DllCall("dwmapi\DwmUnregisterThumbnail", "ptr", id), have.Delete(h)
    if !want.Count
        return IsObject(win) ? (win.Destroy(), win := "") : 0
    if !IsObject(win) {
        win := Gui("-Caption +ToolWindow +AlwaysOnTop -DPIScale +E0x20 +E0x08000000 +E0x80000", "RLTools keep")
        win.BackColor := "000000"
        DllCall("SetLayeredWindowAttributes", "ptr", win.Hwnd, "uint", 0, "uchar", 1, "uint", 2)
        win.Show("NoActivate x0 y0 w2 h2")
    }
    for h in want
        if !have.Has(h) && !DllCall("dwmapi\DwmRegisterThumbnail", "ptr", win.Hwnd, "ptr", h, "ptr*", &id := 0) && id {
            NumPut("uint", 0x1D, props, 0), NumPut("int", 0, "int", 0, "int", 2, "int", 2, props, 4), NumPut("uchar", 255, props, 36), NumPut("int", 1, "int", 1, props, 40)
            DllCall("dwmapi\DwmUpdateThumbnailProperties", "ptr", id, "ptr", props), have[h] := id
        }
}
