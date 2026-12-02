local Dmu_P3 = {}

Dmu_P3.StateName = "P3"

---@type DancingMad
local DM
---@type MuAiGuide
local MG
local frameDrawers = {}

local function elementCloser(a, b)
    if a.alive and not b.alive then return true end
    if not a.alive and b.alive then return false end
    return a.distance < b.distance
end

-- OnEntityChannel 到实际结算存在帧级抖动，按实战日志上界保留余量。
local damningEdictDrawDuration = 5200
local umbraSmashDrawDuration = 5400

local markIndex = {
    [336] = 1,
    [337] = 2,
    [338] = 3,
    [339] = 4,
    [437] = 5,
    [438] = 6,
    [439] = 7,
    [440] = 8,
}

-- 死认记号模式
local catchMarkMap

-- 在哪些阶段需要修正
local needFixState = {
    'P3BlackHole2_1',
    'P3BlackHole2_2',
    'P3BlackHole3_1',
    'P3BlackHole3_2',
}

local Cfg = function()
    return MG.Config.DmuCfg.P3
end

local Data = function()
    if MG.DancingMad == nil then
        return nil
    end
    return MG.DancingMad.P3
end

local function currentEntity(id)
    return (MG.GetFrameEntity or TensorCore.mGetEntity)(id)
end

local function currentPlayer()
    return (MG.GetFramePlayer or TensorCore.mGetPlayer)()
end

local getLiveEntity = function(entityId, eventName, key)
    if entityId == nil then
        MG.LogOnce(eventName, key .. '_missing_id', '实体解析跳过：ID不存在')
        return nil
    end
    local entity = currentEntity(entityId)
    if entity == nil or entity.pos == nil then
        MG.LogOnce(eventName, key .. '_' .. tostring(entityId),
                '实体解析跳过：当前帧实体不可用', { entityID = entityId })
        return nil
    end
    return entity
end

--当前踩塔类型
local takeTowerType = {
    Left = 1,
    Right = 2,
    Mid = 3,
    LeftNear = 4,
    RightNear = 5,
}

local elementObjectKeys = { [2015290] = 'Fire', [2015291] = 'Water', [2015292] = 'Wind' }

local function readElementObjects(elements)
    if elements.Fire and elements.Water and elements.Wind then return end

    local missing = { Fire = not elements.Fire, Water = not elements.Water, Wind = not elements.Wind }
    for _, ent in pairs(TensorCore.entityList('contentid=2015290;2015291;2015292') or {}) do
        local field, pos = elementObjectKeys[ent.contentid], ent.pos
        if pos and missing[field] then
            -- 场地元素端点固定，只记录该轮机制的几何坐标。
            elements[field] = { pos = { x = pos.x, y = pos.y, z = pos.z } }
        end
    end
end

local function getElementBuff(reads, entityId, buffId)
    local byEntity = reads[buffId]
    if byEntity == nil then
        byEntity = {}
        reads[buffId] = byEntity
    end
    local buff = byEntity[entityId]
    if buff == nil then
        buff = TensorCore.getBuff(entityId, buffId) or false
        byEntity[entityId] = buff
    end
    return buff or nil
end

local function anyHasElementBuff(reads, buffId)
    for _, member in pairs(MG.Party) do
        if getElementBuff(reads, member.id, buffId) then return true end
    end
    return false
end

--- 水火画图
local drawFireWater = function(buffId, buffReads)
    if not Cfg().draw then
        return
    end
    if buffId ~= 1600 and buffId ~= 1601 then
        MG.LogOnce('P3Elements', 'unknown_buff_' .. tostring(buffId),
                '元素绘制跳过：Buff类型尚未确定', {
                    impact = 'draw_skipped',
                    requestedBuffID = buffId,
                    shortBuff = Data().Elements.ShortBuff,
                    longBuff = Data().Elements.LongBuff,
                    state = DM.StateNames[MG.DancingMad.CurrentState],
                    fireEntityAvailable = Data().Elements.Fire ~= nil and Data().Elements.Fire.pos ~= nil,
                    waterEntityAvailable = Data().Elements.Water ~= nil and Data().Elements.Water.pos ~= nil,
                })
        return
    end
    ---@type ShapeDrawer
    local drawer
    local object
    if buffId == 1600 then
        drawer = DM.redDrawer
        object = Data().Elements.Fire
    elseif buffId == 1601 then
        drawer = DM.litBlue
        object = Data().Elements.Water
    end
    if object == nil or object.pos == nil then
        MG.LogOnce('P3Elements', 'missing_element_' .. tostring(buffId),
                '元素绘制跳过：场地实体不可用', {
                    impact = 'draw_skipped',
                    buffID = buffId,
                    state = DM.StateNames[MG.DancingMad.CurrentState],
                    fireEntityAvailable = Data().Elements.Fire ~= nil and Data().Elements.Fire.pos ~= nil,
                    waterEntityAvailable = Data().Elements.Water ~= nil and Data().Elements.Water.pos ~= nil,
                })
        return
    end

    buffReads = buffReads or {}
    local anyHasBuff = false
    for _, member in pairs(MG.Party) do
        local buff = getElementBuff(buffReads, member.id, buffId)
        if buff ~= nil then
            anyHasBuff = true
            if buff.duration < 7 then
                local curMember = currentEntity(member.id)
                if curMember == nil or curMember.pos == nil then
                    MG.LogOnce('P3Elements', 'missing_buff_member_' .. tostring(member.id) .. '_' .. tostring(buffId),
                            '元素绘制跳过：Buff持有者实体不可用',
                            { entityID = member.id, buffID = buffId }, true)
                elseif buffId == 1600 then
                    drawer:addCircle(curMember.pos.x, MG.drawerY, curMember.pos.z, 5, 5)
                elseif buffId == 1601 then
                    drawer:addDonut(curMember.pos.x, MG.drawerY, curMember.pos.z, 4, 10)
                end
                if Data().Elements.BuffStart[buffId] == false then
                    Data().Elements.BuffStart[buffId] = true
                end
            end
        end
    end
    if Data().Elements.BuffStart[buffId] then
        -- 所有人都没BUFF,且没有开始计时
        if anyHasBuff == false and Data().Elements.BuffEndTimer[buffId] == 0 then
            Data().Elements.BuffEndTimer[buffId] = Now()
        end

        if Data().Elements.BuffEndTimer[buffId] ~= 0
                and TimeSince(Data().Elements.BuffEndTimer[buffId]) > 2000 then
            if buffId == Data().Elements.ShortBuff then
                Data().Elements.Buff1End = true
            else
                Data().Elements.Buff2End = true
            end
        end
        if anyHasBuff or Data().Elements.BuffEndTimer[buffId] ~= 0
                and TimeSince(Data().Elements.BuffEndTimer[buffId]) < 2000 then
            local curFramePlayer = {}
            local origin = object.pos
            for job, member in pairs(MG.Party) do
                local curMember = currentEntity(member.id)
                if curMember == nil or curMember.pos == nil then
                    MG.LogOnce('P3Elements', 'missing_sort_member_' .. tostring(job) .. '_' .. tostring(buffId),
                            '元素距离排序跳过：队员实体不可用',
                            { job = job, entityID = member.id, buffID = buffId }, true)
                    return
                end
                local pos = curMember.pos
                curFramePlayer[#curFramePlayer + 1] = {
                    x = pos.x, z = pos.z, alive = curMember.alive,
                    distance = TensorCore.getDistance2d(origin, pos),
                }
            end
            if #curFramePlayer < 2 then return end
            table.sort(curFramePlayer, elementCloser)
            if buffId == 1600 then
                drawer:addDonut(curFramePlayer[1].x, MG.drawerY, curFramePlayer[1].z, 4, 10)
                drawer:addDonut(curFramePlayer[2].x, MG.drawerY, curFramePlayer[2].z, 4, 10)
            elseif buffId == 1601 then
                drawer:addCircle(curFramePlayer[1].x, MG.drawerY, curFramePlayer[1].z, 5)
                drawer:addCircle(curFramePlayer[2].x, MG.drawerY, curFramePlayer[2].z, 5)
            end
        end
    end
end

--- 画经纬
local drawImplosion = function()
    if not Cfg().draw or Data().Implosion.OnDraw == false or Data().Implosion.Timer <= 0 then
        return
    end
    local chaos = getLiveEntity(Data().Chaos and Data().Chaos.id, 'P3Implosion', 'chaos')
    if chaos == nil then
        return
    end
    local pos = chaos.pos
    local timeSince = TimeSince(Data().Implosion.Timer)
    local skillId = Data().Implosion.skillId
    if timeSince < 8000 then
        if skillId == 47869 then
            if timeSince < 5500 then
                --先打前后
                DM.redDrawer:addCone(pos.x, MG.drawerY, pos.z, 40, math.pi / 2, pos.h)
                DM.redDrawer:addCone(pos.x, MG.drawerY, pos.z, 40, math.pi / 2, pos.h + math.pi)
            else
                DM.redDrawer:addCone(pos.x, MG.drawerY, pos.z, 40, math.pi / 2, pos.h + math.pi / 2)
                DM.redDrawer:addCone(pos.x, MG.drawerY, pos.z, 40, math.pi / 2, pos.h - math.pi / 2)
            end
        elseif skillId == 47870 then
            if timeSince < 5500 then
                DM.redDrawer:addCone(pos.x, MG.drawerY, pos.z, 40, math.pi / 2, pos.h + math.pi / 2)
                DM.redDrawer:addCone(pos.x, MG.drawerY, pos.z, 40, math.pi / 2, pos.h - math.pi / 2)
            else
                DM.redDrawer:addCone(pos.x, MG.drawerY, pos.z, 40, math.pi / 2, pos.h)
                DM.redDrawer:addCone(pos.x, MG.drawerY, pos.z, 40, math.pi / 2, pos.h + math.pi)
            end
        end
    else
        Data().Implosion.Timer = 0
        Data().Implosion.OnDraw = false
    end
end

---检查背对
local lockFaceCheck = function()
    if not Cfg().LockFace or not Data().LockFace.onDoing then
        return
    end
    local player = currentPlayer()
    if player == nil or player.pos == nil then
        return
    end
    if Data().LockFace.buffType == 0 then
        local buff1602 = TensorCore.getBuff(player.id, 1602) --背对buff
        --local buff1603 = TensorCore.getBuff(player.id, 1603) --正对buff 无需获取
        if buff1602 ~= nil then
            Data().LockFace.buffType = 1602
        else
            Data().LockFace.buffType = 1603
        end
    else
        local curBoss = getLiveEntity(Data().ExDeath and Data().ExDeath.id, 'P3LockFace', 'exdeath')
        if curBoss == nil then
            return
        end
        local curBuff = TensorCore.getBuff(player.id, Data().LockFace.buffType)
        if curBuff ~= nil then
            local during = 5.5
            if Cfg().HardLockFace then
                during = 4.5
            end
            -- 真空波读条完成时候，buff剩余4秒（>4 <4.5）所以5秒开始进行背对
            if curBuff.duration < during and Data().LockFace.enable == false then
                local heading
                if Data().LockFace.buffType == 1602 then
                    heading = TensorCore.getHeadingToTarget(curBoss.pos, player.pos)
                else
                    heading = TensorCore.getHeadingToTarget(player.pos, curBoss.pos)
                end
                TensorCore.API.TensorACR.setLockFaceHeading(heading)
                MG.Info('P3锁定面向开始，面向：' .. string.format("%.2f", heading))
                if Cfg().HardLockFace then
                    TensorCore.API.TensorACR.setHardLockFace(true)
                end
                TensorCore.API.TensorACR.toggleLockFace(true)
                Data().LockFace.enable = true
            end
        else
            if Data().LockFace.enable then
                -- buff消失背对结束
                MG.Info('P3锁定面向结束。')
                Data().LockFace.onDoing = false
                Data().LockFace.enable = false
                if Cfg().HardLockFace then
                    TensorCore.API.TensorACR.setHardLockFace(false)
                end
                TensorCore.API.TensorACR.toggleLockFace(false)
            end
        end
    end
