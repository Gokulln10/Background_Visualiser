# Overtone

Overtone has sixteen **Reactive** scenes that move with your Mac’s audio and eight **Ambient** scenes that animate on their own. Use a resizable window or go full screen.

### Ambient

Click the scene thumbnail, choose **Ambient**, then select a scene. It starts immediately without audio access. Selecting an ambient scene stops listening or previewing. Switch back to **Reactive** and press **Space** to listen again.

| Orbit · `O` | Slipstream · `S` | Lumen · `L` | Vortex · `V` |
| :---: | :---: | :---: | :---: |
| ![Orbit](Resources/scene-16.png) | ![Slipstream](Resources/scene-17.png) | ![Lumen](Resources/scene-18.png) | ![Vortex](Resources/scene-19.png) |
| Orbiting hexagons | Curving neon tunnel | Drifting lights | Counter-rotating triangles |
| **Silk · `K`** | **Abstract · `A`** | **Wildfire · `W`** | **Bloom · `M`** |
| ![Ambient Silk](Resources/scene-20.png) | ![Ambient Abstract](Resources/scene-21.png) | ![Ambient Wildfire](Resources/scene-22.png) | ![Ambient Bloom](Resources/scene-23.png) |
| Flowing ribbons | Turning knot | Curling embers | Unfurling petals |

Silk, Abstract, Wildfire and Bloom are available in both groups. Their ambient versions move without a beat and remember their colours separately from the reactive versions.

Press **Space** to pause or resume. Use the colour and sliders button to set **Animation speed** (25–200%). Speed is saved separately from sensitivity and visual intensity.

### Reactive

| Silk | Starfield | Kaleidoscope | Spectrum |
| :---: | :---: | :---: | :---: |
| ![Silk ribbons](Resources/scene-0.png) | ![Starfield](Resources/scene-1.png) | ![Kaleidoscope](Resources/scene-2.png) | ![Spectrum bars](Resources/scene-3.png) |
| **Horizon** | **Eclipse** | **Resonance** | **Abstract** |
| ![Horizon](Resources/scene-4.png) | ![Eclipse](Resources/scene-5.png) | ![Resonance](Resources/scene-6.png) | ![Abstract](Resources/scene-7.png) |
| **Strata** | **Bloom** | **Wildfire** | **Riptide** |
| ![Strata](Resources/scene-8.png) | ![Bloom](Resources/scene-9.png) | ![Wildfire](Resources/scene-10.png) | ![Riptide](Resources/scene-11.png) |
| **Rotor** | **Gateway** | **Beacons** | **Delta** |
| ![Rotor](Resources/scene-12.png) | ![Gateway](Resources/scene-13.png) | ![Beacons](Resources/scene-14.png) | ![Delta](Resources/scene-15.png) |

## Get started

The downloadable build runs on **Apple silicon Macs with macOS 14.2 or later**.

