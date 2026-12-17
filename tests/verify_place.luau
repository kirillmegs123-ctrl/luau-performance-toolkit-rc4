local fs=require("@lune/fs")
local r=require("@lune/roblox")
local args=require("@lune/process").args
local p=r.deserializePlace(fs.readFile(args[1] or "dist/FrameTimeLab-v0.3.0-rc.3.rbxl"))
local expected={
  ["LPT.Metrics"]="src/shared/Metrics.luau",
  ["LPT.Capture"]="src/shared/Capture.luau",
  ["LPT.Compare"]="src/shared/Compare.luau",
  ["LPT.Gate"]="src/shared/Gate.luau",
  ["LPT.Profiles"]="src/shared/Profiles.luau",
  ["LPT.Engine"]="src/shared/Engine.luau",
  ["StarterPlayerScripts.FrameTimeLab"]="src/client/Main.client.luau",
  ["StarterPlayerScripts.PairedLab"]="src/client/PairedLab.client.luau",
  ["ServerScriptService.DemoScene"]="demo/Scene.server.luau",
}
local count=0
local function normal(s) return (s:gsub("\r\n","\n"):gsub("^\239\187\191",""):gsub("%s+$","")) end
assert(#p.Workspace:GetDescendants()==2 and p.Workspace:FindFirstChild("LPTDemoMarker") and p.Workspace:FindFirstChild("LPTV3Marker"),"expected only demo markers")
for _,obj in p:GetDescendants() do
    if obj:IsA("LuaSourceContainer") then
        local key=obj.Parent.Name.."."..obj.Name
        local path=assert(expected[key],"unlisted script: "..key)
        assert(normal(obj.Source)==normal(fs.readFile(path)),"asset script differs from source: "..key)
        assert(not obj.Source:match("require%s*%(%s*%d") and not obj.Source:match("rbxassetid://"),"external asset or module")
        expected[key]=nil
        count+=1
    end
    assert(not obj:IsA("MeshPart") and not obj:IsA("Decal") and not obj:IsA("Sound"),"unexpected baked media")
end
assert(next(expected)==nil and count==9)
print("PASS: verified all nine script sources and no baked map or media")
