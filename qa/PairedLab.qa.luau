--!strict
local run=game:GetService("RunService")
if not run:IsStudio() then return end
local input=game:GetService("UserInputService")
local http=game:GetService("HttpService")
local lp=game:GetService("Players").LocalPlayer
local storage=game:GetService("ReplicatedStorage"):WaitForChild("LPT")
local Metrics=require(storage:WaitForChild("Metrics"))
local Capture=require(storage:WaitForChild("Capture"))
local Engine=require(storage:WaitForChild("Engine"))
local Profiles=require(storage:WaitForChild("Profiles"))
local gui=Instance.new("ScreenGui")
gui.Name="LPT_PairedLab";gui.ResetOnSpawn=false;gui.DisplayOrder=51;gui.Parent=lp:WaitForChild("PlayerGui")
local primaryScript=(script.Parent :: Instance):WaitForChild("FrameTimeLab") :: LocalScript
local lighting=game:GetService("Lighting")
local scene=workspace:WaitForChild("FrameTimeLab")
local button=Instance.new("TextButton")
button.Name="RunPaired";button.Text="Run positive control"
button.Position=UDim2.fromOffset(18,325);button.Size=UDim2.fromOffset(420,38)
button.BackgroundColor3=Color3.fromRGB(20,37,48);button.TextColor3=Color3.fromRGB(233,250,247)
button.Font=Enum.Font.GothamBold;button.TextSize=15;button.Parent=gui
local function configure(f: GuiObject, name:string, x:number)
    f.Name=name
    f.Position=UDim2.fromOffset(x,368)
    f.Size=UDim2.fromOffset(136,35)
    f.BackgroundColor3=button.BackgroundColor3
    f.Parent=gui
end
local function numberField(name:string,value:string,x:number):TextBox
    local f=Instance.new("TextBox")
    f.Text=value;f.PlaceholderText=name;f.ClearTextOnFocus=false
    f.TextColor3=button.TextColor3;f.TextSize=14
    configure(f,name,x)
    return f
