# Overtone 0.7.1 beat detection

On nine fresh playback samples, 0.7.1 and [0.6](LiveResults-0.6.md) each matched **19 of 23 closely spaced strong bass attacks**. Including softer peaks, 0.7.1 matched **38/72**, up from **37/72**. The improvement on earlier music used for tuning was larger. False triggers fell substantially in a controlled sustained-note test. The playback samples had five more unmatched triggers, so the live false-trigger rate remains uncertain.

## Fresh playback after the final build

Overtone listened to the Mac’s system output in each scene for about 12.2 seconds. The palette was Ember, sensitivity 150% and visual intensity 125%. Three additional passages lasted 17.36, 17.36 and 19.2 seconds. Total playback time was about 127 seconds. Both detectors processed the same audio for each row. Scene names identify the active window during capture. All six use the same beat detector.

| Active scene or passage | 0.6 close | 0.7.1 close | 0.6 all | 0.7.1 all | 0.6 unmatched | 0.7.1 unmatched |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Silk | 1/2 | 2/2 | 10/11 | 11/11 | 8 | 9 |
| Starfield | 6/8 | 5/8 | 11/16 | 10/16 | 1 | 2 |
| Kaleidoscope | — | — | 15/20 | 20/20 | 9 | 9 |
| Spectrum | — | — | 11/14 | 14/14 | 22 | 22 |
| Horizon | 2/2 | 2/2 | 29/29 | 29/29 | 15 | 15 |
| Eclipse | 2/2 | 2/2 | 19/19 | 19/19 | 14 | 16 |
| **Six live scenes** | **11/14** | **11/14** | **95/109** | **103/109** | **69** | **73** |
| Additional 1 | — | — | 32/32 | 32/32 | 8 | 9 |
| Additional 2 | — | — | 31/31 | 31/31 | 6 | 6 |
| Additional 3 | 8/9 | 8/9 | 17/19 | 17/19 | 10 | 10 |
| **All nine** | **19/23** | **19/23** | **175/191** | **183/191** | **93** | **98** |

A dash indicates there were no close peaks in that passage at the selected threshold. Across the nine samples, the mean absolute difference between each matched trigger and its nearest strong reference was 21.3 ms in 0.6 and 21.0 ms in 0.7.1. Neither version placed two triggers inside a single strong peak’s ±55 ms window. Twelve unmatched triggers in 0.6 and seventeen in 0.7.1 followed another trigger by 210 ms or less. A second trigger can fall outside that window and still be a false repeat.

### Including softer accents

This separate check includes the top 15% of rises on the same passages. These counts overlap the strong-peak check. They cannot be added to it.

| Passages | 0.6 close | 0.7.1 close | 0.6 all | 0.7.1 all | 0.6 unmatched | 0.7.1 unmatched |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Six live scenes | 27/50 | 28/50 | 124/179 | 133/179 | 40 | 43 |
| Three additional | 10/22 | 10/22 | 86/116 | 86/116 | 18 | 19 |
| **All nine** | **37/72** | **38/72** | **210/295** | **219/295** | **58** | **62** |

### How the tests work

- The independent reference uses 5 ms bass power measurements. It compares a centred 25 ms RMS level with a moving average. The primary check selects local maxima in the top 5% of rises, outside the first 250 ms and final 155 ms. Each maximum must be more than 110 ms from the next. A close attack is an individual peak with another peak within 210 ms. Each trigger can match one reference within ±55 ms.
- The detectors ran on temporary stereo samples of system output, downmixed from 24 kHz and interpolated to 48 kHz mono. Each detector started fresh for each sample. The live app listens continuously at the device rate. No recordings were saved in the project.
- The reference can pick a peak during a sustained sound and omit quieter attacks. The unmatched count includes events near excluded sample edges. To establish a false-trigger rate on music, use complete, independently marked attack times with the [offline music checker](../README.md#check-a-local-music-file).
- Overtone showed **Listening** in every scene and sampled window frames changed throughout the run. The app returned to Starfield. To isolate the contribution of the beat, all nine samples also ran through every Metal scene offscreen with the same FFT inputs, time, palette and intensity. For each match the first simulated 60 Hz frame at least 22 ms after the trigger was drawn twice, once with the beat and once with it suppressed. A response required a difference of at least 12/255 in a colour channel on more than 1% of the 400 × 240 frame. Each scene responded to all 183 matched strong peaks, including all 19 matched close peaks. This tests the effect of the detector on the render. It cannot measure speaker-to-display latency.

## Earlier music used during tuning

The detector now checks for a dip and renewed climb in loud bass. It also looks for smaller peaks when the bass level varies little for 400 ms. To limit repeats from sustained notes, it checks for recurring shapes in the bass envelope and for the symmetric changes in power that two held tones can produce.

These comparisons used the same 1 ms bass power measurements from each passage to replay the decision logic. These samples informed development and are separate from the fresh run above.

| Music used in development | 0.6 close | 0.7.1 close | 0.6 all | 0.7.1 all | 0.6 unmatched | 0.7.1 unmatched |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Nine passages from the 0.6 report | 30/38 | 35/38 | 160/180 | 167/180 | 285 | 264 |
| Eighteen passages from the initial 0.7 run | 25/37 | 29/37 | 425/476 | 440/476 | 555 | 551 |

One low-contrast passage in the second row accounted for the four additional close matches. On that passage 0.6 matched 7/19, the intermediate 0.7.0 build matched 5/19, and 0.7.1 matched 11/19. The repeated bass fluctuations in that sample make individual drum attacks hard to identify automatically.

## Controlled tests

| Test at 48 kHz | 0.6 | 0.7.1 |
| --- | ---: | ---: |
| Alternating kicks, 100–205 ms spacing | 5,753/5,760 | 5,753/5,760 |
| Alternating kicks, 125–325 ms spacing | 5,758/5,760 | 5,758/5,760 |
| Isolated pairs, 104–205 ms spacing | 3,456/3,456 | 3,456/3,456 |
| Extra triggers across these three tests | 0 | 0 |
| Unwanted repeats after 4,400 single kicks over sustained notes | 19 | 19 |
| Unwanted pulses during 1,300 sustained tone pairs | 6,764 | 89 |
| Repeats on 148 slowly varying tones at four sensitivities | 0 | 0 |

The new sustained-pair check uses two steady tones for two seconds each at 150% sensitivity. Every trigger after the first 500 ms counts as unwanted. This measures pulses, so a pair can produce multiple errors. The test covers 25 base pitches, 13 frequency offsets and four amplitude ratios. The other controlled checks retain the [previous scoring rules](LiveResults-0.6.md#controlled-checks-with-known-hit-times).

`make test`, `make stress` and `make render` passed on the final code. The checks include the 1 ms audio clock, variable callback sizes, operation at 44.1, 48 and 96 kHz, and expansion and contraction of all six scenes.
