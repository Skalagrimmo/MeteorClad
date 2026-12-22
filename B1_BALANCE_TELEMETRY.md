# B1 — v1.1.0-beta1 (baseline measurement)

User confirmed alpha4 is smooth and visually satisfactory on J710FN. Music development is deferred; this stage adds local balance measurement. No damage, cooldown, enemy behavior, prices, spawn distribution, loot or upgrade parameters changed.

## Why measure first

Current spawn count = 4+2n and enemy HP multiplier = 1+0.15(n−1). The two factors grow simultaneously; enemy contact/projectile damage is unchanged. For normal random mixes, the expected starting HP pool grows strongly even without new mechanics. The following are mathematical estimates from current config and spawn weights, with per-enemy HP rounded down, not observed playthrough results.

| Wave | Enemies | HP multiplier | Expected aggregate enemy HP |
|---:|---:|---:|---:|
| 1 | 6 | ×1.00 | ≈240 |
| 2 | 8 | ×1.15 | ≈327 |
| 3 | 10 | ×1.30 | ≈585 |
| 5 | 14 | ×1.60 | ≈1011 |
| 10 | 24 | ×2.35 | ≈2528 |
| 15 | 34 | ×3.10 | ≈4757 |
| 20 | 44 | ×3.85 | ≈7638 |

From wave 3 the expected distribution is 60% grunt, 18% rusher, 12% shooter, 10% tank. Actual rolls vary.

## What the report records

- Wave number, fight and active sim duration, average FPS from active dt, and P95 dt bucket (1 ms or >120 ms). These are real-play estimates, not the controlled benchmark or isolated GPU time; pause, rewards and shop do not count.
- Start HP/max, clear HP/max (first observation of no remaining enemies), end HP/max after shop or death, level and actual incoming HP lost by cause.
- Actual positive healing from kills, upgrades, reward and shop independently; increases in max HP are visible in snapshots.
- Enemy spawn and kill counts by class. Weapon use count, per-enemy hit count (area damage may hit several enemies per use), effective damage capped at remaining HP, lethal hit count by source. Reflected projectiles are a distinct source.
- Shards before/after, kill earnings, wave bonus, reward gain, spending, successful purchases and rerolls; names/ranks of choices, HP/shard deltas, loadout and upgrade ranks.
- Version, graphics mode and audio settings at start. No device identifier, account, user location, network telemetry or gameplay RNG consumption.

The report stays on device in `balance-last.txt` (LÖVE save directory); successful wave completion, death and explicit abandonment are checkpoints. Pause/game-over/main menu offer **КОПІЮВАТИ ЗВІТ**. If the platform clipboard call fails, report still saves locally when possible. On mobile paste into chat after tapping the button. The latest report is retained across app restarts, and benchmark resets do not overwrite it with benchmark data. An OS-forced kill may lose the current uncheckpointed wave. The report retains the most recent 64 waves, up to 48 logged choice events per wave; omitted counts are explicit.

## Practical test sequence

1. Play one normal run on Standard, no predetermined optimization. Copy and send the report after death (or pause after wave 8–10).
2. Try two more runs with different goals: automatic distance modules, control/area damage, or melee/deflection and sustain. Keep device and graphics/audio mode constant.
3. Use data to decide the first numerical adjustment, one family at a time. Compare effective damage per use/second for acquired modules, actual healing versus incoming damage, time-to-clear and economy; avoid treating random offers or one short run as conclusive.
4. Initial hypotheses: HP/number growth can make late waves long; sustain stacking may overpower incoming damage; automatic modules may be too weak compared with manual boosts or too strong in group situations. Test rather than assume.
5. Seven original smoke tests and new headless test use real combat/economy paths; the B1 test verifies the RNG, effective/area/reflection/gravity damage, healing, purchases, death, fallback and clipboard contract. Actual phone data still needed; no balance conclusion yet.

`BALANCE_BASELINE.md` remains the original baseline protocol; this module automates its measurements rather than replacing historical settings.
