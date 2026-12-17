# API, exports and compatibility

## Pure Luau

- `Metrics.summarize({dtSeconds...})` returns frame count, sampled seconds, average FPS, P50/P95/P99, worst 1% equivalent FPS, spike counts and maximum frame time.
- `Capture.new(seconds)` / `Capture.add(capture, dtSeconds)` / `Capture.cancel(capture)` manage a bounded buffer; an invalid interval fails closed.
- `Profiles.resolve(id, seconds, warmup)` validates concrete benchmark timings and returns the selected suite plan.
- `Regression.analyze(pairs, toleranceMs, confidence?)` and `Regression.budget(stats, targetFps)` are offline modules in `tools/`.
- `VersionStudy.analyze(study, toleranceMs)` accepts explicitly interleaved build captures. It validates metadata, chronology, and reuse; it does not authenticate source logs.

Only the original manual tool and shared Roblox modules are needed for custom Studio installs. Do not copy the demo workload or automations into a production place. The Roblox studio-only guard remains in place.

## Saved formats

| Format | Reader | Guarantees |
| --- | --- | --- |
| Schema 1 / `[LPT]` | `tools/compare` | Legacy manual A/B |
| Schema 2 / `[LPT_PAIR]` | `tools/gate`, `tools/report.py` | Legacy pair metadata; no run identifier |
| Schema 3 / `[LPT_V3]` | `tools/v3`, `tools/report.py` after row export | Session UUID, expected suite count, profile, context and tagged completion |
| `lpt/version-study/1` | `tools/version_guard` | Caller-declared AB/BA chronology across actual builds |

Schema 3 extraction verifies that every interval reproduces the saved counts and numerical metrics. Summary rows used only for HTML are descriptive and cannot prove raw provenance. Schema 2 cannot reliably detect splicing across equal-metadata sessions; preserve each original run separately.

## Compare game builds honestly

```sh
lune run tools/version_guard version-study.json 0.5
```

Collect alternating baseline/candidate and candidate/baseline trials against the same anonymized device, engine, viewport, route, graphics and background load. Store real capture start/end times on one monotonic timeline; the guard rejects overlaps, a mismatched declared order, reused capture IDs and any mixed metadata. It refuses to decide without a sufficiently large, balanced series. Typing build labels into two independent batch summaries does not make them paired evidence.

A study has top-level `schema`, distinct baseline/candidate build labels, a `context` object and `pairs`. Context: `device`, `engine`, `route`, `quality`, `load` descriptive labels, `studio` boolean, `viewport: [width,height]`, `seconds`, `warmup`, and `fpsCap` (target or "unknown"). Each pair contains `order` and `A/B`. Each arm has `id`, `build`, `started`, `ended`, its identical `context`, and `stats` with frames, seconds, meanFps, p50Ms, p95Ms, p99Ms. The version guard is an offline analysis tool, not a Roblox switcher or continuous profiler.

The schema-3 decision command requires full raw-interval verification. A preserved summary-only session can still be described or rendered but does not pass the decision gate.
