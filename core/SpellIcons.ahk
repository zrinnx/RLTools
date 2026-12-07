; ============================================================================
;  SpellIcons - the approved pixel art (2026-11-29): spell icons, the animated checkmark, the spinning book
;  and the sword brackets. No backgrounds: everything draws straight onto a transparent canvas.
;  Style samples: docs/superpowers/samples/ (spell-icons-sample, sword-brackets-sample).
;    SIHas(name) / SINames() / SIArt(name)        16x16 icons; snap = same icon + gold spark
;    SIDraw(g, name, x, y, sc, snap := false)     unknown name -> its first 2 letters, no background
;    SICheckArt(frame) / SICheck(g, x, y, sc, frame)   frame 1..4 draws in left to right
;    SIBookArt(frame) / SIBook(g, x, y, sc, frame)     frame 1..8, 13x9 cell
;    SISwordArt(bladeLen, hiltLeft) / SISwordLen(bladeLen) / SISword(g, x, y, bladeLen, hiltLeft, sc)
;    SIArrowArt(bladeLen, fletchLeft) / SIArrow(...)   the snap brackets' arrow, as long as the sword
;    SISpine(g, x, y1, y2, sc)                    copper spine joining a pair, a mini tick through its middle
;  Needs core/RLStyle.ahk.
; ============================================================================

global SIPal := Map("K", RL.dark, "W", 0xFFFFFFFF
    , "p", 0xFF5B3FA8, "P", 0xFF9370DB, "v", 0xFF2C1F4A, "w", 0xFFD9CCFF          ; purple (Trahere, Tenebris)
    , "i", 0xFFA8A8B4, "I", 0xFFE2E2EA, "h", 0xFFC4C4CE, "D", 0xFFF2F2F8          ; Gate: white portal, light greys (user)
    , "r", 0xFFBA2A12, "o", 0xFFF07A1A, "y", 0xFFFFD34A                           ; Ignis: fire
    , "c", 0xFFA9E4E8, "C", 0xFF5FB4C4                                            ; Snarvindur: wind
    , "b", 0xFF8FD3F5, "B", 0xFF3F8FC9                                            ; Gelidus: ice
    , "s", 0xFFFFE066, "S", 0xFFC99A1E                                            ; gold (Sagitta Sol, beehive)
    , "k", 0xFF9CF07A, "J", 0xFF3E9A30                                            ; Celeritas: green lightning (user)
    , "n", 0xFF8A5A33, "N", 0xFF5E3B20, "q", 0xFFFFF8EE, "l", 0xFFD2BFA0          ; book
    , "m", 0xFFE05AA8, "M", 0xFF8A2A6A                                            ; Trickstus, Hystericus: magenta
    , "g", 0xFFB8B0A4, "G", 0xFF6E665C                                            ; Armis: steel
    , "e", 0xFFA0703C, "E", 0xFF5E3E1E, "j", 0xFF6FA040                           ; Scrupus, Viribus: earth, moss
    , "u", 0xFFE6F2FF, "U", 0xFF8A90A8, "a", 0x7098D0FF                           ; glow, snowman shade, Contrarium's see-through dome
    , "t", 0xFF7FE8FF, "T", 0xFF2F80C0                                            ; Percutiens: blue lightning
    , "x", 0xFFE0303C, "X", 0xFF801020                                            ; Nocere: hurt
    , "z", 0xFF2A1E44, "Z", 0xFF7A5FC0                                            ; Tenebris: darkness
    , "A", 0xFFC8A030, "F", 0xFF8A6A14                                            ; Igelti: dark-yellow beehive (user)
    , "*", 0xFFFFDDA2)                                                            ; snap spark (gold)
global SICheckPal := Map("K", RL.dark, "e", RL.copper, "f", RL.fill)
global SISwordPal := Map("K", RL.dark, "e", RL.copper, "E", RL.copperIn, "f", RL.fill, "s", RL.shade, "q", RL.selFill
    , "*", RL.gold, "n", 0xFF8A5A33, "N", 0xFF5E3B20, "g", 0xFFBA0000, "W", 0xFFFFFFFF)
