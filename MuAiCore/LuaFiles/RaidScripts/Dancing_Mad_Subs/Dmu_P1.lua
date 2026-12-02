local Dmu_P1 = {}
Dmu_P1.StateName = "P1"

---@type DancingMad
local DM

---@type MuAiGuide
local MG
local getFrameEntity, getFramePlayer
local frameDrawers = {}
local lineSpreadDrawer
-- 每次读取都按当前队伍顺序覆盖，传毒阶段需要保留名单时才复制。
local frameKickBuffJobs = {}
local kickDrawSeconds = 4
local firstKickWaitMs = 30000

local Cfg = function()
    return MG.Config.DmuCfg.P1
end

local Data = function()
    if MG.DancingMad == nil then
        return nil
    end
    return MG.DancingMad.P1
end
local mtGroup = { 'MT', 'H1', 'D1', 'D3' }
local thGroup = { 'MT', 'ST', 'H1', 'H2' }
local dpsGroup = { 'D1', 'D2', 'D3', 'D4' }
local trGroup = { 'MT', 'ST', 'D3', 'D4' }
-- 八人 C-A：第二轮面向 Boss 整体转半圈，不继承旧分组方案的散点。
local caRockPositions = {
    MT = { x = 90, z = 103 }, ST = { x = 110, z = 103 },
    H1 = { x = 88, z = 114 }, H2 = { x = 112, z = 114 },
    D1 = { x = 90, z = 103 }, D2 = { x = 110, z = 103 },
    D3 = { x = 88, z = 114 }, D4 = { x = 112, z = 114 },
}
local ArrowBuffs = {
    [4876] = 'up',
    [4877] = 'down',
    [4878] = 'right',
    [4879] = 'left',
    [5079] = 'up',
    [5080] = 'down',
    [5081] = 'right',
    [5082] = 'left',
}

local TeleTrouncingPos = {
    ['up_up'] = { { x = 112, z = 100 }, { x = 112, z = 106 } },
    ['left_left'] = { { x = 100, z = 88 }, { x = 106, z = 88 } },
    ['down_down'] = { { x = 88, z = 100 }, { x = 88, z = 94 } },
    ['right_right'] = { { x = 100, z = 112 }, { x = 94, z = 112 } },
    ['right_up'] = { up = { x = 112, z = 112 }, right = { x = 106, z = 112 } },
    ['up_left'] = { left = { x = 112, z = 88 }, up = { x = 112, z = 94 } },
    ['left_down'] = { down = { x = 88, z = 88 }, left = { x = 94, z = 88 } },
    ['down_right'] = { right = { x = 88, z = 112 }, down = { x = 88, z = 106 } },
}

local TeleTrouncingPos2 = {
    ['up_up'] = { { x = 112, z = 99 }, { x = 112, z = 106 } },
    ['left_left'] = { { x = 99, z = 88 }, { x = 106, z = 88 } },
    ['down_down'] = { { x = 88, z = 99 }, { x = 88, z = 94 } },
    ['right_right'] = { { x = 99, z = 112 }, { x = 94, z = 112 } },
    ['right_up'] = { up = { x = 112, z = 112 }, right = { x = 106, z = 112 } },
    ['up_left'] = { left = { x = 112, z = 88 }, up = { x = 112, z = 94 } },
    ['left_down'] = { down = { x = 88, z = 88 }, left = { x = 94, z = 88 } },
    ['down_right'] = { right = { x = 88, z = 112 }, down = { x = 88, z = 106 } },
}

local dis24 = {
    MT = { x = 94, y = 0, z = 100.5 },
    ST = { x = 99.5, y = 0, z = 106 },
    H1 = { x = 84, y = 0, z = 100.5 },
    H2 = { x = 99.5, y = 0, z = 116 },
    D1 = { x = 106, y = 0, z = 99.5 },
    D2 = { x = 100.5, y = 0, z = 94 },
    D3 = { x = 116, y = 0, z = 99.5 },
    D4 = { x = 100.5, y = 0, z = 84 },
}

local dis13 = {
    MT = { x = 99.5, y = 0, z = 94 },
    ST = { x = 94, y = 0, z = 99.5 },
    H1 = { x = 99.5, y = 0, z = 84 },
    H2 = { x = 84, y = 0, z = 99.5 },
    D1 = { x = 100.5, y = 0, z = 106 },
    D2 = { x = 106, y = 0, z = 100.5 },
    D3 = { x = 100.5, y = 0, z = 116 },
    D4 = { x = 116, y = 0, z = 100.5 },
}

-- 在击退线仍完整时保存分组，线消失后不能把击退组重新判成闲人。
local cacheFire1KnockbackGroup = function(dataTable, linePlayerID, hasPlayerLine)
    if dataTable.knockbackTh ~= nil or dataTable.linkGuideFinish then
        return
    end
    local counts, seen = { 0, 0 }, {}
    for index, group in ipairs({ thGroup, dpsGroup }) do
        for _, job in ipairs(group) do
            local member = MG.Party[job]
            if member == nil or member.id == nil or member.id == 0 or seen[member.id] then
                return
            end
            seen[member.id] = true
            local hasLine = hasPlayerLine
            if member.id ~= linePlayerID then hasLine = MG.HasLine(member.id, 45) end
            if hasLine then
                counts[index] = counts[index] + 1
            end
        end
    end
    if counts[1] == 4 and counts[2] == 0 then
        dataTable.knockbackTh = true
    elseif counts[1] == 0 and counts[2] == 4 then
        dataTable.knockbackTh = false
    end
end

local setFire1IdleNorth = function(dataTable)
    local guide = dataTable.GuideData
    if guide.MT == nil then
        return
    end
    -- 以场地北为上。必要时整体转半圈，保留近战内侧、远程外侧的散开关系。
    if (guide.MT.z < 100) == dataTable.knockbackTh then
        local rotated = {}
        for job, pos in pairs(guide) do
            rotated[job] = { x = 200 - pos.x, y = pos.y, z = 200 - pos.z }
        end
        dataTable.GuideData = rotated
    end
end

local function kickPosition(entity)
    local pos = entity and entity.pos
    if pos and type(pos.x) == 'number' and math.abs(pos.x) < math.huge
            and type(pos.z) == 'number' and math.abs(pos.z) < math.huge then
        return pos
    end
end

local function tetherPositionX(tether)
    local entity = getFrameEntity(tether.partnerid)
    local pos = entity and entity.pos
    local x = pos and pos.x
    if type(x) == 'number' and math.abs(x) < math.huge then return x end
end

-- 踩塔到期才会在本帧进入第一次传毒。
local function needsKickBuffThisFrame()
    return DM.InState('P1BuffTurn1') or DM.InState('P1Line3_2') or DM.InState('P1ArrowPut')
            or (DM.InState('P1BeamEnd') and TimeSince(Data().Beam.Time) >= 4000)
end

local function pollKnownKickBuff(holder)
    local member = MG.Party[holder.job]
    if member and member.id == holder.id then
        return TensorCore.getBuff(holder.id, 5078), true
    end
end

--- 绘制击退
local drawBuffKick = function(timing, force)
    if not Cfg().draw then return end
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
    if knownBuff1 and knownBuff2 then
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
            else
                buff = TensorCore.getBuff(member.id, 5078)
            end
            if buff then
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
            DM.cyanDrawer:addCircle(pos.x, MG.drawerY, pos.z, 6)
            if playerPos and player.id and not sourceIds[player.id] then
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
    if longestDuration == nil then return MG.IsAnyMemberHasBuff(5078, seconds) end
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
    local found = MG.IsAnyMemberHasBuff(buffId)
    if timing then
        local elapsed = PerfClock() - started
        timing.phaseBuffReadMs = (timing.phaseBuffReadMs or 0) + elapsed
    end
    return found
end

