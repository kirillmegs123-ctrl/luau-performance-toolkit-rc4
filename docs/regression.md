# Regression guard and frame budgets

The optional statistical guard consumes the same paired A/B metrics as schema 2; it does not change legacy decisions or the data schema. Run the normal context and pair validation first. For every validated pair compute B P95 minus A P95. Positive means B is slower.

The guard reports median paired P95 change and a two-sided distribution-free interval for the population median. Sort the n paired deltas; the interval endpoints are order statistics k and n−k+1. Choose the largest k with coverage at least the requested level (default 95%): 1−2×P[Binomial(n, 0.5)<k]. At n=6 this is [minimum, maximum] (96.875% coverage); at n=12, it is [third, tenth] (~96.14%). When no finite interval attains the level, the result is inconclusive, not evidence of no difference.

Choose a practical tolerance before observing data. With balanced AB/BA ordering and at least six pairs:
- Regression if the lower endpoint exceeds the positive tolerance.
- Improvement if the upper endpoint is below the negative tolerance.
- Within budget if the entire interval lies inside the closed tolerance band.
- Otherwise inconclusive. The interval is for the median paired effect, not a guarantee about every trial.

Coverage assumes independent pairs from a common test condition. Sequential runs on one device can be dependent due to heat, scheduling and persistent load. Balancing run order helps but does not restore independence or eliminate a variant-by-order effect. Treat one session as evidence on one test setup, not as population-wide assurance. Never pool different devices, routes, frame caps, quality modes or mismatched conditions for a single decision. Cross-device summaries are descriptive. Prespecify the metric and tolerance; testing many variants without correction inflates false positives.

Frame budgets use 1000 / target FPS (33.333… ms at 30 FPS, 16.666… ms at 60 FPS, and 8.333… ms at 120 FPS). P50/P95/P99 checks use unrounded percentiles. Passing P95 does not imply every frame meets budget, nor that the measured device or display can sustain the target under other conditions.
