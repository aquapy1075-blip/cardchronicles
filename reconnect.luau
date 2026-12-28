-- One retry schedule per network disconnect. Never change the target instance.
return function(rejoin)
    local attempts, due = 0, nil
    return function(enabled, now, message, code)
        if not enabled then attempts,due=0,nil; return "Off" end
        local text=tostring(message or ""):lower()
        local number=tonumber(text:match("%f[%d](%d%d%d)%f[%D]")) or tonumber(code)
        if text:find("kick",1,true) or text:find("ban",1,true) or text:find("moderation",1,true)
            or (number and number>=260 and number~=277 and number~=279) then
            due=nil
            return "No retry for this disconnect"
        end
        if number==277 or number==279 or text:find("lost connection",1,true)
            or text:find("connection lost",1,true) or text:find("mất kết nối",1,true) then
            due=due or now+3
        end
        if not due then return "Watching for network disconnects" end
        if attempts>=5 then return "Retry limit reached. Rejoin manually." end
        if now<due then return "Same server retry in "..math.ceil(due-now).."s" end
        attempts+=1
        due=now+math.min(60,12*2^(attempts-1))
        local ok=pcall(rejoin)
        return (if ok then "Rejoin requested" else "Rejoin failed").." ("..attempts.."/5)"
    end
end
