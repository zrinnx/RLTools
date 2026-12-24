global TDTabW := 30, TDLap := 3, TDocks := Map()

class TabDock {
    __New(o) {
        this.win := o.win, this.pic := o.pic, this.size := o.size, this.render := o.render, this.section := o.section
        this.label := o.label, this.art := o.HasOwnProp("art") ? o.art : "", this.pal := o.HasOwnProp("pal") ? o.pal : Map()
        this.onFree := o.HasOwnProp("onFree") ? o.onFree : ""
        this.side := "", this.x := 0, this.y := 0, this.s := 0.0, this.from := 0.0, this.t := 0, this.open := false, this.fit := "", this.area := [0, 0, 0, 0], this.hot := false
        this.tabH := Max(70, 22 + StrLen(this.label) * 13 + 26), this.stepFn := ObjBindMethod(this, "Step")
        TDocks[this.win.Hwnd] := this
    }
    static Fit(side, y, l, t, r, b, w, h, tabH) {
        lap := TDTabW - TDLap
        if side ~= "T|B" {
            left := Max(l, Min(r - w, y - w // 2)), tx := Max(0, Min(w - tabH, y - tabH // 2 - left))
            return {win: [left, side = "T" ? t : b - h - lap, w, h + lap], tab: [tx, side = "T" ? h - TDLap : 0, tabH, TDTabW], body: [0, side = "T" ? 0 : lap, w, h]}
        }
        top := Max(t, Min(b - h, y - h // 2)), ty := Max(0, Min(h - tabH, y - tabH // 2 - top))
        return {win: [side = "L" ? l : r - w - lap, top, w + lap, h], tab: [side = "L" ? w - TDLap : 0, ty, TDTabW, tabH], body: [side = "L" ? 0 : lap, 0, w, h]}
    }
    Saved() => IniRead(RLTINI, this.section, "EdgeAt", "")
    Save(v := "") => IniWrite(v = "" ? this.x "," this.y "," this.side : v, RLTINI, this.section, "EdgeAt")
    Start() {
        if this.side != ""
            return true
        if (v := this.Saved()) = "off"
            return false
        if IsObject(at := EDWhere(v)) && at.side ~= "L|R|T|B"
            this.side := at.side, this.x := at.x, this.y := at.y
        else
            c := KCClient(), this.side := "R", this.x := c.x + c.w - 10, this.y := c.y + c.h * 35 // 100
        return true
    }
    Flat() => this.side ~= "T|B"
    K() => PSk(this.win.Hwnd)
    Out(v*) {
        k := this.K()
        for i, n in v
            v[i] := Round(n * k)
        return v
    }
    Shift() {
        sz := this.size.Call(), d := Round((1 - this.s) * ((this.Flat() ? sz[2] : sz[1]) - TDLap))
        return this.side ~= "L|T" ? -d : d
    }
    Show(open := "") {
        if open != ""
            this.open := open
        SetTimer(this.stepFn, 0), this.s := this.open ? 1.0 : 0.0
        this.Place(true)
    }
    Place(show := false) {
        PSSet(this.win.Hwnd, k := PSAt(this.x, this.y))
        EDArea(this.x, this.y, &l, &t, &r, &b), this.area := [l, t, r, b], at := this.Flat() ? this.x : this.y
        if k != 1
            at := Round(at / k), l := Round(l / k), t := Round(t / k), r := Round(r / k), b := Round(b / k)
        sz := this.size.Call(), this.fit := TabDock.Fit(this.side, at, l, t, r, b, sz[1], sz[2], this.tabH), w := this.fit.win, o := this.Out(w*)
        this.render.Call(), this.Move()
        DllCall("SetWindowPos", "ptr", this.win.Hwnd, "ptr", -1, "int", o[1], "int", o[2], "int", o[3], "int", o[4], "uint", 0x10)
        if show
            this.win.Show("NA x" o[1] " y" o[2] " w" w[3] " h" w[4])
    }
    Move() {
        d := this.Shift(), flat := this.Flat(), dx := flat ? 0 : d, dy := flat ? d : 0, q := this.fit.tab, p := this.fit.body, o := this.s > 0 ? 8 : 0
        rgn := flat ? RLRgn(q[1], q[2] + dy - (this.side = "T" ? o : 0), q[3], q[4] + o) : RLRgn(q[1] + dx - (this.side = "L" ? o : 0), q[2], q[3] + o, q[4])
        if this.s > 0 {
            part := RLRgn(p[1] + dx, p[2] + dy, p[3], p[4])
            DllCall("CombineRgn", "ptr", rgn, "ptr", rgn, "ptr", part, "int", 2), DllCall("DeleteObject", "ptr", part)
        }
        DllCall("SetWindowPos", "ptr", this.pic.Hwnd, "ptr", 0, "int", Round(dx * this.K()), "int", Round(dy * this.K()), "int", 0, "int", 0, "uint", 0x15)
        PSRgn(this.win.Hwnd, rgn)
        try ANEdge(this.win, this.side, this.Out(this.fit.win*), this.area, this.Out(q*), this.s > 0 ? this.Out(p*) : [0, 0, 0, 0], this.Out(dx)[1], this.Out(dy)[1], this.s = 0)
    }
    Slide(open := "") {
        this.open := open = "" ? !this.open : open, this.from := this.s, this.t := A_TickCount, this.s := Max(this.s, 0.001)
        this.render.Call()
        SetTimer this.stepFn, 10
    }
    Step() {
        f := Min(1, (A_TickCount - this.t) / 190), f := 1 - (1 - f) ** 3
        this.s := this.from + ((this.open ? 1 : 0) - this.from) * f
        if f >= 1 || this.side = ""
            SetTimer(this.stepFn, 0), this.s := this.open ? 1.0 : 0.0
        if this.side = ""
            return
        this.Move()
        if this.s = 0 || this.s = 1
            this.render.Call()
    }
    At(mx, my) {
        if this.side = "" || !IsObject(this.fit)
            return ""
        k := this.K()
        if k != 1
            mx := Floor(mx / k), my := Floor(my / k)
        x := mx - this.fit.win[1] - (this.Flat() ? 0 : this.Shift()), y := my - this.fit.win[2] - (this.Flat() ? this.Shift() : 0), q := this.fit.tab
        return x >= q[1] && x < q[1] + q[3] && y >= q[2] && y < q[2] + q[4] ? "tab" : "body"
    }
    InBody(&x, &y) {
        if this.side = ""
            return true
        if this.s < 1 || !IsObject(this.fit)
            return false
        x -= this.fit.body[1], y -= this.fit.body[2]
        return x >= 0 && y >= 0 && x < this.fit.body[3] && y < this.fit.body[4]
    }
    Grab(tab) {
        CoordMode "Mouse", "Screen"
        MouseGetPos &sx, &sy
        moved := false, lx := sx, ly := sy, dy := this.Flat() ? 0 : sy - this.y, dx := this.Flat() ? sx - this.x : 0
        EDArea(sx, sy, &l, &t, &r, &b), s0 := this.side, far0 := TabDock.Far(s0, sx, sy, l, t, r, b)
        while GetKeyState("LButton", "P") {
            MouseGetPos &mx, &my
            if (moved || Abs(mx - sx) > 4 || Abs(my - sy) > 4) && (!moved || mx != lx || my != ly) {
                moved := true, lx := mx, ly := my
                EDArea(mx, my, &l, &t, &r, &b), side := ELNearest(mx, my, l, t, r, b), far := TabDock.Far(side, mx, my, l, t, r, b)
                if far - (side = s0 ? far0 : 0) > 110 {
                    this.Save("off"), this.Free()
                    if this.onFree
                        this.onFree.Call(mx, my)
                    return PostMessage(0xA1, 2, , , this.win)
                }
                if side ~= "T|B"
                    this.side := side, this.x := mx - dx, this.y := my
                else
                    this.side := side, this.x := mx, this.y := my - dy
                this.Place()
            }
            Sleep 10
        }
        if moved
            this.Save()
        else if tab
            this.Slide()
    }
    static Far(side, x, y, l, t, r, b) => side = "L" ? x - l : side = "R" ? r - x : side = "T" ? y - t : b - y
    Free() {
        SetTimer(this.stepFn, 0)
        this.side := "", this.s := 0.0, this.open := false
        DllCall("SetWindowPos", "ptr", this.pic.Hwnd, "ptr", 0, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x15)
        sz := this.size.Call()
        try ANShape(this.win, [0, 0, 0, 0], [0, 0, sz[1], sz[2]])
    }
    Dropped() {
        if this.side != "" || !DllCall("IsWindowVisible", "ptr", this.win.Hwnd)
            return false
        WinGetPos &x, &y, &w, &h, this.win
        EDArea(x + w // 2, y + h // 2, &l, &t, &r, &b)
        if (side := EDSnap(x, y, w, h, l, t, r, b)) = ""
            return false
        this.side := side, this.x := side = "L" ? l + 10 : side = "R" ? r - 10 : x + w // 2, this.y := side = "T" ? t + 10 : side = "B" ? b - 10 : y + h // 2
        this.Save(), this.Show(true)
        return true
    }
    Canvas(&g) {
        sz := this.size.Call(), flat := this.Flat()
        this.cw := sz[1] + (flat ? 0 : TDTabW - TDLap), this.ch := sz[2] + (flat ? TDTabW - TDLap : 0)
        return RLTCanvas(this.cw, this.ch, &g, 0, this.pic)
    }
    Showing() => this.side = "" || this.open || this.s > 0
    Body(g) {
        q := this.fit.tab, p := this.fit.body
        if this.Flat()
            RLChamfer(g, q[1], q[2] - (this.side = "B" ? 0 : 8), q[3], q[4] + 8, 4, RL.panel)
        else
            RLChamfer(g, q[1] - (this.side = "L" ? 8 : 0), q[2], q[3] + 8, q[4], 4, RL.panel)
        DllCall("gdiplus\GdipTranslateWorldTransform", "ptr", g, "float", p[1], "float", p[2], "int", 0)
    }
    Unbody(g) => DllCall("gdiplus\GdipTranslateWorldTransform", "ptr", g, "float", -this.fit.body[1], "float", -this.fit.body[2], "int", 0)
    DrawTab(g) {
        q := this.fit.tab, x := q[1], y := q[2], w := q[3], h := q[4], hot := this.hot, o := this.open || this.s > 0 ? 8 : 0, s := this.side, ink := hot ? 0xFFFFFFFF : RL.gold
        DllCall("gdiplus\GdipSetClipRectI", "ptr", g, "int", x, "int", y, "int", w, "int", h, "int", 0)
        RLFrame(g, s = "L" ? x - o : x, s = "T" ? y - o : y, w + (this.Flat() ? 0 : o), h + (this.Flat() ? o : 0), false)
        if hot
            RLChamfer(g, x + 5, y + 5, w - 10, h - 10, 2, 0xFF46341F)
        DllCall("gdiplus\GdipResetClip", "ptr", g)
        out := (s = "L") != this.open
        if this.Flat() {
            ax := x + 8
            if this.art
                RLPixelArt(g, this.art, ax, y + h // 2 - this.art.Length // 2 * 1 - 4, 1, this.pal), ax += StrLen(this.art[1]) + 6
            RLText(g, this.label, ax, y, w - (ax - x) - 22, h, 12, ink, 0)
            RLPixelArt(g, (s = "T") = this.open ? ["..K..", ".KKK.", "KKKKK"] : ["KKKKK", ".KKK.", "..K.."], x + w - 16, y + h // 2 - 3, 2, Map("K", RL.copper))
            return
        }
        yy := y + 8
        if this.art
            RLPixelArt(g, this.art, x + (w - StrLen(this.art[1])) // 2, yy, 1, this.pal), yy += this.art.Length + 4
        for i, c in StrSplit(this.label)
            RLText(g, c, x, yy + (i - 1) * 13, w, 15, 12, ink)
        RLPixelArt(g, out ? ["K..", "KK.", "KKK", "KK.", "K.."] : ["..K", ".KK", "KKK", ".KK", "..K"], x + w // 2 - 3, y + h - 17, 2, Map("K", RL.copper))
    }
}
