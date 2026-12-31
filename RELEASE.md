## Overtone 0.13.1 for Apple silicon

Download **Overtone-0.13.1-macOS-arm64.zip** from the assets below. You need an Apple silicon Mac running macOS 14.2 or later.

Unzip the archive, move **Overtone.app** to Applications and open it. Click the scene thumbnail to switch between **Ambient** and **Reactive**.

### What's new since 0.11.0

- **8 Ambient scenes** animate without audio access. Try Orbit, Slipstream, Lumen, Vortex, Silk, Abstract, Wildfire or Bloom. Press **Space** to pause or resume, and set animation speed from 25% to 200%.
- **16 Reactive scenes** now include Strata, Bloom, Wildfire, Riptide, Rotor, Gateway, Beacons and Delta. Choose **Preview** for a silent demo or **Start listening** to visualise your Mac’s audio. Audio stays on your Mac.
- **12 colour palettes** are available in both modes. Ambient scenes remember their colours separately from their reactive versions.

Press **O** to start Orbit without music, or **1** to return to reactive Silk. Use the arrow keys to cycle within a group and **F** for full screen.

### Installation and verification

The app has a local ad hoc signature and no Apple notarization. macOS may block it. Read [Apple’s guidance](https://support.apple.com/en-us/102445) or build the app from source with `make run`.

To check the download, put the ZIP and its `.sha256` file in the same folder and run this command there.

```sh
shasum -a 256 -c Overtone-0.13.1-macOS-arm64.zip.sha256
```
