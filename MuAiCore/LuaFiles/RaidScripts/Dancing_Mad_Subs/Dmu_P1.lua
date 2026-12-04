local P1 = { StateName = 'P1' }
local DM, MG, common, dispatch
local getFrameEntity, getFramePlayer
local source = debug and debug.getinfo(1, 'S').source
local sourceDir = source and source:match('^@(.*[/\\])')
local offlineCommon
local empty = {}
local frameDrawers, frameKickBuffJobs = {}, {}
local lineSpreadFallback, frameGuide
local mudEdgeDrawer, mudEdgeFlags
local kickDrawSeconds, firstKickWaitMs = 4, 30000

local function Cfg()
    local cfg = MG and MG.Config and MG.Config.DmuCfg
    return cfg and cfg.Enable ~= false and cfg.P1 or nil
end

local function Data()
    local data = MG and MG.DancingMad
    return data and data.P1
end

local function canDraw(cfg)
    return cfg.draw and DM.drawersReady ~= false
end

local function point(x, z)
    return { x = x, y = 0, z = z }
end

local center = point(100, 100)
local function finite(value)
    return type(value) == 'number' and math.abs(value) < math.huge
end

local function submitGuide(guide)
    if guide and next(guide) then frameGuide = guide end
end

local thGroup = { 'MT', 'ST', 'H1', 'H2' }
local dpsGroup = { 'D1', 'D2', 'D3', 'D4' }
local fireGroups = { thGroup, dpsGroup }
local th = { MT = true, ST = true, H1 = true, H2 = true }
local lineGroups = { { MT = true, H1 = true, D1 = true, D3 = true }, { MT = true, ST = true, D3 = true, D4 = true } }
local farRoles = { H1 = true, H2 = true, D3 = true, D4 = true }
local function lineGroup(cfg)
    return lineGroups[cfg.Line2Type == 1 and 1 or 2]
end

local caRockPositions = {
    MT = point(90, 103), D1 = point(90, 103), ST = point(110, 103), D2 = point(110, 103),
    H1 = point(88, 114), D3 = point(88, 114), H2 = point(112, 114), D4 = point(112, 114),
}
local lineSpread = {
    { MT = point(108, 95), D1 = point(108, 95), ST = point(92, 105), D2 = point(92, 105),
        H1 = point(88, 94), D3 = point(88, 94), H2 = point(112, 106), D4 = point(112, 106) },
    { MT = point(109, 97), D3 = point(109, 97), ST = point(91, 97), D4 = point(91, 97),
        H1 = point(91, 103), D1 = point(91, 103), H2 = point(109, 103), D2 = point(109, 103) },
}
local arrows = { [4876] = 'up', [4877] = 'down', [4878] = 'right', [4879] = 'left',
    [5079] = 'up', [5080] = 'down', [5081] = 'right', [5082] = 'left' }
local teleportPositions = {
    up_up = { point(112, 100), point(112, 106) }, left_left = { point(100, 88), point(106, 88) },
    down_down = { point(88, 100), point(88, 94) }, right_right = { point(100, 112), point(94, 112) },
    right_up = { up = point(112, 112), right = point(106, 112) },
    up_left = { left = point(112, 88), up = point(112, 94) },
    left_down = { down = point(88, 88), left = point(94, 88) },
    down_right = { right = point(88, 112), down = point(88, 106) },
}
-- 原版两套箭头坐标只在同向的第一落点不同。保留其 x/z 表形状。
local teleportOffsets = {
    up_up = { x = 112, z = 99 }, left_left = { x = 99, z = 88 },
    down_down = { x = 88, z = 99 }, right_right = { x = 99, z = 112 },
}
for _, positions in pairs(teleportPositions) do
    for _, pos in pairs(positions) do pos.y = nil end
end

local firstSpread = {
    { MT = point(99.5, 94), ST = point(94, 99.5), H1 = point(99.5, 84), H2 = point(84, 99.5),
        D1 = point(100.5, 106), D2 = point(106, 100.5), D3 = point(100.5, 116), D4 = point(116, 100.5) },
    { MT = point(94, 100.5), ST = point(99.5, 106), H1 = point(84, 100.5), H2 = point(99.5, 116),
        D1 = point(106, 99.5), D2 = point(100.5, 94), D3 = point(116, 99.5), D4 = point(100.5, 84) },
}

function P1.ResetState()
    return {
        Death = { Timer = 0, InState = false }, Death2 = { Timer = 0, OnDraw = false },
        Fire1 = { GatherPlayers = {}, Time = 0, linkGuideFinish = false },
        Beam = { Time = 0 }, Tower = { Aoe = {} }, Half = { Timer = 0 },
        Line2 = { Timer = 0 }, Line3 = { Timer = 0 },
        Shit = { StateTimer = 0, Boomed = {}, first = true }, TeleTrouncing = { Timer = 0 },
        Turn1 = { NextState = 'P1DeathBfLine2', thGroupGuidePos = point(91, 100),
            dpsGroupGuidePos = point(109, 100), offSetTh = point(1, 0), offSetDps = point(-1, 0) },
        Turn2 = { NextState = 'P1Turn2End', offSetTh = point(0, 1), offSetDps = point(0, -1) },
        Turn3 = { NextState = 'P1SleepOrConfused', thGroupGuidePos = point(94, 94),
            dpsGroupGuidePos = point(106, 106), offSetTh = point(1, 1), offSetDps = point(-1, -1) },
        LastLink = { exchanged = false, Timer = 0, GuideData = {
            MT = { x = 100, z = 92 }, ST = { x = 108, z = 100 },
            H1 = { x = 84, z = 100 }, H2 = { x = 100, z = 116 },
            D1 = { x = 92, z = 100 }, D2 = { x = 100, z = 108 },
            D3 = { x = 100, z = 84 }, D4 = { x = 116, z = 100 },
        } },
        AutoLookAt = { enable = false, Timer = 0 },
        FireThunder = { GatherPlayers = {}, Thunders = {}, Time = 0, DrawCalled = false,
            BaseGuideData = {
                H1 = point(100, 85.86), D1 = point(107.07, 92.93), D4 = point(114.14, 100),
                MT = point(92.93, 92.93), D2 = point(107.07, 107.07), H2 = point(85.86, 100),
                ST = point(92.93, 107.07), D3 = point(100, 114.14),
            },
        },
    }
end

local function cacheFire1KnockbackGroup(fire, linePlayerID, hasPlayerLine)
    if fire.knockbackTh ~= nil or fire.linkGuideFinish or not MG.Party or not MG.HasLine then return end
    local counts, seen = { 0, 0 }, {}
    for index, group in ipairs(fireGroups) do
        for _, job in ipairs(group) do
            local member = MG.Party[job]
            local id = member and member.id
            if not id or id == 0 or seen[id] then return end
            seen[id] = true
            local hasLine = hasPlayerLine
            if id ~= linePlayerID then hasLine = MG.HasLine(id, 45) end
            if hasLine then counts[index] = counts[index] + 1 end
        end
    end
    if counts[1] == 4 and counts[2] == 0 then fire.knockbackTh = true
    elseif counts[1] == 0 and counts[2] == 4 then fire.knockbackTh = false end
end

local function kickPosition(entity)
    local pos = entity and entity.pos
    if pos and finite(pos.x) and finite(pos.z) then return pos end
end

local function needsKickBuffThisFrame()
    return DM.InState('P1BuffTurn1') or DM.InState('P1Line3_2') or DM.InState('P1ArrowPut')
        or (DM.InState('P1BeamEnd') and TimeSince(Data().Beam.Time) >= 4000)
end

local function pollKnownKickBuff(holder)
    local member = MG.Party[holder.job]
    if member and member.id == holder.id then return TensorCore.getBuff(holder.id, 5078), true end
end

