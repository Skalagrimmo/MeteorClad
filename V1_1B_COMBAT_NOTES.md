# v1.1.0-alpha2 — Astral combat feedback

Second visual-only pass; builds on v1.1.0-alpha1.

- Meteor Edge: visible energy crescent along actual attack arc and range.
- Phase Dash: short cool trail and fading phase rings; Halo Burst: expanding ritual rosette.
- Orbit Needler / Nebula Bloom / Singularity Fang: identifiable orbital nodes when equipped; rank dots on Standard.
- Enemy shots: warm-pink diamond with a bright core. Needler: cyan directional needle; Bloom: cyan-edged violet petal; False Eye: gold eye; reflected shot: cyan-gold diamond. Bloom impact explicitly marks its real radius. XP: green crystalline seeds.
- Pocket Eclipse and Singularity Fang show their existing 140/85-unit zones. Death, damage, collection, deflection and impacts emit cosmetic pulses and sparks.
- Render order preserves hostile projectile readability: particles between enemies and projectile draw; UI remains above the arena.
- New 256×32 cached premultiplied combat atlas (about 32 KiB RGBA8) and reusable SpriteBatches for shots, loot and sparks. 128 particles / 12 pulse rings Standard, 32 / 4 Low. Slots recycled, no gameplay RNG. Allocation failures restore existing shot/loot drawing; no new shaders.
- No changes to simulation, weapon damage, cooldowns, hitboxes, XP, waves, rewards, prices or input. Reflection style flag is render-only. Legacy benchmark draw paths bypass the new effects.
- Local syntax check and 5 headless tests passed, including caps, fallback, benchmark bypass, RNG isolation and exact reflected/Bloom damage-area regression. Actual LÖVE GPU rendering and FPS must be verified on device.

## Android manual check
1. Use Meteor Edge and Halo Burst near enemies: attack area is readable; hit response still works.
2. Dash repeatedly; make sure the bright trail is short and does not hide enemy bullets.
3. In wave 2+, compare hostile and reflected shots; try all three automatic weapon modules and XP pickup.
4. Repeat in Low mode. Compare frame time with alpha1 in normal waves; traditional stress benchmark is intentionally not measuring the new art path.
