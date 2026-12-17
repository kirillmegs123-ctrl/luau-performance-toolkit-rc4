# v0.3.0 engineering evidence

Local Windows desktop, i5-13400F / RTX 4060, Roblox Studio engine 0.751.0.7511587, 2026-12-17. This is one machine; no standalone Roblox Player result is included.

## validation

RC.2: Automatic graphics and default frame-rate menu setting; 6 crossover pairs per suite. The Studio log truncated the early raw-frame lines: complete pair summaries are available, but not a full replay for this run.
Viewport: 3044 x 1103; sample: 10 s; warm-up: 2 s; Pair-level metrics only.

| Suite | FPS A / B | P50 A / B (ms) | P95 A / B (ms) | P99 A / B (ms) | Paired median P95 delta (ms) | Interval (ms) | Result |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| sampler | 60.00 / 60.00 | 16.674 / 16.685 | 17.879 / 17.791 | 18.322 / 18.209 | -0.085 | -0.146 to 0.128 | within_budget |
| scene | 60.01 / 60.01 | 16.677 / 16.686 | 17.835 / 17.825 | 18.170 / 18.180 | -0.033 | -0.106 to 0.050 | within_budget |
| whole | 60.00 / 60.00 | 16.670 / 16.673 | 17.802 / 17.790 | 18.226 / 18.187 | -0.053 | -0.095 to 0.113 | within_budget |

[Machine-readable evidence](../examples/v3-validation-summary.json) and [HTML report](../examples/v3-validation.html).

## survey

RC.3: Manual quality (saved QualityLevel5, Studio toolbar Q10) with 120 FPS selected in the Studio play-client menu. This is an exploratory 2-pair survey; no decision-grade interval can be estimated. The complete raw intervals were replayed offline.
Viewport: 3044 x 1103; sample: 10 s; warm-up: 2 s; 14401 raw frame intervals.

| Suite | FPS A / B | P50 A / B (ms) | P95 A / B (ms) | P99 A / B (ms) | Paired median P95 delta (ms) | Interval (ms) | Result |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| background | 120.01 / 119.85 | 8.358 / 8.362 | 9.475 / 9.557 | 10.040 / 10.141 | +0.083 | not estimable | inconclusive |
| light-heavy | 120.01 / 119.89 | 8.346 / 8.357 | 9.547 / 9.434 | 10.043 / 10.075 | -0.114 | not estimable | inconclusive |
| medium-heavy | 120.00 / 120.00 | 8.343 / 8.360 | 9.610 / 9.487 | 10.113 / 10.011 | -0.123 | not estimable | inconclusive |

[Machine-readable evidence](../examples/v3-survey.json) and [HTML report](../examples/v3-survey.html).

## Interpretation

The validation tolerance was 0.5 ms P95. At six balanced pairs the discrete interval has 96.875% nominal coverage under the stated independence assumptions. A tiny negative delta does not mean the tool makes rendering faster. Distinguish the recorder-only control from the steady active tool; startup and final report latency were not included consistently. The RC.3 exporter-only change reduced log chunk length from 48 frames to 26.

The survey is descriptive: two pairs per contrast cannot substantiate a regression or no-regression claim. A setting of 120 FPS in the menu does not prove Studio actually ran at that cap. The paired measurements do not measure other hardware or real-world operating-system load.

No external publication or community usage is represented in these results. The legacy schema-2 evidence remains in a separate report.

## Graphics and FPS-menu spot checks

These same-route manual captures are descriptive (one sample per setting); no paired confidence interval is claimed. The manually observed cap selection is external to schema 1.

| Graphics setting | Menu limit | Mean FPS | P50 / P95 / P99 (ms) |
| --- | --- | ---: | ---: |
| Enum.SavedQualitySetting.QualityLevel5 | 120 | 119.99 | 8.336 / 9.584 / 10.202 |
| Enum.SavedQualitySetting.QualityLevel5 | 60 | 60.00 | 16.714 / 17.758 / 18.088 |
| Enum.SavedQualitySetting.Automatic | 60 | 60.00 | 16.645 / 17.822 / 18.383 |

[Exact stored spot checks](../examples/studio-config-probes.json).
