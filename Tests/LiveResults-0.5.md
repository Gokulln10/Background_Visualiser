# Overtone 0.5 beat detection

## Six live scenes

Overtone 0.5 ran on the Mac with system audio, Ember, 150% sensitivity and 125% intensity. Each scene ran for about 11 seconds of different music. Both detectors were scored against the same audio for each row. All scenes share one detector.

| Scene | Strong bass attacks | 0.4 matches | 0.5 matches | 0.4 unmatched | 0.5 unmatched | 0.5 visible contractions |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Silk | 12 | 9 | 9 | 25 | 19 | 10 |
| Starfield | 10 | 9 | 9 | 58 | 51 | 6 |
| Kaleidoscope | 9 | 9 | 9 | 28 | 26 | 7 |
| Spectrum | 12 | 12 | 12 | 28 | 33 | 11 |
| Horizon | 6 | 6 | 6 | 24 | 22 | 6 |
| Eclipse | 9 | 7 | 9 | 26 | 24 | 7 |
| **Total** | **58** | **52** | **54** | **189** | **175** | **47** |

Coverage rose from 89.7% to 93.1%. Both detectors matched all 21 selected attacks with another selected attack within 350 ms. The Spectrum passage had five more unmatched triggers in 0.5. Across the six passages, the median absolute gap between a matched trigger and the reference peak increased from 8 to 12.5 ms.

## Fast attacks and a longer follow-up

The primary measurement merges very close attacks. A second measurement shortened the peak search radius from 210 to 110 ms and tightened the matching tolerance from 75 to 55 ms. The fast subset contains only peaks with a second peak within 210 ms.

| Music | 0.4 primary | 0.5 primary | 0.4 shorter window | 0.5 shorter window | 0.4 fast subset | 0.5 fast subset |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Six live scenes | 52/58 | 54/58 | 59/67 | 60/67 | 8/10 | 8/10 |
| Additional 24 seconds | 27/27 | 26/27 | 33/35 | 33/35 | 12/13 | 12/13 |
| **Total** | **79/85** | **80/85** | **92/102** | **93/102** | **20/23** | **20/23** |

The extra passage had 52 unmatched primary triggers in 0.4 and 51 in 0.5. The fastest subset showed no net change on this music. The sample is too small to establish a general improvement on closely spaced live hits.

## Controlled checks

- Run `make stress` to repeat the synthetic checks on the current detector. The test varies bass pitch from 42 to 162 Hz in 8 Hz steps, with overlapping midrange and treble. Each pitch has 30 runs of 12 alternating attacks, at ten spacings from 125 to 325 ms and three softer accent levels. The initial onset of the sustained sound is excluded. Each kick must have its own trigger less than 36 ms away to count.
- On identical inputs 0.4 matched 5,120/5,760 (88.9%) and 0.5 matched 5,606/5,760 (97.3%). Neither produced extra triggers. At 66 Hz the result went from 318/360 to 360/360. The lowest 0.5 result was 326/360 at 74 Hz.
- The slow swell test used 148 pitches from 23 through 170 Hz, each held for three seconds at each of four sensitivities. After the first 30 ms, 0.4 triggered six times, all at 23 Hz. Version 0.5 had zero repeats.
- Rendering a separate 13-second music passage offscreen with the same input for each scene produced 13/13 contractions in each. Both detectors matched 13/13 primary peaks. On the 24-second follow-up, offscreen contraction counts across the 35 shorter-window peaks were Silk 29, Starfield 33, Kaleidoscope 30, Spectrum 30, Horizon 31 and Eclipse 30.

## How to read these numbers

An independent bass measurement used 5 ms samples, a 25 ms RMS envelope and the rise above a moving average. Only local maxima in the top 5% of rises counted. The first 250 ms and last 155 ms were excluded from peak selection. Both versions processed the same temporary 24 kHz stereo system audio samples converted to 48 kHz mono. Each reference peak could credit one trigger. Unmatched counts include softer musical accents and startup events. The music has no hand-labelled beat times, so these counts cannot establish the live false-positive rate or exact musical beat accuracy.

Window screenshots sampled roughly ten times per second measured changes in bright area away from the controls. A decrease from the interval 85 ms before to 70 ms after a peak to the interval 70–235 ms after counted as a visible contraction. Captures taking 180 ms or longer were excluded. Mids, highs and scene movement also affect brightness. These measurements are independent of detector matching, and the timing gaps above do not measure end-to-end display latency.

[Previous 0.4 check](LiveResults-0.4.md) used different music. No song recordings are included in this report.