global SISpark := ["..K..", ".K*K.", "K*W*K", ".K*K.", "..K.."]
global SIIcons := Map()
global SICheckRows := [], SIBooks := []
SIInitArt()

SIInitArt() {
    global SICheckRows, SIBooks
    SIIcons["Gate"] := [
        "......KKKK......",
        "....KKiiiiKK....",
        "...KiiIIIIiiK...",
        "..KiIIKKKKIIiK..",
        ".KiIKKhhhhKKIiK.",
        ".KiIKhhDDhhKIiK.",
        "KiIKhhDWWDhhKIiK",
        "KiIKhDWWWWDhKIiK",
        "KiIKhDWWWWDhKIiK",
        "KiIKhhDWWDhhKIiK",
        ".KiIKhhDDhhKIiK.",
        ".KiIKKhhhhKKIiK.",
        "..KiIIKKKKIIiK..",
        "...KiiIIIIiiK...",
        "....KKiiiiKK....",
        "......KKKK......"]
    SIIcons["Ignis"] := [
        ".......K........",
        "......KrK.......",
        "......KrrK......",
        ".....KrorK...K..",
        "....KrooorK.KrK.",
        "....KroyyorKKrK.",
        "...KroyyyorrrrK.",
        "..KKroyWyyoorrK.",
        "..KrroyWWyyoorK.",
        ".KrooyyWWWyyorK.",
        ".KroyyWWWWWyorK.",
        ".KroyyWWWWWyyrK.",
        "..KroyyWWWyyrK..",
        "..KrrooyyyoorK..",
        "...KKrrrrrrKK...",
        ".....KKKKKK....."]
    SIIcons["Snarvindur"] := [
        "................",
        "..........K.....",
        "..........KK....",
        ".KKKK.....KcK...",
        "KccCCK....KccK..",
        ".KKKK.KKKKKcccK.",
        ".....KccccccccWK",
        "KKKK.KCCCCCCccWK",
        "KcCCK.KKKKKcccK.",
        ".KKK......KccK..",
        "..........KcK...",
        "..KKKKK...KK....",
        ".KccCCCK..K.....",
        "..KKKKK.........",
        "................",
        "................"]
    SIIcons["Gelidus"] := [
        ".......KK.......",
        "......KbbK......",
        "..KK..KbbK..KK..",
        "..KbK.KbbK.KbK..",
        "...KbKKbbKKbK...",
        "....KbbWWbbK....",
        ".KKKKbWBBWbKKKK.",
        "KbbbbWBWWBWbbbbK",
        "KbbbbWBWWBWbbbbK",
        ".KKKKbWBBWbKKKK.",
        "....KbbWWbbK....",
        "...KbKKbbKKbK...",
        "..KbK.KbbK.KbK..",
        "..KK..KbbK..KK..",
        "......KbbK......",
        ".......KK......."]
    SIIcons["Celeritas"] := [
        ".........KKKKK..",
        "........KkkkkK..",
        ".......KkkkJK...",
        "......KkkkJK....",
        ".....KkkkJK.....",
        "....KkkkJKKKKK..",
        "...KkWkkkkkkkK..",
        "..KKKKKKkkkJK...",
        ".......KkkJK....",
        "......KkkJK.....",
        ".....KkkJK......",
        "....KkJK........",
        "...KkJK.........",
        "...KJK..........",
        "...KK...........",
        "................"]
    SIIcons["Trickstus"] := [
        "................",
        "..KK........KK..",
        ".KmMK......KMmK.",
        ".KmmMKKKKKKMmmK.",
        "..KmmmmmmmmmmK..",
        "..KmmmmmmmmmmK..",
        ".KmmKKmmmmKKmmK.",
        ".KmKWWKmmKWWKmK.",
        ".KmmKKmmmmKKmmK.",
        ".KmmmmmmmmmmmmK.",
        ".KmKmmmmmmmmKmK.",
        "..KmKKmmmmKKmK..",
        "..KmmmKKKKmmmK..",
        "...KMmmmmmmmK...",
        "....KKMMMMKK....",
        "......KKKK......"]
    SIIcons["Sagitta Sol"] := [
        "...KK...........",
        "..KyyK..........",
        "..KsyyK.........",
        "..KsKyyK........",
        "..KsKKyK........",
        "..KsKKyyK...K...",
        "..KsK.KyK..KyK..",
        "..KsKKKyKKKKyyK.",
        ".KsssssssssssWyK",
        "..KsKKKyKKKKyyK.",
        "..KsK.KyK..KyK..",
        "..KsKKyyK...K...",
        "..KsKKyK........",
        "..KsKyyK........",
        "..KsyyK.........",
        "..KyyK.........."]
    SIIcons["Scrupus"] := [
        ".......KK.......",
        "......KEEK......",
        "......KeEK......",
        "....KKKeEKKK....",
        "...KjjeeeEjjK...",
        "....KKjeeEKK....",
        ".....KeejEK.....",
        ".....KeeeEK.....",
        ".....KejeEK.....",
        ".....KeeEEK.....",
        ".....KjeeEK.....",
        ".....KeeejK.....",
        ".....KeeeEK.....",
        "......KeEK......",
        "......KEK.......",
        ".......K........"]
    SIIcons["Viribus"] := [
        "................",
        "......KKKK......",
        ".....KeeeeK.....",
        ".....KeEeeK.....",
        ".....KeeeEK.....",
        ".KKK.KeeeEK.....",
        "KeeeKKeEeEK.....",
        "KeeeEKeeeEKKKKK.",
        "KeEeEKeeeEKeeeeK",
        "KeeeEKeEeEKeEeEK",
        "KeeeEKeeeEKeeeEK",
        "KeEeEKeeEEKeeEEK",
        "KeeeEKeeeEKeEeEK",
        "KeeEEKeeEEKeeEEK",
        "EEEEEEEEEEEEEEEE",
        "KKKKKKKKKKKKKKKK"]
    SIIcons["Velo"] := [
        "......KKKK......",
        "....KKbbbbKK....",
        "...KbbuuuubbK...",
        "..KbuuWWWWuubK..",
        ".KbuuWWWWWWuubK.",
        ".KbuWWWWWWWWubK.",
        "KbuuWWWWWWWWuubK",
        "KbuWWWWWWWWWWubK",
        "KbuWWWWWWWWWWubK",
        "KbuuWWWWWWWWuubK",
        ".KbuWWWWWWWWubK.",
        ".KbuuWWWWWWuubK.",
        "..KbuuWWWWuubK..",
        "...KbbuuuubbK...",
        "....KKbbbbKK....",
        "......KKKK......"]
    SIIcons["Telorum"] := [
        "....KKK.........",
        "...KWWWK........",
        "...KuKWWK.......",
        "...KuKKWWK......",
        "...KuK.KWKK.....",
        "...KuK.KWWuK....",
        "...KuK..KWuK....",
        "...KuK..KWuK....",
        "...KuK..KWuK....",
        "...KuK..KWuK....",
        "...KuK.KWWuK....",
        "...KuK.KWKK.....",
        "...KuKKWWK......",
        "...KuKWWK.......",
        "...KWWWK........",
        "....KKK........."]
    SIIcons["Armis"] := [
        "K..............K",
        "KgK..........KgK",
        ".KgK........KgK.",
        "..KgK......KgK..",
        "...KgK....KgK...",
        "....KgK..KgK....",
        ".....KgKKgK.....",
        "......KgGK......",
        "......KGgK......",
        ".....KgKKGK.....",
        "..K.KgK..KGK.K..",
        "..KnKK....KKnK..",
        "...KnK....KnK...",
        "..KnKnK..KnKnK..",
        ".KnK.KK..KK.KnK.",
        ".KK..........KK."]
    SIIcons["Trahere"] := [
        ".....KKKKKK.....",
        "...KKPPPPPPKK...",
        "..KPPppppppPPK..",
        ".KPppKKKKKKppPK.",
        ".KPpKPPPPPPKpPK.",
        "KPpKPppppppPKpPK",
        "KPpKPpKKKKpPKpPK",
        "KPpKPpKWWKpPK.PK",
        "KPpKPpKWWKpPK.PK",
        "KPpK.pKKKKpPKpPK",
        "KPpK.PpppppPKpPK",
        ".KPpKPPPPPPKpPK.",
        ".KPppKKKKKKppPK.",
        "..KPPppppppPPK..",
        "...KKPPPPPPKK...",
        ".....KKKKKK....."]
    SIIcons["Nocere"] := [
        "................",
        "..KKKK....KKKK..",
        ".KxWWxK..KxxxxK.",
        "KxWxxxxKKxxxxXxK",
        "KxWxxxxxKxxxxXxK",
        "KxxxxxxKxxxxxXxK",
        "KxxxxxxxKxxxxXxK",
        ".KxxxxxKxxxxxXK.",
        ".KxxxxxxKxxxXxK.",
        "..KxxxxKxxxXxK..",
        "...KxxxxKxXxK...",
        "....KxxKxXxK....",
        ".....KxxKXK.....",
        "......KxXK......",
        ".......KK.......",
        "................"]
    SIIcons["Manus Dei"] := [
        "....KrK..KrK....",
        "...KrorKKrorK...",
        "..KroorrroorrK..",
        ".KroooooooooorK.",
        "KrooyyyyyyyyoorK",
        "KroyyyyyyyyyyorK",
        "rooyyWWWWyyyyoor",
        "royyWWWWWWyyyoor",
        "royyWWWWWWyyyoor",
        "rooyyWWWWyyyyoor",
        "KroyyyyyyyyyyorK",
        "KrooyyyyyyyyoorK",
        ".KroooyyyyooorK.",
        "..KrrooooooorrK.",
        "...KKrrrrrrKKK..",
        ".....KKKKKK....."]
    SIIcons["Fimbulvetr"] := [
        "......KBK.......",
        ".....KBKBK......",
        "......KBK.......",
        ".....KBKBK......",
        "......KBK.......",
        "......KbK.......",
        "......KbK.......",
        ".....KbWbK......",
        "....KbWWWbK.....",
        "....KbWWWbK.....",
        ".....KbWbK......",
        ".K..K.KWK.K..K..",
        "KBKKbKKWKKbKKBK.",
        "KbBKbbKbKbbKBbK.",
        "BbbBbbBbBbbBbbBK",
        "BBBBBBBBBBBBBBBB"]
    SIIcons["Contrarium"] := [
        "................",
        "................",
        ".....KKKKKK.....",
        "...KKBBBBBBKK...",
        "..KBBaaaaaaBBK..",
        ".KBaaWWaaaaaaBK.",
        "KBaaWaaaaaaaaaBK",
        "KBaWaaaaaaaaaaBK",
        "BaaWaaaaaaaaaaaB",
        "BaaaaaaaaaaaaaaB",
        "BaaaaaaaaaaaaaaB",
        "BaaaaaaaaaaaaaaB",
        "BBBBBBBBBBBBBBBB",
        "KKKKKKKKKKKKKKKK",
        "................",
        "................"]
    SIIcons["Hoppa"] := [
        "......KWK.......",
        ".....KWWWK......",
        ".KKKKWWWWWKKKK..",
        "KcccccccccccccK.",
        ".KCCCCCCCCCCCK..",
        "..KKKKKKKKKKK...",
        "..KccccccccccK..",
        "...KCCCCCCCCK...",
        "....KKKKKKKK....",
        "....KccccccK....",
        ".....KCCCCK.....",
        "......KKKK......",
        ".....KcccK......",
        "......KccK......",
        ".......KcK......",
        "........K......."]
    SIIcons["Percutiens"] := [
        ".......KttttK...",
        "......KtWttK....",
        ".....KtWttK.....",
        "....KtWttKKK....",
        "...KtWttttttK...",
        "..KtttttttTK....",
        "...KKKKttTK.....",
        ".....KttTKKK....",
        "....KtttttttK...",
        ".....KKKttTK....",
        "......KttTK.....",
        ".....KtTKK......",
        "....KtTK........",
        "...KTKK.........",
        "....K...........",
        "................"]
    SIIcons["Hystericus"] := [
        ".......K........",
        "...K..KmK...K...",
        "..KmKKKmmKKKmK..",
        "...KmmKmmKmmK...",
        "..KKmmmmmmmmKK..",
        ".KmmmmMMMMmmmmK.",
        ".KKmmmMWWMmmmKK.",
        "KmmmmMWWWWMmmmmK",
        ".KKmmmMWWMmmmKK.",
        ".KmmmmMMMMmmmmK.",
        "..KKmmmmmmmmKK..",
        "...KmmKmmKmmK...",
        "..KmKKKmmKKKmK..",
        "...K..KmK...K...",
        ".......K........",
        "................"]
    SIIcons["Tenebris"] := [
        ".....KKKKK......",
        "...KKZZZZZK.....",
        "..KZZzzzzzZK....",
        ".KZzzzzzzzK.....",
        "KZzzzzzzKK......",
        "KZzzzzzK.....K..",
        "KZzzzzzK....KWK.",
        "KZzzzzzK...KWWWK",
        "KZzzzzzK....KWK.",
        "KZzzzzzzKK...K..",
        ".KZzzzzzzzK.....",
        "..KZZzzzzzZK....",
        "...KKZZZZZK.....",
        ".....KKKKK......",
        "................",
        "................"]
    SIIcons["Ferula"] := [
        ".....KKKKK......",
        "....KWrrWWK.....",
        "...KrWKKKrWK....",
        "...KWK...KrK....",
        "...KK....KWK....",
        ".........KrK....",
        ".........KWK....",
        ".........KrK....",
        ".........KWK....",
        "........KrK.....",
        "........KWK.....",
        "........KrK.....",
        ".......KWK......",
        ".......KrK......",
        ".......KWK......",
        "........K......."]
    SIIcons["Vir Nivis"] := [
        "......KKKK......",
        ".....KvvvvK.....",
        ".....KvvvvK.....",
        "....KvvvvvvK....",
        ".....KWWWWK.....",
        "....KWKWWKWK....",
        "....KWWWoooK....",
        ".....KWWWWK.....",
        "....KrrrrrrK....",
        "...KWWWWWWWWK...",
        "..KWWWWWKWWWWK..",
        "..KWWWWWWWWWUK..",
        "..KWWWWWKWWWUK..",
        "...KWWWWWWWUK...",
        "....KUUUUUUK....",
        ".....KKKKKK....."]
    SIIcons["Sraunus"] := [
        "...KKKKKKKKK....",
        ".KKKSSSSSSSKK...",
        "KKSSSKKKKKSSKK..",
        "KSSKKK...KKSSKK.",
        "KSKK......KKSsK.",
        "KSK.KKKKKKKKssK.",
        "KKKKKyyyyyKKKsK.",
        "...KsyKKyyK.KsK.",
        "...KsyKKyKKKKsK.",
        "...KsyKKKKKKssK.",
        "...KssKKKKKssKK.",
        "KKKKKsssKKsssK..",
        "KSK.KKsssssKKK..",
        "KKK..KKKKKKK....",
        "................",
        "................"]
    ; event spells (user, 2026-11-30)
    SIIcons["Nosferatus"] := [
        "......KKKK......",
        ".....KnnnnK.....",
        "....KnnnnnnK....",
        "...KnnnSSnnNK...",
        "..KnnnSSSSnnNK..",
        "..KnnnnSSnnnNK..",
        "..KnnnnSSnnnNK..",
        "..KnnnnSSnnnNK..",
        "...KnnnSSnnNK...",
        "...KnnnnnnnNK...",
        "....KnnnnnNK....",
        "....KnnnnnNK....",
        ".....KnnnNK.....",
        ".....KnnnNK.....",
        "......KKKK......",
        "................"]
    SIIcons["Gourdus"] := [
        "....KJK.........",
        ".....KJK........",
        ".KKKKKKKK.......",
        "KooroorooK......",
        "KooroorooK......",
        "KooroorooK..KJK.",
        "KooroorooK.KKKK.",
        "KooroorooKKoroK.",
        ".KKKKKKKK.KoroK.",
        "...jj.jj..KoroK.",
        "..j..j..jj.KKKK.",
        ".j......jjjj....",
        "................",
        "................",
        "................",
        "................"]
    SIIcons["Vaskas"] := [
        "..o....o....o...",
        ".oyo..oyo..oyo..",
        ".KqK..KqK..KqK..",
        ".KqK..KqK..KqK..",
        ".KqK..KqK..KqK..",
        ".KgK..KgK..KgK..",
        ".KgKKKKgKKKKgK..",
        ".KgggggggggggK..",
        ".KKKKKKgKKKKKK..",
        "......KgK.......",
        "......KgK.......",
        "......KGK.......",
        "......KgK.......",
        "......KGK.......",
        "......KgK.......",
        "......KKK......."]
    SIIcons["Dulciferus"] := [
        "......KxxK......",
        ".....KKxxKK.....",
        "...KKmmKKssKK...",
        "..KmmmmWWssssK..",
        ".KmmmmmWWsssssK.",
        ".KmmmmmWWsssssK.",
        "KmmmmmmWWssssssK",
        "KWWWWWWKKWWWWWWK",
        "KWWWWWWKKWWWWWWK",
        "KkkkkkkWWbbbbbbK",
        ".KkkkkkWWbbbbbK.",
        ".KkkkkkWWbbbbbK.",
        "..KkkkkWWbbbbK..",
        "...KKkkWWbbKK...",
        ".....KKKKKK.....",
        "................"]
    SIIcons["Virejas"] := [
        ".....KKKKKK.....",
        "....KeeeeeeK....",
        "....KeKeeKeK....",
        "....KeeeeeeK....",
        ".....KeeeeK.....",
        ".KKKKeeeeeeKKKK.",
        "KWeeeeexxeeeeeWK",
        "KWeeeeeeeeeeeeWK",
        ".KKKKeexxeeKKKK.",
        "....KeeeeeeK....",
        "...KeeeKKeeeK...",
        "..KeeeK..KeeeK..",
        ".KWeeeK..KeeeWK.",
        ".KKKKK....KKKKK.",
        "................",
        "................"]
    SIIcons["Igelti"] := [
        "................",
        ".......KK..KyK..",
        "......KAAK......",
        ".....KFFFFK.....",
        "....KAAAAAAK....",
        "....KFFFFFFK....",
        "...KAAAAAAAAK...",
        "...KFFFKKFFFK...",
        "..KAAAKKKKAAAK..",
        "..KFFFKKKKFFFK..",
        "..KAAAAAAAAAAK..",
        "...KFFFFFFFFK...",
        "....KKKKKKKK....",
        "................",
        "................",
        "................"]
    SIIcons["Zidinys"] := [
        "................",
        "................",
        ".......y........",
        ".......oo.......",
        ".N....oyyo....N.",
        "..Nqq.oyyo.qqN..",
        "...qqroyyorqq...",
        ".....rroorr.....",
        "...KnnnnnnnnK...",
        "..KNKnnnnnnKNK..",
        "..KKNNNNNNNNKK..",
        "...qq......qq...",
        "..Nqq......qqN..",
        ".N............N.",
        "................",
        "................"]
    SIIcons["Munificus"] := [
        ".......u..u.....",
        "......u..u......",
        ".....KKKKKK.....",
        ".....KNNNNKK....",
        ".....KWWWWK.K...",
        ".....KWWWWKK....",
        "..KKKKKKKKKKKK..",
        "..KrrrrssrrrrK..",
        "..KKKKKKKKKKKK..",
        "...KrrrssrrrK...",
        "...KrrrssrrrK...",
        "...KssssssssK...",
        "...KrrrssrrrK...",
        "...KrrrssrrrK...",
        "...KKKKKKKKKK...",
        "................"]
    SIIcons["Convivium"] := [
        "................",
        ".....KKKKKK.....",
        "...KKeeeeeeKK...",
        "..KeeeEeeeeeeK..",
        ".WKeeeeeeeEeeKW.",
        ".KeeEeeeeeeeeeK.",
        ".KWWWWWWWWWWWWK.",
        "..KKKKKKKKKKKK..",
        "KrrrrrrrrrrrrrrK",
        "KrrrrrrrrrrrrrrK",
        "KWWWWWWWWWWWWWWK",
        "KKKKKKKKKKKKKKKK",
        "..KnK......KnK..",
        "..KnK......KnK..",
        "..KNK......KNK..",
        "..KKK......KKK.."]
    SICheckRows := [
        "...........KK.",
        "..........KefK",
        ".........KeffK",
        "........KeffK.",
        ".KK....KeffK..",
        "KefK..KeffK...",
        "KeffKKeffK....",
        ".KeffeffK.....",
        "..KefffK......",
        "...KefK.......",
        "....KK........"]
    bookFront := [
        ".KKK.....KKK.",
        "KqqqKK.KKqqqK",
        "KqlqqqKqqqlqK",
        "KqqllqKqllqqK",
        "KqlqqqKqqqlqK",
        "KqqllqKqllqqK",
        "KqqqqqKqqqqqK",
        ".KKnnKKKnnKK.",
        "...KKK.KKK..."]
    bookThreeQ := [
        "..KK...KK..",
        ".KqqK.KqqK.",
        ".KqlqKqlqK.",
        ".KqqlKlqqK.",
        ".KqlqKqlqK.",
        ".KqqlKlqqK.",
        ".KqqqKqqqK.",
        "..KnnKnnK..",
        "...KK.KK..."]
    bookSide := ["......K......", ".....KnK.....", ".....KnK.....", ".....KnK.....", ".....KNK.....", ".....KnK.....", ".....KnK.....", ".....KnK.....", "......K......"]
    bookBackQ := [
        "..KK...KK..",
        ".KnnK.KnnK.",
        ".KnnnKnnnK.",
        ".KnnnKnnnK.",
        ".KnnnNnnnK.",
        ".KnnnKnnnK.",
        ".KnnnKnnnK.",
        "..KnnKnnK..",
        "...KK.KK..."]
    bookBack := [
        ".KKK.....KKK.",
        "KnnnKK.KKnnnK",
        "KnnnnnKnnnnnK",
        "KnnnnnKnnnnnK",
        "KnnnnnNnnnnnK",
        "KnnnnnKnnnnnK",
        "KnnnnnKnnnnnK",
        ".KKnnKKKnnKK.",
        "...KKK.KKK..."]
        SIBooks := [bookFront, bookThreeQ, bookSide, bookBackQ, bookBack, bookBackQ, bookSide, bookThreeQ]
}

