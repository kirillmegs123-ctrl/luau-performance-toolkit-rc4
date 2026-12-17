--!strict
local Gate={}
local fields={"meanFps","p50Ms","p95Ms","p99Ms"}
local function valid(n:any):boolean return type(n)=="number" and n>0 and n<math.huge end
local function midpoint(v:{number}):number
    table.sort(v)
    local n=#v
    return (v[math.floor((n+1)/2)]+v[math.ceil((n+1)/2)])/2
end
function Gate.analyze(pairs:any,budget:number):any
    assert(type(pairs)=="table" and #pairs>=2 and #pairs<=100,"expected 2 to 100 pairs")
    assert(type(budget)=="number" and budget>=0 and budget<=1000,"invalid P95 budget")
    local a,b,d={},{},{}
    for _,field in fields do a[field]={};b[field]={};d[field]={} end
    local ab,ba=0,0
    for _,pair in ipairs(pairs) do
        assert(type(pair)=="table" and (pair.order=="AB" or pair.order=="BA"),"invalid paired order")
        assert(type(pair.A)=="table" and type(pair.B)=="table","missing metrics")
        if pair.order=="AB" then ab+=1 else ba+=1 end
        for _,v in {pair.A,pair.B} do
            assert(valid(v.frames) and v.frames%1==0 and v.frames<=50000,"invalid frame count")
            assert(valid(v.seconds),"invalid durations")
            assert(valid(v.meanFps) and math.abs(v.meanFps-v.frames/v.seconds)<0.001,"inconsistent FPS")
            assert(valid(v.p50Ms) and valid(v.p95Ms) and valid(v.p99Ms) and v.p50Ms<=v.p95Ms and v.p95Ms<=v.p99Ms,"invalid percentiles")
        end
        for _,field in fields do
            table.insert(a[field],pair.A[field]);table.insert(b[field],pair.B[field])
            table.insert(d[field],pair.B[field]-pair.A[field])
        end
    end
    local medianA,medianB,delta,spread={},{},{},{}
    for _,field in fields do
        medianA[field]=midpoint(a[field]);medianB[field]=midpoint(b[field]);delta[field]=midpoint(d[field])
        local n=#d[field];spread[field]={d[field][1],d[field][n]}
    end
    local regression,improvement,within=0,0,0
    for _,v in d.p95Ms do
        if v>budget then regression+=1 elseif v< -budget then improvement+=1 else within+=1 end
    end
    local required=math.ceil(#pairs*0.8)
    local verdict="inconclusive"
    if #pairs>=6 and ab==ba then
        if regression>=required then verdict="regression"
        elseif improvement>=required then verdict="improvement"
        elseif within>=required then verdict="within_budget" end
    end
    return {pairs=#pairs,ab=ab,ba=ba,medianA=medianA,medianB=medianB,medianDelta=delta,
        deltaRange=spread,p95BudgetMs=budget,verdict=verdict}
end
return Gate
