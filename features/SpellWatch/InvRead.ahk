#Include %A_LineFile%\..\..\..\core\Ocr.ahk
#Include %A_LineFile%\..\..\BarOverlay\InvColourLogic.ahk
IRSee(grab, cx, cy, cw, ch) {
    b := IVBox(cx, cy, cw, ch), gr := grab(b.x, b.y, b.w, b.h), r := IVLook(gr, ""), places := []
    for c in r.cards
        if c.y > r.t && c.y + 62 < r.b
            places.Push({x: b.x + c.x, y: b.y + c.y, w: 66, h: 66, sure: true, sel: c.sel})
    return IRRead(gr, b.x, b.y, places)
}
IRSize(cw, ch) => {cols: Max(1, (cw // 2 - 16) // 70), rows: Max(1, (ch // 2 - 5) // 70)}
IRCards(cx, cy, cw, ch) {
    out := [], n := IRSize(cw, ch), g := IRGrid(cx, cy, cw, ch)
    loop n.rows {
        r := A_Index - 1
        loop n.cols
            out.Push({x: g.x + (A_Index - 1) * 70, y: g.y + r * 70, w: 66, h: 66})
    }
    return out
}
IRGrid(cx, cy, cw, ch) => (n := IRSize(cw, ch), {x: cx + cw // 4 + 12, y: cy + ch - 68 - ch // 2, w: (n.cols - 1) * 70 + 66, h: (n.rows - 1) * 70 + 66})
IRBeige(c) => Abs((c >> 16 & 255) - 215) < 26 && Abs((c >> 8 & 255) - 203) < 26 && Abs((c & 255) - 191) < 26
IRIsCard(gr, px, py) {
    n := 0
    for p in [[10, 10], [56, 10], [10, 56], [56, 56], [33, 8], [8, 33], [58, 33]]
        if px + p[1] < gr.w && py + p[2] < gr.h
            n += IRBeige(NumGet(gr.buf, ((py + p[2]) * gr.w + px + p[1]) * 4, "uint"))
    return n >= 3
}
IRLetters(words) {
    n := 0
    for wd in words
        if !RegExMatch(wd.text, "^[xX×]?\d+$")
            n += StrLen(RegExReplace(wd.text, "[^\p{L}]"))
    return n
}
IRPaper(gr, x, y, w, h) {
    n := Map(), best := 0xFFD7CBBF, most := 0
    loop w // 2 {
        for yy in [y, y + 1, y + h - 2] {
            c := NumGet(gr.buf, (yy * gr.w + x + (A_Index - 1) * 2) * 4, "uint") | 0xFF000000
            n[c] := n.Get(c, 0) + 1
            if n[c] > most
                most := n[c], best := c
        }
    }
    return best
}
IRRead(gr, gx, gy, places) {
    cards := []
    for p in places {
        px := p.x - gx, py := p.y - gy
        if px >= 0 && py >= 0 && px + 62 <= gr.w && py + 62 <= gr.h && (p.HasOwnProp("sure") || IRIsCard(gr, px, py))
            cards.Push({name: "", x: p.x, y: p.y, w: p.w, h: p.h, words: []})
    }
    for c in cards {
        px := Max(0, c.x - gx - 2), py := c.y - gy + 2, ow := Min(70, gr.w - px), one := {w: ow, h: 58, buf: Buffer(ow * 58 * 4)}
        loop 58
            DllCall("RtlMoveMemory", "ptr", one.buf.Ptr + (A_Index - 1) * ow * 4, "ptr", gr.buf.Ptr + ((py + A_Index - 1) * gr.w + px) * 4, "uptr", ow * 4)
        if IsObject(r := OCRRead(one, 3))
            c.words := r.words
        px := c.x - gx + 4, py := c.y - gy + 4, iw := Min(58, gr.w - px), ih := Min(54, gr.h - py), m := 12
        ow := iw + 2 * m, oh := ih + 2 * m, two := {w: ow, h: oh, buf: Buffer(ow * oh * 4)}
        paper := IRPaper(gr, px, py, iw, ih)
        loop ow * oh
            NumPut("uint", paper, two.buf, (A_Index - 1) * 4)
        loop ih
            DllCall("RtlMoveMemory", "ptr", two.buf.Ptr + ((m + A_Index - 1) * ow + m) * 4, "ptr", gr.buf.Ptr + ((py + A_Index - 1) * gr.w + px) * 4, "uptr", iw * 4)
        if IsObject(r := OCRRead(two, 3)) && IRLetters(r.words) > IRLetters(c.words)
            c.words := r.words
        ws := c.words
        loop ws.Length - 1 {
            i := A_Index
            loop ws.Length - i
                if ws[A_Index].y > ws[A_Index + 1].y + 4 || Abs(ws[A_Index].y - ws[A_Index + 1].y) <= 4 && ws[A_Index].x > ws[A_Index + 1].x
                    t := ws[A_Index], ws[A_Index] := ws[A_Index + 1], ws[A_Index + 1] := t
        }
        for wd in ws
            if !RegExMatch(wd.text, "^[xX×]?\d+$")
                c.name .= (c.name = "" ? "" : " ") wd.text
        c.DeleteProp("words")
    }
    return cards
}
