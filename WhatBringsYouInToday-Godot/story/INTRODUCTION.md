# What Brings You In Today? - Introduction, Prologue & Tutorial Script
**Document Type:** Director's Script, Scene Breakdown & Multi-Agent Production Spec  
**Scope:** Opening Cold Open (Day 0) → Interview → Training Days 1 & 2 → Day 3 Solo Handoff  
**Compliance:** 100% Brand-Safe per [PROJECT_BIBLE.md](../PROJECT_BIBLE.md) (Zero real-world trademarks)

---

## 0. Director's Notes - Protecting the Feel

Before any agent draws a pixel, composes a bar of audio, or writes a line of GDScript, **lock in the emotional tone of this opening:**

1. **Quiet, Numb Composure - Not Slapstick:**  
   The opening crash is *not* played as goofy slapstick. The player has just had their **third driving accident in three years** in a company **Tech Bench Field Van**. They aren't screaming or flailing. They're exhausted, embarrassed, hyper-calm, and quietly handing over their insurance card while the other driver is already on the phone with police. You can feel the weight of *"I did it again"* sitting behind their eyes.
2. **Survival & Gratitude Over Ego:**  
   When the Field Manager strips their driving privileges and quotes the cold corporate policy (**30 days unpaid** to land a non-driving in-store job or be terminated), the player doesn't blow up. They swallow it, count their blessings that they still have a lifeline, and start clicking through the internal job portal.
3. **The Humble Whiplash of Being Overqualified:**  
   This protagonist is a **veteran field technician** with years of hands-on installs, wiring, and troubleshooting under their belt. Standing behind a wooden podium greeting strangers creates a very specific, relatable internal friction:
   - *"I've wired whole living rooms and troubleshot servers... and now I'm standing here saying hi to people?"*
   - Paired immediately with genuine awe at Dale: *"Wait - how the hell does he just know where every single wire, car radio, and hard drive in this building is?"*
4. **Dale Is Genuinely Good (The False Sense of Security):**  
   Dale is **not** a lazy slacker or a cartoon villain. He's a sharp, warm veteran Host who makes a deceptively brutal job look effortless. He teaches both the **by-the-book corporate policies** and the **real-world street version**, repeating the calming mantra: *"This job is easy. Stay upfront. Just hit 'em with **'What brings you in today?'** Use your walkie."* He lulls the player into thinking *"Okay... I can actually do this."*
5. **The Safety Net Gets Yanked on Day 3:**  
   Dale's 30-minute break gives the player clean, curveball-free practice - just enough to feel how helpless you are without Dale's mental map and how much you have to lean on the walkie. Then Day 2 ends with a casual bomb from the Store Manager: **Dale is transferring out.** Day 3 opens with an empty space next to the podium, unlocking doors, and the quiet dread of being completely on your own. **That** is when the real game starts.

---

## 1. Cast & Voice Profiles (Introduction Arc)

| Character | Role | Outfit / Visual Notes | Portrait Folder / Expressions Needed | Voice Blip Profile |
|---|---|---|---|---|
| **Player (Protagonist)** | Former Tech Bench Field Tech → New Front Door Host | Rugged bearded 30s/40s veteran tech (no glasses).<br>**Prologue:** Black-and-white Tech Bench polo, lanyard, scuffed work boots.<br>**Day 1+:** Crisp Better Buy Blue Shirt, clipped walkie mic.<br>**Ongoing Gag:** Progressively gains stress grey hairs across later weeks (`grey1`, `grey2`). | `player_tech_composed`, `player_tech_tired`, `player_neutral` *(swapped from bearded bust)*, `player_awkward`, `player_dead_inside`, `player_focused`, plus later `player_grey1_*` / `player_grey2_*` | `voices/player` *(exists)* - steady, understated, slightly dry |
| **Other Driver** | Civilian in the crash | Casual jacket, phone pressed to ear, gesturing sharply *(cast diversely per Bible §3.1)* | `other_driver_flustered` | `voices/shopper_high` *(reuse)* |
| **Field Ops Manager (Marcus)** | Player's former Tech Bench Field boss | Phone call only (audio waveform / stylized portrait in phone UI; *cast diversely per Bible §3.1*) | `field_mgr_phone` | **NEW:** `voices/field_mgr` - flat, brisk, corporate-cold low register |
| **Store Manager (GM)** | General Manager of Better Buy Store #0412 | Collared manager shirt, name tag, perpetual polite corporate smile that never quite reaches the eyes *(cast diversely per Bible §3.1)* | `gm_neutral`, `gm_polite_smile`, `gm_clipboard` | **NEW:** `voices/gm` - polished, upbeat corporate cadence |
| **Dale** | Veteran Front Door Host & Trainer (Days 1-2 ONLY; 100% gone on Day 3+) | Younger, clean-shaven Blue Shirt with glasses, relaxed posture, easy grin *(swapped from glasses bust)* | `dale_neutral` *(swapped from glasses bust)*, `dale_grin`, `dale_knowing`, `dale_casual_wave` | `voices/dale` *(exists)* - warm, unhurried, reassuring |
| **Floor Coworkers (Radio)** | Computers / Home Theater / Portable Audio / Warehouse / Pickup / Tech Bench | Walkie-talkie department voices during Day 1 Break **and primary Channel 1 voices from Day 3+ onward after Dale transfers** | Walkie badge icons (+ optional busts for recurring floor coworkers later) | `voices/shopper_mid` & `voices/shopper_low` *(filtered via walkie bus)* |
| **MOD (Manager on Duty)** | Floor shift lead (enters on Day 3 open) | Black/blue manager shirt, headset, clipboard | `mod_neutral` *(exists)*, `mod_stressed` | `voices/mod` *(exists)* |

---

## 2. Scene-by-Scene Director's Script

### ACT 0 - PROLOGUE (16-Bit Pixel Art Cutscenes)

---

