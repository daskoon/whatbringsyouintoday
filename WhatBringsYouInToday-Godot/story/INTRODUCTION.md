# What Brings You In Today? - Introduction, Prologue & Tutorial Script
**Document Type:** Director's Script, Scene Breakdown & Multi-Agent Production Spec  
**Scope:** Opening Cold Open (Day 0) -> Interview -> Training Days 1 & 2 -> Day 3 Solo Handoff  
**Compliance:** 100% Brand-Safe per [PROJECT_BIBLE.md](../PROJECT_BIBLE.md) (Zero real-world trademarks, Zero em-dashes/en-dashes)

---

## 0. Director's Notes - Protecting the Feel

Before any agent draws a pixel, composes a bar of audio, or writes a line of GDScript, **lock in the emotional tone and shift math of this opening:**

1. **Quiet, Numb Composure, Never Admitting Fault:**  
   The opening crash is *not* played as goofy slapstick. The player has just had their **third driving accident in three years** in a company **Tech Bench Field Van**. They aren't screaming or flailing, and as a veteran driver who knows fleet procedure, they **never** admit fault on the roadside. They check if the other driver is alright, hand over the fleet insurance card with steady hands, climb inside the van cab to call their manager, and watch red-and-blue police lights approach in the rearview mirror while sparse electric piano (`bgm_prologue_fallout`) underscores the fallout from beat zero.
2. **Survival & Gratitude Over Ego:**  
   When the Field Manager strips their driving privileges and quotes the cold corporate policy (**30 days unpaid** to land a non-driving in-store job or be separated), the player doesn't blow up. They swallow it, count their blessings that they still work here if they land an indoor role in time, and start clicking through the internal job portal.
3. **The Humble Whiplash of Being Overqualified:**  
   This protagonist is a **veteran field technician** with years of hands-on surround-sound wiring, installs, and troubleshooting under their belt. Clicking through full corporate job descriptions on the **BlueBox Career Portal** (`In-Store Tech Bench Agent`, `Retail Sales Associate`, `Retail Warehouse Associate`) where they can do every single bullet point in their sleep, only to scroll down to the bottom and see `FILLED`, `FROZEN`, and `CLOSED` until only `Front Door Host` is open, lands that quiet gut-punch before Day 1 even starts.
4. **Dale Is Genuinely Good (The False Sense of Security):**  
   Dale is **not** a lazy slacker or a cartoon villain. He's a sharp, warm younger Host who initially bruises the veteran player's ego for half a second until he opens his mouth and effortlessly rattles off exact aisles and peg heights from memory. He doesn't repeat a numbered checklist of rules right after your GM interview; instead, he contrasts **corporate's long speech** with the **real-world version**: *"Stay planted up front. Smile and just say, **'What brings you in today?'**"*
5. **Airtight Retail Shift Math & The Safety Net Getting Yanked on Day 3:**  
   - **Store #0412 Hours:** `10:00 AM` to `9:00 PM`.
   - **Dale's Opening Shift (Days 1 & 2):** `10:00 AM` to `6:30 PM` (8 paid hours + 30-min lunch from `2:00 PM` to `2:30 PM`).
   - **Player's Closing Training Shift (Days 1 & 2):** `12:30 PM` to `9:00 PM` (8 paid hours + 30-min meal break; overlaps Dale from `12:30 PM` to `6:30 PM`, holds the podium solo from `6:30 PM` to `8:45 PM`, and rounds up closing carts in the sloped lot from `8:45 PM` to `9:00 PM`).
   - **Day 2 Transfer Bomb -> Day 3 Open-to-Close Solo Shift:** At `6:15 PM` on Day 2, right before Dale's shift wraps at `6:30 PM`, the Store Manager reveals **Dale's transfer to Store #0189 kicks in tomorrow morning.** Because HR hasn't filled a second Host requisition yet, the GM puts the player down for `10:00 AM` to `9:00 PM` open-to-close coverage on Day 3 (with pre-approved overtime and a full hour meal break). Day 3 opens at `10:00 AM` with an empty space next to the podium, unlocking doors, and the quiet dread of being completely on your own. **That** is when the real game starts.

---

## 1. Cast & Voice Profiles (Introduction Arc)

