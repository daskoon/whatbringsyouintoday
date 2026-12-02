# Host Interaction Research Notes

## Source Context

Primary reference workbook: [Host Posts & Comments and Summary by Category](https://docs.google.com/spreadsheets/d/18YpsNyycdrYo4gBlgAiRbtEEFbU0iLmzkN73KqelKQ0/edit?usp=drivesdk), paired with lived big-box retail notes in [`MAYA_CALL_AND_RESEARCH_LEDGER.md`](MAYA_CALL_AND_RESEARCH_LEDGER.md). The worksheet synthesizes 35 community posts and comments about front-door hosting and adjacent store-floor work. Treat these patterns as recurring lived situations rather than verbatim scripts or universal rules for every building.

## Interaction Cues for WBYIT (`Better Buy` Store #0412)

- **Imperfect Handoffs & Boomerangs:** Customers can be ghosted after a department handoff, bounce between aisles, return to the Host stand frustrated, or walk out when nobody shows up. Strong podium interactions let the player decide what to verify up front, what expectation to set, and when to key the walkie.
- **Store Pickup & Curbside Friction:** The Host is often expected to field online-order and curbside questions while still greeting incoming door traffic. Order status (`Processing` vs. `Ready`), selected store location (`#0412` vs. `#0189`), and counter backlogs beside the ~12 `Tech Bench` waiting chairs create honest triage moments.
- **The "Just Looking" Brush-Off:** Shoppers regularly wave off the front-door greeting with "just looking" and then walk straight up to a floor advisor two minutes later. Management may still fault the Host for not qualifying traffic or pushing a `Better Buy Card` flyer.
- **Flyer & Card Pitch Awkwardness:** Promotional flyers can be politely declined, taken out of pity, or handed right back. Keep this grounded as everyday social friction rather than an arcade combo meter.
- **Skeleton-Crew Staffing & Radio Reality:** Thin floor coverage (6 to 7 advisors covering a building meant for 12 to 24, plus 2 overworked techs at `Tech Bench`) makes the same shopper question smooth on one shift and painful on another. Coworker goodwill and honest expectations matter when radio replies lag.
- **Overqualified Behind the Podium:** As a former `Tech Bench` Field Tech, the protagonist immediately recognizes swollen batteries, port mismatches, wattage traps, and browser scareware popups, yet store policy chains them to the front stand instead of letting them fix things directly.
- **The Rigged Sales-Per-Hour Metric:** Management tracks `Sales/Hr` even though a Host planted at the front doors cannot ring registers. Use this as structural retail absurdity and management pressure, never as a score the player can min-max by greeting harder.
- **Seasonal Traffic Without Front-Door Queues:** Rising October-to-November traffic increases pace and competing demands, but shoppers never form a queue at the front entrance doors (if the Host is busy or away from the stand, shoppers walk straight into the store ungreeted) and never turn into cartoon "boss" antagonists.

## Writing & Dialogue Tree Guidelines

1. **Natural Spoken Voice:** Write all `dialogue_tree` exchanges in grounded, conversational first-person speech with real contractions (`I'm`, `don't`, `can't`, `they'll`). Avoid stiff, formal prose or third-person stage narration inside spoken reply lines (`route_reply`, `correct_reply`, `wrong_reply`).
2. **Compact 1280x720 Layout Fit:** Keep `node.line` either empty (`""`) when the preceding speech already frames the beat, or a concise one-line parenthetical cue so the `DialogueBox` and 3 choice buttons (`label <= 68` chars) fit cleanly on Desktop and Mobile Landscape screens.
3. **Meaningful Micro-Choices:** Let the player ask one sharp diagnostic follow-up (checking order status, matching ports/wattage, verifying battery safety, or reading a lease/store detail), set a realistic expectation, or make an immediate handoff.
4. **Persistent Memory Across Shifts:** Track trust and outcomes (`customer_relationships`) so returning regulars on subsequent shifts remember whether your advice saved their evening or wasted their trip.
5. **Strict Legal & Punctuation Hygiene:** Never reproduce community usernames or verbatim anecdotes, never use real-world trademarks (parody brands only per [`PROJECT_BIBLE.md`](../PROJECT_BIBLE.md)), and maintain zero em-dashes or en-dashes anywhere in narrative data or docs.
