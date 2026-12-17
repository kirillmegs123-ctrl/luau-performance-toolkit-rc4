local R=require("../src/shared/Compare")
local function sample(fps,p95)
    return {stats={meanFps=fps,p95Ms=p95,low1Fps=fps/2},profile="QualityLevel5",viewport={1280,720},studio=true,route=true}
end
local function pair(fps)
    return {A=sample(60,22),B=sample(fps,18),schema=1}
end
local x=R.reduce({pair(65),pair(80),pair(70)})
assert(x.medianDeltaFps==10 and x.medianDeltaP95Ms==-4 and x.medianDeltaLow1Fps==5 and x.rejected==0)
print("PASS median paired deltas")
local bad=pair(500);bad.B.viewport={1440,900}
x=R.reduce({pair(61),bad});assert(x.pairs==1 and x.rejected==1 and x.medianDeltaFps==1)
print("PASS rejects mismatched captures")
local other=pair(450);other.A.studio=false;other.B.studio=false
x=R.reduce({pair(70),other});assert(x.pairs==1 and x.rejected==1)
print("PASS does not mix Studio and published client pairs")
assert(not pcall(R.reduce,{bad}));assert(not pcall(R.reduce,{}))
print("PASS rejects inputs with no comparable pair")
