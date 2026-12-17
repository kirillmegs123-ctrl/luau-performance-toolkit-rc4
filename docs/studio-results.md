# Roblox Studio results

Two local Roblox Studio Play sessions on 2026-12-17. Six paired trials per suite (three AB, three BA), five seconds per condition after 1.5 s of warm-up. These are client frame intervals, not CPU/GPU timings.

- Platform: Windows desktop
- CPU: 13th Gen Intel(R) Core(TM) i5-13400F
- GPU: NVIDIA GeForce RTX 4060
- Studio engine: 0.751.0.7511587
- Saved graphics setting: Automatic; runtime quality was not readable.

## Play session 1

Viewport: 3044 x 1103.

| Suite | Variant | Mean FPS | P50 ms | P95 ms | P99 ms |
| --- | --- | ---: | ---: | ---: | ---: |
| Scene | A: shadows on | 60.01 | 16.689 | 17.879 | 18.199 |
| Scene | B: shadows off | 60.00 | 16.682 | 17.787 | 18.200 |
| Scene | Median paired B - A | 0.00 | -0.010 | -0.062 | -0.084 |
| Overhead | A: no sampler | 60.00 | 16.672 | 17.873 | 18.301 |
| Overhead | B: sampler running | 60.01 | 16.672 | 17.880 | 18.308 |
| Overhead | Median paired B - A | +0.01 | -0.008 | +0.016 | +0.076 |

Scene: P95 paired range -0.249 to -0.007 ms; verdict: within_budget.
Overhead: P95 paired range -0.101 to 0.248 ms; verdict: within_budget.

See the [session 1 per-pair data](../examples/studio-pairs.json).

## Play session 2

Viewport: 3305 x 1103.

| Suite | Variant | Mean FPS | P50 ms | P95 ms | P99 ms |
| --- | --- | ---: | ---: | ---: | ---: |
| Scene | A: shadows on | 60.00 | 16.689 | 17.797 | 18.181 |
| Scene | B: shadows off | 60.00 | 16.691 | 17.924 | 18.257 |
| Scene | Median paired B - A | 0.00 | -0.011 | +0.118 | +0.117 |
| Overhead | A: no sampler | 60.00 | 16.660 | 17.787 | 18.272 |
| Overhead | B: sampler running | 60.01 | 16.660 | 17.884 | 18.239 |
| Overhead | Median paired B - A | 0.00 | -0.028 | +0.051 | +0.023 |

Scene: P95 paired range -0.007 to 0.277 ms; verdict: within_budget.
Overhead: P95 paired range -0.073 to 0.288 ms; verdict: within_budget.

See the [session 2 per-pair data](../examples/studio-pairs-repeat.json).

## Limits

The tolerance was 0.5 ms P95. The sessions are reported separately because the Studio viewport changed between them. Near-constant FPS may be limited by Studio pacing. “Within budget” is not proof of zero cost. No second hardware device or standalone Roblox client was tested.

The data bundle contains only the tagged metrics, not general Studio logs. The candidate kept two known Studio analyzer warnings (the manual panel optional sample inference and the deprecated engine-version global); neither blocked Play. The exact place artifact is pinned below.

SHA-256: 2e48d63b09c13592c2471afafc7147071a5b101eec8531ccdeb99da99b2068a3