| Character | Role | Outfit / Visual Notes | Portrait Folder / Expressions Needed | Voice Blip Profile |
|---|---|---|---|---|
| **Player (Protagonist)** | Former Tech Bench Field Tech -> New Front Door Host | Rugged bearded 30s/40s veteran tech (no glasses).<br>**Prologue:** Black-and-white Tech Bench polo, lanyard, scuffed work boots.<br>**Day 1+:** Crisp Better Buy Blue Shirt, clipped walkie mic.<br>**Ongoing Gag:** Progressively gains stress grey hairs across later weeks (`grey1`, `grey2`). | `player_tech_composed`, `player_tech_tired`, `player_neutral`, `player_awkward`, `player_dead_inside`, `player_focused`, plus later `player_grey1_*` / `player_grey2_*` | `voices/player` *(steady, understated, slightly dry)* |
| **Other Driver** | Civilian in the crash | Casual jacket, phone pressed to ear, gesturing sharply *(cast diversely per Bible §3.1)* | `other_driver_flustered` | `voices/shopper_high` |
| **Field Ops Manager (Marcus)** | Player's former Tech Bench Field boss | Phone call only (stylized portrait in phone UI; *cast diversely per Bible §3.1*) | `field_mgr_phone` | `voices/field_mgr` *(flat, brisk, phone-bandpass low register)* |
| **Store Manager (GM)** | General Manager of Better Buy Store #0412 | Collared manager shirt, name tag, polite corporate smile *(cast diversely per Bible §3.1)* | `gm_neutral`, `gm_polite_smile`, `gm_clipboard` | `voices/gm` *(polished, upbeat corporate cadence)* |
| **Dale** | Veteran Front Door Host & Trainer (Days 1-2 ONLY; 100% gone on Day 3+) | Younger, clean-shaven Blue Shirt with glasses, relaxed posture, easy grin | `dale_neutral`, `dale_grin`, `dale_knowing`, `dale_casual_wave` | `voices/dale` *(warm, unhurried, reassuring)* |
| **Floor Coworkers (Radio)** | Computers / Home Theater / Portable Audio / Warehouse / Pickup / Tech Bench | Shared single-channel (`CH 01`) walkie department voices during Day 1 Break **and primary walkie voices from Day 3+ onward after Dale transfers** | Corner Walkie-Talkie hardware UI (`assets/ui/walkie_device.png`) | `voices/shopper_mid` & `voices/shopper_low` *(filtered via walkie bus)* |
| **MOD (Manager on Duty)** | Floor shift lead (enters on Evening Closes & Day 3 open) | Black/blue manager shirt, headset, clipboard | `mod_neutral`, `mod_stressed` | `voices/mod` |

---

## 2. Scene-by-Scene Director's Script

### ACT 0 - PROLOGUE (16-Bit Pixel Art Cutscenes)

*Note: Boot flows straight from Title Screen -> Scene 0.1 (no `.ogv` opening crawl video).*

---

#### SCENE 0.1 - "STRIKE THREE"
- **Visual Style:** 16-bit pixel art (`480x270` native, `nearest` filter, scaled cleanly to `1280x720` with zero game HUD or date badges).
- **Location:** Suburban four-lane road shoulder, overcast late afternoon, transitioning inside the **Tech Bench Field Van** cab.
- **Camera & Staging Direction:**
  1. **Exterior Crash (`crash_van_bg.png` + `crash_van_fg.png`):** Slow 3.5-second zoom-out from the crumpled **Tech Bench** grille and hissing radiator smoke (`crash_smoke_sheet.png`) with pulsing amber hazards (`crash_hazards_overlay.png`).
  2. **Stepping Into the Cab (`crash_van_door_open.png` -> `van_interior_dash.png`):** Player opens the driver door (`sfx_door_unlock.wav`) and climbs inside the cab to call Marcus on the dashboard hands-free/phone.
  3. **Rearview Police Strobe (`van_police_flash_red.png` / `van_police_flash_blue.png`):** Toward the end of the call, red and blue police cruiser lights begin flashing and approaching in the rearview mirror.
- **Audio / BGM / SFX:**
  - *Ambience:* `amb_roadside_traffic`, `amb_engine_hiss`.
  - *BGM:* `bgm_prologue_fallout` (sparse 16-bit electric piano + muted bass) plays right from beat 0 alongside roadside ambience and carries smoothly into Scene 0.2.
  - *SFX:* `sfx_hazard_blink`, `sfx_door_unlock`, `sfx_phone_dial`, `sfx_phone_pickup`, `sfx_phone_hangup`.

**SCRIPT:**

> *(Visual: Slow zoom out begins as `bgm_prologue_fallout` plays softly underneath radiator steam and passing cars. Smoke curls past the windshield. Hazard lights flash.)*

**OTHER DRIVER (ON 911)**:  
"...yeah, right off Oak Ridge, just past the light. No, nobody's hurt, my bumper's just... yeah, it's one of those black-and-white Tech Bench vans..."

**YOU** *(quiet, level, extending fleet insurance card)*:  
"Here's the company insurance and the fleet number. My name's on the top line. Take your time."

**OTHER DRIVER (ON 911)**:  
"Uh-huh, I've got their card now. Look, man, I just had my blinker on, I don't know how you didn't..."

**YOU** *(calm, never admitting fault)*:  
"Are you alright? Hang tight for the officer. I'm gonna step in the van and call my manager."

> *(Plate shifts to `crash_van_door_open.png`, `sfx_door_unlock`.)*

**INNER THOUGHT**:  
*Three. Three accidents in three years.*  
*I can't WAIT to call Marcus about this one....*

> *(Plate shifts inside cab to `van_interior_dash.png`. SFX: `sfx_phone_dial`, `sfx_phone_pickup`. Badge: `CALL CONNECTED  |  TECH BENCH FIELD OPS: MARCUS`.)*

**FIELD MANAGER: MARCUS (PHONE)**:  
"Marcus."

