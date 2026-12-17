local serde=require("@lune/serde")
local Schema=require("../tools/capture_v3")
local Metrics=require("../src/shared/Metrics")
local function make()
    local session="12345678-0000-4000-8000-0123456789ab"
    local doc={schema=3,complete={schema=3,session=session,pairs=2,profile="check",suites={"whole"},expected=2},rows={},raw={}}
    for i=1,2 do
        local x=table.create(480,1/60)
        local y=table.create(480,1/60)
        local m=Metrics.summarize(x)
        m.seconds=8;m.meanFps=60 -- exact metadata; replay tolerance covers floating-point accumulation.
        table.insert(doc.rows,{schema=3,session=session,expected=2,run="whole",index=i,route="lab-v3",profile="check",
            seconds=8,warmup=1,engine="fixture",quality="fixture",viewport={1024,768},studio=true,pair={A=m,B=table.clone(m),order=if i==1 then "AB" else "BA"}})
        for side, frames in {A=x,B=y} do
            for k=1,480,48 do
                local chunk={}
                for j=k,k+47 do table.insert(chunk,frames[j]) end
                table.insert(doc.raw,{session=session,run="whole",index=i,part=side,first=k,seconds=chunk})
            end
        end
    end
    return doc
end
local doc=make()
assert(Schema.verifyRaw(doc)==1920)
local d=make();d.rows[2].session="12345678-0000-4000-8000-0123456789ac";assert(not pcall(Schema.validate,d))
d=make();d.rows[2].index=1;assert(not pcall(Schema.validate,d))
d=make();d.rows[2].quality="other";assert(not pcall(Schema.validate,d))
d=make();table.remove(d.rows,2);assert(not pcall(Schema.validate,d))
d=make();table.remove(d.raw,1);assert(not pcall(Schema.verifyRaw,d))
d=make();d.raw[1].seconds[1]=0.1;assert(not pcall(Schema.verifyRaw,d))
local text={}
for _,row in doc.rows do table.insert(text,"[LPT_V3] "..serde.encode("json",row)) end
for _,raw in doc.raw do table.insert(text,"[LPT_RAW] "..serde.encode("json",raw)) end
table.insert(text,"[LPT_V3_DONE] "..serde.encode("json",doc.complete))
assert(Schema.verifyRaw(Schema.fromLog(table.concat(text,"\n")))==1920)
assert(not pcall(Schema.fromLog,table.concat(text,"\n").."\n"..text[#text]))
print("PASS: schema 3 validation, mixed-session refusal and deterministic raw-frame replay")
