# Standalone Android APK

The Android APK CI workflow follows the Crucible-of-Ruin Android CI pattern:
Lua syntax/smoke checks, cached debug signing key, APK checksum, artifact upload
and failure diagnostics. Unlike Crucible's Kotlin app, MeteorClad embeds the Lua
game and fonts directly in the official LÖVE Android runtime.

- Runtime: love-android 11.5a, pinned commit 55feb38fa144f4734c26742389f279fb07d955c0.
- Toolchain: JDK 17, Android SDK 34, NDK 25.2.9519653.
- Package ID: org.skalagrimmo.meteorclad.
- Landscape orientation, embedded no-record debug flavor.
- ARMv7 and ARM64 libraries. Upstream declares minSdk 16; actual device
  compatibility must be verified.
- APK and SHA-256 checksum are in the meteorclad-debug-apk Actions artifact.
- No separate LÖVE application is required.
- Debug signing only. The cache can expire or be evicted, so stable updates
  are not guaranteed indefinitely; production release signing is separate.

Open the successful Android APK CI run, download its artifact ZIP, extract it,
and install MeteorClad-debug.apk. The SHA-256 can be checked in Termux:

    sha256sum -c apk-sha256.txt

Install and test on J710FN and other target devices before merging.

## v1.0 build baseline

The version comes from version.lua. CI records the source commit/run ID in build-info.txt, validates the APK version, and retains the APK artifact for 30 days. Debug signing remains unchanged. The build is intended for direct installation and testing, not Play Store distribution.
