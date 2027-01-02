-- One outstanding fight and one outstanding potion request at most.
return function(ctx)
    local self={enabled=false,done={},count=nil,note="Off",spent=0}
    local target="greatcataclysm"
    local order={"Meliodas","Geto","Zeref","Whitebeard","Aizen","GuyCrimson"}
    local extras={Meliodas="Sin of Gluttony",Geto="Salmon Sorcerer",Zeref="Wizard Saint",
        Whitebeard="Buddha Admiral",Aizen="The Thunderbolt"}
    local list,untilAt={},{}
    for _,folder in ipairs(order) do
        local chain=ctx.chains[folder]
        if chain then
            for i=1,#chain-1 do table.insert(list,{folder=folder,name=chain[i]}) end
            if extras[folder] then table.insert(list,{folder=folder,name=extras[folder]}) end
        end
    end
    local epoch,cursor,refresh,nextAction=0,0,0,0
    local fight,checking,potion,loaded
    local lastWeather,stableAt
    function self.enable(on)
        if self.enabled==on then return end
        epoch+=1
        self.enabled=on
        refresh=0
        if on then self.note="Checking Banshoman quest"; self.spent=0
        else self.note="Off" end
    end
    function self.result(r)
        if not fight or type(r)~="table" then return end
        if r.minibossCardName and r.minibossCardName~=fight.name then return end
        if r.border and r.border~="Chronicle" then return end
        if not r.rejected and (r.minibossCardName~=fight.name or type(r.won)~="boolean") then return end
        local name=fight.name
        local now=ctx.now()
        fight=nil
        ctx.release()
        if r.rejected then
            local locked=r.reason=="cant_fight_border" or r.reason=="invalid_border" or r.reason=="progression"
            untilAt[name]=now+math.max(3,tonumber(r.remaining) or (if locked then 300 else 8))
            self.note=name.." | "..tostring(r.reason or "Rejected")
        elseif r.won then
            checking={name=name,before=self.count,at=now}
            self.note="Checking Soul Essence: "..name
            refresh=0
        else
            untilAt[name]=now+15
            self.note="Lost: "..name
        end
        nextAction=now+0.8
    end
    local function sync(token)
        local row=ctx.quest()
        if epoch~=token or not ctx.live() then return false end
        assert(row and row.key=="banshoman","Quest sync unavailable")
        local n=tonumber(row.n)
        local finished=row.owned==true or (tonumber(row.step) or 0)>1 or (row.step==1 and n and n>=5)
        if finished then n=5 end
        if not finished and (row.status~="step" or row.step~=1) then
            self.note="Start the Banshoman Soul Essence quest first"
            return false
        end
        assert(n and n>=0 and n<=5,"Invalid quest progress")
        if not loaded then
            local saved=ctx.load()
            if saved and saved.count<=n then self.done=saved.done end
            loaded=true
        end
        if self.count and n<self.count then self.note="Waiting for quest sync"; return false end
        self.count=n
        if checking then
            if n==checking.before+1 then
                self.done[checking.name]=true
                ctx.save(n,self.done)
            elseif n==checking.before and ctx.now()-checking.at<3 then
                self.note="Confirming progress: "..checking.name
                return false
            end
            checking=nil
        end
        if finished then
            ctx.stop()
            self.note="Soul Essence complete | 5/5"
            return false
        end
        refresh=ctx.now()+10
        return true
    end
    function self.tick()
        local token=epoch
        local now=ctx.now()
        if not self.enabled or not ctx.live() or now<nextAction then return end
        if fight then
            if now-fight.at<150 then return end
            untilAt[fight.name]=now+15
            fight=nil
            ctx.release()
            refresh=0
        end
        if now>=refresh or checking then
            nextAction=now+1
            if not sync(token) then
                if not checking and token==epoch then nextAction=ctx.now()+8 end
                return
            end
        end
        now=ctx.now()
        local key=ctx.weather()
        if key~=lastWeather then lastWeather=key; stableAt=now+1 end
        if potion and ctx.stock()<=potion.before-potion.amount and now-potion.at>=2
            and (ctx.weatherAt()>=potion.at or key~=potion.key) then potion=nil end
        if key==target then
            if not ctx.free() then self.note="Waiting for a free battle slot"; return end
            for _=1,#list do
                cursor=cursor%#list+1
                local b=list[cursor]
                if not self.done[b.name] and (untilAt[b.name] or 0)<=now then
                    if epoch~=token or not ctx.live() or ctx.weather()~=target then return end
                    fight={name=b.name,at=now}
                    self.note="Chronicle | "..b.name
                    ctx.start(b.folder,b.name,"Chronicle")
                    return
                end
            end
            self.note="Waiting for Chronicle cooldowns or unlocks"
            return
        end
        local tier=ctx.tier(key)
        if not tier or tier>ctx.tier(target) or key=="enshroudingveil" then
            self.note="Rolling paused | protected or unknown weather"
            return
        end
        if potion then self.note="Waiting for inventory and weather confirmation"; return end
        local amount=tonumber(ctx.batch())
        if not amount or amount<1 or amount%1~=0 then self.note="Enter a positive whole number of pots"; return end
        local balance=ctx.stock()
        if balance<amount then self.note="Not enough Weather Potions for a full roll"; return end
        if not ctx.canRoll() or now<stableAt then self.note="Waiting for weather sync"; return end
        if epoch~=token or not ctx.live() or ctx.weather()~=key then return end
        potion={before=balance,amount=amount,key=key,at=now}
        self.spent+=amount
        self.note="Requested "..amount.." Weather Potions"
        ctx.roll(amount)
    end
    return self
end
