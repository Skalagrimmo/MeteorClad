# Stage J.1 — Astral Exchange (0.9-dev)
- Main menu, graphics settings (persistent minimal/standard), benchmark access,
  pause and game-over return to menu. New run resets all run data.
- Cached astral arena and procedural player/enemy silhouettes. Minimal mode
  uses original geometry; above 96 enemies the old batched path is restored
  where eligible. Benchmark scenes keep old rendering.
- Free wave reward remains, followed by a separate shop: three randomized
  item slots and a repair slot, multiple purchases, rank caps, sold state,
  reroll cost 5 then +3 each time, explicit next wave.
- Common/rare/anomaly pricing and weighted shop rolls. Fractured Core is
  a tradeoff relic: +35% base damage, -15 max HP (one rank).
- No persistent run saves or final sprite art yet. No locking/selling items.
- Lua tests cover shop transactions, rank exhaustion, existing progression.
  Physical device performance and balance still need verification.
