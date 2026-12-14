addon.name = 'conquest'
addon.author = 'Conquest development prototype'
addon.version = '0.7.0'
require('common')
local db = require('map')
local pending = nil
local enabled = false
local bulkEnabled = false
local queue = nil
local MAX_BATCH = 80
local recording = false
local count = 0
local cp = nil
local cpTime = nil
local cpZone = nil
local cpPlayer = nil
local autoRefresh = true
local lastRefresh = 0
local refreshPending = nil
local REFRESH_INTERVAL = 15
local REFRESH_MIN = 5
local REFRESH_TIMEOUT = 10
local lastMessage='Ready. Purchasing disabled by default.'
local function log(s) lastMessage=s; print('[Conquest] '..s) end
local uiOpen={false}
local qty={1}
local selection=16844
local okImgui,imgui=pcall(require,'imgui')
local function capture(direction,e)
    if not recording then return end
    local id=e.id
    if direction=='IN' and id~=0x032 and id~=0x034 and id~=0x020 and id~=0x113 then return end
    if direction=='OUT' and id~=0x01A and id~=0x05B then return end
    local data=e.data
    if type(data)~='string' then return end
    count=count+1
    local hex=(data:gsub('.',function(c) return string.format('%02X ',string.byte(c)) end))
    local line=string.format('%s 0x%03X %s',direction,id,hex)
    local f=io.open(AshitaCore:GetInstallPath()..'addons\\conquest\\capture.txt','a')
    if f then f:write(line,'\n'); f:close() else log('Could not write capture.txt'); recording=false end
    if count>=100 then recording=false; log('Capture limit reached.') end
end
local function zone() return AshitaCore:GetMemoryManager():GetParty():GetMemberZone(0) end
local function playerKey()
    local ent=GetPlayerEntity()
    return ent and ent.ServerId or nil
end
local function freshCP()
    return cp and cpTime and cpPlayer and cpPlayer==playerKey() and cpZone==zone() and os.time()-cpTime>=0 and os.time()-cpTime<=30
end
local function showStatus()
    if not freshCP() then
        log('No recent currency data. Open Status > Currencies, close it, then use /conquest status.')
    else
        for _,nation in ipairs({"San d'Oria","Bastok","Windurst"}) do
            log(nation..': '..cp[nation]..' CP')
        end
        log('Currency snapshot age: '..(os.time()-cpTime)..' seconds.')
    end
    local player=AshitaCore:GetMemoryManager():GetPlayer()
    if player then
        local ok,nation,rank=pcall(function() return player:GetNation(),player:GetRank() end)
        if ok then
            local names={[0]="San d'Oria",[1]="Bastok",[2]="Windurst"}
            log('Allegiance: '..(names[nation] or 'Unknown')..' | Rank: '..tostring(rank))
        else log('Nation/rank API unavailable.') end
    end
    log('Conquest standing and cross-nation eligibility not verified.')
end
local function nearby(id)
    for i=0,2303 do
        local ent=GetEntity(i)
        if ent and ent.ServerId==id and ent.Distance and ent.Distance<=36 then return ent end
    end
end
local function slots()
    local inv=AshitaCore:GetMemoryManager():GetInventory()
    local free=0
    for i=1,inv:GetContainerCountMax(0) do
        local item=inv:GetContainerItem(0,i)
        if not item or item.Id==0 then free=free+1 end
    end
    return free
end
local function send(id,data) AshitaCore:GetPacketManager():AddOutgoingPacket(id,data:totable()) end
local function requestCP()
    local now=os.time()
    if pending or recording or not playerKey() or zone()==0 then return false end
    if refreshPending or now-lastRefresh<REFRESH_MIN then return false end
    lastRefresh=now
    refreshPending={time=now,player=playerKey(),zone=zone()}
    AshitaCore:GetPacketManager():AddOutgoingPacket(0x10F,{0x00,0x00,0x00,0x00})
    return true
end
local function select_option(p,flag)
    return struct.pack('bbbbIHHHBBHH',0x5B,0x0A,0,0,p.item.NPC,p.item.Option,p.item.Index,p.index,flag,0,p.item.Zone,p.item.Menu)
end
local function stopQueue(reason)
    pending=nil; queue=nil; cp=nil; cpTime=nil
    log(reason)
