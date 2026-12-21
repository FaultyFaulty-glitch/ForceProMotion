# ForceProMotion

[![Build ForceProMotion](https://github.com/FaultyFaulty-glitch/ForceProMotion/actions/workflows/build.yml/badge.svg)](https://github.com/FaultyFaulty-glitch/ForceProMotion/actions/workflows/build.yml)
[![Latest Release](https://img.shields.io/github/v/release/FaultyFaulty-glitch/ForceProMotion?color=blue&logo=github)](https://github.com/FaultyFaulty-glitch/ForceProMotion/releases/latest)
![iOS](https://img.shields.io/badge/iOS-15.0%2B-black?logo=apple)

ForceProMotion is an ARM64 dylib (or tweak that we can say) that tries to force **120 FPS** in apps that set their frame rate through `CADisplayLink`. You can enable it for individual apps in LiveContainer.
It also supports forcing it on legacy frame rate implementations, so it should work on older apps as well.

# Tests
**Tested on the 11-inch iPad Pro (2nd generation, 2020)** using LiveContainer 3.8.16.
| App | Before | After | Status |
| --- | --- | --- | --- |
| Geometry Dash | 60FPS | 120FPS | 🟢 Working |
| Minecraft | 60 FPS | 120 FPS | 🟢 Working |
| Minecraft Education | 60 FPS | 60 FPS** | 🟠 Possibly not working* |
| Roblox | 60FPS | 60FPS | 🔴 Not Working |
| Other Apps | — | — | Untested |

\* Minecraft Education has yet to be retested with the new legacy frame rate force implementation. Its status may change following further testing

\** Minecraft Education does not expose a frame rate slider, so we couldn't determine whether it was internally capped at 60 FPS or set to unlimited

## Install with LiveContainer
You'll need a ProMotion-capable device with a 120 Hz display, **iOS or iPadOS 15 or later**, and a **working** LiveContainer setup. Launch your app once without the tweak so you have a baseline for comparison.

1. Go to releases and download the .dylib file onto your iOS device.
2. In LiveContainer, open **Tweaks**, press the + button, create a folder named `ForceProMotion`, and then go into it, then press the + button again and add the **.dylib** into it.
3. Long-press the app in LiveContainer and open **Settings → Tweak Folder**. Select **ForceProMotion**.
4. Fully close the app and relaunch it through LiveContainer.

**To disable it**, clear the app's tweak folder selection or restore its previous folder, then relaunch the app.

## How it works

ForceProMotion requests 120 Hz on `CADisplayLink` when an app registers a link with a run loop or changes its frame rate. This also covers older apps that use a frame interval.

| App call | What ForceProMotion does |
| --- | --- |
| `setPreferredFramesPerSecond:` | Requests 120 FPS |
| `setPreferredFrameRateRange:` | Sets minimum, maximum and preferred to 120 Hz |
| `setFrameInterval:` | Sets the interval to one refresh and requests 120 Hz |
| `addToRunLoop:forMode:` | Preserves the run loop and mode, then requests 120 Hz |

iOS controls the actual refresh rate. A game can also limit how often it renders a new frame.

### Checking the callback rate

Filter the device console for `[ForceProMotion]`. The startup line shows which hooks installed. For links created with `displayLinkWithTarget:selector:`, the tweak counts callbacks on the original link and forwards them to the app. It supports void methods with zero arguments or one object argument. Other signatures and dynamically forwarded methods keep their original dispatch without measurement.

Each measured link logs its target, selector and average callbacks per second after five seconds of activity. A gap longer than half a second starts a new sample. No extra display link is created.

For Minecraft Bedrock, set the slider to **Unlimited**, enter a world and look for `drawFrame`. Compare the logged rate with the in-game FPS counter. If the log shows about 120 callbacks/s while the game reports 60 FPS, the display link is firing at 120 Hz. The counter measures callback delivery only. It cannot tell how many distinct frames reached the screen.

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
