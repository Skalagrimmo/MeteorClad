# v1.1.0-alpha4 — Original astral audio

Original deterministic synthesis, not a recording, cover, transcription, sampled melody or arrangement of another song. The broad musical direction is melodic Goa/psytrance: D Dorian, 144 BPM, trance-like pulses, luminous ascending original motifs and ritual atmosphere.

## Assets
- ambient.ogg — 16 bars (~26.67 s), quiet additive pads and bell-like plucks.
- battle.ogg — 32 bars (~53.33 s), four-on-the-floor kick, gated rolling bass, percussion, evolving chords and broken-chord arpeggios.
- ascend.ogg — matching 32-bar original melodic/countermelodic stem, introduced from wave 4, stronger from 8.
- 19 original short mono SFX (WAV): Edge, Dash, Halo, reflection, Needler, Bloom launch/impact, Fang, Eye, hostile shots, impact, damage, death, XP pickup, purchase, selection, rejection, reward and game over.
- Stereo music: 32 kHz Ogg Vorbis, static SFX: 22.05 kHz PCM16. Generated locally ~1.3 MB in total. Track durations and encoded peaks checked; no clipping measured in the encoded individual tracks. Gain budget limits active SFX and leaves music headroom.

## Runtime
`audio.lua`: at most three streamed sources during brief menu crossfade, two during combat. The two equal-length combat stems start/resume sequentially in one update; no sample-accurate synchronization or on-device drift measurement yet. Intermissions reduce rhythm volume and remove upper melody, preserving musical position. Static SFX sources are loaded once, cloned into a bounded voice pool; max 10 simultaneous voices, per-cue throttling and priority, gain sum limited. No gameplay RNG or procedural synthesis in active play. Focus loss, explicit pause and legacy benchmark suspend music and stop voices. Audio absence/allocation failure is nonfatal. Separate music and SFX volume settings (0–100% in 10% steps) persist in audio-settings.txt.

## Build
From repo root, with Python 3, NumPy and ffmpeg/libvorbis installed:
```sh
python3 tools/synth_audio.py --out audio
```
Generated audio/ is not versioned; both CI workflows generate it and include it in .love/APK. Run the command before launching the raw source tree if you want sound. Composition and synthesis are in the repository and need no internet or licensed samples while playing. Outputs are reproducible in the same toolchain; encoding bytes may differ by ffmpeg/NumPy version.

## Test
Seven headless smoke tests, including mocked streaming, volume settings, focus, benchmark, source limits, asset absence; syntax checks passed locally. Actual playback quality, subjective musical character, volume balance, stem phase, pause/focus behavior and frame time remain to be checked on the J710FN. No weapon, enemy, drop, price, input or progression parameter changed.