end
local function startNext()
    local q=queue
    if not q then return end
    if not enabled or not bulkEnabled or q.player~=playerKey() or zone()~=q.item.Zone then stopQueue('Queue stopped: session or location changed.'); return end
    if not freshCP() then return end
    local player=AshitaCore:GetMemoryManager():GetPlayer()
    local ok,nation,rank=pcall(function() return player:GetNation(),player:GetRank() end)
    local names={[0]="San d'Oria",[1]="Bastok",[2]="Windurst"}
    local ent=nearby(q.item.NPC)
    if not ok or names[nation]~=q.item.Nation or type(rank)~='number' or rank<q.item.Rank or not ent or slots()<1 or cp[q.item.Nation]<q.item.Cost then
        stopQueue('Queue stopped: eligibility, balance, NPC or inventory check failed.'); return
    end
    local balance=cp[q.item.Nation]
    cp=nil; cpTime=nil
    pending={id=q.id,item=q.item,index=ent.TargetIndex,stage='menu',deadline=os.time()+15,priorBalance=balance}
    send(0x01A,struct.pack('bbbbIHHHHfff',0x1A,0x0E,0,0,q.item.NPC,ent.TargetIndex,0,0,0,0,0,0))
    log('Queue purchase '..(q.done+1)..' of '..q.total)
