# Turning the Potion Macro into a feature of a bigger macro

The plan is to build a larger Rogue Lineage macro and make the current Alchemist + Blacksmith macro one of its
**features**. This file covers four things:
- what is tied together in the current code, and why that matters;
- a target shape for the bigger macro;
- a step-by-step migration that keeps the crafting feature working the whole time;
- a regression checklist.

Read [DEVELOPER.md](DEVELOPER.md) first for how the current code works.

---

## 1. What is reusable as-is, and what is tied to this script

| File | Depends on | How easy to reuse |
|---|---|---|
| `lib/Smith.ahk` | Nothing. Pure logic: Maps in, plan out. Tested. | **Drop-in.** Keep it and its test. |
| `lib/Counter.ahk` | GDI+ started; `A_ScriptDir\digits.ini` | **Nearly drop-in.** Pass in the digits file path. |
| `lib/ItemPicture.ahk` | GDI+ started | **Drop-in.** Screen capture + trim to name text. |
| `lib/Panels.ahk` | Lots: `G`, `K`, `Shape`/`Txt`/`Field`/`Gloss`, `RRgn`, `MonitorUnder`, `Wd`, `Recipes`, `SellOf`, `Mode`, `Pop`, `INI`, `ITEMDIR`, `Variation`, `ImgSize`, `Status`, `Render`, `Ops`, `Doubling`, `Price(s)`, `Smith*`, `RunJobs`, `Recipe`, `eAmt`, `CaptureBitmap`, `ReadBadge`, `LearnBadge`, `MatchDigit` | **Split it.** The framework part (`NewPanel`…`Btn`) is generic UI. The rest is crafting feature code. |
| `PotionMacro.ahk` | Everything | **Split it** into a shell (window, renderer, input) and the crafting feature. |

### Things that assume they own the whole script
A bigger macro will break unless these get one owner:

- **Directives:** `#SingleInstance Force`, `Persistent`, `SetWorkingDir`, `CoordMode Mouse/Pixel/ToolTip Screen`,
  `SendMode Event`, `SetKeyDelay 40, 40`, `SetMouseDelay 15`. These must be set **once** by the host.
- **`OnMessage(0x201, OnClick)` and `OnMessage(0x204, OnRClick)`:** they handle *every* left/right button-down in the
  process. They check the hwnd, but the host should have **one** dispatcher that routes to the right window.
- **Hotkeys:**
  - `F6` (only when Roblox is active) and `F8` are hard-coded.
  - `*LButton` and `*Esc` are created **Off** and turned on during Set/Teach. A host with other modal tools needs one
    "capture mode" owner, so two tools never fight over LButton.
- **Timers:** `HoverCheck` (40 ms) and `KeepRestored` (300 ms) are always on. A host should run one hover loop and one
  restore loop for all of its windows.
- **GDI+:** `GdipStart()` at startup, and `Cleanup()` shuts it down on exit. It must start once, before any feature
  draws, and stop once.
