# ForceProMotion

[![Build ForceProMotion](https://github.com/FaultyFaulty-glitch/ForceProMotion/actions/workflows/build.yml/badge.svg)](https://github.com/FaultyFaulty-glitch/ForceProMotion/actions/workflows/build.yml)
[![Latest Release](https://img.shields.io/github/v/release/FaultyFaulty-glitch/ForceProMotion?color=blue&logo=github)](https://github.com/FaultyFaulty-glitch/ForceProMotion/releases/latest)
![iOS](https://img.shields.io/badge/iOS-15.0%2B-black?logo=apple)

ForceProMotion is an ARM64 dylib (or tweak that we can say) that tries to force **120 FPS** in apps that set their frame rate through `CADisplayLink`. You can enable it for individual apps in LiveContainer.

# Tests
**Tested with Geometry Dash 2.2091** on the 11-inch iPad Pro (2nd generation, 2020) using LiveContainer 3.8.16. The game launched and ran at a reported 120 FPS with the tweak enabled.
| App | Before | After | Status |
| --- | --- | --- | --- |
| Geometry Dash | 60FPS | 120FPS | 🟢 Working |
| Roblox | 60FPS | 60FPS | 🔴 Not Working |
| Minecraft Education | 60FPS | 60FPS | 🔴 Not Working |
| Minecraft | 60FPS | — | 🟠 Possibly not working* |
| Other Apps | — | — | Untested |

*Minecraft Education and Minecraft both use the same underlying engine, however Minecraft Education did not expose a FPS slider nor did it work with ForceProMotion. Minecraft will be tested once I get a copy of it on iOS.

## Install with LiveContainer
You'll need a ProMotion-capable device with a 120 Hz display, **iOS or iPadOS 15 or later**, and a **working** LiveContainer setup. Launch your app once without the tweak so you have a baseline for comparison.

1. Go to releases and download the .dylib file onto your iOS device.
2. In LiveContainer, open **Tweaks**, press the + button, create a folder named `ForceProMotion`, and then go into it, then press the + button again and add the **.dylib** into it.
3. Long-press the app in LiveContainer and open **Settings → Tweak Folder**. Select **ForceProMotion**.
4. Fully close the app and relaunch it through LiveContainer.

**To disable it**, clear the app's tweak folder selection or restore its previous folder, then relaunch the app.

## How it works
When the .dylib loads, it intercepts two `CADisplayLink` setters in the app's process. Whenever the app calls either setter, the tweak substitutes the following values.

| Setter | Requested value |
| --- | --- |
| `preferredFramesPerSecond` | 120 FPS |
| `preferredFrameRateRange` | Minimum, maximum and preferred all set to 120 FPS |

The system still controls the display's refresh rate. An app that uses a different rendering loop, never calls these setters, or has its own FPS cap may see no change.

## Troubleshooting
- **Still seeing 60 FPS?** Check that the app has the correct tweak folder selected. Turn off Low Power Mode and check **Settings → Accessibility → Motion → Limit Frame Rate**. Use the app's FPS counter if available.
- **App runs too fast?** Disable the tweak for that app and relaunch. Some games tie their simulation speed to FPS.
- **App crashes?** Disable the tweak for the app and relaunch as well. Unfortunately some apps tend to misbehave with .dylib files.

## Build from source
**From Windows or Linux**, fork the repository, enable GitHub Actions in your fork, then select **Actions → Build ForceProMotion → Run workflow**. The [workflow](.github/workflows/build.yml) compiles the dylib on a macOS runner and uploads it as an artifact.

**On macOS**, with Xcode and the iOS SDK installed, clone this repo, then run this from the repository root.

```sh
xcrun --sdk iphoneos clang \
  -arch arm64 \
  -miphoneos-version-min=15.0 \
  -dynamiclib \
  -fobjc-arc \
  -framework Foundation \
  -framework UIKit \
  -framework QuartzCore \
  -install_name @rpath/ForceProMotion.dylib \
  ForceProMotion.m \
  -o ForceProMotion.dylib
```

The output is `ForceProMotion.dylib`. See [ForceProMotion.m](ForceProMotion.m) for the implementation.