SINames() {
    n := []
    for k in SIIcons
        n.Push(k)
    return n
}
SIHas(name) => SIIcons.Has(name) ? 1 : 0
SIArt(name) => SIIcons.Has(name) ? SIIcons[name] : ""

SIDraw(g, name, x, y, sc, snap := false) {
    if SIIcons.Has(name)
        RLPixelArt(g, SIIcons[name], x, y, sc, SIPal)
    else
        RLText(g, SubStr(name, 1, 2), x - 2 * sc, y, 20 * sc, 16 * sc, 9 * sc, RL.fill, 1)
    if snap
        RLPixelArt(g, SISpark, x + 11 * sc, y, sc, SIPal)
}

SICheckArt(frame) {
    static cols := [4, 7, 10, 14]
    out := []
    for r in SICheckRows
        out.Push(SubStr(r, 1, cols[Max(1, Min(4, frame))]))
    return out
}
SICheck(g, x, y, sc, frame) => RLPixelArt(g, SICheckArt(frame), x, y, sc, SICheckPal)

; narrower book frames are centred in the 13-wide cell
SIBookArt(frame) {
    f := SIBooks[Mod(frame - 1, 8) + 1], pad := (13 - StrLen(f[1])) // 2, out := []
    for r in f
        out.Push(Format("{:" Max(pad, 1) "}", "") r)
    return pad ? out : f
}
SIBook(g, x, y, sc, frame) => RLPixelArt(g, SIBookArt(frame), x, y, sc, SIPal)