end

local getBoss = function()
    if Data().ExDeath == nil then
        for _, ent in pairs(TensorCore.entityList("contentid=6052")) do
            Data().ExDeath = ent
        end
    end
    if Data().Chaos == nil then
        for _, ent in pairs(TensorCore.entityList("contentid=7691")) do
            Data().Chaos = ent
        end
    end
end

--- 绘制暴雷（死刑）
local drawThunderIII = function()
    if not Cfg().draw or not Data().ThunderIII.Start then
        return
    end
    if TimeSince(Data().ThunderIII.Timer) < 8500 then
        local curTarget, distance
        local curEx = getLiveEntity(Data().ExDeath and Data().ExDeath.id, 'P3ThunderIII', 'exdeath')
        if curEx == nil then
            return
        end
        MG.OnCurrentPartyDo(function(job, member)
            local dis = TensorCore.getDistance2d(curEx.pos, member.pos)
            if curTarget == nil or distance == nil or dis < distance then
                curTarget = member
                distance = dis
            end
        end)
        if curTarget ~= nil then
            DM.purpleDrawer:addCircle(curTarget.pos.x, MG.drawerY, curTarget.pos.z, 5)
        end
    else
        Data().ThunderIII.Timer = 0
        Data().ThunderIII.Start = false
    end
end

local getBuffType = function(player)
    local buff3004 = TensorCore.getBuff(player.id, 3004)
    if buff3004 ~= nil then
        return 3004
    end
    local buff3005 = TensorCore.getBuff(player.id, 3005)
    if buff3005 ~= nil then
        return 3005
    end
    local buff3006 = TensorCore.getBuff(player.id, 3006)
    if buff3006 ~= nil then
        return 3006
    end
    return 0
end