#### SCENE 0.1 - "STRIKE THREE"
- **Visual Style:** 16-bit pixel art (`480x270` native, `nearest` filter, integer-scaled to `1280x720`).
- **Location:** Suburban four-lane road shoulder, overcast late afternoon.
- **Lighting & Palette:** Desaturated slate sky (`#7A8694`), wet asphalt gray (`#3A3F47`), harsh pulsing **amber hazard lights** (`#F5A623`) washing over the crumpled black-and-white bumper of a **Tech Bench Field Van**, cool gray radiator smoke rising in looping 4-frame pixel puffs.
- **Camera Direction:**
  1. **Frame 1 (Extreme Close-Up):** Tight on the crushed grille and the bent orange-and-black **Tech Bench** badge on the hood. Steam hisses out of the seam.
  2. **Slow Smooth Zoom-Out (3.5 sec):** Pulls back to reveal the full roadside tableau: the **Tech Bench Field Van** angled awkwardly behind a silver sedan with a dented trunk. Hazard lights blink in sync.
  3. **Mid-Ground Detail:** The **Other Driver** paces five feet away, one hand waving, phone jammed to their ear, already talking to 911.
  4. **Foreground:** The **Player** (in a Tech Bench polo) stands eerily still, holding out a laminated fleet insurance card and registration slip with steady hands.
- **Audio / BGM / SFX:**
  - *Ambience:* `cutscene_roadside_traffic.ogg` (distant cars whooshing past), `cutscene_hazard_blink.ogg` (soft rhythmic relay click), `cutscene_engine_hiss.ogg` (fading radiator steam).
  - *BGM:* None at first - just the hiss, traffic, and hazard blinker. After the phone hangs up, a sparse, melancholic 16-bit electric piano motif fades in (`bgm_prologue_fallout.ogg`).
  - *SFX:* `sfx_phone_dial.wav`, `sfx_phone_pickup.wav`, `sfx_phone_hangup.wav`.

**SCRIPT:**

> *(Visual: Slow zoom out completes. Smoke curls past the windshield. Hazard lights flash: blink... blink...)*

**OTHER DRIVER** *(background, muffled into phone)*:  
" - yeah, right off Oak Ridge, just past the light. No, nobody's hurt, my bumper's just - yeah, it's one of those black-and-white tech vans - "

> *(The Player silently steps forward and extends the fleet insurance card. Portrait: `player_tech_composed`.)*

**PLAYER** *(quiet, level)*:  
"Here's the company insurance and the fleet number. My name's on the top line. Take your time."

**OTHER DRIVER** *(snatching it, still talking into phone)*:  
"Uh-huh, I've got their card now - look, man, I just had my blinker on, I don't know how you didn't - "

**PLAYER** *(steady, not arguing)*:  
"I know. My fault. I'm calling my manager right now."

> *(Camera holds on the Player turning two steps away toward the smoking van. Internal monologue box - muted dark-blue border, no voice blip, soft clock-tick/blinker cadence.)*

**PLAYER (INNER THOUGHT)**:  
*Three.*  
*Three accidents in three years.*  
*First one was black ice on a client's driveway. Second was a blind-spot mirror in a parking garage. And now... this.*  
*I didn't even feel the adrenaline this time. Just the sound of the plastic cracking and the math clicking into place before the van even stopped rolling.*

> *(SFX: `sfx_phone_dial.wav`... two rings... `sfx_phone_pickup.wav`. Phone UI overlay pops up: **FIELD OPS - MARCUS**.)*

**FIELD MANAGER (PHONE)** *(flat, immediately clipped)*:  
"Marcus."

**PLAYER**:  
"Hey Marcus. It's me. I'm on Oak Ridge... I rear-ended a sedan at the light. Nobody's hurt. Police are already on the way, van's smoking from the radiator."

> *(Beat. Two full seconds of dead silence over the line. Just the hazard lights blinking.)*

**FIELD MANAGER (PHONE)** *(ice cold, unamused)*:  
"You're kidding me."

**PLAYER**:  
"No sir. I already gave the driver the fleet insurance. I'm waiting on the officer for the report number."

**FIELD MANAGER (PHONE)**:  
*(sharp exhale)* "That makes three, doesn't it? Inside thirty-six months."

**PLAYER** *(quiet)*:  
"Yeah. Third one."

**FIELD MANAGER (PHONE)**:  
"Alright. Listen carefully, because I'm only going to say this once. Wait for the tow, get the case number, send me the photos, and clean your personal tools out of the van before it goes on the flatbed."

**FIELD MANAGER (PHONE)**:  
"As of today, your driving privileges are revoked. You're off the **Tech Bench Field** roster."

> *(Portrait shift: `player_tech_tired`. The Player looks down at their scuffed work boots.)*

**PLAYER**:  
"...Am I fired?"

**FIELD MANAGER (PHONE)**:  
"Per **Better Buy** policy, you have **thirty days - unpaid** - to apply for, interview, and get hired into a non-driving position inside a store. If you land something before day thirty, your tenure transfers. If you don't... HR processes the separation automatically."

**PLAYER**:  
"Understood. I'll send the report number as soon as the officer finishes."

**FIELD MANAGER (PHONE)**:  
"Do that. Good luck."

> *(SFX: `sfx_phone_hangup.wav`. Silence returns. The hazard lights blink twice more. `bgm_prologue_fallout.ogg` enters softly.)*

**PLAYER (INNER THOUGHT)**:  
*Thirty days without a paycheck.*  
*Still... I'm not hurt. The other guy's not hurt. And I technically still have a foot in the door.*  
*Count your blessings. Start applying tonight.*

> *(Fade to black - 1.2 sec.)*

---

#### SCENE 0.2 - "THIRTY DAYS UNPAID"
- **Visual Style:** 16-bit pixel art (`480x270`).
- **Location:** Player's small apartment desk at dusk.
- **Lighting & Palette:** Deep twilight blue room (`#1A2233`), warm desk lamp puddle on the left, bright cool-white monitor glow illuminating the Player's bearded face as they scroll through the **BlueBox Career Portal** on a **Dull** laptop. An **OCTOBER** wall calendar has days crossed off in red marker (`OCT 1`... `OCT 9`... `OCT 14`) - just a quiet autumn detail in the background for now.
- **Animation:** Soft blinking cursor on screen, scrolling job list pixels, subtle dust motes in the lamp light, calendar X-marks animating across a brief 4-second beat.
- **Audio / BGM / SFX:**
  - *BGM:* `bgm_prologue_fallout.ogg` continues softly.
  - *SFX:* `sfx_mouse_click.wav`, `sfx_keyboard_type.wav`, `sfx_email_ding.wav` (gentle chime when the interview invite pops up).

**SCRIPT:**

> *(Visual: Close-up of the 16-bit **BlueBox Career Portal** UI. Several job listings are grayed out: "In-Store Tech Bench Agent - FILLED", "Home Theater Consultant - NO OPENINGS", "Inventory Lead - CLOSED".)*

**PLAYER (INNER THOUGHT)**:  
*Day fourteen. Halfway through the unpaid clock.*  
*No openings at the in-store Tech Bench. Sales spots are all frozen until next quarter.*