SISwordArt(bladeLen, hiltLeft := true) {
    pommel := [".....KKK...", "....K*W*K..", "....K***K..", ".....KKK..."]
    gripA := "...KnK...", gripB := "...KNK..."
    guard := ["..KKKKK..", ".KeeEeeK.", "KeEKgKEeK"]
    guard2 := "KK.....KK"                                   ; the curled tips, one column further
    blade := "..KqffsK.", fuller := "..KqEfsK."
    tip := ["...KfsK..", "....KK...", "........."]
    seq := []
    for c in pommel
        seq.Push(SubStr(c, 3, 9))
    loop 6
        seq.Push(Mod(A_Index, 2) ? gripA : gripB)
    for c in guard
        seq.Push(c)
    first := true
    loop bladeLen {
        c := A_Index > 3 && A_Index < bladeLen - 3 ? fuller : blade
        if A_Index = 1                                       ; curled tips sit over the first blade column
            c := "K" SubStr(c, 2, 7) "K"
        seq.Push(c)
    }
    for c in tip
        seq.Push(c)
    rows := []
    loop 9 {
        r := A_Index, line := ""
        for col in seq
            line .= SubStr(col, r, 1)
        rows.Push(hiltLeft ? line : SIReverse(line))
    }
    return rows
}
SIReverse(s) {
    out := ""
    loop parse s
        out := A_LoopField out
    return out
}
SISwordLen(bladeLen) => 4 + 6 + 3 + bladeLen + 3