-- 补位仅使用本次完整队伍快照：同 Buff 其余人先上号，本人只取唯一空位。
local markSelfFill = function()
    local player = currentPlayer()
    if player == nil or player.id == nil then return end
    local markData = Data().Mark
    local pending = markData.FillPending
    if pending ~= nil then
        if player.marker == pending.marker then
            pending.confirmed = true
            markData.SelfType, markData.Finish = pending.buffType, true
            MG.Info('补位标记已确认: ' .. pending.label)
        elseif TimeSince(pending.requestedAt) >= 2000 then
            pending.failed, markData.Finish = true, true
            MG.LogOnce('P3Mark', 'fill_unconfirmed', '补位标记请求后未确认, 本轮不重复抢号', {
                expected = pending.marker, actual = player.marker, buffType = pending.buffType,
            }, true)
        end
        return
    end
    local buffType = getBuffType(player)
    local first, count, command
    if buffType == 3004 then first, count, command = MG.HeadMark.Attack1, 3, 'attack'
    elseif buffType == 3005 then first, count, command = MG.HeadMark.Bind1, 3, 'bind'
    elseif buffType == 3006 then first, count, command = MG.HeadMark.Stop1, 2, 'stop'
    else return end

    local seenIDs, usedMarks, peers = {}, {}, {}
    local total, groupCount, selfFound, invalid = 0, 0, false, false
    local selfMarker
    MG.OnCurrentPartyDo(function(_, member)
        if member.id == nil or seenIDs[member.id] then invalid = true; return end
        seenIDs[member.id], total = true, total + 1
        local marker = member.marker
        if marker ~= nil and marker > 0 then
            if usedMarks[marker] then invalid = true end
            usedMarks[marker] = true
        end
        if getBuffType(member) == buffType then
            groupCount = groupCount + 1
            if member.id == player.id then
                selfFound, selfMarker = true, marker
            else
                peers[#peers + 1] = marker or 0
            end
        end
    end)
    if invalid or total ~= 8 or not selfFound or groupCount ~= count or #peers ~= count - 1 then return end
    local peerMarks = {}
    for _, marker in ipairs(peers) do
        if marker < first or marker >= first + count or peerMarks[marker] then return end
        peerMarks[marker] = true
    end
    if selfMarker ~= nil and selfMarker > 0 then
        -- 已被队友正确标记时保留；其他已有标记不覆盖。
        if selfMarker >= first and selfMarker < first + count and not peerMarks[selfMarker] then
            markData.SelfType, markData.Finish = buffType, true
        end
        return
    end
    local remaining
    for marker = first, first + count - 1 do
        if not peerMarks[marker] then
            if usedMarks[marker] then return end -- 空号被其他 Buff 组占用时不抢。
            remaining = marker
        end
    end
    if remaining == nil then return end
    local label = command .. tostring(remaining - first + 1)
    markData.FillPending = { marker = remaining, buffType = buffType, label = label, requestedAt = Now() }
    SendTextCommand('/mk ' .. label .. ' <me>')
end

-- 根据buff，使用手摇宏标记自己
local markSelfMacro = function()
    local player = currentPlayer()
    local buffType = getBuffType(player)
    if buffType == 3004 then
        SendTextCommand('/mk attack <me>')
        Data().Mark.SelfType = 3004
    elseif buffType == 3005 then
        SendTextCommand('/mk bind <me>')
        Data().Mark.SelfType = 3005
    elseif buffType == 3006 then
        SendTextCommand('/mk stop <me>')
        Data().Mark.SelfType = 3006
    end
end

--- 响亮亮耳光画图
local drawSlapHappy = function()
    if not Cfg().draw or not Data().SlapHappy.OnDraw then
        return
    end
    local r3 = 14
    local r = 10
    local distance = { r * 1.414, r, r * 1.414, }
    local curCaster = getLiveEntity(Data().SlapHappy.CasterId, 'P3SlapHappy', 'caster')
    if curCaster == nil then
        return
    end
    local curHeading = curCaster.pos.h
    local headingTable
    local isRight = false
    if Data().SlapHappy.SkillId == 47846 then
        headingTable = {
            curHeading - math.pi * 3 / 4,
            curHeading - math.pi * 1 / 2,
            curHeading - math.pi * 1 / 4,
        }
        isRight = true
    elseif Data().SlapHappy.SkillId == 47847 then
        headingTable = {
            curHeading + math.pi * 3 / 4,
            curHeading + math.pi * 1 / 2,
            curHeading + math.pi * 1 / 4,
        }
        isRight = false
    end
    for i = 1, 3 do
        local h = headingTable[i]
        local dis = distance[i]
        local pos = TensorCore.getPosInDirection(DM.Center, h, dis)
        if i == 1 then
            pos = TensorCore.getPosInDirection(pos, curCaster.pos.h + math.pi, 6)
        elseif i == 3 then
            pos = TensorCore.getPosInDirection(pos, curCaster.pos.h, 4)
        end
        MG.GetFrameDrawer(frameDrawers, 'drawSlapHappy.1', 0.9, 0.3, 0, 0.4):addCircle(pos.x, MG.drawerY, pos.z, r3)
    end
    MG.GetFrameDrawer(frameDrawers, 'drawSlapHappy.2', 0.7, 0.1, 0):addCircle(100, MG.drawerY, 100, 6)
    -- 如果开启范围画图
    if Cfg().slapHappyDraw then
        if isRight then
            local player = currentPlayer()
            if player == nil or player.pos == nil then
                return
            end
            local dir = TensorCore.getHeadingToTarget(DM.Center, player.pos)
            DM.litBlue:addCone(100, MG.drawerY, 100, 30, math.pi / 3, dir)
        else
            local curMt = getLiveEntity(MG.Party.MT and MG.Party.MT.id, 'P3SlapHappy', 'mt')
            local curH1 = getLiveEntity(MG.Party.H1 and MG.Party.H1.id, 'P3SlapHappy', 'h1')
            local curD1 = getLiveEntity(MG.Party.D1 and MG.Party.D1.id, 'P3SlapHappy', 'd1')
            if curMt == nil or curH1 == nil or curD1 == nil then
                return
            end
            local dirMt = TensorCore.getHeadingToTarget(DM.Center, curMt.pos)
            local dirH1 = TensorCore.getHeadingToTarget(DM.Center, curH1.pos)
            local dirD1 = TensorCore.getHeadingToTarget(DM.Center, curD1.pos)
            if ArgusDrawsPlus ~= nil and ArgusDrawsPlus.getEnabled() then
                MG.GetFrameDrawer(frameDrawers, 'drawSlapHappy.3', 0, 0, 0.2, 0.4):addCone(100, MG.drawerY, 100, 30, math.pi / 3, dirMt)
                MG.GetFrameDrawer(frameDrawers, 'drawSlapHappy.4', 0, 0.2, 0, 0.4):addCone(100, MG.drawerY, 100, 30, math.pi / 3, dirH1)
                MG.GetFrameDrawer(frameDrawers, 'drawSlapHappy.5', 0.2, 0, 0, 0.4):addCone(100, MG.drawerY, 100, 30, math.pi / 3, dirD1)
            else
                MG.GetFrameDrawer(frameDrawers, 'drawSlapHappy.6', 0, 0, 1, 0.1, 1):addCone(100, MG.drawerY, 100, 30, math.pi / 3, dirMt)
                MG.GetFrameDrawer(frameDrawers, 'drawSlapHappy.7', 0, 1, 0, 0.1, 1):addCone(100, MG.drawerY, 100, 30, math.pi / 3, dirH1)
                MG.GetFrameDrawer(frameDrawers, 'drawSlapHappy.8', 1, 0, 0, 0.1, 1):addCone(100, MG.drawerY, 100, 30, math.pi / 3, dirD1)
            end
        end
    end

    if Cfg().slapHappyDir then
        if isRight then
            local dir = curHeading + math.pi / 2
            MG.GetFrameDrawer(frameDrawers, 'drawSlapHappy.9', 1, 1, 1, 0.6, 0)
              :addArrow(DM.Center.x, 0, DM.Center.z, dir, 10, 0.2, 0.5, 0.3, true)
        else
            local player = currentPlayer()
            local drawer, dir
            if MG.IsTank(player.job) then
                drawer = MG.GetFrameDrawer(frameDrawers, 'drawSlapHappy.10', 0, 0.8, 1, 0.6, 0)
                dir = curHeading - math.pi * 5 / 6
            elseif MG.IsHealer(player.job) then
                drawer = MG.GetFrameDrawer(frameDrawers, 'drawSlapHappy.11', 0, 1, 0, 0.6, 0)
                dir = curHeading - math.pi / 2
            elseif MG.IsDps(player.job) then
                drawer = MG.GetFrameDrawer(frameDrawers, 'drawSlapHappy.12', 1, 0, 0, 0.6, 0)
                dir = curHeading - math.pi / 6
            end
            if drawer ~= nil then
                drawer:addArrow(DM.Center.x, 0, DM.Center.z, dir, 10, 0.2, 0.5, 0.3, true)
            end
        end
    end

    if TimeSince(Data().SlapHappy.Timer) > 9000 then
        Data().SlapHappy.OnDraw = false
        Data().SlapHappy.SkillId = 0
    end
end

---本色出演得的我画图
local drawLookUponMe = function()
    if not Cfg().draw or not Data().LookUponMe.OnDraw then
        return
    end
    local curCaster = getLiveEntity(Data().LookUponMe.CasterId, 'P3LookUponMe', 'caster')
    if curCaster == nil then
        return
    end
    local curHeading = curCaster.pos.h
    MG.GetFrameDrawer(frameDrawers, 'drawLookUponMe.1', 1, 0.1, 0):addCenteredRect(100, MG.drawerY, 100, 40, 16, curHeading)
    if TimeSince(Data().LookUponMe.Timer) > 5700 then
        Data().LookUponMe.OnDraw = false
        Data().LookUponMe.CasterId = 0
        Data().LookUponMe.Timer = 0
    end
end

-- 画卡奥斯诅咒赦令
local drawDamningEdict = function()
    if not Cfg().draw or not Data().DamningEdict.OnDraw then
        return
    end
    local curCaster = getLiveEntity(Data().Chaos and Data().Chaos.id, 'P3DamningEdict', 'chaos')
    if curCaster == nil then
        return
    end
    local curHeading = curCaster.pos.h
    MG.GetFrameDrawer(frameDrawers, 'drawDamningEdict.1', 1, 0.5, 0):addRect(curCaster.pos.x, MG.drawerY, curCaster.pos.z, 50, 50, curHeading)
    if TimeSince(Data().DamningEdict.Timer) > damningEdictDrawDuration then
        Data().DamningEdict.OnDraw = false
        Data().DamningEdict.CasterId = 0
        Data().DamningEdict.Timer = 0
    end
end

local getFarestFromChaos = function()
    local curChaos = getLiveEntity(Data().Chaos and Data().Chaos.id, 'P3UmbraSmash', 'chaos')
    if curChaos == nil then
        return nil
    end
    local distance = 0
    local farest = nil
    for job, member in pairs(MG.Party) do
        local curMember = currentEntity(member.id)
        if curMember == nil or curMember.pos == nil then
            MG.LogOnce('P3UmbraSmash', 'missing_member_' .. tostring(job),
                    '超级跳远离计算跳过：队员实体不可用',
                    { job = job, entityID = member.id }, true)
            return nil
        end
        local dis = TensorCore.getDistance2d(curChaos.pos, curMember.pos)
        if farest == nil or dis > distance then
            distance = dis
            farest = curMember
        end
    end
    return farest
end

-- 实战四轮黑洞均为 ContentID 8343、ModelID 19512，同轮生成间隔不足 0.1 秒。
-- 只在同一次 Update、同一轮 ID 集合内复用核验结果。
local function currentBlackHoles(ids, frame)
    if frame and frame.ids == ids then return frame end
    local holes, count = {}, 0
    for _, entity in pairs(TensorCore.entityList('contentid=8343') or {}) do
        local id, pos = entity.id, entity.pos
        if ids[id] and entity.contentid == 8343 and entity.alive and pos
                and type(pos.x) == 'number' and math.abs(pos.x) < math.huge
                and type(pos.z) == 'number' and math.abs(pos.z) < math.huge
                and (pos.x ~= 0 or pos.z ~= 0)
                and Argus.getEntityModel(id) == 19512 and not holes[id] then
            holes[id], count = entity, count + 1
        end
    end
    return { ids = ids, holes = holes, count = count }
end

local function blackHoleTethers(frame)
    if frame.tethers then return frame.tethers end
    local result = {}
    frame.tethers = result
    local allTethers = Argus.getCurrentTethers()
    if allTethers == nil then return result end
    for sourceId, tethers in pairs(allTethers) do
        for _, tether in pairs(tethers) do
            if tether.type == 84 and frame.holes[sourceId] then
                table.insert(result, {
                    sourceid = sourceId,
                    targetid = tether.targetid,
                    type = tether.type,
                    flags = tether.flags
                })
            end
        end
    end
    return result
end

-- 绘制黑洞（防撞）
local drawBlackHole = function(frame)
    local curWave = Data().BlackHolds.wave
    if not Cfg().draw or curWave == 0 then
        return frame
    end
    local endCnt
    if curWave == 1 or curWave == 4 then
        endCnt = 1
    else
        endCnt = 2
    end
    local startState = 'P3BlackHoleAppear' .. tostring(curWave)
    local endState = 'P3BlackHole' .. tostring(curWave) .. '_' .. tostring(endCnt)
    if DM.OverState(startState, true) and DM.BeLowState(endState, true) then
        frame = currentBlackHoles(Data().BlackHolds.Object[curWave], frame)
        local holes = frame.holes
        for _, hole in pairs(holes) do
            MG.GetFrameDrawer(frameDrawers, 'drawBlackHole.1', 1, 0, 0, 0.4, 1):addCircle(hole.pos.x, MG.drawerY, hole.pos.z, 2)
        end
        local tethers = blackHoleTethers(frame)
        for _, tether in pairs(tethers) do
            local object = holes[tether.sourceid]
            local target = getLiveEntity(tether.targetid, 'P3BlackHole', 'target')
            if object ~= nil and target ~= nil then
                local dir = TensorCore.getHeadingToTarget(object.pos, target.pos)
                MG.GetFrameDrawer(frameDrawers, 'drawBlackHole.2', 0, 0.5, 1, 0.3, 2, 1)
                  :addRect(object.pos.x, MG.drawerY, object.pos.z, 40, 6, dir)
            end
        end
    end
    return frame
end

local isMarkAllRight = function(markTable)
    -- 检查是否合法
    local cnts = {}
    --重复性和存在性检查 
    for markId, job in pairs(markTable) do
        if cnts[job] == nil then
            cnts[job] = 1
        else
            cnts[job] = cnts[job] + 1
        end
        if cnts[job] > 1 then
            return false
        end
        if markId == 4 or markId == 5 or markId > 10 then
            return false
        end
    end
    return true
end

--- 持续查找玩家标记，直到全部找到为止
local loadMarkPlayer = function()
    if Data().BlackHolds.allMarkFind
            or DM.BeLowState('P3BlackHoleStart')
            or DM.OverState('P3BlackHole4_2')
    then
        return
    end
    if Data().BlackHolds.MarkCheckTimer == nil or
            Data().BlackHolds.MarkCheckTimer == 0
            or TimeSince(Data().BlackHolds.MarkCheckTimer) > 2000 then
        if table.size(Data().BlackHolds.MarkedPlayers) < 8 then
            MG.OnCurrentPartyDo(function(job, member)
                if member.marker ~= nil and member.marker > 0 then
                    Data().BlackHolds.MarkedPlayers[member.marker] = job
                end
            end)
        else
            if table.size(Data().BlackHolds.MarkedPlayers) >= 8 then
                local checkTable
                if Data().BlackHolds.MarkCheckCnt == 0 then
                    local isAllOk = isMarkAllRight(Data().BlackHolds.MarkedPlayers)
                    if isAllOk then
                        Data().BlackHolds.MarkCheckTimer = Now()
                        Data().BlackHolds.MarkCheckCnt = Data().BlackHolds.MarkCheckCnt + 1
                        MG.Info('第' .. Data().BlackHolds.MarkCheckCnt .. '次头标检测完成', false, true)
                    else
                        Data().BlackHolds.MarkedPlayers = {}
                    end
                elseif Data().BlackHolds.MarkCheckTimer ~= nil and Data().BlackHolds.MarkCheckTimer ~= 0
                        and TimeSince(Data().BlackHolds.MarkCheckTimer) > 2000 then
                    checkTable = {}
                    MG.OnCurrentPartyDo(function(job, member)
                        if member.marker ~= nil and member.marker > 0 then
                            checkTable[member.marker] = job
                        end
                    end)
                    local newTableIsOK = isMarkAllRight(checkTable)
                    if newTableIsOK then
                        -- 如果新的表也是合法的，那么对比2个表
                        local isChanged = false
                        for id, job in pairs(checkTable) do
                            if Data().BlackHolds.MarkedPlayers[id] ~= job then
                                isChanged = true
                                break
                            end
                        end
                        Data().BlackHolds.MarkCheckCnt = Data().BlackHolds.MarkCheckCnt + 1
                        if isChanged then
                            Data().BlackHolds.MarkedPlayers = checkTable
                            MG.Info('第' .. Data().BlackHolds.MarkCheckCnt .. '次头标检测完成，发现变更，已更新头标表格！', false, true)
                        else
                            MG.Info('第' .. Data().BlackHolds.MarkCheckCnt .. '次头标检测完成，未发现变更，维持表格不变！', false, true)
                        end
                        Data().BlackHolds.MarkCheckTimer = Now()
                    end
                end
                if Data().BlackHolds.MarkCheckCnt >= 3 then
                    MG.Info('3次检测完成, 终止检测！', false, true)
                    Data().BlackHolds.allMarkFind = true
                end
            end
        end
    end
end
local guideTakeLine = function(frame, curStateGuide, curCnt, isDouble)
    local data = Data().BlackHolds
    -- 当前阶段ID
    local curState = MG.DancingMad.CurrentState
    if data.sourceObject[curState] == nil or table.size(data.sourceObject[curState]) < curCnt then
        --获取场上所有连线
        local wave = tonumber((DM.StateNames[curState]:match('^P3BlackHoleAppear(%d)') or
                DM.StateNames[curState]:match('^P3BlackHole(%d)_')))
        local ids = data.Object[wave]
        if not ids then return end
        frame = currentBlackHoles(ids, frame)
        local holes = frame.holes
        local tethers = blackHoleTethers(frame)
        if #tethers >= curCnt then
            --当前场内线数量保证充足
            --初始化表格
            data.sourceObject[curState] = {}
            -- 获取当前BOSS面向
            local bigKfk = getLiveEntity(Data().Kefka and Data().Kefka.id, 'P3Line', 'kefka')
            if bigKfk == nil then
                return
            end
            -- 实际计算的12点是BOSS面向的反方向
            local dir = bigKfk.pos.h + math.pi
            -- 从12点开始正点找线
            for i = 1, 8 do
                --当前查找的面向
                local curDir = MG.SetHeading2Pi(dir - (i - 1) * math.pi / 4)
                -- 分析场内线情况并且将其按照12点排序，且将线出发点的黑洞缓存下来
                for _, tether in pairs(tethers) do
                    local fromObj = holes[tether.sourceid]
                    if fromObj ~= nil and fromObj.pos ~= nil then
                        local teDir = TensorCore.getHeadingToTarget(DM.Center, fromObj.pos)
                        if MG.IsSameDirection(MG.SetHeading2Pi(teDir), curDir, 0.1) then
                            --如果当前面向近似于黑洞方向，则添加到表格，这样循环过后会生成一个自然有序列
                            table.insert(data.sourceObject[curState], fromObj)
                        end
                    end
                end
            end
        end
    else
        if data.guideData[curState] == nil then
            data.guideData[curState] = {}
        end
        local guideData = {}
        local doubleLinePos = {}
        local doubleJob = nil
        local takeLineData = {}
        --要的数据都已经获取到了
        for i = 1, #curStateGuide do
            local curMark = curStateGuide[i]
            local curJob = Data().BlackHolds.MarkedPlayers[curMark]
            local curSourceObj = data.sourceObject[curState][i]
            if curJob ~= nil then
                if curSourceObj == nil or curSourceObj.pos == nil then
                    MG.LogOnce('P3Line', 'missing_source_' .. tostring(curState) .. '_' .. tostring(i),
                            '接线指路等待：黑洞实体不完整')
                    return
                end
                --如果当前标记的人没有找到，跳过
                local partyMember = MG.Party[curJob]
                local curPlayer = getLiveEntity(partyMember and partyMember.id, 'P3Line', 'player_' .. tostring(curJob))
                if curPlayer == nil then
                    return
                end
                local tethers = Argus.getTethersOnEnt(curSourceObj.id)
                local curTarget
                if tethers ~= nil then
                    for _, tether in pairs(tethers) do
                        if tether.type == 84 then
                            curTarget = currentEntity(tether.partnerid)
                            break
                        end
                    end
                end
                if curTarget ~= nil then
                    if curTarget.id == curPlayer.id then
                        local fromDir = TensorCore.getHeadingToTarget(DM.Center, curSourceObj.pos)
                        if DM.InState('P3BlackHole4_1') then
                            local dir = MG.SetHeading2Pi(fromDir)
                            local bigKfk = getLiveEntity(Data().Kefka and Data().Kefka.id, 'P3Line', 'kefka_guide')
                            if bigKfk == nil then
                                return
                            end
                            local finalDir = dir - math.pi / 2
                            local bigKfkFront = MG.SetHeading2Pi(bigKfk.pos.h)
                            local bigKfkBack = MG.SetHeading2Pi(bigKfk.pos.h + math.pi)
                            local dis = 3.5
                            if MG.IsSame(bigKfkBack, dir) or MG.IsSame(bigKfkFront, dir) then
                                dis = 9
                            end
                            guideData[curJob] = TensorCore.getPosInDirection(curSourceObj.pos, finalDir, dis)
                        else
                            if isDouble then
                                table.insert(doubleLinePos, curSourceObj.pos)
                                doubleJob = curJob
                            else
                                --已经接到了线，那么指路去引导位置
                                --if data.guideData[curState][i] == nil then
                                local curHeading = fromDir - math.pi * 3 / 4
                                local finalGuidePos = TensorCore.getPosInDirection(curSourceObj.pos, curHeading, 14.5)
                                data.guideData[curState][i] = finalGuidePos
                                -- end
                                guideData[curJob] = data.guideData[curState][i]
                            end
                        end
                    else
                        local needFix = false
                        --修正
                        for _, stateName in pairs(needFixState) do
                            if DM.InState(stateName) then
                                needFix = true
                                break
                            end
                        end
                        local focusPlayer
                        if needFix then
                            local targetMark = catchMarkMap[curMark]
                            if targetMark == nil then
                                focusPlayer = curTarget
                            else
                                if targetMark == curTarget.marker then
                                    focusPlayer = curTarget
                                else
                                    local targetJob = Data().BlackHolds.MarkedPlayers[targetMark]
                                    local targetMember = targetJob and MG.Party[targetJob] or nil
                                    focusPlayer = getLiveEntity(targetMember and targetMember.id,
                                            'P3Line', 'focus_' .. tostring(targetJob))
                                end
                            end
                        else
                            focusPlayer = curTarget
                        end
                        if focusPlayer == nil or focusPlayer.pos == nil then
                            return
                        end
                        if takeLineData[curJob] == nil then
                            takeLineData[curJob] = {}
                        end
                        table.insert(takeLineData[curJob], { posObj = curSourceObj.pos, posPlayer = focusPlayer.pos, disObj = 3, disPlayer = 2 })
                    end
                end
            end
        end
        --开始执行绘制：
        if isDouble then
            if table.size(doubleLinePos) > 1 and doubleJob ~= nil then
                local doubleData = {}
                local mid = MG.GetMidPos(doubleLinePos[1], doubleLinePos[2])
                if TensorCore.getDistance2d(DM.Center, mid) < 2 then
                    --倒霉孩子 打场中了
                    local bigKfk = getLiveEntity(Data().Kefka and Data().Kefka.id,
                            'P3Line', 'double_kefka')
                    local doubleMember = MG.Party[doubleJob]
                    local curPlayer = getLiveEntity(doubleMember and doubleMember.id,
                            'P3Line', 'double_player_' .. tostring(doubleJob))
                    if bigKfk == nil or curPlayer == nil then
                        return
                    end
                    local dir1 = bigKfk.pos.h + math.pi / 2
                    local dir2 = bigKfk.pos.h - math.pi / 2
                    local pos1 = TensorCore.getPosInDirection(DM.Center, dir1, 12)
                    local pos2 = TensorCore.getPosInDirection(DM.Center, dir2, 12)
                    local dis1 = TensorCore.getDistance2d(curPlayer.pos, pos1)
                    local dis2 = TensorCore.getDistance2d(curPlayer.pos, pos2)
                    --根据当前位置，判断去左还是右边
                    if dis1 < dis2 then
                        doubleData[doubleJob] = pos1
                    else
                        doubleData[doubleJob] = pos2
                    end
                else
                    doubleData[doubleJob] = mid
                end
                MG.FrameMultiD(doubleData)
            end
        elseif table.size(guideData) > 0 then
            MG.FrameMultiD(guideData)
        end
        if table.size(takeLineData) > 0 then
            MG.MultiTakeLine(takeLineData)
        end
    end
end

local drawTowerHeading = function()
    if not Cfg().draw
            or DM.BeLowState('P3BlackHole4_2')
            or DM.OverState('P3TowerEnd', true)
    then
        return
    end
    local kfk = getLiveEntity(Data().Kefka and Data().Kefka.id, 'P3Tower', 'heading_kefka')
    if kfk ~= nil then
        local heading
        if Cfg().towerHeading == 1 then
            heading = kfk.pos.h + math.pi
        else
            heading = kfk.pos.h
        end
        local startPos = TensorCore.getPosInDirection(kfk.pos, heading + math.pi, 20)
        MG.GetFrameDrawer(frameDrawers, 'drawTowerHeading.1', 1, 1, 1, 1, 1):addArrow(startPos.x, 0, startPos.z, heading, 39.5, 0.05, 0.5, 0.5, true)
        MG.GetFrameDrawer(frameDrawers, 'drawTowerHeading.2', 1, 1, 1, 1, 1):addArrow(startPos.x, 0, startPos.z, heading, 20, 0.05, 0.5, 0.5, true)
        -- 描边塔轮廓
        local curDir = kfk.pos.h
        local leftPos = TensorCore.getPosInDirection(DM.Center, curDir - math.pi / 2, 10)
        local rightPos = TensorCore.getPosInDirection(DM.Center, curDir + math.pi / 2, 10)
        local out = 5.05
        local inner
        if ArgusDrawsPlus ~= nil and ArgusDrawsPlus.getEnabled() then
            inner = out - 0.12
        else
            inner = out - 0.05
        end
        local drawer = MG.GetFrameDrawer(frameDrawers, 'drawTowerHeading.3', 1, 0, 0, 1, 0, 0)
        drawer:setRenderFlags(MG.Config.Main.DrawerType)
        drawer:addDonut(leftPos.x, MG.drawerY, leftPos.z, inner, out)
        drawer:addDonut(rightPos.x, MG.drawerY, rightPos.z, inner, out)
    end
end

local drawTowerGather = function()
    if not Cfg().draw
            or DM.BeLowState('P3BlackHole4_2')
            or DM.OverState('P3TowerEnd')
            or (Data().TakeTower.gatherProcess ~= 1 and Data().TakeTower.gatherProcess ~= 2)

    then
        return
    end

    -- 调整颜色到黄色
    local drawer = DM.yellowDrawer
    if Data().TakeTower.GuideTypes ~= nil then
        local curGuideType = Data().TakeTower.GuideTypes[MG.SelfPos]
        if curGuideType ~= nil then
            -- 如果自己组分摊，那么颜色应该为绿色
            if curGuideType == takeTowerType.Mid then
                drawer = DM.greenDrawer
            end
        end
    end

    if Data().TakeTower.gatherProcess == 1 and Data().TakeTower.firstEntity ~= nil then
        local entity = getLiveEntity(Data().TakeTower.firstEntity, 'P3TowerGather', 'first')
        if entity ~= nil then
            drawer:addCircle(entity.pos.x, MG.drawerY, entity.pos.z, 6)
        end
    end
    if Data().TakeTower.gatherProcess == 2 and Data().TakeTower.secondEntity ~= nil then
        local entity = getLiveEntity(Data().TakeTower.secondEntity, 'P3TowerGather', 'second')
        if entity ~= nil then
            drawer:addCircle(entity.pos.x, MG.drawerY, entity.pos.z, 6)
        end
    end
end

local autoTargetEx = function()
    if Data().ExDeath == nil or not Cfg().autoTargetEx then
        return
    end
    local player = currentPlayer()
    local buff = TensorCore.getBuff(player.id, 1602) --背对buff
    buff = buff or TensorCore.getBuff(player.id, 1603) --正对buff 无需获取
    if buff == nil or buff.duration > 10 then
        return
    end
    local curTarget = TensorCore.mGetTarget()
    if curTarget == nil or curTarget.id ~= Data().ExDeath.id then
        Player:SetTarget(Data().ExDeath.id)
    end
end

--------------------------------------------- event function ---------------------------------------------
--- 初始化
--- @param dm DancingMad
--- @param m MuAiGuide
Dmu_P3.Init = function(dm, m)
    frameDrawers = {}
    DM = dm
    MG = m
    local holes = Data() and Data().BlackHolds
    if holes and not holes.seen then
        holes.seen, holes.closed, holes.Object, holes.wave, holes.temp = {}, {}, {}, 0, nil
        holes.sourceObject, holes.guideData = {}, {}
    end
    catchMarkMap = {
        [MG.HeadMark.Bind1] = MG.HeadMark.Attack1,
        [MG.HeadMark.Bind2] = MG.HeadMark.Attack2,
        [MG.HeadMark.Stop1] = MG.HeadMark.Bind1,
        [MG.HeadMark.Stop2] = MG.HeadMark.Bind2,
    }
end

Dmu_P3.OnEntityChannel = function(entityID, spellID, _)
    if spellID == 49890 or spellID == 49891 then
        --决战
        local boss = TensorCore.mGetEntity(entityID) or { id = entityID }
        if spellID == 49890 then
            Data().Chaos = boss
        else
            Data().ExDeath = boss
        end
        if DM.OverState('P3UltimaBlaster', true) then
            DM.ClearMarks()
        end
    elseif spellID == 47869 or spellID == 47870 then
        --经度聚爆 纬度聚爆
        Data().Implosion.Timer = Now()
        Data().Implosion.OnDraw = true
        Data().Implosion.skillId = spellID
    elseif spellID == 47891 then
        -- 真空波
        Data().WacuumWave.Timer = Now()
        Data().WacuumWave.Start = true
        -- 开始检查自动背对
        Data().LockFace.onDoing = true
    elseif spellID == 47890 then
        -- 暴雷，大钢铁
        if DM.InState('P3ElementsStart') then
            Data().Elements.bigCircleTimer = Now()
            Data().Elements.exCasting = true
        end
    elseif spellID == 47881 then
        --死刑暴雷
        Data().ThunderIII.Timer = Now()
        Data().ThunderIII.Start = true
    elseif spellID == 47872 then
        -- 本影暴碎
        Data().UmbraSmash.Start = true
        Data().UmbraSmash.Timer = Now()
    elseif spellID == 50545 or spellID == 50546 then
        --地震，2运开始
        if DM.BeLowState('P3BlackHoleStart') then
            DM.ChangeState('P3BlackHoleStart')
        end
    elseif spellID == 47847 or spellID == 47846 then
        -- 响亮亮耳光----打右--------------打左
        Data().SlapHappy.OnDraw = true
        Data().SlapHappy.Timer = Now()
        Data().SlapHappy.CasterId = entityID
        Data().SlapHappy.SkillId = spellID
        if Data().Kefka == nil then
            Data().Kefka = TensorCore.mGetEntity(entityID)
        end
    elseif spellID == 47854 then
        -- 本色出演的我
        Data().LookUponMe.OnDraw = true
        Data().LookUponMe.Timer = Now()
        Data().LookUponMe.CasterId = entityID
    elseif spellID == 47873 then
        Data().DamningEdict.OnDraw = true
        Data().DamningEdict.Timer = Now()
    elseif spellID == 47889 then
        if DM.OverState('P3TowerEnd', true) then
            if Cfg().moveEffect == 1 then
                if AnyoneCore ~= nil then
                    AnyoneCore.addTimedWorldTextOnEnt(
                            6000,
                            'Move',
                            TensorCore.mGetPlayer().id,
                            GUI:ColorConvertFloat4ToU32(1, 1, 1, 1),
                            true, 1.5, 2.5
                    )
                end
            else
                Argus.addPlayerMarker(225)
            end
        end
    end
end

Dmu_P3.OnEntityCast = function(entityID, spellID, castPos)
    if spellID == 47858 then
        --深层痛楚
        if DM.BeLowState('P3ElementsStart') then
            DM.ChangeState('P3ElementsStart')
        end
    elseif spellID == 47843 then
        local obj = TensorCore.mGetEntity(entityID)
        for _, line in pairs(Data().UltimaBlaster.Lines) do
            if line.id == entityID then
                return
            end
        end
        if obj == nil then
            obj = { id = entityID }
            MG.LogOnce('P3UltimaBlaster', 'pending_line_' .. tostring(entityID),
                    '终极双线实体尚未可用，已保留ID等待后续帧')
        end
        table.insert(Data().UltimaBlaster.Lines, obj)
    elseif spellID == 47868 then
        Data().BlackHolds.CastCnt = Data().BlackHolds.CastCnt + 1
        if Data().BlackHolds.CastCnt == 1 then
            DM.ChangeState('P3BlackHole1_1')
        elseif Data().BlackHolds.CastCnt == 3 then
            DM.ChangeState('P3BlackHole1_2')
        elseif Data().BlackHolds.CastCnt == 6 then
            DM.ChangeState('P3BlackHole2_1')
        elseif Data().BlackHolds.CastCnt == 9 then
            DM.ChangeState('P3BlackHole2_2')
        elseif Data().BlackHolds.CastCnt == 12 then
            DM.ChangeState('P3BlackHole2_3')
        elseif Data().BlackHolds.CastCnt == 15 then
            DM.ChangeState('P3BlackHole3_1')
        elseif Data().BlackHolds.CastCnt == 18 then
            DM.ChangeState('P3BlackHole3_2')
        elseif Data().BlackHolds.CastCnt == 21 then
            DM.ChangeState('P3BlackHole3_3')
        elseif Data().BlackHolds.CastCnt == 23 then
            DM.ChangeState('P3BlackHole4_1')
        elseif Data().BlackHolds.CastCnt == 24 then
            DM.ChangeState('P3BlackHole4_2')
        end
        --local timer = Data().BlackHolds.JumpTimer
        --if timer == 0 or TimeSince(timer) > 2000 then
        --    -- 只要触发激光射击，且距离前次被射击超过2秒
        --    -- 进入到下一个阶段
        --    Data().BlackHolds.JumpTimer = Now()
        --    DM.GoNextSate()
        --end
    elseif spellID == 47875 then
        -- 踩塔+分摊 中分摊判定
        local boomIndex = (Data().TakeTower.boomCount or 0) + 1
        if boomIndex > 2 then
            return
        end
        local takeTower = Data().TakeTower
        if boomIndex == 1
                and type(takeTower.GuideTypes) == 'table'
                and type(takeTower.Types) == 'table' then
            --第一次分摊，立刻修改分摊人的指路类型
            for job, _ in pairs(takeTower.GuideTypes) do
                if takeTower.isDps1st then
                    if MG.IndexOf(MG.JobPosName, job) > 4 then
                        if takeTower.Types[job] == takeTowerType.Left then
                            takeTower.GuideTypes[job] = takeTowerType.LeftNear
                        elseif takeTower.Types[job] == takeTowerType.Right then
                            takeTower.GuideTypes[job] = takeTowerType.RightNear
                        end
                    end
                else
                    if MG.IndexOf(MG.JobPosName, job) <= 4 then
                        if takeTower.Types[job] == takeTowerType.Left then
                            takeTower.GuideTypes[job] = takeTowerType.LeftNear
                        elseif takeTower.Types[job] == takeTowerType.Right then
                            takeTower.GuideTypes[job] = takeTowerType.RightNear
                        end
                    end
                end
            end
        end
        takeTower.boomCount = boomIndex
        local targetID
        if boomIndex == 1 then
            targetID = takeTower.firstEntity
            Data().TakeTower.gatherProcess = 0
        else
            targetID = takeTower.secondEntity
            Data().TakeTower.gatherProcess = 0
        end
        local target = targetID ~= nil and TensorCore.mGetEntity(targetID) or nil
        if target == nil or target.pos == nil then
            MG.LogOnce('P3Tower', 'missing_boom_target_' .. tostring(boomIndex),
                    '顶起AOE位置快照失败：结算时目标实体不可用', {
                        index = boomIndex,
                        entityID = targetID,
                    })
            return
        end
        takeTower.boomPos = takeTower.boomPos or {}
        takeTower.boomPos[boomIndex] = {
            x = target.pos.x,
            y = target.pos.y or 0,
            z = target.pos.z,
        }
        MG.Log('P3Tower', '顶起AOE位置快照', {
            index = boomIndex,
            entityID = targetID,
            x = target.pos.x,
            z = target.pos.z,
        })
    elseif spellID == 47856 then
        --跺脚判定
        Data().TakeTower.stampCnt = Data().TakeTower.stampCnt + 1
        if Data().TakeTower.stampCnt < 3 then
            local curStamp = Data().TakeTower.stampData[entityID]
            if curStamp ~= nil then
                for job, guideType in pairs(Data().TakeTower.GuideTypes) do
                    if guideType == curStamp then
                        if Data().TakeTower.isDps1st then
                            if MG.IndexOf(MG.JobPosName, job) <= 4 then
                                Data().TakeTower.GuideTypes[job] = takeTowerType.Mid
                            end
                        else
                            if MG.IndexOf(MG.JobPosName, job) > 4 then
                                Data().TakeTower.GuideTypes[job] = takeTowerType.Mid
                            end
                        end
                    end
                end
                if curStamp == takeTowerType.Left then
                    for job, guideType in pairs(Data().TakeTower.GuideTypes) do
                        if guideType == takeTowerType.LeftNear then
                            Data().TakeTower.GuideTypes[job] = takeTowerType.Left
                        end
                    end
                end
                if curStamp == takeTowerType.Right then
                    for job, guideType in pairs(Data().TakeTower.GuideTypes) do
                        if guideType == takeTowerType.RightNear then
                            Data().TakeTower.GuideTypes[job] = takeTowerType.Right
                        end
                    end
                end
            else
                MG.Log('Stamp', '当前跺脚踩踏位置计算失败: stampCnt = ' .. Data().TakeTower.stampCnt)
            end
        end
        if Data().TakeTower.stampCnt == 4 then
            DM.ChangeState('P3TowerEnd')
        end
    elseif spellID == 47878 then
        -- 分摊位置炸圈
        DM.ChangeState('P3End')
    end
end

Dmu_P3.OnAOECreate = function(aoeInfo)
    if aoeInfo.aoeID == 47885 then
        table.insert(Data().TakeTower.aoeCache, aoeInfo)
        local aoeCnt = table.size(Data().TakeTower.aoeCache)
        if 0 < aoeCnt and aoeCnt <= 8 then
            if DM.BeLowState('P3AoePut1') then
                DM.ChangeState('P3AoePut1')
            end
        elseif aoeCnt > 8 then
            if DM.BeLowState('P3AoePut2') then
                DM.ChangeState('P3AoePut2')
            end
        end
        -- 绘制地面放置AOE描边
        if Cfg().draw then
            local inner
            local out = aoeInfo.aoeLength
            inner = out - 0.05
            local drawer = MG.CreateDrawer(1, 0, 0, 1, 0, 0)
            drawer:setRenderFlags(MG.Config.Main.DrawerType)
            drawer:addTimedDonut(1000 * aoeInfo.duration, aoeInfo.x, MG.drawerY, aoeInfo.z, inner, out, 0, true)
        end
    elseif aoeInfo.aoeID == 47856 then
        -- 计算跺脚顺序，AOE先出，后Cast
        if Data().TakeTower.stampData == nil then
            Data().TakeTower.stampData = {}
        end
        local curPos = { x = aoeInfo.x, y = aoeInfo.y, z = aoeInfo.z }
        local disLeft = TensorCore.getDistance2d(curPos, Data().TakeTower.Left)
        local disRight = TensorCore.getDistance2d(curPos, Data().TakeTower.Right)
        if disLeft < disRight then
            Data().TakeTower.stampData[aoeInfo.entityID] = takeTowerType.Left
        else
            Data().TakeTower.stampData[aoeInfo.entityID] = takeTowerType.Right
        end
    end
end

local prepareTakeTowerGuides = function()
    local takeTower = Data().TakeTower
    if takeTower.isDps1st ~= nil or takeTower.firstEntity == nil then
        return
    end
    local kefka = getLiveEntity(Data().Kefka and Data().Kefka.id, 'P3Tower', 'kefka')
    if kefka == nil then
        return
    end
    local markJob
    for job, member in pairs(MG.Party) do
        if takeTower.firstEntity == member.id then
            markJob = job
            break
        end
    end
    if markJob == nil then
        MG.LogOnce('P3Tower', 'first_target_not_in_party',
                '踩塔指路等待：第一个分摊目标不在小队快照中', {
                    entityID = takeTower.firstEntity,
                })
        return
    end

    local curDir = kefka.pos.h
    if takeTower.Left == nil or takeTower.Right == nil then
        takeTower.Left = TensorCore.getPosInDirection(DM.Center, curDir - math.pi / 2, 10)
        takeTower.Right = TensorCore.getPosInDirection(DM.Center, curDir + math.pi / 2, 10)
        takeTower.LeftNear = TensorCore.getPosInDirection(DM.Center, curDir - math.pi / 2, 10)
        takeTower.RightNear = TensorCore.getPosInDirection(DM.Center, curDir + math.pi / 2, 10)
    end
    takeTower.isDps1st = MG.IndexOf(MG.JobPosName, markJob) > 4

    -- 计算场基左右和面背方案对应的踩塔类型。
    if Cfg().towerHeading == 1 then
        if Cfg().towerGround == 1 then
            takeTower.Types = {
                MT = takeTowerType.Right, ST = takeTowerType.Left, H1 = takeTowerType.Right, H2 = takeTowerType.Left,
                D1 = takeTowerType.Left, D3 = takeTowerType.Left, D2 = takeTowerType.Right, D4 = takeTowerType.Right,
            }
        else
            takeTower.Types = {
                MT = takeTowerType.Left, ST = takeTowerType.Right, H1 = takeTowerType.Left, H2 = takeTowerType.Right,
                D1 = takeTowerType.Left, D3 = takeTowerType.Left, D2 = takeTowerType.Right, D4 = takeTowerType.Right,
            }
        end
    elseif Cfg().towerGround == 1 then
        takeTower.Types = {
            MT = takeTowerType.Left, ST = takeTowerType.Right, H1 = takeTowerType.Left, H2 = takeTowerType.Right,
            D1 = takeTowerType.Right, D3 = takeTowerType.Right, D2 = takeTowerType.Left, D4 = takeTowerType.Left,
        }
    else
        takeTower.Types = {
            MT = takeTowerType.Right, ST = takeTowerType.Left, H1 = takeTowerType.Right, H2 = takeTowerType.Left,
            D1 = takeTowerType.Right, D3 = takeTowerType.Right, D2 = takeTowerType.Left, D4 = takeTowerType.Left,
        }
    end

    takeTower.GuideTypes = {}
    for job, takeType in pairs(takeTower.Types) do
        local isSupport = MG.IndexOf(MG.JobPosName, job) <= 4
        if isSupport == takeTower.isDps1st then
            takeTower.GuideTypes[job] = takeType
        else
            takeTower.GuideTypes[job] = takeTowerType.Mid
        end
    end
end

Dmu_P3.OnMarkerAdd = function(entityID, markerID)
    if markIndex[markerID] ~= nil then
        for job, member in pairs(MG.Party) do
            if member.id == entityID then
                Data().UltimaBlaster.Markers[job] = markerID
                break
            end
        end
        if Data().UltimaBlaster.StartTimer == 0 then
            Data().UltimaBlaster.StartTimer = Now()
        end
    end
    if markerID == 161 and DM.OverState('P3BlackHole4_2', true) then
        if Data().TakeTower.firstEntity == nil then
            Data().TakeTower.firstEntity = entityID
            Data().TakeTower.gatherProcess = 1
        else
            Data().TakeTower.secondEntity = entityID
            Data().TakeTower.gatherProcess = 2
        end
        prepareTakeTowerGuides()
    end
end

-- 由上一轮激光的结算阶段区分轮次，即使漏掉整轮也不会错用下一轮实体。
local blackHoleWave = {
    P3BlackHoleStart = 1, P3BlackHole1_2 = 2,
    P3BlackHole2_3 = 3, P3BlackHole3_3 = 4,
}

Dmu_P3.OnEntityAdd = function(entityID, _, contentID)
    if contentID ~= 8343 or type(entityID) ~= 'number' or entityID <= 0 then return end
    local data = Data().BlackHolds
    if data.seen[entityID] then return end
    data.seen[entityID] = true
    local wave = blackHoleWave[DM.StateNames[MG.DancingMad.CurrentState]]
    if not wave or data.closed[wave] then return end
    local batch = data.pending
    if not batch or batch.wave ~= wave then
        batch = { wave = wave, start = Now(), ids = {}, count = 0 }
        data.pending = batch
    end
    batch.ids[entityID] = true
    batch.count = batch.count + 1
end

local function resolveBlackHoles()
    local data = Data().BlackHolds
    local batch = data.pending
    if not batch then return end
    local wave = batch.wave
    if TimeSince(batch.start) > 1500 or batch.count > 11
            or blackHoleWave[DM.StateNames[MG.DancingMad.CurrentState]] ~= wave then
        data.pending, data.closed[wave] = nil, true
        MG.LogOnce('P3BlackHole', 'incomplete_' .. wave, '本轮黑洞未能确认，已清除待解析实体',
                { wave = wave, events = batch.count })
    elseif batch.count == 11 then
        local frame = currentBlackHoles(batch.ids)
        if frame.count ~= 11 then return end
        data.pending, data.closed[wave] = nil, true
        data.wave, data.Object[wave] = wave, batch.ids
        MG.Info('第' .. wave .. '轮黑洞')
        DM.ChangeState('P3BlackHoleAppear' .. wave)
        return frame
    end
end

Dmu_P3.Update = function()
    local blackHoles = resolveBlackHoles()
    getBoss()
    lockFaceCheck()
    loadMarkPlayer()
    drawThunderIII()
    drawSlapHappy()
    drawLookUponMe()
    drawDamningEdict()
    blackHoles = drawBlackHole(blackHoles)
    drawImplosion()
    drawTowerHeading()
    drawTowerGather()
    autoTargetEx()
    prepareTakeTowerGuides()
    if Data().Elements.bigCircleTimer > 0 then
        if TimeSince(Data().Elements.bigCircleTimer) < 8500 then
            local boss = getLiveEntity(Data().ExDeath and Data().ExDeath.id, 'P3Elements', 'big_circle_boss')
            if boss ~= nil then
                DM.purpleDrawer:addCircle(boss.pos.x, MG.drawerY, boss.pos.z, 15)
            end
        else
            Data().Elements.bigCircleTimer = 0
        end
    end
    -- 第一波buff判定前
    local elementBuffReads
    if DM.InState('P3ElementsStart') then
        elementBuffReads = {}
        local short = Data().Elements.ShortBuff
        if short > 0 and not anyHasElementBuff(elementBuffReads, short) then
            DM.ChangeState('P3ElementsBuff1')
        end
        readElementObjects(Data().Elements)
        if Data().Elements.Fire ~= nil
                and Data().Elements.Water ~= nil
                and Data().Elements.Wind ~= nil
        then
            if Data().Elements.Guide1 == nil
                    or Data().Elements.Guide2 == nil
                    or table.size(Data().Elements.Guide1) < 8
                    or table.size(Data().Elements.Guide2) < 8
            then
                Data().Elements.Guide1 = {}
                Data().Elements.Guide2 = {}
                local dir = TensorCore.getHeadingToTarget(DM.Center, Data().Elements.Fire.pos)
                Data().Elements.exPull = TensorCore.getPosInDirection(DM.Center, dir + math.pi, 19)
                Data().Elements.chaosPull = TensorCore.getPosInDirection(DM.Center, dir, 19)
                Data().Elements.gather = TensorCore.getPosInDirection(DM.Center, dir, 17)
                local dis1 = TensorCore.getPosInDirection(DM.Center, dir + math.pi / 4, 10)
                local dis2 = TensorCore.getPosInDirection(DM.Center, dir - math.pi / 4, 10)
                --判定时候站位
                Data().Elements.FireBuff = {}
                for job, ent in pairs(MG.Party) do
                    local fireBuff = getElementBuff(elementBuffReads, ent.id, 1600)
                    if fireBuff ~= nil then
                        if Data().Elements.LongBuff == 0 or Data().Elements.ShortBuff == 0 then
                            if fireBuff.duration > 30 then
                                Data().Elements.LongBuff = 1600
                                Data().Elements.ShortBuff = 1601
                            else
                                Data().Elements.LongBuff = 1601
                                Data().Elements.ShortBuff = 1600
                            end
                        end
                        table.insert(Data().Elements.FireBuff, job)
                    else
                        Data().Elements.Guide2[job] = Data().Elements.gather
                    end
                end
                table.sort(Data().Elements.FireBuff, function(a, b)
                    return MG.IndexOf(Cfg().fireBuffOrder, a) < MG.IndexOf(Cfg().fireBuffOrder, b)
                end)
                Data().Elements.Guide2[Data().Elements.FireBuff[1]] = dis1
                Data().Elements.Guide2[Data().Elements.FireBuff[2]] = dis2
                -- 这里将最终指路进行拷贝，修改MT ST的初始位置
                Data().Elements.Guide1 = table.deepcopy(Data().Elements.Guide2)
                if TensorCore.hasBuff(MG.Party.MT.id, 4194) then
                    Data().Elements.Guide1.ST = Data().Elements.chaosPull
                    Data().Elements.Guide1.MT = Data().Elements.exPull
                else
                    Data().Elements.Guide1.ST = Data().Elements.exPull
                    Data().Elements.Guide1.MT = Data().Elements.chaosPull
                end
            else
                if Cfg().guide then
                    -- 这里以exDeath读条为分界
                    if Data().Elements.exCasting then
                        MG.FrameMultiD(Data().Elements.Guide2)
                    else
                        MG.FrameMultiD(Data().Elements.Guide1)
                    end
                end
            end
        end
    end

    -- 画水火判定
    if DM.OverState('P3ElementsStart', true)
            and DM.BeLowState('P3ElementsBuff2', true)
            and not Data().Elements.Buff2End then
        if Data().Elements.ShortBuff > 0 and Data().Elements.LongBuff > 0 then
            elementBuffReads = elementBuffReads or {}
            if Data().Elements.Buff1End then
                drawFireWater(Data().Elements.LongBuff, elementBuffReads)
            else
                drawFireWater(Data().Elements.ShortBuff, elementBuffReads)
            end
        end
    end

    -- 第一波BUFF判定后
    if DM.InState('P3ElementsBuff1') then
        elementBuffReads = elementBuffReads or {}
        local long = Data().Elements.LongBuff
        if long > 0 and not anyHasElementBuff(elementBuffReads, long) then
            DM.ChangeState('P3ElementsBuff2')
        end
    end
    -- 第二波buff判定后，检测风buff情况，以player为参考
    if DM.InState('P3ElementsBuff2') then
        if MG.IsAnyMemberHasBuff(1052) then
            DM.ChangeState('P3UltimaBlaster')
        end
        --绘制超级跳范围
        if Cfg().draw then
            if not Data().UmbraSmash.Start or TimeSince(Data().UmbraSmash.Timer) < 30 then
                local farest = getFarestFromChaos()
                if farest ~= nil then
                    if Data().UmbraSmash.LeadPlayer == nil then
                        Data().UmbraSmash.LeadPlayer = farest
                    end
                    MG.GetFrameDrawer(frameDrawers, 'Dmu_P3.Update.1', 1, 0, 0, 0.3, 2, 10)
                      :addCircle(farest.pos.x, MG.drawerY, farest.pos.z, 19)
                end
            else
                if TimeSince(Data().UmbraSmash.Timer) < umbraSmashDrawDuration then
                    if Data().UmbraSmash.drawPos == nil then
                        local farest = getFarestFromChaos()
                        if farest ~= nil then
                            Data().UmbraSmash.drawPos = farest.pos
                        end
                    end
                    local pos = Data().UmbraSmash.drawPos
                    if pos ~= nil then
                        MG.GetFrameDrawer(frameDrawers, 'Dmu_P3.Update.2', 1, 0, 0, 0.3, 2, 10)
                          :addCircle(pos.x, MG.drawerY, pos.z, 19)
                    end
                end
            end
        end
        --指路超级跳引导
        if not Data().UmbraSmash.LeadEnd then
            if Data().UmbraSmash.Start
                    and Data().UmbraSmash.Timer ~= 0
                    and TimeSince(Data().UmbraSmash.Timer) > 300 then
                Data().UmbraSmash.LeadEnd = true
            elseif Cfg().guide then
                if Cfg().superJump == 1 and MG.SelfPos == 'D3'
                        or Cfg().superJump == 2 and MG.SelfPos == 'D4'
                then
                    MG.FrameDirect(Data().Elements.exPull.x, Data().Elements.exPull.z)
                end
            end
        end
        -- 本阶段绘图，超级跳 击退，风圈
        if Data().WacuumWave.Start and Data().WacuumWave.Timer ~= 0 then
            -- 画击退箭头
            local timeSince = TimeSince(Data().WacuumWave.Timer)
            if timeSince < 7700 then
                local player = currentPlayer()
                local curEx = getLiveEntity(Data().ExDeath and Data().ExDeath.id, 'P3VacuumWave', 'exdeath')
                if player == nil or player.pos == nil or curEx == nil then
                    return
                end
                if Data().WacuumWave.BeforeKick == nil or Data().WacuumWave.AfterKick == nil then
                    Data().WacuumWave.BeforeKick = {}
                    Data().WacuumWave.AfterKick = {}
                    local dirTable
                    if Cfg().kickType == 1 then
                        -- THHT
                        dirTable = { MT = -math.pi * 3 / 8, H1 = -math.pi / 8, H2 = math.pi / 8, ST = math.pi * 3 / 8,
                                     D3 = -math.pi * 3 / 8, D1 = -math.pi / 8, D2 = math.pi / 8, D4 = math.pi * 3 / 8 }
                    elseif Cfg().kickType == 2 then
                        -- HTH
                        dirTable = { H1 = -math.pi / 4, MT = 0, ST = 0, H2 = math.pi / 4,
                                     D3 = -math.pi / 4, D1 = 0, D2 = 0, D4 = math.pi / 4, }
                    elseif Cfg().kickType == 3 then
                        dirTable = { H1 = 0, MT = 0, ST = 0, H2 = 0,
                                     D3 = 0, D1 = 0, D2 = 0, D4 = 0 }
                    end
                    local exDeath = curEx
                    if exDeath then
                        local dir = TensorCore.getHeadingToTarget(exDeath.pos, DM.Center)
                        for job, v in pairs(MG.Party) do
                            local curDir = dir + dirTable[job]
                            Data().WacuumWave.BeforeKick[job] = TensorCore.getPosInDirection(exDeath.pos, curDir, 4)
                            -- 这个做特特殊处理
                            if Cfg().kickType == 3 then
                                Data().WacuumWave.AfterKick[job] = TensorCore.getPosInDirection(exDeath.pos, curDir, 15)
                            elseif Cfg().kickType == 2 then
                                if job == 'ST' or job == 'D2' then
                                    Data().WacuumWave.AfterKick[job] = TensorCore.getPosInDirection(exDeath.pos, curDir, 15)
                                elseif job == 'MT' or job == 'D1' then
                                    Data().WacuumWave.AfterKick[job] = TensorCore.getPosInDirection(exDeath.pos, curDir, 5)
                                else
                                    Data().WacuumWave.AfterKick[job] = TensorCore.getPosInDirection(exDeath.pos, curDir, 12)
                                end
                            else
                                Data().WacuumWave.AfterKick[job] = TensorCore.getPosInDirection(exDeath.pos, curDir, 12)
                            end
                        end
                    end
                end
                if Cfg().draw and timeSince > 4000 then
                    DM.greenDrawer:addArrow(
                            player.pos.x, MG.drawerY, player.pos.z,
                            TensorCore.getHeadingToTarget(curEx.pos, player.pos),
                            9.6, 0.2, 0.4, 0.2, true
                    )
                end
                if Cfg().guide and table.size(Data().WacuumWave.BeforeKick) > 0 then
                    MG.FrameMultiD(Data().WacuumWave.BeforeKick)
                end
            elseif timeSince < 12700 then
                if Cfg().draw then
                    local drawer = MG.GetFrameDrawer(frameDrawers, 'Dmu_P3.Update.3', 0.1, 0.5, 0, 0.1, 2, 0.1)
                    MG.OnCurrentPartyDo(function(job, member)
                        drawer:addCircle(member.pos.x, MG.drawerY, member.pos.z, 6)
                    end)
                end
                if table.size(Data().WacuumWave.AfterKick) > 0 then
                    MG.FrameMultiD(Data().WacuumWave.AfterKick)
                end
            end
        end
    end

    if DM.InState('P3UltimaBlaster') then
        if Data().UltimaBlaster.StartTimer ~= 0 and TimeSince(Data().UltimaBlaster.StartTimer) > 14000 then
            DM.ChangeState('P3BlackHolePre')
        end
        if Data().UltimaBlaster.GuideData == nil or table.size(Data().UltimaBlaster.GuideData) < 8 then
            if table.size(Data().UltimaBlaster.Lines) >= 2 and table.size(Data().UltimaBlaster.Markers) > 0 then
                local line = Data().UltimaBlaster.Lines
                local firstLine = getLiveEntity(line[1].id, 'P3UltimaBlaster', 'line_1')
                local secondLine = getLiveEntity(line[2].id, 'P3UltimaBlaster', 'line_2')
                if firstLine ~= nil and secondLine ~= nil then
                    line[1] = firstLine
                    line[2] = secondLine
                    Data().UltimaBlaster.GuideData = {}
                    Data().UltimaBlaster.DrawData = {}
                    local dir = TensorCore.getHeadingToTarget(DM.Center, line[1].pos)
                    if MG.GetClock(line[1].pos, line[2].pos) then
                        for i = 1, 8 do
                            local curDir = dir + (i - 1) * math.pi / 4
                            local curPos = TensorCore.getPosInDirection(DM.Center, curDir, 20)
                            local aimPos = TensorCore.getPosInDirection(DM.Center, curDir + math.pi + math.pi / 8, 19)
                            Data().UltimaBlaster.DrawData[i] = { from = curPos, target = aimPos }
                        end
                    else
                        for i = 1, 8 do
                            local curDir = dir - (i - 1) * math.pi / 4
                            local curPos = TensorCore.getPosInDirection(DM.Center, curDir, 20)
                            local aimPos = TensorCore.getPosInDirection(DM.Center, curDir + math.pi - math.pi / 8, 19)
                            Data().UltimaBlaster.DrawData[i] = { from = curPos, target = aimPos }
                        end
                    end
                    for job, _ in pairs(MG.Party) do
                        local curMark = Data().UltimaBlaster.Markers[job]
                        if curMark ~= nil then
                            local curIndex = markIndex[curMark]
                            local drawData = Data().UltimaBlaster.DrawData[curIndex]
                            if drawData ~= nil then
                                Data().UltimaBlaster.GuideData[job] = drawData.target
                            end
                        end
                    end
                end
            end
        end
        if Cfg().draw and type(Data().UltimaBlaster.DrawData) == 'table' then
            for job, member in pairs(MG.Party) do
                local curMark = Data().UltimaBlaster.Markers[job]
                local curIndex = markIndex[curMark]
                local curDrawData = Data().UltimaBlaster.DrawData[curIndex]
                if curDrawData ~= nil then
                    local curMember = currentEntity(member.id)
                    if curMember ~= nil and curMember.pos ~= nil then
                        local dir = TensorCore.getHeadingToTarget(curDrawData.from, curMember.pos)
                        MG.GetFrameDrawer(frameDrawers, 'Dmu_P3.Update.4', 0, 0.5, 1, 0.3, 2, 1.5)
                          :addRect(curDrawData.from.x, MG.drawerY, curDrawData.from.z, 40, 10, dir)
                    end
                end
            end
        end
        if Cfg().guide
                and Data().UltimaBlaster.GuideData ~= nil
                and table.size(Data().UltimaBlaster.GuideData) > 0 then
            MG.FrameMultiD(Data().UltimaBlaster.GuideData)
        end
    end

    if DM.InState('P3BlackHoleStart') then
        if Cfg().markType ~= 1 and not Data().Mark.Finish then
            if Cfg().markType == 5 then
                markSelfFill()
            elseif Cfg().markType == 2 or Cfg().markType == 4 then
                if Cfg().delayMark then
                    MG.OnCurrentPartyDo(function(_, member)
                        if member.marker ~= nil and member.marker > 0 then
                            Data().Mark.AnyHasMark = true
                            return true
                        end
                    end)
                end
                if not Cfg().delayMark or Data().Mark.AnyHasMark then
                    if Cfg().markType == 2 then
                        if Data().Mark.JobDelay == nil then
                            Data().Mark.JobDelay = (MG.IndexOf(MG.JobPosName, MG.SelfPos) - 1) * 200
                        end
                        if Data().Mark.JobDelayTimer == 0 then
                            Data().Mark.JobDelayTimer = Now()
                        elseif TimeSince(Data().Mark.JobDelayTimer) > Data().Mark.JobDelay then
                            markSelfMacro()
                            if Data().Mark.SelfType ~= 0 then
                                Data().Mark.Finish = true
                            end
                        end
                    else
                        -- 获取自己的类型
                        local player = currentPlayer()
                        local buffType = getBuffType(player)
                        if buffType ~= 0 then
                            local sameBuff = {}
                            for job, member in pairs(MG.Party) do
                                if TensorCore.hasBuff(member.id, buffType) then
                                    table.insert(sameBuff, job)
                                end
                            end
                            table.sort(sameBuff, function(a, b)
                                return MG.IndexOf(Cfg().markOrderSelf, a) < MG.IndexOf(Cfg().markOrderSelf, b)
                            end)
                            local markType
                            if buffType == 3004 then
                                markType = 'attack'
                            elseif buffType == 3005 then
                                markType = 'bind'
                            elseif buffType == 3006 then
                                markType = 'stop'
                            end
                            if markType ~= nil then
                                local selfMark = markType .. tostring(MG.IndexOf(sameBuff, MG.SelfPos))
                                SendTextCommand('/mk ' .. selfMark .. ' <me>')
                                MG.Info('当前为优先级摇号模式，计算结果为：' .. selfMark)
                                Data().Mark.Finish = true
                            end
                        end
                    end
                end
            elseif Cfg().markType == 3 then
                local buffMap = {}
                -- 开始检查全队buff
                for job, member in pairs(MG.Party) do
                    local buffType = getBuffType(member)
                    if buffType ~= 0 then
                        buffMap[job] = buffType
                    end
                end
                -- 全队都有buff
                if table.size(buffMap) >= 8 then
                    Data().Mark.BuffTypeMap = buffMap
                    for i = 1, #Cfg().markOrder do
                        local job = Cfg().markOrder[i]
                        local curMember = MG.Party[job]
                        local buffType = buffMap[job]
                        local curMarkId
                        if buffType == 3004 then
                            curMarkId = MG.HeadMark.Attack1 + Data().Mark.MarkCnt[buffType]
                        elseif buffType == 3005 then
                            curMarkId = MG.HeadMark.Bind1 + Data().Mark.MarkCnt[buffType]
                        elseif buffType == 3006 then
                            curMarkId = MG.HeadMark.Stop1 + Data().Mark.MarkCnt[buffType]
                        end
                        MG.MarkParty(curMarkId, curMember.id)
                        Data().Mark.MarkCnt[buffType] = Data().Mark.MarkCnt[buffType] + 1
                        if MG.IsVideo() then
                            --如果回放，直接输出出来方便debug
                            MG.Info('对' .. curMember.name .. '标注了“' .. MG.GetHeadMarkCN(curMarkId) .. '”标记。')
                        end
                    end
                    Data().Mark.Finish = true
                end
            end
        end
    end
    if Cfg().guide then
        --第一轮黑洞
        if Cfg().takeLineAttack12 then
            if DM.InState('P3BlackHoleAppear1') then
                guideTakeLine(blackHoles, { MG.HeadMark.Attack2 }, 1)
            end
            if DM.InState('P3BlackHole1_1') then
                guideTakeLine(blackHoles, { MG.HeadMark.Attack1, MG.HeadMark.Attack1 }, 2, true)
            end
        else
            if DM.InState('P3BlackHoleAppear1') then
                guideTakeLine(blackHoles, { MG.HeadMark.Attack1 }, 1)
            end
            if DM.InState('P3BlackHole1_1') then
                guideTakeLine(blackHoles, { MG.HeadMark.Attack1, MG.HeadMark.Attack2 }, 2)
            end
        end

        --第二轮黑洞
        if DM.InState('P3BlackHoleAppear2') then
            guideTakeLine(blackHoles, { MG.HeadMark.Attack1, MG.HeadMark.Attack2, MG.HeadMark.Attack3 }, 3)
        end
        if DM.InState('P3BlackHole2_1') then
            guideTakeLine(blackHoles, { MG.HeadMark.Bind1, MG.HeadMark.Attack2, MG.HeadMark.Attack3 }, 3)
        end
        if DM.InState('P3BlackHole2_2') then
            guideTakeLine(blackHoles, { MG.HeadMark.Bind1, MG.HeadMark.Bind2, MG.HeadMark.Attack3 }, 3)
        end

        --第三轮黑洞
        if DM.InState('P3BlackHoleAppear3') then
            guideTakeLine(blackHoles, { MG.HeadMark.Bind1, MG.HeadMark.Bind2, MG.HeadMark.Bind3 }, 3)
        end
        if DM.InState('P3BlackHole3_1') then
            guideTakeLine(blackHoles, { MG.HeadMark.Stop1, MG.HeadMark.Bind2, MG.HeadMark.Bind3 }, 3)
        end
        if DM.InState('P3BlackHole3_2') then
            guideTakeLine(blackHoles, { MG.HeadMark.Stop1, MG.HeadMark.Stop2, MG.HeadMark.Bind3 }, 3)
        end

        if Cfg().takeLineStop22 then
            --第四轮黑洞
            if DM.InState('P3BlackHoleAppear4') then
                guideTakeLine(blackHoles, { MG.HeadMark.Stop2, MG.HeadMark.Stop2 }, 2, true)
            end
            if DM.InState('P3BlackHole4_1') then
                guideTakeLine(blackHoles, { MG.HeadMark.Stop1 }, 1)
            end
        else
            --第四轮黑洞
            if DM.InState('P3BlackHoleAppear4') then
                guideTakeLine(blackHoles, { MG.HeadMark.Stop1, MG.HeadMark.Stop2 }, 2)
            end
            if DM.InState('P3BlackHole4_1') then
                guideTakeLine(blackHoles, { MG.HeadMark.Stop2 }, 1)
            end
        end
        -- 第二轮放圈后，开始踩塔逻辑
        if DM.InState('P3BlackHole4_2') then
            if Cfg().takeTowerType ~= 1 then
                if Data().TakeTower.Put1Pos == nil or table.size(Data().TakeTower.Put1Pos) < 8 then
                    Data().TakeTower.Put1Pos = {}
                    if Cfg().takeTowerType == 2 then
                        --CCHH
                        for job, _ in pairs(MG.Party) do
                            Data().TakeTower.Put1Pos[job] = DM.Center
                        end
                    elseif Cfg().takeTowerType == 3 then
                        local bigKfk = getLiveEntity(Data().Kefka and Data().Kefka.id, 'P3Tower', 'put1_kefka')
                        if bigKfk == nil then
                            return
                        end
                        local heading = bigKfk.pos.h
                        if Cfg().towerHeading == 1 then
                            heading = heading + math.pi
                        end
                        local posHead = TensorCore.getPosInDirection(DM.Center, heading, 9)
                        local posBack = TensorCore.getPosInDirection(DM.Center, heading + math.pi, 9)
                        --盗火
                        for job, _ in pairs(MG.Party) do
                            if MG.IndexOf(MG.JobPosName, job) <= 4 then
                                Data().TakeTower.Put1Pos[job] = posHead
                            else
                                Data().TakeTower.Put1Pos[job] = posBack
                            end
                        end
                    end
                end
                if Data().TakeTower.Put1Pos ~= nil or table.size(Data().TakeTower.Put1Pos) > 0 then
                    MG.FrameMultiD(Data().TakeTower.Put1Pos)
                end
            end
            if Cfg().markType ~= 1 and not Data().Mark.Finish2
                    and Player.marker ~= nil and Player.marker > 0 then
                DM.ClearMarks()
                Data().Mark.Finish2 = true
            end
        end
        if DM.InState('P3AoePut1') then
            if Cfg().takeTowerType ~= 1 then
                if Data().TakeTower.Put2Pos == nil or table.size(Data().TakeTower.Put2Pos) < 8 then
                    Data().TakeTower.Put2Pos = {}
                    local bigKfk = getLiveEntity(Data().Kefka and Data().Kefka.id, 'P3Tower', 'put2_kefka')
                    if bigKfk == nil then
                        return
                    end
                    local heading = bigKfk.pos.h
                    if Cfg().towerHeading == 1 then
                        heading = heading + math.pi
                    end
                    if Cfg().takeTowerType == 2 then
                        local posHead = TensorCore.getPosInDirection(DM.Center, heading, 8)
                        local posBack = TensorCore.getPosInDirection(DM.Center, heading + math.pi, 8)
                        for job, _ in pairs(MG.Party) do
                            if MG.IndexOf(MG.JobPosName, job) <= 4 then
                                Data().TakeTower.Put2Pos[job] = posHead
                            else
                                Data().TakeTower.Put2Pos[job] = posBack
                            end
                        end
                    elseif Cfg().takeTowerType == 3 then
                        local dirTable
                        if Cfg().towerGround == 1 then
                            -- 面基
                            dirTable = { MT = -math.pi / 4, H1 = -math.pi / 4, ST = math.pi / 4, H2 = math.pi / 4,
                                         D1 = math.pi * 3 / 4, D3 = math.pi * 3 / 4, D2 = -math.pi * 3 / 4, D4 = -math.pi * 3 / 4 }
                        else
                            dirTable = { MT = math.pi / 4, H1 = math.pi / 4, ST = -math.pi / 4, H2 = -math.pi / 4,
                                         D1 = math.pi * 3 / 4, D3 = math.pi * 3 / 4, D2 = -math.pi * 3 / 4, D4 = -math.pi * 3 / 4 }
                        end
                        for job, _ in pairs(MG.Party) do
                            local curHeading = heading + dirTable[job]
                            Data().TakeTower.Put2Pos[job] = TensorCore.getPosInDirection(DM.Center, curHeading, 13)
                        end
                    end

                end
                if Data().TakeTower.Put2Pos ~= nil or table.size(Data().TakeTower.Put2Pos) > 8 then
                    MG.FrameMultiD(Data().TakeTower.Put2Pos)
                end
            end
        end
        if DM.InState('P3AoePut2') then
            if Data().TakeTower.isDps1st ~= nil then
                for job, takeType in pairs(Data().TakeTower.GuideTypes) do
                    if takeType == takeTowerType.Left then
                        Data().TakeTower.GuidePos[job] = Data().TakeTower.Left
                    elseif takeType == takeTowerType.Right then
                        Data().TakeTower.GuidePos[job] = Data().TakeTower.Right
                    elseif takeType == takeTowerType.Mid then
                        Data().TakeTower.GuidePos[job] = DM.Center
                    elseif takeType == takeTowerType.LeftNear then
                        Data().TakeTower.GuidePos[job] = Data().TakeTower.LeftNear
                    elseif takeType == takeTowerType.RightNear then
                        Data().TakeTower.GuidePos[job] = Data().TakeTower.RightNear
                    end
                end
            end
            if table.size(Data().TakeTower.GuidePos) > 0 then
                MG.FrameMultiD(Data().TakeTower.GuidePos)
            end
        end
    end

    if DM.InState('P3TowerEnd') then
        if Cfg().draw and Data().TakeTower.boomPos ~= nil and table.size(Data().TakeTower.boomPos) >= 2 then
            for _, pos in pairs(Data().TakeTower.boomPos) do
                DM.redDrawer:addCircle(pos.x, MG.drawerY, pos.z, 6)
            end
        end
    end
end
return Dmu_P3