> *(One listing sits highlighted in Better Buy blue and yellow: **FRONT DOOR HOST - STORE #0412 - OPEN IMMEDIATELY**.)*

**PLAYER (INNER THOUGHT)**:  
*Front Door Host.*  
*Greet customers. Watch the entrance. Stand at a podium.*  
*...Paycheck's a paycheck. Benefits stay active. And nobody hands me keys to a van.*

> *(SFX: `sfx_mouse_click.wav` on **[APPLY NOW]**. Half-second beat. SFX: `sfx_email_ding.wav` - notification banner: "STORE #0412 GM REQUESTED AN INTERVIEW - TOMORROW 10:00 AM".)*

> *(Fade to black.)*

---

#### SCENE 0.3 - "THE INTERVIEW" (Cutscene + Core Mechanics Introduction)
- **Visual Style:** 16-bit pixel art (`480x270`) background of Store #0412's cramped back office, paired with JRPG dialogue portraits (`gm_neutral`, `player_tech_composed`).
- **Location:** Store Manager's back office.
- **Lighting & Palette:** Harsh overhead office fluorescent cool-white (`#E6EEF5`), beige drywall, corkboard stuffed with colorful **Better Buy Card** & **CSAT** bar charts, a small plastic fern, and a half-empty mug that says *#1 BLUE BOX LEADER*.
- **Design Purpose:** This cutscene **is** the player's high-level onboarding to the game's pillars - delivered naturally as a job interview rather than a dry tutorial wall of text. Each GM question introduces a core mechanic with a quick visual icon/callout badge:
  1. **Podium Presence ("Stay Upfront")** - Don't abandon the entrance.
  2. **The Greeting & Triage ("What brings you in today?")** - Read what shoppers actually need and route them cleanly.
  3. **The Walkie-Talkie ("Your Lifeline")** - Stay connected to the floor & MOD.
  4. **Leaving the Desk (The Temptation / Last Resort)** - Only step away when ordered or when there's no choice.
- **Audio / BGM / SFX:**
  - *Ambience:* `ambience/fluorescent_hum.ogg` *(exists)*, `ambience/clock_tick_loop.ogg` *(exists)*.
  - *BGM:* Soft, slightly sterile corporate lo-fi loop (`bgm_interview_office.ogg`).
  - *SFX:* `sfx_paper_shuffle.wav`, `sfx/ui_click.wav` *(exists)*, `sfx/ui_confirm.wav` *(exists)*.

**SCRIPT:**

> *(Visual: GM flips through a thin manila folder. Portrait: `gm_polite_smile`.)*

**STORE MANAGER (GM)**:  
"So! Five years out in the field with **Tech Bench**. Clean customer scores, solid tenure... and, uh, a sudden enthusiasm for working indoors."

**PLAYER** *(dry, polite - `player_tech_composed`)*:  
"Turns out I'm a lot better with wiring diagrams than bumpers."

**STORE MANAGER (GM)** *(chuckles politely, doesn't linger)*:  
"Hey, it happens. Policy's policy, and honestly? Having someone who actually knows our tech standing at the front door is a win for Store 412. Let me walk you through what the **Host** role actually looks like - just so we're on the same page."

> *(UI Callout Card #1 slides in cleanly on the side: **RULE 1 - OWN THE PODIUM** - Fixed POV at the front doors; look Left/Center/Right to monitor traffic.)*

**STORE MANAGER (GM)**:  
"First thing: **you are the anchor.** You stay behind that wooden Host Podium. Right eye on **Store Pickup** and **Tech Bench** - you'll see the twelve waiting chairs lined up over there and usually only two techs behind the counter - left eye on the main aisles, dead center on those sliding doors. If that podium sits empty, shoppers wander in blind and our **CSAT** tanks. You cool standing in one spot for a shift?"

- **Player Choice (Flavor - both advance):**
  - *"After crawling through attics in July? Standing in AC sounds like a vacation."*
  - *"I can hold a post. Just tell me where to stand."*

**STORE MANAGER (GM)**:  
"Love that attitude."

> *(UI Callout Card #2: **RULE 2 - GREET & ROUTE** - Listen to shoppers' clues and send them to the right department: Home Theater, Computers, Portable Audio, Store Pickup, Tech Bench.)*

**STORE MANAGER (GM)**:  
"Second: **the greeting.** Every single person crosses those doors, you hit 'em with a smile and a simple *'What brings you in today?'* Figure out what they actually need - even when they don't know the words for it - and point them to the right department."

> *(UI Callout Card #3: **RULE 3 - LIVE ON THE WALKIE** - Use the walkie-talkie to ask the floor where items live, call for specialists, and catch MOD orders.)*

**STORE MANAGER (GM)**:  
"Third: **the walkie.** You're never alone up there. Need to know what aisle an adapter lives in? Radio the floor. **MOD** needs backup at Store Pickup? It'll come through your earpiece. Speaking of which - you *can* leave the podium if a manager calls you or if you're trying to be a hero... just know the door piles up fast when you walk off."

**STORE MANAGER (GM)** *(closes folder, clicks pen)*:  
"Honestly, with your background, I don't need to drag this out. You're hired. We'll swap you out of the black-and-white polo, get you into a **Blue Shirt**, and pair you up with **Dale** to shadow up front."

**PLAYER** *(genuine relief breaking through - `player_neutral`)*:  
"Thank you. Seriously. I appreciate the shot."

**STORE MANAGER (GM)** *(stands, extends hand)*:  
"Dale's been our Host forever - best guy in the district to shadow. Clock in at ten tomorrow. Welcome indoors."

> *(SFX: `sfx/ui_confirm.wav`. Hard cut to black. Title card subtitle: **DAY 1 - TRAINING (WITH DALE)**.)*

---

### ACT 1 - TUTORIAL: TRAINING DAYS 1 & 2 (Podium Gameplay + Scripted Beats)

---

#### SCENE 1.1 - "DAY 1 - SHADOWING DALE"
- **View Mode:** **1st-Person Host Podium (`podium_view.tscn`) - Training Variant** (Dale's bust/sprite stands relaxed to the right side of the wooden podium beside the player).
- **Clock:** `10:00 AM` (Paused or slow-ticking during scripted lessons).
- **Lighting & Atmosphere:** Clean bright morning store fluorescents, light morning shopper chatter (`ambience/shopper_chatter_light.ogg`), Muzak humming softly (`muzak/muzak_bossa_aisle.ogg`).
- **Gameplay Restrictions:** `Leave Desk` button is **visible but disabled/locked** with tooltip *"Stick with Dale during training."* No ambushes, no CSAT penalties.

**SCRIPT:**

> *(SFX: `sfx/door_chime.wav` in the distance. Dale taps the wooden podium twice with his knuckles. Portrait: `dale_grin`.)*

**DALE**:  
"Heyyy, the new guy! Field Tech, right? Heard you traded four wheels for four square feet of laminate."

**PLAYER** *(wry smile - `player_awkward`)*:  
"Yeah. Turns out the laminate doesn't have blind spots."

**DALE** *(laughs)*:  
"Fair enough. I'm Dale. Don't stress - **this job is easy.** Seriously. Half the store acts like the front door is a warzone, and I'm telling you right now, it's the chillest gig in the building if you follow three rules."

**DALE**:  
"Rule one: **stay upfront.** Look around real quick - try panning Left and Right."

> *(Interactive Prompt: Player pans Left [Portable Audio / Computers / Home Theater main floor] and Right [Store Pickup & Checkout / Tech Bench direction] using `A`/`D` or touch swipe/buttons. `sfx/ui_confirm.wav` when done.)*

**DALE**:  
"See that? From right here you own the whole front of house. Now, here's the **by-the-book policy** corporate wants you to recite in your sleep: *Greet every guest within ten feet, hand 'em a Better Buy Card flyer, qualify their needs, log 'em in the queue, and never break eye contact.*"

**DALE** *(leans slightly on the podium - `dale_knowing`)*:  
"And here's the **real-world version**: don't overcomplicate it. When those doors slide open, smile, stay planted, and just say, **'What brings you in today?'** Half the time they'll tell you everything you need in one breath. And if you don't know where something is? **Use your walkie.** That's what the floor team gets paid for."

> *(SFX: `sfx/door_whoosh_open.wav`, `sfx/door_chime.wav`. A trickle of 3 everyday shoppers enters - Dale handles them effortlessly while the player watches.)*

**DALE**:  
"Morning! **What brings you in today?**"

**TUTORIAL SHOPPER #1 (Cable Guy):**  
"Morning! Looking for a six-foot digital optical audio wire - the little square plug with the red light?"

**DALE** *(barely blinking, pointing cleanly)*:  
"Optical cable - you're headed to **Home Theater**, straight back, Aisle 6, left side halfway down, third peg from the top. Black box."

**TUTORIAL SHOPPER #1**:  
"Whoa, third peg? Thanks man!" *(walks off)*

> *(SFX: `sfx/door_whoosh_open.wav`, `sfx/door_chime.wav`. Shopper #2 walks right up.)*

**DALE**:  
"Hey there! **What brings you in today?**"

**TUTORIAL SHOPPER #2 (Car Radio Guy):**  
"Hey, do you guys still sell single-DIN car radios? My truck's dash stereo finally died."

**DALE** *(smooth as butter)*:  
"Sure do! **Portable & Car Audio** - hang a left past the headphones, Aisle 11, side wall. **Trailblazer Audio** decks are eye-level, wiring harnesses are right underneath."

**TUTORIAL SHOPPER #2**:  
"Awesome, appreciate it." *(walks off)*

> *(SFX: `sfx/door_whoosh_open.wav`, `sfx/door_chime.wav`. Shopper #3 approaches.)*

**DALE**:  
"Welcome in! **What brings you in today?**"

**TUTORIAL SHOPPER #3 (Hard Drive Lady):**  
"Hi! I need one of those little plug-in external hard drives to back up my family photos? Like two terabytes?"

**DALE**:  
"Easy - **Computers**, straight through the center and hang a left. Aisle 3, mid-bay. Look for the **EastByte** drives in the blue boxes - they're locked on pegs, so let me radio someone to unlock it for you."

> *(SFX: `sfx/walkie_chirp.wav`.)*

**DALE (ON WALKIE)**:  
"Hey Computers, got a guest headed to Aisle 3 for an EastByte 2TB, needs a key."

**COMPUTERS REP (WALKIE)**:  
"Copy Dale, walking over now!" *(SFX: `sfx/walkie_roger.wav`)*

**TUTORIAL SHOPPER #3**:  
"You guys are so organized! Thank you!" *(walks off)*

> *(Quiet lull. Fluorescent hum settles in. The camera holds on the front doors. Player internal monologue triggers - `player_dead_inside` / `player_awkward`.)*

**PLAYER (INNER THOUGHT)**:  
*Hold on.*  
*How the hell does he know where every single wire, car radio, and hard drive in a forty-thousand-square-foot store is?*  
*He didn't even check a screen. He knew the peg height.*

> *(Second beat. Soft, humbling pause.)*

**PLAYER (INNER THOUGHT)**:  
*And... I don't know. It's weird.*  
*Two weeks ago I was crawling behind built-in media walls, terminating Ethernet by hand, fixing systems nobody else could figure out.*  
*Years of tech experience under my belt... and now I'm standing behind a wooden box saying hi to people.*

**DALE** *(snapping you out of it gently - `dale_neutral`)*:  
"Don't sweat the aisle numbers, man. I've been staring at these signs for four years - it just burns into your retinas eventually. Nobody expects you to memorize the map on Day One. That's literally why you've got the walkie."

**DALE**:  
"Tell you what - let's run the front together till lunchtime, and then when I take my thirty, I'm gonna let you drive the podium solo for a bit. Low stakes, nice and easy."

> *(Soft clock-wipe transition: `10:30 AM` → `1:00 PM`.)*

---

#### SCENE 1.2 - "DALE'S 30-MINUTE BREAK" (Guided Solo Interface Tutorial)
- **Context:** Later in the first shift (or first training week). Dale heads to his 30-minute break and hands the podium to the player.
- **Gameplay Purpose (CRITICAL - DO NOT BREAK):**
  - Lets the player get comfortable with the **core podium UI**:
    1. Clicking/tapping **[Greet: "What brings you in today?"]** when a shopper approaches.
    2. Using the **Walkie ("Ask Floor")** button to radio the team when you *don't know* where an item lives.
    3. Selecting the correct **Department Route** button once the floor confirms it.
  - **ZERO CURVEBALLS:** No Karens, no angry boomerangs, no shoplifters, no MOD yelling, no ambushes, no trick clues. The floor team is genuinely friendly and answers your walkie immediately. You're supposed to feel the friction of *"oh right, I have to ask the walkie for everything because I don't know this store yet"* while still succeeding cleanly.
- **Audio / BGM / SFX:**
  - *BGM:* `muzak/muzak_smooth_electronics.ogg` *(exists)*.
  - *SFX:* `sfx/door_whoosh_open.wav`, `sfx/door_chime.wav`, `sfx/walkie_chirp.wav`, `sfx/walkie_roger.wav`, `sfx/ui_confirm.wav`.

**SCRIPT:**

> *(Dale checks his watch, unclips his walkie for a second to stretch, then grins. Portrait: `dale_casual_wave`.)*

**DALE**:  
"Alright, it's one o'clock - I'm taking my thirty. Podium's all yours till 1:30. Remember: **stay upfront**, hit 'em with **'What brings you in today?'**, and if you draw a blank on where something lives, just key the walkie and ask the floor. No hero stuff. See you in a half hour."

> *(Dale steps out of frame toward the breakroom. The right side of the podium view is briefly empty for the first time. A subtle UI highlight pulses around the **Walkie ("Ask Floor")** button.)*

**PLAYER (INNER THOUGHT)**:  
*Okay. Thirty minutes. Just greet, ask, point. Easy.*

##### Guided Tutorial Shoppers (3-4 Straightforward Encounters)

1. **Encounter A - "The Printer Ink Guy" (Teaches Greet → Walkie Ask → Route)**
   - **Action:** Door slides open (`door_whoosh_open.wav`, `door_chime.wav`). Player clicks **[Say: "What brings you in today?"]**.
   - **Shopper:** *"Hey there! Just grabbing replacement ink for my H-Pee desk printer - number 64 black. Where do you keep printer ink?"*
   - **Player Thought (if they haven't keyed walkie yet):** *Printer ink... Computers? Or Office? Better check on the walkie.*
   - **Player Keys Walkie (`[Ask Floor: Printer Ink]`):**  
     **PLAYER (WALKIE):** *"Uh, hey floor - quick check from Host. Where's the H-Pee printer ink?"*  
     **FLOOR REP (WALKIE):** *"Got you, rookie - **Computers**, back wall next to the printers, Aisle 5!"*
   - **Player Routes → `Computers`:**  
     **Shopper:** *"Computers, Aisle 5 - awesome, thank you!"*  
     *(UI Feedback: Clean Route! Zero pressure.)*

2. **Encounter B - "The Wall Mount Shopper" (Reinforces Walkie Habit)**
   - **Action:** Player clicks **[Say: "What brings you in today?"]**.
   - **Shopper:** *"Hi! I'm looking for a tilting wall mount for a 55-inch Sunsung TV. Heavy-duty kind."*
   - **Player Thought:** *Wait - I've literally installed a hundred of these. Still don't know which aisle they're stocked in here, though.*
   - **Player Keys Walkie (`[Ask Floor: TV Wall Mounts]`):**  
     **PLAYER (WALKIE):** *"Host to floor - where do we stock the 55-inch TV mounts?"*  
     **HOME THEATER REP (WALKIE):** *"**Home Theater**, right past the display TVs, Aisle 8. Send 'em back!"*
   - **Player Routes → `Home Theater`:**  
     **Shopper:** *"Home Theater, got it. Thanks!"*

3. **Encounter C - "The Online Order Lady" (Teaches Store Pickup)**
   - **Action:** Player clicks **[Say: "What brings you in today?"]**.
   - **Shopper:** *"Hello! I got the green email that my online order is ready to pick up - where do I go?"*
   - **Player Keys Walkie (Optional - or routes directly to `Store Pickup`):**  
     *(If walkie used)* **PICKUP REP (WALKIE):** *"Send her straight right to **Store Pickup**! Green email means she's good to go."*
   - **Player Routes → `Store Pickup`:**  
     **Shopper:** *"Right over there? Perfect, thanks so much!"*

4. **Encounter D - "The Bluetooth Earbuds Kid" (Teaches Portable Audio)**
   - **Action:** Player clicks **[Say: "What brings you in today?"]**.
   - **Shopper:** *"Yo, where are the wireless workout earbuds? The ones that hook over your ear?"*
   - **Player Keys Walkie (`[Ask Floor: Wireless Earbuds]`):**  
     **PLAYER (WALKIE):** *"Hey team, quick location check on sport earbuds?"*  
     **AUDIO REP (WALKIE):** *"**Portable Audio**, left side of the main floor, Aisle 10!"*
   - **Player Routes → `Portable Audio`:**  
     **Shopper:** *"Bet, appreciate you."*

> *(Clock ticks to `1:30 PM`. Dale strolls back into frame holding a **Volt-Ade** bottle. Portrait: `dale_grin`.)*

**DALE**:  
"Still standing, nobody on fire, line's clear. How'd it feel?"

**PLAYER** *(exhaling slightly - `player_neutral`)*:  
"Honestly? Felt like I was bothering the walkie every two minutes... but nobody minded."

**DALE**:  
"Because *you stayed upfront* and didn't send anybody to the wrong corner of the store. That's literally ninety percent of the job. See? Told you. Easy."

> *(Transition fade: **END OF DAY 1** → **DAY 2 - TRAINING**.)*

---

#### SCENE 1.3 - "DAY 2 - FINDING A RHYTHM"
- **View Mode:** **1st-Person Host Podium (`podium_view.tscn`) - Training Variant** (Dale stands slightly further back/relaxed, letting you take point).
- **Clock:** `10:00 AM` → short playable sequence (3 clean customers + 1 "By-the-Book vs. Real-World" micro-lesson).
- **Design Purpose:** Reinforce muscle memory and cement the cozy illusion that Dale is your permanent partner and this gig is smooth sailing.

**SCRIPT:**

> *(Morning open. Dale sips coffee behind the podium. Portrait: `dale_neutral`.)*

**DALE**:  
"Day Two! Today you're driving, I'm just riding shotgun. One last **by-the-book vs. real-world** trick before we open the doors."

> *(SFX: `sfx/door_whoosh_open.wav`, `sfx/door_chime.wav`. A shopper walks in briskly, hands in pockets, zero eye contact.)*

**PLAYER** *(clicks **[Greet: "What brings you in today?"]**)*:  
"Morning! **What brings you in today?**"

**BROWSING SHOPPER** *(barely slowing down)*:  
"Oh, I'm just looking!" *(keeps walking into the aisles)*

**DALE** *(quiet chuckle, nudging you - `dale_knowing`)*:  
"Corporate training says chase 'em with a **Better Buy Card** flyer and ask three follow-up questions. Real-world policy? Say *'No problem, holler if you need anything,'* let 'em breathe, and keep your eyes on the door. Don't take it personally when people treat you like furniture."

> *(Playable warm-up: 2-3 smooth, familiar shoppers come in - one repeats a department from Day 1 so the player realizes they actually remember a location without the walkie, and one uses the walkie cleanly. Dale chimes in with quick approving banter.)*

**PLAYER (INNER THOUGHT)** *(after the last Day 2 training customer)*:  
*Okay... Portable Audio and Computers out on the main floor to my left, Home Theater straight back, Store Pickup right next to checkout on my right.*  
*It's not climbing ladders with an 85-inch screen, sure. My feet hurt a little. But with Dale up here? Maybe this really is going to be alright.*

> *(SFX: `sfx/walkie_chirp.wav`.)*

**STORE MANAGER (GM) (ON WALKIE)**:  
"Hey, Host trainee - when you've got a second before clock-out, pop back to my office real quick? Dale can hold the door for five minutes."

**DALE** *(raising an eyebrow slightly, then smiling - `dale_neutral`)*:  
"Go on, man. Probably just your training sign-off paperwork. I got the door."

> *(Fade to black - 0.8 sec.)*

---

#### SCENE 1.4 - "END OF DAY 2 - THE OFFICE MEETING"
- **Visual Style:** 16-bit pixel art (`480x270`) back office plate (same room as Scene 0.3, now lit with late-afternoon amber leaking through dusty office blinds).
- **Audio / BGM / SFX:**
  - *Ambience:* `ambience/fluorescent_hum.ogg`, `ambience/clock_tick_loop.ogg` (slightly more prominent in the silence).
  - *BGM:* Starts warm/casual (`bgm_interview_office.ogg`), then **cuts cleanly** on the transfer reveal, leaving just the fluorescent hum and clock tick.
  - *SFX:* `sfx_chair_creak.wav`, `sfx_paper_shuffle.wav`.

**SCRIPT:**

> *(Visual: GM taps a pen against a printed schedule sheet. Portrait: `gm_polite_smile`.)*

**STORE MANAGER (GM)**:  
"Have a seat! Just wanted to check in after your first two days. Dale says you're a natural up there - calm on the walkie, polite at the door, already getting the departments down."

**PLAYER** *(modest, relieved - `player_neutral`)*:  
"Thanks - honestly, shadowing Dale made it a lot smoother than I expected. Having someone next to you who knows every aisle helps a ton."

**STORE MANAGER (GM)** *(nods brightly, flips the schedule page)*:  
"Right? He's been awesome for us. Which actually brings me to why I pulled you in here."

> *(BGM fades out cleanly. Only `fluorescent_hum.ogg` and `clock_tick_loop.ogg` remain.)*

**STORE MANAGER (GM)** *(completely casual, smiling)*:  
"Dale's transfer to Store #0189 across town officially kicks in tomorrow morning. Today was his last shift here."

> *(Beat. Portrait shift: `player_awkward` → `player_dead_inside`.)*

**PLAYER**:  
"...Wait. Tomorrow?"

**STORE MANAGER (GM)**:  
"Yep! And since you crushed your two training days, you're officially our **solo Host** starting at ten AM tomorrow. Congrats - you're out of the nest!"

**PLAYER** *(quiet, processing)*:  
"Just... me? At the front door?"

**STORE MANAGER (GM)** *(already glancing at their email monitor)*:  
"You've got your walkie, you've got the floor team, and one of the three of us managers will always be on the floor. Oh - and try to start handing out those **Better Buy Card** flyers when you get a chance. Corporate's watching our front-door numbers this October. See you at ten!"

> *(Quick 16-bit transition beat: Vestibule / Breakroom hallway, 6:02 PM. Dale is slinging his backpack over one shoulder, keys jingling. Portrait: `dale_knowing`.)*

**DALE**:  
"Guess the GM finally told you, huh? Sorry man - Store #0189 is ten minutes from my apartment instead of forty-five on the highway. Put in for that transfer eight months ago and the spot finally opened up. They told me not to say anything until you got your legs under you."

**PLAYER** *(genuine, half-smiling through the gut-punch - `player_awkward`)*:  
"Ten-minute commute? Man, I can't even be mad at that. You earned it. ...Still wish you'd left me a cheat sheet of where all the wires are, though."

**DALE** *(grins, tossing you a slightly beat-up clip-on lanyard or tapping your walkie)*:  
"You don't need one. You've got the instincts. Just remember the gospel: **stay upfront, say the line, trust the walkie.** Oh - and if anybody tries to drag you into Aisle 4 to look for ink for a printer from 2011?"

**PLAYER**:  
"...Yeah?"

**DALE** *(already pushing open the side exit door - `dale_casual_wave`)*:  
"Run. Good luck, rookie."

> *(Door clicks shut. Silence. Fade to black - hold 1.5 seconds.)*

---

### ACT 2 BEGINS - DAY 3: ALL ALONE (Gameplay Handoff)

---

#### SCENE 2.1 - "DAY 3 - OPENING BELL"
- **View Mode:** **1st-Person Host Podium (`podium_view.tscn`) - Standard Solo Variant** (Dale's side of the podium is noticeably, starkly **empty**).
- **Clock:** `9:59 AM` → ticks to `10:00 AM`.
- **Lighting & Direction:**
  - Starts slightly dim (pre-open store half-lights).
  - **Beat 1:** Overhead store bank lights flick on in two crisp relays (`sfx_lights_relay.wav`) - full harsh Better Buy brightness.
  - **Beat 2:** Mechanical door-lock clunk (`sfx_door_unlock.wav`).
  - **Beat 3:** Camera gently nudges Right - showing the empty floor space next to the podium where Dale stood for the last two days - then centers on the glass doors.
  - **Beat 4:** Walkie crackles.
- **Audio / BGM / SFX:**
  - *Ambience:* `ambience/fluorescent_hum.ogg`, `ambience/clock_tick_loop.ogg`.
  - *SFX:* `sfx_lights_relay.wav`, `sfx_door_unlock.wav`, `sfx/walkie_chirp.wav`, `sfx/door_whoosh_open.wav`, `sfx/door_chime.wav`.
  - *BGM:* `muzak/muzak_bossa_aisle.ogg` kicks on through the PA (`muzak/muzak_pa_click_on.wav`) right as the clock hits `10:00 AM`.

**SCRIPT:**

> *(Lights clack on. Fluorescent hum swells. Empty space beside the podium. Clock hits `10:00 AM`.)*

**PLAYER (INNER THOUGHT)** *(quiet, taking a breath - `player_focused`)*:  
*Okay. Day Three.*  
*Stay upfront. Use the walkie.*  
*Don't panic.*

> *(SFX: `sfx/walkie_chirp.wav`. Portrait in walkie feed: `mod_neutral`.)*

**MOD (ON WALKIE)**:  
"Morning team! Doors are unlocked. We're running a little lean on the floor today, so Host - you're solo up front. Keep traffic moving, watch Store Pickup, and let's get some **Better Buy Cards** on the board!"

> *(SFX: `sfx/door_whoosh_open.wav` - `sfx/door_chime.wav`.)*  
> *(Through the sliding glass doors, the first silhouette steps across the mat and heads straight for the podium - a Confused Husband squinting at a text message on his phone.)*

> *(Brief 1.8-second stylish title card overlay - clean, punchy, transparent over the live podium viewport so gameplay snaps in seamlessly:)*

# WHAT BRINGS YOU IN TODAY?
*Day 3 - Solo Shift*

> *(Title card fades out. All systems unlock: **`Leave Desk` active**, **CSAT active**, **Queue/Door Pileup active**, **Floor Ambushes active**, **MOD Tasks active**. The real game begins.)*

---

## 3. Multi-Agent Production Specs (Handoff Checklist)

### A. Art Agent Spec (`assets/cutscenes/`, `assets/portraits/`, `assets/podium/`)

1. **16-Bit Pixel Art Cutscene Plates (`assets/cutscenes/`)**
   - **Native Resolution:** `480x270` (clean 16:9 SNES/GBA high-detail pixel art; scales cleanly via `nearest` filter to `1280x720` Desktop and `16:9`/`20:9` Mobile Landscape).
   - **No anti-aliasing, no real-world logos.**
   - **Required Plates & Animation Layers:**
     - `assets/cutscenes/prologue/crash_van_bg.png` - Roadside overcast sky, wet asphalt, dented silver sedan, Other Driver pacing on phone in mid-ground.
     - `assets/cutscenes/prologue/crash_van_fg.png` - Crumpled black-and-white **Tech Bench Field Van** hood with bent orange/black **Tech Bench** badge (layered so camera can zoom out cleanly from hood to full scene).
     - `assets/cutscenes/prologue/crash_smoke_sheet.png` - 4-frame looping pixel radiator smoke/steam sprite sheet.
     - `assets/cutscenes/prologue/crash_hazards_overlay.png` - Additive amber hazard-light glow layer (toggled on/off on a 0.6s blink timer).
     - `assets/cutscenes/prologue/crash_player_sheet.png` - 2-frame subtle idle (holding out insurance card / holding phone to ear).
     - `assets/cutscenes/prologue/apartment_desk_bg.png` - Dusk apartment desk, wall calendar with red X marks, warm lamp, **Dull** laptop glow.
     - `assets/cutscenes/prologue/career_portal_ui.png` - Pixel-art **BlueBox Career Portal** screen showing filled Tech Bench/Sales roles and the highlighted **Front Door Host - Store #0412** listing.
     - `assets/cutscenes/interview/gm_office_day.png` - Cramped Better Buy back office, corkboard with KPI/Better Buy Card charts, `#1 BLUE BOX LEADER` mug, cool overhead fluorescent lighting.
     - `assets/cutscenes/day2_office/gm_office_evening.png` - Same office plate re-lit with late-afternoon amber blinds glow for Scene 1.4.
     - `assets/cutscenes/day2_office/breakroom_exit.png` - Quick 16-bit hallway/exit plate for Dale's parting wave.
2. **Podium View Additions (`assets/podium/`)**
   - `assets/podium/dale_sidekick_overlay.png` - Layered bust/upper-body sprite of Dale standing casually on the right side of `front_doors_pov.png` during Days 1 & 2 (removed on Day 3 so the empty space hits visually!).
   - `assets/podium/customers/tutorial_cable_guy.png`, `tutorial_car_radio.png`, `tutorial_hard_drive.png`, `tutorial_ink_guy.png`, `tutorial_browser.png` (or reusable modular shopper variants so Day 1-2 shoppers look distinct from Day 3's cast).
3. **JRPG Dialogue Portraits (`assets/portraits/`, `512x512` transparent PNGs)**
   - **New Characters:** `field_mgr_phone.png`, `gm_neutral.png`, `gm_polite_smile.png`, `gm_clipboard.png`, `other_driver_flustered.png`.
   - **Player Variants:** `player_tech_composed.png` (Tech Bench polo), `player_tech_tired.png` (Tech Bench polo), `player_awkward.png` (Blue Shirt), `player_dead_inside.png` (Blue Shirt), `player_focused.png` (Blue Shirt).
   - **Dale Variants:** `dale_grin.png`, `dale_knowing.png`, `dale_casual_wave.png` (building on existing `dale_neutral.png`).
   - **MOD Variants:** `mod_stressed.png` (building on existing `mod_neutral.png`).

---

### B. Audio Agent Spec (`assets/audio/cutscenes/`, `data/audio_manifest.json`)

| Asset Path | Type | Used In | Direction / Vibe |
|---|---|---|---|
| `assets/audio/cutscenes/bgm_prologue_fallout.ogg` | BGM (Loop) | Scenes 0.1 (post-hangup), 0.2 | Sparse, understated 16-bit electric piano + soft muted bass; melancholic, grounded, *not* melodramatic |
| `assets/audio/cutscenes/bgm_interview_office.ogg` | BGM (Loop) | Scenes 0.3, 1.4 (until reveal cut) | Dry, polite corporate elevator-synth lo-fi; slightly sterile |
| `assets/audio/cutscenes/amb_roadside_traffic.ogg` | Ambience | Scene 0.1 | Distant suburban car pass-bys, soft wind |
| `assets/audio/cutscenes/amb_engine_hiss.ogg` | Ambience | Scene 0.1 | Soft radiator steam hiss fading gradually |
| `assets/audio/cutscenes/sfx_hazard_blink.wav` | SFX (Loop/Pulse) | Scene 0.1 | Rhythmic automotive turn-signal relay click (`~0.6s` interval) |
| `assets/audio/cutscenes/sfx_phone_dial.wav` | SFX | Scene 0.1 | Cell keypad tap + two outgoing rings |
| `assets/audio/cutscenes/sfx_phone_pickup.wav` | SFX | Scene 0.1 | Crisp call connect click |
| `assets/audio/cutscenes/sfx_phone_hangup.wav` | SFX | Scene 0.1 | Short disconnect tone + silence drop |
| `assets/audio/cutscenes/sfx_mouse_click.wav` | SFX | Scene 0.2 | Dry laptop trackpad click |
| `assets/audio/cutscenes/sfx_email_ding.wav` | SFX | Scene 0.2 | Soft corporate inbox notification chime |
| `assets/audio/cutscenes/sfx_paper_shuffle.wav` | SFX | Scenes 0.3, 1.4 | Manila folder & schedule sheet flip |
| `assets/audio/cutscenes/sfx_lights_relay.wav` | SFX | Scene 2.1 | Heavy retail ceiling fluorescent bank *THUNK-buzz* |
| `assets/audio/cutscenes/sfx_door_unlock.wav` | SFX | Scene 2.1 | Glass sliding-door deadbolt & power-on click |
| `assets/audio/voices/voice_field_mgr_0..3.wav` | Voice Blips | Scene 0.1 | Low, flat, phone-bandpass filtered (`300Hz-3kHz`) |
| `assets/audio/voices/voice_gm_0..3.wav` | Voice Blips | Scenes 0.3, 1.4 | Smooth, mid-high, brisk corporate cadence |

**Existing Audio Reused Directly:** `fluorescent_hum.ogg`, `clock_tick_loop.ogg`, `shopper_chatter_light.ogg`, `muzak_bossa_aisle.ogg`, `muzak_smooth_electronics.ogg`, `muzak_pa_click_on.wav`, `door_whoosh_open.wav`, `door_chime.wav`, `walkie_chirp.wav`, `walkie_roger.wav`, `ui_click.wav`, `ui_confirm.wav`, `voice_player_*`, `voice_dale_*`, `voice_mod_*`.

---

### C. Core Gameplay & UI/UX Engineering Spec (Godot 4.5.1)

**Tech Stack:**
- **Engine:** Godot `4.5.1` (GDScript, shared Landscape codebase for Desktop `1280x720` & Mobile `16:9`/`20:9` two-thumb handheld layout).
- **Data-Driven Narrative Architecture:** Cutscenes and scripted tutorial beats should be driven from JSON manifests in `data/story/` (starting with `data/story/intro_manifest.json`) rather than hardcoded in `.gd` files, so dialogue/story agents can iterate without breaking code.

**New Systems & Scenes Needed:**

1. **Cutscene Runner (`scenes/cutscenes/cutscene_player.tscn` + `scripts/cutscene_player.gd`)**
   - Supports layered 16-bit pixel art stages (`TextureRect` with `texture_filter = NEAREST`), camera zoom/pan tweens (e.g., Scene 0.1 slow zoom-out from the smoking van hood), toggleable overlays (hazard light blink timer, smoke `AnimatedSprite2D`), and synchronized JRPG portrait dialogue box.
   - Supports **Inner Thought styling** (distinct dark-blue border, italicized text, no speaker voice blip) vs. **Spoken Dialogue** vs. **Phone Call Overlay** (waveform + caller ID badge).
   - Supports **Skip / Fast-Forward** button (essential for playtesting and repeat runs) and **flavor dialogue choices** (Scene 0.3 interview).
   - **Mobile Landscape Note:** On phone screens (`16:9` / `20:9` landscape), keep the full `480x270` cutscene frame wide, enforce large legible (`>= 20px`) dialogue text, and use generous two-thumb advance / choice buttons (`>= 48px` height).

2. **Day / Progression State Machine (extends `scripts/shift_state.gd`)**
   - Add explicit story/day phases:
     - `PROLOGUE_CRASH` (Scene 0.1)
     - `PROLOGUE_APPLY` (Scene 0.2)
     - `PROLOGUE_INTERVIEW` (Scene 0.3)
     - `DAY_1_SHADOW` (Scene 1.1 - Dale handles shoppers, teaches camera pan)
     - `DAY_1_BREAK` (Scene 1.2 - Guided 30-min solo tutorial, Walkie Ask enabled, zero curveballs)
     - `DAY_2_RHYTHM` (Scene 1.3 - Short playable warm-up with Dale)
     - `DAY_2_OFFICE` (Scene 1.4 - GM transfer bomb + Dale goodbye cutscene)
     - `DAY_3_SOLO` (Scene 2.1 → full sandbox gameplay loop)
   - Add `tutorial_safe_mode: bool` flag: while `true` (Days 1-2), disables `Leave Desk`, disables CSAT penalties, disables MOD escalations/ambushes, and pulls shoppers from `data/story/tutorial_customers.json` instead of the main `customers.json` chaos pool.

3. **New Podium UI Mechanics Introduced by the Tutorial**
   - **The Titular Greeting Button (`[What brings you in today?]`):**  
     When a shopper approaches the podium, instead of immediately dumping their prompt, the player taps/clicks a crisp greeting button (`"What brings you in today?"` - or quick shortcut `Space`/`E`) to initiate the conversation. Reinforces the game's title and rhythm without becoming tedious (auto-focused, single tap).
   - **Walkie-Talkie "Ask Floor" Query System:**  
     Crucial for Day 1's 30-minute break (and useful on Day 3+ when you're genuinely stumped!). While a customer is at the podium, the player can press **[Ask Walkie: "Where is this?"]**.
     - *During Tutorial (`DAY_1_BREAK` / `DAY_2_RHYTHM`):* Floor team replies instantly and helpfully with the exact department + aisle, teaching the player the store layout organically.
     - *During Real Game (`DAY_3_SOLO+`):* Floor team still answers, **but** takes a few seconds (letting the door line tick up slightly) or occasionally gives impatient/vague real-retail replies (*"Uh, try Computers? I'm with a guest!"*), rewarding the player as they naturally memorize the store just like Dale did!
   - **Dale Sidekick Layer in `podium_view.tscn`:**  
     Toggleable `TextureRect` on the right edge of the podium viewport (`visible = true` during `DAY_1_SHADOW` and `DAY_2_RHYTHM`, hidden during `DAY_1_BREAK` and permanently gone from `DAY_3_SOLO` onward).
   - **UI Callout Cards (Scene 0.3 Interview):**  
     Lightweight animated side-cards highlighting each mechanic icon as the GM explains it during the interview.
   - **Day 3 Title Card Overlay:**  
     Non-blocking `CanvasLayer` fade-in/out over the live Day 3 opening scene so the transition from story into live shift feels cinematic and seamless.