**YOU**:  
"Hey Marcus. It's me. I'm on Oak Ridge... there was a collision with a sedan at the light. Nobody's hurt. Police are already on the way, van's smoking from the radiator."

**FIELD MANAGER: MARCUS (PHONE)**:  
"...You're kidding me."

**YOU**:  
"No sir. I already gave the driver the fleet insurance. I'm waiting on the officer for the report number. I know the drill by now..."

**FIELD MANAGER: MARCUS (PHONE)**:  
"That makes three, doesn't it? Inside thirty-six months."

**YOU**:  
"Yeah. Third one."

**FIELD MANAGER: MARCUS (PHONE)**:  
"Alright. Listen carefully, because I'm only going to say this once. Wait for the tow, get the case number, send me the photos, and clean your personal tools out of the van before it goes on the flatbed."

**FIELD MANAGER: MARCUS (PHONE)**:  
"As of today, your driving privileges are revoked."

**YOU** *(`player_tech_tired`)*:  
"So how does that... work ...Am I fired?"

**FIELD MANAGER: MARCUS (PHONE)**:  
"Per Better Buy policy, you have thirty days, unpaid, to apply for, interview, and get hired into a non-driving position inside the store. If you land something before day thirty, you still work here. If you don't... HR processes the separation automatically."

> *(Red and blue police cruiser strobes begin flashing in the rearview mirror.)*

**YOU**:  
"Understood. I'll send the report number as soon as the officer finishes."

**FIELD MANAGER: MARCUS (PHONE)**:  
"Do that. Good luck."

> *(SFX: `sfx_phone_hangup`. `bgm_prologue_fallout` continues gently.)*

**INNER THOUGHT**:  
*Thirty days without a paycheck.*  
*Still... I'm not hurt. The other driver's not hurt. And I technically still have a foot in the door.*  
*Count your blessings. Start applying tonight.*

---

#### SCENE 0.2 - "THIRTY DAYS UNPAID"
- **Visual Style:** 16-bit pixel art (`480x270`) of the Player's dusk apartment desk (`apartment_desk_bg.png`) with interactive **BlueBox Internal Career Portal** overlay.
- **Interactive Portal Design (`note_0017`):**
  - Displays 4 Store #0412 non-driving job postings (`In-Store Tech Bench Agent`, `Retail Sales Associate`, `Retail Warehouse Associate`, `Front Door Host`).
  - Clicking `[Details]` opens a **scrollable, multi-paragraph corporate job description** (`Job Description`, `What you'll do` bullets, `Basic qualifications`, `What's in it for you`), with the availability status banner (`FILLED` / `FROZEN` / `CLOSED` / `OPEN IMMEDIATELY`) placed **at the bottom of the scroll view** so the player reads all the duties they're overqualified for before discovering the role isn't available.

**SCRIPT:**

**INNER THOUGHT** *(`sfx_keyboard_type`)*:  
*Rent doesn't pause just because HR put your badge in limbo.*

> *(Interactive **BlueBox Career Portal** opens.)*

**INNER THOUGHT**:  
*BlueBox Internal Career Portal. Four non-driving listings posted for Store #0412. Let's see what's actually open.*

- **Inspecting `In-Store Tech Bench Agent` (Scrolls down -> `STATUS: POSITION FILLED (0 OPENINGS)`):**  
  *Hey... In-Store Tech Bench Agent. Let's see... diagnostics, device setup, repair vs. replace... I could do every single thing on this posting in my sleep. ...Position Filled. Zero openings. Figures.*
- **Inspecting `Retail Sales Associate` (Scrolls down -> `STATUS: HIRING FROZEN UNTIL NEXT QUARTER`):**  
  *Retail Sales Associate. Product demos, floor questions, recommending setups across every department... I've wired enough living rooms to handle all of this. ...Hiring Frozen until next quarter. Not even taking interviews.*
- **Inspecting `Retail Warehouse Associate` (Scrolls down -> `STATUS: REQUISITION CLOSED`):**  
  *Retail Warehouse Associate. Unload trucks, ship-from-store picks, move up to a hundred pounds... honestly wouldn't mind a quiet backroom after five years on the road. ...Requisition Closed. Filled internally.*
- **Inspecting `Front Door Host` early (before checking the other 3):**  
  *Front Door Host? 'Stand at the front of the store for extended periods'... Hold on, let me check the Tech Bench, Sales, and Warehouse postings first.*
- **Inspecting `Front Door Host` after checking the 3 dead ends (Scrolls down -> `STATUS: OPEN IMMEDIATELY (1 OPENING)`):**  
  *Front Door Host. Welcome every guest, stand at the front of the store for extended periods, coordinate on the radio... let's see if this one's even open.*  
  *Open Immediately. One opening.*  
  *...Paycheck's a paycheck. Benefits stay active. And nobody hands me keys to a van.*

> *(Player clicks `[Apply Now: Front Door Host - Store #0412]`. SFX: `sfx_mouse_click`, `sfx_email_ding`. Green banner pops up: `INBOX (1): STORE #0412 GM REQUESTED AN INTERVIEW FOR TOMORROW MORNING`.)*

**INNER THOUGHT**:  
*Interview invite already hit my inbox. Better Buy Store #0412.*  
*Alright. Iron a shirt and don't overthink it.*

