# Overtone 0.6 beat detection

Overtone 0.6 improved detection on programmed hits, with fewer false repeats in controlled tests. The live scene run matched 12 of 12 closely spaced attacks. Including three additional music passages, 0.6 matched 30 of 38 and 0.5 matched 31 of 38. The live evidence is mixed.

## Playback in all six scenes

The app ran on Mac system audio with the Ember palette, sensitivity at 150% and visual intensity at 125%. Each scene ran on a different passage for about 12.4 seconds. All six share the same detector. Both versions were scored on each identical audio sample.

| Scene | 0.5 close hits | 0.6 close hits | 0.5 all hits | 0.6 all hits | 0.5 unmatched | 0.6 unmatched | 0.6 contractions observed |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Silk | — | — | 8/10 | 7/10 | 24 | 25 | 5/7 |
| Starfield | 3/4 | 4/4 | 13/14 | 13/14 | 52 | 47 | 2/4 |
| Kaleidoscope | — | — | 14/14 | 14/14 | 17 | 17 | 10/13 |
| Spectrum | 2/2 | 2/2 | 16/16 | 16/16 | 29 | 31 | 12/15 |
| Horizon | 4/4 | 4/4 | 14/14 | 14/14 | 30 | 30 | 5/10 |
| Eclipse | 2/2 | 2/2 | 12/12 | 12/12 | 20 | 20 | 8/8 |
| **Total** | **11/12** | **12/12** | **77/80** | **76/80** | **172** | **170** | **42/57** |

The dashes indicate passages with no close reference pairs. The contractions column measures screen brightness on a separate set of more widely spaced peaks. It includes only peaks with enough frames to measure both intervals. The app was returned to Starfield after this run.

## Additional samples and combined results

| Playback | 0.5 close hits | 0.6 close hits | 0.5 all hits | 0.6 all hits | 0.5 unmatched | 0.6 unmatched |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Six live scenes | 11/12 | 12/12 | 77/80 | 76/80 | 172 | 170 |
| Shared passage, 19 seconds | 2/2 | 1/2 | 20/22 | 19/22 | 23 | 25 |
| Shared passage, 21 seconds | 12/13 | 11/13 | 28/29 | 27/29 | 39 | 43 |
| Longer sample, 40 seconds | 6/11 | 6/11 | 38/49 | 38/49 | 49 | 47 |
| **All nine samples** | **31/38** | **30/38** | **163/180** | **160/180** | **283** | **285** |

Both shared passages also ran through all six Metal scenes offscreen, with identical audio for each scene. Across the 51 selected peaks the lit area contracted after 46 in Silk, 47 in Starfield, 44 in Kaleidoscope, 45 in Spectrum, 46 in Horizon and 46 in Eclipse.

The first shared passage had a 0.6 trigger 59 ms before a reference peak, four milliseconds outside the matching window. Several misses in the longer sample occurred during gradual bass swells. The reference can pick a maximum during a swell even when there is no distinct second attack.

### Measurement

- An independent bass measurement compared a 25 ms RMS envelope sampled every 5 ms with its recent average. The reference selects local maxima among the strongest 5% of rises, excluding the first 250 ms and last 155 ms. For the timing tables, maxima had to be more than 110 ms apart. A close hit had a second reference within 210 ms. Each reference could credit one trigger within 55 ms, with disjoint windows. This uses the same fast test as [the earlier comparison](LiveResults-0.5.md).
- The previous and current detectors processed the same temporary 24 kHz stereo samples converted to 48 kHz mono. The reference does not label every musical beat. Unmatched triggers can include legitimate softer attacks, so their counts cannot establish the live false-positive rate. The nine samples exclude development clips and silence.
- The older wide-window check used a 210 ms search radius and a 75 ms tolerance. Across all nine samples it matched 149/155 in 0.5 and 148/155 in 0.6, with 297 unmatched triggers in each.
- Window screenshots measured mean bright area away from the controls around each wide-window peak, from 85 ms before to 70 ms after, then from 70 to 235 ms after. A decrease counted as contraction. Captures taking 180 ms or longer were skipped. This left 57 measurable peaks out of 72. Other frequency bands can affect brightness. This check cannot establish exact display latency.

## Controlled checks with known hit times

| Test at 48 kHz | 0.5 | 0.6 |
| --- | ---: | ---: |
| Alternating kicks, 100–205 ms spacing | 4,445/5,760 | 5,753/5,760 |
| Alternating kicks, 125–325 ms spacing | 5,606/5,760 | 5,758/5,760 |
| Isolated pairs, 104–205 ms spacing | 3,266/3,456 | 3,456/3,456 |
| Extra triggers on the three tests above | 0 | 0 |
| Unwanted repeats after 4,400 single kicks over sustained tones | 117 | 19 |
| Repeats on 148 slowly varying tones at four sensitivities | 0 | 0 |

Run `make stress` to repeat the controlled checks with the current build. The two alternating tests use 16 bass pitches and three soft accent levels. They share some spacings. Pairs cover loud then soft, soft then loud and equal accents over 24 bass pitches. Each hit must have a separate trigger less than 36 ms from its target. The single-kick test varies pitch, decay, sensitivity and the frequency difference from a sustained note. A repeat more than 40 ms after the kick counts as unwanted. The 19 remaining repeats occurred with a 12 Hz frequency difference.

`make test` checks the 1 ms clock, audio buffers and feature responses including alternating kicks as close as 100 ms at 44.1, 48 and 96 kHz. `make render` checks all six Metal renderers. Both passed.
