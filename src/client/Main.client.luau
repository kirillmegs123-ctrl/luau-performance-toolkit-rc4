--!strict
if not game:GetService("RunService"):IsStudio() then return end
local Players=game:GetService("Players")
local RS=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Http=game:GetService("HttpService")
local Storage=game:GetService("ReplicatedStorage")
local Metrics=require(Storage:WaitForChild("LPT"):WaitForChild("Metrics"))
local Capture=require(Storage.LPT.Capture)
local Compare=require(Storage.LPT.Compare)
local Stats=game:GetService("Stats")
local gui=Instance.new("ScreenGui")
gui.Name="LPT_FrameSampler"
gui.ResetOnSpawn=false
gui.DisplayOrder=50
gui.Parent=Players.LocalPlayer:WaitForChild("PlayerGui")

local palette={bg=Color3.fromRGB(17,24,36),card=Color3.fromRGB(26,37,54),ink=Color3.fromRGB(236,245,251),
    muted=Color3.fromRGB(157,181,201),accent=Color3.fromRGB(112,229,188)}
local panel=Instance.new("Frame")
panel.Name="Panel"
panel.Size=UDim2.fromOffset(412,330)
panel.Position=UDim2.new(1,-18,0,18)
panel.AnchorPoint=Vector2.new(1,0)
panel.BackgroundColor3=palette.bg
panel.Parent=gui
local corner=Instance.new("UICorner")
corner.CornerRadius=UDim.new(0,12)
corner.Parent=panel
local sizeLimit=Instance.new("UISizeConstraint")
sizeLimit.MaxSize=Vector2.new(412,330)
sizeLimit.Parent=panel
panel.Size=UDim2.new(1,-36,0,330)
local function text(name: string,str: string,x: number,y: number,w: number,h: number,size: number): TextLabel
    local p=Instance.new("TextLabel")
    p.Name=name;p.Text=str;p.Font=Enum.Font.Gotham;p.TextSize=size;p.BackgroundTransparency=1
    p.Position=UDim2.new(x,0,0,y);p.Size=UDim2.new(w,0,0,h);p.TextWrapped=true
    p.TextXAlignment=Enum.TextXAlignment.Left;p.TextColor3=palette.ink;p.Parent=panel
    return p
end
local heading=text("Title","LUAU PERFORMANCE TOOLKIT",.045,11,.91,25,17)
heading.Font=Enum.Font.GothamBold
local desc=text("Description","FRAME TIME LAB  /  EDITOR & CLIENT",.045,37,.91,24,11)
desc.TextColor3=palette.accent
local status=text("Status","Run A, then repeat the same view or route for B.",.045,110,.91,40,13)
status.TextColor3=palette.muted
local output=text("Summary","No sample yet.",.045,151,.91,91,14)
output.Font=Enum.Font.Code
output.TextYAlignment=Enum.TextYAlignment.Top
local report=Instance.new("TextBox")
report.Name="Report"
report.Text=""
report.PlaceholderText="JSON results appear here; use Ctrl+A to copy."
report.ClearTextOnFocus=false
report.TextEditable=false
report.MultiLine=true
report.TextSize=12
report.Font=Enum.Font.Code
report.TextColor3=palette.ink
report.BackgroundColor3=palette.card
report.TextTruncate=Enum.TextTruncate.AtEnd
report.Size=UDim2.new(.91,0,0,62)
report.Position=UDim2.new(.045,0,0,253)
report.Parent=panel

local function button(name: string,label: string,x: number,w: number)
    local b=Instance.new("TextButton")
    b.Name=name;b.Text=label;b.Font=Enum.Font.GothamBold;b.TextSize=13
    b.BackgroundColor3=palette.card;b.TextColor3=palette.ink
    b.Position=UDim2.new(x,0,0,70);b.Size=UDim2.new(w,0,0,34)
    b.Parent=panel
    local round=Instance.new("UICorner");round.CornerRadius=UDim.new(0,6);round.Parent=b
    return b
end
local first=button("RunA","Run A  [F6]",.045,.24)
local second=button("RunB","Run B  [F7]",.29,.24)
local mode=button("Mode","View",.535,.205)
local abort=button("Cancel","Cancel",.745,.21)

