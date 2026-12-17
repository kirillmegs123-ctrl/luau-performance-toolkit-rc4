local fs=require("@lune/fs")
local serde=require("@lune/serde")
local process=require("@lune/process")
local Schema=require("./capture_v3")
local Regression=require("../tools/Regression")
local Gate=require("../src/shared/Gate")
local function usage()
    error("commands: extract <Studio-log> <new-verified-json>; verify <capture-json>; check <capture-json> <suite> <tolerance-ms> ; describe <capture-json> [suite] ; rows <capture-json> <new-rows-json>")
end
local command,path,opt,tolerance=table.unpack(process.args)
local function output(pathname,value)
    assert(pathname and not fs.isFile(pathname) and not fs.isDir(pathname),"output must be a new path")
    fs.writeFile(pathname,serde.encode("json",value,true).."\n")
end
local function main()
    if not path then usage() end
    local meta=fs.metadata(path)
    assert(meta and meta.kind=="file" and meta.size<=32*1024*1024,"expected a file up to 32 MiB")
    local raw=fs.readFile(path)
    local doc=if command=="extract" then Schema.fromLog(raw) else serde.decode("json",raw)
    if command=="extract" then
        local frames=Schema.verifyRaw(doc);output(opt,doc);return {checkedFrames=frames,pairs=#doc.rows}
    end
    local suites=Schema.validate(doc)
    if command=="verify" then return {checkedFrames=Schema.verifyRaw(doc),pairs=#doc.rows} end
    if command=="rows" then output(opt,doc.rows);return {pairs=#doc.rows} end
    if command~="check" and command~="describe" then usage() end
    local t=if command=="check" then tonumber(tolerance) else 0.5
    assert(t and t>=0 and t<=1000,"expected tolerance between 0 and 1000 ms")
    if command=="check" then
        assert(opt and suites[opt],"expected a suite from this capture")
        Schema.verifyRaw(doc)
    end
    local outcome={}
    for name,pairs in suites do
        if not opt or name==opt then
            local summary=Gate.analyze(pairs,t)
            local budgets={}
            for _,fps in {30,60,120} do
                table.insert(budgets,{fps=fps,A=Regression.budget(summary.medianA,fps),B=Regression.budget(summary.medianB,fps)})
            end
            outcome[name]={summary=summary,statistical=Regression.analyze(pairs,t),budgets=budgets}
        end
    end
    assert(next(outcome)~=nil,"suite not present")
    if command=="check" then
        local verdict=outcome[opt].statistical.verdict
        local code=if verdict=="regression" then 1 elseif verdict=="inconclusive" then 2 else 0
        return outcome,code
    end
    return outcome
end
local ok,value,code=pcall(main)
if not ok then print("lpt: "..tostring(value));process.exit(2) end
print(serde.encode("json",value,true))
if code and code~=0 then process.exit(code) end
