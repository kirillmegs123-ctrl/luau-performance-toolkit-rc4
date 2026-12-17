-- Studio-only authentic map-build recording. No injected work.
local run=game:GetService("RunService")
if not run:IsStudio() then return end
local players=game:GetService("Players")
local input=game:GetService("UserInputService")
local http=game:GetService("HttpService")
local modules=game:GetService("ReplicatedStorage"):WaitForChild("LPT")
local Metrics=require(modules:WaitForChild("Metrics"))
local Engine=require(modules:WaitForChild("Engine"))
local scene=workspace:WaitForChild("FrameTimeLab")
while not scene:GetAttribute("Ready") do scene:GetAttributeChangedSignal("Ready"):Wait() end
local build=scene:GetAttribute("QAExampleBuild")
local gui=Instance.new("ScreenGui")
gui.DisplayOrder=60;gui.ResetOnSpawn=false;gui.Parent=players.LocalPlayer:WaitForChild("PlayerGui")
local button=Instance.new("TextButton")
button.Text="Capture "..build
button.Position=UDim2.fromOffset(18,325);button.Size=UDim2.fromOffset(420,38)
button.BackgroundColor3=Color3.fromRGB(20,37,48);button.TextColor3=Color3.fromRGB(233,250,247)
button.Font=Enum.Font.GothamBold;button.TextSize=16;button.Parent=gui
local busy,cancelled=false,false
input.WindowFocusReleased:Connect(function() if busy then cancelled=true end end)
local startPos,endPos,look=Vector3.new(-18,8,90),Vector3.new(-18,8,-40),Vector3.new(10,6,-82)
local function now() return DateTime.now().UnixTimestampMillis/1000 end
local function capture()
    if busy then return end
    local camera=workspace.CurrentCamera
    if not camera then return end
    local oldType,oldCF,oldFocus=camera.CameraType,camera.CFrame,camera.Focus
    local viewport=camera.ViewportSize
    local setting=UserSettings():GetService("UserGameSettings")
    local quality=tostring(setting.SavedQualityLevel)
    local function valid()
        return not cancelled and camera==workspace.CurrentCamera and viewport==camera.ViewportSize and quality==tostring(setting.SavedQualityLevel)
    end
    local function pose(alpha)
        camera.CFrame=CFrame.lookAt(startPos:Lerp(endPos,alpha),look)
        camera.Focus=CFrame.new(look)
    end
    busy=true;cancelled=false;button.Text="Running "..build
    camera.CameraType=Enum.CameraType.Scriptable;pose(0)
    task.wait(2)
    local started
    local count,elapsed=0,0
    local frames=table.create(1800)
    local deadline=time()+15
    local conn=run.PreRender:Connect(function(dt)
        if not started then started=now();return end
        if elapsed>=8 or not Metrics.valid(dt) or count>=50000 then return end
        count+=1;frames[count]=dt;elapsed+=dt
        pose(math.min(elapsed/8,1))
    end)
    repeat task.wait(.075) until elapsed>=8 or not valid() or time()>deadline
    local ended=now()
    conn:Disconnect()
    if valid() and elapsed>=8 then
        local id=http:GenerateGUID(false)
        local context={device="Windows desktop / Core i5-13400F / RTX 4060",engine=Engine.current(), quality=quality,
            load="Two local Studio clients open; sampled window foreground",route="lab-v3-two-places",
            viewport={viewport.X,viewport.Y}, studio=true,seconds=8,warmup=2,fpsCap="unknown"}
        print("[LPT_BUILD] "..http:JSONEncode({id=id,build=build,started=started,ended=ended,context=context,stats=Metrics.summarize(frames)}))
        for first=1,#frames,26 do
            local xs={}
            for i=first,math.min(first+25,#frames) do xs[#xs+1]=frames[i] end
            print("[LPT_BUILD_RAW] "..http:JSONEncode({id=id,first=first,seconds=xs}))
        end
        print("[LPT_BUILD_DONE] "..http:JSONEncode({id=id,build=build}))
        button.Text="Saved "..build.." | click again"
    else
        warn("[LPT_BUILD_ERROR] invalid window, focus, elapsed or context")
        button.Text="Cancelled | click again"
    end
    if camera==workspace.CurrentCamera then camera.CFrame=oldCF;camera.Focus=oldFocus;camera.CameraType=oldType end
    busy=false
end
button.Activated:Connect(capture)
input.InputBegan:Connect(function(evt, handled)
    if not handled and evt.KeyCode==Enum.KeyCode.G then capture() end
end)