--- 检查扇形死刑
local CheckConeDeath = function()
    if Data().Death.InState and Data().Death.Timer > 0 then
        if TimeSince(Data().Death.Timer) < 9000 then
            if TimeSince(Data().Death.Timer) < 6000 then
                if Cfg().draw then
                    if Data().Death.MT == nil then
                        Data().Death.MT = TensorCore.getEntityByGroup("Main Tank", "Nearest")
                    else
                        local curMt = getFrameEntity(Data().Death.MT.id)
                        local curBoss = MG.GetCurRaidBoss()
                        if curMt and curMt.pos and curBoss and curBoss.pos then
                            local dir = TensorCore.getHeadingToTarget(curBoss.pos, curMt.pos)
                            DM.redDrawer:addCone(curBoss.pos.x, MG.drawerY, curBoss.pos.z, 30, math.pi * 2 / 3, dir)
                        end
                    end
                end
            else
                if Cfg().draw then
                    if Data().Death.ST == nil then
                        local curMt = TensorCore.getEntityByGroup("Main Tank", "Nearest")
                        if curMt ~= nil then
                            for job, member in pairs(MG.Party) do
                                if (job == 'MT' or job == 'ST') and member.id ~= curMt.id then
                                    Data().Death.ST = member
                                    break
                                end
                            end
                        end
                    else
                        local cur = getFrameEntity(Data().Death.ST.id)
                        local curBoss = MG.GetCurRaidBoss()
                        if cur and cur.pos and curBoss and curBoss.pos then
                            local dir = TensorCore.getHeadingToTarget(curBoss.pos, cur.pos)
                            DM.redDrawer:addCone(curBoss.pos.x, MG.drawerY, curBoss.pos.z, 30, math.pi * 2 / 3, dir)
                        end
                    end
                end
            end
        else
            Data().Death.InState = false
            Data().Death.MT = nil
            Data().Death.ST = nil
            Data().Death.Timer = 0
            if DM.InState('P1Line2_2') then
                DM.ChangeState('P1DeathBfLine3')
            end
        end
    end
end

--- 缓存自动背对 data by string
local autoLookAtCache = function(entityID, a1, a2, a3)
    if not Cfg().autoLookAt then
        return
    end
    local obj = TensorCore.mGetEntity(entityID)
    local enabled = (a1 == 64 and a2 == 128) or (a2 == 64 and a3 == 128)
    if not obj then return end
    local cid = obj.contentid or obj.contentID
    if cid ~= 2015166 and cid ~= 2015167 or not enabled then
        return
    end
    Data().AutoLookAt.boss = obj
    Data().AutoLookAt.Timer = Now()
end

--- 画半场刀 data by string
local halfGroupAOE = function(entityID, a1, a2, a3)
    if not ((a1 == 64 and a2 == 128) or (a2 == 64 and a3 == 128)) then
        return
    end
    local obj = getFrameEntity(entityID)
    if not obj then return end
    local x, heading
    if obj.contentid == 2015164 then
        x = 90
        heading = -math.pi / 2
        Data().Half.offSetX = 0.5
        Data().Half.Timer = Now()
    elseif obj.contentid == 2015165 then
        x = 110
        heading = math.pi / 2
        Data().Half.offSetX = -0.5
        Data().Half.Timer = Now()
    else
        return
    end
    if Cfg().draw then
        DM.purpleDrawer:addTimedCenteredRect(5150, x, MG.drawerY, 100, 20, 42, heading)
    end
end

--- 紫圈爆炸
local shitBoom = function(entityID, a1, a2, a3)
    if not (a1 == 4 and a2 == 8 and a3 == 0) then
        return
    end
    local boomObj
    if Cfg().blackMudType == 2 then
        -- 结算时物体可能已从实体表消失，按本轮已确认的 runtime ID 识别。
        for _, ent in ipairs(Data().Line3.Shits or {}) do
            if ent.id == entityID then boomObj = ent; break end
        end
    else
        boomObj = getFrameEntity(entityID)
        if boomObj ~= nil and boomObj.contentid ~= 2015266 then return end
    end
    if boomObj == nil then return end
    if Cfg().blackMudType == 2 then
        for _, previous in ipairs(Data().Shit.Boomed) do
            if previous.id == boomObj.id then return end
        end
    end
    table.insert(Data().Shit.Boomed, boomObj)
end

--- 自动背对 执行/取消
local autoLookAtUpdate = function()
    if not Cfg().autoLookAt or Data().AutoLookAt.Timer == 0 then
        return
    end
    if TimeSince(Data().AutoLookAt.Timer) < 11000 then
        if TimeSince(Data().AutoLookAt.Timer) > 8000
                and not Data().AutoLookAt.enable
        then
            local player = getFramePlayer()
            local boss = Data().AutoLookAt.boss
            if not (player and player.pos and boss and boss.pos) then return end
            local heading = TensorCore.getHeadingToTarget(player.pos, boss.pos)
            if boss.contentid == 2015166 then
                heading = heading + math.pi;
            end
            Data().AutoLookAt.enable = true
            TensorCore.API.TensorACR.setLockFaceHeading(heading)
            if Cfg().hardLock then
                TensorCore.API.TensorACR.setHardLockFace(true)
            end
            TensorCore.API.TensorACR.toggleLockFace(true)
            MG.Info('P1锁定面向开始，面向：' .. string.format("%.2f", heading))
        end
    else
        Data().AutoLookAt.Timer = 0
        Data().AutoLookAt.enable = false
        if Cfg().hardLock then
            TensorCore.API.TensorACR.setHardLockFace(false)
        end
        TensorCore.API.TensorACR.toggleLockFace(false)
        MG.Info('P1锁定面向结束。')
    end
end

-- 2、3次被连线画图和指路
local guideAndDrawL2L3 = function(lineData, north)
    if Cfg().draw then
        if lineSpreadDrawer == nil then
            lineSpreadDrawer = MG.CreateDrawer(1, 0.5, 0, 0.3, 2)
        end
        for _, id in pairs(lineData.DisPlayers) do
            local pos = kickPosition(getFrameEntity(id))
            if pos then lineSpreadDrawer:addCircle(pos.x, MG.drawerY, pos.z, 5) end
        end
    end
    if Cfg().guide then
        if lineData.Guide2 == nil then
            lineData.Guide2 = {}
            if Cfg().blackMudType == 2 then
                for job, member in pairs(MG.Party) do
                    if table.contains(lineData.DisPlayers, member.id) then
                        local pos = caRockPositions[job]
                        -- 第二轮从 A 面向 Boss，左右与第一轮一起旋转半圈。
                        lineData.Guide2[job] = { x = north and 200 - pos.x or pos.x, y = 0,
                            z = north and 200 - pos.z or pos.z }
                    else
                        lineData.Guide2[job] = { x = 100, y = 0, z = 100 }
                    end
                end
            elseif Cfg().Line2Type == 1 then
                for job, member in pairs(MG.Party) do
                    if table.contains(lineData.DisPlayers, member.id) then
                        if job == 'MT' or job == 'D1' then
                            lineData.Guide2[job] = { x = 108, y = 0, z = 95 }
                        elseif job == 'ST' or job == 'D2' then
                            lineData.Guide2[job] = { x = 92, y = 0, z = 105 }
                        elseif job == 'H1' or job == 'D3' then
                            lineData.Guide2[job] = { x = 88, y = 0, z = 94 }
                        elseif job == 'H2' or job == 'D4' then
                            lineData.Guide2[job] = { x = 112, y = 0, z = 106 }
                        end
                    else
                        lineData.Guide2[job] = { x = 100, y = 0, z = 100 }
                    end
                end
            else
                for job, member in pairs(MG.Party) do
                    if table.contains(lineData.DisPlayers, member.id) then
                        if job == 'MT' or job == 'D3' then
                            lineData.Guide2[job] = { x = 109, y = 0, z = 97 }
                        elseif job == 'ST' or job == 'D4' then
                            lineData.Guide2[job] = { x = 91, y = 0, z = 97 }
                        elseif job == 'H1' or job == 'D1' then
                            lineData.Guide2[job] = { x = 91, y = 0, z = 103 }
                        elseif job == 'H2' or job == 'D2' then
                            lineData.Guide2[job] = { x = 109, y = 0, z = 103 }
                        end
                    else
                        lineData.Guide2[job] = { x = 100, y = 0, z = 100 }
                    end
                end
            end
        else
            MG.FrameMultiD(lineData.Guide2)
        end
    end
end

