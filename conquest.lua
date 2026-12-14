addon.name = 'conquest'
addon.author = 'Conquest development prototype'
addon.version = '0.3.0'
require('common')
local db = require('map')
local pending = nil
local enabled = false
local recording = false
local count = 0
local function log(s) print('[Conquest] '..s) end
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
local function select_option(p,flag)
    return struct.pack('bbbbIHHHBBHH',0x5B,0x0A,0,0,p.item.NPC,p.item.Option,p.item.Index,p.index,flag,0,p.item.Zone,p.item.Menu)
end
ashita.events.register('packet_in','conquest_in',function(e)
    capture('IN',e)
    local p=pending
    if not p or type(e.data)~='string' or zone()~=p.item.Zone then return end
    local d=e.data
    if p.stage=='menu' and e.id==0x034 and #d>=48 then
        if struct.unpack('I',d,5)~=p.item.NPC or struct.unpack('H',d,41)~=p.index or struct.unpack('H',d,43)~=p.item.Zone or struct.unpack('H',d,45)~=p.item.Menu then return end
        e.blocked=true
        p.stage='first'; p.due=os.time()+2; p.deadline=os.time()+15
    elseif p.stage=='result' and e.id==0x020 and #d>=16 then
        if struct.unpack('H',d,13)==p.id and struct.unpack('I',d,5)==1 and d:byte(15)==0 then
            pending=nil; log('Matching inventory update received. Verify CP and item count in game.')
        end
    end
end)
ashita.events.register('d3d_present','conquest_tick',function()
    local p=pending
    if not p then return end
    local now=os.time()
    if now>=p.deadline or zone()~=p.item.Zone then pending=nil; log('Stopped: timeout or zone change. No retry; reopen NPC manually if needed.'); return end
    if p.stage~='first' and p.stage~='second' then return end
    if now<p.due then return end
    local ent=nearby(p.item.NPC)
    if not ent or ent.TargetIndex~=p.index or slots()<1 then pending=nil; log('Stopped: NPC or inventory changed.'); return end
    if p.stage=='first' then
        p.stage='second'; p.due=now+2
        send(0x05B,select_option(p,1))
    else
        p.stage='result'; p.deadline=now+15
        send(0x05B,select_option(p,0))
    end
end)
ashita.events.register('packet_out','conquest_out',function(e) capture('OUT',e) end)
ashita.events.register('command','conquest_cmd',function(e)
    local args=e.command:args()
    if args[1]~='/conquest' then return end
    e.blocked=true
    local cmd=(args[2] or 'help'):lower()
    if cmd=='enable' then
        enabled=true; log('Experimental single purchases enabled for this session. Use only with staff approval.')
    elseif cmd=='cancel' or cmd=='reset' then
        pending=nil; enabled=false; recording=false; log('Stopped. No further packets will be sent. Reopen NPC manually if needed.')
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
    elseif cmd=='buy' then
        if not enabled then log('Disabled by default. Obtain staff approval before /conquest enable.'); return end
        if pending or recording then log('Busy or recording.'); return end
        local name=table.concat(args,' ',3):lower()
        local id,item
        for k,v in pairs(db) do if name==v.Name:lower() or name==v.Alias or name==tostring(k) then id=k; item=v; break end end
        if not item then log('Unknown reward. /conquest list'); return end
        if zone()~=item.Zone or slots()<1 then log('Wrong zone or no free inventory slot.'); return end
        local ent=nearby(item.NPC)
        if not ent then log('Stand within 6 yalms of the captured NPC.'); return end
        pending={id=id,item=item,index=ent.TargetIndex,stage='menu',deadline=os.time()+15}
        send(0x01A,struct.pack('bbbbIHHHHfff',0x1A,0x0E,0,0,item.NPC,ent.TargetIndex,0,0,0,0,0,0))
        log('Waiting for matching NPC menu. One purchase only.')
    elseif cmd=='record' then
        if pending then log('Cancel purchase first.'); return end
        count=0; recording=true; log('Recording. Manually purchase one conquest item, then /conquest stop.')
    elseif cmd=='stop' then recording=false; pending=nil; log('Stopped. Captured '..count..' packets.')
    elseif cmd=='slots' then
        local inv=AshitaCore:GetMemoryManager():GetInventory()
        local max=inv:GetContainerCountMax(0); local free=0
        for i=1,max do local item=inv:GetContainerItem(0,i); if not item or item.Id==0 then free=free+1 end end
        log('Free inventory slots: '..free)
    else log('/conquest list | buy <name> | enable | cancel | record | stop | slots') end
end)