---

#### SCENE 0.3 - "THE INTERVIEW" (Cutscene + Conversational Onboarding)
- **Visual Style:** 16-bit pixel art (`480x270`) modern back office (`gm_office_day.png`: flatscreen LCD monitor, whiteboard/KPI charts, zero 90s CRTs), paired with JRPG dialogue portraits and non-numbered conversational callout cards (`HOST BASICS` with `podium_callout.png` illustration, `THE GREETING`, `YOUR WALKIE`, `CLOSING SHIFT`).

**SCRIPT:**

**STORE MANAGER (GM)** *(`gm_polite_smile`, `sfx_paper_shuffle`)*:  
"So! Five years out in the field with Tech Bench. Clean customer scores, solid 5 stars... and, uh, a sudden enthusiasm for working indoors."

**YOU** *(`player_tech_composed`)*:  
"Turns out I'm a lot better with wiring surround sound than driving."

**STORE MANAGER (GM)**:  
"Hey, it happens. Policy's policy, and honestly? Having someone who actually knows our tech standing at the front door is a win for Store 412. Let me walk you through what the Host role actually looks like, just so we're on the same page."

> *(Callout Card: **`HOST BASICS` | `STAY UPFRONT`** + `podium_callout.png` illustration: "Stay planted at the front podium facing the entrance doors. You're the first person people see when they walk in the door, so do your best to make it count.")*

**STORE MANAGER (GM)** *(`gm_clipboard`)*:  
"First thing: stay upfront. You're the first person people see when they walk in the door, so do your best to make it count. Keep yourself planted right at that podium. You cool standing in one spot for a shift?"

- **Player Choice (Flavor, both advance):**
  - *"After crawling through attics in July? Standing in AC sounds like a vacation."*
  - *"I can hold a post. Just tell me where to stand."*

**STORE MANAGER (GM)** *(`gm_polite_smile`)*:  
"Love that attitude."

> *(Callout Card: **`THE GREETING` | `WHAT BRINGS YOU IN TODAY?`**: "Greet every shopper walking through the doors with 'What brings you in today?' Decode what they actually need and point them cleanly: Home Theater, Computers, Portable Audio, Store Pickup, or Tech Bench.")*

**STORE MANAGER (GM)** *(`gm_neutral`)*:  
"When folks come through those doors, just hit 'em with a smile and a simple 'What brings you in today?' Figure out what they actually need, even when they don't know the words for it, and point them to the right department."

> *(Callout Card: **`YOUR WALKIE` | `USE YOUR WALKIE`**: "Need to know where an item lives or need a hand up front? You've got a walkie, so use it and ask the floor. Don't wander off the podium unless a manager calls you, because if nobody's up front, shoppers walk right past ungreeted.")*

**STORE MANAGER (GM)** *(`gm_clipboard`)*:  
"Also, ask for help if you need it. You've got a walkie clipped to your shirt, so use it. Don't know what aisle a weird adapter's in? Radio the floor. Just don't wander away from the stand unless one of us calls you over, because if nobody's standing there, people just breeze right past into the store without anybody greeting 'em."

> *(Callout Card: **`CLOSING SHIFT` | `BRING IN THE CARTS`**: "For the last 15 minutes before close, a manager covers the podium while you head out and round up the store's carts off the sloped lot so none get left out overnight.")*

**STORE MANAGER (GM)** *(`gm_polite_smile`)*:  
"Oh, and one last thing if you're closing. Around quarter to nine, me or whoever's managing will come cover the door for you so you can head out and grab the carts before we lock up. Parking lot's on a nasty hill, and the wind loves sending stray carts into parked cars, so we gotta make sure all of 'em come inside at night."

> *(Callout Card clears. SFX: `sfx_paper_shuffle`.)*

**STORE MANAGER (GM)**:  
"Honestly, with your background, I don't need to drag this out. You're hired. We'll swap you out of the black-and-white polo, get you into a Blue Shirt, and pair you up with Dale up front so he can show you the ropes."

**YOU** *(`player_neutral`)*:  
"Thank you. Seriously. I appreciate the shot."

**STORE MANAGER (GM)** *(`sfx_ui_confirm`)*:  
"Dale's been our Host forever, best guy in the district to shadow. Clock in at twelve-thirty tomorrow. Dale works opening ten-to-six-thirty, so you'll overlap through the afternoon rush and learn closing up front with our night manager. Welcome indoors."

---

### ACT 1 - TUTORIAL: TRAINING DAYS 1 & 2 (Podium Gameplay + Scripted Beats)

---

#### SCENE 1.1 - "DAY 1: SHADOWING DALE" (`12:30 PM` to `2:00 PM`)
- **View Mode:** **1st-Person Host Podium (`podium_view.tscn`)** across the full `1280px` widescreen viewport, with Dale standing relaxed beside the podium (`dale_sidekick_overlay.png`) and the interactive corner Walkie-Talkie hardware UI (`walkie_device.png`).
- **Gameplay Restrictions:** `Leave Desk` disabled during training; zero camera-panning tutorial prompts (`[A]`/`[D]` panning is cut for MVP); Dale never repeats numbered rule lists after the GM interview.

