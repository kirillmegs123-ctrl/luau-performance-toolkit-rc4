local fs=require("@lune/fs")
local Luau=require("@lune/luau")
local Roblox=require("@lune/roblox")
local Json=require("@lune/serde")
local function signal()
    local s={}
    function s:Connect(f)
        self.fn=f;return {Disconnect=function() self.fn=nil end}
    end
    function s:fire(...) if self.fn then self.fn(...) end end
    return s
end
local nodes={}
local function child()return {WaitForChild=function(self) return self end} end
local function instance(kind)
    local n=setmetatable({Activated=signal()},{
        __newindex=function(self,k,v)
            rawset(self,k,v)
            if k=="Name" then nodes[v]=self end
        end
    })
    return n
end
local focus=signal()
local pre=signal()
local now=0
local cam={CameraType="Custom",ViewportSize=Roblox.Vector2.new(1280,720),
    CFrame=Roblox.CFrame.new(),Focus=Roblox.CFrame.new()}
local world={CurrentCamera=cam,FindFirstChild=function() return nil end,GetAttribute=function(_,a)return a=="LPTDemo" end}
local s={LocalPlayer=child(),ReplicatedStorage=child()}
local settings={SavedQualityLevel="QualityLevel5"}
local cancelAt=nil
local waits=0
local sent={}
s.ReplicatedStorage.LPT={Capture={},Compare={}}
s.Players={LocalPlayer=s.LocalPlayer}
s.RunService={PreRender=pre,IsStudio=function()return true end}
s.UserInputService={WindowFocusReleased=focus,InputBegan=signal(),GetFocusedTextBox=function() return nil end}
s.HttpService={JSONEncode=function(_,d) return Json.encode("json",d) end}
s.Stats={GetTotalMemoryUsageMb=function()return 128 end}
local lists={require("../src/shared/Metrics"),require("../src/shared/Capture"),require("../src/shared/Compare")}
local count=0
local env={
    game={GetService=function(_,x) return assert(s[x],x) end},
    require=function() count+=1;return assert(lists[count]) end,
    workspace=world,
    UserSettings=function()return {GetService=function() return settings end} end,
    Instance={new=instance},
    Color3=Roblox.Color3,Vector2=Roblox.Vector2,Vector3=Roblox.Vector3,UDim=Roblox.UDim,UDim2=Roblox.UDim2,CFrame=Roblox.CFrame,
    Enum=setmetatable({},{__index=function(_,klass) return setmetatable({},{__index=function(_,k)return k end}) end}),
    task={wait=function(t)
        waits+=1;now+=t or .016
        if waits==cancelAt then focus:fire() end
        if pre.fn then for _=1,5 do pre:fire(.0166666667) end end
    end},
    os={clock=function()return now end},
    print=function(t) table.insert(sent,t) end,
}
local chunk=Luau.load(fs.readFile("src/client/Main.client.luau"),{environment=env})
chunk()
assert(nodes.Status and nodes.RunA and nodes.RunB and nodes.Report)
nodes.RunB.Activated:fire()
assert(string.match(nodes.Status.Text,"Run A before B"))
nodes.RunA.Activated:fire()
local out=Json.decode("json",nodes.Report.Text)
assert(out.A.stats.frames>=600 and not out.B and out.A.route and cam.CameraType=="Custom")
nodes.RunB.Activated:fire()
out=Json.decode("json",nodes.Report.Text)
assert(out.B and string.find(nodes.Summary.Text,"FPS",1,true) and not pre.fn)
local same=nodes.Report.Text
cancelAt=waits+5
nodes.RunB.Activated:fire()
assert(nodes.Report.Text==same and cam.CameraType=="Custom" and not pre.fn and string.find(nodes.Status.Text,"window lost focus",1,true))
nodes.Mode.Activated:fire()
nodes.RunB.Activated:fire()
assert(string.find(nodes.Summary.Text,"A/B mismatch",1,true))
assert(cam.CameraType=="Custom")
print("PASS client logic (mocked Roblox): run order, A/B capture, cleanup, focus cancellation and route mismatch")
