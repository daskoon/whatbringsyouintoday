# Cutscene Audio Backlog - Audio Agent Spec

See [`story/INTRODUCTION.md`](../../../story/INTRODUCTION.md) Section 3B for full scene timing and emotional direction, and register completed assets in [`data/audio_manifest.json`](../../../data/audio_manifest.json).

## New BGM Loops (`.ogg`)
- `bgm_prologue_fallout.ogg` - Sparse, understated 16-bit electric piano + soft muted bass (enters after Field Manager hangs up in Scene 0.1, carries through Scene 0.2). Grounded, not melodramatic.
- `bgm_interview_office.ogg` - Dry, polite corporate elevator-synth lo-fi (Scenes 0.3 & 1.4; hard-cuts on GM's Dale transfer reveal).

## New Ambience Loops (`.ogg`)
- `amb_roadside_traffic.ogg` - Distant suburban car pass-bys & soft overcast wind (Scene 0.1).
- `amb_engine_hiss.ogg` - Fading radiator steam hiss (Scene 0.1).

## New SFX (`.wav`)
- `sfx_hazard_blink.wav` - Rhythmic automotive turn-signal relay click (`~0.6s` pulse).
- `sfx_phone_dial.wav` - Cell keypad tap + two outgoing rings.
- `sfx_phone_pickup.wav` - Crisp call connect click.
- `sfx_phone_hangup.wav` - Short disconnect tone + clean drop to silence.
- `sfx_mouse_click.wav` - Dry laptop trackpad click (Scene 0.2).
- `sfx_email_ding.wav` - Soft corporate inbox chime (Scene 0.2).
- `sfx_paper_shuffle.wav` - Manila folder / printed schedule flip (Scenes 0.3, 1.4).
- `sfx_lights_relay.wav` - Retail ceiling fluorescent bank *THUNK-buzz* (Scene 2.1 Day 3 open).
- `sfx_door_unlock.wav` - Glass sliding-door deadbolt & power-on clunk (Scene 2.1).

## New Voice Blip Sets (place in `assets/audio/voices/`)
- `voice_field_mgr_0..3.wav` - Low, flat, brisk, phone-bandpass filtered (`300Hz-3kHz`).
- `voice_gm_0..3.wav` - Smooth, mid-high, polished corporate cadence.
