--!strict
--!nolint DeprecatedGlobal
-- Roblox currently exposes no equivalent documented client engine build string.
-- Keep the deprecated API confined here; fail closed if Roblox removes it.
local Engine={}
function Engine.current():string
    local ok,value=pcall(function() return version() end)
    return if ok and type(value)=="string" then value else "unknown"
end
return Engine
