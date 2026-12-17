-- Runner-independent version guard. Each A/B condition must come from an actual interleaved run.
local Regression=require("./Regression")
local M={}
local function label(s) return type(s)=="string" and #s>0 and #s<=128 end
local function number(v,lo,hi) return type(v)=="number" and v>=lo and v<=hi end
function M.analyze(study,tolerance)
    assert(type(study)=="table" and study.schema=="lpt/version-study/1","invalid study schema")
    assert(label(study.baseline) and label(study.candidate) and study.baseline~=study.candidate,"two distinct build labels required")
    local c=study.context
    assert(type(c)=="table" and type(c.studio)=="boolean","missing study context")
    for _,k in {"device","engine","route","quality","load"} do assert(label(c[k]),"missing "..k) end
    assert(c.engine~="unknown","engine build required")
    assert(type(c.viewport)=="table" and #c.viewport==2 and number(c.viewport[1],1,32768) and c.viewport[1]%1==0 and
        number(c.viewport[2],1,32768) and c.viewport[2]%1==0,"invalid viewport")
    assert(number(c.seconds,8,120) and number(c.warmup,0,120) and (c.fpsCap=="unknown" or (number(c.fpsCap,15,1000) and c.fpsCap%1==0)),"invalid timings or FPS cap")
    assert(type(study.pairs)=="table" and #study.pairs>=2 and #study.pairs<=100,"invalid pair count")
    local pairs={}
    local lastEnd=0
    local ids={}
    local function phase(record,build)
        assert(type(record)=="table" and record.build==build and label(record.id) and not ids[record.id],"incorrect build or reused capture")
        ids[record.id]=true
        assert(number(record.started,1,1e15) and number(record.ended,record.started+c.seconds,1e15),"invalid capture timestamps")
        assert(type(record.context)=="table","capture context required")
        for _,k in {"device","engine","route","quality","load","studio","seconds","warmup","fpsCap"} do
            assert(c[k]==record.context[k],"capture context changed: "..k)
        end
        assert(type(record.context.viewport)=="table" and record.context.viewport[1]==c.viewport[1] and record.context.viewport[2]==c.viewport[2],"capture viewport changed")
        local stats=record.stats
        assert(type(stats)=="table" and number(stats.frames,1,50000) and stats.frames%1==0 and
            number(stats.seconds,c.seconds,c.seconds+1) and number(stats.meanFps,0.001,10000) and math.abs(stats.frames/stats.seconds-stats.meanFps)<0.001,"inconsistent duration or FPS")
        Regression.budget(stats,60)
        return stats
    end
    for _,p in ipairs(study.pairs) do
        assert(type(p)=="table" and (p.order=="AB" or p.order=="BA"),"invalid order")
        local a,b=phase(p.A,study.baseline),phase(p.B,study.candidate)
        local before,after=p.A,p.B
        if p.order=="BA" then before,after=after,before end
        assert(before.started>=lastEnd and before.ended<=after.started,"captures overlap or are out of claimed order")
        lastEnd=after.ended
        table.insert(pairs,{order=p.order,A=a,B=b})
    end
    local result=Regression.analyze(pairs,tolerance)
    return {baseline=study.baseline,candidate=study.candidate,context=c,result=result,
        provenance="Caller-supplied capture timestamps and context; not authenticated telemetry."}
end
return M
