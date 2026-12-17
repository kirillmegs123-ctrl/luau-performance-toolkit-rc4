local Gate=require("../src/shared/Gate")
local function sample(p)
    return {frames=300,seconds=5,meanFps=60,p50Ms=14,p95Ms=p,p99Ms=p+1}
end
local function run(deltas,unbalanced)
    local pairs={}
    for i,delta in ipairs(deltas) do
        pairs[i]={order=if not unbalanced and i%2==0 then "BA" else "AB",A=sample(18),B=sample(18+delta)}
    end
    return Gate.analyze(pairs,.5)
end
assert(run({1,1,1,1,1,0}).verdict=="regression")
assert(run({-1,-1,-1,-1,-1,0}).verdict=="improvement")
assert(run({0,0,0,0,0,1}).verdict=="within_budget")
assert(run({1,-1,1,-1,1,-1}).verdict=="inconclusive")
assert(run({.2,.2}).verdict=="inconclusive")
assert(run({0,0,0,0,0,0},true).verdict=="inconclusive")
assert(run({1,-1,2,-2,3,-3}).medianDelta.p95Ms==0)
assert(not pcall(run,{1,0/0}))
assert(not pcall(run,{1,-10}))
assert(not pcall(Gate.analyze,{},.5))
print("PASS: 10 gate assertions")
