global HLSteps := [
    {sec: "START", title: "WELCOME TO RLTOOLS", tab: "COMBAT", zone: "hd:help"
        , text: "This tutorial walks you through setting RLTools up, one feature at a time.`n`nNEXT and BACK move one step. SKIP jumps past the part you're in to the next one. END TUTORIAL stops it.`n`nThe ✕ closes this window but keeps your place. Open it again with the ? button.`n`nIt helps to be in game in Rogue Lineage while you do this. Drag this window by any empty spot if it's in the way."},
    {sec: "START", title: "THE BASICS OR EVERYTHING", tab: "SETTINGS", zone: "optm:Layout", go: "optm:Layout", label: "SWITCH"
        , text: "RLTools has a lot. Pick what the pages show:`n`nTHE BASICS: the mana overlay, key rebinds, the autoclicker and Gate Autofill. This tutorial then only shows those.`nEVERYTHING: every feature and page.`n`nSWITCH changes it. Nothing is lost either way: hidden features are found by the search box, and SETTINGS > LAYOUT changes it any time.`n`nBelow it, HOW MUCH THE PAGES SHOW: SIMPLE keeps each page easy to look at (an account is one small card); FULL shows every detail."},
    {sec: "START", title: "THE MENU", tab: "COMBAT", zone: "tab:COMBAT"
        , text: "The RL button opens and closes this window. Drag the button to put it somewhere else.`n`nThe pages are on the left. The search box on top finds any feature, key or option: type a word of it.`n`nThe mouse wheel scrolls a page. Esc closes the RLTools window you clicked last.`n`nWhat you opened in the game hides while Roblox isn't the active window, and comes back when you return."}
    , {sec: "START", title: "THE RLTOOLS TAB", tab: "SETTINGS", zone: "opt:EdgeTab"
        , text: "The RL button can fold into a small tab at the edge of your screen.`n`n1. Switch this on.`n2. Drag the RL button to an edge of the screen.`n3. Click the tab: a panel slides out with your kills, checklists and more. Click the logo on it to open RLTools.`n`nDrag the tab away from the edge to get the button back. It also shows outside Roblox: the option below it switches that off."},
    {sec: "START", title: "HOW TEACHING WORKS", tab: "COMBAT", zone: ""
        , text: "RLTools finds things by how they look on YOUR screen, so a few of them have to be shown to it once. It works like this almost everywhere:`n`n1. Click the SET UP or TEACH button. A tip follows your mouse.`n2. Get ready in game (open the inventory, cast Gate...).`n3. Press F1.`n4. Hold the left mouse button and drag a box around what the tip asks for.`n`nThe menu and this window hide while you box. Esc or a right-click cancels. If you change your Roblox window size, teach again what stops working."},
    {sec: "START", title: "THE SETUP PAGE: DO THIS FIRST", tab: "SETUP", zone: "tab:SETUP"
        , text: "SETUP lists everything RLTools has to be shown once, in the order to do it, with a tick by each one that's done.`n`nStart with the top three, in game:`n1. HOTBAR: FIND IT.`n2. MANA BAR: FIND IT.`n3. TEACH RLTOOLS: ITEMS (about 6 seconds: don't press anything meanwhile).`n`nThe rest only matters for the features you use. Come back here after a new build: TEACH ITEMS again."},

    {sec: "COMBAT", title: "MENU MACRO", tab: "COMBAT", zone: "su:MenuMacro", on: "MenuMacro", go: "su:MenuMacro", label: "SET UP"
        , text: "One key opens the game's menu. In combat, where the menu won't open, it waits and opens it as soon as you're out of danger. Press the key again to stop waiting.`n`n1. Turn it on.`n2. Click SET UP, get into combat so the yellow IN DANGER text shows, press F1 and box that text.`n`nThe next step sets its key."},
    {sec: "COMBAT", title: "MENU MACRO: ITS KEY", tab: "SETTINGS", zone: "hk:MenuMacro", go: "hk:MenuMacro", label: "SET THE KEY", done: "menukey"
        , text: "Menu Macro has no key until you pick one.`n`nClick SET THE KEY, then press the key you want within 8 seconds. Esc sets it to NONE.`n`nAll the other keys are in this list too. They work in Roblox, and not while you're typing in chat."},
    {sec: "COMBAT", title: "GATE AUTOFILL", tab: "COMBAT", zone: "su:GateAutofill", on: "GateAutofill", go: "su:GateAutofill", label: "SET UP", done: "gate"
        , text: "Type a short name in the Gate box and it fills in the whole one: sk = skycastle, d1 = desert 1, df2 = deepforest 2, c4 = canyon 4 (accounts tagged KHEI get Khei's: p2 = plains 2).`n`n1. Turn it on.`n2. Stand somewhere dark. Click SET UP, cast Gate so its box shows, press F1 and box the white 'Gate' title. After that it works in white places too.`n`nThen cast Gate, press / and type sk. AFTER TEXT on its row adds your own text after every name."},
    {sec: "COMBAT", title: "GATE: QUICK MENU", tab: "COMBAT", zone: "x:GateAutofill:quick", go: "x:GateAutofill:quick", label: "QUICK MENU"
        , text: "Numbered buttons under the Gate box for the places you go most.`n`n1. Click QUICK MENU and switch MENU on.`n2. Pick how many BUTTONS (3 to 5).`n3. Click each numbered slot and type its place, like sk or d1.`n4. COLOUR recolours the buttons.`n`nIn game, cast Gate and click a button, or type its number: it fills that place in."},
    {sec: "COMBAT", title: "GATE: THE OPTIONS", tab: "SETTINGS", zone: "opt:GASlash"
        , text: "In SETTINGS > OPTIONS > GATE AUTOFILL you can also let RLTools:`n`n- press / by itself when the Gate box opens (NORMAL, FAST or INSTANT),`n- press Enter after filling in the name,`n- type the name instead of pasting it, if pasting doesn't work for you.`n`nClick a switch in the menu to change it."},
    {sec: "COMBAT", title: "BACKWARDS RUN", tab: "COMBAT", zone: "sw:BackwardsRun", on: "BackwardsRun"
        , text: "Double-tap S and keep it held to run backwards, or block run. Letting go of S or pressing W stops it. A single S still walks back as normal.`n`nThere's nothing to set up.`n`nThe Suspend key (F1 unless you changed it) pauses Backwards Run and Gate Autofill. Press it again to carry on."},
    {sec: "COMBAT", title: "COOLDOWN INDICATORS", tab: "COMBAT", zone: "x:Cooldowns:open", on: "Cooldowns", go: "x:Cooldowns:potions", label: "SETTINGS", done: "potions"
        , text: "Small round icons by the health bar that count down your dash and your potion.`n`nDash works right away. SETTINGS opens a panel: ADD / CHANGE by SKILLS adds your class and race skills (pick one, then the hotbar slot it's in), shown as a shade on their slot. For potions:`n1. Click SETTINGS, then TEACH by POTIONS. If it says SET UP HOTBAR on the side, click that first.`n2. Pick your potion in the list.`n3. Press its hotbar key so its slot turns cream, press F1 and box that cream slot.`n`nThe potion icon needs Selection Watching ON (SETTINGS > OPTIONS > SPELLS & POTIONS). MOVE lets you drag the icons, RESET puts them back."},
    {sec: "COMBAT", title: "BACKFIRE PROTECTION", tab: "COMBAT", zone: "x:Backfire:mode", on: "Backfire"
        , text: "While a spell is selected and your mana is out of its range, a click on the game is dropped, so it can't backfire.`n`nLeft click = a cast, right click = a snap, each with the Mana Overlay's range. The button by the switch picks BOTH, SNAPS ONLY or CASTS ONLY. MAY BACKFIRE lists spells it never blocks. Needs Selection Watching ON and your spells taught."},
    {sec: "COMBAT", title: "SHIFT LOCK DISPLAY", tab: "COMBAT", zone: "sw:ShiftLock", on: "ShiftLock"
        , text: "While shift lock is on, the spell in your hand shows tiny beside the crosshair: faded when your mana is out of its range, with a spark in its snap range, and its cooldown in seconds.`n`nIt needs your spells taught (the MANA steps)."},
    {sec: "COMBAT", title: "SNAP TRAINER", tab: "COMBAT", zone: "x:SnapTrainer:open", go: "x:SnapTrainer:open", label: "OPEN"
        , text: "Casts one spell again and again: it charges with G, stops in the spell's range, left clicks, and takes the spell in your hand again.`n`n1. Put the spell in your hotbar and stand somewhere safe.`n2. Click OPEN, pick the spell (or let it find the one you're holding) and START.`n`nSTOP, F8 or leaving the game ends it, and G is let go."},
    {sec: "COMBAT", title: "FROSTBITE ALERT", tab: "COMBAT", zone: "x:Frostbite:test", on: "Frostbite"
        , text: "A frozen warning sign flashes above the health bar, over the temperature, while you're very cold.`n`nThere's nothing to set up. TEST shows it for a few seconds while you're in the game."},
    {sec: "COMBAT", title: "KEY REBINDS", tab: "COMBAT", zone: "x:Rebinds:list", on: "Rebinds", go: "x:Rebinds:list", label: "SET THEM UP"
        , text: "Your own keys for the game's: say Mouse 4 for Q, or Caps Lock for Shift. Only while Rogue Lineage is in front and you're not typing in chat.`n`n1. Turn it on.`n2. Click SET THEM UP: the HOTKEYS & REBINDS page opens. + ADD A REBIND, or click a key on the keyboard there.`n3. Press the key you'll press, then the key the game should get.`n`nEsc, Enter, / and the left and right mouse buttons can't be taken, so you can't lock yourself out. PAUSE ALL turns rebinds off too."},
    {sec: "COMBAT", title: "AUTOCLICKER", tab: "COMBAT", zone: "x:AutoClicker:open", on: "AutoClicker", go: "x:AutoClicker:open", label: "SETTINGS"
        , text: "Turning it on shows a small mouse button on screen. That button, or the toggle key, switches the clicking on and off.`n`nIn SETTINGS pick the TOGGLE KEY (it has none until you do), the MODE (HOLD TO CLICK only clicks while you hold the mouse button, ALWAYS clicks on its own), which mouse BUTTON, the CPS (the lowest and highest clicks per second) and START AFTER: how long you hold before it starts. BYPASS AUTOCLICKER ITEMS stop it while one is in your hand; RIGHT CLICK HOLD ITEMS get right clicks while you hold the right click hold key (both need TEACH RLTOOLS: ITEMS on SETUP once). The simple autoclicker players used before can be loaded in SETTINGS > AUTOCLICKER.`n`nIt only clicks in Roblox."},

    {sec: "MANA", title: "MANA OVERLAY", tab: "GUI", zone: "x:ManaOverlay:custom", on: "ManaOverlay", go: "x:ManaOverlay:custom", label: "CUSTOMIZE"
        , text: "A picture over the game's mana bar, and the mana range of the spell you're holding.`n`nTurn it on and click CUSTOMIZE. In that window:`n- EDIT ON SCREEN: drag it into place, corners resize it, edges stretch it, then DONE.`n- PICTURE: use your own image.`n- OPEN BUILDER: make your own bar out of parts.`n`nHIDE takes the picture away and keeps the spell ranges."},
    {sec: "MANA", title: "HOTBAR AND MANA BAR", tab: "GUI", zone: "x:ManaOverlay:custom", go: "x:ManaOverlay:custom", label: "CUSTOMIZE", done: "bars"
        , text: "RLTools has to know where your hotbar and mana bar are. In CUSTOMIZE, under SPELL RANGES:`n`n1. HOTBAR > FIND IT (AUTOMATIC).`n2. MANA BAR > FIND IT (AUTOMATIC). Two lines show. Check they're on the top and bottom of the mana bar, drag them if not, then click DONE.`n`nBoth buttons get a ✓. Roblox must be open. They're saved for this window size, so do it again if you play at another one."},
    {sec: "MANA", title: "TEACH YOUR SPELLS", tab: "GUI", zone: "x:ManaOverlay:custom", go: "x:ManaOverlay:custom", label: "CUSTOMIZE", done: "spells"
        , text: "1. In CUSTOMIZE click TEACH SPELL and pick the spell.`n2. Press its hotbar key in game, so its slot turns CREAM.`n3. Press F1 and box that cream slot.`n`nSTAY OPEN brings the list back after each one, to teach several in a row. Right-click a taught spell to forget it.`n`nNow hold the spell in game: brackets on the mana bar show where you can cast it (and snap it)."},
    {sec: "MANA", title: "SELECTION WATCHING", tab: "SETTINGS", zone: "optm:SelectionWatching"
        , text: "This option (OPTIONS > SPELLS & POTIONS) is how RLTools sees which spell or potion you're holding.`n`nLOW uses the least CPU, HIGH spots a new spell faster, ULTRA is nearly instant.`n`nIf your PC struggles, use LOW or switch it off. With it off, the potion cooldown doesn't work and spells only count when you pick them with the hotbar keys."},

    {sec: "OVERLAYS", title: "GENERAL OVERLAY", tab: "GUI", zone: "x:BarOverlay:custom", on: "BarOverlay", go: "x:BarOverlay:custom", label: "CUSTOMIZE"
        , text: "Your own look over the health, hunger and toxicity bars. Click CUSTOMIZE, then ADD ASSETS:`n`n- IMAGE: any picture, GIFs play.`n- DEF. FRAME: the game's own frame, to recolour.`n- NAME: your name in the game's letters.`n- PIXEL ART: draw on a grid, or on a close-up of your game.`n`nClick a layer, then EDIT ON SCREEN to place it. Layer 1 is on top. Each can have its own colour or GRADIENT.`n`nNext: the bars and the hotbar."},
    {sec: "OVERLAYS", title: "RECOLOUR THE BARS", tab: "GUI", zone: "x:BarOverlay:custom", on: "BarOverlay", go: "x:BarOverlay:custom", label: "CUSTOMIZE"
        , text: "In CUSTOMIZE > ADD ASSETS:`n`n- RECOLOUR: the health, hunger or toxicity bar, the temperature, the lives or days number, or the game's Menu button, in your own colour or gradient. It sits on the game's bar by itself and follows it. % OVER HUNGER / TOX shows how full they are with your mouse over them.`n- BAR TICKS: marks that split a bar into parts.`n- BAR RANGE: a see-through band on a bar. Click its 0-20 % button and type yours, like 30-50.`n`nTo see recolours in recordings, turn on OPTIONS > GENERAL OVERLAY > Live recolours in recordings."},
    {sec: "OVERLAYS", title: "RECOLOUR THE HOTBAR", tab: "GUI", zone: "x:BarOverlay:custom", on: "BarOverlay", go: "x:BarOverlay:custom", label: "CUSTOMIZE"
        , text: "CUSTOMIZE > ADD ASSETS > RECOLOUR > HOTBAR opens the hotbar's own panel.`n`n1. Start with one of the READY-MADE LOOKS.`n2. Click a part of the sample slots, or its box: the card, the name, the border, the key on top.`n3. Pick a colour, or GRADIENT.`n`nThe SELECTED slot has its own colours, and each gem type can have its own card. UNDO goes back. EDIT on its row opens the panel again.`n`nPressing a hotbar key shows the selected colour at once, after RLTools has seen that slot selected one time."},
    {sec: "OVERLAYS", title: "GENERAL OVERLAY OPTIONS", tab: "SETTINGS", zone: "opt:InventoryHide"
        , text: "SETTINGS > OPTIONS > GENERAL OVERLAY:`n`n- Hidden in the inventory: hides it completely instead of fading it while the inventory is open.`n- Hotbar recolour speed: NORMAL, FAST or ULTRA.`n- Hotbar selection never late: holds a hotbar key back a few milliseconds so the game's white selection never shows first.`n- Live recolours in recordings.`n`nOVERLAYS above has Hide overlays out of game and the Fade back speed."},
    {sec: "OVERLAYS", title: "INVENTORY HIGHLIGHTING", tab: "GUI", zone: "x:InvHighlight:open", on: "InvHighlight", go: "x:InvHighlight:open", label: "OPEN", done: "inv"
        , text: "Draws a coloured frame around the items you choose while your inventory is open.`n`n1. Click OPEN, then ADD ITEM, and type the item's name.`n2. Open your inventory in game and press F1.`n3. Box the item's WHOLE card, with its frame.`n`nIn the list you can change each item's colour, fill it in, switch it off, teach it again or remove it."},

    {sec: "OVERLAYS", title: "INVENTORY SEARCH", tab: "GUI", zone: "sw:InvSearch", on: "InvSearch"
        , text: "Finds an item in your inventory by its name.`n`nTurn it on, open the inventory and click the search bar in its top border. Type a part of the name: what fits gets a gold frame, the rest goes dark. Enter goes back to the game, Esc ends it.`n`nIt can have its own key: SETTINGS > HOTKEYS."},

    {sec: "CRAFTING", title: "SUBCLASS AUTOMATION", tab: "CRAFTING", zone: "sw:SubclassAutomation", on: "SubclassAutomation"
        , text: "Brews potions and forges weapons for you. Turning it on shows its own window.`n`nThe EYE on that window hides and shows it. Right-click the eye to switch between ALCHEMIST and BLACKSMITH.`n`nThe next steps set it up. Stand at your cauldron or anvil first, and stay in the same spot and camera angle: it clicks the places you set."},
    {sec: "CRAFTING", title: "SET THE TWO SPOTS", tab: "CRAFTING", zone: "sw:SubclassAutomation", on: "SubclassAutomation"
        , text: "In the Subclass Automation window:`n`n1. Set Cauldron (Set Anvil for Blacksmith), then click the water or the top of the anvil. Pick a spot the OPEN inventory won't cover.`n2. Set Handle (Set Hammer), then click the handle or the hammer.`n`nA green dot means it's set. If you or the camera move, set them again."},
    {sec: "CRAFTING", title: "TEACH THE INGREDIENTS", tab: "CRAFTING", zone: "sw:SubclassAutomation", on: "SubclassAutomation"
        , text: "1. Pick a potion or weapon in the dropdown.`n2. Open your inventory in game.`n3. Click Teach. It names each item that recipe needs: drag a box around that item's card. (No F1 here.)`n`nOr one at a time: open the Ingredients tab (Ingots for Blacksmith), right-click an item, press F1 and box its card.`n`nYou only do this once for each item."},
    {sec: "CRAFTING", title: "COUNT THE INGREDIENTS", tab: "CRAFTING", zone: "sw:SubclassAutomation", on: "SubclassAutomation"
        , text: "Open the Ingredients tab (Ingots for Blacksmith) and click UPDATE. It opens your inventory and reads how many of each you have.`n`nIs a number wrong, or a ?? Left-click that item and type how many you really have. Your number is green and stays until the next UPDATE.`n`nMaking potions or weapons takes what's used off the counts."},
    {sec: "CRAFTING", title: "MAKE SOMETHING", tab: "CRAFTING", zone: "sw:SubclassAutomation", on: "SubclassAutomation"
        , text: "1. Keep an item in hotbar slot 1: it's used to empty your hands.`n2. Type an Amount (try 1 first) and click MAKE.`n3. F8 stops it at any time. It pauses when you leave Roblox.`n`nIf the game misses clicks, raise Click ms. If only the second of two same ingredients is missed, raise Double ms. If it starts again too soon, raise Brew ms or Forge ms.`n`nBulk in the dropdown makes a whole list. On CONFIRM you can click an amount to change it. Silver (Blacksmith) finds the weapons that earn the most."},
    {sec: "CRAFTING", title: "SUBCLASS TRAINING", tab: "CRAFTING", zone: "x:SubclassTraining:open", on: "SubclassTraining", go: "x:SubclassTraining:open", label: "TRAIN"
        , text: "Works out what to make for your next subclass skill, and stops at the right count.`n`n1. Click TRAIN, pick your CLASS and the skill you're TRAINING FOR.`n2. Click PLAN: it counts your inventory and shows what to make.`n3. Click START, then CONFIRM in the Subclass Automation window.`n`nIt uses the spots and item pictures from the steps before, so set those up first and keep Subclass Automation ON."},

    {sec: "ACCOUNTS", title: "YOUR ACCOUNTS", tab: "ACCOUNTS", zone: "ya:add", done: "accounts"
        , text: "Every account you play: the list on the left, everything about the one you clicked on the right.`n`n+ ADD takes Roblox names, or brings them over from Roblox Account Manager. + FOLDER makes a folder; click it to shut it. Drag cards and folders to put them in order.`n`nClick I'M ON THIS at the account you're playing: kills and I DIED count for that one, and its lives and day are read from the game.`n`n+ TAG adds a race, class, artifact or your own tag; the search box finds them.`n`nOVERLAYS on the right gives an account its own mana and general overlay: they switch when you go to its Roblox window.`n`nROLLED TODAY is the day's gacha roll: the check mark goes when the day goes up. CASTLE ROCK starts its 30 minutes.`n`nVIEW has a small view with more accounts at once. Click the stripe at the left of a card to give it a color.`n`nCtrl+click and Shift+click pick several: launch them, move them to a folder or tag them all at once."},

    {sec: "ACCOUNTS", title: "ROBLOX ACCOUNT MANAGER", tab: "ACCOUNTS", zone: "ya:bring", go: "ya:ram", label: "CONNECT", done: "ram"
        , text: "Brings in all your accounts, launches them, and knows which account each Roblox window is.`n`nQuickest: SET IT ALL UP FOR ME does steps 1 and 2, then CHECK.`n`n1. In Account Manager's settings, the Developer tab, set the switches as the list on the right says, and a password of 6 or more letters and numbers. Close it and open it again.`n2. Click TYPE IT here and type the same password.`n3. Click CHECK, then BRING THEM IN.`n`nAliases and descriptions stay the same in both. To send yours there too, switch Allow Account Modification Methods on.`n`nEvery Request Requires Password matters most: without it any program on your PC can use Account Manager, and take your logins if Allow GetCookie Method is on."},


    {sec: "ACCOUNTS", title: "THE BANK", tab: "BANK", zone: "ab:add"
        , text: "What's banked on which account: silver, Phoenix Downs, artifacts and anything else.`n`n+ ADD ACCOUNT takes a Roblox name. Click the account on the right to say what's on it.`n`n+ and − on an item ask which account, the best one first, and can launch it. Silver gets a plan first: which accounts to fill, 10,000 each.`n`nGAIA, KHEI and TOTAL on top. HISTORY has every change, with UNDO."},
    {sec: "ACCOUNTS", title: "BUILDS", tab: "BUILDS", zone: "bm:new"
        , text: "Plan a whole character: race, class, base classes, Tomeless, snaps, edict and the rest.`n`n+ NEW BUILD asks which account it's for. Pick its class on the right, then look through EXTRAS.`n`nROUTE shows the quickest order and why. There you also choose which Orderly quests you do.`n`nMAKE ITS CHECKLIST turns it into one long checklist. Change the build later and the list changes along; your ticks stay."},
    {sec: "TRACKING", title: "KILL COUNTER", tab: "TRACKING", zone: "x:KillCounter:open", on: "KillCounter", go: "x:KillCounter:open", label: "OPEN"
        , text: "Counts your kills: press its key (F6 unless you changed it) after each one.`n`nIn OPEN you can START SESSION for a separate session count, track your kills per life with I DIED, and SHOW ON SCREEN to put a small box over the game that you can drag anywhere. A TEMPORARY COUNT counts only itself. ALL ACCOUNTS is every kill you have anywhere.`n`nBoth keys are in SETTINGS > HOTKEYS."},
    {sec: "TRACKING", title: "DEATH LOG", tab: "DEATHS", zone: "tab:DEATHS", on: "DeathLog", go: "x:DeathLog:open", label: "OPEN"
        , text: "Turn it on and every death becomes a short video, shown as cards on the page DEATH LOG: who, when, lives before and after, WIPED in red.`n`nA video is 30 s before the death and 10 s after; in a fight (IN DANGER, from Menu Macro's SET UP) the whole fight. Click a card to watch it, SHOW IN FILES or COPY it, or drag it into Discord. It uses the copy of the Roblox window RLTools already takes, so only while Roblox is active; SETTINGS > WITH OVERLAYS adds a second video with the overlays."},
    {sec: "TRACKING", title: "CHECKLISTS", tab: "LISTS", zone: "li:new"
        , text: "The Seer, Healer and Blademaster edicts, the way to any class, and lists of your own, with the maths done.`n`n+ NEW CHECKLIST makes one. Click a list on the left for its next steps on the right; tick them here or in the game.`n`nIn the game: the tab LISTS at the screen's edge. A click slides the open list out. Drag it along the edge, or away from it for a window.`n`nA BANK button on a row takes the item from your bank. SEVERAL LISTS AT ONCE puts two or more lists together in the fewest stops."},

    {sec: "WRAP-UP", title: "YOUR OWN MACROS", tab: "EXTERNAL", zone: "ex:add"
        , text: "Have other .ahk macros? ADD MACRO puts them in this list, with an ON / OFF switch each. They can stay where they are or be moved into RLTools.`n`nMORE on a macro's row edits, renames or groups it.`n`nOnly add macros you trust: RLTools just starts them, it doesn't check them."},
    {sec: "WRAP-UP", title: "CREATE A MACRO", tab: "EXTERNAL", zone: "ex:rec"
        , text: "RECORD (or F7) records your keys and mouse in the game until you press it again, then you can play it back: a walk to a spot, looting, anything.`n`nIts settings open by themselves: a hotkey, the camera, how often, and your own instructions. LINE UP FIRST shows where to stand and look before it starts.`n`nF8 stops it, and so do W, A, S and D.`n`nIt waits for shift lock before it records and sets the same zoom every time.`n`nPANEL puts all your macros at the edge of the screen. Click its tab to slide it out or in, drag rows to sort or group them, pin the ones you use most."},
    {sec: "WRAP-UP", title: "SAVE YOUR SETUP", tab: "PRESETS", zone: "tab:PRESETS"
        , text: "A GLOBAL PROFILE holds everything: overlays, features and settings. Click NEW to save what you have now.`n`nMana and General Overlay presets only hold that one overlay. EXPORT saves the open one and makes a .zip, for yourself or to share with a friend. IMPORT adds one; if you already have that name, it asks whether to replace yours or keep both.`n`nPicking a preset restarts RLTools. What you taught stays."},
    {sec: "WRAP-UP", title: "UPDATES AND BACKUPS", tab: "SETTINGS", zone: "hd:upd"
        , text: "The icons at the top of the window, right of the search box:`n`n- the arrow UPDATES RLTools,`n- Discord, for news and suggestions,`n- the chest exports everything into one backup .zip. Pick that .zip in UPDATE on another PC to move your setup there,`n- the ? opens HELP or this tutorial."},
    {sec: "WRAP-UP", title: "TWO COMPUTERS?", tab: "SETTINGS", zone: "sy:on"
        , text: "SYNC keeps RLTools the same on all your computers, through your OneDrive: settings, profiles, pictures, checklists, artifact bank, kills and the version.`n`nTurn it on here, then on the other computer, and pick whose settings to use.`n`nOnly one computer? Leave it off."},
    {sec: "WRAP-UP", title: "YOU'RE READY", tab: "COMBAT", zone: "hd:help"
        , text: "That's everything.`n`nStuck on something? ? > HELP explains every feature again. If RLTools feels slow, right-click its tray icon > Lag check (60 s) and send the report on Discord. Pick it in the list on the left; COMMON PROBLEMS is at the end.`n`nHave fun!"}]

