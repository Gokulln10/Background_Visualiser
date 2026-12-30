# Overtone 0.4 live check

The app ran on the Mac with live system audio, the Ember palette, 150% sensitivity and 125% intensity. Each scene had a different passage of roughly nine seconds. For each passage, both detectors were evaluated on the same temporary system audio sample. No song files are included.

| Scene during playback | Reference attacks | 0.3 matches | 0.4 matches | 0.3 total triggers | 0.4 total triggers | 0.4 visible contractions |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Silk | 6 | 2 | 4 | 20 | 25 | 4 |
| Starfield | 9 | 9 | 9 | 29 | 31 | 8 |
| Kaleidoscope | 11 | 3 | 7 | 19 | 30 | 8 |
| Spectrum | 18 | 10 | 16 | 32 | 30 | 12 |
| Horizon | 5 | 5 | 4 | 27 | 27 | 4 |
| Eclipse | 9 | 7 | 8 | 30 | 26 | 8 |
| **Total** | **58** | **36** | **48** | **157** | **169** | **44** |

## Measurement

- The reference was an independent low-frequency energy measurement at 5 ms intervals. It compared a 25 ms RMS envelope against its recent average. Only local maxima in the strongest 5% of rises, separated by more than 210 ms, counted. Edge samples were excluded.
- The timing comparison used the temporary 24 kHz stereo samples converted to 48 kHz mono, with the previous 8 ms analyser and the 1 ms detector. A trigger within 75 ms of the reference was a match. All six scenes share a detector. Different scores reflect the different music passages.
- The screen check compared the mean area of bright pixels around each attack (85 ms before to 70 ms after) with the following interval (70 to 235 ms after). Sampling was roughly ten frames per second. It excluded the top and bottom controls and skipped captures taking over 180 ms. A decrease counted as a contraction. Brightness is an approximation of movement and may also change with other frequencies.
- Each detector fired 121 times outside the reference windows. Some may be valid softer musical accents. These tests measure coverage of selected strong bass attacks. They do not establish precision, tempo accuracy or exact display latency.

## Separate controlled check

Across two additional music samples, 0.3 matched 16 of 24 selected attacks and 0.4 matched 23 of 24. For these passages the totals were 28 and 59 triggers respectively. Rendering those same passages offscreen with the new build produced contractions on 22 of 24 attacks in Silk, 21 in Starfield, 23 in Kaleidoscope and Spectrum, and 22 in Horizon and Eclipse. These results are separate from the live window measurements.
