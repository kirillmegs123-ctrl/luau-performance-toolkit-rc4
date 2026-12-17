# v0.3.0-rc.4 - Privacy maintenance candidate

RC.4 replaces RC.3. The Git history and distribution metadata were sanitized, changing commit IDs. No Toolkit features, data formats, demo binaries, or captured benchmark data changed. The results below are retained RC.3 measurements, not new runs.

Luau Performance Toolkit is a local benchmark for comparing client frame pacing on a repeatable Roblox Studio route. It reports mean FPS and P50/P95/P99 frame intervals and offers a conservative, configurable paired regression check. It complements Roblox's diagnostic profilers rather than replacing them.

## Included

- Deterministic Studio demo, reproducible capture workflow and inspectable HTML and JSON.
- Complete RC.3 Validation on a Windows Studio workstation: 18 paired comparisons and 21,628 independently replayed frame intervals.
- A separate QA positive control detected a +11.115 ms change in paired P95. The smaller guard boundary tests use labeled synthetic data, not live performance evidence.
- MIT license, English Quick Start, raw trial data and package SHA-256.

## Known limitations

This is not a stable tag. The in-game capture panel is Studio-only. Standalone Roblox Player and a second physical device are not validated; a second device is not a prerequisite for a clearly labeled preview. The two separately built QA places are provided for cross-build checks. See the engineering evidence for which live tests completed. Do not interpret workstation results as a guaranteed frame-rate change. The offline report was manually exercised with real data and a labeled 1,000-pair stress fixture. Check actual GitHub Actions for the exact candidate commit; local results are not a hosted CI result.

See [benchmark evidence](docs/freeze-results.md), [statistical boundaries](docs/guard-sensitivity.md) and [maintainer checklist](docs/feature-freeze.md).
