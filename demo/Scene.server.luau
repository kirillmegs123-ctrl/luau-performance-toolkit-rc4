--!strict
-- Deterministic original geometry, no imported assets or game code.
local rng=Random.new(2026)
local scene=Instance.new("Folder")
scene.Name="FrameTimeLab"
scene.Parent=workspace
local function block(name: string,size: Vector3,cf: CFrame,color: Color3,material: Enum.Material?): Part
    local p=Instance.new("Part")
    p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or Enum.Material.Concrete
    p.Anchored=true;p.Parent=scene
    return p
end
block("Floor",Vector3.new(180,1,230),CFrame.new(0,-.5,0),Color3.fromRGB(39,48,57))
local path=block("Benchmark path",Vector3.new(14,.08,194),CFrame.new(-18,.04,0),Color3.fromRGB(77,102,118),Enum.Material.Slate)
path.CanCollide=false
local colors={Color3.fromRGB(39,76,94),Color3.fromRGB(97,117,127),Color3.fromRGB(88,139,145),Color3.fromRGB(176,143,98)}
for j=1,16 do
    local z=95-j*11
    for side=-1,1,2 do
        local x=-18+side*19
        local frame=CFrame.new(x,0,z)
        block("Portal upright",Vector3.new(1.3,15,1.3),frame*CFrame.new(0,7.5,0),colors[1],Enum.Material.Metal)
        block("Portal beam",Vector3.new(11,.8,1.3),frame*CFrame.new(-side*4.8,14.7,0),colors[2],Enum.Material.Metal)
        for k=1,5 do
            local h=rng:NextInteger(1,8)
            block("Sample block",Vector3.new(3,h,3),frame*CFrame.new(side*(3+k*4),h/2,rng:NextNumber(-2,2)),colors[(k+j)%4+1])
        end
    end
    for k=1,2 do
        local marker=block("Lane marker",Vector3.new(.23,.05,4),CFrame.new(-18+(if k==1 then -4.1 else 4.1),.093,z),colors[3],Enum.Material.Neon)
        marker.CanCollide=false;marker.CastShadow=false
    end
end
local spawn=Instance.new("SpawnLocation")
spawn.Size=Vector3.new(5,1,5);spawn.Position=Vector3.new(-18,1,92)
spawn.Anchored=true;spawn.Neutral=true;spawn.Duration=0;spawn.Parent=scene
workspace:SetAttribute("LPTDemo",true)
local medium=Instance.new("Folder");medium.Name="Medium";medium.Parent=scene
local heavy=Instance.new("Folder");heavy.Name="Heavy";heavy.Parent=scene
for i=1,1300 do
    local z=rng:NextNumber(-85,88)
    local x=-18+(if i%2==0 then -1 else 1)*rng:NextNumber(8,28)
    local y=rng:NextNumber(2,12)
    local b=block("Shadow sample",Vector3.new(1.7,y,1.7),CFrame.new(x,y/2,z),colors[i%4+1],Enum.Material.Metal)
    b.Parent=if i<=420 then medium else heavy
    b.CanCollide=false;b.CanQuery=false;b.CanTouch=false
end
scene:SetAttribute("Ready",true)
