local fs=require("@lune/fs")
local serde=require("@lune/serde")
local args=require("@lune/process").args
local Rules=require("../src/shared/Compare")
assert(#args>=1,"usage: lune run tools/compare <pairs.json | client-log.txt> [files...]")
local data={}
for _,path in args do
    local raw=fs.readFile(path)
    local extracted=0
    for line in raw:gmatch("[^\r\n]+") do
        local payload=line:match("%[LPT%]%s+({.*})%s*$")
        if payload then
            local ok,item=pcall(serde.decode,"json",payload)
            if ok and type(item)=="table" and item.A and item.B then table.insert(data,item);extracted+=1 end
        end
    end
    if extracted==0 then
        local value=serde.decode("json",raw)
        if value.A and value.B then table.insert(data,value)
        else for _,item in ipairs(value) do table.insert(data,item) end end
    end
end
local res=Rules.reduce(data)
print(serde.encode("json",res,true))
