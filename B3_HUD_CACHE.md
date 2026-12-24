# B3 — v1.1.0-beta3: cache the gameplay HUD

B2 real-device run on J710, Standard, 568x320 drawable, music 70 / SFX 80:
27 completed waves, death W28, ~439.8 s active, ~40.1 FPS weighted by active time.
Across 2215 detailed samples, mean draw 20.38 ms, UI 12.00 ms (58.9%),
game update 0.41 ms and enemy draw 1.42 ms. W28 UI was 11.47 ms,
draw 21.66 ms, 60 sampled peak enemies. W17 temporarily dropped to
20.3 FPS; multiple subsystems slowed, so that spike is not attributed to
any one process or to thermal throttling without more evidence.

## Change
- One transparent logical 800x120 canvas for the unchanged upper HUD panels,
  weapon cards, icons, static labels and rank badges. Bake at first use
  and only rebake on a weapon-rank/loadout change. The same canvas is reused.
  RGBA8 at this logical size is ~375 KiB before implementation overhead.
  Canvas is composited premultiplied, with the viewport transform/scissor
  restored after painting; linear filtering may slightly change pixel edges.
- Nine fixed Text slots (eight live labels + countdown) share the exact old
  font-selection, alignment, wrap and vertical-centering calculations.
  Only changed values/layouts regenerate glyph vertices. Color and bars
  (HP, XP, both cooldowns) still draw every frame, with no gameplay delay.
  If Canvas or Text is unavailable, fall back to the same immediate primitives
  and print/printf respectively. Canvas and Text fallbacks are independent.
- Retain the existing B2 per-wave profiling and combat report. New
  hudCacheSamples(canvas/text/total) at the end of the object line confirms
  whether the optimized paths were actually used on the sampled HUD frames.
  A fallback is counted as 0 for that path, not a claimed cache hit.
- No changes to the benchmark's legacy HUD, modal menus, balance, logic,
  weapon effects, music, control mappings or graphics quality settings.

## Verification
Headless smoke test verifies first-load and unchanged-frame reuse, live text
and cooldown-bar changes, rank changes and reset to starter gear, viewport
state and premultiplied blend, both independent fallbacks and report fields.
In the steady fully-equipped fixture the cached path uses one canvas draw,
eight text draws, twelve bar primitive calls, and zero immediate printf or
text layout refreshes. This counts mocked drawing calls, not measured FPS or
GPU performance; driver costs and canvas filtering require phone validation.

## Repeat on device
Use the same Standard and audio settings. Compare ui average/peak, draw
average/peak, frame time and FPS at similar waves; verify cache samples
are all active. Confirm that HUD text is legible, gear ranks update, the
countdown is visible, and HP/cooldown indicators remain responsive.
Next optimize enemy sprite submission only after measuring the HUD change.
