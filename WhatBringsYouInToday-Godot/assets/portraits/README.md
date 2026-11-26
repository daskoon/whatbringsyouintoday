# JRPG Dialogue Portraits — Art Agent Backlog

Target spec per [`PROJECT_BIBLE.md`](../../PROJECT_BIBLE.md): `512x640` bust-up (or `512x512`) transparent PNGs, flush to bottom edge, high-res anime/JRPG dialogue style (*Ace Attorney* / *Persona* vibe).

## Locked Visual Swap & Progressive Aging Rule
1. **Swap Player ↔ Dale (`PROJECT_BIBLE.md` §3):**
   - **Player (Protagonist):** Rugged, bearded 30s/40s veteran ex-Field Tech (swap current `dale_neutral.png` → `player_neutral.png`). Also update top-down `assets/sprites/player_*.png` to match beard + no glasses.
   - **Dale (Trainer, Days 1–2 only):** Younger, clean-shaven, glasses-wearing Blue Shirt prodigy (swap current `player_neutral.png` → `dale_neutral.png`).
2. **Progressive Retail Stress Grey Hairs (Player):**
   - As the campaign progresses, the Player's hair/beard progressively gains grey hairs (`stage0_fresh` → `stage1_grey_temples` → `stage2_salt_and_pepper`).
3. **Named Cast Diversity & Grounded Tone (`PROJECT_BIBLE.md` §3 & §3.1):**
   - **NO "boss" customers or "mini-bosses"** (and no literal cartoon devil tails going forward) — every customer is an ordinary everyday person.
   - Store leadership has **3 Managers (`GM` + 2 Floor Managers)**.
   - All 9 initial busts were light-skinned; intentionally cast diverse skin tones, hair textures, and ages across the **3 Managers**, **Field Ops Manager Marcus**, **Other Driver**, **Named Floor Coworker Allies**, and upcoming returning regulars.

## Existing Portraits (In Folder — Pending Player ↔ Dale Swap)
- `player_neutral.png` *(swap with `dale_neutral.png` so Player = bearded veteran)*
- `dale_neutral.png` *(swap with `player_neutral.png` so Dale = younger glasses Host)*
- `mod_neutral.png`
- `devil_tail_karen_angry.png`
- `confused_husband_neutral.png`
- `impatient_shopper_neutral.png`
- `business_traveler_neutral.png`
- `basement_dad_neutral.png`
- `panicked_aunt_neutral.png`

## New Portraits Needed for Introduction, Tutorial & Aging (`story/INTRODUCTION.md`)

### Player — Prologue Outfit (Black-and-White Tech Bench Field Polo, Bearded)
- `player_tech_composed.png` — Quiet, steady, tired professionalism at the crash & interview.
- `player_tech_tired.png` — Quietly absorbing the 30-day unpaid reassignment news.

### Player — Host Outfit (Better Buy Blue Shirt + Walkie Mic, Bearded)
- `player_awkward.png` — Wry, humbling *"I'm a veteran tech and now I'm saying hi"* expression.
- `player_dead_inside.png` — Processing *"Dale is transferring tomorrow."*
- `player_focused.png` — Day 3 morning, deep breath before the doors slide open.
- **Retail Aging Tiers (Later Acts):** `player_grey1_neutral.png`, `player_grey1_dead_inside.png`, `player_grey2_neutral.png`, `player_grey2_dead_inside.png`.

### New Introduction Cast (Cast Diversely per `PROJECT_BIBLE.md` §3.1)
- `other_driver_flustered.png` — Mid-call with 911, gesturing sharply.
- `field_mgr_phone.png` — Stylized phone-call frame for Marcus (Field Ops Manager).
- `gm_neutral.png` — Store Manager (GM), collared Better Buy manager shirt, crisp clipboard/name tag.
- `gm_polite_smile.png` — Corporate warm smile that delivers terrible news like it's a promotion.
- `gm_clipboard.png` — Glancing down at schedule/resume sheet.

### Existing Cast — Expression Variants Needed
- `dale_grin.png` — Easy, warm glasses-wearing grin (*"This job is easy."*).
- `dale_knowing.png` — Slight lean-in for "by-the-book vs. real-world" advice.
- `dale_casual_wave.png` — Heading to break / leaving permanently at the end of Day 2.
- `mod_stressed.png` — Day 3+ lean-floor radio panic.
