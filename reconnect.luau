-- Network retries stay on the same instance. Shutdowns require a fresh one.
return function(rejoin)
    local attempts, due, fresh = 0, nil, false
    return function(enabled, now, message, code, updates)
        if not enabled and not updates then attempts,due,fresh=0,nil,false; return "Off" end
        local text=tostring(message or ""):lower()
        local number=tonumber(code)
        if not number or number<260 then number=tonumber(text:match("%f[%d](%d%d%d)%f[%D]")) end
        local shutdown=number==288 or number==274 or number==276 or (not number and
            (text:find("server has shut down",1,true) or text:find("server is restarting",1,true)))
        if text:find("kick",1,true) or text:find("ban",1,true) or text:find("moderation",1,true)
            or (not shutdown and number and number>=260 and number~=277 and number~=279) then
            due=nil
            return "No retry for this disconnect"
        end
        if shutdown and updates then
            if not fresh then attempts,due,fresh=0,now+6,true end
        elseif enabled and not shutdown and (number==277 or number==279 or text:find("lost connection",1,true)
            or text:find("connection lost",1,true) or text:find("mất kết nối",1,true)) then
            due=due or now+3
        end
        if not due then return if updates then "Watching for server restarts" else "Watching for network disconnects" end
        if attempts>=5 then return "Retry limit reached. Rejoin manually." end
        if now<due then return (if fresh then "New server in " else "Same server retry in ")..math.ceil(due-now).."s" end
        attempts+=1
        due=now+math.min(60,12*2^(attempts-1))
        local ok=pcall(rejoin,fresh)
        return (if ok then "Rejoin requested" else "Rejoin failed").." ("..attempts.."/5)"
    end
end