- **`OnExit(Cleanup)`** also saves `WinX`/`WinY`. The host should save its own window and let features save theirs.
- **Paths:** `A_ScriptDir "\settings.ini"`, `"\items"`, `"\img"`, `"\digits.ini"`, `"\recipes.ini"`,
  `"\smithing.ini"`. Once this is a feature, they become relative to the *host* script. Give the feature its own
  folder, e.g. `features\crafting\`, and build every path from one `CraftDir` variable.
- **The `Roblox` window group** and the focus checks in `Guard()`/`Wait()`: every game feature will want the same
  thing, so move them to the host.

### Global names that will collide
AHK v2 has **one global namespace**, and names are **case-insensitive**. These are short and generic, so another
feature will reuse them:

`G, W, H, K, bg, Sink, Sel, Pop, Pos, Mode, State, Zones, Buttons, Panels, Counts, Markers, Layouts, INI, Wd,
Recipe, Recipes, Running, StopReq, SetMode, Shown, HoverZone, StatusMsg`

And these functions:

`Status(), Render(), Wait(), Guard(), Txt(), Shape(), Field(), Tab(), Dot(), Ops(), Price(), ClickAt(),
FindItem(), Paint(), Cleanup(), ReadPos()`

**Pick one fix:**
1. **Prefix:** rename the crafting globals to a prefix, e.g. `Cr_Mode`, `Cr_Recipes`, `Cr_Status()`. This is
   mechanical and low-risk.
2. **Classes (recommended for the bigger macro):** each feature is a class with static members. `Crafting.Mode`,
   `Crafting.Recipes` and `Crafting.Run()` can't collide with anything. Shared UI helpers live in a `UI` class:
   `UI.Shape()`, `UI.Txt()`. Shared input lives in `Game`: `Game.ClickAt()`, `Game.Wait()`.

---

## 2. Target shape for the bigger macro

```
RogueLineageTools/           (the repo root; the bigger macro lives here)
├─ Main.ahk                  host: directives, GDI+, tray, one message dispatcher, hotkey router
├─ core/
│  ├─ UI.ahk                 renderer helpers (Shape, Field, Gloss, Txt, Dot, Chevron, Pixel art), colours K
│  ├─ Panels.ahk             popup framework (NewPanel, ShowPanel, Header, Btn) - from lib/Panels.ahk top
│  ├─ Shell.ahk              the main window, tabs, eye, status, layout regions, feature switching
│  ├─ Game.ahk               Roblox group, Guard/Wait/ClickAt, focus pause, stop requests
│  ├─ Screen.ahk             ImageSearch helpers, ImgSize cache, CaptureBitmap, ItemPicture (Teach), Counter
│  └─ Settings.ahk           one ini (or one per feature), typed get/set helpers, UTF-16 note
├─ features/
│  ├─ crafting/              THIS macro
│  │  ├─ Crafting.ahk        modes (Alchemist/Blacksmith), recipes, run loop, Set/Teach flow, panels
│  │  ├─ Smith.ahk           Silver planner (unchanged)
│  │  ├─ recipes.ini, smithing.ini, digits.ini, items/, img/
│  │  └─ tests/
│  └─ <next feature>/
└─ docs/
```

### A feature interface (suggested)
Every feature gives the shell the same small set of things. The shell then needs no special cases.

```ahk
class Crafting {
    static Name := "Crafting"
    static Init(host) { ... }            ; load files, build popups, read settings
    static Tabs() => [...]               ; top-tab labels + zone names this feature wants
    static Draw(g, area) { ... }         ; draw the feature's part of the main panel
    static OnZone(z) { ... }             ; a click on one of this feature's zones
    static Start() { ... }               ; F6 / MAKE
    static Stop() { ... }                ; F8 / STOP (sets a flag; Game.Wait throws)
    static Hide() { ... }                ; feature switched away: hide its popups and crosshairs
    static Show() { ... }                ; feature switched to
    static Save() { ... }                ; on exit
}
```

The current macro already works this way inside. `Words`/`Books`/`SetMacroMode` are a small version of "switch the
whole window to another feature". Alchemist and Blacksmith can stay **sub-modes** of the Crafting feature. The
bigger macro switches *features*; the eye menu (or its replacement) switches *sub-modes*.

### Keep these behaviours (the user chose them)
- The **look**: Rogue Lineage Menu-button style from `lib/RLStyle.ahk` (replaced dark/crimson on 2026-11-28),
  borderless, small, pixel-art icons.
- **Buttons always win over dragging.** Dragging empty panel space moves the window.
- **The eye:** left-click hides/shows everything, including overlays. Right-click opens the menu. Two layouts:
  Default and Downwards.
- **Only act while Roblox is focused.** Pause (don't fail) when it isn't.
- **F6 start / F8 stop.**
- Select an item **once**, then click the target N times. Empty hands by pressing hotbar 1 twice.
- **Silver plans** come from the MAX plan, so leftovers keep their value.
- **Defaults:** Health Potion and Mythril Dagger. Mythril weapons and the 4 main potions sit above the separator.

---

## 3. Migration, step by step

Each step should leave a working macro. Run `tests\run-tests.ps1` after every step, and do a quick in-game check
after the ones marked 🎮.

1. **Freeze a baseline.** Copy `PotionMacro/` as is, and put the project in git (see §5). Write down the in-game
   behaviour that works today, using the checklist in §4.
2. **Pull out `core/UI.ahk`:** `K`, `Shape`, `Field`, `Gloss`, `Dot`, `Chevron`, `Txt`, `RRPath`, `LinBrush`,
   `RectF`, `GdipStart`, `PixelEye/Beaker/Anvil`. These only need `K`, which moves with them. Include it first.
   No behaviour change.
3. **Pull out `core/Panels.ahk`:** `NewPanel`, `PanelReady`, `PanelVisible`, `ShowPanel`, `PanelResize`,
   `PanelRender`, `PanelOf`, `PanelZone`, `PanelClick`, `PanelsHover`, `HidePanels`, `Header`, `Btn`. These need `G`
   (for `+Owner` and placement) and `MonitorUnder`/`RRgn`. Pass the owner window in as a parameter instead of reading
   `G`.
4. **Pull out `core/Game.ahk`:** the Roblox group, `Guard`, `Wait`, `ClickAt`, and `StopReq` handling. Make the
   stop flag and the status callback parameters (or `Game.OnStatus := fn`). 🎮
5. **Pull out `core/Screen.ahk`:** `FindItem`, `SearchOnce`, `ImgSize`, plus `ItemPicture.ahk` and `Counter.ahk`.
   `FindItem` takes a folder; `Counter` takes a digits file path. 🎮
6. **Rename the crafting globals.** Prefix them, or move them into `class Crafting`. Do this as one mechanical pass
   with search and replace, checked by `validate.ahk`. Watch for case-insensitive clashes (DEVELOPER.md §16). 🎮
7. **Split the shell from the feature.**
   - The shell keeps the window, eye, status tab, layout/regions, hover loop, `KeepRestored`, and one
     `OnMessage` dispatcher.
   - The crafting feature keeps its tabs, dropdown, amount box, MAKE, crosshairs, Teach and panels.
   - Start with the shell hosting **only** Crafting. It should look identical. 🎮
8. **Make paths feature-relative.** Use `CraftDir := A_ScriptDir "\features\crafting"`. Move its ini/data files
   there. Settings can stay in one host `settings.ini` with a `[Crafting]` section, or a separate
   `features\crafting\settings.ini` (simplest: just change the `INI` path). 🎮
9. **Add a second feature** through the same interface, to prove the shell is general.
10. **Replace the eye menu's Alchemist/Blacksmith items** with the host's feature switcher, keeping sub-modes inside
    Crafting if the user wants them there.

### Gotchas while migrating
- **`#Include` runs top-level code where it is included.** A file that declares globals or calls `LoadDigits()` must
  come before the code that uses it. Once things are classes, this mostly goes away.
