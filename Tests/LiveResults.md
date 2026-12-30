# Overtone 0.9.1 listening test

With the same Mac playback, 0.9.1 matched **233 of 329 bass and percussion attacks** (70.8%), up from 198 (60.2%) in 0.8. Among attacks with a neighbour within 210 ms, matches rose from **66 to 76 of 118** (55.9% to 64.4%). Unmatched triggers fell from 249 to 217. Neither build triggered twice within a single combined target window.

These are comparisons with automatically selected attacks. A real percussion hit can fall outside the reference, and a sound selected by the reference can be unrelated to a musical beat. Establishing the true false-trigger rate would require complete, independent annotations for this music.

## Results on the same 179.14 seconds of playback

All versions analysed identical samples at 160% sensitivity. The [CSV](Playback-0.9.1.csv) includes the 150% comparison and per-passage timing errors. The [previous report](LiveResults-0.8.md) used different audio.

| Automatic reference | Build | All matches | Close matches | Unmatched | Rapid unmatched | Double matches |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Strong bass and percussion | 0.8 | 198/329 | 66/118 | 249 | 94 | 0 |
| | 0.9 | 212/329 | 66/118 | 226 | 78 | 1 |
| | **0.9.1** | **233/329** | **76/118** | **217** | **81** | **0** |
| Strong bass only | 0.8 | 173/219 | 35/46 | 274 | 99 | 0 |
| | 0.9 | 190/219 | 36/46 | 248 | 85 | 1 |
| | 0.9.1 | 187/219 | 36/46 | 263 | 103 | 0 |
| Strong and softer bass | 0.8 | 298/466 | 125/187 | 149 | 52 | 0 |
| | 0.9 | 302/466 | 116/187 | 136 | 46 | 1 |
| | 0.9.1 | 294/466 | 115/187 | 156 | 63 | 0 |

**Where the gain came from.** The combined check adds 110 broadband attacks to the 219 strong bass targets. Of those additional attacks, 0.9.1 matched 46, up from 25 on 0.8. Across all combined matches the average absolute timing difference was 20.9 ms in 0.9.1 and 20.5 ms in 0.8. This measures distance from the reference peak, which can follow the leading edge of the sound.

**Where it struggled.** Strong bass coverage improved, but the wider bass-only reference lost ten close matches. The biggest loss was the quieter Spectrum passage, where the earlier version matched 12 of 23 close bass peaks on that reference and the final build matched none. Unmatched events also rose on some passages, including Silk and Starfield. The combined reference counts separate drum attacks that the bass-only checks omit.

## Six live scenes

The app showed Listening and sampled window frames changed in Silk, Starfield, Kaleidoscope, Spectrum, Horizon and Eclipse. Starfield was restored. The named passages totalled 89.52 seconds. On these alone, combined matches rose from 96/158 to 103/158, close matches rose from 32/53 to 34/53 and unmatched triggers fell from 127 to 108. Close strong bass matches rose from 19/26 to 20/26.

The first six rows identify the scene selected while each passage was playing. Each passage contained different music. The other six passages were sampled directly from system output for comparison. Music may have repeated. The first two shared samples were checked before installing the final build. No detector settings or thresholds were changed during this run.

| Passage | Combined 0.8 | Combined 0.9.1 | Close 0.8 | Close 0.9.1 | Unmatched 0.8 | Unmatched 0.9.1 | Strong bass 0.9.1 | Close bass 0.9.1 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Silk | 18/27 | 23/27 | 8/10 | 9/10 | 17 | 24 | 18/21 | 5/6 |
| Starfield | 20/26 | 21/26 | 4/8 | 6/8 | 11 | 24 | 17/22 | 2/4 |
| Kaleidoscope | 21/27 | 23/27 | 10/13 | 10/13 | 21 | 24 | 21/22 | 7/8 |
| Spectrum | 4/18 | 3/18 | 0/3 | 0/3 | 16 | 2 | 2/8 | — |
| Horizon | 20/35 | 17/35 | 7/11 | 5/11 | 21 | 10 | 16/19 | 2/2 |
| Eclipse | 13/25 | 16/25 | 3/8 | 4/8 | 41 | 24 | 13/16 | 4/6 |
| Shared 1 | 19/25 | 22/25 | 6/10 | 8/10 | 20 | 21 | 12/13 | — |
| Shared 2 | 14/27 | 22/27 | 5/9 | 7/9 | 29 | 23 | 13/14 | 2/2 |
| Shared 3 | 22/31 | 25/31 | 8/11 | 9/11 | 38 | 26 | 20/21 | 6/6 |
| Shared 4 | 21/23 | 21/23 | 8/9 | 8/9 | 27 | 27 | 20/20 | 6/6 |
| Shared 5 | 6/31 | 17/31 | 2/13 | 3/13 | 1 | 10 | 16/23 | 1/4 |
| Shared 6 | 20/34 | 23/34 | 5/13 | 7/13 | 7 | 2 | 19/20 | 1/2 |
| **Total** | **198/329** | **233/329** | **66/118** | **76/118** | **249** | **217** | **187/219** | **36/46** |

