# What Brings You In Today? (WBYIT) - Project Bible & Rules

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
| Apple / Macintosh / iPhone / iPad | **Pear** / **PearBook** / **pPhone** / **PearPad** |
| Dell | **Dull** / **DullBook** |
| Microsoft / Windows | **Macrosoft** |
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

### 1.1 HARD RULE: Zero Em-Dashes or En-Dashes Anywhere (NO EXCEPTIONS)

- **ABSOLUTE BAN:** **NEVER** write an em-dash (`\u2014`) or en-dash (`\u2013`) anywhere in `data/**/*.json`, `scripts/**/*.gd`, UI labels, `story/*.md`, or documentation.
- **Natural Human Punctuation Only:** Do **NOT** lazily swap em-dashes for robotic double-hyphens (`--`) in character speech. Rewrite sentences the way real people talk using periods, commas, colons, ellipses (`...`), or parentheses. Use `" - "` or `" | "` only for compact UI headers/badges when needed.
- **Mandatory Pre-Commit Check:** Every text or script edit must pass a zero-match check for `\u2014` and `\u2013` across the entire `WhatBringsYouInToday-Godot/` project before committing.

---

## 2. Core Gameplay Architecture, Store Geography & Lived Reality

- **Primary Mode - 1st-Person Host Podium (`scenes/podium_view.tscn`):**
  - Fixed-station POV behind the wooden Host Podium facing the front sliding glass entrance doors.
  - **Canonical Store Geography (LOCKED - Never Flip Left/Right):**
    - **LEFT SIDE OF STORE:** Main Sales Floor aisles (`Portable Audio`, `Computers`, `Home Theater`, plus backroom access to `Warehouse` and `The Hub`).
    - **CENTER:** Sliding glass `ENTER` doors, approaching shoppers, Host Podium surface.
    - **RIGHT SIDE OF STORE:** `Store Pickup & Checkout` counters **AND `Tech Bench`** (featuring a **row of ~12 waiting chairs** filled with already-annoyed customers, and usually **only 2 overworked techs** working behind the counter).
    - **Early 3-Day Demo MVP Lock:** Static Left/Right camera panning (`[A]` / `[D]`) and the static `[M]` Map button are **cut and hidden** for the 3-Day Demo MVP. Keep Podium gameplay focused straight ahead on the front entrance doors (true 1st-person left/right live conflict POV is parked in §8 for post-MVP).
    - **Zero Front-Door Line / Pileup Rule (Real Retail Truth):** Customers **NEVER** wait in line or "pile up" at the front entrance of the store. If the Host is tied up or steps away from the podium, incoming shoppers simply **walk right past the podium into the store ungreeted** *(waiting in line at Store Pickup / Checkout or sitting in the ~12 Tech Bench waiting chairs IS real; front-entrance queues are not)*.
  - **The Core Host Tension (Overqualified & Chained to the Stand):**
    - As a veteran ex-Field Tech, **you know exactly how to solve customers' tech problems**, *but you aren't allowed to leave the podium* (not even for a bathroom break without risking a write-up).
    - You hand shoppers off to a **skeleton crew** (**6 to 7 salespeople** working a floor meant for **12 to 24**, half of them staring at their phones, **kids running loose around the store**). Sometimes **nobody shows up** (~1 in 5 queued shoppers get ghosted), the **customer boomerangs back to yell at YOU**, the **GM doesn't answer the walkie**, and when a rep *finally* helps, they **lead by pitching the Better Buy Card**.
  - **Timeline, Management & Progression Without an Arcade Score (LOCKED):**
    - **October Setting:** Starts quietly in **October** (background calendar/autumn details), then **begins looming** once you settle in as November / Black Friday creeps closer. Include **some genuinely good shifts** (smooth flow, patient shoppers who see you're working solo) so the story has real human contrast, not non-stop misery.
    - **Three Managers & Off-Shift Texts:** Store #0412 has **3 managers (`GM` + 2 floor managers)**. Once you find your groove, management calls a **team meeting** and praises you as *"the most important person in the store"*, **purely empty praise** while your **Sales-Per-Hour** metric is still tracked (and impossible to move from the front door, the classic "quit role" trap). **One of the 3 managers texts you off-shift** after work.
    - **No Arcade High Score - Persistent Memory & Allies:** People (returning customers & coworkers) **remember across shifts whether you actually helped them**. Workplace **allies tip you off** about which manager is in a bad mood today or which department is empty.
  - **Canonical Walkie-Talkie, Shift Schedule & Dale Rule (Days 1-2 vs. Day 3+):**
    - **Store #0412 Operating Hours:** **10:00 AM to 9:00 PM**.
    - **Days 1-2 (Overlapping Opening & Closing Shifts):** **Dale** works the opening shift (**10:00 AM to 6:30 PM**, 8 paid hours + 30-min lunch from **2:00 PM to 2:30 PM**), and the **Player** works the closing training shift (**12:30 PM to 9:00 PM**, 8 paid hours + 30-min meal break). You overlap with Dale from `12:30 PM` to `6:30 PM` (except during his `2:00-2:30 PM` lunch), then Dale clocks out on time at `6:30 PM` *(he is NOT skating out on work; his `10:00-6:30` opening shift is finished)* while you hold the podium solo from `6:30 PM` to `8:45 PM` and round up closing carts from `8:45 PM` to `9:00 PM`. Dale transfers out after Day 2 **because he lives closer to Store #0189 and waited months for the spot**. He earned it and is a genuinely good guy, so losing him feels like a real loss.
    - **Day 3+ (Solo Shifts & Early Demo Boundary):** Because HR hasn't backfilled a second Host requisition yet when Dale transfers, the GM puts you down for **10:00 AM to 9:00 PM** open-to-close solo coverage on Day 3 (with pre-approved overtime and a full hour meal break). **Dale is 100% GONE** (never on walkie, **never texts you off-shift**, never helps close). Channel 1 calls come strictly from the **skeleton-crew Floor Coworkers** and the **3 Managers** (when they bother to answer). **Early Demo Milestone:** Runs from the Prologue through the **end of Day 3** (closing cart collection on your first full solo day).
- **Secondary Mode - Top-Down Walkable Store (`scenes/floor_view.tscn`):**
  - Always-available **"Leave Desk"** option (sometimes ordered by management, sometimes desperate when nobody answers a customer, sometimes a bathroom/write-up gamble).
  - Walking off-podium triggers retail snowball friction: aisle ambushes, not-downstocked shelves forcing Warehouse runs, distracted coworkers on phones, kids underfoot, shoppers breezing right past the empty podium ungreeted, and escalating walkie heat as the front door goes unstaffed.
  - **Optional Daytime 1-Cart Bonus ("Mario Mushroom" Alibi):** Management **never** nags about carts during the day (they only care that all 25 are inside at close). However, if you happen to grab a stray cart while walking the floor, wheeling it up front acts as an excuse if MOD asks why you left the desk *and* reduces tonight's outside cart batch by 1 (while always leaving at least 1 cart outside for close).
- **Third Mode - Nightly Closing Cart Collection (`scenes/cart_lot_view.tscn`):**
  - **Authorized Last-15-Minutes Relief:** For the **final 15 minutes** of a closing shift (`8:45 PM` to `9:00 PM`), per the **GM**, rounding up carts out front is part of the Host job. **GM or MOD covers the Host Podium** so you are officially sent outside (Dale's `10:00 AM to 6:30 PM` opening shift already ended at `6:30 PM`).
  - **25 Carts Total & Escalating Closeout Batches:** The store owns **25 carts total**, with escalating playable closeout batches scattered across the dark, sloped parking lot (**`6`** carts outside on Night 1, **`10`** on Night 2, and **`15`** on Night 3 out of the `25` store fleet; daytime alibi carts reduce the night batch by 1 while always leaving at least 1 cart outside for close).
  - **5 Incompatible Cart Types (Minimum 5 Trips):** None of the 5 types nest/stack with each other:
    1. **Flatbed TV / Big-Box Carts** (bottom frame only, for giant TVs/appliances).
    2. **Half-Flat + Kid-Basket Carts** (flat bottom + small upper child basket).
    3. **Modern Blue Full Shopping Carts** (standard grocery-style blue carts).
    4. **5-Year-Old Fleet Full Carts** (older full cart geometry; refuses to stack with modern blue or 10-year-old carts).
    5. **10-Year-Old Fleet Full Carts** (decade-old full cart geometry; refuses to stack with all others).
  - **Longer Stack = Harder to Push + Dual-Wielding Skill Ceiling:** Stacking matching carts elongates the chain, gets louder, and increases weight/turn inertia. Skilled players can **dual-wield** two incompatible cart stacks at once (one in each hand) to cut down trips at the cost of width and heavier handling.
  - **Sloped Hill + Runaway Carts + 6-Inch Curb / Fire-Lane SUV:** The parking lot sits on a **hill**. Leaving a cart/stack unattended to grab another causes it to **roll downhill** (worsened by wind gusts). Only `1` cart can hop a 6-inch curb (`2+` stacks require the single flush ramp, which a last-minute wireless-mouse customer can block in the Fire Lane). *(Note: Cold-hands / temperature meter is disabled via `ENABLE_COLD_HANDS_MECHANIC = false` and parked for potential future winter state.)*
  - **100% Mandatory Sweep (`25/25`):** You **cannot** clock out with even 1 cart left outside. Leaving one in the wind guarantees a morning shopper walking in before open tomorrow demanding a manager over a dented car / **insurance claim**.

---

## 3. Art Direction & Resolution Split

Do **NOT** blow up tiny top-down overworld sprites to fill the 1st-person podium view. Keep distinct art tiers:

1. **Top-Down Walk-Around Sprites (`assets/sprites/`):**
   - Crisp low-res pixel art (`nearest` filter), small scale matching the 3/4 pixel rooms (`assets/rooms/`).
   - Used *only* when walking around the store floor.
   - **Protagonist Continuity:** Top-down `player_*` sprites must match the bearded veteran protagonist (no glasses), not Dale.
2. **16-Bit Pixel Art Cutscenes (`assets/cutscenes/`):**
   - Dedicated 16-bit SNES/GBA-era narrative pixel art plates & layered animated scenes (`nearest` filter, native `480x270` scaled cleanly to `1280x720` `16:9` landscape for both Desktop and Mobile, with zero game HUD or date badges intruding over the cinema frame).
   - **Boot Flow:** Boot goes straight from **Title Screen -> Scene `0.1` Crash Cutscene** (no `.ogv` video crawl at boot).
   - **Modern Store & Office Tech:** WBYIT takes place in the **present day** (post-COVID modern big-box retail). Never depict 1990s CRT monitors, rotary phones, or retro props in back-office or store backgrounds; use modern flatscreen LCD monitors, clean whiteboards, smartphones, and handheld Zebra-style scanners.
   - Used for story cutscenes: Opening Prologue (smoking **Tech Bench** field van crash, climbing inside the van cab as red/blue police lights approach in the rearview mirror, 30-day unpaid job hunt on the interactive scrollable 4-listing **BlueBox Career Portal**, Back-Office Host Interview with podium callout card), End-of-Day-2 Manager Office Transfer Meeting, and future story beats.
   - See `story/INTRODUCTION.md` and `assets/cutscenes/README.md` for full shot lists, animation layers, and palettes.
3. **Dialogue Portraits (`assets/portraits/`) - JRPG / Anime Style (Staff & Grounded Everyday People, NO "Bosses"):**
   - High-res anime/expressive character renderings displayed on the left/right side of dialogue boxes (`512x640` bust-up transparent PNGs, flush to bottom edge).
   - **HARD TONE RULE - Ordinary People, Never "Bosses" or "Mini-Bosses":** There are **NO "boss customers" or "mini-bosses"** in WBYIT (and no cartoon monster gimmicks like literal devil tails going forward). Even the most furious, entitled, or exhausted shoppers are **ordinary human beings** having a real retail collision.
   - **Scope:** Reserved for **store staff** (Player, Dale, the **3 Managers: GM + 2 Floor Managers**, recurring Floor Allies), **returning regulars who remember you**, and **story-significant everyday shoppers**.
   - **Protagonist vs. Dale Visual Identity & Progressive Retail Aging (LOCKED):**
     - **Player (Protagonist):** Rugged, bearded 30s/40s veteran ex-Field Tech (swap from earlier `dale_neutral.png` design -> `player_neutral.png`). **Progressive Grey-Hair Gag:** As October shifts drag on at the Host Podium, the Player's portrait visibly accumulates stress grey hairs (`stage0_fresh` -> `stage1_grey_temples` -> `stage2_salt_and_pepper`)!
     - **Dale (Host Trainer, Days 1-2 only):** Younger, clean-shaven, glasses-wearing Blue Shirt who effortlessly memorized every peg in the building (swap from earlier `player_neutral.png` design -> `dale_neutral.png`).
   - Cast roster to build out (with intentional demographic diversity across staff & named regulars per §3.1): **Player (Tech Bench Field Polo + Blue Shirt + Grey-Hair Aging Tiers)**, **Dale**, **Store Manager (GM)**, **Floor Manager #1 & Floor Manager #2 (the 3-Manager rotation)**, **Field Ops Manager Marcus (Phone)**, **Other Driver**, **Named Floor Coworker Allies**, and **Grounded Returning Shoppers** (`Confused Husband`, `Impatient Parking-Lot Shopper`, `Business Traveler`, `Basement Dad`, `Panicked Aunt`, frustrated Tech Bench waiting-chair customers, etc.).
   - See `assets/portraits/README.md`, [`story/MAYA_CALL_AND_RESEARCH_LEDGER.md`](story/MAYA_CALL_AND_RESEARCH_LEDGER.md), and [`story/INTERACTION_RESEARCH_NOTES.md`](story/INTERACTION_RESEARCH_NOTES.md) for full character, branching podium dialogue, and lore notes.
4. **Procedural Daily Shoppers - Shared `CustomerDNA` Continuity System (`assets/podium/customers/modular/`, `scripts/customer_dna.gd`, `assets/sprites/`):**
   - To support realistic big-box store volume (~1,000 shoppers/day) without cloning bespoke characters, generic and everyday shoppers (`"use_procedural_dna": true`, `"portrait": ""`) are generated via `scripts/customer_dna.gd` (`CustomerDNA`) using independent `behavior_seed` and `appearance_seed` streams and rendered from clean, de-cabled modular pixel-art layers anchor-locked onto a shared **`220x310`** canvas (`assets/podium/customers/modular/*.png`).
   - **Deterministic Podium <-> Floor Continuity:** Each customer instance caches its `CustomerDNA` record across both the 1st-person Host Podium and the top-down walk-around floor so stepping off the stand or greeting a returning regular preserves the exact same appearance.
   - **Procedural Head-and-Shoulders Portraits:** Everyday `CustomerDNA` shoppers automatically display a matching zoomed head-and-shoulders crop of their `220x310` modular rig in `DialogueBox`, keeping hand-drawn `512x640` JRPG busts exclusive to the 6 bespoke shoppers and named store cast. See [`story/CUSTOMER_APPEARANCE_PIPELINE.md`](story/CUSTOMER_APPEARANCE_PIPELINE.md) for full pipeline rules and acceptance checks.
5. **Room & POV Backgrounds (`assets/podium/`, `assets/rooms/`):**
   - Must be scrubbed of any real-world logos (`SAMSUNG`, `APPLE`, `MACINTOSH`, `PACIFIC SALES`, etc.).
   - Includes **Day 1-2 Podium Variant** (Dale standing alongside the podium) vs. **Day 3+ Solo Podium** (empty space next to the player).

### 3.1 Customer Diversity, Retail Satire & Anti-Stereotyping Policy (HARD RULE)

> **Core Principle - Equal-Opportunity Retail Satire:** In real big-box retail, both wonderful customers and absolute nightmares come from every walk of life. WBYIT satirizes **universal retail behavior**, never demographics.

1. **Strict Orthogonality (Zero Demographic Weighting in Code):**
   - In the procedural `CustomerDNA` generator, **visual identity traits** (skin tone, hair texture/style, age, gender presentation, body silhouette) MUST be rolled **100% independently** from **behavioral archetypes** (kind/patient, confused, entitled/rude, serial returner, coupon arguer, shrink/shoplifting suspect, tech-illiterate, corporate VIP).
   - **NEVER** bind, weight, or restrict negative archetypes (such as thieves, scammers, or rude shoppers) or positive archetypes to any skin tone, age bracket, gender, or style. A shoplifter is equally likely to wear a business suit, athleisure, or a hoodie; a snooty shopper or a total lifesaver can have any background.
2. **Punch at the *Behavior*, Never the *Identity*:**
   - Comedy and parody target **shared retail absurdities**: ignoring giant aisle signs, asking for "wireless HDMI," returning an ancient toaster without a receipt, holding up a line over an expired coupon, or carrying a mystery Ziploc bag of tangled cables.
   - Visual comedy and tension come from **real human expressions, posture, outfits, and props** (crinkled notes, angry phone screens, tangled cords, rejected credit card flyers, sweating over a dead laptop, fuming in one of the 12 Tech Bench waiting chairs), **NEVER** cartoon monster/"boss" tropes, exaggerated racial/ethnic facial caricatures, mocked accents, or cultural stereotypes.
3. **Authentic Everyday Cross-Section (Procedural & Named Cast):**
   - Modular character kits must include a full, natural spectrum of **skin tones** (6 to 8 balanced ramps), **hair textures & headwear** (straight, wavy, curly, coils, braids, locs, buns, balding, caps, beanies, headscarves), **ages** (kids running loose with parents, young adults through seniors), and **body types** reflecting an actual metropolitan big-box store crowd.
   - **Named Cast Balance Audit:** Hand-crafted recurring regulars and store staff must be reviewed as a complete roster so neither the difficult customers nor the sympathetic allies/staff skew monolithically toward a single demographic.

---

## 4. Platform Strategy: Desktop + Mobile Landscape (`16:9` / `20:9`)

Run **one shared Godot 4.5.1 codebase** in **Landscape orientation** across both PC and Android phones (so 16-bit `480x270` cutscenes, Podium POV art, JSON data, and UI never drift out of sync):
- **Boot Flow:** Launches straight into the **Title Screen -> Scene `0.1` Crash Cutscene** (no `.ogv` video crawl).
- **Desktop Profile (`1280x720` full widescreen):** Full `1280px` (`1280x720`) widescreen viewport across Title Screen, Story Cutscenes, Podium shifts, Walkable Store Floor, and Nightly Cart Collection (replacing the retired `320px` right-hand walkie chat sidebar), paired during shifts with an **interactive corner Walkie-Talkie hardware UI** (`assets/ui/walkie_device.png` on a transparent background: clickable center circular PTT button to radio the floor + live dialog box + top rotary volume dial to shrink or mute/tuck away).
- **Mobile Landscape Profile (`16:9` / `20:9` two-thumb handheld):** Full-width `1280px` panoramic viewport, large legible typography (`>= 18-22px` base), generous two-thumb touch targets (`>= 48px` height), tap-to-walk floor controls, and the same **interactive corner Walkie-Talkie hardware UI** (with rotary volume dial to shrink or mute/tuck away so it never crowds small phone screens).

---

## 5. Multi-Conversation Ownership Map (Drop-In Folders)

Split specialized work into focused conversations, each owning its lane without stepping on other systems:

| Conversation / Discipline | Owns These Files / Folders | Contract |
|---|---|---|
| **Core Gameplay & Mobile UI** | `scripts/`, `scenes/`, `scenes/cutscenes/`, `project.godot` | Reads data from `data/*.json` & `data/story/*.json` and assets by path; owns Desktop & Mobile layouts, Cutscene Player, and Tutorial/Day State Machine |
| **Story, Dialogue & Scenarios** | `story/`, `data/story/`, `data/customers.json`, `data/floor_events.json` | Directs scenes, cutscenes, narrative arcs, shoppers, cryptic clues, Dale/MOD banter, floor ambushes & management tasks (obeys Brand Rule & Zero Em-Dash Rule!) |
| **Art & Portraits** | `assets/cutscenes/`, `assets/portraits/`, `assets/rooms/`, `assets/podium/`, `assets/sprites/` | Produces 16-bit pixel art cutscenes, JRPG anime portraits, brand-free room backgrounds, and overworld sprites |
| **Music & SFX** | `assets/audio/`, `assets/audio/cutscenes/`, `data/audio_manifest.json`, `scripts/sfx.gd` | Cutscene BGM & ambience, Store Muzak loops, door chimes, walkie squelches, ambush stings, character voice blips |

---

## 6. Asset Attribution & AI Transparency Policy (MANDATORY)

> **Rule for every agent / conversation going forward:** Whenever you add ANY external asset (audio, sprites, portraits, fonts, shaders, etc.) OR generate/synthesize an asset with AI, you **MUST** log it in the attribution table below with:
> 1. **Asset / Folder Path**
> 2. **Creator / Origin** (original human creator + source link for open-source/CC assets, or the AI tool/agent name for AI-generated assets; we are 100% transparent about AI usage)
> 3. **License** (only use commercial-safe royalty-free / Public Domain / CC0 / CC-BY / original project-owned assets)

### Audio & Video Credits (`assets/audio/`, `assets/cutscenes/intro_crawl.ogv`)

| Asset(s) | Creator / Source | License |
|---|---|---|
| `assets/cutscenes/intro_crawl.ogv` | **Tom (Creative Director)** - original `wbyit` opening crawl video (`intro_video.mp4`), transcoded to `1280x720` Ogg Theora/Vorbis via `ffmpeg` | Original / Project Asset |
| `assets/audio/ambience/shopper_chatter_light.ogg` | **natalie** - [Wikimedia Commons: `File:Shopping mall less crowded.ogg`](https://commons.wikimedia.org/wiki/File:Shopping_mall_less_crowded.ogg) (trimmed & crossfade-looped by Antigravity) | Public Domain |
| `assets/audio/ambience/shopper_chatter_busy.ogg` | **thore** - [Wikimedia Commons: `File:1 minute at the alexa mall in berlin.ogg`](https://commons.wikimedia.org/wiki/File:1_minute_at_the_alexa_mall_in_berlin.ogg) (trimmed & crossfade-looped by Antigravity) | Public Domain |
| `assets/audio/ambience/clock_tick_loop.ogg` | **Saaabaaato** - [Wikimedia Commons: `File:Clock (tic tac).ogg`](https://commons.wikimedia.org/wiki/File:Clock_(tic_tac).ogg) (crossfade-looped by Antigravity) | CC0 1.0 Public Domain |
| `assets/audio/sfx/door_whoosh_open.wav`, `door_whoosh_close.wav` | **ezwa** - [Wikimedia Commons: `File:Sliding door of veranda opening.ogg`](https://commons.wikimedia.org/wiki/File:Sliding_door_of_veranda_opening.ogg), layered with pneumatic/servo whoosh synthesized by **Antigravity (AI)** | Public Domain / CC0 |
| `assets/audio/sfx/walkie_chirp.wav`, `walkie_urgent.wav`, `walkie_roger.wav` | **Oreocooke** - [Wikimedia Commons: `File:Static B.wav`](https://commons.wikimedia.org/wiki/File:Static_B.wav), layered with PTT chirps & roger beep synthesized by **Antigravity (AI)** | CC0 1.0 Public Domain |
| `assets/audio/muzak/muzak_bossa_aisle.ogg`, `muzak_smooth_electronics.ogg`, `muzak_pa_click_on.wav`, `muzak_pa_click_off.wav` | **Antigravity (AI)** - procedurally composed & ceiling-speaker EQ-filtered via Python/NumPy/SciPy | Original / Project Asset (CC0) |
| `assets/audio/ambience/fluorescent_hum.ogg`, `night_lot_wind.wav` | **Antigravity (AI)** - procedurally synthesized 60/120/180Hz ballast hum, HVAC bed, cold October night parking-lot wind gusts & distant highway drone via Python/NumPy/SciPy | Original / Project Asset (CC0) |
| `assets/audio/sfx/door_chime.wav`, `pa_chime.wav`, `scanner_beep.wav`, `cart_roll_1.wav`, `cart_roll_2.wav`, `cart_roll_loop_single.wav`, `cart_roll_loop_stack.wav`, `cart_squeak_10yr_loop.wav`, `cart_nest_clunk.wav`, `cart_mismatch_clang.wav`, `curb_hop_thud.wav`, `car_dent_alarm.wav`, `tires_screech_firelane.wav`, `car_horn_impatient.wav`, `cart_crash_cart.wav`, `cart_crash_shelf.wav`, `ui_click.wav`, `ui_confirm.wav`, `ui_wrong.wav`, `ambush_sting.wav` | **Antigravity (AI)** - procedurally synthesized retail, modal cart-nesting & parking-lot foley via Python/NumPy/SciPy | Original / Project Asset (CC0) |
| `assets/audio/voices/voice_*.wav` (`player`, `dale`, `mod`, `gm`, `field_mgr`, `karen`, `shopper_low`, `shopper_mid`, `shopper_high`) | **Antigravity (AI)** - formant-filtered "blibby blibbedy" dialogue voice blips (including phone-bandpass `field_mgr`) via Python/NumPy/SciPy | Original / Project Asset (CC0) |
| `assets/audio/cutscenes/*.wav` (`bgm_prologue_fallout`, `bgm_interview_office`, `amb_roadside_traffic`, `amb_engine_hiss`, `sfx_hazard_blink`, `sfx_phone_dial`, `sfx_phone_pickup`, `sfx_phone_hangup`, `sfx_mouse_click`, `sfx_keyboard_type`, `sfx_email_ding`, `sfx_paper_shuffle`, `sfx_lights_relay`, `sfx_door_unlock`) | **Antigravity (AI)** - procedurally composed 16-bit electric-piano/lo-fi cutscene BGM & acoustic foley via Python/NumPy/SciPy | Original / Project Asset (CC0) |

### Art & Portrait Credits (`assets/podium/`, `assets/portraits/`, `assets/cutscenes/`, `assets/carts/`, `assets/ui/`)

| Asset(s) | Creator / Source | License |
|---|---|---|
| `assets/podium/front_doors_pov.png`, `assets/ui/store_map.png`, `assets/rooms/*.png` (`computers`, `home_theater`, `portable_audio`, `store_pickup`, `store_pickup_karen`, `the_hub`, `warehouse`) | Existing project backgrounds brand-scrubbed (`SUNSUNG`, `Atlantic Appliances`, `Tech Bench`, upper-left yellow tag removed), Gemini/AI watermarks removed, PC server rack & 4 diverse cashiers pixel-edited by **Antigravity (AI)** | Original / Project Asset |
| `assets/podium/dale_sidekick_overlay.png`, `assets/podium/customers/*.png` (`confused_husband`, `impatient_shopper`, `business_traveler`, `basement_dad`, `panicked_aunt`, `frustrated_pickup_regular`, `tutorial_cable_guy`, `tutorial_car_radio`, `tutorial_hard_drive`, `tutorial_ink_guy`, `tutorial_browser`) | **Antigravity (AI)** - generated pixel-art 1st-person POV sprites, chroma-keyed, despilled & grounded via Python/Pillow/NumPy | Original / Project Asset (CC0) |
| `assets/podium/customers/modular/*.png` (`220x310` anchor-locked `CustomerDNA` modular shopper layers) | Starter layer art generated by **Manus AI**, rescued, de-cabled, chroma-keyed & anchor-aligned to `220x310` by **Antigravity (AI)** via Python/Pillow/NumPy | Original / Project Asset (CC0) |
| `assets/portraits/*.png` (`player_*` [Tech Bench + Blue Shirt expressions], `dale_*`, `gm_*`, `field_mgr_phone`, `other_driver_flustered`, `mod_neutral`, `mod_stressed`, `confused_husband_neutral`, `impatient_shopper_neutral`, `business_traveler_neutral`, `basement_dad_neutral`, `panicked_aunt_neutral`, `frustrated_pickup_regular_angry`) | **Antigravity (AI)** - generated cel-shaded JRPG dialogue busts, chroma-keyed, despilled & grounded via Python/Pillow/NumPy | Original / Project Asset (CC0) |
| `assets/cutscenes/**/*.png` (`prologue/crash_van_bg`, `crash_van_fg`, `crash_van_door_open`, `van_interior_dash`, `van_police_flash_red`, `van_police_flash_blue`, `crash_smoke_sheet`, `crash_hazards_overlay`, `apartment_desk_bg`, `career_portal_ui`, `interview/gm_office_day`, `day2_office/gm_office_evening`, `breakroom_exit`) | **Antigravity (AI)** - generated & layered `480x270` 16-bit narrative pixel-art cutscene plates via Python/Pillow | Original / Project Asset (CC0) |
| `assets/sprites/player_*.png` (8 directional walk/idle frames) | Existing project top-down sprites pixel-edited by **Antigravity (AI)** to match bearded veteran protagonist (no glasses) | Original / Project Asset |
| `assets/carts/*.png` (`cart_flatbed_tv`, `cart_half_kid`, `cart_blue_modern`, `cart_full_5yr`, `cart_full_10yr`, `car_suv_dark`, `car_sedan_silver`, `car_sedan_red`, `car_hatch_white`, `car_truck_blue`, `prop_orange_delineator`, `prop_curbside_cone_blue`, `prop_autumn_tree`, `prop_bollard`, `prop_light_pole`, `light_pool_radial`, `headlight_cone`) | **Antigravity (AI)** - custom 16-bit top-down pixel art & dynamic night-lighting textures generated via Python/Pillow | Original / Project Asset (CC0) |
| `assets/ui/walkie_device.png`, `assets/cutscenes/interview/podium_callout.png` | **Antigravity (AI)** - pixel-art hardware UI & interview callout plate via Python/Pillow | Original / Project Asset (CC0) |
| `assets/fonts/BetterBuyDisplay-Black.ttf`, `assets/fonts/BetterBuySans-Bold.ttf` | **Julieta Ulanovsky, Sol Matas, Juan Pablo del Peral, Jacques Le Bailly** (`Montserrat`, Google Fonts) | SIL Open Font License 1.1 (OFL) |


---

## 7. Feature Completion & Backup Gate ("The Door Problem" 7-Hat Checklist)

Before any feature, sprint, canon update, or drop-in asset batch is marked complete by the Orchestrator, it **MUST** pass all 7 checks:

1. **Design & Canon Alignment:** Matches `PROJECT_BIBLE.md` store geography (**Right = Store Pickup**, **Left = Main Sales Floor**), Day 3+ radio rules (Dale 100% gone after Day 2), Zero Em-Dash Rule (§1.1), and data-driven JSON structure.
2. **Art & Diversity Check:** Correct resolution tier (`nearest` pixel art vs. `512x640` JRPG busts), modern flatscreen tech (zero 90s CRTs), zero stretched pixels, and compliance with §3.1 Equal-Opportunity Retail Satire & Named Cast balance.
3. **Audio & Diegetic Feedback:** Connected cleanly to `Sfx` (typewriter voice blips, spatial cues, Muzak/ambience state).
4. **Legal & Attribution Scrub:** Zero real-world trademarks/logos in text or pixels, zero generative AI watermarks, and all assets logged in §6.
5. **QA & Playability Verification:** Verified in Godot 4.5.1 (live Vulkan screenshot proof + zero script/parse warnings + edge-case input checks across Desktop & Mobile Landscape).
6. **Development Security Review (Distinct from In-Game AP/Security):**
   - **Secrets & Repo Hygiene:** Zero hardcoded API keys, tokens, keystore passwords, personal archive folders, or `.env` leaks in source or git history.
   - **Safe Data & Save Deserialization:** Strictly parse untrusted/external data via `JSON.parse_string()` with type validation; **NEVER** use `ConfigFile.load()`, `ResourceLoader.load()`, or `Expression` on `user://` save files (prevents Godot `Object` deserialization RCE exploits).
   - **Path Sanitization:** Restrict all dynamic asset loads to whitelisted `res://` directories and save writes strictly to fixed `user://` filenames (zero path traversal).
   - **Platform Least Privilege:** Android export manifest requests zero unnecessary permissions (no camera, contacts, microphone, or external storage permissions).
7. **GitHub Commit & Offsite Backup (`origin/main`):**
   - Immediately after passing Hats 1-6 on any meaningful change, verify `git status` contains zero secrets, `.keystore` files, personal conversation dumps, or `_archive/` bloat, create a clear descriptive `git commit`, and `git push origin main` so `github.com/daskoon/whatbringsyouintoday` is always safely backed up offsite.

---

## 8. Future Systems Parking Lot (Do NOT Implement Until Specified by Creative Director)

> **Important Note for All Agents:** Full call notes and verified Reddit research are preserved in [`story/MAYA_CALL_AND_RESEARCH_LEDGER.md`](story/MAYA_CALL_AND_RESEARCH_LEDGER.md). The Creative Director (Tom) has lived-experience systems planned for later acts beyond the Early 3-Day Demo MVP. **Do NOT invent placeholder mechanics for these prematurely**; keep our architecture modular so they plug in cleanly once specified:
> - **True 1st-Person Left/Right Podium Conflict POV & Live Floor Map:** Dynamic 1st-person glances left/right with real store action/conflict (replace cut static room PNGs) and live shopper/coworker map tracking.
> - **Shared Single-Channel (`CH 01`) Whole-Store Walkie Chatter & Delayed/Ghosted Replies:** Everybody in the building shares one single radio channel (`CH 01`), so coworkers constantly talk over the earpiece about unrelated store business that has nothing to do with you while you're trying to greet shoppers or wait on an aisle check, alongside delayed answers interrupting mid-conversation or dead air when nobody answers.
> - **Store Pickup Counter & Phone Chaos:** Phone-number lookups, nonsensical shelf numbering, finicky barcode scanners, static-cling plastic bags, and ringing counter phones.
> - **In-Game Store Security / CCTV / AP System:** Learning the security camera grid, post-COVID Host/AP front-door boundary & shrink situations. *(Distinct from §7 Development Security Review.)*
> - **Breakroom ("The Hub") Duties & Staff Storylines:** Cleaning/stocking the breakroom when food arrives, decompressing off the stand, and interpersonal staff storylines.
> - **Act 2+ Lived-Experience Beats Ready to Weave In When Scripted:** October calendar creeping toward November/Black Friday, the Team Meeting (*"you're the most important person in the store"* empty praise), Off-Shift Texts from 1 of the 3 Managers, Rigged Sales-Per-Hour ("quit role" KPI), Bathroom Break / Write-Up dilemma, Credit Card Flyer hand-backs, "Just Looking" blame, Tech Bench's ~12 waiting chairs & 2 techs, kids running loose, and Persistent Shopper/Ally Memory across shifts.
