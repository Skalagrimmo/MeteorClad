# B2 — v1.1.0-beta2: normal-run performance measurement

B1 device observations: run A ended on W5 (41.4 FPS); sustain/Halo run B reached W11.
Run B W5 had mean 20.5 FPS, P95 dt bucket 93 ms, then recovered to 38.7 FPS at W6.
User confirmed slowdown over time. These observations do not yet identify a CPU, GPU,
allocation/GC, audio, thermal, or other device bottleneck.

No combat, economy, spawn, visual quality, audio or control parameters changed.
B2 adds normal-play profiling alongside all B1 HP, damage, economy and gear fields.
Copy the usual report from pause, death or main menu. Format is BALANCE B2 schema=2.
Old local B1 text remains readable until replaced by a new report.

Per wave:
- Existing FPS and P95 dt bucket remain based on all valid gameplay ticks. New maximum
  frame time and counts of frames exceeding 1/30 s, 50 ms and 100 ms (nested thresholds).
- Detailed samples on the first and every eighth active frame thereafter
  (frames 1, 9, 17, ...). Update and draw samples are paired when a normal draw follows
  the update; update samples ending in a modal, death or wave checkpoint are discarded
  to avoid timing the transition/file write. No pause/menu/benchmark samples.
- CPU elapsed wall-time average/peak in milliseconds for update (game, FX update,
  audio update separately), total draw and draw submission of background, enemies,
  player, world FX, projectiles, loot, HUD. Audio triggered inside gameplay is counted
  in game time, not audio-update time. Total draw also includes viewport, other overlays
  and touch controls. Measurements include possible driver stalls, not isolated GPU
  execution, vsync/present, CPU utilization or a physical device temperature.
- Lua heap first/last/peak (collectgarbage count, MiB), LÖVE reported tracked texture
  allocation first/last/peak (MiB), drawcalls, automatically batched draws, canvas
  switches (average/peak), subject to getStats availability. These are NOT Android
  process RSS, total VRAM or device memory. Missing stats print "-" rather than zero.
- Sampled live-object peaks: enemies, projectiles, XP orbs, particles, and rings;
  short spikes between samples may be missed. Header includes drawable dimensions
  when available. No unique device IDs or network telemetry.

Memory and timing aggregates are bounded per wave and limited to the B1 retention
of 64 waves. No forced garbage collection, GPU readback/flush, per-frame file writes,
or gameplay RNG consumption. Sampling itself has small overhead. Real-device
validation is required; headless regression uses mocked timing/graphics API.

## Next measurement
Play a normal run at Standard, preferably using automatic weapons, and copy the
report. If possible run another at Low with unchanged audio on the same device.
Compare similar waves and builds; note when slowdown is noticeable. The profiler
can distinguish high simulation/submission timings from frame stalls not explained
by those timings, but does not directly measure GPU time or thermal throttling.
Optimize the actual measured hotspot before changing balance or visual quality.
