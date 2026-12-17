--!strict
local Capture={}
export type Capture = {target: number, elapsed: number, data: {number}, state: string}
function Capture.new(target: number): Capture
    assert(target>=1 and target<=120 and target==target,"target must be 1–120 seconds")
    return {target=target,elapsed=0,data=table.create(4096),state="running"}
end
function Capture.add(c: Capture, dt: number): string
    if c.state~="running" then return c.state end
    if dt<=0 or dt~=dt or dt==math.huge then
        c.state="invalid"
        return c.state
    end
    if #c.data>=50000 then
        c.state="limit"
        return c.state
    end
    table.insert(c.data,dt)
    c.elapsed+=dt
    if c.elapsed>=c.target then c.state="complete" end
    return c.state
end
function Capture.cancel(c: Capture)
    if c.state=="running" then c.state="cancelled" end
end
return Capture
