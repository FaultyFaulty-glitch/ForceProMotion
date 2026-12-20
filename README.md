# ForceProMotion

[![Build ForceProMotion](https://github.com/FaultyFaulty-glitch/ForceProMotion/actions/workflows/build.yml/badge.svg)](https://github.com/FaultyFaulty-glitch/ForceProMotion/actions/workflows/build.yml)

ForceProMotion is an ARM64 dylib that requests **120 FPS** in apps that set their frame rate through `CADisplayLink`. You can enable it for individual apps in LiveContainer.

**Tested with Geometry Dash 2.2091** on the 11-inch iPad Pro (2nd generation, 2020) using LiveContainer 3.8.16. The game launched and ran at a reported 120 FPS with the tweak enabled.

## Install with LiveContainer

You'll need a ProMotion device with a 120 Hz display, iOS or iPadOS 15 or later, and a working LiveContainer setup. Launch your app once without the tweak so you have a baseline for comparison.

1. Sign in to GitHub and open [Build ForceProMotion](https://github.com/FaultyFaulty-glitch/ForceProMotion/actions/workflows/build.yml).
2. Open a successful run and download **ForceProMotion** under **Artifacts**.
3. Extract the ZIP. If you're on a computer, transfer `ForceProMotion.dylib` to your device.
4. In LiveContainer, open **Tweaks**, create a folder named `ForceProMotion`, and import the **.dylib** into it.
5. Long-press the app in LiveContainer and open **Settings → Tweak Folder**. Select **ForceProMotion**.
6. Fully close the app and relaunch it through LiveContainer.

**To disable it**, clear the app's tweak folder selection or restore its previous folder, then relaunch the app.

## How it works

When the dylib loads, it intercepts two `CADisplayLink` setters in the app's process. Whenever the app calls either setter, the tweak substitutes the following values.

| Setter | Requested value |
| --- | --- |
| `preferredFramesPerSecond` | 120 FPS |
| `preferredFrameRateRange` | Minimum, maximum and preferred all set to 120 FPS |

The system still controls the display's refresh rate. An app that uses a different rendering loop, never calls these setters, or has its own FPS cap may see no change. A 60 Hz display can't show 120 distinct frames per second.

## Troubleshooting

- **Still seeing 60 FPS?** Check that the app has the correct tweak folder selected. Turn off Low Power Mode and check **Settings → Accessibility → Motion → Limit Frame Rate**. Use the app's FPS counter if available.
- **App crashes or runs too fast?** Disable the tweak for that app and relaunch. Some games tie their simulation speed to frame timing.
- **No artifact available?** Try a newer successful run, or build your own copy below.

## Build from source

**From Windows or Linux**, fork the repository, enable GitHub Actions in your fork, then select **Actions → Build ForceProMotion → Run workflow**. The [workflow](.github/workflows/build.yml) compiles the dylib on a macOS runner and uploads it as an artifact.

**On macOS**, with Xcode and the iOS SDK installed, run this from the repository root.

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