**SCRIPT:**

**INNER THOUGHT** *(`player_awkward`, `12:30 PM`)*:  
*Hold on. THIS is Dale? Kid looks like he's barely twenty-two. I've spent years terminating Ethernet in crawlspaces and fixing dead media racks... and I'm getting trained on how to stand behind a wooden box by somebody half my age?*

**DALE** *(`dale_grin`)*:  
"Heyyy, twelve-thirty! Afternoon trainee's here! Field Tech, right? I've been holding down the door since ten open, and I heard you traded four wheels for four square feet of laminate."

**YOU** *(`player_awkward`)*:  
"Yeah. Turns out the laminate doesn't have blind spots."

**DALE** *(`dale_grin`)*:  
"Fair enough. I'm Dale. Don't stress, this job is easy. Seriously. Half the store acts like the front door is a warzone, and I'm telling you right now, it's the chillest gig in the building."

**DALE** *(`dale_neutral`)*:  
"Just stay planted up front. If you leave the front, the customers coming in aren't getting helped."

**DALE** *(`dale_neutral`)*:  
"Corporate's gonna tell you a whole speech to recite in your sleep: greet within ten feet, push a Better Buy Card flyer, qualify their whole life story, log 'em, never break eye contact."

**DALE** *(`dale_knowing`)*:  
"Real-world version? Don't overcomplicate it. When those doors slide open, smile and just say, 'What brings you in today?' Half the time they'll tell you everything you need in one breath. Watch these first few."

> *(3 scripted demo shoppers enter from `tutorial_customers.json#day1_dale_demo`: Cable Guy [6ft optical wire -> Home Theater Aisle 6, third peg], Truck Owner [single-DIN car radio -> Portable Audio Aisle 11], and Photo Backup Mom [EastByte 2TB drive -> Computers Aisle 3 + quick walkie key check].)*

**INNER THOUGHT** *(`player_dead_inside`)*:  
*...Okay, shut up, ego.*

**INNER THOUGHT** *(`player_focused`)*:  
*He didn't even glance at a screen. How the hell does this kid know the exact peg height of every optical wire, car stereo, and hard drive in a forty-thousand-square-foot store? Thank god he's standing next to me.*

**DALE** *(`dale_neutral`)*:  
"Don't sweat the aisle numbers, man. I've been staring at these signs for four years, so it just burns into your retinas eventually. Nobody expects you to memorize the building on Day One. That's literally why you've got the walkie."

**DALE** *(`dale_casual_wave`, `2:00 PM`)*:  
"Alright, it's two o'clock. I'm taking my thirty-minute lunch. Podium's all yours till 2:30. Stay upfront, hit 'em with 'What brings you in today?', and use your walkie whenever you need an aisle check from the floor. See you in half an hour."

---

#### SCENE 1.2 - "DAY 1: DALE'S 30-MINUTE BREAK" (`2:00 PM` to `2:30 PM` Guided Solo Practice)
- **Gameplay Purpose:** Lets the player practice greeting shoppers, pressing the circular PTT button on the corner Walkie-Talkie hardware UI to ask the floor where items live, and routing cleanly across **6** curveball-free encounters (`tutorial_customers.json#day1_break_solo`: H-Pee Printer Ink -> `Computers`, 55-inch Sunsung TV Mount -> `Home Theater`, Green Email Ready Order -> `Store Pickup`, Workout Earbuds -> `Portable Audio`, 15-inch PearBook Sleeve & Silent Mouse -> `Computers`, 2:20 PearPad Check-In -> `Tech Bench`).

**SCRIPT (2:00 PM Solo Start):**

**INNER THOUGHT** *(`player_neutral`)*:  
*Okay. Two o'clock. Thirty minutes without Dale next to me. Greet at the door, ask the floor on the walkie, point 'em clean.*

**SCRIPT (2:30 PM Return):**

**DALE** *(`dale_grin`)*:  
"2:30 on the dot! Still standing, nobody on fire, podium's still in one piece! How'd it feel holding down the front?"

**YOU** *(`player_neutral`)*:  
"Honestly? Felt like I was bothering the walkie every two minutes... but nobody minded."

**DALE** *(`dale_knowing`)*:  
"Because you stayed upfront and didn't send anybody to the wrong corner of the store. That's literally ninety percent of the job."

**DALE** *(`dale_grin`)*:  
"Grab some water if you need it. Afternoon rush is right behind me, so you take lead on the greetings and I'll ride shotgun till my shift wraps at six-thirty!"

---

#### SCENE 1.2b - "DAY 1: AFTERNOON RUSH WITH DALE" (`2:30 PM` to `6:30 PM` Co-Op -> Solo Close)
- **Gameplay Purpose:** Instead of skipping past the afternoon, the player works the full afternoon commuter wave (`tutorial_customers.json#day1_afternoon_coop`: **6** distinct encounters across `Home Theater`, `Computers`, `no_route_browse`, `Portable Audio`, `Store Pickup`, and `Tech Bench`) with Dale riding shotgun and offering live coaching before his `10:00 AM - 6:30 PM` opening shift wraps.

