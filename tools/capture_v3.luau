-- Offline schema-3 validation and frame replay. No engine services.
local serde=require("@lune/serde")
local Metrics=require("../src/shared/Metrics")
local R={}
local function integer(x,lo,hi) return type(x)=="number" and x%1==0 and x>=lo and x<=hi end
local function number(x,lo,hi) return type(x)=="number" and x>=lo and x<=hi end
local function bounded(x) return type(x)=="string" and #x>0 and #x<=128 end
local function guid(x) return type(x)=="string" and #x==36 and x:match("^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$")~=nil end
local metrics={"frames","seconds","meanFps","low1Fps","p50Ms","p95Ms","p99Ms","maxMs","over33Ms","over50Ms"}
function R.validate(document)
    local done,rows=document.complete,document.rows
    assert(document.schema==3 and type(done)=="table" and done.schema==3 and guid(done.session),"missing schema-3 completion record")
    assert(bounded(done.profile) and integer(done.expected,2,100),"invalid profile or expected pairs")
    assert(type(done.suites)=="table" and #done.suites>=1 and #done.suites<=12,"invalid suite list")
    local groups={}
    for _,name in ipairs(done.suites) do assert(bounded(name) and not groups[name],"duplicate or invalid suite");groups[name]={} end
    assert(type(rows)=="table" and #rows==#done.suites*done.expected and #rows==done.pairs,"incomplete pair export")
    local header=rows[1]
    for _,row in ipairs(rows) do
        assert(row.schema==3 and row.session==done.session and row.expected==done.expected and row.profile==done.profile,"mixed session, schema, or profile")
        assert(groups[row.run] and integer(row.index,1,done.expected) and not groups[row.run][row.index],"unexpected or duplicate pair")
        for _,k in {"engine","route","quality"} do assert(bounded(row[k]) and row[k]==header[k],"inconsistent "..k) end
        assert(row.engine~="unknown","unknown engine build")
        assert(type(row.studio)=="boolean" and row.studio==header.studio and row.device==header.device and row.fpsCap==header.fpsCap,"context mismatch")
        if row.device~=nil then assert(bounded(row.device),"invalid device label") end
        if row.fpsCap~=nil then assert(integer(row.fpsCap,15,1000),"invalid frame cap") end
        assert(integer(row.seconds,8,60) and row.seconds==header.seconds and integer(row.warmup,0,12) and row.warmup==header.warmup,"duration or warm-up mismatch")
        assert(type(row.viewport)=="table" and #row.viewport==2,"missing viewport")
        for i=1,2 do assert(integer(row.viewport[i],1,32768) and row.viewport[i]==header.viewport[i],"viewport mismatch") end
        local pair=row.pair
        assert(type(pair)=="table" and (pair.order=="AB" or pair.order=="BA"),"invalid pair order")
        for _,side in {"A","B"} do
            local s=pair[side]
            assert(type(s)=="table" and integer(s.frames,1,50000),"invalid frame count")
            assert(number(s.seconds,row.seconds,row.seconds+1),"capture outside configured interval")
            for _,k in metrics do assert(number(s[k],0,1e9),"invalid "..k) end
            assert(s.p50Ms>0 and s.p50Ms<=s.p95Ms and s.p95Ms<=s.p99Ms and s.p99Ms<=s.maxMs,"invalid percentiles")
            assert(math.abs(s.meanFps-s.frames/s.seconds)<1e-5,"inconsistent FPS")
        end
        groups[row.run][row.index]=pair
    end
    return groups
end
function R.fromLog(raw)
    local marks={rows={},raw={},schema=3}
    local function decode(line,tag)
        local at=line:find(tag.." ",1,true)
        if not at then return nil end
        local payload=line:sub(at+#tag+1):match("^%s*({.*})%s*$")
        assert(payload,"malformed tagged JSON")
        return serde.decode("json",payload)
    end
    for line in raw:gmatch("[^\r\n]+") do
        local item=decode(line,"[LPT_V3]");if item then table.insert(marks.rows,item) end
        item=decode(line,"[LPT_RAW]");if item then table.insert(marks.raw,item) end
        item=decode(line,"[LPT_V3_DONE]")
        if item then assert(not marks.complete,"split multiple sessions into separate files");marks.complete=item end
        assert(not line:find("[LPT_V3_ERROR] ",1,true),"capture contains a failed run; split or re-run")
    end
    return marks
end
function R.verifyRaw(document)
    local groups=R.validate(document)
    assert(type(document.raw)=="table" and #document.raw>0 and #document.raw<=30000,"raw frame records missing or too many")
    local states={}
    local count=0
    for _,chunk in ipairs(document.raw) do
        local group=groups[chunk.run]
        local pair=group and group[chunk.index]
        assert(chunk.session==document.complete.session and pair and (chunk.part=="A" or chunk.part=="B"),"raw frame references unknown pair")
        local key=chunk.run..":"..tostring(chunk.index)..":"..chunk.part
        local target=states[key] or {}
        states[key]=target
        assert(chunk.first==#target+1 and type(chunk.seconds)=="table" and #chunk.seconds>=1 and #chunk.seconds<=48,"raw frame sequence gap")
        assert(#target+#chunk.seconds<=pair[chunk.part].frames,"too many raw frames")
        for _,dt in ipairs(chunk.seconds) do assert(Metrics.valid(dt),"invalid raw frame"); table.insert(target,dt); count+=1 end
    end
    for _,row in ipairs(document.rows) do
        for _,part in {"A","B"} do
            local key=row.run..":"..tostring(row.index)..":"..part
            local source=row.pair[part]
            local actual=states[key]
            assert(actual and #actual==source.frames,"missing raw frames: "..key)
            local replay=Metrics.summarize(actual)
            for _,metric in metrics do assert(math.abs(replay[metric]-source[metric])<=1e-7*math.max(1,math.abs(source[metric])),"raw replay differs: "..key.." "..metric) end
        end
    end
    return count
end
return R
