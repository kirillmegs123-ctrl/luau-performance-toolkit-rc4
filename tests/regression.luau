local R = require("../tools/Regression")
local function rows(deltas, unbalanced)
    local result = {}
    for i, d in ipairs(deltas) do
        result[i] = {A={p95Ms=10}, B={p95Ms=10+d}, order=if not unbalanced and i%2==0 then "BA" else "AB"}
    end
    return result
end
local v = R.analyze(rows({1,1,1,2,2,2}), 0.5)
assert(v.verdict == "regression" and v.interval.lowMs==1 and v.interval.highMs==2)
assert(v.interval.coverage==0.96875 and v.medianDeltaP95Ms==1.5)
assert(R.analyze(rows({-1,-1,-1,-2,-2,-2}), 0.5).verdict=="improvement")
assert(R.analyze(rows({0,0,0,0,0,0.5}), 0.5).verdict=="within_budget")
assert(R.analyze(rows({0,0,0,1,1,1}), 0.5).verdict=="inconclusive")
assert(R.analyze(rows({1,1,1,1,1,1}, true), 0.5).verdict=="inconclusive")
assert(R.analyze(rows({1,1,1,1}), 0.5).interval==nil)
assert(R.analyze(rows({1,1,1,1,1,1}), 0.5, 0.99).interval==nil)
v=R.analyze(rows({1,2,3,4,5,6,7,8,9,10,11,12}), 0)
assert(v.interval.lowMs==3 and v.interval.highMs==10 and v.interval.coverage==0.96142578125)
assert(not pcall(R.analyze, rows({0/0}), 0.5))
assert(not pcall(R.analyze, rows({1,1,1,1,1,1}), 0.5, math.huge))
local t={p50Ms=8,p95Ms=1000/60,p99Ms=20}
assert(R.budget(t, 30).p99Within)
assert(R.budget(t, 60).p95Within and R.budget(t, 60).p95HeadroomMs == 0)
assert(not R.budget(t, 120).p95Within)
assert(not pcall(R.budget, t, 144))
print("PASS: Regression guard and frame budget")