HPParse(text) {
    topics := [], cur := "", last := "", lastLen := 0, lines := StrSplit(text, "`n", "`r"), i := 0
    Add(kind, ind, term, t, at) {
        last := {kind: kind, ind: ind, term: term, text: t, at: at}
        cur.blocks.Push(last)
    }
    while ++i <= lines.Length {
        s := RTrim(lines[i]), next := i < lines.Length ? RTrim(lines[i + 1]) : ""
        if RegExMatch(s, "^\d+\. (.+)$", &m) && next ~= "^-{5,}$" {
            topics.Push(cur := {title: m[1], sub: false, blocks: []}), last := "", i++
            continue
        }
        if !IsObject(cur)
            continue
        if s = "" {
            if IsObject(last) && last.kind != "gap"
                Add("gap", 0, "", "", 0)
            continue
        }
        if s ~= "^[A-Z][A-Z ,()]+[A-Z)]( +\(.+\))?$" && next ~= "^  \S" {
            topics.Push(cur := {title: s, sub: true, blocks: []}), last := ""
            continue
        }
        RegExMatch(s, "^ *", &sp), col := sp.Len, t := SubStr(s, col + 1), ind := Min(3, (col - (cur.sub ? 2 : 0)) // 2)
        if IsObject(last) && (last.kind = "row" || last.kind = "li") && col >= last.at - 1 && !(t ~= "^\S.*?\S {2,}\S" && last.kind = "li") {
            last.text .= " " t
            lastLen := StrLen(s)
        } else if RegExMatch(t, "^(-|\d+\.) +(.+)$", &m)
            Add("li", ind, m[1], m[2], col + m.Pos(2) - 1), lastLen := StrLen(s)
        else if RegExMatch(t, "^(\S+(?: \S+)*?) {2,}(\S.*)$", &m)
            Add("row", ind, m[1], m[2], col + m.Pos(2) - 1), lastLen := StrLen(s)
        else if IsObject(last) && last.kind = "p" && last.at = col && (lastLen >= 84 || !(last.text ~= "[.:)!?]$"))
            last.text .= " " t, lastLen := StrLen(s)
        else
            Add(col = 0 && next ~= "^    \S" ? "q" : "p", Max(0, ind), "", t, col), lastLen := StrLen(s)
    }
    for c in topics
        while c.blocks.Length && c.blocks[c.blocks.Length].kind = "gap"
            c.blocks.Pop()
    return topics
}

HLBasic(s) => s.sec = "START" || s.sec = "MANA" || InStr(s.title, "GATE") = 1 || s.title = "AUTOCLICKER" || s.title = "KEY REBINDS"
HLStep(n, dir, basics) {
    i := n
    while (i += dir) >= 1 && i <= HLSteps.Length
        if !basics || HLBasic(HLSteps[i])
            return i
    return 0
}
HLClamp(n) => IsInteger(n) ? Max(1, Min(HLSteps.Length, Integer(n))) : 1
HLSkip(n) {
    i := n
    while ++i <= HLSteps.Length
        if HLSteps[i].sec != HLSteps[n].sec
            return i
    return 0
}