- **Message handlers** must return fast. Keep the `SetTimer(fn, -1)` pattern for real work.
- **Edit controls inside a bitmap UI:** after `Render`, call `.Redraw()` on them, and keep the Picture at the bottom
  of the z-order (`SetWindowPos …, 1, …, 0x13`).
- **Settings files are UTF-16 LE.** Don't rewrite them as UTF-8 from scripts.
- **One `#SingleInstance Force` per script.** The old `PotionMacro.ahk` and the new host are different scripts, so
  both can run at once. Both would grab F6/F8 and click at the same time. **Run only one.**

---

## 4. Regression checklist (the crafting feature still works)

**Main window**
- [ ] Opens where it was left. Drags by the eye and by empty panel space. Buttons win over dragging.
- [ ] Eye left-click hides/shows everything, crosshairs included. Right-click opens the menu. Default and Downwards
      layouts both look right.
- [ ] Switching Alchemist ⇄ Blacksmith changes:
  - [ ] the tab labels (Set Cauldron/Handle ⇄ Set Anvil/Hammer, Ingredients ⇄ Ingots);
  - [ ] POTION ⇄ WEAPON and BREW ⇄ FORGE;
  - [ ] the right tab (beaker ⇄ anvil);
  - [ ] the dropdown contents;
  - [ ] which crosshairs show (blue + brown ⇄ grey + brown).
- [ ] The Status tab stretches on hover.

**Crosshairs and Teach**
- [ ] Set A / Set B: the crosshair follows the mouse, a click locks it, Esc cancels, and the green dot shows.
- [ ] Teach: only missing items are asked for (all items if none are missing). The box is trimmed to the name. Esc
      cancels.

**Making**
- [ ] MAKE / F6 makes N of the selected item (Ceil(N/2) brews with 2× on). STOP / F8 stops within ~20 ms.
- [ ] Clicking away pauses, and clicking back into Roblox resumes.
- [ ] Bulk: parse errors show. Confirm shows have/need. Recount works. After a run it resets to the default.

**Counting and Silver**
- [ ] Ingredients/Ingots: UPDATE counts. "?" can be clicked to teach a digit.
- [ ] Silver: a number → PLAN, and MAX, both reach a Confirm screen that shows the silver. Use chips toggle. The
      skill tab cycles and changes prices (9/18/30 for swords with Advanced Smith).
- [ ] `tests\run-tests.ps1` passes.

---

## 5. Suggested next housekeeping

- **Git:** done on 2026-11-28. The project is the local **RogueLineageTools** repo, with no remote.
  `PotionMacro/settings.ini` is in `.gitignore` because it holds machine-specific screen positions; the macro creates
  it with defaults when it's missing.
- **Decide on one settings file vs one per feature** before step 8.
- **Teach the four bars** (Copper Bar, Tin Bar, Iron Bar, Mythril Bar), then test Blacksmith in game. That is the
  biggest untested area.

### The Rogue Lineage look (added 2026-11-28, not yet tested in game)
- Amount / Click / Brew numbers are readable and editable, with no dark box around them.
- Hover Status: it stretches across the bottom row and back, with no leftovers or clipped corners.
- Eye: click collapses/expands, drag moves, right-click menu still opens; the Downwards layout looks right.
- Recipe dropdown and the Ingredients, Bulk, Confirm and Silver popups look right and their buttons work.
- Rename `fonts\SourceSans3-Bold.ttf` and restart: no error, text falls back to Segoe UI. Rename it back.
- Blacksmith: anvil tiers + the 1.17×/1.33× badge, Set Anvil / Set Hammer, Silver metal toggles (selected = cream).
- A full brew run still works (only the look changed).
