; ============================================================================
;  ClassData - what every class, potion and alignment quest needs, for the class checklists (ClassLogic.ahk does the maths).
;  All from the Rogue Lineage wiki's own pages (rogue-lineage.fandom.com, read 2026-12-15). Where the wiki gives several
;  numbers, the safer one is used; where it gives none, the text says so (nothing here is a guess).
;    CLClass[name] = {name, tier, weapon, need, n, cost, cur, zs, align, gear, once, bring, steps, where, unsure, alt}
;      tier    "Base" | "Super" | "Ultra" | "Uber" | "Subclass"     weapon  the group in the list of classes
;      need    [[class, how many of its skills]]   alt  the first need can be one of these instead (your choice)
;      n       its skills      cost  for each skill: one number, or a list       cur  "silver" | "Insight"
;      zs      Zombie Scrooms to kill per skill (one number or a list; -1 = the wiki has no number)
;      align   "" none | 20 = that much Orderly | -20 = that much Chaotic | "neutral" (0 or 1 Orderly) | "orderly" (not Chaotic)
;      gear    [[what, silver]] its armour and weapon (can be left out)          once  [[what, silver]] always paid
;      bring   [[item, how many, "each" = for every skill | the skill it's for | 0 = once]]
;      plan    a method instead of a class: just these steps, with pay (silver), pots (potions) and bring as what it takes
;      steps   what else has to be done, in order     each  one step per skill    where  the trainer
; ============================================================================

global CLClass := Map(), CLOrder := []

CLAdd(name, tier, weapon, need, n, cost, zs, align, where, more := "") {
    c := {name: name, tier: tier, weapon: weapon, need: need, n: n, cost: cost, cur: "silver", zs: zs, align: align, where: where
        , gear: [], once: [], bring: [], steps: [], each: [], unsure: "", alt: [], plan: [], pay: 0, pots: []}
    if IsObject(more)
        for k, v in more.OwnProps()
            c.%k% := v
    CLClass[name] := c, CLOrder.Push(name)
}

CLDataInit() {
    I := "Insight"
    ; ---------------------------------------------------------------- dagger
    CLAdd("Thief", "Base", "Dagger", [], 5, 35, 1.25, "", "Fabiana in Renova, behind the merchant's room")
    CLAdd("Spy", "Super", "Dagger", [["Thief", 5]], 4, 65, 3, 20, "Drake in the tower in Burial Grounds")
    CLAdd("Whisperer", "Ultra", "Dagger", [["Spy", 1]], 4, 350, 0, "", "Rorschach in Castle Sanctuary's throne room, behind a pillar"
        , {gear: [["armour", 200], ["Rapier", 50]], steps: ["Northern Sanctuary (Tundra): do the button puzzle, then pick a brand from the Mother of Whispers."]})
    CLAdd("Duelist", "Uber", "Dagger", [["Spy", 1]], 5, [30, 30, 45, 60, 75], 0, "", "the lab assistant in Crystal Cove"
        , {cur: I, bring: [["Valu", 100, 0]], steps: ["Northern Sanctuary (Tundra): do the button puzzle and pick any brand from the Mother of Whispers. You don't need a Whisperer skill.", "In Khei: buy the Rapier (100 Valu) and get the mana gun from the lab assistant in Crystal Cove.", "Gun experience: 3 waves of Golems or 4.5 waves of Dristini.", "Tier 1 Purity (turn in 2 contracts, 1 sacrifice to the Spire, or 8 Golem drops), then finish the assistant's quest."]})
    CLAdd("Assassin", "Super", "Dagger", [["Thief", 5]], 4, 80, 2, -20, "Jafar in the Sentinel Dungeons")
    CLAdd("Faceless One", "Ultra", "Dagger", [["Assassin", 4]], 5, 350, 0, -60, "Shadow, above the Yeti Cave in the Tundra"
        , {gear: [["armour (in the Sleeping Snail)", 350]], bring: [["Emerald", 1, 0]]})
    CLAdd("Friendless One", "Uber", "Dagger", [["Faceless One", 5]], 3, 20, 0, "", "Shadow on the stage in The Hares Tale (Jungle 2)"
        , {cur: I, steps: ["Corruption: 2 sacrifices to start, about 6 in all (12 turn-ins).", "Take Shadow's quest and find your Friend, who is somewhere random on the map."]})
    CLAdd("Shinobi", "Ultra", "Dagger", [["Assassin", 4]], 5, 350, 0, -60, "Owl in the Sunken Passage: through a crack in the wall, on the chair (invisible)"
        , {gear: [["armour and Tanto", 190]], once: [["Prosthetic Arm (Gaians and Metascrooms don't need it)", 500]], steps: ["Lose your left arm, then have an Engineer put on a Prosthetic Arm."]})
    CLAdd("Shura", "Uber", "Dagger", [["Shinobi", 5]], 3, 20, 0, "", "Lady Sylla in The Prairie"
        , {cur: I, steps: ["Corruption: 2 sacrifices (4 turn-ins).", "Lady Sylla's quest: reach the Mirror of Insight in Kalvey's Throne without gates and without taking over 10 % fall damage."]})
    CLAdd("Stagehand", "Super", "Dagger", [["Thief", 5]], 4, 80, 2.5, "", "Sarmentus at the Circus in the Desolate Path"
        , {steps: ["Join the Circus with Wright, then hit 15 targets with Dagger Throw in 25 seconds and talk to Sarmentus before the time is up."]})
    CLAdd("Cadence", "Ultra", "Dagger", [["Stagehand", 4], ["Bard", 2]], 6, 350, 0, "", "Aptorgath in the Sleeping Snail"
        , {alt: ["Stagehand", "Assassin", "Spy"], gear: [["armour", 350]], once: [["fee to play for Aptorgath (again for every try)", 50]]
        , steps: ["Get song experience: play Symphony of Horses and Vinifera's Song.", "Play one of them for Aptorgath with 4 mistakes at most."]})
    CLAdd("Bard God", "Uber", "Dagger", [["Cadence", 6]], 4, 20, 0, "", "Bonezo on the cliffs over the Flagellant's Spire"
        , {cur: I, steps: ["Take Bonezo's bet and play Demon's Bet to the end: failing it kills you. Record it.", "Send the proof in the Rogue Lineage Discord and wait for it to be approved."]})
    ; ---------------------------------------------------------------- fist
    CLAdd("Monk", "Super", "Fist", [], 6, 40, 10 / 6, 5, "Isaac")
    CLAdd("Dragon Sage", "Ultra", "Fist", [["Monk", 6]], 4, 350, 0, 60, "Ragash Al'Vul, in the cave behind the Sigil Helmet quest's statue"
        , {gear: [["armour", 200]], once: [["Dragon Speech from Kai, near the Sleeping Snail (Kasparans have it)", 100]], steps: ["Use Monastic Stance on the crack behind the statue and do Ragash's quest. Gaians: take the Sigil Helmet off first."]})
    CLAdd("Vhiunese Monk", "Uber", "Fist", [["Dragon Sage", 4]], 5, 20, 0, "", "Keliard at the Matanu Shore"
        , {cur: I, steps: ["Purity: tier 1 to start, tier 2 for the 3rd skill, tier 3 for the last two.", "Grip 4 other Ultra or Uber Fist players (no hybrids)."]})
    CLAdd("Akuma", "Super", "Fist", [], 4, 60, 5, -30, "Ethan, in the cliffs of the Sea of Dust across from the Church of Ardor")
    CLAdd("Oni", "Ultra", "Fist", [["Akuma", 4]], 4, 350, 0, -60, "Big Hoss in the Tundra (the left route)"
        , {gear: [["armour", 100]], steps: ["Kill the Lava Snake at the end of the Cavern of Flames, doing all of its damage yourself."]})
    CLAdd("Uber Oni", "Uber", "Fist", [["Oni", 4]], 4, 20, 0, "", "Big Hoss in Khei"
        , {cur: I, bring: [["Valu", 500, "each"]], steps: ["Defeat Big Hoss's shadow."]})
    ; ---------------------------------------------------------------- mage
    CLAdd("Scholar", "Base", "Mage", [], 3, 80, 0, "", "Fallion: by Oresfall's stone platform, in Sentinel Library or on the Cardinal Crossing gate. He moves after every skill"
        , {once: [["Tome (not if you're tomeless)", 10]], steps: ["Get mana."]})
    CLAdd("Illusionist", "Super", "Mage", [["Scholar", 3]], 4, 150, 0, 30, "Kalazar in the mage hideout in Hidden Hall")
    CLAdd("Master Illusionist", "Ultra", "Mage", [["Illusionist", 4]], 5, 350, 0, 60, "the trainer at Castle Sanctuary"
        , {gear: [["armour", 400]], steps: ["Take his quest: survive 3 days with every insanity, and earn 8 more Orderly in that time (the Homeless Man and the Turnip quest repeat)."]})
    CLAdd("Judicar of Teisumas", "Uber", "Mage", [["Master Illusionist", 5]], 4, 20, 0, "", "Judicar next to the Snap Trainer in The Grand Archive"
        , {cur: I, steps: ["Purity: tier 1 to start, tier 3 for every skill.", "His quest: kill 3 players who have 20 or more Insight of Corruption by fall damage. Dying starts it over."]})
    CLAdd("Botanist", "Super", "Mage", [["Scholar", 3], ["Alchemist", 2]], 3, 100, 0, "neutral", "Tlachta in Flowerlight Town")
    CLAdd("Florist", "Ultra", "Mage", [["Botanist", 3], ["Alchemist", 4]], 4, 350, 0, "neutral", "the Scroom trainer in Scroomville, in the blue Scroom head house"
        , {gear: [["armour", 500]], bring: [["Cursed Tag", 1, 1], ["Evil Eye (the drop)", 1, 2], ["Shrieker Heart (Sealed Shriekers; can't be traded)", 1, 3]]})
    CLAdd("Crystal Sage", "Uber", "Mage", [["Florist", 4]], 3, 50, 0, "", "Sibyl in the secret cave at the beach"
        , {cur: I, bring: [["Crystal Extract", 5, 0]], steps: ["Find the 5 crystals. At each one drink a Crystal Extract and touch it."]})
    CLAdd("Necromancer", "Super", "Mage", [["Scholar", 3]], 4, 130, 0, -44, "Gharnef in the Necromancer Church, over the abyss in the Sea of Dust")
    CLAdd("Master Necromancer", "Ultra", "Mage", [["Necromancer", 4]], 5, 350, 0, -64, "Charles"
        , {gear: [["armour", 350]], bring: [["Bound Shrieker", 20, 0]]})
    CLAdd("Worm Prophet", "Uber", "Mage", [["Master Necromancer", 5]], 1, 40, 0, "", "Worm (all its skills at once)"
        , {cur: I, steps: ["Tier 3 Corruption: 10 sacrifices, or 400 Insight worth."]})
    CLAdd("Monster Hunter", "Uber", "Mage", [["Necromancer", 4]], 4, 20, 0, "", "Colubras in Siel's Peninsula"
        , {cur: I, bring: [["Bound Sigil Shrieker", 1, 0]], steps: ["Purity: tier 1 to start, tier 3 for every skill.", "Give Colubras one of each Monster Hunter Contract (6)."]})
    ; ---------------------------------------------------------------- spear
    CLAdd("Pit Fighter", "Base", "Spear", [], 4, 45, 2, "", "Cu in Oresfall, next to the spears")
    CLAdd("Dragon Knight", "Super", "Spear", [["Pit Fighter", 4]], 3, 100, 8, 15, "Tiger in Flowerlight Town, by the Merchant"
        , {bring: [["Acorn Light", 1, "each"]], steps: ["Hold only one Acorn Light when you buy a skill: Tiger takes them all."]})
    CLAdd("Dragon Slayer", "Ultra", "Spear", [["Dragon Knight", 3]], 3, 350, 0, 50, "Fang at the Castle in the Sky"
        , {gear: [["armour", 250]], steps: ["Kill the Dragon in the Tundra."]})
    CLAdd("Dragon Rider", "Uber", "Spear", [["Dragon Slayer", 3]], 3, 20, 0, "", "the Dragon Rider trainer"
        , {cur: I, steps: ["Purity: tier 1 to start, tier 3 for every skill.", "Hit the wild Drake with the Energy Spear's right click."]})
    CLAdd("Spearfisher", "Super", "Spear", [["Pit Fighter", 4], ["Chef", 4]], 3, 75, 2, "", "Ishikk at the Isle of Eth", {gear: [["its weapon", 100]]})
    CLAdd("Atlas", "Ultra", "Spear", [["Spearfisher", 3]], 4, 350, 0, "neutral", "the fisherman behind Santorini"
        , {gear: [["armour", 450]], once: [["grilled fish from the fisherman", 10]], steps: ["Offer to help him, then harpoon 5 jumping fish from the pier."]})
    CLAdd("Sea Knight", "Uber", "Spear", [["Atlas", 4]], 1, 120, 0, "", "Achile on the shore below Siel's Peninsula (all its skills together)"
        , {cur: I, bring: [["Ripe Coconut", 6, 0]], steps: ["Tier 1 Purity."]})
    CLAdd("Church Knight", "Super", "Spear", [["Pit Fighter", 3]], 3, 150, 5, -50, "the Sanctum Spear in the Yeti Cave (Tundra)")
    CLAdd("Deep Knight", "Ultra", "Spear", [["Church Knight", 3]], 4, 500, 0, "", "the Sanctum Spear in the Yeti Cave (Tundra)"
        , {steps: ["The Sanctum Spear's quest: kill another Church Knight or Deep Knight."]})
    CLAdd("Abomination", "Uber", "Spear", [["Deep Knight", 4]], 4, 20, 0, "", "through the triangle door at the Tundra 3 gate"
        , {cur: I, bring: [["Foul Root", 10, 0]], steps: ["Take 5 Foul Roots to the Prince's Attendant at The Hares Tale.", "Sacrifice 15 players to Baima's Well (Insight doesn't count).", "Back to the Attendant with 80 Insight and 5 more Foul Roots."]})
    ; ---------------------------------------------------------------- sword
    CLAdd("Warrior", "Base", "Sword", [], 4, 35, 1.75, "", "Alfric in the Emeraldstone Tavern (Sea of Dust)")
    CLAdd("Sigil Knight", "Super", "Sword", [["Warrior", 3]], 3, 65, 11 / 3, 25, "the top of Central Sanctuary")
    CLAdd("Sigil Knight Commander", "Ultra", "Sword", [["Sigil Knight", 3]], 4, 350, 0, 55, "Jagen at Castle Sanctuary", {gear: [["armour", 450]]})
    CLAdd("Pilgrim Knight", "Uber", "Sword", [["Sigil Knight Commander", 4]], 4, 20, 0, "", "Valter at the top of the Lighthouse by the beach"
        , {cur: I, steps: ["Purity: tier 1 to start, tier 2 or 3 for every skill.", "His quest: look into the mirror hidden in Kalvey's Throne."]})
    CLAdd("Wraith Knight", "Ultra", "Sword", [["Sigil Knight", 3]], 7, 350, 0, -100, "Runemaster Eldin in the Hall of Mirrors"
        , {gear: [["Wraith Sword and armour", 300]], steps: ["Sunken Passage: take the paper from the Corpse to open the Hall of Mirrors."]})
    CLAdd("Reaper", "Uber", "Sword", [["Wraith Knight", 7]], 3, 20, 0, "", "the Laughing Heart in the Atrium"
        , {cur: I, steps: ["Corruption: 4 sacrifices to start, 6 in all (12 turn-ins).", "Talk to the Laughing Heart, then find it again inside the Atrium's maze. The 1st skill gives one more for free."]})
    CLAdd("Advanced Smith", "Super", "Sword", [["Warrior", 4], ["Blacksmith", 2]], 3, 150, 0, "orderly", "Gurn, the sword merchant in Sentinel"
        , {steps: ["1 Blacksmith skill is enough for the first 2 skills, the 3rd needs 2."]})
    CLAdd("Lapidarist", "Ultra", "Sword", [["Advanced Smith", 3]], 4, [750, 500, 500, 500], 0, 4, "the trainer in Castle Sanctuary's basement"
        , {gear: [["armour", 750], ["Hammer", 200]], steps: ["Have the 750 silver on you before you talk to her: without it her price goes up to 1,000."]})
    CLAdd("Ashigaru", "Super", "Sword", [["Warrior", 4]], 3, 125, [0, 9, 9], "orderly", "Gurn in Sentinel"
        , {once: [["Katana", 100]], steps: ["Get Lord's Training. Don't buy any Blacksmith skill: Gurn won't teach you Ashigaru then."]})
    CLAdd("Samurai", "Ultra", "Sword", [["Ashigaru", 3]], 3, 350, [4, 12, 0], 40, "Linari in Sentinel, by the central pillar"
        , {gear: [["armour", 250]], each: ["Use Flowing Counter 90 times (Zombie Scrooms and fire count).", "Use Calm Mind 70 times.", "Use Calm Mind 70 times more (after buying the 2nd skill)."]})
    CLAdd("Warlord", "Super", "Sword", [["Warrior", 3]], 3, 80, 4, -30, "Regnier in Everglow Cavern, above Renova", {gear: [["Iron Greatsword (Oresfall; 60 at the trainer)", 30]]})
    CLAdd("Abyss Walker", "Ultra", "Sword", [["Warlord", 3]], 1, 0, 0, -60, "Enibras in the All Dark (all its skills, for free)"
        , {gear: [["armour", 750], ["Abysswalker Sword", 200]], steps: ["Enibras's quest: take 2 skulls by gripping players with 25 or more Orderly.", "Carry the torch to the brazier on the roof of the Church of Ardor (no gates), then jump into the Abyss."]})
    CLAdd("Abyss Dancer", "Uber", "Sword", [["Abyss Walker", 1]], 5, 20, 0, "", "Vykaris at the base of Godsbridge"
        , {cur: I, steps: ["Corruption: 4 sacrifices to start, 10 in all (20 turn-ins).", "Take Vykaris's quest, get the red toolbox from the town in the Shallow Mire and bring it back."]})
    CLAdd("Vanguard", "Ultra", "Sword", [["Warlord", 3]], 1, 2400, 0, 55, "Gawain at Castle Sanctuary, up the secret stairs in a pillar (2,400 for everything)"
        , {gear: [["Charge Mastery, from Jagen", 350]], steps: ["Get an Aether Crystal from the Temple of Altum and show it to Gawain.", "Charge it at Mount Gelu, above the Ardorian church and over the Burial Grounds tower, then be back at Gawain within 15 minutes."]})
    ; ---------------------------------------------------------------- axe
    CLAdd("Journeyman", "Base", "Axe", [], 4, 45, 2.5, "", "Benson, cutting a tree between Shore 3 and Santorini")
    CLAdd("Page Knight", "Super", "Axe", [["Journeyman", 4]], 3, 65, 14 / 3, 30, "Percy outside the inn at Ashleaf")
    CLAdd("Saintsworn", "Ultra", "Axe", [["Page Knight", 3]], 4, 350, 0, 50, "Eidyl at Light's Bastion (Canyon 3)"
        , {gear: [["armour", 450], ["shield", 100]], bring: [["Howler Fang", 2, 0], ["Vile Seed", 1, 0]], steps: ["Eidyl's quest: bring the 2 Howler Fangs to Jagen and the Vile Seed to Drake."]})
    CLAdd("Barbarian", "Super", "Axe", [["Journeyman", 4]], 4, 65, -1, -30, "Morzas, right of the Sunken Passage's entrance")
    CLAdd("Bloodletter", "Ultra", "Axe", [["Barbarian", 4]], 4, 350, 0, -90, "the Nameless Prisoner in the Desolate Path's prisons"
        , {gear: [["armour", 250]], bring: [["Fog Marble (Ashen Images drop it)", 1, 0]], unsure: "The wiki doesn't say how many skills it has; 60 Chaotic is enough for the first."
        , steps: ["Talk to the NPC below the gacha one in Canyon 4, then to the Nameless Prisoner. Give him the Fog Marble.", "Pick up the Forgotten Axe in Oresfall's arena and talk to Cu, then go back to the prisoner."]})
    ; ---------------------------------------------------------------- subclasses
    CLAdd("Alchemist", "Subclass", "Subclass", [], 4, 75, 0, "", "Grendel in the Alchemist's Hut"
        , {each: ["Brew 21 potions, then buy the skill.", "Brew 41 more potions, then buy the skill.", "Brew 61 more potions, then buy the skill.", "Brew 81 more times (double potions count once), then buy the skill."]})
    CLAdd("Blacksmith", "Subclass", "Subclass", [], 4, [100, 200, 300, 400], 0, "", "the Blacksmith in Oresfall"
        , {each: ["Make 21 weapons, then buy the skill.", "Make 42 more weapons, then buy the skill.", "Make 63 more weapons, then buy the skill.", "Make 84 more weapons, then buy the skill."]})
    CLAdd("Chef", "Subclass", "Subclass", [], 4, [50 + 63, 100 + 153, 150 + 243, 200 + 333], 0, "", "the chef trainer at the Isle of Eth. (The meat, 3 silver each, is in the price)"
        , {once: [["Frying Pan", 5]], each: ["Cook 21 meat, then buy the skill.", "Cook 51 more meat, then buy the skill.", "Cook 81 more meat, then buy the skill.", "Cook 111 more meat, then buy the skill."]})
    CLAdd("Bard", "Subclass", "Subclass", [], 2, 50, 0, "", "Vinifera")
    ; ---------------------------------------------------------------- methods
    ; the cheapest account to grip for Blademaster (a tutorial the user sent, 2026-12-15; a Necromancer's Bound Shriekers give the
    ; experience). 249 silver: Thief 175, Spy 65, Bronze Dagger 8, Homeless Man 1; the flower quest pays 50 of it
    CLAdd("Uber grip account", "Method", "Blademaster grips", [], 1, 0, 0, "", ""
        , {pay: 199, pots: [["Health Potion", 1]], bring: [["Valu", 100, 0]]
        , plan: ["Drop your alt 199 silver and a Health Potion."
            , "Flower delivery: take Fanari's flower from the Sky Castle's entrance to Ria in Flowerlight Town (5 Orderly, 50 silver)."
            , "Southern Sanctuary: tell the girl that Scrooms go in a Tespian Elixir (5 Orderly)."
            , "Oresfall: give the Homeless Man 1 silver and the Sick Girl the Health Potion (5 Orderly each). That makes 20."
            , "Buy a Bronze Dagger."
            , "Dagger experience: your Necromancer summons Bound Shriekers for the alt to kill, about 15."
            , "Buy ALL 5 Thief skills from Fabiana in Renova (175 silver)."
            , "Buy ONE Spy skill from Drake in the tower in Burial Grounds (65 silver)."
            , "Northern Sanctuary: the Mother of Whispers. Any of the three brands will do. Don't buy a Whisperer skill (350) or a Rapier (50)."
            , "Go to Khei. Jungle 2: do 2 contracts and turn them in for Purity."
            , "Drop your alt 100 Valu and buy the Rapier."
            , "Take the Uber quest from the lab assistant in Crystal Cove: it gives you the gun."
            , "Gun experience: summon about 20 Bound Shriekers, set them to peaceful and knock them all with the Rapier gun's right click."
            , "Back to the lab assistant to finish the quest."]})
}
CLDataInit()

; potions: what one brew takes (Gaia)
global CLPotions := Map("Health Potion", [["Scroom", 2], ["Lava Flower", 1]]
    , "Tespian Elixir", [["Moss Plant", 2], ["Scroom", 1], ["Lava Flower", 1]]
    , "Switch Witch", [["Dire Flower", 1], ["Glowshroom", 2]]
    , "Fire Protection", [["Trote", 1], ["Scroom", 2]]
    , "Ice Protection", [["Snowshroom", 2], ["Trote", 1]]
    , "Feather Feet", [["Creely", 1], ["Dire Flower", 1], ["Polar Plant", 1]]
    , "Bone Growth", [["Trote", 1], ["Strange Tentacle", 1], ["Uncanny Tentacle", 1]]
    , "Liquid Wisdom", [["Desert Mist", 1], ["Periashroom", 1], ["Crown Flower", 1], ["Freeleaf", 1]]
    , "Silver Sun", [["Desert Mist", 1], ["Freeleaf", 1], ["Polar Plant", 1]]
    , "Lordsbane", [["Crown Flower", 3]]
    , "Kingsbane", [["Crown Flower", 1], ["Vile Seed", 2]]
    , "Flora Flourish", [["Moss Plant", 1], ["Freeleaf", 1], ["Creely", 1]]
    , "Bottled Stars", [["Acorn Light", 2], ["Glowshroom", 2]])

; Orderly that anyone can get once, quickest first: [who, Orderly, silver, potion]. After these: rots (4 each) or Shriekers (3).
global CLQuests := [["the Homeless Man in Oresfall (1 silver)", 5, 1, ""], ["the Sick Girl in Oresfall (a Health Potion)", 5, 0, "Health Potion"]
    , ["the Scroom girl in Southern Sanctuary", 5, 0, ""], ["Fanari's flower from the Sky Castle to Ria in Flowerlight Town (pays 50 silver)", 5, -50, ""], ["the Toilet Hand in Flowerlight Town", 4, 0, ""]
    , ["Reneri's painting in the Sky Castle", 2, 0, ""], ["sky gazing with Rita in the Sky Castle", 2, 0, ""]]
