# What Brings You In Today? (WBYIT) — Project Bible & Rules

> **For any new agent / conversation:** Read this file first before editing code, writing dialogue, generating art, or composing audio.

---

## 1. HARD RULE: Zero Real-World Brands / Trademarks (Legal Safety)

**NEVER** use real store names, department brands, or manufacturer/product trademarks in art, logos, UI, or dialogue. Always use in-universe parodies from the table below (and add any new parodies here so every chat stays consistent):

| Real Brand / Term (FORBIDDEN) | WBYIT In-Universe Replacement |
|---|---|
| Best Buy | **Better Buy** (or **Blue Box**) |
| Geek Squad / Geekmobile | **Tech Bench** (or **Nerd Crew**) / **Tech Bench Field Van** |
| Pacific Sales | **Atlantic Appliances** |
| Samsung | **Sunsung** |
| Apple / Macintosh / iPhone | **Pear** / **PearBook** / **pPhone** |
| Dell | **Dull** |
| HP | **H-Pee** |
| Brother | **Cousin** |
| Sears | **Mears** |
| Zoom | **Boom** |
| Gatorade | **Volt-Ade** |
| Alexa / Echo | **Alec-Sa / ChatterPuck** |
| Best Buy Credit Card / My Best Buy | **Better Buy Card** / **BluePerks** |
| Totaltech / Geek Squad Protection | **BetterCare Total** / **Tech Bench Shield** |
| IJOS / Kenexa / BBY Connect | **BlueBox Career Portal** |
| Western Digital / Seagate | **EastByte** / **DataVault** |
| Pioneer / Kenwood / Sony | **Trailblazer Audio** / **Soniq** |
| HDMI / USB-C / Wi-Fi | Generic tech standards are fine (industry standards, not brand trademarks), or parody for comedy |

---

## 2. Core Gameplay Architecture & Canonical Store Geography

- **Primary Mode — 1st-Person Host Podium (`scenes/podium_view.tscn`):**
  - Fixed-station POV behind the wooden Host Podium facing the front sliding glass entrance doors.
  - **Canonical Podium Orientation (LOCKED — Never Flip Left/Right):**
    - **LOOK LEFT (`A` / Swipe Left):** Main Sales Floor aisles (`Portable Audio`, `Computers`, `Home Theater`, `Tech Bench`, plus backroom access to `Warehouse` and `The Hub`).
    - **CENTER:** Sliding glass `ENTER` doors, approaching shoppers, Host Podium surface.
    - **LOOK RIGHT (`D` / Swipe Right):** `Store Pickup & Checkout` counters.
  - Real retail rhythm: natural lulls + sudden surges, cryptic shopper clues (NO cheat department highlights).
  - **Canonical Walkie-Talkie Rule (Day 1–2 vs. Day 3+):**
    - **Days 1–2 (Training):** **Dale** stands beside you (except during his 30-min break) and mentors you.
    - **Day 3+ (Solo Shifts):** **Dale is 100% GONE** after transferring to Store #0189 at the end of Day 2 (no safety net, no off-shift texts — the isolation is deliberate). All Channel 1 walkie answers, location checks, and roasts come strictly from **Floor Coworkers** (`COMPUTERS`, `HOME THEATER`, `PORTABLE AUDIO`, `WAREHOUSE`, `STORE PICKUP`, `TECH BENCH`) and **MOD**.
- **Secondary Mode — Top-Down Walkable Store (`scenes/floor_view.tscn`):**
  - Always-available **"Leave Desk"** option (sometimes ordered by MOD, always a tempting mistake).
  - Walking off-podium triggers retail snowball friction: aisle ambushes, not-downstocked shelves forcing Warehouse runs, chatty coworkers, and escalating Floor/MOD walkie alerts as the front door goes unstaffed.

---

## 3. Art Direction & Resolution Split

Do **NOT** blow up tiny top-down overworld sprites to fill the 1st-person podium view. Keep distinct art tiers:

1. **Top-Down Walk-Around Sprites (`assets/sprites/`):**
   - Crisp low-res pixel art (`nearest` filter), small scale matching the 3/4 pixel rooms (`assets/rooms/`).
   - Used *only* when walking around the store floor.
   - **Protagonist Continuity:** Top-down `player_*` sprites must match the bearded veteran protagonist (no glasses), not Dale.
