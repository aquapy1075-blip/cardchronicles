-- The game's limited-event panel can leave the last weather key cached.
-- Use its snapshot only to bootstrap; live sync/update packets supersede it.
return function(now,normalize)
    local key,active,revision="unknown",nil,0
    local function clear()
        if key~="clear" then revision+=1 end
        key,active="clear",nil
    end
    local function current()
        if active and active.expiresAt<=now() then clear() end
        return key,active,revision
    end
    local function receive(data,bootstrap)
        if bootstrap and key~="unknown" then return false end
        if type(data)~="table" then return false end
        if data.active==false then
            clear()
            return true
        end
        if not data.active or type(data.key)~="string" or data.key=="" then return false end
        local stamp=now()
        local remaining=tonumber(data.timeRemaining or data.duration)
        local expires=tonumber(data.expiresAt) or (remaining and stamp+remaining)
        if not expires then return false end
        local incoming=normalize(data.key)
        if expires<=stamp or incoming=="clear" or (remaining and remaining<=0) then
            if active and active.expiresAt>stamp and expires<active.expiresAt then return false end
            clear()
            return true
        end
        if key~=incoming or not active or math.abs(active.expiresAt-expires)>2 then
            revision+=1
        else
            expires=active.expiresAt
        end
        active=table.clone(data)
        active.expiresAt=expires
        key=incoming
        return true
    end
    return current,receive
end
