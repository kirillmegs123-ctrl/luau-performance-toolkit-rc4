# v0.3.0 benchmark protocol

The measured event is `RunService.PreRender`; its positive intervals are client frame pacing, not standalone GPU time. P50/P95/P99 use nearest rank. Mean FPS is frame count divided by observed seconds. P99 can still be sensitive to a small number of frames. The first interval is discarded; the full boundary-crossing frame is included. Raw intervals are emitted after the full run in bounded chunks.

| Profile | Default sample / warm-up | Pairs per suite | Intended use |
| --- | ---: | ---: | --- |
| Validation | 10 s / 2 s | 6 | Full panel, sampler alone, shadows |
| Survey | 10 s / 2 s | 2 | Light/medium/heavy and controlled background work, exploratory |
| Precision | 25 s / 4 s | 8 | Full panel and shadows; tighter sampling with more repeats |
| Smoke | 8 s / 1 s | 2 | Test that the complete monitoring path is functional |

The export stores the run's actual selected profile and edited timing values. Built-in presets are version-controlled in `src/shared/Profiles.luau`. For a reusable custom preset, commit modifications to that module or archive the run metadata and re-enter its timing next time. The UI does not write persistent device settings.

## Comparisons

- **whole:** independent moving observer in both arms. A disables the manual monitoring LocalScript and removes its UI; B enables it, presents the full UI and runs its real capture callback and validation. Setup is before warm-up. Final sorting / JSON is reached but may fall outside the observer's window. End-to-end publish/report cost and the remaining laboratory harness are not measured by this comparison.
- **sampler:** same observer and route; B adds only the capture-buffer callback.
- **scene:** medium scene, A global shadows enabled; B disabled. This is diagnostic, not blanket advice to remove shadows.
- **light-heavy:** baseline geometry vs baseline plus 1,300 seeded blocks. **medium-heavy:** baseline plus 420 blocks vs baseline plus 1,300.
- **background:** medium scene; B adds a bounded 2 ms budget of client-side compute before simulation. It is not a test of another OS process, throttling or network load. A modest CPU task can fit inside the available frame budget.

Save hardware class, game version, engine build, viewport, graphics setting, power profile, FPS limit and any background processes in test notes. Search for piles near the cap interval (16.67 ms at 60 FPS) and compare frame times across several control runs. Do **not** infer a measured cap just from 60 FPS. Test automatic versus fixed quality at the same viewport and on the same device, logging the actual quality mode. Change settings only between captures. Repeat across sessions before generalizing.

The pairing interval assumes reasonably independent paired deltas. A single Studio session may have serial effects from rendering, garbage collection or device temperature. The regression guard only accepts decision thresholds preselected in milliseconds. Use its inconclusive verdict rather than treating a wide interval as a pass. Budget headroom is a descriptive target for observed P50/P95/P99, not guaranteed sustained FPS or certified device performance.