2. **16-Bit Pixel Art Cutscenes (`assets/cutscenes/`):**
   - Dedicated 16-bit SNES/GBA-era narrative pixel art plates & layered animated scenes (`nearest` filter, native `480x270` scaled cleanly to `1280x720` `16:9` landscape for both Desktop and Mobile).
   - Used for story cutscenes: Opening Prologue (smoking **Tech Bench** field van crash, 30-day unpaid job hunt on the **BlueBox Career Portal**, Back-Office Host Interview), End-of-Day-2 Manager Office Transfer Meeting, and future story beats.
   - See `story/INTRODUCTION.md` and `assets/cutscenes/README.md` for full shot lists, animation layers, and palettes.
3. **Dialogue Portraits (`assets/portraits/`) — JRPG / Anime Style (Staff, Named Regulars & Story Bosses):**
   - Dramatic, high-res anime-style character renderings displayed on the left/right side of dialogue boxes (a la *Ace Attorney* / *Persona* JRPG dialogue busts) for exaggerated comedic contrast with mundane retail problems.
   - **Scope:** Reserved for **store staff**, **named recurring regulars**, **story-critical shoppers**, and **mini-bosses** (so an anime portrait sliding in immediately signals a VIP/story moment rather than trying to hand-draw 1,000+ daily shoppers).
   - Target resolution: `512x640` bust-up (or `512x512`) transparent PNGs, flush to bottom edge, with expression variants where useful (`neutral`, `confused`, `angry`, `dead_inside`, `wry_smile`, `composed`).
   - **Protagonist vs. Dale Visual Identity & Progressive Retail Aging (LOCKED):**
     - **Player (Protagonist):** Rugged, bearded 30s/40s veteran ex-Field Tech (swap from current `dale_neutral.png` design → becomes `player_neutral.png`). **Progressive Grey-Hair Gag:** As days/weeks progress at the Host Podium, the Player's portrait visibly accumulates stress grey hairs (`stage0_fresh` → `stage1_grey_temples` → `stage2_salt_and_pepper`)!
     - **Dale (Host Trainer, Days 1–2 only):** Younger, clean-shaven, glasses-wearing Blue Shirt prodigy who effortlessly memorized every peg in the building (swap from current `player_neutral.png` design → becomes `dale_neutral.png`).
   - Cast roster to build out (with intentional demographic diversity across staff & named regulars per §3.1): **Player (Tech Bench Field Polo + Blue Shirt + Grey-Hair Aging Tiers)**, **Dale**, **MOD**, **Store Manager / GM**, **Field Ops Manager Marcus (Phone)**, **Other Driver**, **Named Floor Coworkers**, **Devil-Tail Karen**, **Confused Husband**, **Impatient Parking-Lot Shopper**, **Business Traveler**, **Basement Dad**, **Panicked Aunt**, etc.
   - See `assets/portraits/README.md` for the full portrait & expression backlog.
4. **Procedural Daily Shoppers — Shared `CustomerDNA` Continuity System (`assets/podium/customers/`, `assets/sprites/`):**
   - To support realistic big-box store volume (~1,000 shoppers/day) without repetition, generic daily shoppers are generated from a single seeded `CustomerDNA` dictionary (body silhouette, skin tone ramp, hair style/color, top, bottoms, mood/expression, accessory, held prop) rendered via modular, anchor-locked pixel-art layers + a 4-tone palette-swap shader.
   - **Podium ↔ Floor Continuity:** Both the 1st-person Host Podium (`CustomerPodiumRig`) and the top-down 8-bit walk-around floor (`CustomerFloorRig`) read the exact same `CustomerDNA` so a customer routed from the front door appears in the exact same outfit and hair/hat on the sales floor.
   - **Floor Ambush Portraits:** Procedural shoppers reuse a zoomed head-and-shoulders view of their `CustomerPodiumRig` in dialogue popups, keeping full JRPG anime busts exclusive to named cast & story beats.
5. **Room & POV Backgrounds (`assets/podium/`, `assets/rooms/`):**
   - Must be scrubbed of any real-world logos (`SAMSUNG`, `APPLE`, `MACINTOSH`, `PACIFIC SALES`, etc.).
   - Includes **Day 1–2 Podium Variant** (Dale standing alongside the podium) vs. **Day 3+ Solo Podium** (empty space next to the player).

