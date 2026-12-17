# Regression Guard: tolerance boundary checks

These are deterministic synthetic inputs for the existing classifier, not new Roblox frame captures. The guard uses a prespecified +0.5 ms P95 tolerance with six balanced pairs. Run: `lune run tests/guard_sensitivity`.

| Fixture: paired P95 changes | Decision |
| --- | --- |
| All zero | within_budget |
| All below +0.50 ms (up to +0.49 ms) | within_budget |
| Exactly +0.50 ms in every pair | within_budget |
| +0.49 to +0.51 ms, crossing the boundary | inconclusive |
| Five pairs at +0.51 ms and one at +0.49 ms | inconclusive |
| All six at +0.51 ms | regression |
| One +5 ms spike, five unchanged pairs | inconclusive |
| All six at −0.51 ms | improvement |

With six balanced pairs, the interval spans the smallest and largest paired deltas. This rule protects against single-pair noise but may miss weak or variable effects. Enumerating all 64 exceedance patterns in an illustrative independent-pair model gives 1/64 one-sided alarms (1.5625%) when each pair independently exceeds the tolerance with probability 0.5. If that probability is 0.75, the modeled detection probability is 17.7979%. Neither number is an empirical Roblox error rate; real pairs may be correlated.

See [the real positive control and demo results](freeze-results.md) separately.
