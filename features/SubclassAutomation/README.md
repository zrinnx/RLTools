# Subclass Automation (Alchemist + Blacksmith)

Part of RLTools (formerly the Potion Macro). Start `RLTools.ahk`, click the RL button, open FEATURES and
switch **Subclass Automation** on. Switching it off hides it and turns off F8.

A small on-screen helper for Roblox (Rogue Lineage) that brews potions or forges weapons for you.
It has two macros in the same window:

- **Alchemist**: puts ingredients into the cauldron and pulls the handle.
- **Blacksmith**: puts bars onto the anvil and hits it with the hammer. It can also plan which weapons
  make you the most silver.

You switch between them by **right-clicking the eye** (see [The eye](#the-eye)).

---

## Quick start

1. Install **AutoHotkey v2** (v1 won't work).
2. Start `RLTools.ahk`, open the menu, FEATURES > **Subclass Automation** ON. The window appears at the top of
   the screen.
3. In Roblox, stand at the cauldron or anvil.
4. Click **Set Cauldron** / **Set Anvil**, then click on the water or the anvil surface. Pick a spot the
   **open inventory won't cover** (open it with ` and check): the inventory is open while it makes things.
5. Click **Set Handle** / **Set Hammer**, then click on the handle or the hammer.
6. Pick a potion or weapon from the dropdown and type an **Amount**.
7. Click **Teach** and box the name of each item it asks for (only needed once per item).
8. Click **MAKE**.

**F8** stops a run (hovering MAKE reminds you). **Esc** cancels Set or Teach. When the last of an
ingredient goes in, the items after it move one place left; after picking each ingredient it checks that
the ingredient is really in hand and, if not, picks it again where it is now.
To quit: right-click the AutoHotkey tray icon → **Exit**.

---

## The window

| Part | What it does |
|---|---|
| **Set Cauldron / Set Anvil** | A crosshair follows your mouse. Click on the cauldron water / anvil surface to lock it there. A green dot means it's set. |
| **Set Handle / Set Hammer** | Same, for the cauldron handle / the hammer. |
| **Teach** | Teaches the macro what an item looks like. See [Teach](#teach). |
| **Ingredients / Ingots** | Shows how many of each item you have. See [Counting items](#counting-items). |
| **Potion / Weapon dropdown** | Picks what to make. The top rows open **Bulk…** and, for weapons, **Silver…**. |
| **Amount** | How many to make. |
| **MAKE** | Starts making. While running it turns into **STOP**. |
| **Click ms** | Wait after each click (30 at least). The click itself takes about 65 ms, or 30 for the next copy of the same item. Raise it if the game misses clicks. |
| **Double ms** | Extra wait between two copies of the same ingredient, on top of Click ms. 0 = none. Raise it if the second one gets missed. |
| **Brew ms / Forge ms** | Wait after pulling the handle / hitting with the hammer, before the next one starts. |
| **Status** (bottom right) | What the macro is doing. Hover over it to see the whole message. |
| **Right tab** | Alchemist: the **2×** beaker. Blacksmith: your **smith skill**. |

Drag any empty part of the panel (or the eye) to move the window. The window remembers where you left it.

### Crosshairs

| Macro | Where you put items | What you click to finish |
|---|---|---|
| Alchemist | Big crosshair with a **cauldron** icon, on the cauldron water | Small crosshair with a **wooden spoon** icon, on the handle |
| Blacksmith | Big crosshair with an **anvil** icon, on the anvil surface | Small crosshair with a **hammer** icon, on the hammer |

The crosshairs are copper, in the menu's style; the little icon at the top right says which one it is.

Each macro keeps its own two crosshairs, so switching doesn't lose them.

---

## How one brew / forge works

1. Opens your inventory with **`** if it isn't open.
2. For each item in the recipe: clicks the item card once, then clicks the water / anvil once for every copy needed.
3. Presses **1** twice to empty your hands.
4. Clicks the handle / hammer, then waits the Brew / Forge ms.

The macro only acts while **Roblox is the focused window**. If you click away, it pauses and the status says
*"Paused - click into Roblox"*. Click back into Roblox and it carries on.

> **Hotbar slot 1:** emptying your hands needs something in slot 1. If your slot 1 is empty, change
> `EmptyHandsKey=1` in `settings.ini` to a slot that has an item.

---

## Teach

The macro finds items by the **name text** on their inventory card. The count badge is ignored, so a
picture keeps working as your amounts change.

1. Pick a potion or weapon that uses the items you want to teach.
2. Click **Teach**. It first reads the names on your inventory's cards by itself (it opens the inventory if it's
   closed) and saves every item of the recipe it finds. Only the ones it can't find are left for you:
3. Open your inventory in Roblox. A tip next to your mouse says which item to box.
4. Drag a box around that item's card. It trims itself down to just the name.
5. Repeat for each item it asks for. **Esc** cancels.

**Every ingredient at once:** RLTools' SETUP page > TEACH RLTOOLS: ITEMS
saves a picture for every ingredient and ingot in your inventory.

Teach only asks for items that have no picture yet. If they all have one, it re-teaches every item in the
current recipe. Use that if one stops being found.

**One item at a time:** in the **Ingredients** (or **Ingots**) tab, right-click an item's name. Open your
inventory, press **F1**, then drag a box around that item's card. Esc or a right-click cancels.

Pictures are saved in the `items` folder as `<Item Name>.png`.
Blacksmith items are **Copper Bar, Tin Bar, Iron Bar and Mythril Bar** (bars, not raw ore).

---

## Counting items

Click **Ingredients** (Alchemist) or **Ingots** (Blacksmith), then **UPDATE**. The macro opens your
inventory and reads the "x12" badge under each card.

- An item with no badge counts as **1**. An item it can't find counts as **0**.
- The **hotbar is ignored** (the bottom tenth of the Roblox window), when counting and when brewing. An item
  kept on the hotbar isn't counted, and it doesn't make the macro think the inventory is already open.
- **Click any item to type how many you have**, whatever it shows. Your number is green and stays until **UPDATE**
  (or **Recount** on the CONFIRM screen) reads the inventory again. Clear the box and press Enter to drop your number.
- Making potions or weapons takes what was used off the counts.
- All digits are built in: nothing to teach. **"? (click)"** should be rare; click it and type the real number, and
  it learns that shape.
- **"no picture"** means that item hasn't been taught yet. You can still type its count.

---

## Bulk

**Bulk…** (top of the dropdown) makes several things in one go.

1. Type one line per item: `Name, Amount`. For example:
   ```
   Health Potion, 10
   Feather Feet, 4
   ```
2. Click **MAKE**. The macro counts your items and shows a **Confirm** screen with *have / need* for each
   item (green = enough, red = not enough).
   To change an amount here, click its number box and type a new one (0 leaves that item out).
3. Click **CONFIRM** to start, or **Recount** after you get more items.

After a bulk run, the dropdown goes back to the default (Health Potion / Mythril Dagger).

---

## Alchemist only: the 2× tab

Click the beaker on the right to toggle it. When its flask is filled red and a **2×** tab shows above it, every brew makes 2 potions,
so only half the brews are done (odd amounts round up: 3 → 2 brews, 5 → 3). It also applies to Bulk.

---

## Blacksmith only

### Smith skill (anvil tab)

Click the anvil on the right to cycle through:

| Tab | Skill | Sell bonus |
|---|---|---|
| gray | No skill | base prices |
| **1.17×** | Advanced Smith | +16.6% |
| **1.33×** | Lapidarist | +33% |

The game rounds each weapon's price **down** (Advanced Smith: Bronze Sword 8 → 9, Steel Sword
16 → 18, Mythril Sword 26 → 30). The macro uses the same rounded prices everywhere, including the Silver
planner.

### Silver planner

**Silver…** (top of the weapon dropdown) works out **which weapons to forge** from the bars you have.

- **Type an amount and click PLAN.** This finds the cheapest way to make at least that much silver. It never
  uses up bars you'd need for your best possible total later. The Confirm screen shows how much your
  leftovers can still make.
- **Click MAX.** This finds the combination that makes **the most silver possible** from all your bars.
- **Use: Bronze / Steel / Mythril** buttons leave a metal out of the plan (click to toggle).

The planner counts your bars first (inventory open, bars taught), then shows the plan: each weapon with how
many and what they sell for, the total silver, and the bars used. Click **CONFIRM** to forge it all.

**Why not just make Mythril Daggers?**
Daggers are a bad use of copper. Every weapon needs copper, so copper usually runs out first.
- A Mythril Sword sells for 26 from **one** copper.
- A Mythril Dagger sells for 20 from that same one copper.
- Spare iron is worth more turned into swords, and spare tin into Bronze Swords, than left unused.

The planner tries every useful mix and picks the best. For example, 120 copper / 40 tin / 150 iron / 60 mythril
makes **2140** silver this way, against **1920** for "mythril daggers, then steel daggers".

### Weapon recipes

| Weapon | Bars | Sells for (base) |
|---|---|---|
| Mythril Dagger | 1 Copper, 1 Iron, 1 Mythril | 20 |
| Mythril Sword | 1 Copper, 2 Iron, 1 Mythril | 26 |
| Mythril Spear | 2 Copper, 1 Iron, 1 Mythril | 23 |
| Bronze Sword | 1 Copper, 2 Tin | 8 |
| Bronze Dagger | 1 Copper, 1 Tin | 5 |
| Bronze Spear | 2 Copper, 1 Tin | 7 |
| Steel Sword | 1 Copper, 2 Iron | 16 |
| Steel Dagger | 1 Copper, 1 Iron | 12 |
| Steel Spear | 2 Copper, 1 Iron | 14 |

---

## The eye

- **Left-click:** hides or shows the whole window, including the crosshairs. Only the eye stays visible.
- **Drag:** moves the window.
- **Right-click:** opens a menu with these choices:
  - **Default Mode**: the eye sits on the left side of the window.
  - **Downwards**: the eye is a tab on top, and the window hangs below it.
  - **Alchemist**: switches the window to potions.
  - **Blacksmith**: switches the window to weapons.

---

## Editing recipes

Recipes are plain text files. Open them in Notepad and restart the macro afterwards.

- `recipes.ini`: potions.
- `smithing.ini`: weapons (each one also has `Sell=` with its base silver).

```ini
[Health Potion]
Scroom=2
Lava Flower=1
```

- Items are listed in the order they go in.
- Item names must match a taught picture in `items\`.
- Entries **above** the `[---]` line show first in the dropdown, in the order written; the first one is the
  default.
- Entries **below** it are sorted alphabetically.

---

## Files

| File / folder | What it is |
|---|---|
| `SubclassAutomation.ahk` | The macro (RLTools includes it; start `RLTools.ahk`). |
| `recipes.ini`, `smithing.ini` | Potion and weapon recipes. |
| `settings.ini` | Your saved settings (positions, delays, last pick, mode, skill). |
| `digits.ini` | Learned badge digits for counting. |
| `items\` | Taught item pictures (UPDATE never replaces them). |
| `img\` | Crosshair and icon pictures. |
| `lib\` | Parts of the macro (counting, teaching, popups, silver planner). |
| `docs\` | For working on the macro: `DEVELOPER.md` (how it works), `INTEGRATION.md` (building it into a bigger macro). |

---

## Troubleshooting

| Problem | Try |
|---|---|
| *"Can't find X - Teach it?"* | Re-teach X with the inventory open. Make sure the card is on screen. |
| *"Set the Anvil first"* (or Cauldron/Handle/Hammer) | Use the Set tabs. |
| It clicks too fast / misses clicks | Raise **Click ms**. |
| The next brew/forge starts before the last one finished | Raise **Brew ms / Forge ms**. |
| Counts show "?" or a wrong number | Click it and type the real number. |
| It stopped with "Paused" | Click back into Roblox. |
| Can't pull the handle / hit with the hammer | Your hands weren't empty. Check slot 1 (see `EmptyHandsKey`). |
| The window turned into a white bar | It fixes itself within a second. If not, click the eye. |
