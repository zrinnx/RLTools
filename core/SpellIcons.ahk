
global SIPal := Map("K", RL.dark, "W", 0xFFFFFFFF
    , "p", 0xFF5B3FA8, "P", 0xFF9370DB, "v", 0xFF2C1F4A, "w", 0xFFD9CCFF
    , "i", 0xFFA8A8B4, "I", 0xFFE2E2EA, "h", 0xFFC4C4CE, "D", 0xFFF2F2F8
    , "r", 0xFFBA2A12, "o", 0xFFF07A1A, "y", 0xFFFFD34A
    , "c", 0xFFA9E4E8, "C", 0xFF5FB4C4
    , "b", 0xFF8FD3F5, "B", 0xFF3F8FC9
    , "s", 0xFFFFE066, "S", 0xFFC99A1E
    , "k", 0xFF9CF07A, "J", 0xFF3E9A30
    , "n", 0xFF8A5A33, "N", 0xFF5E3B20, "q", 0xFFFFF8EE, "l", 0xFFD2BFA0
    , "m", 0xFFE05AA8, "M", 0xFF8A2A6A
    , "g", 0xFFB8B0A4, "G", 0xFF6E665C
    , "e", 0xFFA0703C, "E", 0xFF5E3E1E, "j", 0xFF6FA040
    , "u", 0xFFE6F2FF, "U", 0xFF8A90A8, "a", 0x7098D0FF
    , "t", 0xFF7FE8FF, "T", 0xFF2F80C0
    , "x", 0xFFE0303C, "X", 0xFF801020
    , "z", 0xFF2A1E44, "Z", 0xFF7A5FC0
    , "A", 0xFFC8A030, "F", 0xFF8A6A14
    , "*", 0xFFFFDDA2)
global SICheckPal := Map("K", RL.dark, "e", RL.copper, "f", RL.fill)
global SISwordPal := Map("K", RL.dark, "e", RL.copper, "E", RL.copperIn, "f", RL.fill, "s", RL.shade, "q", 0xFFFFF8EE
    , "*", RL.gold, "n", 0xFF8A5A33, "N", 0xFF5E3B20, "g", 0xFFBA0000, "W", 0xFFFFFFFF)
