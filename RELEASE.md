## Overtone 0.9.1 for Apple silicon

Download **Overtone-0.9.1-macOS-arm64.zip** from the assets below. You need an Apple silicon Mac running macOS 14.2 or later.

Unzip the archive, move **Overtone.app** to Applications and open it. Choose **Preview** for a silent demo or **Start listening** to visualise your Mac’s audio. Allow system audio access when prompted. Audio stays on your Mac.

Press **1–6** to switch between Silk, Starfield, Kaleidoscope, Spectrum, Horizon and Eclipse. Press **F** for full screen. The colour controls let you choose a palette and adjust sensitivity and visual intensity independently.

This version combines bass changes, drum strikes and recent beat intervals. It can pick up repeating percussion over sustained bass. Some quiet or closely spaced beats may still be missed.

The app has a local ad hoc signature and no Apple notarization. macOS may block it. Read [Apple’s guidance](https://support.apple.com/en-us/102445) or build the app from source with `make run`.

To check the download, put the ZIP and its `.sha256` file in the same folder and run this command there.

```sh
shasum -a 256 -c Overtone-0.9.1-macOS-arm64.zip.sha256
```