**SCRIPT (2:35 PM Lead-In):**

**DALE** *(`dale_neutral`)*:  
"Schools let out soon and the commuter wave rolls in right behind them. Take the wheel on the greetings, use your walkie whenever you want an aisle check, and I'm right beside you till 6:30."

> *(Player greets and routes 6 afternoon shoppers from `tutorial_customers.json#day1_afternoon_coop`.)*

**SCRIPT (6:30 PM Dale Clock-Out -> Handoff to `DAY_1_SOLO_CLOSE`):**

**INNER THOUGHT** *(`player_neutral`, `6:30 PM`)*:  
*6:30 PM. Four straight hours of sliding glass chimes, cables, and pickups, and every single shopper walked straight to the right corner of the building.*

**DALE** *(`dale_casual_wave`)*:  
"Alright man, it's six-thirty. My ten-to-six-thirty is wrapped, so I'm clocking out. You've got the podium solo till 8:45, then MOD'll cover the door while you bring the carts in before nine close. Catch you tomorrow afternoon!"

> *(Hands off cleanly to `DAY_1_SOLO_CLOSE` [`6:30 PM - 8:45 PM`] followed by Night 1 Closing Cart Collection [`8:45 PM - 9:00 PM`, 6 outside carts].)*

---

#### SCENE 1.3 - "DAY 2: FINDING A RHYTHM" (`12:30 PM` to `6:15 PM`)
- **View Mode:** **1st-Person Host Podium (`podium_view.tscn`)** with Dale riding shotgun across **8** afternoon encounters (`tutorial_customers.json#day2_training`: Brisk Browser `"just looking"` lesson, 10ft HDMI cord recall, 1:15 Dull laptop repair check-in, Bluetooth turntable, ready coffee grinder pickup, dual-monitor USB-C dock, older Sunsung plasma optical soundbar, and 5:30 BetterCare data transfer).

**SCRIPT:**

**DALE** *(`dale_neutral`, `12:30 PM`)*:  
"Day Two! Twelve-thirty crew's back on the clock. Today you're driving, I'm just riding shotgun. One last by-the-book vs. real-world trick before the afternoon wave hits."

> *(After the 8 Day 2 shoppers wrap up and the clock reaches `6:15 PM`:)*

**INNER THOUGHT** *(`player_neutral`)*:  
*Portable Audio and Computers out on the main floor, Home Theater straight back, Store Pickup and Tech Bench over on the right.*  
*My feet ache a little, sure. Still got evening close ahead of me, too. But with Dale up here? Maybe this really is going to be alright.*

**STORE MANAGER (GM) - WALKIE** *(`gm_polite_smile`)*:  
"Hey, Host trainee, before Dale's shift wraps at six-thirty, pop back to my office for five minutes? Dale can hold the door."

**DALE** *(`dale_neutral`)*:  
"Go on, man. Probably just your training sign-off paperwork before I clock out. I got the door."

---

#### SCENE 1.4 - "END OF DAY 2: THE OFFICE MEETING" (`6:15 PM` to `6:30 PM`)
- **Visual Style:** 16-bit pixel art (`480x270`) evening office plate (`gm_office_evening.png`), transitioning to side hallway exit (`breakroom_exit.png`) at `6:30 PM`. `bgm_interview_office` cuts out cleanly when the GM drops the transfer news.

**SCRIPT:**

**STORE MANAGER (GM)** *(`gm_polite_smile`, `sfx_paper_shuffle`)*:  
"Have a seat! Just wanted to check in on how training's going. Dale says you're a natural up there. Calm on the walkie, polite at the door, already getting the departments down."

**YOU** *(`player_neutral`)*:  
"Thanks. Honestly, shadowing Dale made it a lot smoother than I expected. Having someone next to you who knows every aisle helps a ton."

**STORE MANAGER (GM)** *(`gm_polite_smile`, `sfx_paper_shuffle`)*:  
"Right? He's been awesome for us. Which actually brings me to why I pulled you in here."

> *(BGM stops. Only `fluorescent_hum` and `clock_tick` remain.)*

**STORE MANAGER (GM)** *(`gm_polite_smile`)*:  
"Dale's transfer to Store #0189 across town officially kicks in tomorrow morning. Today was his last shift here."

**YOU** *(`player_awkward`)*:  
"...Wait. Tomorrow? We've only worked two shifts together..."

**STORE MANAGER (GM)** *(`gm_neutral`)*:  
"And you picked it right up! HR hasn't filled a second Host req yet, so congrats, you're out of the nest!"

**YOU** *(`player_dead_inside`)*:  
"Just... me? At the front door all day?"

**STORE MANAGER (GM)** *(`gm_clipboard`)*:  
"You're officially our solo Host starting at ten AM tomorrow. Since nobody else is trained on the door yet, I had to put you down for open-to-close coverage tomorrow with pre-approved overtime and a full hour meal break. Oh, and start handing out those Better Buy Card flyers tomorrow. You've got till nine tonight after Dale leaves at six-thirty. Finish strong!"

> *(Plate shifts to `breakroom_exit.png` at 6:30 PM.)*

