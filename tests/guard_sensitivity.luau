-- Synthetic deterministic fixtures; no latency in this file was measured in Roblox.
local R=require("../tools/Regression")
local function sample(values)
    local p={}
    for i,d in ipairs(values) do
        p[i]={order=if i%2==1 then "AB" else "BA",A={p95Ms=16},B={p95Ms=16+d}}
    end
    return R.analyze(p,0.5)
end
local fixtures={
    {"null",{0,0,0,0,0,0},"within_budget"},
    {"below",{0.40,0.42,0.43,0.44,0.46,0.49},"within_budget"},
    {"boundary",{0.5,0.5,0.5,0.5,0.5,0.5},"within_budget"},
    {"near-straddle",{0.49,0.49,0.5,0.5,0.51,0.51},"inconclusive"},
    {"one-below",{0.49,0.51,0.51,0.51,0.51,0.51},"inconclusive"},
    {"just-above",{0.51,0.51,0.51,0.51,0.51,0.51},"regression"},
    {"one-outlier",{0,0,0,0,0,5},"inconclusive"},
    {"mirror",{-.51,-.51,-.51,-.51,-.51,-.51},"improvement"},
}
for _,f in ipairs(fixtures) do
    local actual=sample(f[2])
    assert(actual.verdict==f[3], f[1].." expected "..f[3].." got "..actual.verdict)
    print(f[1],actual.verdict)
end
-- Enumerate every iid binary outcome, weighting by the stated Bernoulli model.
-- Boundary-null median 0.5 between 0.49 and 0.51, exactly half on either side.
-- Alternative median 0.51, with 75% of observed paired deltas above tolerance.
for _,p in ipairs({0.5,0.75}) do
    local mass, positives = 0,0
    for mask=0,63 do
        local n,values=0,{}
        for i=1,6 do
            local set=bit32.btest(mask,2^(i-1))
            if set then n+=1 end
            values[i]=if set then 0.51 else 0.49
        end
        if sample(values).verdict=="regression" then
            mass+=p^n*(1-p)^(6-n)
            positives+=1
        end
    end
    assert(positives==1 and math.abs(mass-p^6)<1e-14)
    print(string.format("six-pair iid model p=%.2f: positive patterns %d/64; regression probability %.9f",p,positives,mass))
end
