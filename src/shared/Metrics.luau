--!strict
-- Pure math. Frame durations are seconds on input and milliseconds in reports.
local Metrics = {}
export type Stats = {
    frames: number, seconds: number, meanFps: number, low1Fps: number,
    p50Ms: number, p95Ms: number, p99Ms: number, maxMs: number,
    over33Ms: number, over50Ms: number,
}
local LIMIT=50000
function Metrics.valid(dt: any): boolean
    return type(dt)=="number" and dt>0 and dt<math.huge
end
function Metrics.summarize(samples: {number}): Stats
    local n=#samples
    assert(n>0 and n<=LIMIT,"expected 1–50000 frame durations")
    local durations=table.create(n,0)
    local elapsed,over33,over50=0,0,0
    for i, dt in ipairs(samples) do
        assert(Metrics.valid(dt),"non-finite or non-positive frame duration")
        elapsed+=dt
        local ms=dt*1000
        assert(ms<math.huge and elapsed<math.huge,"frame duration overflow")
        durations[i]=ms
        if ms>1000/30 then over33+=1 end
        if ms>50 then over50+=1 end
    end
    table.sort(durations)
    local function q(p: number): number return durations[math.max(1,math.ceil(p*n))] end
    local k=math.max(1,math.ceil(n*.01))
    local tail=0
    for i=n-k+1,n do tail+=durations[i] end
    return {
        frames=n, seconds=elapsed, meanFps=n/elapsed, low1Fps=1000*(k/tail),
        p50Ms=q(.50), p95Ms=q(.95), p99Ms=q(.99), maxMs=durations[n],
        over33Ms=over33,over50Ms=over50,
    }
end
return Metrics