**DALE** *(`dale_knowing`)*:  
"Guess the GM finally told you, huh? Sorry man. Store #0189 is ten minutes from my apartment instead of forty-five on the highway. Put in for that transfer eight months ago and the spot finally opened up. They told me not to say anything until you got your legs under you."

**YOU** *(`player_awkward`)*:  
"Ten-minute commute? Man, I can't even be mad at that. You earned it. ...Still wish you'd left me a cheat sheet of where all the wires are, though."

**DALE** *(`dale_grin`)*:  
"You don't need one. You've got the instincts. Just remember the gospel: stay upfront, say the line, trust the walkie. My ten-to-six-thirty's done, so I'm clocking out. Oh, and if anybody tries to drag you into Aisle 4 to look for ink for a printer from 2011?"

**YOU** *(`player_neutral`)*:  
"...Yeah?"

**DALE** *(`dale_casual_wave`, `sfx_door_unlock`)*:  
"Run. Good luck, rookie."

**INNER THOUGHT** *(`player_dead_inside`)*:  
*The heavy side exit door clicks shut behind him.*  
*6:30 PM. Two hours and change before tonight's cart sweep, and tomorrow morning at ten, nobody's standing next to the podium.*

---

### ACT 2 BEGINS - DAY 3: ALL ALONE (Gameplay Handoff)

---

