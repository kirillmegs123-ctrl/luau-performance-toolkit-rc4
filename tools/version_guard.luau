local fs=require("@lune/fs")
local serde=require("@lune/serde")
local process=require("@lune/process")
local Study=require("./VersionStudy")
local path,t=table.unpack(process.args)
local ok,result=pcall(function()
    assert(path and t and #process.args==2,"usage: lune run tools/version_guard <study.json> <tolerance-ms>")
    local info=fs.metadata(path)
    assert(info and info.kind=="file" and info.size<=5*1024*1024,"study must be a file up to 5 MiB")
    return Study.analyze(serde.decode("json",fs.readFile(path)),assert(tonumber(t),"numeric tolerance required"))
end)
if not ok then print("lpt version guard: "..tostring(result));process.exit(2) end
print(serde.encode("json",result,true))
if result.result.verdict=="regression" then process.exit(1) end
if result.result.verdict=="inconclusive" then process.exit(2) end