### 3.1 Customer Diversity, Retail Satire & Anti-Stereotyping Policy (HARD RULE)

> **Core Principle — Equal-Opportunity Retail Satire:** In real big-box retail, both wonderful customers and absolute nightmares come from every walk of life. WBYIT satirizes **universal retail behavior**, never demographics.

1. **Strict Orthogonality (Zero Demographic Weighting in Code):**
   - In the procedural `CustomerDNA` generator, **visual identity traits** (skin tone, hair texture/style, age, gender presentation, body silhouette) MUST be rolled **100% independently** from **behavioral archetypes** (kind/patient, confused, entitled/rude, serial returner, coupon arguer, shrink/shoplifting suspect, tech-illiterate, corporate VIP).
   - **NEVER** bind, weight, or restrict negative archetypes (such as thieves, scammers, or rude shoppers) — or positive archetypes — to any skin tone, age bracket, gender, or style. A shoplifter is equally likely to wear a business suit, athleisure, or a hoodie; a snooty shopper or a total lifesaver can have any background.
2. **Punch at the *Behavior*, Never the *Identity*:**
   - Comedy and parody target **shared retail absurdities** — ignoring giant aisle signs, asking for "wireless HDMI," returning an ancient toaster without a receipt, holding up a line over an expired coupon, or carrying a mystery Ziploc bag of tangled cables.
   - Visual comedy comes from **expressions, posture, outfits, and props** (crinkled notes, angry phone screens, tangled cords, sweating over a dead laptop, cartoonish boss flair like Devil-Tail Karen's literal tail) — **NEVER** exaggerated racial/ethnic facial caricatures, mocked accents, or cultural stereotypes.
3. **Authentic Everyday Cross-Section (Procedural & Named Cast):**
   - Modular character kits must include a full, natural spectrum of **skin tones** (6–8 balanced ramps), **hair textures & headwear** (straight, wavy, curly, coils, braids, locs, buns, balding, caps, beanies, headscarves), **ages** (young adults through seniors), and **body types** reflecting an actual metropolitan big-box store crowd.
   - **Named Cast Balance Audit:** Hand-crafted VIPs, story bosses, recurring regulars, and store staff must be reviewed as a complete roster so neither the "problem customers" nor the "sympathetic characters/staff" skew monolithically toward a single demographic.

---

## 4. Platform Strategy: Desktop + Mobile Landscape (`16:9` / `20:9`)

Run **one shared Godot 4.5.1 codebase** in **Landscape orientation** across both PC and Android phones (so 16-bit `480x270` cutscenes, panoramic Podium POV art, JSON data, and UI never drift out of sync):
- **Desktop Profile (`1280x720` landscape):** Side-by-side main viewport (`960x656`) + persistent right-hand Walkie-Talkie panel (`320x656`).
- **Mobile Landscape Profile (`16:9` / `20:9` two-thumb handheld):** Full-width panoramic viewport, large legible typography (`>= 18–22px` base), generous two-thumb touch targets (`>= 48px` height), swipe/tap Left-Right pan, tap-to-walk floor controls, and a **collapsible slide-over Walkie-Talkie drawer** with live unread badge so the radio panel doesn't crowd small phone screens.

---

## 5. Multi-Conversation Ownership Map (Drop-In Folders)

Split specialized work into focused conversations, each owning its lane without stepping on other systems:

| Conversation / Discipline | Owns These Files / Folders | Contract |
|---|---|---|
| **Core Gameplay & Mobile UI** | `scripts/`, `scenes/`, `scenes/cutscenes/`, `project.godot` | Reads data from `data/*.json` & `data/story/*.json` and assets by path; owns Desktop & Mobile layouts, Cutscene Player, and Tutorial/Day State Machine |
| **Story, Dialogue & Scenarios** | `story/`, `data/story/`, `data/customers.json`, `data/floor_events.json` | Directs scenes, cutscenes, narrative arcs, shoppers, cryptic clues, Dale/MOD banter, floor ambushes & management tasks (obeys Brand Rule!) |
| **Art & Portraits** | `assets/cutscenes/`, `assets/portraits/`, `assets/rooms/`, `assets/podium/`, `assets/sprites/` | Produces 16-bit pixel art cutscenes, JRPG anime portraits, brand-free room backgrounds, and overworld sprites |
| **Music & SFX** | `assets/audio/`, `assets/audio/cutscenes/`, `data/audio_manifest.json`, `scripts/sfx.gd` | Cutscene BGM & ambience, Store Muzak loops, door chimes, walkie squelches, ambush stings, character voice blips |

---

## 6. Asset Attribution & AI Transparency Policy (MANDATORY)

> **Rule for every agent / conversation going forward:** Whenever you add ANY external asset (audio, sprites, portraits, fonts, shaders, etc.) OR generate/synthesize an asset with AI, you **MUST** log it in the attribution table below with:
> 1. **Asset / Folder Path**
> 2. **Creator / Origin** (original human creator + source link for open-source/CC assets, or the AI tool/agent name for AI-generated assets — we are 100% transparent about AI usage)
> 3. **License** (only use commercial-safe royalty-free / Public Domain / CC0 / CC-BY / original project-owned assets)

### Audio Credits (`assets/audio/`)

| Asset(s) | Creator / Source | License |
|---|---|---|
| `assets/audio/ambience/shopper_chatter_light.ogg` | **natalie** — [Wikimedia Commons: `File:Shopping mall less crowded.ogg`](https://commons.wikimedia.org/wiki/File:Shopping_mall_less_crowded.ogg) (trimmed & crossfade-looped by Antigravity) | Public Domain |
| `assets/audio/ambience/shopper_chatter_busy.ogg` | **thore** — [Wikimedia Commons: `File:1 minute at the alexa mall in berlin.ogg`](https://commons.wikimedia.org/wiki/File:1_minute_at_the_alexa_mall_in_berlin.ogg) (trimmed & crossfade-looped by Antigravity) | Public Domain |
| `assets/audio/ambience/clock_tick_loop.ogg` | **Saaabaaato** — [Wikimedia Commons: `File:Clock (tic tac).ogg`](https://commons.wikimedia.org/wiki/File:Clock_(tic_tac).ogg) (crossfade-looped by Antigravity) | CC0 1.0 Public Domain |
| `assets/audio/sfx/door_whoosh_open.wav`, `door_whoosh_close.wav` | **ezwa** — [Wikimedia Commons: `File:Sliding door of veranda opening.ogg`](https://commons.wikimedia.org/wiki/File:Sliding_door_of_veranda_opening.ogg), layered with pneumatic/servo whoosh synthesized by **Antigravity (AI)** | Public Domain / CC0 |
| `assets/audio/sfx/walkie_chirp.wav`, `walkie_urgent.wav`, `walkie_roger.wav` | **Oreocooke** — [Wikimedia Commons: `File:Static B.wav`](https://commons.wikimedia.org/wiki/File:Static_B.wav), layered with PTT chirps & roger beep synthesized by **Antigravity (AI)** | CC0 1.0 Public Domain |
| `assets/audio/muzak/muzak_bossa_aisle.ogg`, `muzak_smooth_electronics.ogg`, `muzak_pa_click_on.wav`, `muzak_pa_click_off.wav` | **Antigravity (AI)** — procedurally composed & ceiling-speaker EQ-filtered via Python/NumPy/SciPy | Original / Project Asset (CC0) |
| `assets/audio/ambience/fluorescent_hum.ogg` | **Antigravity (AI)** — procedurally synthesized 60/120/180Hz ballast hum & HVAC bed | Original / Project Asset (CC0) |
| `assets/audio/sfx/door_chime.wav`, `pa_chime.wav`, `scanner_beep.wav`, `cart_roll_1.wav`, `cart_roll_2.wav`, `cart_crash_cart.wav`, `cart_crash_shelf.wav`, `ui_click.wav`, `ui_confirm.wav`, `ui_wrong.wav`, `ambush_sting.wav` | **Antigravity (AI)** — procedurally synthesized retail foley & UI SFX via Python/NumPy/SciPy | Original / Project Asset (CC0) |
| `assets/audio/voices/voice_*.wav` (`player`, `dale`, `mod`, `karen`, `shopper_low`, `shopper_mid`, `shopper_high`) | **Antigravity (AI)** — formant-filtered "blibby blibbedy" dialogue voice blips via Python/NumPy/SciPy | Original / Project Asset (CC0) |

### Art & Portrait Credits (`assets/podium/`, `assets/portraits/`, `assets/ui/`)

| Asset(s) | Creator / Source | License |
|---|---|---|
| `assets/podium/front_doors_pov.png`, `assets/ui/store_map.png` | Existing project backgrounds brand-scrubbed & watermark-cleaned by **Antigravity (AI)** (`SAMSUNG` → `SUNSUNG`, `Pacific Sales` → `Atlantic Appliances`, `Geek Squad` → `Tech Bench`) | Original / Project Asset |
| `assets/podium/customers/*.png` (`confused_husband`, `impatient_shopper`, `business_traveler`, `basement_dad`, `panicked_aunt`, `devil_tail_karen`) | **Antigravity (AI)** — generated pixel-art 1st-person POV sprites, chroma-keyed & despilled via Python/Pillow/NumPy | Original / Project Asset |
| `assets/portraits/*.png` (`confused_husband_neutral`, `impatient_shopper_neutral`, `business_traveler_neutral`, `basement_dad_neutral`, `panicked_aunt_neutral`, `devil_tail_karen_angry`, `player_neutral`, `dale_neutral`, `mod_neutral`) | **Antigravity (AI)** — generated JRPG/anime dialogue busts, chroma-keyed & despilled via Python/Pillow/NumPy | Original / Project Asset |


---

## 7. Feature Completion Gate ("The Door Problem" 6-Hat Checklist)

Before any feature, sprint, or drop-in asset batch is marked complete by the Orchestrator, it **MUST** pass all 6 checks:

1. **Design & Canon Alignment:** Matches `PROJECT_BIBLE.md` store geography (**Right = Store Pickup**, **Left = Main Sales Floor**), Day 3+ radio rules (Dale 100% gone after Day 2), and data-driven JSON structure.
2. **Art & Diversity Check:** Correct resolution tier (`nearest` pixel art vs. `512x640` JRPG busts), zero stretched pixels, and compliance with §3.1 Equal-Opportunity Retail Satire & Named Cast balance.
3. **Audio & Diegetic Feedback:** Connected cleanly to `Sfx` (typewriter voice blips, spatial cues, Muzak/ambience state).
4. **Legal & Attribution Scrub:** Zero real-world trademarks/logos in text or pixels, zero generative AI watermarks, and all assets logged in §6.
5. **QA & Playability Verification:** Verified in Godot 4.5.1 (headless screenshot proof + zero script/parse warnings + edge-case input checks across Desktop & Mobile Landscape).
6. **Development Security Review (Distinct from In-Game AP/Security):**
   - **Secrets & Repo Hygiene:** Zero hardcoded API keys, tokens, keystore passwords, or `.env` leaks in source or git history.
   - **Safe Data & Save Deserialization:** Strictly parse untrusted/external data via `JSON.parse_string()` with type validation; **NEVER** use `ConfigFile.load()`, `ResourceLoader.load()`, or `Expression` on `user://` save files (prevents Godot `Object` deserialization RCE exploits).
   - **Path Sanitization:** Restrict all dynamic asset loads to whitelisted `res://` directories and save writes strictly to fixed `user://` filenames (zero path traversal).
   - **Platform Least Privilege:** Android export manifest requests zero unnecessary permissions (no camera, contacts, microphone, or external storage permissions).

---

## 8. Future Systems Parking Lot (Do NOT Implement Until Specified by Creative Director)

> **Important Note for All Agents:** The Creative Director (Tom) has lived-experience systems planned for later acts beyond the initial Vertical Slice & Intro Arc. **Do NOT invent placeholder mechanics for these prematurely** — keep our architecture modular so they plug in cleanly once specified:
> - **In-Game Store Security / AP System:** Scope and exact Host gameplay mechanics TBD. *(Distinct from §7 Development Security Review.)*
> - **Nightly Cart Collection Mini-Game:** Potential end-of-shift / closing-time parking lot cart roundup mini-game; mechanics & feel TBD.
> - **General Nightly Store-Closing Duties:** Additional end-of-night retail closing routines beyond cart collection; scope TBD.
