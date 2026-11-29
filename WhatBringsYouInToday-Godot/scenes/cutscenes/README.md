# Cutscenes & Intro Progression - Core Gameplay / UI Agent Spec

Full scene script & technical specs live in [`story/INTRODUCTION.md`](../../story/INTRODUCTION.md).
Data manifest lives in [`data/story/intro_manifest.json`](../../data/story/intro_manifest.json) and tutorial shoppers live in [`data/story/tutorial_customers.json`](../../data/story/tutorial_customers.json).

## Scenes to Build Here (Godot 4.5.1)
- `cutscene_player.tscn` (+ `scripts/cutscene_player.gd`)
  - Plays 16-bit pixel art cutscene plates (`texture_filter = NEAREST`), supports smooth camera zoom-out tweens (Scene 0.1 van crash), looping sprite overlays (smoke, hazard blink), JRPG portrait slots, Inner Thought box style, Phone Call overlay, Mechanic Callout Cards (Scene 0.3), and a Skip button.
  - Responsive Landscape layout: Desktop (`1280x720` landscape) + Mobile (`16:9` / `20:9` two-thumb handheld landscape with `>= 20px` dialogue text & `>= 48px` touch buttons).
- `title_card_overlay.tscn`
  - Non-blocking transparent overlay for Scene 2.1 (*WHAT BRINGS YOU IN TODAY? - Day 3 Solo Shift*) that dissolves cleanly into live gameplay.

## Extensions to Existing Systems
1. `scripts/shift_state.gd`: Add Day/Story state machine (`PROLOGUE_CRASH` → `PROLOGUE_APPLY` → `PROLOGUE_INTERVIEW` → `DAY_1_SHADOW` → `DAY_1_BREAK` → `DAY_2_RHYTHM` → `DAY_2_OFFICE` → `DAY_3_SOLO`) + `tutorial_safe_mode: bool`.
2. `scenes/podium_view.tscn` & `scripts/podium_view.gd`:
   - Add Dale sidekick overlay layer (visible on `DAY_1_SHADOW` & `DAY_2_RHYTHM`; gone on `DAY_1_BREAK` & `DAY_3_SOLO+`).
   - Add **[Say: "What brings you in today?"]** greeting button before customer prompts reveal.
   - Add **[Ask Walkie: Where is this?]** query button (instant helpful answers during Tutorial; slight delay/friction in Day 3+ real shifts to reward memorizing the store).