#### SCENE 2.1 - "DAY 3: ALL ALONE" (`10:00 AM` Open-to-Close Solo Shift)
- **View Mode:** **1st-Person Host Podium (`podium_view.tscn`) - Solo Variant** (Dale's side of the podium is starkly **empty**).

**SCRIPT:**

**INNER THOUGHT** *(`player_focused`)*:  
*Okay. Day Three.*  
*Stay upfront. Use the walkie.*  
*Don't panic.*

**MOD - WALKIE** *(`mod_neutral`)*:  
"Morning team! Doors are unlocked. We're running lean on the floor today, so Host, you're solo up front. Keep traffic moving, watch Store Pickup, and let's get some Better Buy Cards on the board!"

# WHAT BRINGS YOU IN TODAY?
*Day 3: Solo Shift*

> *(Title card fades out. All live shift systems unlock across the 42-shopper live pool (`data/customers.json`): **`Leave Desk` active**, **Ungreeted Door Walk-Pasts & Boomerang Customers active**, **Floor Ambushes active**, **MOD Tasks active**, **Nightly 25-Cart Sweep active**. The real game begins.)*

---

## 3. Multi-Agent Production Specs (Handoff Checklist)

### A. Art Agent Spec (`assets/cutscenes/`, `assets/portraits/`, `assets/podium/`, `assets/ui/`)

1. **16-Bit Pixel Art Cutscene Plates (`assets/cutscenes/`)**
   - **Native Resolution:** `480x270` (clean 16:9 SNES/GBA pixel art; scales cleanly via `nearest` filter to `1280x720` Desktop and `16:9`/`20:9` Mobile Landscape, with zero HUD chrome).
   - **No anti-aliasing, no real-world logos, modern flatscreen store/office tech (zero 90s CRTs).**
   - **Plates & Layers:**
     - `assets/cutscenes/prologue/crash_van_bg.png`, `crash_van_fg.png`, `crash_smoke_sheet.png`, `crash_hazards_overlay.png`
     - `assets/cutscenes/prologue/crash_van_door_open.png`, `van_interior_dash.png`, `van_police_flash_red.png`, `van_police_flash_blue.png`, `van_interior_hazard_overlay.png`
     - `assets/cutscenes/prologue/apartment_desk_bg.png`, `career_portal_ui.png`
     - `assets/cutscenes/interview/gm_office_day.png`, `podium_callout.png`
     - `assets/cutscenes/day2_office/gm_office_evening.png`, `breakroom_exit.png`
2. **Podium & Hardware UI (`assets/podium/`, `assets/ui/`)**
   - `assets/podium/dale_sidekick_overlay.png` (visible on Days 1 & 2 while Dale is on shift until `6:30 PM`; gone permanently on Day 3+).
   - `assets/ui/walkie_device.png` (transparent-background pixel-art walkie hardware overlay in the corner of the full `1280px` viewport, with clickable circular center PTT button, dialog readout, and rotary volume dial).
   - `assets/podium/customers/tutorial_*.png` (`tutorial_cable_guy.png`, `tutorial_car_radio.png`, `tutorial_hard_drive.png`, `tutorial_ink_guy.png`, `tutorial_browser.png`), paired with procedural `CustomerDNA` rigs (`"use_procedural_dna": true`) so training shoppers never clone sprites back-to-back.
3. **JRPG Dialogue Portraits (`assets/portraits/`, `512x640` transparent PNGs)**
   - `field_mgr_phone.png`, `gm_neutral.png`, `gm_polite_smile.png`, `gm_clipboard.png`, `other_driver_flustered.png`.
   - `player_tech_composed.png`, `player_tech_tired.png`, `player_neutral.png`, `player_awkward.png`, `player_dead_inside.png`, `player_focused.png`.
   - `dale_neutral.png`, `dale_grin.png`, `dale_knowing.png`, `dale_casual_wave.png`.
   - `mod_neutral.png`, `mod_stressed.png`.

---

### B. Audio Agent Spec (`assets/audio/cutscenes/`, `data/audio_manifest.json`)

| Asset Path | Type | Used In | Direction / Vibe |
|---|---|---|---|
| `assets/audio/cutscenes/bgm_prologue_fallout.wav` | BGM (Loop) | Scenes 0.1 (from beat 0), 0.2 | Sparse, understated 16-bit electric piano + soft muted bass; grounded, not melodramatic |
| `assets/audio/cutscenes/bgm_interview_office.wav` | BGM (Loop) | Scenes 0.3, 1.4 (until reveal cut) | Dry, polite corporate lo-fi; slightly sterile |
| `assets/audio/cutscenes/amb_roadside_traffic.wav` | Ambience | Scene 0.1 | Distant suburban car pass-bys, soft wind |
| `assets/audio/cutscenes/amb_engine_hiss.wav` | Ambience | Scene 0.1 | Soft radiator steam hiss fading gradually |
| `assets/audio/cutscenes/sfx_hazard_blink.wav` | SFX (Pulse) | Scene 0.1 | Rhythmic automotive turn-signal relay click (`~0.6s` interval) |
| `assets/audio/cutscenes/sfx_door_unlock.wav` | SFX | Scenes 0.1, 1.4, 2.1 | Van / side exit / entrance door latch click |
| `assets/audio/cutscenes/sfx_phone_dial.wav`, `sfx_phone_pickup.wav`, `sfx_phone_hangup.wav` | SFX | Scene 0.1 | Outgoing cell call, connect click, disconnect drop |
| `assets/audio/cutscenes/sfx_mouse_click.wav`, `sfx_keyboard_type.wav`, `sfx_email_ding.wav` | SFX | Scene 0.2 | Laptop typing, Career Portal click, interview invite chime |
| `assets/audio/cutscenes/sfx_paper_shuffle.wav` | SFX | Scenes 0.3, 1.4 | Manila folder & schedule sheet flip |
| `assets/audio/voices/voice_field_mgr.wav`, `voice_gm.wav` | Voice Blips | Scenes 0.1, 0.3, 1.4 | Phone-bandpass low register (`field_mgr`) & upbeat corporate cadence (`gm`) |

---

### C. Core Gameplay & UI/UX Engineering Spec (Godot 4.5.1)

1. **Full `1280px` Widescreen Viewport & Corner Walkie-Talkie UI:**
   - Shared `1280x720` landscape layout across Desktop and Mobile (`16:9`/`20:9`), replacing the retired `320px` right-hand chat sidebar with the interactive corner Walkie-Talkie hardware UI (`walkie_device.png`: circular center PTT button, live dialog box, rotary volume dial to shrink or mute/tuck away).
2. **Data-Driven Narrative Phases (`data/story/intro_manifest.json`):**
   - `PROLOGUE_CRASH` (Scene 0.1, `bgm_prologue_fallout` from beat 0) -> `PROLOGUE_APPLY` (Scene 0.2 scrollable 4-job Career Portal) -> `PROLOGUE_INTERVIEW` (Scene 0.3 conversational GM onboarding, `12:30 PM` closing training start) -> `DAY_1_SHADOW` (Scene 1.1 `12:30 PM - 2:00 PM`, Dale handles 3 demo shoppers) -> `DAY_1_BREAK` (Scene 1.2 `2:00 PM - 2:30 PM`, 6 solo break shoppers) -> `DAY_1_AFTERNOON` (Scene 1.2b `2:30 PM - 6:30 PM`, 6 afternoon co-op shoppers + Dale `6:30 PM` clock-out) -> `DAY_1_SOLO_CLOSE` (`6:30 PM - 8:45 PM` solo podium + Night 1 `8:45 PM - 9:00 PM` carts) -> `DAY_2_RHYTHM` (Scene 1.3 `12:30 PM - 6:15 PM`, 8 Day 2 shoppers + GM radio call) -> `DAY_2_OFFICE` (Scene 1.4 `6:15 PM - 6:30 PM`, GM transfer reveal + Saturday open-to-close OT coverage + Dale `6:30 PM` goodbye) -> `DAY_2_SOLO_CLOSE` (`6:30 PM - 8:45 PM` solo podium + Night 2 `8:45 PM - 9:00 PM` carts) -> `DAY_3_SOLO` (Scene 2.1 `10:00 AM - 9:00 PM` full solo shift + Night 3 carts).
3. **Walkie "Ask Floor" & Real Front-Door Walk-Past Flow:**
   - During `DAY_1_BREAK`, `DAY_1_AFTERNOON`, and `DAY_2_RHYTHM`, floor coworkers reply promptly with exact department and aisle locations.
   - During solo evening closes and `DAY_3_SOLO+`, the skeleton crew can take longer or ghost on the shared `CH 01` radio channel, and if the Host steps away from the stand or gets tied up, incoming shoppers never wait in a line at the front entrance; they walk right past the empty podium into the store ungreeted.