--- 绘制击退
local drawBuffKick = function(timing, force)
    if not canDraw(Cfg()) or not MG.Party then return end
    local data = Data()
    if data.kickTrapFinished then return end
    local checkedAt = Now()
    -- 见到自然开场时先等连环环陷阱。真假火结束或开场超过 30 秒就开始查，覆盖中途恢复。
    if data.firstKickWaitFrom and checkedAt - data.firstKickWaitFrom < firstKickWaitMs
            and DM.BeLowState('P1TrueFalse1End') then return end
    if data.kickRecheckAt and checkedAt < data.kickRecheckAt and not (force or needsKickBuffThisFrame()) then return end
    data.kickRecheckAt = nil
    local beforeRead = timing and PerfClock()
    local known = data.kickHolders
    local job1, id1, buff1, job2, id2, buff2
    local knownBuff1, knownBuff2
    if known then
        local checked1, checked2
        knownBuff1, checked1 = pollKnownKickBuff(known[1])
        knownBuff2, checked2 = pollKnownKickBuff(known[2])
        if timing and (checked1 or checked2) then timing.kickCarrierScan = true end
    end
    if knownBuff1 and knownBuff2 and finite(knownBuff1.duration) and finite(knownBuff2.duration) then
        job1, id1, buff1 = known[1].job, known[1].id, knownBuff1
        job2, id2, buff2 = known[2].job, known[2].id, knownBuff2
    else
        if timing then timing.kickTeamScan = true end
        for job, member in pairs(MG.Party) do
            local buff
            if known and job == known[1].job and member.id == known[1].id then
                buff = knownBuff1
            elseif known and job == known[2].job and member.id == known[2].id then
                buff = knownBuff2
            elseif member.id then
                buff = TensorCore.getBuff(member.id, 5078)
            end
            if buff and finite(buff.duration) then
                if not buff1 then
                    job1, id1, buff1 = job, member.id, buff
                else
                    job2, id2, buff2 = job, member.id, buff
                    break
                end
            end
        end
    end

    local count = buff2 and 2 or (buff1 and 1 or 0)
    local longestDuration, shortestDuration = 0, math.huge
    local previousCount = #frameKickBuffJobs
    local sources, sourceIds
    for i = 1, count do
        local job, id, buff = job1, id1, buff1
        if i == 2 then job, id, buff = job2, id2, buff2 end
        frameKickBuffJobs[i] = job
        local duration = buff.duration
        if duration > longestDuration then longestDuration = duration end
        if duration < shortestDuration then shortestDuration = duration end
        if duration < kickDrawSeconds then
            if not sourceIds then sources, sourceIds = {}, {} end
            sourceIds[id] = true
            local pos = kickPosition(getFrameEntity(id))
            if pos then sources[#sources + 1] = pos end
        end
    end
    for i = count + 1, previousCount do frameKickBuffJobs[i] = nil end
    -- 只保留已确认的角色和 ID。接近绘图窗时恢复逐帧读取，结算事件也会清掉等待。
    local kickRecheckMs = shortestDuration > 16 and 1000 or (shortestDuration > 8 and 500 or 200)
    if count == 2 and shortestDuration > kickDrawSeconds + kickRecheckMs / 1000 then
        if not (knownBuff1 and knownBuff2) then
            data.kickHolders = { { job = job1, id = id1 }, { job = job2, id = id2 } }
        end
        data.kickRecheckAt = checkedAt + kickRecheckMs
    else
        data.kickHolders = nil
    end
    local beforeDraw = timing and PerfClock()
    if sources and #sources > 0 then
        local player = getFramePlayer()
        local playerPos = kickPosition(player)
        for _, pos in ipairs(sources) do
            if DM.cyanDrawer then DM.cyanDrawer:addCircle(pos.x, MG.drawerY, pos.z, 6) end
            if DM.greenDrawer and playerPos and player.id and not sourceIds[player.id] then
                local distance = TensorCore.getDistance2d(pos, playerPos)
                if distance < 6 then
                    local kickDis = 15
                    local heading = TensorCore.getHeadingToTarget(pos, playerPos)
                    DM.greenDrawer:addArrow(playerPos.x, MG.drawerY, playerPos.z, heading, kickDis - 0.4, 0.2, 0.4, 0.2, true)
                end
            end
        end
    end
    if timing then
        timing.kickDrawMs = PerfClock() - beforeDraw
        timing.kickReadMs = beforeDraw - beforeRead
    end
    return longestDuration, frameKickBuffJobs
end

-- 开启绘图时复用本帧的 5078 查询。关闭绘图时查到首个匹配者即返回。
local hasKickBuffAtLeast = function(longestDuration, seconds)
    if longestDuration == nil then return MG.IsAnyMemberHasBuff and MG.IsAnyMemberHasBuff(5078, seconds) end
    return longestDuration >= seconds
end

-- 真假火和冰雷都用 47764 读条，按当前阶段保存本次读条的查询时间。
local function fireResolveData()
    if DM.BeLowState('P1TrueFalse2', true) then return Data().Fire1 end
    if DM.InState('P1FireThunder') then return Data().FireThunder end
end

local function pollPhaseBuff(timing, buffId, checkAt)
    -- 没有收到开场信号时照常读 Buff。时间只用于跳过确定尚未结算的更新。
    if checkAt and Now() < checkAt then return false end
    local started = timing and PerfClock()
    local found = MG.IsAnyMemberHasBuff and MG.IsAnyMemberHasBuff(buffId)
    if timing then
        local elapsed = PerfClock() - started
        timing.phaseBuffReadMs = (timing.phaseBuffReadMs or 0) + elapsed
    end
    return found
end

local function updateCone(data, cfg)
    local death = data.Death
    if not death or not death.InState or not death.Timer or death.Timer <= 0 then return end
    local elapsed = TimeSince(death.Timer)
    if elapsed >= 9000 then
        death.InState, death.MT, death.ST, death.Timer = false, nil, nil, 0
        if DM.InState('P1Line2_2') then DM.ChangeState('P1DeathBfLine3') end
        return
    end
    if not canDraw(cfg) or not DM.redDrawer then return end
    local role = elapsed < 6000 and 'MT' or 'ST'
    local target = death[role]
    if not target then
        local mt = TensorCore.getEntityByGroup and TensorCore.getEntityByGroup('Main Tank', 'Nearest')
        if role == 'ST' and mt then
            for job, member in pairs(MG.Party or empty) do
                if (job == 'MT' or job == 'ST') and member.id and member.id ~= mt.id then target = member; break end
            end
        else
            target = mt
        end
        death[role] = target
        return
    end
    local pos = kickPosition(getFrameEntity(target.id))
    local bossPos = kickPosition(MG.GetCurRaidBoss and MG.GetCurRaidBoss())
    if pos and bossPos then
        local dir = TensorCore.getHeadingToTarget(bossPos, pos)
        DM.redDrawer:addCone(bossPos.x, MG.drawerY, bossPos.z, 30, math.pi * 2 / 3, dir)
    end
end

function P1.ReleaseFace(keepPending)
    local data = Data()
    local face = data and data.AutoLookAt
    if not common or not face then return true end
    local legacy = face.enable and not face.managed
    if keepPending and not (legacy or face.managed) then return true end
    -- 旧脚本只记录 enable。接管后由 RaidCommon 记住尚未解开的锁。
    if (legacy or face.managed) and not common.unlockFace(legacy == true, legacy == true) then
        face.managed, face.releasing = true, true
        return false
    end
    face.enable, face.managed, face.releasing = false, nil, nil
    face.Timer, face.boss, face.bossId = 0, nil, nil
    return true
end

local function updateFace(data, cfg)
    local face = data.AutoLookAt
    if not face then return end
    if face.releasing or not cfg.guide or not cfg.autoLookAt
            or DM.OverState('P1End', true) or (face.enable and not face.managed) then
        P1.ReleaseFace()
        return
    end
    if not face.Timer or face.Timer == 0 or not common then return end
    local elapsed = TimeSince(face.Timer)
    if elapsed >= 11000 then
        local wasLocked = face.enable
        if P1.ReleaseFace() and wasLocked and MG.Info then MG.Info('P1锁定面向结束。') end
    elseif elapsed > 8000 and not face.enable then
        local playerPos = kickPosition(getFramePlayer())
        local boss = getFrameEntity(face.bossId or (face.boss and face.boss.id))
        local bossPos = kickPosition(boss)
        local cid = boss and (boss.contentid or boss.contentID)
        if not playerPos or not bossPos or (cid ~= 2015166 and cid ~= 2015167) then return end
        if face.managed then
            if not common.unlockFace() then return end
            face.managed = nil
        end
        local heading = TensorCore.getHeadingToTarget(playerPos, bossPos) + (cid == 2015166 and math.pi or 0)
        local locked, partial = common.lockFace(heading, cfg.hardLock)
        face.managed = locked or partial or face.managed
        if locked then
            face.enable = true
            if MG.Info then MG.Info('P1锁定面向开始，面向：' .. string.format('%.2f', heading)) end
        end
    end
end

local function guideAndDrawL2L3(line, north)
    local cfg = Cfg()
    local members = line.DisPlayers or empty
    if canDraw(cfg) and #members > 0 then
        local main, getDrawer, create = MG.Config.Main, MG.GetFrameDrawer, MG.CreateDrawer
        local drawer
        if type(getDrawer) == 'function' then
            if main then drawer = getDrawer(frameDrawers, 'Dmu_P1.lineSpread', 1, 0.5, 0, 0.3, 2) end
        elseif type(create) == 'function' then
            local flags = main and main.DrawerType
            if not lineSpreadFallback or lineSpreadFallback.flags ~= flags or lineSpreadFallback.create ~= create then
                local value = create(1, 0.5, 0, 0.3, 2)
                lineSpreadFallback = value and { flags = flags, create = create, drawer = value } or nil
            end
            drawer = lineSpreadFallback and lineSpreadFallback.drawer
        end
        if drawer then
            for _, id in ipairs(members) do
                local pos = kickPosition(getFrameEntity(id))
                if pos then drawer:addCircle(pos.x, MG.drawerY, pos.z, 5) end
            end
        end
    end
    if not cfg.guide or #members == 0 or not MG.Party then return end
    if line.Guide2 then submitGuide(line.Guide2); return end
    local ca = cfg.blackMudType == 2
    local positions = ca and caRockPositions or lineSpread[cfg.Line2Type == 1 and 1 or 2]
    local guide = {}
    for job, member in pairs(MG.Party) do
        if table.contains(members, member.id) then
            local pos = positions[job]
            if pos then guide[job] = ca and north and point(200 - pos.x, 200 - pos.z) or pos end
        else
            guide[job] = center
        end
    end
    if next(guide) then line.Guide2 = guide end
end

local function collectKickBuffJobs(frameJobs)
    if frameJobs then
        if #frameJobs >= 2 then return { frameJobs[1], frameJobs[2] } end
        return
    end
    local first
    for job, member in pairs(MG.Party or empty) do
        if member.id and TensorCore.hasBuff(member.id, 5078) then
            if first then return { first, job } end
            first = job
        end
    end
end

local function memberPos(job)
    local member = MG.Party and MG.Party[job]
    return member and member.id and kickPosition(getFrameEntity(member.id))
end

local function turnBuff(turn, frameJobs, finished, guideOverride)
    if finished then DM.ChangeState(turn.NextState); return end
    if not turn.BuffJobs then
        local jobs = collectKickBuffJobs(frameJobs)
        if jobs then
            turn.BuffJobs = jobs
            for _, job in ipairs(jobs) do
                if job == MG.SelfPos then turn.SelfGroupTurner = job; return end
            end
            for _, job in ipairs(jobs) do
                if th[job] == th[MG.SelfPos] then turn.SelfGroupTurner = job; break end
            end
        end
        return
    end
    if not Cfg().guide or not MG.Party then return end
    if guideOverride then guideOverride(turn); return end
    local thJob, dpsJob
    for _, job in ipairs(turn.BuffJobs) do
        if th[job] then thJob = job else dpsJob = job end
    end
    local thGoal, dpsGoal = turn.thGroupGuidePos, turn.dpsGroupGuidePos
    local thPos, dpsPos = memberPos(thJob), memberPos(dpsJob)
    if not (thPos and dpsPos and thGoal and dpsGoal and turn.offSetTh and turn.offSetDps) then return end
    local thOthers = MG.VectorXZAdd(TensorCore.getDistance2d(thPos, thGoal) < 2 and thPos or thGoal, turn.offSetTh)
    local dpsOthers = MG.VectorXZAdd(TensorCore.getDistance2d(dpsPos, dpsGoal) < 2 and dpsPos or dpsGoal, turn.offSetDps)
    local guide = { [thJob] = thGoal, [dpsJob] = dpsGoal }
    for job in pairs(MG.Party) do guide[job] = guide[job] or (th[job] and thOthers or dpsOthers) end
    submitGuide(guide)
end

-- 两边各四层黑泥必须有共同覆盖区。只使用已采集的真实八个物体，缺失时等待。
local getCaPuddles = function()
    local data = Data()
    local shits = (data.Line3 or empty).Shits
    if shits == nil or #shits ~= 8 then return nil end
    local cached = data.Shit.caPuddles
    if cached and cached.source == shits then return cached end
    local groups, seen = { north = {}, south = {} }, {}
    for _, ent in ipairs(shits) do
        local pos = kickPosition(ent)
        if not pos or not ent.id or seen[ent.id]
                or pos.x < 80 or pos.x > 120 or pos.z <= 80 or pos.z >= 120
                or pos.z == 100 then
            return nil
        end
        seen[ent.id] = true
        table.insert(pos.z < 100 and groups.north or groups.south, pos)
    end
    local result = { centers = {}, innerEdges = {}, source = shits }
    for side, positions in pairs(groups) do
        if #positions ~= 4 then return nil end
        local center = { x = 0, y = 0, z = 0 }
        local innerEdge = positions[1].z
        for _, pos in ipairs(positions) do
            center.x, center.z = center.x + pos.x / 4, center.z + pos.z / 4
            innerEdge = side == 'north' and math.max(innerEdge, pos.z) or math.min(innerEdge, pos.z)
        end
        -- 目标在四层共同覆盖区的内侧，放击退的人也跟入同一目标。
        local target = { x = center.x, y = 0, z = center.z + (side == 'north' and 2 or -2) }
        for _, pos in ipairs(positions) do
            local dx, dz = target.x - pos.x, target.z - pos.z
            if dx * dx + dz * dz >= 16 then return nil end
        end
        result[side] = target
        result.centers[side], result.innerEdges[side] = center, innerEdge
    end
    data.Shit.caPuddles = result
    return result
end

-- 在击退前按真实传毒源与 6 米范围锁定四人组；不能在击退后按职业或当前位置重新分组。
local captureCaTrapGroups = function(dataTable)
    if dataTable.BuffJobs == nil or #dataTable.BuffJobs ~= 2 then return nil end
    local groups, entities, seen = {}, {}, {}
    for job, member in pairs(MG.Party or empty) do
        local pos = member.id and kickPosition(getFrameEntity(member.id))
        if not pos or seen[member.id] then return end
        entities[job], seen[member.id] = pos, true
    end
    for _, owner in ipairs(dataTable.BuffJobs) do
        local pos = entities[owner]
        if pos == nil or math.abs(pos.z - 100) < 0.5 then return nil end
        local side = pos.z < 100 and 'north' or 'south'
        if groups[side] ~= nil then return nil end
        groups[side] = { owner = owner, members = {}, source = point(pos.x, pos.z) }
    end
    if groups.north == nil or groups.south == nil then return nil end
    for job, pos in pairs(entities) do
        local north = TensorCore.getDistance2d(pos, groups.north.source) < 6
        local south = TensorCore.getDistance2d(pos, groups.south.source) < 6
        if north == south then return nil end
        table.insert((north and groups.north or groups.south).members, job)
    end
    if #groups.north.members ~= 4 or #groups.south.members ~= 4 then return nil end
    return groups
end

local guideCaSoak = function()
    local turn = Data().Turn2
    local groups, puddles = turn.caGroups, getCaPuddles()
    if groups == nil or puddles == nil then
        MG.LogOnce('P1Ca', 'soak_groups_incomplete', '击退前四人组未确认，暂不生成踩泥指路')
        return
    end
    local guide = {}
    for side, group in pairs(groups) do
        if not group.landed then
            local landed = 0
            for _, job in ipairs(group.members) do
                if job ~= group.owner then
                    local pos = memberPos(job)
                    if pos and ((side == 'north' and pos.z > 100) or (side == 'south' and pos.z < 100)) then
                        landed = landed + 1
                    end
                end
            end
            -- 原击退源不参与此判断；只观察本组三名受击退者是否已过中线。
            group.landed = landed == 3
        end
        if group.landed then
            local target = side == 'north' and puddles.south or puddles.north
            for _, job in ipairs(group.members) do
                -- 三名受击退者去对面，免疫击退的原源留在原侧，接对面来的三人。
                guide[job] = job == group.owner and puddles[side] or target
            end
        else
            -- 47783 结算和实际击退之间有延迟。源原地等候，受击退者不画返回起点的箭头。
            guide[group.owner] = group.source
        end
    end
    submitGuide(guide)
end

local guideCaTrap = function(dataTable)
    -- 默认预站位 TN 北、DPS 南；已形成的实际四人组优先，接击退者朝场中跨场进泥。
    if Data().Half.offSetX ~= nil then
        local guide = {}
        for job in pairs(MG.Party or empty) do
            guide[job] = { x = 100 + Data().Half.offSetX * 2, y = 0, z = 100 }
        end
        submitGuide(guide)
        return
    end
    local puddles = getCaPuddles()
    if puddles == nil then
        MG.LogOnce('P1Ca', 'puddles_incomplete', '八人C-A黑泥位置不完整，暂不指路')
        return
    end
    local groups = captureCaTrapGroups(dataTable)
    local owners = {}
    if groups ~= nil then
        owners.north, owners.south = groups.north.owner, groups.south.owner
    else
        for _, job in ipairs(dataTable.BuffJobs) do
            local side = th[job] == true and 'north' or 'south'
            if owners[side] ~= nil then
                MG.LogOnce('P1Ca', 'trap_owners_invalid', '八人C-A击退源分组不完整，暂不指路')
                return
            end
            owners[side] = job
        end
    end
    if #dataTable.BuffJobs ~= 2 or owners.north == nil or owners.south == nil then
        MG.LogOnce('P1Ca', 'trap_owners_invalid', '八人C-A击退源分组不完整，暂不指路')
        return
    end
    local guide = {}
    for side, owner in pairs(owners) do
        local targetSide = side == 'north' and 'south' or 'north'
        local target = puddles[targetSide]
        local source = { x = puddles.centers[side].x, y = 0,
            z = puddles.innerEdges[side] + (side == 'north' and 5.5 or -5.5) }
        -- 放泥移到 12 米后，从共同覆盖区反推 1 米站位加 14 米击退；
        -- 仅在比避开本侧黑泥所需位置更靠场中时采用，最后统一检查两组安全距离。
        local tx, tz = target.x - source.x, target.z - source.z
        local targetDistance = math.sqrt(tx * tx + tz * tz)
        if targetDistance > 15 then
            source = { x = target.x - tx / targetDistance * 15, y = 0,
                z = target.z - tz / targetDistance * 15 }
        end
        local live = memberPos(owner)
        if not live then
            MG.LogOnce('P1Ca', 'missing_trap_owner_' .. owner, '八人C-A击退源实体不可用，暂不指路')
            return
        end
        local anchor = source
        if TensorCore.getDistance2d(live, source) < 1 then anchor = live end
        local dx, dz = target.x - anchor.x, target.z - anchor.z
        local distance = math.sqrt(dx * dx + dz * dz)
        if distance < 1 then return end
        dx, dz = dx / distance, dz / distance
        local receiver = { x = anchor.x + dx, y = 0, z = anchor.z + dz }
        -- 接击退者离源 1 米，再沿该方向被推 14 米，必须直接进入对面四层共同覆盖区。
        local landing = { x = receiver.x + dx * 14, z = receiver.z + dz * 14 }
        for _, ent in ipairs(puddles.source) do
            local pos = kickPosition(ent)
            if not pos or TensorCore.getDistance2d(source, pos) <= 5
                    or TensorCore.getDistance2d(anchor, pos) <= 5
                    or TensorCore.getDistance2d(receiver, pos) <= 5
                    or ((pos.z < 100) == (targetSide == 'north')
                        and TensorCore.getDistance2d(landing, pos) >= 4) then
                MG.LogOnce('P1Ca', 'trap_landing_invalid', '八人C-A击退落点不能覆盖四层黑泥，暂不指路')
                return
            end
        end
        for job in pairs(MG.Party or empty) do
            local inGroup = groups ~= nil and table.contains(groups[side].members, job)
                    or groups == nil and ((side == 'north') == (th[job] == true))
            if inGroup then guide[job] = job == owner and source or receiver end
        end
    end
    for job, pos in pairs(guide) do
        local inNorth = groups ~= nil and table.contains(groups.north.members, job)
                or groups == nil and th[job] == true
        local otherOwner = inNorth and owners.south or owners.north
        if not guide[otherOwner] or TensorCore.getDistance2d(pos, guide[otherOwner]) <= 6 then
            MG.LogOnce('P1Ca', 'trap_groups_overlap', '八人C-A两组传毒范围重叠，暂不指路')
            return
        end
    end
    submitGuide(guide)
end

local function fireReady(fire)
    if not fire or (fire.BossMark ~= 673 and fire.BossMark ~= 674) then return false end
    if fire.PlayerMark == 127 then return true end
    local ids = fire.GatherPlayers
    local first, second = ids and ids[1], ids and ids[2]
    return fire.PlayerMark == 128 and type(first) == 'number' and type(second) == 'number'
        and first > 0 and second > 0 and first ~= second
end

local function fireSpreads(fire)
    return (fire.BossMark == 674) == (fire.PlayerMark == 127)
end

local function drawFire(fire, cfg)
    if not canDraw(cfg) or not fireReady(fire) or fire.DrawCalled then return end
    local spread = fireSpreads(fire)
    local player = not spread and fire.PlayerMark == 127 and getFramePlayer()
    local drawer
    local function draw(id)
        if not id then return end
        if not drawer then drawer = MG.CreateDrawer(spread and 1 or 0, spread and 0 or 1, 0, 0.3, 2, -1) end
        drawer:addTimedCircleOnEnt(6000, id, 5)
    end
    if spread then
        for _, member in pairs(MG.Party or empty) do draw(member.id) end
    elseif fire.PlayerMark == 127 then
        draw(player and player.id)
    else
        for _, id in ipairs(fire.GatherPlayers) do draw(id) end
    end
    if drawer then fire.DrawCalled = true end
end

local function groupGuide(tank, dps)
    local guide = {}
    for job in pairs(MG.Party or empty) do guide[job] = th[job] and tank or dps end
    if next(guide) then return guide end
end

local function firstFire(data, cfg)
    local fire = data.Fire1
    if not fire or not fireReady(fire) then return end
    drawFire(fire, cfg)
    DM.ChangeState('P1TrueFalse2')
end

local function firstFireGuide(data, cfg, timing)
    local fire = data.Fire1
    if not fire then return end
    if pollPhaseBuff(timing, 2941, fire.resolveCheckAt) then
        DM.ChangeState('P1TrueFalse1End')
        fire.Time = Now()
    else
        drawFire(fire, cfg)
    end
    local mode2 = cfg.Fire1Type == 2
    if not cfg.guide or not finite(fire.iceDir) or not fireReady(fire) or mode2 and fire.knockbackTh == nil then return end
    if not fire.GuideData or not next(fire.GuideData) then
        local direction = fire.iceDir
        local diagonal = (0 < direction and direction < math.pi / 2)
            or (math.pi < direction and direction < math.pi * 3 / 2)
        local guide
        if fireSpreads(fire) then
            guide = firstSpread[diagonal and 2 or 1]
        else
            guide = groupGuide(point(96, diagonal and 104 or 96), point(104, diagonal and 96 or 104))
        end
        if mode2 and guide and guide.MT and (guide.MT.z < 100) == fire.knockbackTh then
            local rotated = {}
            for job, pos in pairs(guide) do rotated[job] = point(200 - pos.x, 200 - pos.z) end
            guide = rotated
        end
        fire.GuideData = guide
    elseif fire.linkGuideFinish then
        submitGuide(fire.GuideData)
    elseif not fire.GuideDataLink then
        local guide = {}
        for job, member in pairs(MG.Party or empty) do
            local tank = th[job] == true
            local dest = fire.GuideData[job]
            local linked
            if mode2 then linked = tank == fire.knockbackTh
            elseif member.id and MG.HasLine then linked = MG.HasLine(member.id, 45) end
            if dest then
                local left = (mode2 and dest.x < 100) or (not mode2 and tank)
                guide[job] = linked and point(left and 98 or 102, 88) or dest
            end
        end
        if next(guide) then fire.GuideDataLink = guide end
    else
        submitGuide(fire.GuideDataLink)
    end
end

local thunderDirections = {
    Left13 = { 7, 3 }, Left24 = { 3, 7 }, Right13 = { 1, 5 }, Right24 = { 5, 1 },
}
local function thunderMoveTable(fire, aoe)
    local thunder = DM.CalcThunderType(aoe)
    for kind, directions in pairs(thunderDirections) do
        if thunder == DM.ThunderType[kind] and thunder ~= nil then
            local left = kind == 'Left13' or kind == 'Left24'
            local result = {}
            for job in pairs(fire.BaseGuideData or empty) do
                local swap = left and (job == 'MT' or job == 'D2') or not left and (job == 'ST' or job == 'D1')
                result[job] = math.pi * directions[swap and 2 or 1] / 4
            end
            if next(result) then return result end
        end
    end
end

local function fireThunder(data, cfg, timing)
    local fire = data.FireThunder
    if not fire then return end
    if pollPhaseBuff(timing, 2941, fire.resolveCheckAt) then DM.ChangeState('P1End'); return end
    if not fireReady(fire) then return end
    -- 火点名与雷方向分开收集。雷先到时不提前占用 DrawCalled。
    if not fire.MoveTable then return end
    drawFire(fire, cfg)
    if not cfg.guide then return end
    if fire.GuideData and table.size(fire.GuideData) >= 8 then
        submitGuide(fire.GuideData)
        return
    end
    local positions = {}
    for job, pos in pairs(fire.BaseGuideData or empty) do
        local heading = fire.MoveTable[job]
        if not finite(heading) then return end
        positions[job] = TensorCore.getPosInDirection(pos, heading, 0.5)
    end
    if table.size(positions) == 8 then
        if fireSpreads(fire) then fire.GuideData = positions
        else fire.GuideData = groupGuide(positions.MT, positions.D2) end
    end
end

local beamOrigin = { x = 100, y = 0, z = 70 }
local function prepareBeam(data, cfg, timing)
    local beam, fire = data.Beam, data.Fire1
    if not beam or not fire then return end
    local draw = canDraw(cfg) and MG.GetFrameDrawer
    if (draw or cfg.guide) and MG.Party then
        local xByRole = cfg.guide and {}
        for job, member in pairs(MG.Party) do
            local pos = member.id and kickPosition(getFrameEntity(member.id))
            if pos then
                if xByRole then xByRole[job] = pos.x end
                if draw then
                    local dir = TensorCore.getHeadingToTarget(beamOrigin, pos)
                    MG.GetFrameDrawer(frameDrawers, 'Dmu_P1.Update.2', 0, 1, 1, 0.3, 2, 1)
                        :addRect(beamOrigin.x, MG.drawerY, beamOrigin.z, 60, 6, dir, false)
                end
            end
        end
        if xByRole then
            local order = beam.Order or cfg.BeamOrder
            beam.Order = order
            local ready = order and #order == 8
            if ready then
                for _, job in ipairs(order) do if not xByRole[job] then ready = false; break end end
            end
            if ready then
                local guide = { [order[1]] = { x = 80.5, z = 100 }, [order[8]] = { x = 119.5, z = 100 } }
                for i = 2, 7 do
                    guide[order[i]] = { x = (xByRole[order[i - 1]] + xByRole[order[i + 1]]) / 2, z = 100 }
                end
                submitGuide(guide)
            end
        end
    end
    if TimeSince(fire.Time or 0) > 1500 and pollPhaseBuff(timing, 2941) then
        DM.ChangeState('P1BeamEnd')
        beam.Time = Now()
    end
end

local function beamEnd(data, cfg)
    local beam, tower = data.Beam, data.Tower
    if not beam then return end
    if TimeSince(beam.Time) >= 4000 then DM.ChangeState('P1BuffTurn1'); return end
    if not beam.Order or not MG.Party or not tower then return end
    if not beam.Shoot then
        local hit = {}
        for _, job in ipairs(beam.Order) do
            local member = MG.Party[job]
            if member and member.id and TensorCore.hasBuff(member.id, 2941) then hit[#hit + 1] = job end
        end
        if #hit ~= 4 then
            if #hit > 4 then
                MG.LogOnce('P1Beam', 'invalid_shoot_count', '激光命中人数异常，等待本轮数据稳定', { count = #hit }, true)
            end
            return
        end
        beam.Shoot = hit
    end
    if not beam.UnShoot then
        beam.UnShoot = {}
        for _, job in ipairs(beam.Order) do
            if not table.contains(beam.Shoot, job) then beam.UnShoot[#beam.UnShoot + 1] = job end
        end
    end
    if not cfg.guide or not tower.Aoe or #tower.Aoe ~= 4 or #beam.Shoot ~= 4 or #beam.UnShoot ~= 4 then return end
    if tower.GuideData then submitGuide(tower.GuideData); return end
    local guide = {}
    for i, aoe in ipairs(tower.Aoe) do
        if not finite(aoe.x) or not finite(aoe.z) then return end
        guide[beam.Shoot[i]], guide[beam.UnShoot[i]] = { x = aoe.x, z = aoe.z + 5 }, { x = aoe.x, z = aoe.z }
    end
    tower.GuideData = guide
end

local function firstBuffTurn(data, _, _, longest, jobs)
    local turn = data.Turn1
    if turn then turnBuff(turn, jobs, turn.settled or hasKickBuffAtLeast(longest, 50)) end
end

local function lineTargetX(tether)
    local ent = getFrameEntity(tether.partnerid)
    local pos = ent and ent.pos
    if pos and finite(pos.x) then return pos.x end
end

local function collectLinks(pick, other, wantsRole)
    local found, dis = {}, other and {} or nil
    for job, member in pairs(MG.Party or empty) do
        local tethers = Argus and Argus.getTethersOnEnt and Argus.getTethersOnEnt(member)
        for _, tether in pairs(tethers or empty) do
            if tether.type == 45 then
                local x, value = lineTargetX(tether), wantsRole and job or member.id
                if x and value then
                    if pick(x) then found[#found + 1] = value
                    elseif dis then dis[#dis + 1] = value end
                    break
                end
            end
        end
    end
    return found, dis
end

local function leftOf110(x) return x < 110 end
local function notPast110(x) return x <= 110 end
local function over100(x) return x > 100 end

local function drawGather(ids, key, wantsRole)
    if not MG.GetFrameDrawer then return end
    local drawer
    for _, id in ipairs(ids) do
        local pos
        if wantsRole then pos = memberPos(id) else pos = kickPosition(getFrameEntity(id)) end
        if pos then
            drawer = drawer or MG.GetFrameDrawer(frameDrawers, key, 0.2, 0, 0.6, 0.3, 2)
            drawer:addCircle(pos.x, MG.drawerY, pos.z, 5)
        end
    end
end

local function firstLine(data, cfg)
    local line = data.Line2
    if not line then return end
    if not line.GatherPlayers or #line.GatherPlayers < 4 then
        line.GatherPlayers = collectLinks(leftOf110)
    elseif canDraw(cfg) then
        drawGather(line.GatherPlayers, 'Dmu_P1.Update.3')
    end
    if not cfg.guide or not MG.Party then return end
    local group, ca = lineGroup(cfg), cfg.blackMudType == 2
    local guideKey = line.dangerDir ~= nil and 'Guide1' or 'Guide0'
    if line[guideKey] then submitGuide(line[guideKey]); return end
    local offset = 0
    if finite(line.dangerDir) then
        local dir = MG.SetHeading2Pi(line.dangerDir)
        local flips = (math.pi / 2 < dir and dir < math.pi) or (math.pi * 3 / 2 < dir and dir < 2 * math.pi)
        offset = flips and -0.5 or 0.5
    end
    local guide = {}
    for job in pairs(MG.Party) do
        if not ca and group[job] then guide[job] = point(100 + offset, 81)
        else guide[job] = point(100 - offset, ca and 112 or 119) end
    end
    if next(guide) then line[guideKey] = guide end
end

local function firstLineSpread(data)
    local line = data.Line2
    if not line then return end
    if line.DisPlayers then guideAndDrawL2L3(line, false); return end
    if not line.GatherPlayers or #line.GatherPlayers < 4 then return end
    line.DisPlayers = {}
    for _, member in pairs(MG.Party or empty) do
        if member.id and not table.contains(line.GatherPlayers, member.id) then
            line.DisPlayers[#line.DisPlayers + 1] = member.id
        end
    end
end

local function firstLineEnd(data, cfg)
    if not cfg.guide or cfg.blackMudType ~= 2 then return end
    local x, guide = 100 + ((data.Half or empty).offSetX or 0) * 2, {}
    for job in pairs(MG.Party or empty) do guide[job] = point(x, (job == 'MT' or job == 'ST') and 92 or 104) end
    submitGuide(guide)
end

local function mudPositions(collect)
    local upper, lower
    for _, ent in pairs(TensorCore.entityList('contentid=2015266') or empty) do
        local pos = kickPosition(ent)
        if pos then
            if collect then collect[#collect + 1] = ent end
            if pos.z > 100 then
                if not lower or pos.z < lower.pos.z then lower = ent end
            elseif pos.z < 100 and (not upper or pos.z > upper.pos.z) then
                upper = ent
            end
        end
    end
    return upper, lower
end

local function secondLine(data, cfg)
    local line = data.Line3
    if not line then return end
    if not line.GatherPlayers or #line.GatherPlayers < 4 then
        line.GatherPlayers, line.DisPlayers = collectLinks(notPast110, true)
    elseif canDraw(cfg) then
        drawGather(line.GatherPlayers, 'Dmu_P1.Update.4')
    end
    if not cfg.guide or not MG.Party or #line.GatherPlayers < 4 then return end
    if line.Guide1 then submitGuide(line.Guide1); return end
    local ca, upZ, downZ = cfg.blackMudType == 2
    if not ca then
        local up, down = mudPositions()
        if not up or not down then return end
        upZ, downZ = up.pos.z + 6, down.pos.z - 6
    end
    local guide, group = {}, lineGroup(cfg)
    for job in pairs(MG.Party) do guide[job] = point(100, ca and 88 or (group[job] and upZ or downZ)) end
    if next(guide) then line.Guide1 = guide end
end

local function secondLineSpread(data)
    local line = data.Line3
    if not line then return end
    guideAndDrawL2L3(line, true)
    if not line.Shits or #line.Shits < 8 then
        local shits = {}
        line.UpShit, line.DownShit = mudPositions(shits)
        line.Shits = shits
    end
end

local function secondBuffTurn(data, cfg, _, longest, jobs)
    local turn, line = data.Turn2, data.Line3
    if not turn or not line then return end
    if cfg.blackMudType == 2 then turnBuff(turn, jobs, turn.caKnockbackAt ~= nil, guideCaTrap); return end
    local up, down = kickPosition(line.UpShit), kickPosition(line.DownShit)
    if up and down then
        local x = 100 + ((data.Half or empty).offSetX or 0)
        turn.thGroupGuidePos = { x = x, y = up.y, z = up.z + 5.5 }
        turn.dpsGroupGuidePos = { x = x, y = down.y, z = down.z - 5.5 }
    end
    turnBuff(turn, jobs, hasKickBuffAtLeast(longest, 40))
end

local function mudSoak(data, cfg)
    local mud = data.Shit
    if not mud then return end
    if #mud.Boomed >= 8 then DM.ChangeState('P1ShitBoom'); return end
    local ca = cfg.blackMudType == 2
    if not ca and (not mud.StateTimer or mud.StateTimer == 0) then mud.StateTimer = Now() end
    if not cfg.guide then return end
    if ca then guideCaSoak(); return end
    if TimeSince(mud.StateTimer) <= 1200 then return end
    local pos = kickPosition(MG.GetPlayer and MG.GetPlayer())
    if not pos or not data.Line3 then return end
    if not mud.Guide1 or not mud.Guide2 then
        local south = pos.z > 100
        local target
        if south then target = kickPosition(data.Line3.DownShit) else target = kickPosition(data.Line3.UpShit) end
        if target then
            mud.Guide1 = target
            mud.Guide2 = MG.VectorXZAdd(target, point(0, south and 6 or -6))
        end
        return
    end
    if mud.first then
        for _, ent in ipairs(mud.Boomed) do
            local spot = kickPosition(ent)
            if spot and TensorCore.getDistance2d(spot, pos) < 6 then mud.first = false; break end
        end
        MG.FrameDirect(mud.Guide1.x, mud.Guide1.z)
    else
        MG.FrameDirect(mud.Guide2.x, mud.Guide2.z)
    end
end

local function teleportStart(data)
    local player = getFramePlayer()
    if not player or not player.id or not data.TeleTrouncing then return end
    for id in pairs(arrows) do
        if TensorCore.hasBuff(player.id, id) then
            DM.ChangeState('P1TeleTrouncingGetBuff')
            data.TeleTrouncing.Timer = Now()
            return
        end
    end
end

local function teleportRoute(data, cfg)
    local tele = data.TeleTrouncing
    if not tele or not tele.Timer or tele.Timer == 0 then return end
    local elapsed = TimeSince(tele.Timer)
    if elapsed <= 500 then return end
    if tele.Reference then
        local ref = tele.Reference
        local first, second = TensorCore.getBuff(ref.id, ref.short), TensorCore.getBuff(ref.id, ref.long)
        if second and finite(second.duration) and second.duration > 0 then
            if cfg.guide then submitGuide(first and finite(first.duration) and first.duration > 0 and tele.Guide1 or tele.Guide2) end
        elseif elapsed > 10000 then
            DM.ChangeState('P1ArrowPut')
        end
        return
    end
    local infoByJob, guide1, guide2 = {}, {}, {}
    local ref, sameRef
    for job, member in pairs(MG.Party or empty) do
        local entity = member.id and getFrameEntity(member.id)
        if entity and type(entity.buffs) == 'table' then
            local info = {}
            for _, buff in pairs(entity.buffs) do
                local kind = arrows[buff.id]
                if kind and finite(buff.duration) then
                    if buff.duration > 7 then info.long, info.longKey = buff.id, kind
                    else info.short, info.shortKey = buff.id, kind end
                end
            end
            if info.shortKey and info.longKey then
                local key, flipped = info.shortKey .. '_' .. info.longKey, info.longKey .. '_' .. info.shortKey
                local positions = teleportPositions[key] or teleportPositions[flipped]
                if positions then
                    infoByJob[job], info.posInfo = info, positions
                    if info.shortKey == info.longKey then
                        guide1[job] = cfg.transUnOpt and teleportOffsets[key] or positions[1]
                        guide2[job] = positions[2]
                        sameRef = sameRef or { id = member.id, short = info.short, long = info.long }
                    else
                        guide1[job], guide2[job] = positions[info.shortKey], positions[info.longKey]
                        ref = ref or { id = member.id, short = info.short, long = info.long }
                    end
                end
            end
        end
    end
    if table.size(infoByJob) == 8 then
        tele.BuffInfo, tele.Guide1, tele.Guide2, tele.Reference = infoByJob, guide1, guide2, ref or sameRef
    end
end

local function arrowTrap(data, _, timing, _, jobs)
    local turn = data.Turn3
    if not turn then return end
    if not jobs then
        local _, result = drawBuffKick(timing, true)
        jobs = result
    end
    local finished = not (jobs and #jobs > 0)
    if not jobs then
        for _, member in pairs(MG.Party or empty) do
            if member.id and TensorCore.hasBuff(member.id, 5078) then finished = false; break end
        end
    end
    if finished then data.kickTrapFinished = turn.BuffJobs ~= nil and table.size(MG.Party or empty) == 8 end
    turnBuff(turn, jobs, finished)
end

local function sleepGuide(data, cfg, timing)
    local link = data.LastLink
    if not link then return end
    if pollPhaseBuff(timing, 4894, link.sleepCheckAt) then
        DM.ChangeState('P1Teleport')
        link.Timer = Now()
    end
    if not link.SleepGroup or #link.SleepGroup < 4 then
        link.SleepGroup = collectLinks(over100, nil, true)
    elseif canDraw(cfg) then
        drawGather(link.SleepGroup, 'Dmu_P1.Update.5', true)
    end
    if not cfg.guide or not link.GuideData then return end
    if not cfg.transUnOpt then submitGuide(link.GuideData); return end
    if #link.SleepGroup < 4 then return end
    if link.exchanged then submitGuide(link.GuideData); return end
    for _, job in ipairs(link.SleepGroup) do
        local partner = farRoles[job] and MG.CalcPartner(job)
        if partner then link.GuideData[job], link.GuideData[partner] = link.GuideData[partner], link.GuideData[job] end
    end
    link.exchanged = true
end

local function teleportEnd(data)
    local timer = data.LastLink and data.LastLink.Timer
    if timer and timer ~= 0 and TimeSince(timer) > 4000 and MG.Party and next(MG.Party) then
        for _, member in pairs(MG.Party) do
            if not member.id or TensorCore.hasBuff(member.id, 4894) or TensorCore.hasBuff(member.id, 1283) then return end
        end
        DM.ChangeState('P1FireThunder')
    end
end

local handlers = {
    P1TrueFalse1 = firstFire, P1TrueFalse2 = firstFireGuide, P1BeamEnd = beamEnd,
    P1BuffTurn1 = firstBuffTurn, P1Line2Start = firstLine, P1Line2_1 = firstLineSpread,
    P1Line2_2 = firstLineEnd, P1DeathBfLine3 = secondLine, P1Line3_1 = secondLineSpread,
    P1Line3_2 = secondBuffTurn, P1Turn2End = mudSoak, P1TeleTrouncingGetBuff = teleportRoute,
    P1ArrowPut = arrowTrap, P1SleepOrConfused = sleepGuide, P1Teleport = teleportEnd,
    P1FireThunder = fireThunder,
}
local openingStages = { 'P1TrueFalse1', 'P1TrueFalse2' }
local beforeTeleport = {
    'P1BeamEnd', 'P1BuffTurn1', 'P1Line2Start', 'P1Line2_1', 'P1Line2_2',
    'P1DeathBfLine3', 'P1Line3_1', 'P1Line3_2', 'P1Turn2End',
}
local afterTeleport = {
    'P1TeleTrouncingGetBuff', 'P1ArrowPut', 'P1SleepOrConfused', 'P1Teleport', 'P1FireThunder',
}

local function updateStages(stages, data, cfg, timing, longest, jobs)
    -- 有的事件同一帧连续推进。按原阶段顺序检查，保留踩塔结束后同帧复用击退读数。
    for _, state in ipairs(stages) do
        if DM.InState(state) then dispatch(state, data, cfg, timing, longest, jobs) end
    end
end

local function guideHalf(data, cfg)
    local half = data.Half
    if not half or not half.offSetX or not cfg.guide or not DM.BeLowState('P1DeathBfLine3')
            or not MG.OnCurrentPartyDo then return end
    local guide, right = {}, half.offSetX > 0
    MG.OnCurrentPartyDo(function(job, member)
        local pos = kickPosition(member)
        if pos and (right and pos.x < 100 or not right and pos.x > 100) then
            guide[job] = point(right and 101 or 99, pos.z)
        end
    end)
    submitGuide(guide)
end

local function drawMudEdges(data, cfg)
    local shits = data.Line3 and data.Line3.Shits
    local main = MG.Config and MG.Config.Main
    if not shits or #shits == 0 or not canDraw(cfg) or not main or not MG.GetFrameDrawer
            or not DM.OverState('P1Line3_1', true) or not DM.BeLowState('P1ShitBoom') then return end
    local drawer = MG.GetFrameDrawer(frameDrawers, 'Dmu_P1.Update.1', 1, 0, 0, 1, 0, 0)
    if not drawer then return end
    local flags = main.DrawerType
    if flags ~= nil and (mudEdgeDrawer ~= drawer or mudEdgeFlags ~= flags)
            and type(drawer.setRenderFlags) == 'function' then
        drawer:setRenderFlags(flags)
        mudEdgeDrawer, mudEdgeFlags = drawer, flags
    end
    local out = 5.05
    local getEnabled = ArgusDrawsPlus and ArgusDrawsPlus.getEnabled
    local inner = out - (type(getEnabled) == 'function' and getEnabled() and 0.15 or 0.08)
    for _, ent in ipairs(shits) do
        local pos = kickPosition(ent)
        if pos then drawer:addDonut(pos.x, MG.drawerY, pos.z, inner, out) end
    end
end

local function openingKickLine(cfg)
    if not canDraw(cfg) or not MG.HasLine or not DM.BeLowState('P1TrueFalse2', true) then return end
    local player = getFramePlayer()
    local pos = kickPosition(player)
    if not pos or not player.id then return end
    local linked, tether = MG.HasLine(player.id, 45)
    local source = linked and tether and kickPosition(getFrameEntity(tether.partnerid))
    if source and DM.greenDrawer then
        local heading = TensorCore.getHeadingToTarget(source, pos)
        DM.greenDrawer:addArrow(pos.x, MG.drawerY, pos.z, heading, 9.6, 0.2, 0.4, 0.2, true)
    end
    return player.id, linked
end

function P1.Update(timing)
    local data, cfg = Data(), Cfg()
    if not data or not cfg or cfg.enable == false then P1.ReleaseFace(); return end
    frameGuide = nil
    updateFace(data, cfg)
    updateCone(data, cfg)
    local longest, jobs = drawBuffKick(timing)
    local half = data.Half
    if half and (half.Timer or 0) > 0 and TimeSince(half.Timer) > 5150 then half.Timer, half.offSetX = 0, nil end
    drawMudEdges(data, cfg)
    local localID, linked = openingKickLine(cfg)
    if data.Fire1 and cfg.guide and cfg.Fire1Type == 2 and (DM.InState('P1TrueFalse1') or DM.InState('P1TrueFalse2')) then
        cacheFire1KnockbackGroup(data.Fire1, localID, linked)
    end
    updateStages(openingStages, data, cfg, timing, longest, jobs)
    if DM.OverState('P1TrueFalse1End', true) and DM.BeLowState('P1BeamEnd') then prepareBeam(data, cfg, timing) end
    updateStages(beforeTeleport, data, cfg, timing, longest, jobs)
    if DM.InState('P1TeleTrouncing') then teleportStart(data) end
    updateStages(afterTeleport, data, cfg, timing, longest, jobs)
    -- 关键阶段指路优先，半场刀只在该帧无其它路线时补位。
    if not frameGuide then guideHalf(data, cfg) end
    if frameGuide and cfg.guide then MG.FrameMultiD(frameGuide) end
    local face = data.AutoLookAt
    if face and (face.enable or face.managed) and DM.OverState('P1End', true) then P1.ReleaseFace() end
end

local function localDispatcher(handlers)
    return function(state, ...) return handlers[state](...) end
end

function P1.Init(dm, m)
    DM, MG = dm, m
    common = m.RaidCommon or dm.RaidCommon
    if not common and sourceDir then
        if not offlineCommon then
            local load = loadfile(sourceDir .. '../../MuAiGuideSubs/RaidCommon.lua')
            if load then offlineCommon = load() end
        end
        if offlineCommon then common = offlineCommon.new(m) end
    end
    dispatch = common and common.createStateDispatcher(handlers) or localDispatcher(handlers)
    getFrameEntity = m.GetFrameEntity or function(id)
        if id ~= nil and TensorCore and TensorCore.mGetEntity then return TensorCore.mGetEntity(id) end
    end
    getFramePlayer = m.GetFramePlayer or function()
        if TensorCore and TensorCore.mGetPlayer then return TensorCore.mGetPlayer() end
    end
    frameDrawers, lineSpreadFallback, frameGuide = {}, nil, nil
    mudEdgeDrawer, mudEdgeFlags = nil, nil
end

local function clearKickWait(data)
    data.firstKickWaitFrom, data.kickRecheckAt, data.kickHolders = nil, nil, nil
end

function P1.OnEntityChannel(entityID, spellID, _, channelTimeMax)
    local data, cfg = Data(), Cfg()
    if not data or not cfg or cfg.enable == false then return end
    if spellID == 50179 and data.Death then
        local death = data.Death
        death.Timer, death.InState = Now(), true
        if DM.InState('P1Start') then data.firstKickWaitFrom = death.Timer end
        MG.CurRaidBoss = getFrameEntity(entityID) or MG.CurRaidBoss
    elseif spellID == 47764 then
        if DM.BeLowState('P1TrueFalse1', true) then DM.ChangeState('P1TrueFalse1') end
        local fire = fireResolveData()
        if fire and fire.resolveCheckAt == nil and type(channelTimeMax) == 'number'
                and channelTimeMax > 1 and channelTimeMax <= 6 then
            fire.resolveCheckAt = Now() + (channelTimeMax - 1) * 1000
        end
    elseif spellID == 48370 then
        if DM.InState('P1DeathBfLine2') then DM.ChangeState('P1Line2Start') end
        local link = data.Link
        if link and link.sushiSeenTime and TimeSince(link.sushiSeenTime) < 10000 then link.gsTime = Now() end
    elseif spellID == 50722 and data.Turn1 then
        -- 携带者提前倒下时也可能没有 47783，以下一次制裁之光结束第一次传毒。
        if DM.InState('P1BuffTurn1') then data.Turn1.settled = true end
    elseif spellID == 47782 then
        clearKickWait(data)
    elseif spellID == 50516 and data.LastLink and DM.InState('P1ArrowPut') then
        data.LastLink.sleepCheckAt = data.LastLink.sleepCheckAt or Now() + 6500
    end
end

function P1.OnEntityCast(entityID, spellID, castPos)
    local data, cfg = Data(), Cfg()
    if not data or not cfg or cfg.enable == false then return end
    if spellID == 47764 then
        local fire = fireResolveData()
        if fire then fire.resolveCheckAt = 0 end
    elseif spellID == 47798 and data.LastLink and (DM.InState('P1ArrowPut') or DM.InState('P1SleepOrConfused')) then
        data.LastLink.sleepCheckAt = 0
    elseif spellID == 47782 then
        clearKickWait(data)
    elseif spellID == 47783 then
        data.kickRecheckAt, data.kickHolders = nil, nil
        local turn = data.Turn1
        if turn and (DM.InState('P1BuffTurn1') or DM.InState('P1BeamEnd')) then
            local holder = type(castPos) == 'table' and castPos.mainTargetID
            local targets = type(castPos) == 'table' and castPos.targets
            if type(holder) == 'number' and holder > 0 and type(targets) == 'table' and next(targets) == nil then
                if not turn.firstMissedHolder then turn.firstMissedHolder = holder
                elseif turn.firstMissedHolder ~= holder then turn.settled = true end
            end
        elseif cfg.blackMudType == 2 and data.Turn2 and not data.Turn2.caKnockbackAt
                and (DM.InState('P1Line3_2') or DM.InState('P1Turn2End')) then
            local second = data.Turn2
            second.caGroups, second.caKnockbackAt = captureCaTrapGroups(second), Now()
            DM.ChangeState('P1Turn2End')
        end
    elseif spellID == 50722 and canDraw(cfg) then
        local mt = TensorCore.getEntityByGroup and TensorCore.getEntityByGroup('Main Tank', 'Nearest')
        if mt and mt.id then
            MG.CreateDrawer(1, 0.5, 0, nil, 2, -1):addTimedCircleOnEnt(9000, mt.id, 5)
        elseif MG.LogOnce then
            MG.LogOnce('P1Death', 'missing_main_tank_cast', '死刑绘制跳过：未找到主坦实体', {
                entityID = entityID, spellID = spellID,
            }, true)
        end
    elseif (spellID == 47801 or spellID == 47802) and DM.BeLowState('P1TeleTrouncing') then
        DM.ChangeState('P1TeleTrouncing')
    end
end

function P1.OnMarkerAdd(entityID, markerID)
    local data, cfg = Data(), Cfg()
    if not data or not cfg or cfg.enable == false then return end
    if markerID ~= 127 and markerID ~= 128 and markerID ~= 673 and markerID ~= 674 then return end
    if markerID == 128 and (not finite(entityID) or entityID <= 0) then return end
    local fire
    if DM.BeLowState('P1TrueFalse1', true) then
        if DM.BeLowState('P1TrueFalse1') then DM.ChangeState('P1TrueFalse1') end
        fire = data.Fire1
    elseif DM.OverState('P1SleepOrConfused') then
        fire = data.FireThunder
    end
    if not fire then return end
    if markerID == 673 or markerID == 674 then
        fire.BossMark = markerID
    else
        fire.PlayerMark = markerID
        local ids = fire.GatherPlayers
        if markerID == 128 and ids and #ids < 2 and not table.contains(ids, entityID) then ids[#ids + 1] = entityID end
    end
end

function P1.OnAOECreate(aoe)
    local data, cfg = Data(), Cfg()
    if not data or not cfg or cfg.enable == false or not aoe then return end
    local id = aoe.aoeID
    if (id == 47774 or id == 47768) and finite(aoe.heading) then
        local fire, line = data.Fire1, data.Line2
        if fire and not fire.iceDir and DM.BeLowState('P1TrueFalse2', true) then
            fire.iceDir = MG.SetHeading2Pi(aoe.heading)
        elseif line and not line.dangerDir and DM.InState('P1Line2Start') then
            line.dangerDir = aoe.heading
        end
    elseif (id == 47775 or id == 47777) and finite(aoe.heading) and finite(aoe.x) and DM.InState('P1FireThunder') then
        local fire = data.FireThunder
        if fire and not fire.MoveTable then fire.MoveTable = thunderMoveTable(fire, aoe) end
    elseif id == 47786 and finite(aoe.x) and finite(aoe.z) and data.Tower and DM.BeLowState('P2Start') then
        local entries = data.Tower.Aoe
        entries[#entries + 1] = aoe
        if #entries == 4 then table.sort(entries, function(a, b) return a.x < b.x end) end
    end
end

local halfAoE = {
    [2015164] = { x = 90, heading = -math.pi / 2, offset = 0.5 },
    [2015165] = { x = 110, heading = math.pi / 2, offset = -0.5 },
}

function P1.OnEventObjectScriptFunc(entityID, a1, a2, a3)
    local data, cfg = Data(), Cfg()
    if not data or not cfg or cfg.enable == false or not entityID then return end
    if (a1 == 64 and a2 == 128) or (a2 == 64 and a3 == 128) then
        local ent = getFrameEntity(entityID)
        local cid = ent and (ent.contentid or ent.contentID)
        if (cid == 2015166 or cid == 2015167) and cfg.guide and cfg.autoLookAt and data.AutoLookAt then
            data.AutoLookAt.bossId, data.AutoLookAt.Timer = entityID, Now()
        end
        local shape = halfAoE[cid]
        if not shape or not data.Half then return end
        data.Half.offSetX, data.Half.Timer = shape.offset, Now()
        if canDraw(cfg) and DM.purpleDrawer then
            DM.purpleDrawer:addTimedCenteredRect(5150, shape.x, MG.drawerY, 100, 20, 42, shape.heading)
        end
    elseif a1 == 4 and a2 == 8 and a3 == 0 and data.Shit then
        local puddle
        if cfg.blackMudType == 2 then
            for _, ent in ipairs(data.Line3 and data.Line3.Shits or empty) do
                if ent.id == entityID then puddle = ent; break end
            end
            for _, ent in ipairs(data.Shit.Boomed) do if ent.id == entityID then return end end
        else
            local ent = getFrameEntity(entityID)
            if ent and ent.contentid == 2015266 then puddle = ent end
        end
        if puddle then data.Shit.Boomed[#data.Shit.Boomed + 1] = puddle end
    end
end

local lineStages = {
    { 'P1Line2Start', 'P1Line2_1', 'P1Line2_2', 'Line2' },
    { 'P1DeathBfLine3', 'P1Line3_1', 'P1Line3_2', 'Line3' },
}

function P1.OnTetherChange(sourceID, oldTetherID, _, oldTargetID, newTetherID)
    local data, cfg = Data(), Cfg()
    if not data or not cfg or cfg.enable == false or not oldTetherID or oldTetherID == 0 or newTetherID ~= 0 then return end
    if oldTetherID == 45 and data.Fire1 and DM.BeLowState('P1TrueFalse1End', true) then
        data.Fire1.linkGuideFinish = true
    end
    local source = getFrameEntity(sourceID)
    if not source or source.contentid ~= 7132 then return end
    for _, names in ipairs(lineStages) do
        local line = data[names[4]]
        if line and (DM.InState(names[1]) or (DM.InState(names[2]) and (line.Timer or 0) > 0
                and TimeSince(line.Timer) > 3000)) then
            local target = getFrameEntity(oldTargetID)
            if not target or target.charType ~= 4 then return end
            if DM.InState(names[1]) then
                line.Timer = Now()
                DM.ChangeState(names[2])
            else
                DM.ChangeState(names[3])
            end
            return
        end
    end
end

return P1
