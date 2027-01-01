-- Only intercept this game's idle request. Preserve inherited methods on unload.
return function(packet)
    local blocked=0
    local function stop() blocked+=1 end
    local function active()
        return type(packet)=="table" and rawget(packet,"Fire")==stop
    end
    local original
    local function set(on)
        if type(packet)~="table" or table.isfrozen(packet) then return end
        if on and not active() and type(packet.Fire)=="function" then
            original=rawget(packet,"Fire")
            rawset(packet,"Fire",stop)
        elseif not on and active() then
            rawset(packet,"Fire",original)
        end
    end
    return {set=set,active=active,count=function() return blocked end}
end
