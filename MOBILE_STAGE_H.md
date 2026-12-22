# Stage H — Mobile Foundation (v0.7 development)

## Controls
- Left joystick: analog movement.
- Attack: tap/release to attack nearest enemy, drag then release to aim.
- Dash: move direction or last direction when stationary.
- Whirlwind: tap.
- Pause: II; tap Continue to resume. Losing focus pauses mobile gameplay.
- Upgrade cards: tap; game-over: tap Play again.
- TEST: Android benchmark panel, unchanged logical coordinates.
- PC: WASD/arrows, mouse buttons, Space, F6/F7/F8, R, Esc (pause).

## Build and test
Use LÖVE 11.5 for the first compatibility pass. From the repository root in Termux:
```sh
pkg install zip
zip -r "$HOME/MeteorClad-stage-h.love" ./*.lua fonts
termux-setup-storage
cp "$HOME/MeteorClad-stage-h.love" "$HOME/storage/downloads/"
```
Open the .love archive with the Android LÖVE app; choose landscape orientation.
A standalone APK is not part of this increment.

## Acceptance checklist (not yet device-tested)
- PC keyboard, mouse, resizing, F6/F7/F8.
- Android movement and simultaneous attack/dash/whirl.
- Attack aiming, nearest target, and projectile deflection.
- Tap upgrade and restart; pause/resume and app switching.
- TEST launch, six scenarios, results buttons.
- 4:3 and 16:9/20:9 screens; letterboxing preserves 800x600 gameplay.
- Frame timing on actual low-end hardware.