global SISpark := ["..K..", ".K*K.", "K*W*K", ".K*K.", "..K.."]
global SISparkBig := ["....K....", "...K*K...", "..K*W*K..", ".K*WWW*K.", "K*WWWWW*K", ".K*WWW*K.", "..K*W*K..", "...K*K...", "....K...."]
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
    SIIcons["Custos"] := ["................", "................", "KKKKKKKKKKKKKKKK", "KssSKssSKssSKssK", "KSSSKSSSKSSSKSSK", "KKKKKKKKKKKKKKKK", "KsSKssSKssSKssSK", "KSSKSSSKSSSKSSSK", "KKKKKKKKKKKKKKKK", "KssSKssSKssSKssK", "KSSSKSSSKSSSKSSK", "KKKKKKKKKKKKKKKK", "................", "................", "................", "................"]
    SIIcons["Claritum"] := ["................", ".......K........", "......KWK.......", "......KWK.......", ".....KWbWK......", "....KWbbbWK.....", "KKKKWbbWbbWKKKK.", "KWWWbbWWWbbWWWK.", "KKKKWbbWbbWKKKK.", "....KWbbbWK.....", ".....KWbWK......", "......KWK.......", "......KWK.......", ".......K........", "................", "................"]
    SIIcons["Globus"] := ["................", ".....KKKKKK.....", "...KKbbbbbbKK...", "..KbbBBBBBBbbK..", ".KbBBK....KBBbK.", ".KbBK......KBbK.", "KbBK........KBbK", "KbBK........KBbK", "KbBK........KBbK", "KbBK........KBbK", ".KbBK......KBbK.", ".KbBBK....KBBbK.", "..KbbBBBBBBbbK..", "...KKbbbbbbKK...", ".....KKKKKK.....", "................"]
    SIIcons["Intermissum"] := ["................", "....KKKKKKK.....", "...KmmmmmmmK....", "..KmKKKKKKKmK...", ".KmK.......KmK..", ".KmK..KKK..KmK..", ".KmK.KmmmK.KmK..", ".KmK.KmKmK.KmK..", ".KmK.KmK.KmKmK..", ".KmK.KmK..KKmK..", ".KmK..KmKKKmK...", "..KmK..KmmmK....", "...KmK..KKK.....", "....KmKK........", ".....KK.........", "................"]
    SIIcons["Dominus"] := ["................", "................", "................", "....KKKKKKKK....", "..KKxxxxxxxxKK..", ".KxxxxKKKKxxxxK.", "KxxxxKXXXXKxxxxK", "KxxxKXXWWXXKxxxK", "KxxxKXXWWXXKxxxK", "KxxxxKXXXXKxxxxK", ".KxxxxKKKKxxxxK.", "..KKxxxxxxxxKK..", "....KKKKKKKK....", "................", "................", "................"]
    SIIcons["Fons Vitae"] := ["................", "......k...k.....", "....k...k...k...", ".....k.k..k.....", "..KKKKKKKKKKKK..", ".KgkkkkkkkkkkgK.", "..KKKKKKKKKKKK..", "..KNNNNNNNNNNK..", ".KNNNNNNNNNNNNK.", ".KNNnNNNNNNNNNK.", ".KNNnNNNNNNNNNK.", ".KNNNNNNNNNNNNK.", "..KNNNNNNNNNNK..", "...KKKKKKKKKK...", "...KK......KK...", "................"]
    SIIcons["Verdien"] := ["................", "................", ".......KK.......", "..KK..KkJK..KK..", ".KkkK.KkJK.KkkK.", ".KkkJKKJKKKJkkK.", "..KJJJKJKJJJK...", "...KKKKJKKKK....", ".......JJ.......", ".......JJ.......", "....KKKKKKKK....", "...KeeeeeeeeK...", "..KeEeeEeeEeeK..", "..KEEEEEEEEEEK..", "...KKKKKKKKKK...", "................"]
    SIIcons["Perflora"] := ["................", "......KKKK......", "..KK.KmmmmK.KK..", ".KmmKKmMMmKKmmK.", ".KmMmmmMMmmmMmK.", "..KmmmKyyKmmmK..", "..KMmmKyyKmmMK..", ".KmMmmmKKmmmMmK.", ".KmmKKmMMmKKmmK.", "..KK.KmmmmK.KK..", "......KKKK......", ".......KJK......", "..KK...KJK......", ".KkJK..KJK......", "..KKJKKJJK......", "....KKJJK......."]
    SIIcons["Floresco"] := ["................", "..........KKK...", ".........KJJJK..", "........KJK.KJK.", "........KJK..KJK", ".........KJK.KJK", "..KK......KJJJK.", ".KkkK......KKK..", ".KkJJK.....KJK..", "..KKJJK...KJK...", "....KJJK.KJJK...", ".....KJJKJJK....", "......KJJJK.....", ".......KJK......", ".......KJK......", "........K......."]
    SIIcons["Mirgeti"] := ["................", ".......KK.......", "......KcCK......", ".....KccCCK.....", "....KcccCCCK....", "...KcccWCCCCK...", "...KccWcCCCCK...", "....KcccCCCK....", ".....KccCCK.....", "......KcCK......", ".......KK.......", "................", "..K..K..K..K..K.", ".KcK.KcK.KcK....", "..K...K...K.....", "................"]
    SIIcons["Krusa"] := ["................", "..KK.....KK.....", "..KcK....KcK....", "...KcK....KcK...", "...KCK.KK.KCK...", "....K..KcK.K....", "........KcK.....", ".KK.....KCK..KK.", ".KcK.....K...KcK", "..KcK.......KcK.", "..KCK.......KCK.", "...K.........K..", "................", "KKKKKKKKKKKKKKKK", "KcCcCcCcCcCcCcCK", "KKKKKKKKKKKKKKKK"]
    SIIcons["Spindulys"] := ["................", "...........KK...", "..........KcCK..", ".........KccCCK.", "........KcccCCCK", "........KccWCCCK", ".........KcCCCK.", "......u...KcCK..", ".....uu....KK...", "....uWu.........", "...uWu..........", "..uWu...........", ".uWu............", "uWu.............", "Wu..............", "................"]
    SIIcons["Inferi"] := ["................", "....KKKKKKKK....", "...KkkkkkkkkK...", "..KkkkkkkkkkkK..", "..KkKKkkkkKKkK..", "..KkKKkkkkKKkK..", "..KkkkkKKkkkkK..", "...KkkkkkkkkK...", "....KkKkKkKK....", "....KJKJKJKK....", ".....KKKKKK.....", "................", "..k...k...k.....", "...k.....k......", "................", "................"]
    SIIcons["Reditus"] := ["................", ".....KKKKKK.....", "...KKpppppPKK...", "..KppPPPPPPppK..", ".KpPPKKKKKKPPpK.", ".KpPKWWWWWWKPpK.", "KpPPKWKWWKWKPPpK", "KpPPKWWWWWWKPPpK", "KpPPPKWKWKKPPPpK", "KpPPPPKKKKPPPPpK", ".KpPPPPPPPPPPpK.", ".KppPPPPPPPPppK.", "..KKppppppppKK..", "....KKKKKKKK....", "................", "................"]
    SIIcons["Ligans"] := ["................", "................", "................", "..KKKK....KKKK..", ".KxxxxK..KxxxxK.", "KxK..KxKKxK..KxK", "KxK...KxxK...KxK", "KxK...KxxK...KxK", "KxK..KxKKxK..KxK", ".KxxxxK..KxxxxK.", "..KKKK....KKKK..", "................", "................", "................", "................", "................"]
    SIIcons["Secare"] := ["..............KK", ".............KZK", "............KZzK", "...........KZzK.", "..........KZzK..", ".........KZzK...", "........KZzK....", ".......KZzK.....", "..KK..KZzK......", "..KsKKZzK.......", "...KsSzK........", "....KSsK........", "...KSKKsK.......", "..KSK..KsK......", ".KSK....KK......", "KKK............."]
    SIIcons["Furantur"] := ["................", ".......KK.......", "......KxxK......", ".....KxxxxK.....", "....KxxxxxxK....", "...KxxWxxxxxK...", "...KxWxxxxxxK...", "..KxxxxxxxxxxK..", "..KxxxxxxxxxXK..", "..KXxxxxxxxXXK..", "...KXXxxxxXXK...", "....KKXXXXKK....", "......KKKK......", "................", "K..............K", "KK............KK"]
    SIIcons["Howler"] := ["................", "..K..........K..", ".KGK........KGK.", ".KgGK......KGgK.", ".KggGKKKKKKGggK.", "..KgggggggggggK.", "..KgxKgggggKxgK.", "..KggggggggggK..", "...KgggKKgggK...", "...KggKGGKggK...", "....KgKWWKgK....", "....KgWKKWgK....", ".....KGGGGK.....", "......KKKK......", "................", "................"]
    SIIcons["Shrieker"] := ["................", ".....KKKKKK.....", "....KggggggK....", "...KggggggggK...", "...KgKKggKKgK...", "...KgKKggKKgK...", "...KggggggggK...", "....KggKKggK....", "....KgKxxKgK....", "....KgKxxKgK....", ".....KgKKgK.....", "..KK..KggK..KK..", ".KggK.KggK.KggK.", ".KgK..KggK..KgK.", "..K...KKKK...K..", "................"]
    SIIcons["Mana Fly"] := ["................", "................", "KK............KK", "KtK..........KtK", "KttK........KttK", "KtTtK......KtTtK", ".KtTtK....KtTtK.", ".KttTtKKKKtTttK.", "..KttTtuutTttK..", "..KttttuutttK...", "...KtttKKtttK...", "...KttK..KttK...", "....KK....KK....", "................", "................", "................"]
    SIIcons["Worm Bombs"] := ["................", "..........K..y..", ".........KyK....", "........KoK.y...", ".......KK.......", ".....KKKKKK.....", "....KzzzzzZK....", "...KzzzzzzzZK...", "..KzzZzzzzzzZK..", "..KzZzzzzzzzZK..", "..KzzzzzzzzzZK..", "..KzzzzzzzzZZK..", "...KzzzzzzZZK...", "....KZZZZZZK....", ".....KKKKKK.....", "................"]
    SIIcons["Worm Blast"] := ["................", "................", "................", "..........KKK...", ".........KZPZK..", "..p.....KZPWPZK.", ".p.pp..KZPWWPZK.", "p.pppppKZPWWPZK.", ".p.pp..KZPWWPZK.", "..p.....KZPWPZK.", ".........KZPZK..", "..........KKK...", "................", "................", "................", "................"]
    SIIcons["Call of The Dead"] := ["................", "................", "................", ".KKK..KKK..KKK..", "KWWWKKWWWKKWWWK.", "KWKWKKWKWKKWKWK.", "KWWWKKWWWKKWWWK.", ".KWK..KWK..KWK..", ".KKK..KKK..KKK..", "................", "KKKKKKKKKKKKKKKK", "KJkJkJkJkJkJkJkK", "KJJJJJJJJJJJJJJK", "KKKKKKKKKKKKKKKK", "................", "................"]
    SIIcons["Duobe"] := ["................", ".....KKKKKK.....", "...KKZZZZZZKK...", "..KZZppppppZZK..", ".KZppKKKKKKppZK.", ".KZpKzzzzzzKpZK.", "KZpKzzzzzzzzKpZK", "KZpKzzzzzzzzKpZK", "KZpKzzzzzzzzKpZK", "KZpKzzzzzzzzKpZK", ".KZpKzzzzzzKpZK.", ".KZppKKKKKKppZK.", "..KZZppppppZZK..", "...KKZZZZZZKK...", ".....KKKKKK.....", "................"]
    SIIcons["Compress"] := ["................", "...K........K...", "..KtK......KtK..", "..KtK......KtK..", "..KtK......KtK..", "KKKtKKK..KKKtKKK", ".KtttK....KtttK.", "..KtK......KtK..", "...K........K...", "................", "KKKKKKKKKKKKKKKK", "KeEeEeEeEeEeEeEK", "KEEEEEEEEEEEEEEK", "KKKKKKKKKKKKKKKK", "................", "................"]
    SIIcons["Terra Rebus"] := ["................", "..........KKK...", ".........KeeEK..", "..KK.....KeEEK..", ".KeeK.....KKK...", ".KeEK...........", "..KK....KKK.....", ".......KeeEK....", "......KeeeEEK...", "......KeEEEEK...", ".......KKKKK....", "................", "KKKKKKKKKKKKKKKK", "KEeEeEeEeEeEeEeK", "KKKKKKKKKKKKKKKK", "................"]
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
        RLPixelArt(g, SIIcons[name], x, y, sc, SIPal, true)
    else
        RLText(g, SubStr(name, 1, 2), x - 2 * sc, y, 20 * sc, 16 * sc, 9 * sc, RL.fill, 1)
    if snap
        RLPixelArt(g, SISparkBig, x + 8 * sc, y - 2 * sc, sc, SIPal, true)
}