A dash indicates no close bass targets. The detector is shared. Differences between rows reflect the passage being played. To check the visuals separately, all 12 passages went through **each** Metal renderer. Each scene visibly responded to all 233 matched combined attacks, including the 76 close ones. The other two reference sets also showed a visible response to every match. Replaying the same attack in six renderers counts as a single detection.

## How the test works

- A temporary 24 kHz stereo system output sample was downmixed to mono and linearly interpolated to 48 kHz. Each tracker started fresh per passage. The live app runs continuously at the device rate. No audio files were saved in this project.
- The original offline reference finds local peaks in bass rises measured by centred 25 ms RMS windows every 5 ms. It selects the strongest 5% of rises or, for the softer check, the strongest 15%. The reference excludes startup and the end of each passage.
- The new [percussion reference](PercussionReference.swift) uses separate Hann-windowed FFTs, 512 samples at 24 kHz, spaced 5 ms apart. It measures increases over 15 ms in five bands between 375 Hz and 11 kHz. The fourth-largest increase must reach the 99th percentile of that score and an absolute minimum. A local peak must be over 110 ms from a bass target or another selected drum attack. The live detector has no access to these FFTs or future samples.
- A target matches one trigger within ±55 ms. An attack is close if another target in the same reference lies within 210 ms. Rapid unmatched triggers follow another trigger by at most 210 ms. A double match means two triggers inside the same target window. Extra triggers still count as unmatched.
- Replay simulated 60 Hz at 135% intensity and 160% sensitivity. The first two shared samples used Glacier and the remaining samples used Lunar. On the first frame at least 22 ms after the matched trigger, renders with and without its pulse were compared at the same scene time. A visible response requires more than 1% of the 400 × 240 pixels to differ by at least 12/255 in a colour channel. This isolates the effect of the beat. The test does not measure speaker-to-display latency.

## Why the second build was needed

In a separate first run on 12 passages, 0.9 improved close strong bass matches from 33/36 to 34/36 but lost two close combined matches (60/102 to 58/102) and produced two double matches. The final build also checks the intervals between percussion strikes independently of intervening bass notes. A masked strike needs two earlier strikes at consistent intervals. It gives the bass detector 27 ms to respond first. A second hit within 111 ms in a percussive mix needs a strong new rise in both bass estimates.

## Controlled checks

The app passed `make test`, `make stress` and `make render`. The offline [music checker](../README.md#check-a-local-music-file) can also score a fully labelled file.

| Known input | 0.9.1 result |
| --- | ---: |
| Noise bursts alone, with kicks, alternating with kicks or over steady bass at 44.1, 48 and 96 kHz | 480/480, no extras |
| Isolated clicks and pitched distractors across the three rates | 0/240 triggered |
| Timed sequence with three quiet hits and a deliberate gap | 10/10, no beat in the gap |
| Alternating kicks 100–205 ms apart | 5,753/5,760, no extras |
| Alternating kicks 125–325 ms apart | 5,758/5,760, no extras |
| Isolated pairs | 3,456/3,456, no extras |
| Soft follow-ups on varying bass | 1,236/1,344, no extras |
| Unwanted repeats after 4,400 isolated kicks over sustained notes | 19, unchanged from 0.8 |
| Unwanted repeats on 1,300 sustained tone pairs after 500 ms | 0 |
| Repeats on 148 slowly varying tones at four sensitivities | 0 |

The masked drum regression test also requires the third and subsequent strikes to register against loud steady bass and checks for an unwanted pulse at a skipped position. The first two quiet strikes can be missed while the rhythm is being established.
