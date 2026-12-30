# Overtone 0.8 beat detection

On 12 fresh Mac playback passages, **0.8 matched 36/44 closely spaced strong bass peaks (81.8%)**. Version 0.7.1 matched 36/44 on that same audio. The earlier 82.6% came from a different set of passages. On that earlier set, which helped tune the new detector, 0.8 improved from 19/23 to 21/23.

## Fresh playback

The test covered 193.82 seconds of Mac system output. The six shared passages were captured while the native app waited for macOS audio access. After approval, six more passages were sampled with Overtone showing **Listening** in the named scenes. Sampled window frames changed in all six. The app returned to Starfield. The passages came from ongoing playback and may include repeated sections.

On the six live passages alone, 0.7.1 and 0.8 each matched **16/19** close strong peaks, compared with 15/19 for 0.6. At the saved sensitivity, 0.8 registered 110 unmatched triggers on these passages, down from 117 for 0.7.1. All twelve passages were scored with the same detector code and thresholds.

Across the full test, 0.8 had ten fewer unmatched triggers than 0.7.1 but missed eight additional strong peaks outside the close subset. Version 0.6 matched the most strong peaks overall and registered the most unmatched triggers. The results support the earlier impression of stronger reactivity on some passages. They do not show a gain in close-peak detection over 0.7.1 on fresh music.

| Reference and sensitivity | Version | Close hits | All hits | Unmatched | Rapid unmatched | Double matches |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Strong peaks, 160% | 0.6 | 33/44 (75.0%) | 193/236 | 319 | 55 | 0 |
| Strong peaks, 160% | 0.7.1 | 36/44 (81.8%) | 169/236 | 236 | 75 | 0 |
| Strong peaks, 160% | 0.8 | 36/44 (81.8%) | 161/236 | 226 | 69 | 0 |
| Including softer peaks, 160% | 0.6 | 103/176 (58.5%) | 364/516 | 148 | 29 | 0 |
| Including softer peaks, 160% | 0.7.1 | 106/176 (60.2%) | 295/516 | 110 | 37 | 0 |
| Including softer peaks, 160% | 0.8 | 104/176 (59.1%) | 281/516 | 106 | 35 | 0 |
| Strong peaks, 150% | 0.6 | 33/44 (75.0%) | 192/236 | 315 | 54 | 0 |
| Strong peaks, 150% | 0.7.1 | 36/44 (81.8%) | 169/236 | 235 | 75 | 0 |
| Strong peaks, 150% | 0.8 | 36/44 (81.8%) | 161/236 | 225 | 69 | 0 |
| Including softer peaks, 150% | 0.6 | 103/176 (58.5%) | 362/516 | 145 | 28 | 0 |
| Including softer peaks, 150% | 0.7.1 | 106/176 (60.2%) | 294/516 | 110 | 37 | 0 |
| Including softer peaks, 150% | 0.8 | 104/176 (59.1%) | 280/516 | 106 | 35 | 0 |

Rapid unmatched triggers occurred within 210 ms of the preceding trigger. A double match means two triggers fell inside one target window. Unmatched triggers include softer notes the reference may have missed.

### Strong peaks at the saved 160% sensitivity

| Passage | 0.6 close | 0.7.1 close | 0.8 close | 0.6 all | 0.7.1 all | 0.8 all | 0.6 unmatched | 0.7.1 unmatched | 0.8 unmatched |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Shared 1 | 1/4 | 2/4 | 2/4 | 20/27 | 13/27 | 10/27 | 18 | 7 | 6 |
| Shared 2 | 6/6 | 6/6 | 6/6 | 13/14 | 13/14 | 13/14 | 55 | 44 | 44 |
| Shared 3 | 2/2 | 2/2 | 2/2 | 18/21 | 20/21 | 20/21 | 31 | 32 | 31 |
| Shared 4 | 4/4 | 4/4 | 4/4 | 27/32 | 16/32 | 16/32 | 36 | 11 | 11 |
| Shared 5 | 5/7 | 6/7 | 6/7 | 10/15 | 10/15 | 9/15 | 22 | 19 | 19 |
| Shared 6 | 0/2 | 0/2 | 0/2 | 22/27 | 14/27 | 11/27 | 18 | 6 | 5 |
| Silk | — | — | — | 12/13 | 12/13 | 12/13 | 21 | 22 | 20 |
| Starfield | 6/7 | 6/7 | 6/7 | 20/21 | 20/21 | 20/21 | 32 | 34 | 33 |
| Kaleidoscope | 6/6 | 6/6 | 6/6 | 21/21 | 21/21 | 21/21 | 17 | 18 | 13 |
| Spectrum | 2/2 | 2/2 | 2/2 | 11/16 | 7/16 | 7/16 | 29 | 8 | 8 |
| Horizon | 1/4 | 2/4 | 2/4 | 7/13 | 8/13 | 8/13 | 20 | 18 | 18 |
| Eclipse | — | — | — | 12/16 | 15/16 | 14/16 | 20 | 17 | 18 |
| **Total** | **33/44** | **36/44** | **36/44** | **193/236** | **169/236** | **161/236** | **319** | **236** | **226** |

Both 0.7.1 and 0.8 missed the same eight close targets. Six were in three pairs, two pairs spaced 165 ms apart in Shared 1 and Shared 6 and one spaced 125 ms apart in Horizon. Neither version triggered within 230 ms of those six peaks. One more target was in Shared 5. In Starfield the nearest 0.8 trigger was 56 ms early, just outside the 55 ms window. The scoring tolerance was left unchanged.