local function collectKickBuffJobs(frameJobs)
    if frameJobs then
        if #frameJobs < 2 then return end
        local jobs = {}
        for i, job in ipairs(frameJobs) do jobs[i] = job end
        return jobs
    end
    local jobs = {}
    for job, member in pairs(MG.Party) do
        if TensorCore.hasBuff(member.id, 5078) then
            jobs[#jobs + 1] = job
            if #jobs == 2 then return jobs end
        end
    end
end

--- buff传递
local turnBuff = function(dataTable, frameJobs, stateChangeFunc, guideOverride)
    if stateChangeFunc() then
        DM.ChangeState(dataTable.NextState)
    else
        if dataTable.BuffJobs == nil then
            local buffJob = collectKickBuffJobs(frameJobs)
            if buffJob then
                dataTable.BuffJobs = buffJob
                if table.contains(buffJob, MG.SelfPos) then
                    dataTable.SelfGroupTurner = MG.SelfPos
                else
                    for _, job in pairs(buffJob) do
                        if (table.contains(thGroup, job) and table.contains(thGroup, MG.SelfPos))
                                or (not table.contains(thGroup, job) and not table.contains(thGroup, MG.SelfPos))
                        then
                            dataTable.SelfGroupTurner = job
                            break
                        end
                    end
                end
            end
        else
            if Cfg().guide then
                if guideOverride ~= nil then
                    guideOverride(dataTable)
                    return
                end
                local guideData = {}
                local dpsJob, thJob
                -- 填入
                for _, job in pairs(dataTable.BuffJobs) do
                    if table.contains(thGroup, job) then
                        thJob = job
                        guideData[job] = dataTable.thGroupGuidePos
                    else
                        dpsJob = job
                        guideData[job] = dataTable.dpsGroupGuidePos
                    end
                end

                local dps, th = MG.Party[dpsJob], MG.Party[thJob]
                local dpsPos = dps and kickPosition(getFrameEntity(dps.id))
                local thPos = th and kickPosition(getFrameEntity(th.id))
                if not dpsPos or not thPos then return end
                local disDps = TensorCore.getDistance2d(dpsPos, guideData[dpsJob])
                local disTh = TensorCore.getDistance2d(thPos, guideData[thJob])
                for job, _ in pairs(MG.Party) do
                    if table.contains(thGroup, job) then
                        if job ~= thJob then
                            if disTh < 2 then
                                guideData[job] = MG.VectorXZAdd(thPos, dataTable.offSetTh)
                            else
                                guideData[job] = MG.VectorXZAdd(guideData[thJob], dataTable.offSetTh)
                            end
                        end
                    else
                        if job ~= dpsJob then
                            if disDps < 2 then
                                guideData[job] = MG.VectorXZAdd(dpsPos, dataTable.offSetDps)
                            else
                                guideData[job] = MG.VectorXZAdd(guideData[dpsJob], dataTable.offSetDps)
                            end
                        end
                    end
                end
                MG.FrameMultiD(guideData)
            end
        end
    end
end

-- 两边各四层黑泥必须有共同覆盖区。只使用已采集的真实八个物体，缺失时等待。
local getCaPuddles = function()
    local cached = Data().Shit.caPuddles
    if cached ~= nil and cached.centers ~= nil and cached.innerEdges ~= nil then return cached end
    local shits = Data().Line3.Shits
    if shits == nil or #shits ~= 8 then return nil end
    local groups, seen = { north = {}, south = {} }, {}
    for _, ent in ipairs(shits) do
        local pos = ent.pos
        if ent.id == nil or seen[ent.id] or pos == nil
                or type(pos.x) ~= 'number' or type(pos.z) ~= 'number'
                or pos.x ~= pos.x or pos.z ~= pos.z
                or pos.x < 80 or pos.x > 120 or pos.z <= 80 or pos.z >= 120
                or pos.z == 100 then
            return nil
        end
        seen[ent.id] = true
        table.insert(pos.z < 100 and groups.north or groups.south, pos)
    end
    local result = { centers = {}, innerEdges = {} }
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
    Data().Shit.caPuddles = result
    return result
end

-- 在击退前按真实传毒源与 6 米范围锁定四人组；不能在击退后按职业或当前位置重新分组。
local captureCaTrapGroups = function(dataTable)
    if dataTable.BuffJobs == nil or #dataTable.BuffJobs ~= 2 then return nil end
    local groups, entities, seen = {}, {}, {}
    for job, member in pairs(MG.Party) do
        local ent = getFrameEntity(member.id)
        if ent == nil or ent.pos == nil or type(ent.pos.x) ~= 'number' or type(ent.pos.z) ~= 'number'
                or ent.pos.x ~= ent.pos.x or ent.pos.z ~= ent.pos.z or seen[member.id] then return nil end
        entities[job], seen[member.id] = ent, true
    end
    for _, owner in ipairs(dataTable.BuffJobs) do
        local ent = entities[owner]
        if ent == nil or math.abs(ent.pos.z - 100) < 0.5 then return nil end
        local side = ent.pos.z < 100 and 'north' or 'south'
        if groups[side] ~= nil then return nil end
        groups[side] = { owner = owner, members = {}, source = { x = ent.pos.x, y = 0, z = ent.pos.z } }
    end
    if groups.north == nil or groups.south == nil then return nil end
    for job, ent in pairs(entities) do
        local north = TensorCore.getDistance2d(ent.pos, groups.north.source) < 6
        local south = TensorCore.getDistance2d(ent.pos, groups.south.source) < 6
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
                    local live = getFrameEntity(MG.Party[job].id)
                    if live ~= nil and live.pos ~= nil
                            and ((side == 'north' and live.pos.z > 100) or (side == 'south' and live.pos.z < 100)) then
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
    if next(guide) ~= nil then MG.FrameMultiD(guide) end
end

local guideCaTrap = function(dataTable)
    -- 默认预站位 TN 北、DPS 南；已形成的实际四人组优先，接击退者朝场中跨场进泥。
    if Data().Half.offSetX ~= nil then
        local guide = {}
        for job in pairs(MG.Party) do
            guide[job] = { x = 100 + Data().Half.offSetX * 2, y = 0, z = 100 }
        end
        MG.FrameMultiD(guide)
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
            local side = table.contains(thGroup, job) and 'north' or 'south'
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
        local live = getFrameEntity(MG.Party[owner].id)
        if live == nil or live.pos == nil then
            MG.LogOnce('P1Ca', 'missing_trap_owner_' .. owner, '八人C-A击退源实体不可用，暂不指路')
            return
        end
        local anchor = source
        if TensorCore.getDistance2d(live.pos, source) < 1 then anchor = live.pos end
        local dx, dz = target.x - anchor.x, target.z - anchor.z
        local distance = math.sqrt(dx * dx + dz * dz)
        if distance < 1 then return end
        dx, dz = dx / distance, dz / distance
        local receiver = { x = anchor.x + dx, y = 0, z = anchor.z + dz }
        -- 接击退者离源 1 米，再沿该方向被推 14 米，必须直接进入对面四层共同覆盖区。
        local landing = { x = receiver.x + dx * 14, z = receiver.z + dz * 14 }
        for _, ent in ipairs(Data().Line3.Shits) do
            if TensorCore.getDistance2d(source, ent.pos) <= 5
                    or TensorCore.getDistance2d(anchor, ent.pos) <= 5
                    or TensorCore.getDistance2d(receiver, ent.pos) <= 5
                    or ((ent.pos.z < 100) == (targetSide == 'north')
                        and TensorCore.getDistance2d(landing, ent.pos) >= 4) then
                MG.LogOnce('P1Ca', 'trap_landing_invalid', '八人C-A击退落点不能覆盖四层黑泥，暂不指路')
                return
            end
        end
        for job in pairs(MG.Party) do
            local inGroup = groups ~= nil and table.contains(groups[side].members, job)
                    or groups == nil and ((side == 'north') == table.contains(thGroup, job))
            if inGroup then guide[job] = job == owner and source or receiver end
        end
    end
    for job, pos in pairs(guide) do
        local inNorth = groups ~= nil and table.contains(groups.north.members, job)
                or groups == nil and table.contains(thGroup, job)
        local otherOwner = inNorth and owners.south or owners.north
        if TensorCore.getDistance2d(pos, guide[otherOwner]) <= 6 then
            MG.LogOnce('P1Ca', 'trap_groups_overlap', '八人C-A两组传毒范围重叠，暂不指路')
            return
        end
    end
    MG.FrameMultiD(guide)
end

-- 计算出移动表
local getThunderMoveTable = function(curThunders)
    local moveTable = {}
    local thunderType = DM.CalcThunderType(curThunders)
    if thunderType == DM.ThunderType.Right13 then
        moveTable.H1 = math.pi / 4
        moveTable.MT = math.pi / 4
        moveTable.H2 = math.pi / 4
        moveTable.D4 = math.pi / 4
        moveTable.D2 = math.pi / 4
        moveTable.D3 = math.pi / 4
        moveTable.D1 = math.pi * 5 / 4
        moveTable.ST = math.pi * 5 / 4
    elseif thunderType == DM.ThunderType.Right24 then
        moveTable.H1 = math.pi * 5 / 4
        moveTable.MT = math.pi * 5 / 4
        moveTable.H2 = math.pi * 5 / 4
        moveTable.D4 = math.pi * 5 / 4
        moveTable.D2 = math.pi * 5 / 4
        moveTable.D3 = math.pi * 5 / 4
        moveTable.D1 = math.pi / 4
        moveTable.ST = math.pi / 4
    elseif thunderType == DM.ThunderType.Left13 then
        moveTable.H1 = math.pi * 7 / 4
        moveTable.D1 = math.pi * 7 / 4
        moveTable.D4 = math.pi * 7 / 4
        moveTable.H2 = math.pi * 7 / 4
        moveTable.ST = math.pi * 7 / 4
        moveTable.D3 = math.pi * 7 / 4
        moveTable.MT = math.pi * 3 / 4
        moveTable.D2 = math.pi * 3 / 4
    elseif thunderType == DM.ThunderType.Left24 then
        moveTable.H1 = math.pi * 3 / 4
        moveTable.D1 = math.pi * 3 / 4
        moveTable.D4 = math.pi * 3 / 4
        moveTable.H2 = math.pi * 3 / 4
        moveTable.ST = math.pi * 3 / 4
        moveTable.D3 = math.pi * 3 / 4
        moveTable.MT = math.pi * 7 / 4
        moveTable.D2 = math.pi * 7 / 4
    end
    return moveTable
end

--- 真假火画图
local drawFire = function(dataTable)
    if not Cfg().draw then
        return
    end
    if dataTable.PlayerMark == 127
            or table.size(dataTable.GatherPlayers) >= 2 then
        local radius = 5
        local drawTime = 6000
        if dataTable.BossMark == 673 then
            --火是假的
            if dataTable.PlayerMark == 127 then
                MG.CreateDrawer(0, 1, 0, 0.3, 2, -1):addTimedCircleOnEnt(drawTime, getFramePlayer().id, radius)
            else
                for _, member in pairs(MG.Party) do
                    MG.CreateDrawer(1, 0, 0, 0.3, 2, -1):addTimedCircleOnEnt(drawTime, member.id, radius)
                end
            end
        else
            --真的
            if dataTable.PlayerMark == 127 then
                for _, member in pairs(MG.Party) do
                    MG.CreateDrawer(1, 0, 0, 0.3, 2, -1):addTimedCircleOnEnt(drawTime, member.id, radius)
                end
            else
                for _, id in pairs(dataTable.GatherPlayers) do
                    MG.CreateDrawer(0, 1, 0, 0.3, 2, -1):addTimedCircleOnEnt(drawTime, id, radius)
                end
            end
        end
    end
end

local checkHalf = function()
    if Data().Half.Timer > 0 then
        if TimeSince(Data().Half.Timer) > 5150 then
            Data().Half.Timer = 0
            Data().Half.offSetX = nil
        end
    end
    if Data().Half.offSetX ~= nil and DM.BeLowState('P1DeathBfLine3') then
        local guideData = {}
        MG.OnCurrentPartyDo(function(job, member)
            if Data().Half.offSetX > 0 and member.pos.x < 100 then
                guideData[job] = { x = 101, y = 0, z = member.pos.z }
            elseif Data().Half.offSetX < 0 and member.pos.x > 100 then
                guideData[job] = { x = 99, y = 0, z = member.pos.z }
            end
        end)
        MG.FrameMultiD(guideData)
    end
end

--------------------------------------------- event function ---------------------------------------------
--- 初始化
--- @param dm DancingMad
--- @param m MuAiGuide
Dmu_P1.Init = function(dm, m)
    frameDrawers = {}
    DM = dm
    MG = m
    getFrameEntity = m.GetFrameEntity or function(id) return TensorCore.mGetEntity(id) end
    getFramePlayer = m.GetFramePlayer or function() return TensorCore.mGetPlayer() end
    lineSpreadDrawer = nil
end

Dmu_P1.OnEntityChannel = function(entityID, spellID, _, channelTimeMax)
    if spellID == 50179 then
        -- 恶狠狠毁荡
        local data = Data()
        data.Death.Timer = Now()
        data.Death.InState = true
        if DM.InState('P1Start') then data.firstKickWaitFrom = data.Death.Timer end
        MG.CurRaidBoss = TensorCore.mGetEntity(entityID)
    elseif spellID == 47764 then
        if DM.BeLowState('P1TrueFalse1', true) then
            DM.ChangeState('P1TrueFalse1')
        end
        local fire = fireResolveData()
        if fire and fire.resolveCheckAt == nil and type(channelTimeMax) == 'number'
                and channelTimeMax > 1 and channelTimeMax <= 6 then
            -- 读条结束前一秒开始查，结束事件缺失也能正常确认 2941。
            fire.resolveCheckAt = Now() + (channelTimeMax - 1) * 1000
        end
    elseif spellID == 48370 then
        -- 众神之像
        if DM.InState('P1DeathBfLine2') then
            -- 死刑后，开始处理线
            DM.ChangeState('P1Line2Start')
        end
        -- 回转寿司后的众神之象 = 神像连线那次; 记时, 之后延迟到连环环陷阱(击退)判定后才画站位
        if Data().Link ~= nil and Data().Link.sushiSeenTime ~= nil
                and TimeSince(Data().Link.sushiSeenTime) < 10000 then
            Data().Link.gsTime = Now()
        end
    elseif spellID == 50722 then
        -- 制裁之光读条时，第一次传毒已结束。携带者提前倒下时可能收不到 47783。
        if DM.InState('P1BuffTurn1') then Data().Turn1.settled = true end
    elseif spellID == 47782 then
        -- 连环环陷阱
        Data().firstKickWaitFrom = nil
        Data().kickRecheckAt = nil
        Data().kickHolders = nil
    elseif spellID == 50516 and DM.InState('P1ArrowPut') then
        local link = Data().LastLink
        -- 这次读条比睡眠发放早约 8 秒，留出至少一秒余量。
        if link.sleepCheckAt == nil then link.sleepCheckAt = Now() + 6500 end
    end
end

Dmu_P1.OnEntityCast = function(entityID, spellID, castPos)
    if spellID == 47764 then
        local fire = fireResolveData()
        if fire then fire.resolveCheckAt = 0 end
    elseif spellID == 47798 and (DM.InState('P1ArrowPut') or DM.InState('P1SleepOrConfused')) then
        Data().LastLink.sleepCheckAt = 0
    elseif spellID == 47782 then
        Data().firstKickWaitFrom = nil
        Data().kickRecheckAt = nil
        Data().kickHolders = nil
    elseif spellID == 47783 then
        -- 结算后可能换持有者，下一帧重新读全队。
        local data = Data()
        data.kickRecheckAt = nil
        data.kickHolders = nil
        if DM.InState('P1BuffTurn1') or DM.InState('P1BeamEnd') then
            local turn = data.Turn1
            local holder = castPos and castPos.mainTargetID
            local targets = castPos and castPos.targets
            if type(holder) == 'number' and holder > 0 and type(targets) == 'table' and next(targets) == nil then
                -- 第一次两名携带者都没有命中时，无需等击退后的新 Buff。
                if turn.firstMissedHolder == nil then
                    turn.firstMissedHolder = holder
                elseif turn.firstMissedHolder ~= holder then
                    turn.settled = true
                end
            end
        elseif Cfg().blackMudType == 2
                and (DM.InState('P1Line3_2') or DM.InState('P1Turn2End'))
                and data.Turn2.caKnockbackAt == nil then
            data.Turn2.caGroups = captureCaTrapGroups(data.Turn2)
            data.Turn2.caKnockbackAt = Now()
            DM.ChangeState('P1Turn2End')
        end
    elseif spellID == 50722 then
        local mt = TensorCore.getEntityByGroup("Main Tank", "Nearest")
        if mt ~= nil then
            MG.CreateDrawer(1, 0.5, 0, nil, 2, -1):addTimedCircleOnEnt(9000, mt.id, 5)
        else
            MG.LogOnce('P1Death', 'missing_main_tank_cast', '死刑绘制跳过：未找到主坦实体', {
                entityID = entityID,
                spellID = spellID,
            }, true)
        end
    elseif spellID == 47801 or spellID == 47802 then
        -- 唰啦啦传送
        if DM.BeLowState('P1TeleTrouncing') then
            DM.ChangeState('P1TeleTrouncing')
        end
    end
end

Dmu_P1.OnMarkerAdd = function(entityID, markerID)
    local DataTable
    if DM.BeLowState('P1TrueFalse1', true) then
        if DM.BeLowState('P1TrueFalse1') then
            DM.ChangeState('P1TrueFalse1')
        end
        DataTable = Data().Fire1
    elseif DM.OverState('P1SleepOrConfused') then
        DataTable = Data().FireThunder
    end
    if DataTable ~= nil then
        if markerID == 127 or markerID == 128 then
            DataTable.PlayerMark = markerID
            if markerID == 128 then
                table.insert(DataTable.GatherPlayers, entityID)
            end
        elseif markerID == 673 or markerID == 674 then
            DataTable.BossMark = markerID
        end
    end
end

---@param aoeInfo DirectionalAOE
Dmu_P1.OnAOECreate = function(aoeInfo)
    if DM.BeLowState('P1TrueFalse2', true) and (aoeInfo.aoeID == 47774 or aoeInfo.aoeID == 47768) then
        if Data().Fire1.iceDir == nil then
            Data().Fire1.iceDir = MG.SetHeading2Pi(aoeInfo.heading)
        end
    end

    if (aoeInfo.aoeID == 47775 or aoeInfo.aoeID == 47777)
            and DM.InState('P1FireThunder')
    then
        if Data().FireThunder.MoveTable == nil then
            local moveTable = getThunderMoveTable(aoeInfo)
            if moveTable ~= nil and table.size(moveTable) > 0 then
                Data().FireThunder.MoveTable = moveTable
            end
        end
    end

    if (aoeInfo.aoeID == 47774 or aoeInfo.aoeID == 47768)
            and DM.InState('P1Line2Start')
            and Data().Line2.dangerDir == nil
    then
        -- 采集冰方向
        Data().Line2.dangerDir = aoeInfo.heading
    end

    -- 激光-采集刷的塔信息
    if aoeInfo.aoeID == 47786 and DM.BeLowState('P2Start') then
        table.insert(Data().Tower.Aoe, aoeInfo)
        if table.size(Data().Tower.Aoe) == 4 then
            table.sort(Data().Tower.Aoe, function(t1, t2)
                return t1.x < t2.x
            end)
        end
    end
end

Dmu_P1.OnEventObjectScriptFunc = function(entityID, a1, a2, a3)
    autoLookAtCache(entityID, a1, a2, a3)
    halfGroupAOE(entityID, a1, a2, a3)
    shitBoom(entityID, a1, a2, a3)
end

Dmu_P1.OnAddEntityVFX = function(vfxID)

end

Dmu_P1.OnTetherChange = function(sourceEntityID, oldTetherID, oldTetherFlags, oldTargetID, newTetherID, newTetherFlags, newTargetID)
    if oldTetherID ~= 0 and newTetherID == 0 then
        if DM.BeLowState('P1TrueFalse1End', true) then
            Data().Fire1.linkGuideFinish = true
        end
        local fromObj = getFrameEntity(sourceEntityID)
        if fromObj and fromObj.contentid == 7132 then
            -- 线消失
            if DM.InState('P1Line2Start') then
                local oldTarget = getFrameEntity(oldTargetID)
                if oldTarget ~= nil and oldTarget.charType == 4 then
                    DM.ChangeState('P1Line2_1')
                    Data().Line2.Timer = Now()
                end
            elseif DM.InState('P1Line2_1')
                    and Data().Line2.Timer > 0
                    and TimeSince(Data().Line2.Timer) > 3000 then
                local oldTarget = getFrameEntity(oldTargetID)
                if oldTarget ~= nil and oldTarget.charType == 4 then
                    DM.ChangeState('P1Line2_2')
                end
            elseif DM.InState('P1DeathBfLine3') then
                local oldTarget = getFrameEntity(oldTargetID)
                if oldTarget ~= nil and oldTarget.charType == 4 then
                    DM.ChangeState('P1Line3_1')
                    Data().Line3.Timer = Now()
                end
            elseif DM.InState('P1Line3_1')
                    and Data().Line3.Timer > 0
                    and TimeSince(Data().Line3.Timer) > 3000 then
                local oldTarget = getFrameEntity(oldTargetID)
                if oldTarget ~= nil and oldTarget.charType == 4 then
                    DM.ChangeState('P1Line3_2')
                end
            end
        end
    end
end

Dmu_P1.Update = function(timing)
    autoLookAtUpdate()
    CheckConeDeath()
    local longestKickBuff, kickBuffJobs = drawBuffKick(timing)
    checkHalf()
    if Cfg().draw
            and (DM.OverState('P1Line3_1', true) and DM.BeLowState('P1ShitBoom'))
            and Data().Line3.Shits ~= nil and #Data().Line3.Shits > 0
    then
        local out = 5.05
        local inner
        if ArgusDrawsPlus ~= nil and ArgusDrawsPlus.getEnabled() then
            inner = out - 0.15
        else
            inner = out - 0.08
        end
        local drawer = MG.GetFrameDrawer(frameDrawers, 'Dmu_P1.Update.1', 1, 0, 0, 1, 0, 0)
        drawer:setRenderFlags(MG.Config.Main.DrawerType)
        for _, ent in pairs(Data().Line3.Shits) do
            drawer:addDonut(ent.pos.x, MG.drawerY, ent.pos.z, inner, out)
        end
    end
    -- 一神击退范围画图
    local linePlayerID, hasPlayerLine
    if DM.BeLowState('P1TrueFalse2', true) then
        if Cfg().draw then
            local kickDis = 10
            local player = getFramePlayer()
            local playerPos = kickPosition(player)
            if playerPos and player.id then
                local hasLine, tether = MG.HasLine(player.id, 45)
                linePlayerID, hasPlayerLine = player.id, hasLine
                if hasLine and tether then
                    local fromPos = kickPosition(getFrameEntity(tether.partnerid))
                    if fromPos then
                        local heading = TensorCore.getHeadingToTarget(fromPos, playerPos)
                        DM.greenDrawer:addArrow(playerPos.x, MG.drawerY, playerPos.z,
                                heading, kickDis - 0.4, 0.2, 0.4, 0.2, true)
                    end
                end
            end
        end
    end
    -- 真假火开始
    if Cfg().guide and Cfg().Fire1Type == 2
            and (DM.InState('P1TrueFalse1') or DM.InState('P1TrueFalse2')) then
        cacheFire1KnockbackGroup(Data().Fire1, linePlayerID, hasPlayerLine)
    end
    if DM.InState('P1TrueFalse1') then
        -- 真假火画图
        if Data().Fire1.BossMark ~= 0 and Data().Fire1.PlayerMark ~= 0 then
            drawFire(Data().Fire1)
            DM.ChangeState('P1TrueFalse2')
        end
    end
    -- 真假火判定 转阶段
    if DM.InState('P1TrueFalse2') then
        if pollPhaseBuff(timing, 2941, Data().Fire1.resolveCheckAt) then
            DM.ChangeState('P1TrueFalse1End')
            Data().Fire1.Time = Now()
        end
        if Cfg().guide and Data().Fire1.iceDir ~= nil
                and (Cfg().Fire1Type ~= 2 or (Data().Fire1.knockbackTh ~= nil
                    and (Data().Fire1.BossMark == 673 or Data().Fire1.BossMark == 674)
                    and (Data().Fire1.PlayerMark == 127
                        or (Data().Fire1.PlayerMark == 128 and table.size(Data().Fire1.GatherPlayers) >= 2)))) then
            local dataTable = Data().Fire1
            if dataTable.GuideData == nil then
                dataTable.GuideData = {}
                if dataTable.PlayerMark == 127 or table.size(dataTable.GatherPlayers) >= 2 then
                    if dataTable.BossMark == 673 then
                        --火是假的
                        if dataTable.PlayerMark == 127 then
                            --点名分散，实际是分摊
                            if (0 < dataTable.iceDir and dataTable.iceDir < math.pi / 2)
                                    or (math.pi < dataTable.iceDir and dataTable.iceDir < math.pi * 3 / 2)
                            then
                                -- 如果危险区在13象限
                                for job, _ in pairs(MG.Party) do
                                    if table.contains(thGroup, job) then
                                        dataTable.GuideData[job] = { x = 96, y = 0, z = 104 }
                                    else
                                        dataTable.GuideData[job] = { x = 104, y = 0, z = 96 }
                                    end
                                end
                            else
                                for job, _ in pairs(MG.Party) do
                                    if table.contains(thGroup, job) then
                                        dataTable.GuideData[job] = { x = 96, y = 0, z = 96 }
                                    else
                                        dataTable.GuideData[job] = { x = 104, y = 0, z = 104 }
                                    end
                                end
                            end
                        else
                            if (0 < dataTable.iceDir and dataTable.iceDir < math.pi / 2)
                                    or (math.pi < dataTable.iceDir and dataTable.iceDir < math.pi * 3 / 2)
                            then
                                -- 如果危险区在13象限
                                dataTable.GuideData = dis24
                            else
                                dataTable.GuideData = dis13
                            end
                        end
                    else
                        --真的
                        if dataTable.PlayerMark == 127 then
                            --点名分散
                            if (0 < dataTable.iceDir and dataTable.iceDir < math.pi / 2)
                                    or (math.pi < dataTable.iceDir and dataTable.iceDir < math.pi * 3 / 2)
                            then
                                -- 如果危险区在13象限
                                dataTable.GuideData = dis24
                            else
                                dataTable.GuideData = dis13
                            end
                        else
                            --点名分摊
                            if (0 < dataTable.iceDir and dataTable.iceDir < math.pi / 2)
                                    or (math.pi < dataTable.iceDir and dataTable.iceDir < math.pi * 3 / 2)
                            then
                                -- 如果危险区在13象限
                                for job, _ in pairs(MG.Party) do
                                    if table.contains(thGroup, job) then
                                        dataTable.GuideData[job] = { x = 96, y = 0, z = 104 }
                                    else
                                        dataTable.GuideData[job] = { x = 104, y = 0, z = 96 }
                                    end
                                end
                            else
                                for job, _ in pairs(MG.Party) do
                                    if table.contains(thGroup, job) then
                                        dataTable.GuideData[job] = { x = 96, y = 0, z = 96 }
                                    else
                                        dataTable.GuideData[job] = { x = 104, y = 0, z = 104 }
                                    end
                                end
                            end
                        end
                    end
                end
                if Cfg().Fire1Type == 2 then
                    setFire1IdleNorth(dataTable)
                end
            else
                if Data().Fire1.linkGuideFinish then
                    MG.FrameMultiD(dataTable.GuideData)
                else
                    if Data().Fire1.GuideDataLink == nil then
                        Data().Fire1.GuideDataLink = {}
                        for job, ent in pairs(MG.Party) do
                            local hasLine
                            if Cfg().Fire1Type == 2 then
                                hasLine = table.contains(thGroup, job) == dataTable.knockbackTh
                            else
                                hasLine = MG.HasLine(ent.id, 45)
                            end
                            if hasLine then
                                local goLeft = table.contains(thGroup, job)
                                if Cfg().Fire1Type == 2 then
                                    goLeft = dataTable.GuideData[job].x < 100
                                end
                                if goLeft then
                                    Data().Fire1.GuideDataLink[job] = { x = 98, y = 0, z = 88 }
                                else
                                    Data().Fire1.GuideDataLink[job] = { x = 102, y = 0, z = 88 }
                                end
                            else
                                Data().Fire1.GuideDataLink[job] = dataTable.GuideData[job]
                            end
                        end
                    else
                        MG.FrameMultiD(dataTable.GuideDataLink)
                    end
                end
            end
        end
    end
    -- 真假火结束，准备激光
    if DM.OverState('P1TrueFalse1End', true) and DM.BeLowState('P1BeamEnd') then
        local draw, guide = Cfg().draw, Cfg().guide
        if (draw or guide) and MG.Party then
            local origin = draw and { x = 100, y = 0, z = 70 }
            local xByRole = guide and {}
            for role, member in pairs(MG.Party) do
                local entity = getFrameEntity(member.id)
                local pos = entity and entity.pos
                if pos and type(pos.x) == 'number' and math.abs(pos.x) < math.huge
                        and type(pos.z) == 'number' and math.abs(pos.z) < math.huge then
                    if guide then xByRole[role] = pos.x end
                    if draw then
                        local heading = TensorCore.getHeadingToTarget(origin, pos)
                        MG.GetFrameDrawer(frameDrawers, 'Dmu_P1.Update.2', 0, 1, 1, 0.3, 2, 1)
                          :addRect(origin.x, MG.drawerY, origin.z, 60, 6, heading, false)
                    end
                end
            end
            if guide then
                local order = Data().Beam.Order or Cfg().BeamOrder
                Data().Beam.Order = order
                -- 缺员时继续画已有激光，站位等下一帧重新计算。
                local ready = true
                for i = 1, 8 do
                    if xByRole[order[i]] == nil then ready = false; break end
                end
                if ready then
                    local way = {
                        [order[1]] = { x = 80.5, z = 100 },
                        [order[8]] = { x = 119.5, z = 100 },
                    }
                    for i = 2, 7 do
                        way[order[i]] = { x = (xByRole[order[i - 1]] + xByRole[order[i + 1]]) / 2, z = 100 }
                    end
                    MG.FrameMultiD(way)
                end
            end
        end

        if TimeSince(Data().Fire1.Time) > 1500 and pollPhaseBuff(timing, 2941) then
            DM.ChangeState('P1BeamEnd')
            Data().Beam.Time = Now()
        end
    end
    -- 激光射完了
    if DM.InState('P1BeamEnd') then
        -- 计算被射了的人
        if Data().Beam.Order ~= nil and Data().Beam.Shoot == nil then
            local shoot = {}
            for _, job in pairs(Data().Beam.Order) do
                local member = MG.Party[job]
                if TensorCore.hasBuff(member.id, 2941) then
                    table.insert(shoot, job)
                end
            end
            if table.size(shoot) == 4 then
                Data().Beam.Shoot = shoot
            elseif table.size(shoot) > 4 then
                MG.LogOnce('P1Beam', 'invalid_shoot_count', '激光命中人数异常，等待本轮数据稳定', {
                    count = table.size(shoot),
                }, true)
            end
        end
        --计算没被射的人
        if Data().Beam.Order ~= nil
                and Data().Beam.Shoot ~= nil
                and Data().Beam.UnShoot == nil
        then
            local unshoot = {}
            for _, job in pairs(Data().Beam.Order) do
                if not table.contains(Data().Beam.Shoot, job) then
                    table.insert(unshoot, job)
                end
            end
            Data().Beam.UnShoot = unshoot
        end

        -- 激光判定小于4秒，指路踩塔
        if TimeSince(Data().Beam.Time) < 4000 then
            if table.size(Data().Beam.Shoot) == 4
                    and table.size(Data().Beam.UnShoot) == 4
                    and table.size(Data().Tower.Aoe) == 4
            then
                if Cfg().guide then
                    -- 计算踩塔指路位置
                    if Data().Tower.GuideData == nil then
                        local guideData = {}
                        for _, job in pairs(Data().Beam.Order) do
                            local curIdx
                            if table.contains(Data().Beam.Shoot, job) then
                                curIdx = MG.IndexOf(Data().Beam.Shoot, job)
                                local tower = Data().Tower.Aoe[curIdx]
                                guideData[job] = { x = tower.x, z = tower.z + 5 }
                            else
                                curIdx = MG.IndexOf(Data().Beam.UnShoot, job)
                                local tower = Data().Tower.Aoe[curIdx]
                                guideData[job] = { x = tower.x, z = tower.z }
                            end
                        end
                        Data().Tower.GuideData = guideData
                    else
                        MG.FrameMultiD(Data().Tower.GuideData)
                    end
                end
            end
        else
            -- 超过4秒进入传毒阶段
            DM.ChangeState('P1BuffTurn1')
        end
    end
    -- 第一次传毒
    if DM.InState('P1BuffTurn1') then
        local turn = Data().Turn1
        turnBuff(turn, kickBuffJobs, function()
            return turn.settled or hasKickBuffAtLeast(longestKickBuff, 50)
        end)
    end
    -- 第一次放圈前
    if DM.InState('P1Line2Start') then
        -- 可能线还没出现，所以要找一帧确认4个人都有的情况
        if Data().Line2.GatherPlayers == nil or #Data().Line2.GatherPlayers < 4 then
            Data().Line2.GatherPlayers = {}
            for _, member in pairs(MG.Party) do
                local tethers = Argus.getTethersOnEnt(member)
                if tethers then
                    for _, tether in pairs(tethers) do
                        if tether.type == 45 then
                            local x = tetherPositionX(tether)
                            if x and x < 110 then
                                table.insert(Data().Line2.GatherPlayers, member.id)
                                break
                            end
                        end
                    end
                end
            end
        else
            if Cfg().draw then
                for _, id in pairs(Data().Line2.GatherPlayers) do
                    local pos = kickPosition(getFrameEntity(id))
                    if pos then
                        MG.GetFrameDrawer(frameDrawers, 'Dmu_P1.Update.3', 0.2, 0, 0.6, 0.3, 2):addCircle(pos.x, MG.drawerY, pos.z, 5)
                    end
                end
            end
        end
        if Cfg().guide then
            if Data().Line2.Guide1 == nil then
                local groupBy
                if Cfg().Line2Type == 1 then
                    groupBy = mtGroup
                else
                    groupBy = trGroup
                end
                if Data().Line2.dangerDir ~= nil then
                    Data().Line2.Guide1 = {}
                    local dir = MG.SetHeading2Pi(Data().Line2.dangerDir)
                    if (math.pi / 2 < dir and dir < math.pi) or (math.pi * 3 / 2 < dir and dir < 2 * math.pi) then
                        for job, _ in pairs(MG.Party) do
                            if Cfg().blackMudType ~= 2 and table.contains(groupBy, job) then
                                Data().Line2.Guide1[job] = { x = 99.5, y = 0, z = 81 }
                            else
                                Data().Line2.Guide1[job] = { x = 100.5, y = 0, z = Cfg().blackMudType == 2 and 112 or 119 }
                            end
                        end
                    else
                        for job, _ in pairs(MG.Party) do
                            if Cfg().blackMudType ~= 2 and table.contains(groupBy, job) then
                                Data().Line2.Guide1[job] = { x = 100.5, y = 0, z = 81 }
                            else
                                Data().Line2.Guide1[job] = { x = 99.5, y = 0, z = Cfg().blackMudType == 2 and 112 or 119 }
                            end
                        end
                    end
                else
                    if Data().Line2.Guide0 == nil then
                        Data().Line2.Guide0 = {}
                        for job, _ in pairs(MG.Party) do
                            if Cfg().blackMudType ~= 2 and table.contains(groupBy, job) then
                                Data().Line2.Guide0[job] = { x = 100, y = 0, z = 81 }
                            else
                                Data().Line2.Guide0[job] = { x = 100, y = 0, z = Cfg().blackMudType == 2 and 112 or 119 }
                            end
                        end
                    else
                        MG.FrameMultiD(Data().Line2.Guide0)
                    end
                end
            else
                MG.FrameMultiD(Data().Line2.Guide1)
            end
        end
    end
    -- 对一次放圈后分撒
    if DM.InState('P1Line2_1') then
        if Data().Line2.DisPlayers == nil then
            Data().Line2.DisPlayers = {}
            for _, member in pairs(MG.Party) do
                if not table.contains(Data().Line2.GatherPlayers, member.id) then
                    table.insert(Data().Line2.DisPlayers, member.id)
                end
            end
        else
            guideAndDrawL2L3(Data().Line2, false)
        end
    end
    if Cfg().blackMudType == 2 and Cfg().guide and DM.InState('P1Line2_2') then
        local guide = {}
        for job in pairs(MG.Party) do
            guide[job] = { x = 100 + (Data().Half.offSetX or 0) * 2, y = 0,
                -- Boss 在北侧打扇形死刑，非坦克留在南侧背后。
                z = (job == 'MT' or job == 'ST') and 92 or 104 }
        end
        MG.FrameMultiD(guide)
    end
    -- 第二次扇形死刑后
    if DM.InState('P1DeathBfLine3') then
        local line = Data().Line3
        if not line.Guide1 or not line.GatherPlayers or #line.GatherPlayers < 4 then
            line.DisPlayers, line.GatherPlayers = {}, {}
            for _, member in pairs(MG.Party) do
                local tethers = Argus.getTethersOnEnt(member)
                if tethers then
                    for _, tether in pairs(tethers) do
                        if tether.type == 45 then
                            local x = tetherPositionX(tether)
                            if x and x > 110 then
                                table.insert(line.DisPlayers, member.id)
                            elseif x then
                                table.insert(line.GatherPlayers, member.id)
                            end
                        end
                    end
                end
            end
            -- 分组确认前不会提交放圈指路，等连线齐全后再查一次前轮黑泥。
            if #line.GatherPlayers >= 4 then
                line.Guide1 = {}
                local groupBy = Cfg().Line2Type == 1 and mtGroup or trGroup
                local upZ, downZ = 0, 1000
                if Cfg().blackMudType ~= 2 then
                    for _, ent in pairs(TensorCore.entityList("contentid=2015266")) do
                        local pos = kickPosition(ent)
                        if pos then
                            if pos.z > 100 then
                                downZ = math.min(downZ, pos.z)
                            else
                                upZ = math.max(upZ, pos.z)
                            end
                        end
                    end
                end
                for job in pairs(MG.Party) do
                    local z = table.contains(groupBy, job) and upZ + 6 or downZ - 6
                    -- 第一轮 C、第二轮 A，均离场中 12 米。
                    if Cfg().blackMudType == 2 then z = 88 end
                    line.Guide1[job] = { x = 100, y = 0, z = z }
                end
            end
        else
            MG.FrameMultiD(line.Guide1)
            if Cfg().draw then
                for _, id in pairs(line.GatherPlayers) do
                    local pos = kickPosition(getFrameEntity(id))
                    if pos then
                        MG.GetFrameDrawer(frameDrawers, 'Dmu_P1.Update.4', 0.2, 0, 0.6, 0.3, 2):addCircle(pos.x, MG.drawerY, pos.z, 5)
                    end
                end
            end
        end
    end
    -- 第二次放圈后分散
    if DM.InState('P1Line3_1') then
        guideAndDrawL2L3(Data().Line3, true)
        if Data().Line3.Shits == nil or #Data().Line3.Shits < 8 then
            Data().Line3.Shits = {}
            for _, ent in pairs(TensorCore.entityList("contentid=2015266")) do
                table.insert(Data().Line3.Shits, ent)
                if ent.pos.z > 100 then
                    if Data().Line3.DownShit == nil or ent.pos.z < Data().Line3.DownShit.pos.z then
                        Data().Line3.DownShit = ent
                    end
                else
                    if Data().Line3.UpShit == nil or ent.pos.z > Data().Line3.UpShit.pos.z then
                        Data().Line3.UpShit = ent
                    end
                end
            end
        end
    end

    -- 第二次传毒
    if DM.InState('P1Line3_2') then
        if Cfg().blackMudType == 2 then
            turnBuff(Data().Turn2, kickBuffJobs, function()
                return Data().Turn2.caKnockbackAt ~= nil
            end, guideCaTrap)
        else
            if Data().Half.offSetX == nil then
                Data().Turn2.thGroupGuidePos = {
                    x = 100,
                    y = Data().Line3.UpShit.pos.y,
                    z = Data().Line3.UpShit.pos.z + 5.5
                }
                Data().Turn2.dpsGroupGuidePos = {
                    x = 100,
                    y = Data().Line3.DownShit.pos.y,
                    z = Data().Line3.DownShit.pos.z - 5.5
                }
            else
                Data().Turn2.thGroupGuidePos = {
                    x = 100 + Data().Half.offSetX,
                    y = Data().Line3.UpShit.pos.y,
                    z = Data().Line3.UpShit.pos.z + 5.5
                }
                Data().Turn2.dpsGroupGuidePos = {
                    x = 100 + Data().Half.offSetX,
                    y = Data().Line3.DownShit.pos.y,
                    z = Data().Line3.DownShit.pos.z - 5.5
                }
            end
            turnBuff(Data().Turn2, kickBuffJobs, function()
                return hasKickBuffAtLeast(longestKickBuff, 40)
            end)
        end
    end

    if DM.InState('P1Turn2End') then
        if Cfg().blackMudType == 2 then
            if #Data().Shit.Boomed >= 8 then
                DM.ChangeState('P1ShitBoom')
            elseif Cfg().guide then
                guideCaSoak()
            end
        else
            if table.size(Data().Shit.Boomed) >= 8 then
                DM.ChangeState('P1ShitBoom')
            end
            if Data().Shit.StateTimer == 0 then
                Data().Shit.StateTimer = Now()
            end
            if TimeSince(Data().Shit.StateTimer) > 1200 then
                local player = MG.GetPlayer()
                if Data().Shit.Guide1 == nil
                        or Data().Shit.Guide2 == nil
                then
                    if player.pos.z > 100 then
                        Data().Shit.Guide1 = Data().Line3.DownShit.pos
                        Data().Shit.Guide2 = MG.VectorXZAdd(Data().Line3.DownShit.pos, { x = 0, y = 0, z = 6 })
                    else
                        Data().Shit.Guide1 = Data().Line3.UpShit.pos
                        Data().Shit.Guide2 = MG.VectorXZAdd(Data().Line3.UpShit.pos, { x = 0, y = 0, z = -6 })
                    end
                else
                    if Data().Shit.first then
                        for _, shit in pairs(Data().Shit.Boomed) do
                            if TensorCore.getDistance2d(shit.pos, player.pos) < 6 then
                                Data().Shit.first = false
                            end
                        end
                        MG.FrameDirect(Data().Shit.Guide1.x, Data().Shit.Guide1.z)
                    else
                        MG.FrameDirect(Data().Shit.Guide2.x, Data().Shit.Guide2.z)
                    end
                end
            end
        end
    end
    -- 八层黑泥结算后本段指路结束，不在等待传送的状态中持续回中。
    --箭头
    if DM.InState('P1TeleTrouncing') then
        local player = getFramePlayer()
        if player and player.id then
            for buffId in pairs(ArrowBuffs) do
                if TensorCore.hasBuff(player.id, buffId) then
                    DM.ChangeState('P1TeleTrouncingGetBuff')
                    Data().TeleTrouncing.Timer = Now()
                    break
                end
            end
        end
    end

    if DM.InState('P1TeleTrouncingGetBuff')
            and Data().TeleTrouncing.Timer ~= 0
            and TimeSince(Data().TeleTrouncing.Timer) > 500
    then
        local tele = Data().TeleTrouncing
        if not tele.Reference then
            local buffInfo, guide1, guide2 = {}, {}, {}
            local reference, sameDirectionReference
            local positions = Cfg().transUnOpt and TeleTrouncingPos2 or TeleTrouncingPos
            for job, member in pairs(MG.Party) do
                local entity = getFrameEntity(member.id)
                local buffs = entity and entity.buffs
                if type(buffs) == 'table' then
                    local info = {}
                    for _, buff in pairs(buffs) do
                        local buffType = ArrowBuffs[buff.id]
                        if buffType and type(buff.duration) == 'number' then
                            if buff.duration > 7 then
                                info.long, info.longKey = buff.id, buffType
                            else
                                info.short, info.shortKey = buff.id, buffType
                            end
                        end
                    end
                    if info.shortKey and info.longKey then
                        local posInfo = positions[info.shortKey .. '_' .. info.longKey]
                                or positions[info.longKey .. '_' .. info.shortKey]
                        if posInfo then
                            buffInfo[job] = info
                            info.posInfo = posInfo
                            if info.shortKey == info.longKey then
                                guide1[job], guide2[job] = posInfo[1], posInfo[2]
                                sameDirectionReference = sameDirectionReference
                                        or { id = member.id, short = info.short, long = info.long }
                            else
                                guide1[job], guide2[job] = posInfo[info.shortKey], posInfo[info.longKey]
                                reference = reference or { id = member.id, short = info.short, long = info.long }
                            end
                        end
                    end
                end
            end
            -- 实体晚一帧出现时重查全队，等八人的箭头均可确认后再开始指路。
            if table.size(buffInfo) == 8 then
                tele.BuffInfo, tele.Guide1, tele.Guide2 = buffInfo, guide1, guide2
                tele.Reference = reference or sameDirectionReference
            end
        else
            local ref = tele.Reference
            local curShortBuff = TensorCore.getBuff(ref.id, ref.short)
            local curLongBuff = TensorCore.getBuff(ref.id, ref.long)
            if curLongBuff ~= nil and curLongBuff.duration > 0 then
                if Cfg().guide then
                    if curShortBuff ~= nil and curShortBuff.duration > 0 then
                        MG.FrameMultiD(Data().TeleTrouncing.Guide1)
                    else
                        MG.FrameMultiD(Data().TeleTrouncing.Guide2)
                    end
                end
            else
                if Data().TeleTrouncing.Timer ~= 0 and TimeSince(Data().TeleTrouncing.Timer) > 10000 then
                    DM.ChangeState('P1ArrowPut')
                end
            end
        end
    end
    -- 放完箭头去击退位置
    if DM.InState('P1ArrowPut') then
        if not kickBuffJobs then
            -- 箭头在本帧结束时才可能需要传毒数据。
            local _, jobs = drawBuffKick(timing, true)
            kickBuffJobs = jobs
        end
        local turn = Data().Turn3
        turnBuff(turn, kickBuffJobs, function()
            if kickBuffJobs then
                if #kickBuffJobs > 0 then return false end
            else
                for _, member in pairs(MG.Party) do
                    if TensorCore.hasBuff(member.id, 5078) then return false end
                end
            end
            -- 第三次传毒确认结束后，本轮不会再发 5078。
            Data().kickTrapFinished = turn.BuffJobs ~= nil and table.size(MG.Party) == 8
            return true
        end)
    end
    -- 睡眠点名
    if DM.InState('P1SleepOrConfused') then
        if pollPhaseBuff(timing, 4894, Data().LastLink.sleepCheckAt) then
            DM.ChangeState('P1Teleport')
            Data().LastLink.Timer = Now()
        end
        if Data().LastLink.SleepGroup == nil or #Data().LastLink.SleepGroup < 4 then
            Data().LastLink.SleepGroup = {}
            for job, member in pairs(MG.Party) do
                local tethers = Argus.getTethersOnEnt(member)
                if tethers then
                    for _, tether in pairs(tethers) do
                        if tether.type == 45 then
                            local x = tetherPositionX(tether)
                            if x and x > 100 then
                                table.insert(Data().LastLink.SleepGroup, job)
                                break
                            end
                        end
                    end
                end
            end
        else
            if Cfg().draw then
                for _, job in pairs(Data().LastLink.SleepGroup) do
                    local member = MG.Party[job]
                    local pos = member and kickPosition(getFrameEntity(member.id))
                    if pos then
                        MG.GetFrameDrawer(frameDrawers, 'Dmu_P1.Update.5', 0.2, 0, 0.6, 0.3, 2)
                          :addCircle(pos.x, MG.drawerY, pos.z, 5)
                    end
                end
            end
        end
        if Cfg().guide then
            if Cfg().transUnOpt then
                if #Data().LastLink.SleepGroup >= 4 then
                    if not Data().LastLink.exchanged then
                        Data().LastLink.GuideData2 = {}
                        for _, job in pairs(Data().LastLink.SleepGroup) do
                            -- 如果睡眠点了远程组，和同组互换位置
                            if table.contains({ 'H1', 'H2', 'D3', 'D4' }, job) then
                                local partner = MG.CalcPartner(job)
                                Data().LastLink.GuideData[job], Data().LastLink.GuideData[partner] = Data().LastLink.GuideData[partner], Data().LastLink.GuideData[job]
                            end
                        end
                        Data().LastLink.exchanged = true
                    else
                        MG.FrameMultiD(Data().LastLink.GuideData)
                    end
                end
            else
                MG.FrameMultiD(Data().LastLink.GuideData)
            end
        end
    end
    -- 开始传送
    if DM.InState('P1Teleport')
            and Data().LastLink.Timer ~= 0
            and TimeSince(Data().LastLink.Timer) > 4000 then
        local anyoneNoBuff = true
        for _, player in pairs(MG.Party) do
            if TensorCore.hasBuff(player.id, 4894)
                    or TensorCore.hasBuff(player.id, 1283)
            then
                anyoneNoBuff = false
                break
            end
        end
        if anyoneNoBuff then
            DM.ChangeState('P1FireThunder')
        end
    end
    if DM.InState('P1FireThunder') then
        if pollPhaseBuff(timing, 2941, Data().FireThunder.resolveCheckAt) then
            DM.ChangeState('P1End')
        end
        if Data().FireThunder.PlayerMark ~= nil
                and Data().FireThunder.BossMark ~= nil
                and Data().FireThunder.MoveTable ~= nil
        then
            if not Data().FireThunder.DrawCalled then
                Data().FireThunder.DrawCalled = true
                drawFire(Data().FireThunder)
            end
            if Cfg().guide then
                if Data().FireThunder.GuideData == nil
                        or table.size(Data().FireThunder.GuideData) < 8
                then
                    Data().FireThunder.GuideData = {}
                    local moveTable = Data().FireThunder.MoveTable
                    local movePos = {}
                    for job, pos in pairs(Data().FireThunder.BaseGuideData) do
                        movePos[job] = TensorCore.getPosInDirection(pos, moveTable[job], 0.5)
                    end
                    if Data().FireThunder.BossMark == 673 then
                        --火假
                        if Data().FireThunder.PlayerMark == 127 then
                            for job, _ in pairs(MG.Party) do
                                if table.contains(thGroup, job) then
                                    Data().FireThunder.GuideData[job] = movePos.MT
                                else
                                    Data().FireThunder.GuideData[job] = movePos.D2
                                end
                            end
                        else
                            Data().FireThunder.GuideData = movePos
                        end
                    else
                        --真的
                        if Data().FireThunder.PlayerMark == 127 then
                            Data().FireThunder.GuideData = movePos
                        else
                            for job, _ in pairs(MG.Party) do
                                if table.contains(thGroup, job) then
                                    Data().FireThunder.GuideData[job] = movePos.MT
                                else
                                    Data().FireThunder.GuideData[job] = movePos.D2
                                end
                            end
                        end
                    end
                else
                    MG.FrameMultiD(Data().FireThunder.GuideData)
                end
            end
        end
    end
end
return Dmu_P1
