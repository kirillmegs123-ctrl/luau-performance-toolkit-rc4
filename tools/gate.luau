-- Run with Lune: lune run tools/gate <scene|overhead> <budget-ms> <json-or-log>
local fs=require("@lune/fs")
local serde=require("@lune/serde")
local process=require("@lune/process")
local Gate=require("../src/shared/Gate")
local suite,budgetText,path=table.unpack(process.args)
local budget=tonumber(budgetText)
local function fail(message)
    print("lpt gate: "..tostring(message))
    process.exit(2)
end
if (suite~="scene" and suite~="overhead") or not budget or budget<0 or budget>1000 or not path or #process.args~=3 then
    fail("usage: lune run tools/gate <scene|overhead> <budget-ms> <json-or-log>")
end
local function run()
    local meta=fs.metadata(path)
    assert(meta and meta.kind=="file" and meta.size<=5*1024*1024,"expected a file up to 5 MiB")
    local raw=fs.readFile(path)
    local matches={}
    local function ingest(row)
        assert(type(row)=="table" and row.schema==2 and (row.run=="scene" or row.run=="overhead"),"invalid report schema or suite")
        if row.run==suite then table.insert(matches,row) end
    end
    if raw:match("^%s*%[?%s*{") and not raw:find("[LPT_PAIR]",1,true) then
        local decoded=serde.decode("json",raw)
        if decoded.schema==2 and decoded.suites then
            local selected=assert(decoded.suites[suite],"missing suite")
            for i,pair in ipairs(selected.pairs) do
                ingest({schema=2,run=suite,index=i,route=decoded.route,seconds=decoded.seconds,warmup=decoded.warmup,
                    engine=decoded.engine,quality=decoded.quality,viewport=decoded.viewport,studio=decoded.studio,pair=pair})
            end
        elseif decoded.schema==2 then ingest(decoded)
        else for _,row in ipairs(decoded) do ingest(row) end end
    else
        for line in raw:gmatch("[^\r\n]+") do
            local payload=line:match("%[LPT_PAIR%]%s+({.*})")
            if payload then ingest(serde.decode("json",payload)) end
        end
    end
    assert(#matches>=2 and #matches<=100,"expected 2 to 100 pairs for the selected suite")
    local first=matches[1]
    local pairs,seen={},{}
    for _,row in ipairs(matches) do
        assert(type(row.index)=="number" and row.index%1==0 and row.index>=1 and row.index<=#matches and not seen[row.index],
            "missing or duplicate index; provide one run at a time")
        seen[row.index]=true
        for _,key in {"route","engine","quality"} do
            assert(type(row[key])=="string" and #row[key]>0 and #row[key]<=128 and first[key]==row[key],key.." mismatch")
        end
        assert(row.studio==true and type(row.seconds)=="number" and row.seconds>=1 and row.seconds<=120 and first.seconds==row.seconds and
            type(row.warmup)=="number" and row.warmup>=0 and row.warmup<=120 and first.warmup==row.warmup,"capture context mismatch")
        assert(type(row.viewport)=="table" and #row.viewport==2,"missing viewport")
        for i=1,2 do
            assert(type(row.viewport[i])=="number" and row.viewport[i]>0 and row.viewport[i]<=32768 and first.viewport[i]==row.viewport[i],"viewport mismatch")
        end
        assert(type(row.pair)=="table","missing pair")
        for _,key in {"A","B"} do
            local stats=row.pair[key]
            assert(type(stats)=="table" and type(stats.seconds)=="number" and stats.seconds>=row.seconds and stats.seconds<=row.seconds+1,
                "capture outside expected interval")
        end
        pairs[row.index]=row.pair
    end
    return Gate.analyze(pairs,budget)
end
local ok,result=pcall(run)
if not ok then fail(result) end
print(serde.encode("json",result,true))
if result.verdict=="regression" then process.exit(1) end
if result.verdict=="inconclusive" then process.exit(2) end