A dash indicates a passage with no close strong peaks. In the offscreen test, each of Silk, Starfield, Kaleidoscope, Spectrum, Horizon and Eclipse responded to all 161 matched strong peaks, including all 36 matched close peaks. All scenes use the same detector. These six render checks count as one timing result per passage.


### How to read the results

The strong reference selects local maxima in the top 5% of bass rises. The broader check uses the top 15% and includes the strong reference. Both compare a centred 25 ms RMS measurement in 5 ms steps against a moving average. The first 250 ms and final 155 ms are excluded from reference selection. Targets are more than 110 ms apart. A close attack is one with another target within 210 ms. Each target can match one trigger within ±55 ms. The tests keep the same timing rules as 0.7.1.

An unmatched trigger can be a genuine softer note or an event near a sample boundary. The reference can also pick a local maximum during a sustained sound. The results measure agreement with the reference. Only complete attack annotations can establish the true false-trigger rate for real music. See the [offline checker](../README.md#check-a-local-music-file) to score a labelled file.

Three detectors ran on the same temporary system output samples. Each started fresh per passage. The 24 kHz stereo samples were mixed to mono and linearly interpolated to 48 kHz. The native app runs continuously at the device rate. The [per-passage counts](Playback-0.8.csv) include both 160% and 150% sensitivity, timing differences, rapid unmatched triggers and double matches. No audio files were saved in the project.

Every passage also ran silently through all six Metal renderers at 60 simulated frames per second, using Glacier, 160% sensitivity and 135% intensity. At the first frame at least 22 ms after each matched trigger, the same scene was drawn with and without its beat signal. A visible response required a difference of at least 12/255 in one colour channel across more than 1% of the 400 × 240 image. This isolates the beat’s effect on the image. It does not measure speaker-to-display latency.

## Checking the earlier result

The [0.6 comparison](LiveResults-0.6.md) matched 12/12 close attacks during the six-scene run and 30/38 once all three additional passages were included. The [0.7.1 comparison](LiveResults-0.7.1.md) used different music. Its 82.6% came from 19 hits on 23 targets. The two percentages alone cannot establish a regression.

For a direct comparison, each version processed the same 1 ms bass power measurements from the nine passages behind 82.6%, at the original 150% sensitivity.

| Detector | Close strong peaks | All strong peaks | Unmatched triggers |
| --- | ---: | ---: | ---: |
| 0.5 | 17/23 | 172/191 | 117 |
| 0.6 | 19/23 | 175/191 | 93 |
| 0.7.0 | 19/23 | 182/191 | 98 |
| 0.7.1 | 19/23 | 183/191 | 98 |
| 0.8 | 21/23 | 185/191 | 94 |

These measurements informed development. Two matches were recovered, one in the Starfield passage and one in the third additional sample. The two remaining peaks were 115 ms apart on a repeating bass oscillation in the Starfield passage. The detector still rejects that pattern as a sustained sound. Without independent labels, it is unclear whether those are drum attacks.

On the nine older passages from the 0.6 report, 0.7.1 and 0.8 each matched 35/38 close targets. Unmatched triggers fell from 264 to 254. On the 18 initial 0.7 passages, both matched 29/37 and unmatched triggers rose from 551 to 552.

## What changed

- When strong bass masks a softer attack, the detector checks for agreement between the short RMS measurement and the smoothed bass level following a dip. When the bass level is falling steadily, the next hit can also register below the recent average.
- A new peak arriving within 140 ms needs a stronger rise. There is also a check for a short pickup after a gap. The minimum trigger spacing remains 88 ms. All scenes use the same 1 ms audio clock.
- Each sustained-tone comparison can begin as soon as enough samples have arrived for that period. This helps reject oscillations earlier in the passage.

## Controlled checks with known attack times

| Test at 48 kHz and 150% sensitivity unless varied | 0.7.1 | 0.8 |
| --- | ---: | ---: |
| Soft follow-ups 155–215 ms after a strong kick on varying bass | 1,152/1,344 | 1,236/1,344 |
| Alternating kicks, 100–205 ms | 5,753/5,760 | 5,753/5,760 |
| Alternating kicks, 125–325 ms | 5,758/5,760 | 5,758/5,760 |
| Isolated pairs, 104–205 ms | 3,456/3,456 | 3,456/3,456 |
| Extra triggers across these four tests | 0 | 0 |
| Unwanted repeats after 4,400 single kicks over sustained notes | 19 | 19 |
| Unwanted pulses on 1,300 sustained tone pairs after 500 ms | 89 | 0 |
| Repeats on 148 slowly varying tones at four sensitivities | 0 | 0 |

The new follow-up test varies 12 bass pitches, seven intervals, four softer levels and four phases of the bass envelope. All 1,344 leading kicks were detected in both versions. The test ignores the initial 100 ms before either kick and requires each trigger to fall within 36 ms of its own target. The remaining tests retain the [previous scoring rules](LiveResults-0.7.1.md#controlled-tests).

Run `make test`, `make stress` and `make render` to repeat the controlled checks. All passed on 0.8.

The sustained-pair check excludes startup. Across the first 51–500 ms of those 1,300 cases at 150% sensitivity, the pulse count fell from 1,329 to 1,194. At 160% sensitivity it fell from 1,332 to 1,197. The post-warm-up result at 160% was also 89 to zero. A tone pair can produce multiple pulses.