type Sample={stats:Metrics.Stats, profile:string, viewport:{number},studio:boolean,route:boolean, memoryMb:number?}
local a: Sample?=nil
local b: Sample?=nil
local conn: RBXScriptConnection?=nil
local busy=false
local cancelReason: string?=nil
local demo=workspace:GetAttribute("LPTDemo")==true or workspace:FindFirstChild("LPTDemoMarker")~=nil
local route=demo
local DEFAULT_DURATION=10
local START=Vector3.new(-18,8,90)
local FINISH=Vector3.new(-18,8,-40)
local LOOK=Vector3.new(10,6,-82)
if route then mode.Text="Demo route" end
if not demo then mode.Text="Free view" end
local function summary()
    local lines={}
    local function append(label: string, v: Sample)
        local t=v.stats
        table.insert(lines,string.format("%s  %.1f FPS  |  1%% low %.1f",label,t.meanFps,t.low1Fps))
        table.insert(lines,string.format("   p50 %.2f  |  p95 %.2f  |  p99 %.2f ms",t.p50Ms,t.p95Ms,t.p99Ms))
    end
    local sampleA,sampleB=a,b
    if sampleA then append("A",sampleA) end
    if sampleB then append("B",sampleB) end
    if sampleA and sampleB then
        local da=sampleA;local db=sampleB
        local compare=Compare.match(da,db)
        if compare then
            table.insert(lines,string.format("B − A: %+.1f FPS  |  %+.2f ms p95",db.stats.meanFps-da.stats.meanFps,db.stats.p95Ms-da.stats.p95Ms))
        else
            table.insert(lines,"A/B mismatch: route, profile or viewport changed.")
        end
    end
    output.Text=table.concat(lines,"\n")
    local data=Http:JSONEncode({schema=1,A=a,B=b})
    report.Text=data
    print("[LPT] "..data)
end
local function stop(reason: string)
    if busy then cancelReason=reason end
end
local function bench(which: string, harnessDuration: number?): boolean
    if busy then return false end
    if which=="B" and not a then status.Text="Run A before B.";return false end
    local cam=workspace.CurrentCamera
    if not cam then status.Text="Camera not ready.";return false end
    busy=true;cancelReason=nil
    local scripted=route and harnessDuration==nil
    local duration=harnessDuration or DEFAULT_DURATION
    local saved=false
    local oldKind,oldPose,oldFocus=cam.CameraType,cam.CFrame,cam.Focus
    local viewport=cam.ViewportSize
    local settings=UserSettings():GetService("UserGameSettings")
    local profile=tostring(settings.SavedQualityLevel)
    if scripted then
        cam.CameraType=Enum.CameraType.Scriptable
        cam.CFrame=CFrame.lookAt(START,LOOK);cam.Focus=CFrame.new(LOOK)
    end
    status.Text="Warming up "..which.." for 2 seconds…"
    if not harnessDuration then task.wait(2) end
    if not cancelReason then
        local c=Capture.new(duration)
        status.Text="Capturing "..which.." for 10 seconds…"
        conn=RS.PreRender:Connect(function(dt)
            if workspace.CurrentCamera~=cam or cam.ViewportSize~=viewport or tostring(settings.SavedQualityLevel)~=profile then
                stop("Camera, viewport or graphics changed");return
            end
            if Capture.add(c,dt)=="running" and scripted then
                local p=START:Lerp(FINISH,math.clamp(c.elapsed/duration,0,1))
                cam.CFrame=CFrame.lookAt(p,LOOK);cam.Focus=CFrame.new(LOOK)
            end
        end)
        local deadline=os.clock()+duration+15
        repeat task.wait(.075) until c.state~="running" or cancelReason~=nil or os.clock()>deadline
        if conn then conn:Disconnect();conn=nil end
        if cancelReason then Capture.cancel(c) end
        if c.state=="complete" and not cancelReason then
            local ok,memory=pcall(function() return Stats:GetTotalMemoryUsageMb() end)
            local s: Sample={stats=Metrics.summarize(c.data),viewport={viewport.X,viewport.Y},profile=profile,
                studio=RS:IsStudio(),route=scripted,memoryMb=if ok then memory else nil}
            if which=="A" then a=s;b=nil else b=s end
            saved=true
            summary()
            status.Text="Saved "..which..". JSON is also in the client log."
        else
            status.Text="Not saved: "..(cancelReason or (if c.state=="running" then "capture timed out" else c.state)).."."
        end
    else
        status.Text="Not saved: "..cancelReason.."."
    end
    if scripted and cam==workspace.CurrentCamera then
        cam.CFrame=oldPose;cam.Focus=oldFocus;cam.CameraType=oldKind
    end
    busy=false
    return saved
end
first.Activated:Connect(function() bench("A") end)
second.Activated:Connect(function() bench("B") end)
abort.Activated:Connect(function() stop("cancelled") end)
mode.Activated:Connect(function()
    if demo and not busy then route=not route;mode.Text=if route then "Demo route" else "Free view" end
end)
Input.WindowFocusReleased:Connect(function() stop("window lost focus") end)
Input.InputBegan:Connect(function(object,used)
    if used or Input:GetFocusedTextBox() then return end
    if object.KeyCode==Enum.KeyCode.F6 then bench("A")
    elseif object.KeyCode==Enum.KeyCode.F7 then bench("B")
    elseif object.KeyCode==Enum.KeyCode.F8 then panel.Visible=not panel.Visible
    end
end)
if demo and workspace:FindFirstChild("LPTV3Marker") and script then
    local old=script:FindFirstChild("LPTMeasure")
    if old then old:Destroy() end
    local endpoint=Instance.new("BindableFunction")
    endpoint.Name="LPTMeasure"
    endpoint.OnInvoke=function(seconds)
        if type(seconds)~="number" or seconds%1~=0 or seconds<8 or seconds>60 then return false end
        return bench("A",seconds)
    end
    endpoint.Parent=script
end
print("[LPT] Ready. F6: A, F7: B, F8: show/hide.")