; the snap brackets' arrow (user, 2026-11-30: snaps are arrows, like for a bow), as long as the sword with the same
; blade: gold-and-cream fletching where the sword's hilt is, a thin wooden shaft, a steel head pointing in
SIArrowArt(bladeLen, fletchLeft := true) {
    fletch := ["KK.....KK", "K*K...K*K", ".K*KnK*K.", "..KqnqK..", "..KqnqK..", "...KnK..."]
    head := ["..KKKKK..", "..KqqsK..", "...KqK...", "....K...."]
    seq := []
    for c in fletch
        seq.Push(c)
    loop SISwordLen(bladeLen) - fletch.Length - head.Length
        seq.Push(Mod(A_Index, 3) ? "...KnK..." : "...KNK...")
    for c in head
        seq.Push(c)
    rows := []
    loop 9 {
        r := A_Index, line := ""
        for col in seq
            line .= SubStr(col, r, 1)
        rows.Push(fletchLeft ? line : SIReverse(line))
    }
    return rows
}
SIArrow(g, x, y, bladeLen, fletchLeft, sc) => RLPixelArt(g, SIArrowArt(bladeLen, fletchLeft), x, y, sc, SISwordPal)
SISword(g, x, y, bladeLen, hiltLeft, sc) => RLPixelArt(g, SISwordArt(bladeLen, hiltLeft), x, y, sc, SISwordPal)

; the copper spine between a pair's crossguards (dark edge), with a mini tick through its middle
SISpine(g, x, y1, y2, sc) {
    RLChamfer(g, x, y1, 2 * sc + 2, y2 - y1, 0, RL.dark)
    RLChamfer(g, x + 1, y1, 2 * sc, y2 - y1, 0, RL.copper)
    my := (y1 + y2) // 2
    RLChamfer(g, x - 2, my - 1, 2 * sc + 6, 3, 0, RL.dark)
    RLChamfer(g, x - 1, my, 2 * sc + 4, 1, 0, RL.fill)
}
