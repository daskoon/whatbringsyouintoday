# 16-Bit Pixel Art Cutscenes - Art Agent Spec

Full narrative & camera direction lives in [`story/INTRODUCTION.md`](../../story/INTRODUCTION.md).
Structured scene manifest lives in [`data/story/intro_manifest.json`](../../data/story/intro_manifest.json).

## Technical Spec
- **Style:** 16-bit SNES/GBA narrative pixel art (grounded, slightly desaturated realism for the crash/apartment; crisp sterile lighting for the Better Buy office).
- **Native Resolution:** `480x270` PNGs (`nearest` filter, NO anti-aliasing, NO blur).
- **Shared Landscape Framing:** Both Desktop (`1280x720`) and Mobile (`16:9` / `20:9` two-thumb handheld) run in Landscape, so full `480x270` compositions display cleanly without vertical cropping.
- **Protagonist Continuity:** In `crash_player_sheet.png` and `apartment_desk_bg.png`, depict the Player as the **bearded veteran Field Tech (no glasses)** per `PROJECT_BIBLE.md` §3.
- **Brand Rule:** **ZERO** real-world trademarks. Use **Tech Bench** (orange-and-black badge), **Better Buy**, **Dull**, **BlueBox Career Portal**, **Better Buy Card**.

## Backlog by Folder

### `prologue/`
- `crash_van_bg.png` - Overcast suburban 4-lane road, wet asphalt, dented silver sedan, Other Driver pacing on phone in mid-ground.
- `crash_van_fg.png` - Crumpled black-and-white **Tech Bench Field Van** front end with bent **Tech Bench** badge (layered for smooth slow zoom-out from hood).
- `crash_smoke_sheet.png` - 4-frame looping pixel radiator smoke/steam sheet (transparent PNG).
- `crash_hazards_overlay.png` - Additive amber hazard-light glow overlay (transparent PNG, toggled on/off on `0.6s` blink timer).
- `crash_player_sheet.png` - 2-frame composed idle of Player in Tech Bench polo (holding insurance card / holding phone).
- `apartment_desk_bg.png` - Dusk apartment desk, wall calendar with red X marks, warm desk lamp, cool **Dull** laptop screen glow.
- `career_portal_ui.png` - 16-bit **BlueBox Career Portal** UI plate showing grayed-out Tech Bench/Sales roles and highlighted **Front Door Host - Store #0412** listing.

### `interview/`
- `gm_office_day.png` - Cramped Better Buy back office, corkboard with KPI / Better Buy Card bar charts, `#1 BLUE BOX LEADER` mug, cool overhead fluorescent lighting.

### `day2_office/`
- `gm_office_evening.png` - Same back office plate re-lit with warm late-afternoon amber leaking through blinds.
- `breakroom_exit.png` - Hallway / side employee exit plate for Dale's parting wave.