end
ashita.events.register('packet_in','conquest_in',function(e)
    capture('IN',e)
    if e.id==0x113 and type(e.data)=='string' and #e.data>=16 then
        cp={["San d'Oria"]=struct.unpack('I',e.data,5),Bastok=struct.unpack('I',e.data,9),Windurst=struct.unpack('I',e.data,13)}
        cpTime=os.time(); cpZone=zone(); cpPlayer=playerKey()
        refreshPending=nil
    end
    local p=pending
    if not p or type(e.data)~='string' or zone()~=p.item.Zone then return end
    local d=e.data
    if p.stage=='menu' and e.id==0x034 and #d>=48 then
        if struct.unpack('I',d,5)~=p.item.NPC or struct.unpack('H',d,41)~=p.index or struct.unpack('H',d,43)~=p.item.Zone or struct.unpack('H',d,45)~=p.item.Menu then return end
        e.blocked=true
        p.stage='first'; p.due=os.time()+2; p.deadline=os.time()+15
    elseif p.stage=='result' and e.id==0x020 and #d>=16 then
        if struct.unpack('H',d,13)==p.id and struct.unpack('I',d,5)==1 and d:byte(15)==0 then
            if queue then
                queue.done=queue.done+1
                queue.priorBalance=p.priorBalance
                queue.due=os.time()+3
                queue.deadline=os.time()+45
                pending=nil; cp=nil; cpTime=nil
                if queue.done>=queue.total then stopQueue('Queue complete: '..queue.done..' matching inventory updates. Verify actual CP and items.')
                else log('Item received. Waiting for updated CP balance.') end
            else
                pending=nil; cp=nil; cpTime=nil; log('Matching inventory update received. Verify CP and item count in game.')
            end
        end
    end
end)
ashita.events.register('d3d_present','conquest_tick',function()
    local p=pending
    local now=os.time()
    if refreshPending and (refreshPending.player~=playerKey() or refreshPending.zone~=zone() or now-refreshPending.time>=REFRESH_TIMEOUT) then
        refreshPending=nil
        if queue and not p then stopQueue('Queue stopped: currency response missing or session changed.'); return end
    end
    if cp and (cpZone~=zone() or cpPlayer~=playerKey()) then cp=nil; cpTime=nil end
    if not p then
        if queue then
            local now=os.time()
            if now>=queue.deadline or queue.player~=playerKey() or zone()~=queue.item.Zone then stopQueue('Queue stopped: refresh timeout or location changed.')
            elseif now>=queue.due and freshCP() then
                if cp[queue.item.Nation]~=queue.priorBalance-queue.item.Cost then stopQueue('Queue stopped: CP debit does not match reference price.')
                else startNext() end
            elseif now>=queue.due and autoRefresh then
                requestCP()
            end
        elseif autoRefresh and uiOpen[1] and not recording and (not freshCP() or now-cpTime>=REFRESH_INTERVAL) and now-lastRefresh>=REFRESH_INTERVAL then
            requestCP()
        end
        return
    end
    local now=os.time()
    if now>=p.deadline or zone()~=p.item.Zone then stopQueue('Stopped: timeout or zone change. No retry; reopen NPC manually if needed.'); return end
    if p.stage~='first' and p.stage~='second' then return end
    if now<p.due then return end
    local ent=nearby(p.item.NPC)
    if not ent or ent.TargetIndex~=p.index or slots()<1 then stopQueue('Stopped: NPC or inventory changed.'); return end
    if p.stage=='first' then
        p.stage='second'; p.due=now+2
        send(0x05B,select_option(p,1))
    else
        p.stage='result'; p.deadline=now+15
        send(0x05B,select_option(p,0))
    end
end)
ashita.events.register('packet_out','conquest_out',function(e) capture('OUT',e) end)
local function command(args)
    local cmd=(args[2] or 'help'):lower()
    if cmd=='ui' then
        if not okImgui then log('ImGui unavailable. Chat commands still work.'); return end
        uiOpen[1]=not uiOpen[1]
        if uiOpen[1] and autoRefresh then requestCP() end
        return
    end
    if cmd=='refresh' then
        if requestCP() then log('Currency refresh requested.')
        else log('Refresh unavailable: busy, waiting for response, or rate limited.') end
    elseif cmd=='autorefresh' then
        local mode=(args[3] or ''):lower()
        if mode=='on' then autoRefresh=true
        elseif mode=='off' then autoRefresh=false
        else autoRefresh=not autoRefresh end
        log('Automatic currency refresh: '..(autoRefresh and 'On' or 'Off'))
        if autoRefresh then requestCP() end
    elseif cmd=='enable' then
        enabled=true; log('Experimental single purchases enabled for this session. Use only with staff approval.')
    elseif cmd=='enablebulk' then
        if not enabled then log('Enable single purchasing first, only with staff approval.'); return end
        bulkEnabled=true; log('Bulk queue enabled for this session; separate staff approval required.')
    elseif cmd=='cancel' or cmd=='reset' then
        pending=nil; queue=nil; bulkEnabled=false; enabled=false; recording=false; autoRefresh=false; refreshPending=nil; log('Stopped. Purchasing and auto refresh disabled. Reopen NPC manually if needed.')
    elseif cmd=='status' or cmd=='points' then
        showStatus()
    elseif cmd=='find' or cmd=='list' then
        local filter=table.concat(args,' ',3):lower()
        local nations={sandy="san d'oria",sandoria="san d'oria",bastok='bastok',windurst='windurst'}
        filter=nations[filter] or filter
        local ids={}
        for id in pairs(db) do ids[#ids+1]=id end
        table.sort(ids)
        local found=false
        for _,id in ipairs(ids) do
            local item=db[id]
            if filter=='' or filter=='all' or filter==item.Nation:lower() or (cmd=='find' and (item.Name:lower():find(filter,1,true) or tostring(id)==filter or item.Alias==filter)) then
                found=true
                log(item.Nation..' | '..item.Name..' | '..item.Cost..' CP (reference price) | ID '..id)
            end
        end
        if not found then log('No matching rewards. /conquest list all') end
    elseif cmd=='buy' or cmd=='buyall' or cmd:match('^buyamt%d+$') then
        if not enabled then log('Disabled by default. Obtain staff approval before /conquest enable.'); return end
        if pending or queue or recording then log('Busy or recording.'); return end
        if cmd~='buy' and not bulkEnabled then log('Bulk disabled. Separate staff approval and /conquest enablebulk required.'); return end
        local name=table.concat(args,' ',3):lower()
        local id,item
        for k,v in pairs(db) do if name==v.Name:lower() or name==v.Alias or name==tostring(k) then id=k; item=v; break end end
        if not item then log('Unknown reward. /conquest list'); return end
        if not freshCP() then if autoRefresh then requestCP() end; log('Currency snapshot missing or stale. Wait for refresh, then try again.'); return end
        local player=AshitaCore:GetMemoryManager():GetPlayer()
        local ok,nation,rank=pcall(function() return player:GetNation(),player:GetRank() end)
        local names={[0]="San d'Oria",[1]="Bastok",[2]="Windurst"}
        if not ok or names[nation]~=item.Nation or type(rank)~='number' or rank<item.Rank then
            log('Home-nation and minimum rank checks failed.'); return
        end
        if cp[item.Nation]<item.Cost then log('Insufficient CP against reference price.'); return end
        if zone()~=item.Zone or slots()<1 then log('Wrong zone or no free inventory slot.'); return end
        local ent=nearby(item.NPC)
        if not ent then log('Stand within 6 yalms of the captured NPC.'); return end
        if cmd~='buy' then
            local limit=math.min(MAX_BATCH,slots(),math.floor(cp[item.Nation]/item.Cost))
            local requested=cmd=='buyall' and limit or tonumber(cmd:match('^buyamt(%d+)$'))
            if not requested or requested<1 or requested>limit then log('Invalid quantity. Current maximum: '..limit); return end
            queue={id=id,item=item,total=requested,done=0,player=playerKey()}
            startNext()
            return
        end
        cp=nil; cpTime=nil
        pending={id=id,item=item,index=ent.TargetIndex,stage='menu',deadline=os.time()+15}
        send(0x01A,struct.pack('bbbbIHHHHfff',0x1A,0x0E,0,0,item.NPC,ent.TargetIndex,0,0,0,0,0,0))
        log('Waiting for matching NPC menu. One purchase only.')
    elseif cmd=='record' then
        if pending or queue then log('Cancel purchase first.'); return end
        count=0; recording=true; log('Recording. Manually purchase one conquest item, then /conquest stop.')
    elseif cmd=='stop' then
        recording=false; pending=nil; queue=nil; bulkEnabled=false; log('Stopped. Captured '..count..' packets.')
    elseif cmd=='slots' then
        log('Free inventory slots: '..slots())
    else log('/conquest ui | refresh | autorefresh on/off | status | points | list | buy <name> | buyamt10 <name> | buyall <name> | enable | enablebulk | cancel | record | stop | slots') end
end

ashita.events.register('command','conquest_cmd',function(e)
    local args=e.command:args()
    if args[1]~='/conquest' then return end
    e.blocked=true
    command(args)
end)

if okImgui then
    ashita.events.register('d3d_present','conquest_ui',function()
        if not uiOpen[1] then return end
        if imgui.Begin('Conquest Exchange##conquest',uiOpen) then
            imgui.Text('v0.7.0 - Pending staff approval')
            imgui.Separator()
            local fresh=freshCP()
            for _,nation in ipairs({"San d'Oria","Bastok","Windurst"}) do
                imgui.Text(nation..': '..(fresh and tostring(cp[nation]) or 'Refresh required')..' CP')
            end
            imgui.Text('Auto refresh: '..(autoRefresh and 'On' or 'Off'))
            if imgui.Button('Refresh CP') then command({'/conquest','refresh'}) end
            imgui.SameLine()
            if imgui.Button(autoRefresh and 'Auto refresh off' or 'Auto refresh on') then command({'/conquest','autorefresh'}) end
            if refreshPending then imgui.Text('Waiting for server currency response...')
            elseif fresh then imgui.Text('Currency age: '..(os.time()-cpTime)..' seconds')
            else imgui.TextWrapped('Awaiting fresh CP. Manual Currencies menu is a fallback.') end
            local free=slots()
            imgui.Text('Free inventory slots: '..free)
            local player=AshitaCore:GetMemoryManager():GetPlayer()
            local ok,nation,rank=pcall(function() return player:GetNation(),player:GetRank() end)
            local names={[0]="San d'Oria",[1]="Bastok",[2]="Windurst"}
            imgui.Text('Allegiance: '..(ok and (names[nation] or 'Unknown') or 'Unknown')..' | Rank: '..(ok and tostring(rank) or 'Unknown'))
            imgui.Separator()
            imgui.Text('Select reward:')
            for _,id in ipairs({16844,16712,16776}) do
                local item=db[id]
                if item and imgui.Button((selection==id and '> ' or '')..item.Name..'##reward'..id) then selection=id end
            end
            local item=db[selection]
            if item then
                imgui.Text(item.Nation..' | '..item.NPCName)
                imgui.Text('Rank '..item.Rank..' | '..item.Cost..' CP (reference)')
                local limit=fresh and math.min(MAX_BATCH,free,math.floor(cp[item.Nation]/item.Cost)) or 0
                imgui.SliderInt('Quantity',qty,1,MAX_BATCH)
                qty[1]=math.max(1,math.min(MAX_BATCH,math.floor(qty[1])))
                imgui.Text('Estimated cost: '..(qty[1]*item.Cost)..' CP')
                imgui.Text('Maximum by CP and slots: '..limit)
                imgui.Text('Single: '..(enabled and 'Enabled' or 'Disabled')..' | Bulk: '..(bulkEnabled and 'Enabled' or 'Disabled'))
                if pending or queue or recording then
                    imgui.Text('Busy - cancel to stop.')
                elseif enabled and fresh and ok and names[nation]==item.Nation and type(rank)=='number' and rank>=item.Rank and zone()==item.Zone and limit>=1 then
                    if imgui.Button('Buy one') then command({'/conquest','buy',tostring(selection)}) end
                    if bulkEnabled and qty[1]<=limit then
                        imgui.SameLine()
                        if imgui.Button('Buy quantity') then command({'/conquest','buyamt'..qty[1],tostring(selection)}) end
                    end
                    if bulkEnabled and imgui.Button('Buy all') then command({'/conquest','buyall',tostring(selection)}) end
                else
                    imgui.TextWrapped('Purchasing unavailable. Check approval, currency, rank, nation and location.')
                end
            end
            if imgui.Button('Cancel / disable') then command({'/conquest','cancel'}) end
            imgui.Separator()
            if queue then
                imgui.Text('Queue: '..queue.done..' / '..queue.total)
                if not pending then imgui.TextWrapped('Waiting for verified currency refresh.') end
            elseif pending then imgui.Text('Purchase: '..pending.stage)
            else imgui.Text('Idle') end
            imgui.TextWrapped(lastMessage)
        end
        imgui.End()
    end)
end
