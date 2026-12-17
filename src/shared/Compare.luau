--!strict
-- Keep paired comparisons in one environment; return the median paired change.
local M={}
local function finite(v:any):boolean
    return type(v)=="number" and v==v and math.abs(v)<math.huge
end
local function present(a:any):boolean
    return type(a)=="table" and type(a.stats)=="table" and finite(a.stats.meanFps) and a.stats.meanFps>0
        and finite(a.stats.p95Ms) and a.stats.p95Ms>0 and finite(a.stats.low1Fps) and a.stats.low1Fps>0
        and type(a.profile)=="string" and type(a.route)=="boolean" and type(a.studio)=="boolean"
        and type(a.viewport)=="table" and finite(a.viewport[1]) and finite(a.viewport[2])
        and a.viewport[1]>0 and a.viewport[2]>0
end
function M.match(a:any,b:any):boolean
    return present(a) and present(b) and a.route==b.route and a.profile==b.profile and a.studio==b.studio
        and a.viewport[1]==b.viewport[1] and a.viewport[2]==b.viewport[2]
end
local function median(x:{number}):number
    table.sort(x)
    local n=#x
    local i=math.floor((n+1)/2)
    if n%2==1 then return x[i] end
    return x[i]/2+x[i+1]/2
end
function M.reduce(pairs:any)
    assert(type(pairs)=="table" and #pairs>0,"no A/B pairs found")
    local f,p,l={},{},{}
    local first
    local rejected=0
    for _,pair in ipairs(pairs) do
        if type(pair)=="table" and pair.schema==1 and M.match(pair.A,pair.B) and (not first or M.match(first,pair.A)) then
            first=first or pair.A
            table.insert(f,pair.B.stats.meanFps-pair.A.stats.meanFps)
            table.insert(p,pair.B.stats.p95Ms-pair.A.stats.p95Ms)
            table.insert(l,pair.B.stats.low1Fps-pair.A.stats.low1Fps)
        else rejected+=1 end
    end
    assert(#f>0,"no compatible A/B pairs")
    return {schema=1,pairs=#f,rejected=rejected,medianDeltaFps=median(f),medianDeltaP95Ms=median(p),medianDeltaLow1Fps=median(l)}
end
return M
