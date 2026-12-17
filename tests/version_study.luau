local M=require("../tools/VersionStudy")
local c={device="synthetic",studio=true,engine="fixture",route="route1",quality="fixed5",load="idle",seconds=10,warmup=2,fpsCap=60,viewport={1280,720}}
local function record(id,build,started,p95)
    return {id=id,build=build,started=started,ended=started+10,context=table.clone(c),
        stats={frames=600,seconds=10,meanFps=60,p50Ms=16,p95Ms=p95,p99Ms=p95+4}}
end
local function study()
    local pairs={}
    for i=1,6 do
        local bFirst=i%2==0
        local x=record("a"..i,"old",i*30+(if bFirst then 12 else 0),18)
        local y=record("b"..i,"new",i*30+(if bFirst then 0 else 12),20)
        pairs[i]={A=x,B=y,order=if bFirst then "BA" else "AB"}
    end
    return {schema="lpt/version-study/1",baseline="old",candidate="new",context=c,pairs=pairs}
end
assert(M.analyze(study(),0.5).result.verdict=="regression")
local s=study();s.pairs[2].order="AB";assert(not pcall(M.analyze,s,0.5))
s=study();s.pairs[3].A.context.quality="changed";assert(not pcall(M.analyze,s,0.5))
s=study();s.pairs[3].A.id="a1";assert(not pcall(M.analyze,s,0.5))
s=study();s.pairs={s.pairs[1],s.pairs[2]};assert(M.analyze(s,0.5).result.verdict=="inconclusive")
print("PASS: version regression, crossover order, changed context, duplicated evidence, low-power guard")
