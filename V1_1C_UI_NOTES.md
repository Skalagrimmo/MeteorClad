# v1.1.0-alpha3 — Astral Exchange interface

The third visual pass applies a consistent dark, cyan/violet/gold astral theme to the menu, settings, HUD, touch buttons, reward, shop, level-up, pause and game-over screens.

- All original logical controls and hit rectangles are unchanged. No change to Game, Shop, rewards, stats, weapon behavior or touch rules.
- Shop/reward cards have original procedural icons, rank transitions, rarity labels, descriptions and actual prices. Sold, full HP and insufficient-shard states are distinct. A depleted pool displays missing offers. Desktop shortcuts are shown on desktop, not on mobile.
- HUD separates HP/XP, wave/score/damage, shards/ability cooldowns, and four equipped module slots; low HP uses a clear warm color. The benchmark retains its legacy HUD.
- Noto Sans fonts are cached at launch. Bounded text boxes wrap and fit to available space; no per-frame font allocations, new images or shaders. Small glyphs and decorations are procedural.
- UI smoke exercises all screens, the longest upgrade names, shop availability states, mock text bounds, menu hit boundaries and font allocation. Existing five tests remain. Actual font rendering, touch ergonomics and FPS on the J710FN still require a real-device check.

## Manual check
1. Open settings and toggle graphics; restart to check persistence.
2. During play verify HP/XP, wave, shards, cooldowns and weapon ranks. Test every touch control and pause/resume.
3. Inspect rewards, shop and level-up, checking full HP, unaffordable and sold cards, reroll, and next wave. With all weapons or relics at max rank, verify empty offer slots.
4. Compare HUD/controls on mobile and desktop; test game over and restart.