1. Open [Releases](https://github.com/Gokulln10/Background_Visualiser/releases) and download the ZIP ending in `macOS-arm64.zip` under **Assets**.
2. Unzip it, move **Overtone.app** to Applications and open it.
3. Press **O** for an ambient animation. For music-driven scenes, press **1** and try **Preview** for a silent demo, or play music and click **Start listening**. Allow system audio access when macOS asks. Overtone analyses audio on your Mac and saves no recordings.
4. Use the **arrow keys** to cycle within the selected group and **F** for full screen. Click **Listening** to stop audio analysis.

The app is signed locally with an ad hoc signature and has no Apple notarization. macOS may block a downloaded copy. See [Apple’s guide to opening downloaded apps](https://support.apple.com/en-us/102445) or [build from source](#build-from-source).

## Build from source

Use a Metal-capable Mac with Xcode or the Command Line Tools and a macOS SDK supporting Core Audio taps. There are no third-party package dependencies. From the project folder, run

```sh
make run
```

To build without launching, run `make app`. The app is written to `build/Overtone.app`. Quit that copy before rebuilding. A new local signature may require granting audio access again.

## Controls

| Action | Shortcut |
| --- | --- |
| Start or stop listening (Reactive) | Space |
| Start or stop silent preview (Reactive) | P |
| Pause or resume animation (Ambient) | Space or P |
| Switch scene within the current group | Left / Right |
| Select Silk through Abstract | 1–8 |
| Select Strata, Bloom, Wildfire or Riptide | `9`, `0`, `-` or `=` respectively |
| Select Rotor, Gateway, Beacons or Delta | `R`, `G`, `B` or `D` respectively |
| Select Orbit, Slipstream, Lumen or Vortex | `O`, `S`, `L` or `V` respectively |
| Select ambient Silk, Abstract, Wildfire or Bloom | `K`, `A`, `W` or `M` respectively |
| Toggle full screen | F |
| Dismiss an open panel or exit full screen | Esc |
| Check audio for up to 60 seconds (Reactive) | ⌘T |
| Quit | ⌘Q |

Click the scene thumbnail for the gallery. Open the colour and sliders button to choose from twelve palettes. The second row adds Solar, Rose, Jade, Violet, Sunset and Candy. Hover over a swatch to see its name.

The original eight scenes share a palette. Each later scene remembers its own choice. Strata starts in Lunar, Bloom and Delta in Iris, Wildfire in Ember, Riptide in Lagoon, and Rotor, Gateway and Beacons in Neon.

### Reactive settings

- **Sensitivity** (25–250%) determines how strongly audio contributes to the analysis. Raise it if quieter notes are getting lost. Lower it if everything looks equally loud.
- **Visual intensity** (25–175%) controls how far shapes move, how sharply they expand, and the strength of colour changes and particle bursts. It leaves the timing of detected hits alone.

Both settings start at 100% and are saved. Preview cycles through six energetic seconds and two quiet seconds to help you compare settings.

Bass attacks and distinct drum strikes expand the scene and send out a ripple. The pulse falls away by 124 ms, then the shapes draw inward before settling back. A new kick restarts that motion immediately. Midrange and high-frequency attacks create shorter accents across the frame. Motion slows in quiet sections and picks up on louder notes. Move the pointer to show the controls again. During silence, motion settles to a still frame. The app continues monitoring for new audio until you stop listening or quit.

| Scene | Response |
| --- | --- |
| Silk | Bass swells the ribbons, mids bend them, and highs light up fine threads and specks. |
| Starfield | Stars stream out from the centre and stretch on beats. |
| Kaleidoscope | A mirrored pattern expands on bass, deforms with mids and brightens on highs. |
| Spectrum | 64 columns show frequency energy from low to high over a reflected baseline. |
| Horizon | Bass enlarges the sun, mids lift the terrain and beats illuminate the grid. |
| Eclipse | A ring pulses around a dark centre, with moving filaments and dust. |
| Resonance | Beats send rings out from a chrome face. Mids sweep light across it, and highs brighten the radial streaks. |
| Abstract | Bass expands a rotating three-dimensional knot. Mids twist its folds, and highs light up the filaments and sparks. |
| Strata | Bass raises the contour ridges, mids shift the peaks, and highs send glints along the lines. |
| Bloom | Beats open the petals, mids twist the layers, and highs light up the glass edges. |
| Wildfire | Bass spreads the plume, mids curl the folds, and percussion throws sparks into the air. |
| Riptide | Marbled currents flow between beats. Bass widens the streams, mids brighten the swirls, and highs illuminate fine veins. |
| Rotor | Four hexagons spin and turn edge-on. Bass pushes them outward, mids twist the arms and highs light up the spokes. |
| Gateway | Tilted square gates sweep past a reflective floor. Bass opens the gates, mids change their tilt and highs brighten the reflections. |
| Beacons | Red and blue lights fly past the camera. Bass enlarges the lights, mids roll the view and highs sharpen the glints. |
| Delta | Neon triangles spiral around tumbling wireframe cubes and tetrahedrons. Beats expand the tunnel, mids turn it and highs illuminate the edges. |

## Audio and privacy

Overtone uses a private, unmuted Core Audio tap for the Mac’s combined audio output. Other applications and notifications can affect the visuals. The app checks for bass and percussion attacks every millisecond of audio. It combines 23 ms and 32 ms measurements to pick out fast kicks over sustained bass. Three higher-frequency bands help identify drum strikes. Recent beat intervals help resolve quieter hits. A predicted beat alone cannot start a pulse. The app separately analyses the spectrum in overlapping windows of 2,048 samples at roughly 8 ms intervals. Audio arrives in blocks, and the display draws up to 60 frames per second. The 1 ms setting describes the spacing of the checks. End-to-end latency also depends on audio buffering, smoothing, rendering and the display. It keeps a short buffer in memory to cover gaps between display frames. It does not use the microphone, save recordings or transmit audio.

If you see **Waiting for audio**, try **Audio → Check System Audio** with something playing. This stops any previous session, briefly listens and stops when it detects a signal or after 60 seconds. If needed, check **System Settings → Privacy & Security → Screen & System Audio Recording**, then quit and reopen Overtone. Stop and restart listening if you change audio devices and the signal drops.

## Development

Run `make package` to build a separate release copy for the current architecture and produce a ZIP and SHA-256 checksum in `dist/`. The GitHub Actions workflow checks the package, extracted signature and audio tests on macOS. Run the Metal render checks locally on a Mac with GPU access.

- `make test` checks the 1 ms clock, variable callback sizes, buffer ordering and recovery, frequency separation, quiet-to-loud contrast, silence, onset detection and decay. It checks alternating kicks down to 100 ms apart at 44.1, 48 and 96 kHz. At 48 kHz it also requires exactly one trigger per kick across 360 alternating attacks spaced 125–325 ms apart, and checks for unwanted repeats on 14 slowly varying tones. The percussion tests cover 480 attacks across four combinations of noise bursts and bass, 240 isolated clicks and pitched sounds, quiet follow-ups, timing jitter, subdivisions, skipped beats and tempo changes.
- `make stress` runs two silent tests of 5,760 programmed kicks each over 16 bass pitches. One covers 100–205 ms spacing and the other covers 125–325 ms. It checks 3,456 hits in isolated pairs with different accent orders and 1,344 softer follow-ups over changing bass, spaced 155–215 ms apart. It checks for false repeats after 4,400 single kicks over sustained bass, on 1,300 pairs of sustained notes and on 148 slowly varying tones at four sensitivity settings.
- `make render` compiles the Metal shaders, checks the reactive scenes’ expansion, contraction and frequency response, and verifies that ambient scenes move in silence and ignore audio at a fixed time. It produces two PNGs per scene in `build/`. Requires access to the GPU.
- `Sources/Analysis.swift` uses Accelerate for a windowed FFT. It measures midrange and high-frequency attacks separately.
- `Sources/BeatTracker.swift` combines bass and percussion on one clock for reactive scenes. It compares the current bass level with recent peaks, estimates typical fluctuations and looks for a dip and a renewed rise between attacks. Once it hears percussion, it raises the threshold for weak bass fluctuations and checks a separate 25 ms energy measurement for masked attacks. It also checks for repeated oscillations from sustained notes. The minimum beat interval is 88 ms. In a percussive mix, a new hit within 111 ms must have a strong rise in both bass measurements.
- `Sources/Percussion.swift` looks for simultaneous rises around 830, 2,550 and 6,500 Hz. It filters out single tones and clicks and groups a drum edge with the slower bass rise. The last six intervals provide supporting evidence for repeated, half-length and double-length gaps. Timing support expires after a 900 ms gap. A separate check looks for repeating drum strikes even when bass notes fall between them. For a masked strike on this pattern, the percussion detector gives bass 27 ms to trigger the same pulse first. See the [live comparison](Tests/LiveResults.md) for results and limitations.
- `Resources/Visuals.metal` contains the first six scenes and shared shader functions. `Resources/Resonance.metal` generates a surface texture once and uses it to render moving reflections on each frame. `Resources/Abstract.metal` builds a trefoil from triangle strips and uses depth testing to keep its glowing filaments and sparks behind the folds they pass under. The gallery thumbnails are simulated live renders.
- `Resources/Strata.metal` draws contour strips from back to front. `Resources/Bloom.metal` layers five whorls of translucent petals. `Resources/Wildfire.metal` accumulates particle density in a texture, then colours the folds and uses the smaller mip levels for glow.
- `Resources/Riptide.metal` bends a continuous field of colour through overlapping eddies, using the music clock to carry it forward between beats.
- `Resources/Neon.metal` draws Rotor, Gateway, Beacons and Delta. The last two add instanced lights and wireframe edges over a shared moving background.
- `Resources/Ambient.metal` draws Orbit, Slipstream, Lumen and Vortex using elapsed time instead of audio features. Ambient Silk, Abstract, Wildfire and Bloom reuse their original shaders with time-driven motion and a silent spectrum.

### Publish a release

Update the version in `Resources/Info.plist` and the notes and ZIP filename in `RELEASE.md`. Commit those changes and push the release commit to `main`. From that commit, create and push a new version tag.

```sh
version=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
git tag "v$version"
git push origin "v$version"
```

Follow the tag run in [Actions](https://github.com/Gokulln10/Background_Visualiser/actions/workflows/macos.yml). Once the package and tests pass, the workflow creates a draft, uploads the app ZIP and its checksum, then publishes the release. A regular push to `main` runs checks only.

### Check a local music file

The offline checker reads a local audio file silently at 150% sensitivity by default. Use `--sensitivity 160` to reproduce the latest live run. Run it from the project folder.

```sh
mkdir -p build
xcrun swiftc -O Sources/BeatTracker.swift Sources/Percussion.swift Tests/MusicCheck.swift Tests/PercussionReference.swift -o build/music-check
build/music-check "/path/to/audio.wav"
build/music-check "/path/to/audio.wav" --sensitivity 160 --include-softer
build/music-check "/path/to/audio.wav" --sensitivity 160 --include-percussion
build/music-check "/path/to/audio.wav" "/path/to/attacks.txt"
```

The default reference selects peaks from the top 5% of bass rises. The `--include-softer` option uses the top 15%. The `--include-percussion` option combines the strong bass reference with an independent offline FFT check for simultaneous jumps in at least four of five frequency bands. It excludes broadband attacks within 110 ms of a bass peak. Automatic references can miss genuine attacks or count other sounds. For a direct false-trigger count, supply a text file with complete, independently marked attack times for both bass and percussion. Supply one whole number of milliseconds from the file start per attack, separated by whitespace. The checker pairs each trigger and target at most once within ±55 ms. A close attack has a neighbour within 210 ms. The rapid unmatched count includes unmatched triggers within 210 ms of the preceding trigger.
