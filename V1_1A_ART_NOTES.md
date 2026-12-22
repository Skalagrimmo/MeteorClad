# v1.1.0-alpha1 — Astral art pass

First implementation of V1.1A from METEORCLAD_VISUAL_MUSIC_BALANCE_BIBLE.md.

- Original procedurally drawn, raster-cached 512×128 RGBA atlas: Astral Carrier, Carcass Drone, Rift Jackal, Cathedral Hulk, Psychoid Oracle. No external artwork or assets required.
- Cached 800×600 Cathedral Flesh Nexus floor; low mode retains the sprite atlas and uses a flat background.
- Player facing and enemy orientation are render-only. Player dash/invulnerability and enemy hit feedback are retained. No changes to statistics, AI, collision, wave progression, rewards, upgrades, shop or control.
- The benchmark and >96 enemy path retain the previous circle renderer; if atlas allocation fails, the circle fallback is used.
- Texture payload estimate (RGBA8 without mipmaps): 0.25 MiB atlas + 1.83 MiB arena, excluding driver overhead. Neither is generated per frame.
- Lua source, mock graphics smoke test and standard game smoke tests are checked in. No real GPU smoke or on-device FPS has been measured locally: test Android on J710FN before claiming the art pass meets performance targets.
- This is the first stylized procedural art iteration, not the final illustrated sprite pack. Further detail, VFX, menus and soundtrack remain future stages.

## Manual APK test

1. Start a run in Standard; inspect the arena and hero at actual phone size.
2. Play through waves 1–5; identify each caste by shape and color, verify enemy hit and dash indicators, HP bars, rewards and shop.
3. Check Low in settings, restart the app, confirm persistence and sprites remain readable.
4. Compare FPS/P95 on the same device with v1.0 in real play; benchmark separately (legacy rendering intentionally retained).
5. If visual issues occur, report graphics mode, wave and screenshots, and whether the problem affects interaction or appearance.
