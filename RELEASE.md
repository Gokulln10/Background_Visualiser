## Overtone 0.11.0 for Apple silicon

Download **Overtone-0.11.0-macOS-arm64.zip** from the assets below. You need an Apple silicon Mac running macOS 14.2 or later.

Unzip the archive, move **Overtone.app** to Applications and open it. Choose **Preview** for a silent demo or **Start listening** to visualise your Mac’s audio. Allow system audio access when prompted. Audio stays on your Mac.

Press **8** to try **Abstract**. Bass expands a rotating knot, mids twist its folds and high notes illuminate the filaments and sparks.

Press **7** for **Resonance**. Beats send rings of colour out from a chrome face. Voices sweep light across its surface and higher notes brighten the streaks behind it.

Press **1–8** or use the arrow keys to switch scenes. Press **F** for full screen. The colour controls let you choose a palette and adjust sensitivity and visual intensity independently.

All eight scenes use the same bass, percussion and timing analysis. Some quiet or closely spaced beats may still be missed.

The app has a local ad hoc signature and no Apple notarization. macOS may block it. Read [Apple’s guidance](https://support.apple.com/en-us/102445) or build the app from source with `make run`.

To check the download, put the ZIP and its `.sha256` file in the same folder and run this command there.

```sh
shasum -a 256 -c Overtone-0.11.0-macOS-arm64.zip.sha256
```