end
local selected=1
local profileButton=Instance.new("TextButton")
profileButton.Text="Validation";profileButton.TextColor3=button.TextColor3;profileButton.TextSize=14
configure(profileButton,"Profile",18)
local durationField=numberField("Sample seconds","10",160)
local warmupField=numberField("Warm-up seconds","2",302)
local status=Instance.new("TextLabel")
status.Name="Status";status.Position=UDim2.fromOffset(18,407);status.Size=UDim2.fromOffset(420,38)
status.BackgroundColor3=button.BackgroundColor3;status.TextColor3=button.TextColor3;status.TextSize=13
status.Text="Profile | Sample seconds | Warm-up seconds";status.Parent=gui
local startPos,endPos,look=Vector3.new(-18,8,90),Vector3.new(-18,8,-40),Vector3.new(10,6,-82)
local busy,cancelled=false,false
input.WindowFocusReleased:Connect(function() if busy then cancelled=true end end)
profileButton.Activated:Connect(function()
    if busy then return end
    selected=selected%#Profiles.order+1
    local config=Profiles.values[Profiles.order[selected]]
    profileButton.Text=config.label;durationField.Text=tostring(config.seconds);warmupField.Text=tostring(config.warmup)
end)
local function start()
    if busy then cancelled=true;return end
    local read=Profiles.resolve(Profiles.order[selected],tonumber(durationField.Text),tonumber(warmupField.Text))
    if not read then status.Text="Sample: 8–60 s. Warm-up: 0–12 s.";return end
    local conf=read
    local camera=workspace.CurrentCamera
    if not camera or not scene:GetAttribute("Ready") then status.Text="Scene not ready. Retry.";return end
    local extra=scene:WaitForChild("Medium",4)
    local heavy=scene:WaitForChild("Heavy",4)
    if not extra or not heavy then status.Text="Scene incomplete.";return end
    local mediumFolder: Instance=extra
    local heavyFolder: Instance=heavy
    local function layout(preset:number)
        mediumFolder.Parent=if preset>=2 then scene else nil
        heavyFolder.Parent=if preset>=3 then scene else nil
    end
    local duration,warmup=conf.seconds,conf.warmup
    busy=true;cancelled=false
    local oldType,oldCF,oldFocus=camera.CameraType,camera.CFrame,camera.Focus
    local oldShadows,oldEnabled=lighting.GlobalShadows,primaryScript.Enabled
    local viewport=camera.ViewportSize
    local settings=UserSettings():GetService("UserGameSettings")
    local function graphics() return tostring(settings.SavedQualityLevel) end
    local quality=graphics()
    local engine=Engine.current()
    local session=http:GenerateGUID(false)
    local function valid()
        return not cancelled and workspace.CurrentCamera==camera and camera.ViewportSize==viewport and graphics()==quality
    end
    local function pose(alpha:number)
        camera.CFrame=CFrame.lookAt(startPos:Lerp(endPos,alpha),look)
        camera.Focus=CFrame.new(look)
    end
    local connections:{RBXScriptConnection}={}
    local function clear()
        for _, connection in connections do connection:Disconnect() end
        table.clear(connections)
    end
    local function disableManual()
        local old=primaryScript:FindFirstChild("LPTMeasure")
        if old then old:Destroy() end
        primaryScript.Enabled=false
        local existing=gui.Parent and gui.Parent:FindFirstChild("LPT_FrameSampler")
        if existing then existing:Destroy() end
    end
    local function phase(caseName:string,variant:string)
        local full=caseName=="whole" and variant=="B"
        if full then primaryScript.Enabled=true else disableManual() end
        lighting.GlobalShadows=caseName=="scene" and variant=="A"
        local handle:BindableFunction?=nil
        if full then
            local endpoint=primaryScript:WaitForChild("LPTMeasure",4)
            assert(endpoint and endpoint:IsA("BindableFunction"),"manual instrument did not start")
            handle=endpoint
        end
        local preset=if caseName=="light-heavy" and variant=="A" then 1 elseif caseName=="light-heavy" or caseName=="medium-heavy" and variant=="B" then 3 else 2
        layout(if caseName=="map-revision" and variant=="B" then 3 else preset);pose(0)
        if (caseName=="background" or caseName=="control") and variant=="B" then
            table.insert(connections,run.PreRender:Connect(function()
                -- Bounded in-client JavaScript-free background simulation, not external OS load.
                local untilTime=os.clock()+(if caseName=="control" then 0.024 else 0.002)
                local a=0
                repeat a=math.sin(a+1.23) until os.clock()>=untilTime
            end))
        end
        task.wait(warmup)
        assert(valid(),"cancelled, focus lost, or capture context changed")
        local started=DateTime.now().UnixTimestampMillis/1000
        local observed=table.create(4096)
        local elapsed=0
        local invalid=false
        local capture=if caseName=="sampler" and variant=="B" then Capture.new(duration) else nil
        local skip=true
        table.insert(connections,run.PreRender:Connect(function(dt)
            if skip then skip=false;started=DateTime.now().UnixTimestampMillis/1000;return end
            if elapsed>=duration then return end
            if not Metrics.valid(dt) or #observed>=50000 then invalid=true;return end
            observed[#observed+1]=dt
            elapsed+=dt
            pose(math.min(elapsed/duration,1))
        end))
        if capture then
            local skipCapture=true
            table.insert(connections,run.PreRender:Connect(function(dt)
                if skipCapture then skipCapture=false;return end
                Capture.add(capture,dt)
            end))
        end
        local manualResult:any=nil
        if handle then
            local instrument=handle
            task.spawn(function()
                local ok,v=pcall(function() return instrument:Invoke(duration) end)
                manualResult=if ok then v else false
            end)
        end
        local deadline=os.clock()+duration+14
        repeat task.wait(.075) until (elapsed>=duration and (not handle or manualResult~=nil)) or invalid or not valid() or os.clock()>deadline
        clear()
        assert(valid(),"cancelled, focus lost, or capture context changed")
        assert(elapsed>=duration and not invalid,"incomplete capture")
        if capture then assert(capture.state=="complete","sampler not completed") end
        if handle then assert(manualResult==true,"manual run did not complete") end
        return Metrics.summarize(observed),observed,{started=started,ended=DateTime.now().UnixTimestampMillis/1000}
    end
    local ok,result=pcall(function()
        local data: {any}={}
        camera.CameraType=Enum.CameraType.Scriptable
        for _,name in conf.suites do
            for i=1,conf.pairs do
                button.Text=string.format("%s %d/%d | click to cancel",name,i,conf.pairs)
                local order=if i%2==1 then "AB" else "BA"
                local one,two=order:sub(1,1),order:sub(2,2)
                local row:any={order=order}
                local raw: {[string]: {number}}={}
                local timing: {[string]: any}={}
                row[one],raw[one],timing[one]=phase(name,one)
                row[two],raw[two],timing[two]=phase(name,two)
                data[#data+1]={meta={schema=3,session=session,expected=conf.pairs,run=name,index=i,route="lab-v3",seconds=duration,warmup=warmup,engine=engine,
                    quality=quality,viewport={viewport.X,viewport.Y},studio=true,profile=conf.id,pair=row},raw=raw,timing=timing}
            end
        end
        return data
    end)
    clear();layout(3);lighting.GlobalShadows=oldShadows
    if not primaryScript.Enabled and oldEnabled then primaryScript.Enabled=true end
    if not oldEnabled then disableManual() end
    if workspace.CurrentCamera==camera then camera.CFrame=oldCF;camera.Focus=oldFocus;camera.CameraType=oldType end
    busy=false;button.Text="Run positive control"
    if ok then
        for _,record in result do
            print("[LPT_QA] "..http:JSONEncode(record.meta))
            print("[LPT_QA_TIME] "..http:JSONEncode({session=session,run=record.meta.run,index=record.meta.index,timing=record.timing}))
            for variant,frames in record.raw do
                for from=1,#frames,26 do
                    local samples={}
                    for j=from,math.min(from+25,#frames) do samples[#samples+1]=frames[j] end
                    print("[LPT_QA_RAW] "..http:JSONEncode({session=session,run=record.meta.run,index=record.meta.index,part=variant,first=from,seconds=samples}))
                end
            end
        end
        print("[LPT_QA_DONE] "..http:JSONEncode({schema=3,session=session,profile=conf.id,pairs=#result,suites=conf.suites,expected=conf.pairs}))
        status.Text="Done. Copy tagged output for the offline report."
    else
        warn("[LPT_QA_ERROR] "..tostring(result))
        status.Text="Not saved: "..tostring(result)
    end
end
button.Activated:Connect(start)
