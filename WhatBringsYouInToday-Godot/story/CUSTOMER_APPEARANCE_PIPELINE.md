# Procedural Customer Appearance Pipeline (`CustomerDNA`)

## Live Production Status

The raw experimental starter sheets in `assets/podium/customers/modular/` have been cleaned, de-cabled, chroma-keyed, and anchor-locked onto a shared **`220 x 310` transparent canvas** and wired into the live runtime generator in `scripts/customer_dna.gd` (`CustomerDNA`).

- **6 Bespoke Recurring / Signature Shoppers:** Shoppers whose full-body `sprite` uses one of the 6 hand-crafted character sprites (`confused_husband`, `impatient_shopper`, `business_traveler`, `basement_dad`, `panicked_aunt`, `frustrated_pickup_regular`) display that exact full-body sprite at the podium paired with its matching `512x640` JRPG dialogue portrait in `assets/portraits/`.
- **Procedural Everyday Shoppers (`"use_procedural_dna": true`):** Generic and everyday shoppers in `data/customers.json` (including `charger_before_class`, `wrong_store_toaster`, `tv_mount_question`, and daily floor traffic) set `"portrait": ""` and `"use_procedural_dna": true`. `CustomerDNA` composites a unique `220 x 310` full-body shopper for the podium, derives a matching zoomed head-and-shoulders procedural portrait for `DialogueBox`, and preserves outfit/palette continuity on the top-down walkable floor.

## Runtime Contract (`scripts/customer_dna.gd`)

1. **Orthogonal Random Streams (`PROJECT_BIBLE.md` §3.1):**
   - `behavior_seed` (derived from shift/scenario state) and `appearance_seed` (derived from a stable customer-instance key) run on completely independent RNG streams.
   - Visual presentation (body silhouette, skin-tone ramp, hair texture/style, outfit, eyewear/headwear) NEVER weights or restricts customer behavior, patience, department need, or trust outcomes.
2. **Deterministic Instance Caching Across Modes:**
   - Each spawned shopper instance generates one `CustomerDNA` dictionary and caches its composited podium texture, head-and-shoulders portrait crop, and floor tint/rig metadata on the customer instance.
   - Stepping away from the Host Podium (`FLOOR` mode) or triggering a returning regular visit preserves the exact cached `CustomerDNA` look with zero rerolling or body-vs-portrait mismatch.
3. **Composable `CustomerDNA` Fields:**
   - Body base & silhouette anchor (`220 x 310` shared foot/shoulder/head lock)
   - Balanced skin-tone ramp (full metropolitan spectrum)
   - Face & mood expression overlay
   - Hair style, texture, and palette ramp
   - Top, bottoms, and optional outer layer
   - Compatible headwear, eyewear, or held retail prop (`visual-fit` anchor tags only, never personality or gender-locked stereotypes)

## Asset Acceptance Checklist (For Future Modular Additions)

Before adding new layer PNGs under `assets/podium/customers/modular/`:

1. **Exact Canvas & Anchor Lock:** Every layer PNG must use the native `220 x 310` RGBA canvas (`nearest` pixel filter) aligned to the shared foot baseline (`y = 310` local / `CUST_PODIUM_FEET_Y`), shoulder line, and head origin.
2. **Clean Alpha & Prop Neutrality:** True `alpha = 0` background with zero halo spill, stray atlas cells, baked-in held cables on base bodies, watermarks, or real-world brand logos.
3. **Cross-View Verification:** Composite test samples across multiple silhouettes and skin-tone ramps, verifying both the full-body `220 x 310` podium render and the zoomed head-and-shoulders `DialogueBox` portrait crop before shipping.
