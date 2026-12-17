--!strict
-- Distribution-free confidence interval for the median paired P95 change.
local Regression = {}

local function finite(n: any): boolean
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end

function Regression.analyze(pairs: any, toleranceMs: number, requested: number?)
    local confidence = requested or 0.95
    assert(finite(confidence) and confidence > 0.5 and confidence <= 0.999, "confidence must be in (0.5, 0.999]")
    assert(finite(toleranceMs) and toleranceMs >= 0 and toleranceMs <= 1000, "invalid tolerance")
    assert(type(pairs) == "table" and #pairs >= 1 and #pairs <= 100, "expected 1 to 100 pairs")
    local deltas: {number} = {}
    local ab, ba = 0, 0
    for _, pair in ipairs(pairs) do
        assert(type(pair) == "table" and (pair.order == "AB" or pair.order == "BA"), "invalid pair order")
        assert(type(pair.A) == "table" and type(pair.B) == "table", "missing pair metrics")
        local a, b = pair.A.p95Ms, pair.B.p95Ms
        assert(finite(a) and finite(b) and a > 0 and b > 0, "invalid P95")
        if pair.order == "AB" then ab += 1 else ba += 1 end
        table.insert(deltas, b - a)
    end
    table.sort(deltas)
    local n = #deltas
    local center = deltas[math.floor((n + 1) / 2)] / 2 + deltas[math.ceil((n + 1) / 2)] / 2
    -- For order statistics [X_(k), X_(n-k+1)], noncoverage is at most 2*P(Bin(n, 1/2)<k).
    local mass, tail = 2 ^ (-n), 0
    local interval = nil
    for k = 1, math.floor(n / 2) do
        tail += mass
        local coverage = 1 - 2 * tail
        if coverage < confidence then break end
        interval = {lowMs = deltas[k], highMs = deltas[n - k + 1], coverage = coverage}
        mass *= (n - k + 1) / k
    end

    local verdict, reason = "inconclusive", "interval crosses a practical boundary"
    if n < 6 or not interval then
        reason = "not enough pairs for the requested confidence"
    elseif ab ~= ba then
        reason = "AB/BA order is not balanced"
    elseif interval.lowMs > toleranceMs then
        verdict, reason = "regression", "interval entirely above the positive tolerance"
    elseif interval.highMs < -toleranceMs then
        verdict, reason = "improvement", "interval entirely below the negative tolerance"
    elseif interval.lowMs >= -toleranceMs and interval.highMs <= toleranceMs then
        verdict, reason = "within_budget", "interval contained in the practical equivalence band"
    end
    return {method = "exact-sign-median-v1", pairs = n, ab = ab, ba = ba, verdict = verdict, reason = reason,
        toleranceMs = toleranceMs, confidenceRequested = confidence, medianDeltaP95Ms = center, interval = interval}
end

function Regression.budget(stats: any, targetFps: number)
    assert(targetFps == 30 or targetFps == 60 or targetFps == 120, "target must be 30, 60 or 120 FPS")
    assert(type(stats) == "table", "missing metrics")
    local p50, p95, p99 = stats.p50Ms, stats.p95Ms, stats.p99Ms
    assert(finite(p50) and finite(p95) and finite(p99) and p50 > 0 and p50 <= p95 and p95 <= p99,
        "invalid percentiles")
    local threshold = 1000 / targetFps
    return {targetFps = targetFps, budgetMs = threshold, p50Within = p50 <= threshold, p95Within = p95 <= threshold,
        p99Within = p99 <= threshold, p95HeadroomMs = threshold - p95}
end
return Regression