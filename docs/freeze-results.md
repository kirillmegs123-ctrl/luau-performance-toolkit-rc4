# Feature-freeze evidence: Luau Performance Toolkit v0.3.0 RC.3

**Status: release candidate. No public release or stable tag.** The place binary and capture schema were frozen. Only the offline HTML reporter, documented evidence, and release checks changed.

## Exact RC.3 Studio Validation

Windows, Core i5-13400F / RTX 4060, Roblox Studio 0.751.0.7511587, viewport 3305 × 1103, automatic graphics. The export does not encode the cap; the observed mean was about 60 FPS. Three suites; six pairs each (three AB, three BA); 10 s measured and 2 s warm-up per condition. Luau and an independent Python implementation replayed **21,628 frame intervals** and agreed on the metrics, paired intervals and classifications.

| Contrast | Mean FPS A / B | P50 A / B, ms | P95 A / B, ms | P99 A / B, ms | Paired median Δ P95, ms | Interval, ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Whole active Toolkit | 60.00 / 60.01 | 16.670 / 16.670 | 17.809 / 17.856 | 18.210 / 18.318 | +0.0075 | −0.1273 to +0.2120 |
| Recording only | 60.00 / 60.01 | 16.670 / 16.657 | 17.836 / 17.811 | 18.277 / 18.156 | +0.0178 | −0.2968 to +0.1950 |
| Shadows on vs off | 60.00 / 60.00 | 16.663 / 16.655 | 17.814 / 17.804 | 18.204 / 18.282 | −0.0169 | −0.2161 to +0.2369 |

All three landed wholly inside the prespecified ±0.5 ms P95 tolerance. Nominal exact-sign coverage is 96.875% at six pairs under the independence assumption. Per-side medians need not subtract to the median paired change. These are frame intervals, not CPU/GPU timings. Both arms include the independent observer, and startup and export costs are not measured by this contrast. P95 around 17.8 ms exceeds the 60 FPS frame-time budget of 16.67 ms even though mean FPS is about 60.

[Raw capture](../examples/v3-final-validation.json) · [HTML report](../examples/v3-final-validation.html) · [Independent replay](../examples/v3-final-validation-replay.json)

![Actual Validation completion in Roblox Studio, cropped to the viewport](../examples/studio-freeze-screenshot.png)

## QA positive control and geometry variant

On a separate location compiled only for QA, B executed about 24 ms of bounded local compute in a PreRender callback. A and B used the same route. Six balanced pairs, 8 s measured / 2 s warm-up, 3044 × 1103, automatic graphics. There was no injected code in the publicly intended RC place. Mean FPS fell from **60.00 to 35.71**. Paired P95 change was **+11.115 ms**, interval **[+10.825, +11.386] ms**. Regression Guard returned **regression**, exit 1.

With no injected workload, comparing 420 vs 1,300 generated workload parts inside the same QA place gave **+0.121 ms** paired P95, interval **[−0.039, +0.254] ms**, within this tolerance. The two QA series contain **10,364 replayed intervals**. Two separately built, byte-reproducible map variants are included for future independent testing; a completed crossover across those separate binaries is **not** claimed.

[QA raw data](../examples/freeze-qa-raw.json) · [Positive control decision](../examples/guard-control-verdict.json) · [Geometry decision](../examples/guard-map-revision-verdict.json)

## Audit and release criteria

- Rojo 7.7.1 produced two byte-identical rebuilds of the RC.3 place. Automated Luau suites, place inventory and Python HTML tests passed locally.
- The HTML renderer separates FPS caps and rejects contradictory metadata within a session. Escaped text and CSP prevent active page content; invalid Unicode does not leave an empty report. Full visual browser testing was not completed.
- The demo is procedural, ships no third-party runtime dependency, and retains the MIT license. The reviewed package excludes private project source, proprietary assets, credentials, and full Studio logs.
- The included Actions workflow replays final Validation, the previous Survey, and the QA raw capture. Local checks were run; GitHub-hosted CI was not.
- Prior cap/quality spot checks are [documented separately](v3-results.md). Second-device results, standalone Roblox Player, and a complete separate-binary comparison are outstanding. Those gaps and lack of GitHub write authorization preclude a stable designation.
- [Official sign-in procedure and criteria for a stable tag](feature-freeze.md). No credentials were requested and nothing was published.