SICheckArt(frame) {
    static cols := [4, 7, 10, 14]
    out := []
    for r in SICheckRows
        out.Push(SubStr(r, 1, cols[Max(1, Min(4, frame))]))
    return out
}
SICheck(g, x, y, sc, frame) => RLPixelArt(g, SICheckArt(frame), x, y, sc, SICheckPal)

SIBookArt(frame) {
    f := SIBooks[Mod(frame - 1, 8) + 1], pad := (13 - StrLen(f[1])) // 2, out := []
    for r in f
        out.Push(Format("{:" Max(pad, 1) "}", "") r)
    return pad ? out : f
}
SIBook(g, x, y, sc, frame) => RLPixelArt(g, SIBookArt(frame), x, y, sc, SIPal, true)

SISwordArt(bladeLen, hiltLeft := true) {
    pommel := [".....KKK...", "....K*W*K..", "....K***K..", ".....KKK..."]
    gripA := "...KnK...", gripB := "...KNK..."
    guard := ["..KKKKK..", ".KeeEeeK.", "KeEKgKEeK"]
    guard2 := "KK.....KK"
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
        if A_Index = 1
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

SISpine(g, x, y1, y2, sc) {
    RLChamfer(g, x, y1, 2 * sc + 2, y2 - y1, 0, RL.dark)
    RLChamfer(g, x + 1, y1, 2 * sc, y2 - y1, 0, RL.copper)
    my := (y1 + y2) // 2
    RLChamfer(g, x - 2, my - 1, 2 * sc + 6, 3, 0, RL.dark)
    RLChamfer(g, x - 1, my, 2 * sc + 4, 1, 0, RL.fill)
}
