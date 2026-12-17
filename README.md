# Luau Performance Toolkit

A local benchmark for **Roblox Studio**. Run the same route twice, collect frame intervals, and distinguish an actionable P95 regression from ordinary noise. Designed for pre-release testing; use Roblox’s MicroProfiler to investigate causes.

**v0.3.0-rc.3** is a release candidate. Studio results are not standalone Roblox Player results. See the [feature freeze and release criteria](docs/feature-freeze.md), [engineering evidence](docs/freeze-results.md), and the [interactive report](examples/v3-final-validation.html).

## Quick Start

1. Extract the archive. Open `dist/FrameTimeLab-v0.3.0-rc.3.rbxl` in Roblox Studio via **File → Open from File**.
2. Press **Play** (F5), not **Run**. Wait for the scene, the profile panel, and the manual sampler.
3. Choose **Validation**, **Survey**, **Precision**, or **Smoke** with the profile button. The two boxes set the sampling duration and warm-up in seconds (8–60 and 0–12, whole seconds). Keep Studio focused and keep graphics, viewport, and workload unchanged during the run.
4. Save only the tagged `[LPT_V3]`, `[LPT_RAW]` and `[LPT_V3_DONE]` lines to a text file. Use one complete session per input. The extract command refuses missing pairs, conflicting conditions, and partially copied frame data.

```sh
lune run tools/v3 extract studio-output.txt run.json
lune run tools/v3 verify run.json
lune run tools/v3 describe run.json
lune run tools/v3 check run.json whole 0.5
lune run tools/v3 rows run.json report-rows.json
python3 tools/report.py report-rows.json report.html
```

All commands are local. Exit codes for the regression gate: 0 = success/improvement/within tolerance, 1 = regression, 2 = invalid or inconclusive. The dashboard groups environments without pooling devices. Provide meaningful anonymized device labels where known; resolution alone does not identify hardware.

## Why this toolkit

- **Controlled measurement:** balanced AB/BA ordering, parameterized warm-up, one procedural route and exact per-frame replay.
- **Practical decisions:** interval estimates around the paired P95 change, client-frame budgets at 30/60/120 FPS, and a separate guard for genuinely interleaved runs across builds.
- **Transparent overhead:** compare capture-only costs and the complete active monitoring panel against an independent observer. Neither measures the cost of the independent observer itself.
- **Portable evidence:** local JSON, readable HTML with expandable tables, and automated checks over stored data. No production telemetry dependency.

See [protocol and limitations](docs/protocol-v3.md), [API and formats](docs/api.md), [statistics](docs/regression.md), [recorded runs](docs/v3-results.md), [maintainer release steps](docs/release.md), [security](SECURITY.md), and the [changelog](CHANGELOG.md). Legacy schema-1 and schema-2 tools remain available through `tools/compare` and `tools/gate`.

## Read the numbers before deciding

- **Average FPS** is captured frames divided by the recorded time. It is not the average of instantaneous FPS values.
- **P50** is the median frame interval. **P95** and **P99** describe the slow tail: about 95% or 99% of captured intervals are no longer than the corresponding value. Read these in milliseconds; lower is better. P99 can change noticeably in a short capture.
- **Regression Guard** compares paired P95 changes (B minus A) with a tolerance you set before the run. The guard reports a regression only if the whole interval is above that tolerance. An inconclusive result means the data did not justify a verdict; it is not a pass. A frame cap can hide a change. Keep route, viewport, graphics, cap, device and focus comparable.

Use this Toolkit to ask **whether** a repeatable scenario changed across builds. Use Roblox's [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler) to investigate engine work behind frame spikes, or [Script Profiler](https://create.roblox.com/docs/studio/optimization/scriptprofiler) to identify costly Luau functions. The Toolkit does not attribute costs to CPU/GPU tasks, optimize code automatically, or promise a gain in FPS.

## Scope of the preview

The demo and capture interface are intentionally Studio-only. Standalone Roblox Player, production telemetry and cross-device performance are not supported or validated by this candidate. See the [real Studio results](docs/freeze-results.md), [boundary tests for the guard](docs/guard-sensitivity.md), and [final preparation checks](docs/final-preparation.md). The boundary tests are synthetic software tests, not Roblox measurements.

## Verify from source

Use [Rojo 7.7.1](https://github.com/rojo-rbx/rojo/releases/tag/v7.7.1), [Lune 0.11.0](https://github.com/lune-org/lune/releases/tag/v0.11.0), and Python 3.10+.

```sh
rojo build -o dist/FrameTimeLab-v0.3.0-rc.3.rbxl
lune run tests/verify_place
lune run tests/capture_v3
lune run tests/regression
lune run tests/version_study
python3 -B -m unittest discover -s tests -p test_report.py
```

Runtime dependency-free. MIT licensed. This project is not affiliated with Roblox.
