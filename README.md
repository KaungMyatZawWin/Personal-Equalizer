# Personal Equalizer

Adjust bass, treble, and deep bass with a native SwiftUI app for Mac and iPhone.

- **[Mac](#install-on-mac)** processes system audio from other apps through your default stereo output.
- **[iPhone](#install-on-iphone)** plays audio files you open from Files. The equalizer only affects playback inside this app. It cannot change audio from Spotify, Apple Music, YouTube, or other apps.

## Features

| Control | Range | What it does |
| --- | --- | --- |
| Bass Boost | 0 to +18 dB | Boosts the low end with a shelf at 150 Hz |
| Treble Boost | 0 to +12 dB | Boosts high frequencies with a shelf at 4.5 kHz |
| Woofer | 0 to +12 dB | Adds a focused boost at 60 Hz. Switch it off without losing the slider setting |

Both apps remember your settings and adjust in 0.5 dB steps. An automatic peak limiter reduces gain when boosted audio approaches clipping. Bass Boost and Woofer overlap, so raising both can make the limiter reduce the overall volume.

Drag a dial up or right to increase the boost. Double-click on Mac or double-tap on iPhone to reset a dial to zero. Use the main switch to compare the sound with and without EQ.

## Get the source

Both versions build from the same repository. Install Xcode on your Mac and open it once to finish setup. In Terminal, run the following commands.

```sh
git clone https://github.com/KaungMyatZawWin/Personal-Equalizer.git
cd Personal-Equalizer
```

If you already have a local copy, open Terminal in the repository folder and skip the clone.

## Install on Mac

Requires macOS 14.2 or later and a stereo output device.

1. From the repository folder, run `./build.sh`. The script builds and locally signs `Equalizer.app` in that folder.
2. In Finder, move `Equalizer.app` to **Applications** and open it. To try it directly from the repository, run `open Equalizer.app`.
3. Turn on the main switch and allow system audio recording when macOS asks. Equalizer processes audio locally without saving or uploading it.
4. Play audio in another app and adjust the dials. Keep the Equalizer window open while listening.

**If you hear no change**, check **System Settings → Privacy & Security → Screen & System Audio Recording** and allow Equalizer to access system audio. Quit and reopen the app, then turn it on again. See [Apple’s audio permission guide](https://support.apple.com/guide/mac-help/control-access-screen-system-audio-recording-mchld6aa7d23/mac).

**If you switch speakers or headphones**, the app turns off when it detects an output or sample rate change. Select a stereo output in **System Settings → Sound** and turn Equalizer back on.

## Install on iPhone

Requires an iPhone running iOS 17 or later, a Mac with a version of Xcode that supports your iPhone’s iOS version, and an Apple Account for signing.

1. From the repository folder, run `open EqualizerPhone.xcodeproj`.
2. Connect your unlocked iPhone to your Mac. Trust the computer if prompted.
3. In Xcode settings, add your Apple Account. Select the **EqualizerPhone** project in the navigator, then the **EqualizerPhone** target.
4. Under **Signing & Capabilities**, enable **Automatically manage signing** and replace the existing team with your own team or **Personal Team**. If Xcode says the bundle identifier is unavailable, change it to a unique value such as `com.yourname.PersonalEqualizer`.
5. Select the **EqualizerPhone** scheme and your iPhone as the run destination. If prompted, enable [Developer Mode](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device/) under **Settings → Privacy & Security** on your iPhone and follow the restart and confirmation prompts.
6. Choose **Product → Run** (⌘R) to build, sign, install, and launch the app. For pairing or signing help, see [Apple’s guide to running apps on a device](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices).

Tap **Open audio** and choose a playable mono or stereo file, such as an MP3, WAV, or M4A. Playback starts automatically. You can pause, resume, seek, and keep listening in the background.
