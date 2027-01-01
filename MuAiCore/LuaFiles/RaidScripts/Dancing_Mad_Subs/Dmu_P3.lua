local Dmu_P3 = { StateName = 'P3' }
local DM, MG, common, dispatch, holeResolver
local frameDrawers, towerStyle = {}, {}
local offlineCommon
local source = debug and debug.getinfo(1, 'S').source
local sourceDir = source and source:sub(1, 1) == '@' and (source:match('^@(.*[/\\])') or './')
local empty = {}
local catchMarkMap

local function finite(value)
    return type(value) == 'number' and math.abs(value) < math.huge
end

local function validID(id)
    return finite(id) and id > 0 and id % 1 == 0
end

local function posOf(entity)
    local pos = entity and entity.pos
    if pos and finite(pos.x) and finite(pos.z) then return pos end
end

local function Cfg()
    local cfg = MG.Config and MG.Config.DmuCfg
    if cfg and cfg.Enable == false then return end
    local phase = cfg and cfg.P3 or empty
    if phase.enable ~= false then return phase end
end

local function Data()
    return MG and MG.DancingMad and MG.DancingMad.P3
end

local function canDraw(cfg)
    return cfg.draw and DM.drawersReady ~= false
end

local function guideTo(positions)
    if positions and next(positions) and MG.FrameMultiD then MG.FrameMultiD(positions) end
end

local function currentEntity(id)
    local read = MG.GetFrameEntity or TensorCore and TensorCore.mGetEntity
    if validID(id) and read then return read(id) end
end

local function currentPlayer()
    local read = MG.GetFramePlayer or TensorCore and TensorCore.mGetPlayer
    if read then return read() end
end

local function getLiveEntity(id, event, key)
    local entity = currentEntity(id)
    if posOf(entity) then return entity end
    if not MG.LogOnce then return end
    if not id then
        MG.LogOnce(event, key .. '_missing_id', '实体解析跳过：ID不存在')
    else
        MG.LogOnce(event, key .. '_' .. tostring(id), '实体解析跳过：当前帧实体不可用', { entityID = id })
    end
end

local function stateName()
    return DM.StateNames and MG.DancingMad and DM.StateNames[MG.DancingMad.CurrentState]
end

local function drawer(key, ...)
    if MG.GetFrameDrawer then return MG.GetFrameDrawer(frameDrawers, key, ...) end
    return common.getFrameDrawer(frameDrawers, key, ...)
end

local roles = { 'MT', 'ST', 'H1', 'H2', 'D1', 'D2', 'D3', 'D4' }
local supports, roleOrder = {}, {}
for i, role in ipairs(roles) do
    roleOrder[role], supports[role] = i, i <= 4
end
local function priorityIndices(list)
    if not list then return roleOrder end
    local indices = {}
    for i, job in ipairs(list) do indices[job] = i end
    return indices
end
local markIndex = { [336] = 1, [337] = 2, [338] = 3, [339] = 4, [437] = 5, [438] = 6, [439] = 7, [440] = 8 }
local markGroups = {
    { buff = 3004, first = 'Attack1', count = 3, command = 'attack' },
    { buff = 3005, first = 'Bind1', count = 3, command = 'bind' },
    { buff = 3006, first = 'Stop1', count = 2, command = 'stop' },
}
local markGroup = {}
for _, group in ipairs(markGroups) do markGroup[group.buff] = group end

local takeTowerType = { Left = 1, Right = 2, Mid = 3, LeftNear = 4, RightNear = 5 }
local towerByType = { 'Left', 'Right', 'Mid', 'LeftNear', 'RightNear' }
local nearByType = { [takeTowerType.Left] = takeTowerType.LeftNear, [takeTowerType.Right] = takeTowerType.RightNear }

function Dmu_P3.ResetState()
    return {
        Elements = { bigCircleTimer = 0, exCasting = false, LongBuff = 0, ShortBuff = 0,
            BuffEndTimer = { [1600] = 0, [1601] = 0 }, BuffStart = { [1600] = false, [1601] = false },
            Buff1End = false, Buff2End = false },
        Implosion = { skillId = 0, OnDraw = false, Timer = 0 },
        WacuumWave = { Timer = 0, Start = false }, UmbraSmash = { Timer = 0, Start = false, LeadEnd = false },
        LockFace = { buffType = 0, enable = false, onDoing = false },
        UltimaBlaster = { Lines = {}, Markers = {}, fromPos = {}, StartTimer = 0, guideMarked = false },
        ThunderIII = { Start = false, Timer = 0 },
        Mark = { Finish = false, SelfType = 0, JobDelayTimer = 0, AnyHasMark = false,
            MarkCnt = { [3004] = 0, [3005] = 0, [3006] = 0 } },
        BlackHolds = { seen = {}, closed = {}, wave = 0, Object = {}, JumpTimer = 0, CastCnt = 0,
            MarkedPlayers = {}, MarkCheckTimer = 0, MarkCheckCnt = 0, allMarkFind = false,
            CastedEnt = {}, tetherInfo = {}, sourceObject = {}, guideData = {} },
        SlapHappy = { OnDraw = false, CasterId = 0, Timer = 0, SkillId = 0, GuideKey = nil, GuideData = nil },
        LookUponMe = { OnDraw = false, Timer = 0, CasterId = 0 },
        DamningEdict = { OnDraw = false, Timer = 0 },
        TakeTower = { aoeCache = {}, castCache = {}, stampCnt = 0, boomCount = 0, Types = {},
            GuidePos = {}, gatherProcess = 0 },
    }
end

local function elementCloser(a, b)
    if a.alive ~= b.alive then return a.alive end
    if a.distance ~= b.distance then return a.distance < b.distance end
    return a.job < b.job
end

local elementObjectKeys = { [2015290] = 'Fire', [2015291] = 'Water', [2015292] = 'Wind' }
local function readElementObjects(elements)
    if elements.Fire and elements.Water and elements.Wind or not TensorCore.entityList then return end
    for _, ent in pairs(TensorCore.entityList('contentid=2015290;2015291;2015292') or empty) do
        local field, pos = elementObjectKeys[ent.contentid], posOf(ent)
        if field and pos and not elements[field] then
            elements[field] = { pos = { x = pos.x, y = pos.y, z = pos.z } }
        end
    end
end

local function getElementBuff(reads, entityId, buffId)
    if not validID(entityId) or not TensorCore.getBuff then return end
    local byEntity = reads[buffId]
    if not byEntity then byEntity = {}; reads[buffId] = byEntity end
    if byEntity[entityId] == nil then byEntity[entityId] = TensorCore.getBuff(entityId, buffId) or false end
    return byEntity[entityId] or nil
end

local function anyHasElementBuff(reads, buffId)
    for _, member in pairs(MG.Party or empty) do
        if getElementBuff(reads, member.id, buffId) then return true end
    end
    return false
end

local function elementDiagnostic(message, key, buffId)
    if not MG.LogOnce then return end
    MG.LogOnce('P3Elements', key .. tostring(buffId), message, {
        impact = 'draw_skipped',
        requestedBuffID = buffId, buffID = buffId,
        shortBuff = Data().Elements.ShortBuff,
        longBuff = Data().Elements.LongBuff,
        state = stateName(),
        fireEntityAvailable = posOf(Data().Elements.Fire) ~= nil,
        waterEntityAvailable = posOf(Data().Elements.Water) ~= nil,
    })
end

local function drawElementShape(brush, circle, pos)
    if circle then brush:addCircle(pos.x, MG.drawerY, pos.z, 5)
    else brush:addDonut(pos.x, MG.drawerY, pos.z, 4, 10) end
end

local function drawFireWater(elements, buffId, reads)
    if buffId ~= 1600 and buffId ~= 1601 then
        elementDiagnostic('元素绘制跳过：Buff类型尚未确定', 'unknown_buff_', buffId)
        return
    end
    local fire = buffId == 1600
    local object = fire and elements.Fire or not fire and elements.Water
    local origin = posOf(object)
    if not origin then
        elementDiagnostic('元素绘制跳过：场地实体不可用', 'missing_element_', buffId)
        return
    end
    local brush = fire and DM.redDrawer or not fire and DM.litBlue
    if not brush then return end
    local any, members = false, {}
    for job, member in pairs(MG.Party or empty) do
        local buff = getElementBuff(reads, member.id, buffId)
        if buff then
            any = true
            if finite(buff.duration) and buff.duration < 7 then
                local live = currentEntity(member.id)
                members[job] = live or false
                if posOf(live) then
                    drawElementShape(brush, fire, live.pos)
                elseif MG.LogOnce then
                    MG.LogOnce('P3Elements', 'missing_buff_member_' .. tostring(member.id) .. '_' .. buffId,
                            '元素绘制跳过：Buff持有者实体不可用', { entityID = member.id, buffID = buffId }, true)
                end
                elements.BuffStart[buffId] = true
            end
        end
    end
    if not elements.BuffStart[buffId] then return end
    local ended = elements.BuffEndTimer[buffId]
    if not any and not (ended and ended ~= 0) then
        ended = Now()
        elements.BuffEndTimer[buffId] = ended
    end
    local elapsed = ended and ended ~= 0 and TimeSince(ended)
    if elapsed and elapsed > 2000 then
        elements[buffId == elements.ShortBuff and 'Buff1End' or 'Buff2End'] = true
    end
    if not any and not (elapsed and elapsed < 2000) then return end
    local distances = {}
    for job, member in pairs(MG.Party or empty) do
        local live = members[job]
        if live == nil then live = currentEntity(member.id) end
        local pos = posOf(live)
        if not pos then
            if MG.LogOnce then
                MG.LogOnce('P3Elements', 'missing_sort_member_' .. job .. '_' .. buffId, '元素距离排序跳过：队员实体不可用',
                        { job = job, entityID = member.id, buffID = buffId }, true)
            end
            return
        end
        local distance = TensorCore.getDistance2d(origin, pos)
        if finite(distance) then
            distances[#distances + 1] = { pos = pos, alive = live.alive == true, job = job, distance = distance }
        end
    end
    if #distances < 2 then return end
    table.sort(distances, elementCloser)
    for index = 1, 2 do drawElementShape(brush, not fire, distances[index].pos) end
end

function Dmu_P3.ReleaseFace(keepPending)
    local data = Data()
    local face = data and data.LockFace
    if not face then return true end
    local legacy = face.enable and not face.managed
    if keepPending and not (legacy or face.managed) then return true end
    if (legacy or face.managed) and not common.unlockFace(legacy == true, legacy == true) then
        -- 接管之后由 RaidCommon 记住尚未解开的部分，下次只重试它。
        face.managed, face.releasing = true, true
        return false
    end
    face.enable, face.managed, face.releasing, face.onDoing, face.buffType = false, nil, nil, false, 0
    return true
end

local function lockFaceCheck(data, cfg)
    local face = data.LockFace
    if not face then return end
    if not cfg.LockFace or face.releasing or face.enable and not face.managed or DM.OverState('P3End', true) then
        Dmu_P3.ReleaseFace(not cfg.LockFace)
        return
    end
    if not face.onDoing then return end
    local player = currentPlayer()
    if not player or not validID(player.id) or not TensorCore.getBuff then return end
    if face.buffType == nil or face.buffType == 0 then
        if TensorCore.getBuff(player.id, 1602) then
            face.buffType = 1602
        elseif TensorCore.getBuff(player.id, 1603) then
            face.buffType = 1603
        end
        return
    end
    local buff = TensorCore.getBuff(player.id, face.buffType)
    if not buff and (face.enable or face.managed) then
        local wasEnabled = face.enable
        if Dmu_P3.ReleaseFace() and wasEnabled and MG.Info then MG.Info('P3锁定面向结束。') end
        return
    end
    local limit = cfg.HardLockFace and 4.5 or 5.5
    if not buff or not finite(buff.duration) or buff.duration >= limit or face.enable or not posOf(player) then return end
    local boss = getLiveEntity(data.ExDeath and data.ExDeath.id, 'P3LockFace', 'exdeath')
    if not boss then return end
    if face.managed then
        if not common.unlockFace() then return end
        face.managed = nil
    end
    local first, second = player.pos, boss.pos
    if face.buffType == 1602 then first, second = second, first end
    local heading = TensorCore.getHeadingToTarget(first, second)
    local locked, partial = common.lockFace(heading, cfg.HardLockFace)
    face.managed = locked or partial or face.managed
    if locked then
        face.enable = true
        if MG.Info then MG.Info('P3锁定面向开始，面向：' .. string.format('%.2f', heading)) end
    end
end

local function entityModel(entity)
    local model = Argus and Argus.getEntityModel and Argus.getEntityModel(entity.id)
    if model ~= nil then return model end
    return entity.modelid
end

-- P3 场上存在大量同 ContentID 的隐形技能马甲与分身，只接受真身 ModelID。
local bossFilters = {
    ExDeath = { filter = 'contentid=6052', model = 19509 },
    Chaos = { filter = 'contentid=7691', model = 19508 },
    Kefka = { filter = 'contentid=7131', model = 19504 },
}
local function getBoss(data)
    if not TensorCore or not TensorCore.entityList then return end
    for name, spec in pairs(bossFilters) do
        if not (data[name] and validID(data[name].id)) and (name ~= 'Kefka' or DM.OverState('P3BlackHolePre', true)) then
            local now = Now and Now() or 0
            data.bossPollAt = data.bossPollAt or {}
            local previous = data.bossPollAt[name]
            if not previous or now < previous or now - previous >= 250 then
                data.bossPollAt[name] = now
                for _, ent in pairs(TensorCore.entityList(spec.filter) or empty) do
                    if ent and validID(ent.id) and ent.alive ~= false and entityModel(ent) == spec.model then
                        data[name] = ent; break
                    end
                end
            end
        end
    end
end

local function getBuffType(player)
    if player and validID(player.id) and TensorCore.getBuff then
        for _, group in ipairs(markGroups) do
            if TensorCore.getBuff(player.id, group.buff) then return group.buff end
        end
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
    local group = markGroup[buffType]
    local first = group and MG.HeadMark and MG.HeadMark[group.first]
    if not first or not MG.OnCurrentPartyDo then return end
    local count, command = group.count, group.command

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

local function markSelfMacro(mark, player)
    local buff = getBuffType(player)
    local group = markGroup[buff]
    if not group then return end
    SendTextCommand('/mk ' .. group.command .. ' <me>')
    mark.SelfType, mark.Finish = buff, true
end

local slapConeRoles = { 'MT', 'H1', 'D1' }
local function validPoint(point)
    local kind = type(point)
    return (kind == 'table' or kind == 'userdata') and finite(point.x) and finite(point.z)
end

local function slapHappyDangerCircles(h, right)
    local circles = {}
    if not (TensorCore and TensorCore.getPosInDirection) then return circles end
    for i = 1, 3 do
        local heading = h + (right and -1 or 1) * (4 - i) * math.pi / 4
        local pos = TensorCore.getPosInDirection(DM.Center, heading, i == 2 and 10 or 10 * 1.414)
        if i ~= 2 and validPoint(pos) then
            pos = TensorCore.getPosInDirection(pos, i == 1 and h + math.pi or h, i == 1 and 6 or 4)
        end
        if validPoint(pos) then circles[#circles + 1] = pos end
    end
    return circles
end

local function drawSlapHappy(data, cfg)
    local slap = data.SlapHappy
    if not slap or not slap.OnDraw then return end
    if TimeSince(slap.Timer) > 9000 then
        slap.OnDraw, slap.SkillId, slap.GuideKey, slap.GuideData = false, 0, nil, nil
        return
    end
    if not canDraw(cfg) then return end
    local caster = getLiveEntity(slap.CasterId, 'P3SlapHappy', 'caster')
    local h = caster and caster.pos.h
    if not finite(h) then return end
    local right = slap.SkillId == 47846
    if not right and slap.SkillId ~= 47847 then return end
    local brush = drawer('drawSlapHappy.1', 0.9, 0.3, 0, 0.4)
    if brush then
        for _, pos in ipairs(slapHappyDangerCircles(h, right)) do
            brush:addCircle(pos.x, MG.drawerY, pos.z, 14)
        end
    end
    brush = drawer('drawSlapHappy.2', 0.7, 0.1, 0)
    if brush then brush:addCircle(100, MG.drawerY, 100, 6) end
    local player
    if (cfg.slapHappyDraw and right) or (cfg.slapHappyDir and not right) then player = currentPlayer() end
    if cfg.slapHappyDraw then
        if right then
            if posOf(player) and DM.litBlue then
                DM.litBlue:addCone(100, MG.drawerY, 100, 30, math.pi / 3,
                        TensorCore.getHeadingToTarget(DM.Center, player.pos))
            end
        else
            local party, targets = MG.Party or empty, {}
            for i, job in ipairs(slapConeRoles) do
                targets[i] = getLiveEntity(party[job] and party[job].id, 'P3SlapHappy', job:lower())
                if not targets[i] then return end
            end
            local plus = ArgusDrawsPlus and ArgusDrawsPlus.getEnabled()
            local intensity = plus and 0.2 or 1
            for i, target in ipairs(targets) do
                brush = drawer('drawSlapHappy.' .. (plus and i + 2 or i + 5),
                        i == 3 and intensity or 0, i == 2 and intensity or 0, i == 1 and intensity or 0,
                        plus and 0.4 or 0.1, not plus and 1 or nil)
                if brush then
                    brush:addCone(100, MG.drawerY, 100, 30, math.pi / 3,
                            TensorCore.getHeadingToTarget(DM.Center, target.pos))
                end
            end
        end
    end
    if not cfg.slapHappyDir then return end
    local job = player and player.job
    local heading
    if right then
        brush, heading = drawer('drawSlapHappy.9', 1, 1, 1, 0.6, 0), h + math.pi / 2
    elseif job and MG.IsTank(job) then
        brush, heading = drawer('drawSlapHappy.10', 0, 0.8, 1, 0.6, 0), h - math.pi * 5 / 6
    elseif job and MG.IsHealer(job) then
        brush, heading = drawer('drawSlapHappy.11', 0, 1, 0, 0.6, 0), h - math.pi / 2
    elseif job and MG.IsDps(job) then
        brush, heading = drawer('drawSlapHappy.12', 1, 0, 0, 0.6, 0), h - math.pi / 6
    end
    if heading and brush then brush:addArrow(DM.Center.x, 0, DM.Center.z, heading, 10, 0.2, 0.5, 0.3, true) end
end

local timedShapes = {
    { state = 'LookUponMe', duration = 5700, color = { 1, 0.1, 0 }, key = 'drawLookUponMe.1' },
    { state = 'DamningEdict', duration = 5200, color = { 1, 0.5, 0 }, key = 'drawDamningEdict.1' },
}
local function drawTimedShapes(data, cfg)
    for _, entry in ipairs(timedShapes) do
        local shape = data[entry.state]
        if shape and shape.OnDraw then
            if TimeSince(shape.Timer) > entry.duration then
                shape.OnDraw, shape.CasterId, shape.Timer = false, 0, 0
            elseif canDraw(cfg) then
                local curse = entry.state == 'DamningEdict'
                local casterID = shape.CasterId
                if curse then casterID = data.Chaos and data.Chaos.id end
                local caster = getLiveEntity(casterID, 'P3' .. entry.state, curse and 'chaos' or 'caster')
                local pos = caster and caster.pos
                if pos and finite(pos.h) then
                    local brush = drawer(entry.key, unpack(entry.color))
                    if brush then
                        if curse then brush:addRect(pos.x, MG.drawerY, pos.z, 50, 50, pos.h)
                        else brush:addCenteredRect(100, MG.drawerY, 100, 40, 16, pos.h) end
                    end
                end
            end
        end
    end
end

local function drawImplosion(data, cfg)
    local implosion = data.Implosion
    if not implosion or not implosion.OnDraw or not implosion.Timer or implosion.Timer <= 0 then return end
    local elapsed = TimeSince(implosion.Timer)
    if elapsed >= 8000 then implosion.Timer, implosion.OnDraw = 0, false; return end
    if not canDraw(cfg) or not DM.redDrawer then return end
    local chaos = getLiveEntity(data.Chaos and data.Chaos.id, 'P3Implosion', 'chaos')
    if not chaos or not finite(chaos.pos.h) then return end
    local pos = chaos.pos
    local frontFirst = implosion.skillId == 47869
    if not frontFirst and implosion.skillId ~= 47870 then return end
    local front = (elapsed < 5500) == frontFirst
    local first = front and pos.h or pos.h + math.pi / 2
    local second = front and pos.h + math.pi or pos.h - math.pi / 2
    DM.redDrawer:addCone(pos.x, MG.drawerY, pos.z, 40, math.pi / 2, first)
    DM.redDrawer:addCone(pos.x, MG.drawerY, pos.z, 40, math.pi / 2, second)
end

-- 响亮亮耳光指路：箭头方向为最终落位方向，途中按 Chaos 当前/下一段安全区选最短路线。
local slapDangerRadius = 14.4
local slapConeMargin = 0.35
local slapTargetRadius = 10
local slapMinRadius = 7.0
local slapMaxRadius = 19.4

local function slapChaosState(data)
    local edict = data.DamningEdict
    local edictActive = edict and edict.OnDraw and edict.Timer and edict.Timer > 0
            and TimeSince(edict.Timer) < 5200
    local implosion = data.Implosion
    if implosion and implosion.OnDraw and implosion.Timer and implosion.Timer > 0
            and (implosion.skillId == 47869 or implosion.skillId == 47870) then
        local elapsed = TimeSince(implosion.Timer)
        if elapsed < 8000 then
            return { kind = 'implosion', skillId = implosion.skillId, phase = elapsed < 5500 and 1 or 2, edict = edictActive }
        end
    end
    if edictActive then return { kind = 'edict' } end
end

local function slapDangerCones(state, h)
    local quarter = math.pi / 4
    if state.kind == 'edict' then return { { heading = h, half = math.pi / 2 } } end
    local list = {}
    local front = (state.phase == 1) == (state.skillId == 47869)
    if front then
        list[1], list[2] = { heading = h, half = quarter }, { heading = h + math.pi, half = quarter }
    else
        list[1], list[2] = { heading = h + math.pi / 2, half = quarter }, { heading = h - math.pi / 2, half = quarter }
    end
    if state.edict then list[#list + 1] = { heading = h, half = math.pi / 2 } end
    return list
end

local function slapSafeSectors(state)
    local quarter = math.pi / 4
    if state.kind == 'edict' then return { { center = math.pi, half = math.pi / 2 } } end
    local front = (state.phase == 1) == (state.skillId == 47869)
    if front then
        return { { center = math.pi / 2, half = quarter }, { center = -math.pi / 2, half = quarter } }
    end
    return { { center = 0, half = quarter }, { center = math.pi, half = quarter } }
end

local function slapAngleDiff(a, b)
    local diff = (a - b + math.pi) % (2 * math.pi) - math.pi
    if diff < 0 then diff = -diff end
    return diff
end

local function slapOutsideCone(point, cone, chaosPos)
    local bearing = TensorCore.getHeadingToTarget(chaosPos, point)
    if not finite(bearing) then return false end
    local dx, dz = point.x - chaosPos.x, point.z - chaosPos.z
    local radius = math.sqrt(dx * dx + dz * dz)
    if radius <= 0 then return false end
    local excess = slapAngleDiff(bearing, cone.heading) - cone.half
    if excess <= 0 then return false end
    if excess >= math.pi / 2 then return true end
    return radius * math.sin(excess) >= slapConeMargin
end

local function slapConeSafe(point, cones, chaosPos)
    for _, cone in ipairs(cones or empty) do
        if not slapOutsideCone(point, cone, chaosPos) then return false end
    end
    return true
end

local function slapSlapSafe(point, circles)
    for _, circle in ipairs(circles or empty) do
        local dx, dz = point.x - circle.x, point.z - circle.z
        if dx * dx + dz * dz < slapDangerRadius * slapDangerRadius then return false end
    end
    return true
end

local function slapBaseSafe(point)
    local dx, dz = point.x - DM.Center.x, point.z - DM.Center.z
    local dist = dx * dx + dz * dz
    return dist >= slapMinRadius * slapMinRadius and dist <= 19.5 * 19.5
end

local function slapAddCandidates(both, chaosOnly, ctx, sectors)
    local function add(heading, radius)
        local pos = TensorCore.getPosInDirection(ctx.chaosPos, heading, radius)
        if validPoint(pos) then
            local candidate = { x = pos.x, y = 0, z = pos.z }
            if slapBaseSafe(candidate) and slapConeSafe(candidate, ctx.cones, ctx.chaosPos) then
                chaosOnly[#chaosOnly + 1] = candidate
                if slapSlapSafe(candidate, ctx.circles) then both[#both + 1] = candidate end
            end
        end
    end
    local step = 0.08
    for _, sector in ipairs(sectors) do
        for radius = slapMinRadius, slapMaxRadius, 1.1 do
            -- 按当前半径把角向安全边距收到最小，并显式补上两侧贴边点。
            local inset = math.asin(math.min(1, slapConeMargin / radius)) + 1e-4
            local maxDelta = sector.half - inset
            if maxDelta >= 0 then
                local delta = -maxDelta
                while delta < maxDelta - 1e-6 do
                    add(ctx.chaosHeading + sector.center + delta, radius)
                    delta = delta + step
                end
                add(ctx.chaosHeading + sector.center + maxDelta, radius)
                add(ctx.chaosHeading + sector.center - maxDelta, radius)
            end
        end
    end
end

local function slapDistance(a, b)
    local dx, dz = a.x - b.x, a.z - b.z
    return math.sqrt(dx * dx + dz * dz)
end

local function slapPickVia(candidates, from, to, preferTo, farFrom)
    local best, bestCost, bestTie, bestFar
    for _, point in ipairs(candidates or empty) do
        local toTarget = slapDistance(point, to)
        local cost = slapDistance(from, point) + toTarget
        local tie = preferTo and toTarget or slapDistance(from, point)
        local far = farFrom and slapDistance(point, farFrom)
        local better = false
        if not best then
            better = true
        elseif farFrom then
            -- 场上没有耳光安全区时：优先选离 BOSS 最远的一侧，再比较跑路距离。
            if far > bestFar + 0.25 then
                better = true
            elseif math.abs(far - bestFar) <= 0.25
                    and (cost < bestCost - 0.02 or (math.abs(cost - bestCost) <= 0.02 and tie < bestTie)) then
                better = true
            end
        elseif cost < bestCost - 0.02 or (math.abs(cost - bestCost) <= 0.02 and tie < bestTie) then
            better = true
        end
        if better then best, bestCost, bestTie, bestFar = point, cost, tie, far end
    end
    return best
end

local function slapRoleKind(job, member)
    if job == 'MT' or job == 'ST' then return 'T' end
    if job == 'H1' or job == 'H2' then return 'H' end
    if job and job:sub(1, 1) == 'D' then return 'D' end
    local actual = member and member.job
    if actual and MG.IsTank and MG.IsTank(actual) then return 'T' end
    if actual and MG.IsHealer and MG.IsHealer(actual) then return 'H' end
    if actual and MG.IsDps and MG.IsDps(actual) then return 'D' end
end

local function slapHeadingFor(job, member, h, right)
    if right then return h + math.pi / 2 end
    local kind = slapRoleKind(job, member)
    if kind == 'T' then return h - math.pi * 5 / 6 end
    if kind == 'H' then return h - math.pi / 2 end
    if kind == 'D' then return h - math.pi / 6 end
end

local function slapFinalPoint(job, member, h, right)
    local heading = slapHeadingFor(job, member, h, right)
    if not heading then return end
    local pos = TensorCore.getPosInDirection(DM.Center, heading, slapTargetRadius)
    if validPoint(pos) then return { x = pos.x, y = 0, z = pos.z } end
end

local function slapPartyPosition(member)
    if not member then return end
    local pos = posOf(member.id and currentEntity(member.id)) or posOf(member)
    if pos then return { x = pos.x, y = 0, z = pos.z } end
end

local function slapBuildGuide(slap, h, right, state, chaosPos, chaosHeading, bossPos)
    local guide = {}
    local party = MG.Party or empty
    if not state then
        for job, member in pairs(party) do
            local final = slapFinalPoint(job, member, h, right)
            if final then guide[job] = final end
        end
        return next(guide) and guide or nil
    end
    local circles = slapHappyDangerCircles(h, right)
    local cones = slapDangerCones(state, chaosHeading)
    local bothCurrent, chaosCurrent = {}, {}
    local ctx = { chaosHeading = chaosHeading, chaosPos = chaosPos, cones = cones, circles = circles }
    slapAddCandidates(bothCurrent, chaosCurrent, ctx, slapSafeSectors(state))
    local currentFallback = #bothCurrent == 0
    local current = currentFallback and chaosCurrent or bothCurrent
    if #current == 0 then return end
    local nextCones, nextCandidates, nextFallback
    if state.kind == 'implosion' and state.phase == 1 then
        local nextState = { kind = 'implosion', skillId = state.skillId, phase = 2, edict = state.edict }
        nextCones = slapDangerCones(nextState, chaosHeading)
        local bothNext, chaosNext = {}, {}
        local nextCtx = { chaosHeading = chaosHeading, chaosPos = chaosPos, cones = nextCones, circles = circles }
        slapAddCandidates(bothNext, chaosNext, nextCtx, slapSafeSectors(nextState))
        nextFallback = #bothNext == 0
        nextCandidates = nextFallback and chaosNext or bothNext
    end
    local center = { x = DM.Center.x, y = 0, z = DM.Center.z }
    local farCurrent = currentFallback and bossPos or nil
    for job, member in pairs(party) do
        local final = slapFinalPoint(job, member, h, right)
        if final then
            local player = slapPartyPosition(member) or center
            if state.kind == 'edict' then
                if slapConeSafe(final, cones, chaosPos) then
                    guide[job] = final
                else
                    local wait = slapPickVia(current, player, final, true, farCurrent)
                    if wait then guide[job] = wait end
                end
            elseif state.phase == 2 then
                if slapConeSafe(final, cones, chaosPos) then
                    guide[job] = final
                else
                    local wait = slapPickVia(current, player, final, true, farCurrent)
                    if wait then guide[job] = wait end
                end
            else
                local nextSafe = slapConeSafe(final, nextCones, chaosPos)
                local nextTarget
                if nextSafe then
                    nextTarget = final
                elseif nextCandidates and #nextCandidates > 0 then
                    nextTarget = slapPickVia(nextCandidates, final, final, false,
                            nextFallback and bossPos or nil)
                end
                if not nextTarget then
                    guide[job] = current[1]
                else
                    local wait = slapPickVia(current, player, nextTarget, true, farCurrent)
                    if wait then guide[job] = wait end
                end
            end
        end
    end
    return next(guide) and guide or nil
end

local function guideSlapHappy(data, cfg)
    local slap = data.SlapHappy
    if not slap then return end
    if not slap.OnDraw then
        slap.GuideKey, slap.GuideData = nil, nil
        return
    end
    if not cfg.guide or not cfg.slapHappyDir or TimeSince(slap.Timer) > 9000 then
        if not cfg.guide or not cfg.slapHappyDir then slap.GuideKey, slap.GuideData = nil, nil end
        return
    end
    if not (MG.Party and MG.FrameMultiD and DM.Center and TensorCore) then return end
    local caster = getLiveEntity(slap.CasterId, 'P3SlapHappy', 'guide_caster')
    local casterPos = posOf(caster)
    local h = casterPos and casterPos.h
    if not finite(h) then return end
    local right = slap.SkillId == 47846
    if not right and slap.SkillId ~= 47847 then return end
    local state = slapChaosState(data)
    local chaosPos, chaosHeading
    if state then
        local info = data.Chaos
        local chaos = info and (validID(info.id) and currentEntity(info.id) or info)
        chaosPos = posOf(chaos)
        chaosHeading = chaosPos and chaosPos.h
        if not (chaosPos and finite(chaosHeading)) then return end
    end
    local stateKey = state and (state.kind .. ':' .. tostring(state.skillId or 0) .. ':'
            .. tostring(state.phase or 0) .. ':' .. (state.edict and '1' or '0')) or 'none'
    local key = tostring(slap.Timer) .. '|' .. tostring(slap.SkillId) .. '|' .. stateKey
            .. '|' .. tostring(math.floor(h * 100 + 0.5))
    if slap.GuideKey == key and slap.GuideData then
        guideTo(slap.GuideData)
        return
    end
    local guide = slapBuildGuide(slap, h, right, state, chaosPos, chaosHeading, casterPos)
    if guide then
        slap.GuideKey, slap.GuideData = key, guide
        guideTo(guide)
    end
end

local function drawThunderIII(data, cfg)
    local thunder = data.ThunderIII
    if not thunder or not thunder.Start then return end
    if TimeSince(thunder.Timer) >= 8500 then thunder.Timer, thunder.Start = 0, false; return end
    if not canDraw(cfg) or not DM.purpleDrawer or not MG.OnCurrentPartyDo then return end
    local boss = getLiveEntity(data.ExDeath and data.ExDeath.id, 'P3ThunderIII', 'exdeath')
    if not boss then return end
    local target, distance
    MG.OnCurrentPartyDo(function(_, member)
        local pos = posOf(member)
        local dis = pos and TensorCore.getDistance2d(boss.pos, pos)
        if finite(dis) and (distance == nil or dis < distance) then target, distance = pos, dis end
    end)
    if target then DM.purpleDrawer:addCircle(target.x, MG.drawerY, target.z, 5) end
end

local function farthestFromChaos(data)
    local chaos = getLiveEntity(data.Chaos and data.Chaos.id, 'P3UmbraSmash', 'chaos')
    if not chaos then return end
    local farthest, distance
    for job, member in pairs(MG.Party or empty) do
        local live = currentEntity(member.id)
        local pos = posOf(live)
        if not pos then
            if MG.LogOnce then
                MG.LogOnce('P3UmbraSmash', 'missing_member_' .. job, '超级跳远离计算跳过：队员实体不可用',
                        { job = job, entityID = member.id }, true)
            end
            return
        end
        local dis = TensorCore.getDistance2d(chaos.pos, pos)
        if finite(dis) and (distance == nil or dis > distance) then farthest, distance = live, dis end
    end
    return farthest
end

-- 同轮只接受事件提供的黑洞 ID，用实体列表和 Argus ModelID 一次核验。
local function currentBlackHoles(ids, frame, deadline)
    if frame and frame.ids == ids then return frame end
    if not ids then return { holes = empty, count = 0 } end
    holeResolver.clear()
    for id in pairs(ids) do holeResolver.register(id, 8343, deadline, 19512) end
    local holes = holeResolver.resolve() or empty
    holeResolver.clear()
    local count = 0
    for _ in pairs(holes) do count = count + 1 end
    return { ids = ids, holes = holes, count = count }
end

local function blackHoleTethers(frame)
    if frame.tethers then return frame.tethers end
    local result = {}
    frame.tethers = result
    local allTethers = Argus and Argus.getCurrentTethers and Argus.getCurrentTethers()
    for sourceID, tethers in pairs(allTethers or empty) do
        if frame.holes[sourceID] then
            for _, tether in pairs(tethers) do
                if tether.type == 84 then result[#result + 1] = { sourceid = sourceID, targetid = tether.targetid } end
            end
        end
    end
    return result
end

local lastHoleDrawStages = { 'P3BlackHole1_1', 'P3BlackHole2_2', 'P3BlackHole3_2', 'P3BlackHole4_1' }
local function drawBlackHole(frame)
    local data, cfg = Data(), Cfg()
    local black = data and data.BlackHolds
    local wave = black and black.wave
    if not cfg or not canDraw(cfg) or not lastHoleDrawStages[wave] or not black.Object
            or not DM.OverState('P3BlackHoleAppear' .. wave, true)
            or not DM.BeLowState(lastHoleDrawStages[wave], true) then return frame end
    frame = currentBlackHoles(black.Object[wave], frame)
    if frame.count == 0 then return frame end
    local brush = drawer('drawBlackHole.1', 1, 0, 0, 0.4, 1)
    if brush then
        for _, hole in pairs(frame.holes) do brush:addCircle(hole.pos.x, MG.drawerY, hole.pos.z, 2) end
    end
    for _, tether in ipairs(blackHoleTethers(frame)) do
        local source = frame.holes[tether.sourceid]
        local target = getLiveEntity(tether.targetid, 'P3BlackHole', 'target')
        if source and target then
            brush = drawer('drawBlackHole.2', 0, 0.5, 1, 0.3, 2, 1)
            local pos = source.pos
            if brush then brush:addRect(pos.x, MG.drawerY, pos.z, 40, 6, TensorCore.getHeadingToTarget(pos, target.pos)) end
        end
    end
    return frame
end

local function isMarkAllRight(marks)
    local seen, count = {}, 0
    for id, job in pairs(marks) do
        if not roleOrder[job] or not validID(id) or id == 4 or id == 5 or id > 10 or seen[job] then return false end
        seen[job], count = true, count + 1
    end
    return count == 8
end

local function loadMarkPlayer(black)
    if not black or black.allMarkFind or not black.MarkedPlayers or not MG.OnCurrentPartyDo
            or DM.BeLowState('P3BlackHoleStart') or DM.OverState('P3BlackHole4_2') then return end
    local checks, previous = black.MarkCheckCnt or 0, black.MarkCheckTimer
    if previous and previous ~= 0 and TimeSince(previous) <= 2000 then return end
    local marks = checks == 0 and black.MarkedPlayers or {}
    MG.OnCurrentPartyDo(function(job, member)
        if validID(member.marker) then marks[member.marker] = job end
    end)
    if not isMarkAllRight(marks) then
        if checks == 0 and table.size(marks) >= 8 then black.MarkedPlayers = {} end
        return
    end
    local changed
    if checks > 0 then
        for id, job in pairs(marks) do
            if black.MarkedPlayers[id] ~= job then changed = true; break end
        end
        if changed then black.MarkedPlayers = marks end
    end
    checks = checks + 1
    black.MarkCheckCnt, black.MarkCheckTimer = checks, Now()
    if MG.Info then
        local status = checks == 1 and '' or (changed and '，发现变更，已更新头标表格！' or '，未发现变更，维持表格不变！')
        MG.Info('第' .. checks .. '次头标检测完成' .. status, false, true)
    end
    if checks >= 3 then
        black.allMarkFind = true
        if MG.Info then MG.Info('3次检测完成, 终止检测！', false, true) end
    end
end

local function lineSources(frame, kefka, count)
    local tethers = blackHoleTethers(frame)
    if #tethers < count then return end
    local sources, seen = {}, {}
    local dir = kefka.pos.h + math.pi
    for i = 1, 8 do
        local angle = MG.SetHeading2Pi(dir - (i - 1) * math.pi / 4)
        for _, tether in ipairs(tethers) do
            local hole = frame.holes[tether.sourceid]
            if not seen[hole.id] then
                local heading = TensorCore.getHeadingToTarget(DM.Center, hole.pos)
                if MG.IsSameDirection(MG.SetHeading2Pi(heading), angle, 0.1) then
                    sources[#sources + 1], seen[hole.id] = hole, true
                end
            end
        end
    end
    if #sources >= count then return sources end
end

local function lineTarget(hole)
    local tethers = Argus and Argus.getTethersOnEnt and Argus.getTethersOnEnt(hole.id)
    for _, tether in pairs(tethers or empty) do
        if tether.type == 84 then return currentEntity(tether.partnerid) end
    end
end

local function doubleLineGuide(kefka, positions, player)
    local mid = MG.GetMidPos(positions[1], positions[2])
    if TensorCore.getDistance2d(DM.Center, mid) >= 2 then return mid end
    if not kefka or not finite(kefka.pos.h) or not player then return end
    local left = TensorCore.getPosInDirection(DM.Center, kefka.pos.h + math.pi / 2, 12)
    local right = TensorCore.getPosInDirection(DM.Center, kefka.pos.h - math.pi / 2, 12)
    if TensorCore.getDistance2d(player.pos, left) < TensorCore.getDistance2d(player.pos, right) then return left end
    return right
end

local function guideTakeLine(data, frame, route, name)
    local black, kefkaID = data.BlackHolds, data.Kefka and data.Kefka.id
    local party = MG.Party
    local wave = tonumber(name:match('^P3BlackHoleAppear(%d)') or name:match('^P3BlackHole(%d)_'))
    local ids = black and black.Object and black.Object[wave]
    if not ids or not party then return end
    frame = currentBlackHoles(ids, frame)
    local slot = MG.DancingMad.CurrentState or name
    local marks = black.MarkedPlayers or empty
    local head, tail, fix, isDouble = route.marks, name == 'P3BlackHole4_1', route.fix, route.double
    local sources = black.sourceObject[slot]
    if not sources or #sources < #head then
        local boss = getLiveEntity(kefkaID, 'P3Line', 'kefka')
        if boss and finite(boss.pos.h) then black.sourceObject[slot] = lineSources(frame, boss, #head) end
        return
    end
    local guide, pickup, doublePos = {}, {}, {}
    local doubleJob, doublePlayer
    for i, key in ipairs(head) do
        local marker = MG.HeadMark[key]
        local job = marks[marker]
        if job then
            local hole = sources[i] and frame.holes[sources[i].id]
            if not hole then
                if MG.LogOnce then MG.LogOnce('P3Line', 'missing_source_' .. tostring(slot) .. '_' .. i, '接线指路等待：黑洞实体不完整') end
                return
            end
            local player = getLiveEntity(party[job] and party[job].id, 'P3Line', 'player_' .. job)
            if not player then return end
            local target = lineTarget(hole)
            if target and target.id == player.id then
                local direction = TensorCore.getHeadingToTarget(DM.Center, hole.pos)
                if tail then
                    local boss = getLiveEntity(kefkaID, 'P3Line', 'kefka_guide')
                    if not boss or not finite(boss.pos.h) then return end
                    local dir = MG.SetHeading2Pi(direction)
                    local straight = MG.IsSame(MG.SetHeading2Pi(boss.pos.h), dir)
                            or MG.IsSame(MG.SetHeading2Pi(boss.pos.h + math.pi), dir)
                    guide[job] = TensorCore.getPosInDirection(hole.pos, dir - math.pi / 2, straight and 9 or 3.5)
                elseif isDouble then
                    doublePos[#doublePos + 1], doubleJob, doublePlayer = hole.pos, job, player
                else
                    local pos = TensorCore.getPosInDirection(hole.pos, direction - math.pi * 3 / 4, 14.5)
                    black.guideData[slot] = black.guideData[slot] or {}
                    black.guideData[slot][i], guide[job] = pos, pos
                end
            elseif target then
                local otherMark = fix and catchMarkMap[marker]
                if otherMark and target.marker ~= otherMark then
                    local other = marks[otherMark]
                    target = getLiveEntity(other and party[other] and party[other].id, 'P3Line', 'focus_' .. tostring(other))
                end
                if not posOf(target) then return end
                pickup[job] = pickup[job] or {}
                local lines = pickup[job]
                lines[#lines + 1] = { posObj = hole.pos, posPlayer = target.pos, disObj = 3, disPlayer = 2 }
            end
        end
    end
    if isDouble and #doublePos >= 2 then
        -- 仅两线的中点在场中时需要看 Boss 面向。
        local boss = currentEntity(kefkaID)
        guide[doubleJob] = doubleLineGuide(posOf(boss) and boss, doublePos, doublePlayer)
    end
    guideTo(guide)
    if next(pickup) and MG.MultiTakeLine then MG.MultiTakeLine(pickup) end
end

local function drawTowerHeading(data, cfg)
    if not canDraw(cfg) or DM.BeLowState('P3BlackHole4_2') or DM.OverState('P3TowerEnd', true) then return end
    local kefka = getLiveEntity(data.Kefka and data.Kefka.id, 'P3Tower', 'heading_kefka')
    if not kefka or not finite(kefka.pos.h) then return end
    local h = kefka.pos.h
    local heading = h + (cfg.towerHeading == 1 and math.pi or 0)
    local origin = TensorCore.getPosInDirection(kefka.pos, heading + math.pi, 20)
    for i, length in ipairs({ 39.5, 20 }) do
        local arrow = drawer('drawTowerHeading.' .. i, 1, 1, 1, 1, 1)
        if arrow then arrow:addArrow(origin.x, 0, origin.z, heading, length, 0.05, 0.5, 0.5, true) end
    end
    local brush = drawer('drawTowerHeading.3', 1, 0, 0, 1, 0, 0)
    if not brush then return end
    local main = MG.Config and MG.Config.Main
    local flags = main and main.DrawerType
    if flags ~= nil and brush.setRenderFlags and (towerStyle.drawer ~= brush or towerStyle.flags ~= flags) then
        brush:setRenderFlags(flags)
        towerStyle.drawer, towerStyle.flags = brush, flags
    end
    local outer = 5.05
    local inner = outer - (ArgusDrawsPlus and ArgusDrawsPlus.getEnabled() and 0.12 or 0.05)
    for _, offset in ipairs({ -math.pi / 2, math.pi / 2 }) do
        local pos = TensorCore.getPosInDirection(DM.Center, h + offset, 10)
        brush:addDonut(pos.x, MG.drawerY, pos.z, inner, outer)
    end
end

local function drawTowerGather()
    local data, cfg = Data(), Cfg()
    local tower = data and data.TakeTower
    local process = tower and tower.gatherProcess
    if not cfg or not canDraw(cfg) or (process ~= 1 and process ~= 2)
            or DM.BeLowState('P3BlackHole4_2') or DM.OverState('P3TowerEnd') then return end
    local color = tower.GuideTypes and tower.GuideTypes[MG.SelfPos] == takeTowerType.Mid
    local brush = color and DM.greenDrawer or DM.yellowDrawer
    local id = tower[process == 1 and 'firstEntity' or 'secondEntity']
    local member = id and getLiveEntity(id, 'P3TowerGather', process == 1 and 'first' or 'second')
    if brush and member then brush:addCircle(member.pos.x, MG.drawerY, member.pos.z, 6) end
end

local function towerOffsets(tower, h)
    if not tower.Left or not tower.Right then
        tower.Left = TensorCore.getPosInDirection(DM.Center, h - math.pi / 2, 10)
        tower.Right = TensorCore.getPosInDirection(DM.Center, h + math.pi / 2, 10)
    end
    tower.LeftNear = tower.LeftNear or tower.Left
    tower.RightNear = tower.RightNear or tower.Right
end

local function prepareTakeTowerGuides(data, cfg)
    local tower = data.TakeTower
    if not tower or tower.isDps1st ~= nil or not tower.firstEntity or not MG.Party then return end
    local boss = getLiveEntity(data.Kefka and data.Kefka.id, 'P3Tower', 'kefka')
    if not boss or not finite(boss.pos.h) then return end
    local markJob
    for job, member in pairs(MG.Party) do
        if member.id == tower.firstEntity then markJob = job; break end
    end
    if not markJob then
        if MG.LogOnce then
            MG.LogOnce('P3Tower', 'first_target_not_in_party', '踩塔指路等待：第一个分摊目标不在小队快照中',
                    { entityID = tower.firstEntity })
        end
        return
    end
    towerOffsets(tower, boss.pos.h)
    tower.isDps1st, tower.Types, tower.GuideTypes = not supports[markJob], {}, {}
    local reverse, ground = cfg.towerHeading == 1, cfg.towerGround == 1
    for _, job in ipairs(roles) do
        local left
        if supports[job] then left = (job == 'MT' or job == 'H1') ~= (reverse == ground)
        else left = (job == 'D1' or job == 'D3') == reverse end
        local side = left and takeTowerType.Left or takeTowerType.Right
        tower.Types[job] = side
        tower.GuideTypes[job] = ((supports[job] == true) == tower.isDps1st) and side or takeTowerType.Mid
    end
end

local function towerShare(data)
    local tower = data.TakeTower
    if not tower then return end
    local index = (tower.boomCount or 0) + 1
    if index > 2 then return end
    if index == 1 and tower.isDps1st ~= nil then
        for job in pairs(tower.GuideTypes or empty) do
            if (not supports[job]) == tower.isDps1st then
                local near = nearByType[(tower.Types or empty)[job]]
                if near then tower.GuideTypes[job] = near end
            end
        end
    end
    tower.boomCount, tower.gatherProcess = index, 0
    local id = tower[index == 1 and 'firstEntity' or 'secondEntity']
    local pos = posOf(currentEntity(id))
    if not pos then
        if MG.LogOnce then
            MG.LogOnce('P3Tower', 'missing_boom_target_' .. index, '顶起AOE位置快照失败：结算时目标实体不可用',
                    { index = index, entityID = id })
        end
        return
    end
    tower.boomPos = tower.boomPos or {}
    tower.boomPos[index] = { x = pos.x, y = pos.y or 0, z = pos.z }
    if MG.Log then MG.Log('P3Tower', '顶起AOE位置快照', { index = index, entityID = id, x = pos.x, z = pos.z }) end
end

local function stampTower(data, entityID)
    local tower = data.TakeTower
    if not tower then return end
    tower.stampCnt = (tower.stampCnt or 0) + 1
    if tower.stampCnt < 3 then
        local side = (tower.stampData or empty)[entityID]
        if side then
            for job, takeType in pairs(tower.GuideTypes or empty) do
                if takeType == side and (supports[job] == true) == tower.isDps1st then
                    tower.GuideTypes[job] = takeTowerType.Mid
                elseif takeType == nearByType[side] then
                    tower.GuideTypes[job] = side
                end
            end
        elseif MG.Log then
            MG.Log('Stamp', '当前跺脚踩踏位置计算失败: stampCnt = ' .. tower.stampCnt)
        end
    end
    if tower.stampCnt == 4 then DM.ChangeState('P3TowerEnd') end
end

local putOffsets = { MT = -1, H1 = -1, ST = 1, H2 = 1, D1 = 3, D3 = 3, D2 = -3, D4 = -3 }
local function guideTowerPut(data, cfg, first)
    local mode, tower = cfg.takeTowerType, data.TakeTower
    if not cfg.guide or (mode ~= 2 and mode ~= 3) or not tower or not MG.Party then return end
    local key = first and 'Put1Pos' or 'Put2Pos'
    local old = tower[key]
    if old and table.size(old) >= 8 then guideTo(old); return end
    for _, job in ipairs(roles) do if not MG.Party[job] then return end end
    local heading
    if not (first and mode == 2) then
        local boss = getLiveEntity(data.Kefka and data.Kefka.id, 'P3Tower', first and 'put1_kefka' or 'put2_kefka')
        if not boss or not finite(boss.pos.h) then return end
        heading = boss.pos.h + (cfg.towerHeading == 1 and math.pi or 0)
    end
    local positions = {}
    for _, job in ipairs(roles) do
        if not heading then positions[job] = DM.Center
        elseif first or mode == 2 then
            positions[job] = TensorCore.getPosInDirection(DM.Center, heading + (supports[job] and 0 or math.pi), first and 9 or 8)
        else
            local offset = putOffsets[job]
            if supports[job] and cfg.towerGround ~= 1 then offset = -offset end
            positions[job] = TensorCore.getPosInDirection(DM.Center, heading + offset * math.pi / 4, 13)
        end
    end
    tower[key] = positions
    guideTo(positions)
end

local function guideTowerFinal(data, cfg)
    local tower = data.TakeTower
    if not cfg.guide or not tower then return end
    if tower.isDps1st ~= nil then
        tower.GuidePos = tower.GuidePos or {}
        for job, kind in pairs(tower.GuideTypes or empty) do
            tower.GuidePos[job] = kind == takeTowerType.Mid and DM.Center or tower[towerByType[kind]]
        end
    end
    guideTo(tower.GuidePos)
end

local function autoTargetEx(data, cfg)
    if not cfg.autoTargetEx or not data.ExDeath or not validID(data.ExDeath.id) or not Player or not Player.SetTarget then return end
    local player = currentPlayer()
    if not player or not validID(player.id) or not TensorCore.getBuff then return end
    local buff = TensorCore.getBuff(player.id, 1602) or TensorCore.getBuff(player.id, 1603)
    if not buff or not finite(buff.duration) or buff.duration > 10 then return end
    local target = TensorCore.mGetTarget and TensorCore.mGetTarget()
    if not target or target.id ~= data.ExDeath.id then Player:SetTarget(data.ExDeath.id) end
end

local channelBoss = { [49890] = 'Chaos', [49891] = 'ExDeath' }
local blackHoleCast = {
    [1] = 'P3BlackHole1_1', [3] = 'P3BlackHole1_2', [6] = 'P3BlackHole2_1', [9] = 'P3BlackHole2_2',
    [12] = 'P3BlackHole2_3', [15] = 'P3BlackHole3_1', [18] = 'P3BlackHole3_2', [21] = 'P3BlackHole3_3',
    [23] = 'P3BlackHole4_1', [24] = 'P3BlackHole4_2',
}
local timedChannels = { [47854] = 'LookUponMe', [47873] = 'DamningEdict', [47846] = 'SlapHappy', [47847] = 'SlapHappy' }

function Dmu_P3.OnEntityChannel(entityID, spellID)
    local data, cfg = Data(), Cfg()
    if not data or not cfg then return end
    local key = channelBoss[spellID]
    local shape = timedChannels[spellID] and data[timedChannels[spellID]]
    if key and validID(entityID) then
        data[key] = currentEntity(entityID) or { id = entityID }
        if DM.OverState('P3UltimaBlaster', true) and DM.ClearMarks then DM.ClearMarks() end
    elseif spellID == 47845 and validID(entityID) then
        -- 放大仅由大凯夫卡真身读条，早于第一次响亮亮耳光确立真身 ID。
        data.Kefka = currentEntity(entityID) or { id = entityID }
    elseif shape then
        shape.OnDraw, shape.Timer, shape.CasterId, shape.SkillId = true, Now(), entityID, spellID
        if timedChannels[spellID] == 'SlapHappy' and validID(entityID) then
            data.Kefka = currentEntity(entityID) or { id = entityID }
        end
    elseif (spellID == 47869 or spellID == 47870) and data.Implosion then
        data.Implosion.Timer, data.Implosion.OnDraw, data.Implosion.skillId = Now(), true, spellID
    elseif spellID == 47891 and data.WacuumWave then
        data.WacuumWave.Timer, data.WacuumWave.Start = Now(), true
        if data.LockFace then data.LockFace.onDoing = true end
    elseif spellID == 47890 and data.Elements and DM.InState('P3ElementsStart') then
        data.Elements.bigCircleTimer, data.Elements.exCasting = Now(), true
    elseif spellID == 47881 and data.ThunderIII then
        data.ThunderIII.Timer, data.ThunderIII.Start = Now(), true
    elseif spellID == 47872 and data.UmbraSmash then
        data.UmbraSmash.Timer, data.UmbraSmash.Start = Now(), true
    elseif (spellID == 50545 or spellID == 50546) and DM.BeLowState('P3BlackHoleStart') then
        DM.ChangeState('P3BlackHoleStart')
    elseif spellID == 47889 and canDraw(cfg) and DM.OverState('P3TowerEnd', true) then
        if cfg.moveEffect == 1 then
            local player = currentPlayer()
            if player and player.id and AnyoneCore and GUI then
                AnyoneCore.addTimedWorldTextOnEnt(6000, 'Move', player.id,
                        GUI:ColorConvertFloat4ToU32(1, 1, 1, 1), true, 1.5, 2.5)
            end
        elseif Argus and Argus.addPlayerMarker then
            Argus.addPlayerMarker(225)
        end
    end
end

function Dmu_P3.OnEntityCast(entityID, spellID)
    local data, cfg = Data(), Cfg()
    if not data or not cfg then return end
    if spellID == 47858 and DM.BeLowState('P3ElementsStart') then
        DM.ChangeState('P3ElementsStart')
    elseif spellID == 47843 and validID(entityID) and data.UltimaBlaster then
        local lines = data.UltimaBlaster.Lines
        for _, line in ipairs(lines) do if line.id == entityID then return end end
        local entity = currentEntity(entityID)
        if not entity and MG.LogOnce then
            MG.LogOnce('P3UltimaBlaster', 'pending_line_' .. tostring(entityID), '终极双线实体尚未可用，已保留ID等待后续帧')
        end
        lines[#lines + 1] = entity or { id = entityID }
    elseif spellID == 47868 and data.BlackHolds then
        local black = data.BlackHolds
        black.CastCnt = (black.CastCnt or 0) + 1
        local state = blackHoleCast[black.CastCnt]
        if state then DM.ChangeState(state) end
    elseif spellID == 47875 then
        towerShare(data)
    elseif spellID == 47856 then
        stampTower(data, entityID)
    elseif spellID == 47878 then
        DM.ChangeState('P3End')
        Dmu_P3.ReleaseFace(true)
    end
end

function Dmu_P3.OnAOECreate(aoe)
    local data, cfg = Data(), Cfg()
    local tower = data and data.TakeTower
    if not cfg or not tower or not aoe then return end
    if aoe.aoeID == 47885 then
        local events = tower.aoeCache or {}
        tower.aoeCache = events
        events[#events + 1] = aoe
        local state = #events <= 8 and 'P3AoePut1' or 'P3AoePut2'
        if DM.BeLowState(state) then DM.ChangeState(state) end
        if canDraw(cfg) and MG.CreateDrawer and finite(aoe.x) and finite(aoe.z) and finite(aoe.aoeLength) and finite(aoe.duration) then
            local brush = MG.CreateDrawer(1, 0, 0, 1, 0, 0)
            if not brush then return end
            local main = MG.Config and MG.Config.Main
            if main and main.DrawerType ~= nil and brush.setRenderFlags then brush:setRenderFlags(main.DrawerType) end
            local radius = aoe.aoeLength
            brush:addTimedDonut(1000 * aoe.duration, aoe.x, MG.drawerY, aoe.z, radius - 0.05, radius, 0, true)
        end
    elseif aoe.aoeID == 47856 and validID(aoe.entityID) and finite(aoe.x) and finite(aoe.z) then
        if not tower.Left or not tower.Right then
            local kefka = getLiveEntity(data.Kefka and data.Kefka.id, 'P3Tower', 'stamp_kefka')
            if not kefka or not finite(kefka.pos.h) then return end
            towerOffsets(tower, kefka.pos.h)
        end
        local left = TensorCore.getDistance2d(aoe, tower.Left)
        local right = TensorCore.getDistance2d(aoe, tower.Right)
        if not finite(left) or not finite(right) then return end
        tower.stampData = tower.stampData or {}
        tower.stampData[aoe.entityID] = left < right and takeTowerType.Left or takeTowerType.Right
    end
end

function Dmu_P3.OnMarkerAdd(entityID, markerID)
    local data, cfg = Data(), Cfg()
    if not data or not cfg or not validID(entityID) then return end
    local ultima, tower = data.UltimaBlaster, data.TakeTower
    if markIndex[markerID] and ultima then
        for job, member in pairs(MG.Party or empty) do
            if member.id == entityID then ultima.Markers[job] = markerID; break end
        end
        if ultima.StartTimer == 0 then ultima.StartTimer = Now() end
    elseif markerID == 161 and tower and DM.OverState('P3BlackHole4_2', true) then
        if not tower.firstEntity then tower.firstEntity, tower.gatherProcess = entityID, 1
        else tower.secondEntity, tower.gatherProcess = entityID, 2 end
        prepareTakeTowerGuides(data, cfg)
    end
end

-- 由上一轮激光的结算阶段区分轮次，漏掉一整轮也不能错用下一轮实体。
local blackHoleWave = { P3BlackHoleStart = 1, P3BlackHole1_2 = 2, P3BlackHole2_3 = 3, P3BlackHole3_3 = 4 }

function Dmu_P3.OnEntityAdd(entityID, _, contentID)
    local data = Data()
    local black = data and data.BlackHolds
    if not Cfg() or not black or contentID ~= 8343 or not validID(entityID) then return end
    if black.seen[entityID] then return end
    black.seen[entityID] = true
    local wave = blackHoleWave[stateName()]
    if not wave or black.closed[wave] then return end
    local batch = black.pending
    if not batch or batch.wave ~= wave then
        batch = { wave = wave, start = Now(), ids = {}, count = 0 }
        black.pending = batch
    end
    batch.ids[entityID], batch.count = true, batch.count + 1
end

local function resolveBlackHoles()
    local data = Data()
    local black = data and data.BlackHolds
    local batch = black and black.pending
    if not batch then return end
    local wave = batch.wave
    if TimeSince(batch.start) > 1500 or batch.count > 11 or blackHoleWave[stateName()] ~= wave then
        black.pending, black.closed[wave] = nil, true
        if MG.LogOnce then
            MG.LogOnce('P3BlackHole', 'incomplete_' .. wave, '本轮黑洞未能确认，已清除待解析实体',
                    { wave = wave, events = batch.count })
        end
    elseif batch.count == 11 then
        local frame = currentBlackHoles(batch.ids, nil, batch.start + 1501)
        if frame.count ~= 11 then return end
        black.pending, black.closed[wave] = nil, true
        black.wave, black.Object[wave] = wave, batch.ids
        if MG.Info then MG.Info('第' .. wave .. '轮黑洞') end
        DM.ChangeState('P3BlackHoleAppear' .. wave)
        return frame
    end
end

local function buildElementGuides(elements, cfg, reads)
    if not (posOf(elements.Fire) and posOf(elements.Water) and posOf(elements.Wind)) or not MG.Party then return end
    if elements.Guide1 and elements.Guide2 and table.size(elements.Guide1) >= 8 and table.size(elements.Guide2) >= 8 then
        if cfg.guide then guideTo(elements.exCasting and elements.Guide2 or elements.Guide1) end
        return
    end
    local owners = {}
    for job, member in pairs(MG.Party) do
        local buff = getElementBuff(reads, member.id, 1600)
        if buff and finite(buff.duration) then
            if elements.LongBuff == 0 or elements.ShortBuff == 0 then
                elements.LongBuff, elements.ShortBuff = 1600, 1601
                if buff.duration <= 30 then elements.LongBuff, elements.ShortBuff = 1601, 1600 end
            end
            owners[#owners + 1] = job
        end
    end
    if #owners ~= 2 or not MG.Party.MT or not validID(MG.Party.MT.id) or table.size(MG.Party) < 8 then return end
    local priority = priorityIndices(cfg.fireBuffOrder)
    table.sort(owners, function(a, b)
        local left, right = priority[a] or math.huge, priority[b] or math.huge
        if left == right then return a < b end
        return left < right
    end)
    local dir = TensorCore.getHeadingToTarget(DM.Center, elements.Fire.pos)
    local chaos = TensorCore.getPosInDirection(DM.Center, dir, 19)
    local exdeath = TensorCore.getPosInDirection(DM.Center, dir + math.pi, 19)
    local gather = TensorCore.getPosInDirection(DM.Center, dir, 17)
    local before, after = {}, {}
    for job in pairs(MG.Party) do after[job] = gather end
    after[owners[1]] = TensorCore.getPosInDirection(DM.Center, dir + math.pi / 4, 10)
    after[owners[2]] = TensorCore.getPosInDirection(DM.Center, dir - math.pi / 4, 10)
    for job, pos in pairs(after) do before[job] = pos end
    local mtEx = TensorCore.hasBuff and TensorCore.hasBuff(MG.Party.MT.id, 4194)
    before.MT, before.ST = mtEx and exdeath or chaos, mtEx and chaos or exdeath
    elements.exPull, elements.chaosPull, elements.gather = exdeath, chaos, gather
    elements.FireBuff, elements.Guide1, elements.Guide2 = owners, before, after
end

local function elementsStart(data, cfg, reads)
    local elements = data.Elements
    if not elements then return end
    local short = elements.ShortBuff
    if short and short > 0 and not anyHasElementBuff(reads, short) then DM.ChangeState('P3ElementsBuff1') end
    readElementObjects(elements)
    buildElementGuides(elements, cfg, reads)
end

local function firstElementBuff(data, _, reads)
    local long = data.Elements and data.Elements.LongBuff
    if long and long > 0 and not anyHasElementBuff(reads, long) then DM.ChangeState('P3ElementsBuff2') end
end

local kickDirections = {
    { MT = -3, H1 = -1, H2 = 1, ST = 3, D3 = -3, D1 = -1, D2 = 1, D4 = 3 },
    { MT = 0, H1 = -2, H2 = 2, ST = 0, D3 = -2, D1 = 0, D2 = 0, D4 = 2 },
    { MT = 0, H1 = 0, H2 = 0, ST = 0, D3 = 0, D1 = 0, D2 = 0, D4 = 0 },
}
local longKick = { ST = 15, D2 = 15, MT = 5, D1 = 5 }

local function vacuumWave(data, cfg)
    local wave = data.WacuumWave
    if not wave or not wave.Start or not wave.Timer or wave.Timer == 0 then return end
    local elapsed = TimeSince(wave.Timer)
    if elapsed < 7700 then
        if not cfg.guide and (not canDraw(cfg) or elapsed <= 4000) then return end
        local boss = getLiveEntity(data.ExDeath and data.ExDeath.id, 'P3VacuumWave', 'exdeath')
        if not boss then return end
        local directions = kickDirections[cfg.kickType]
        if cfg.guide and directions and MG.Party and not (wave.BeforeKick and wave.AfterKick) then
            local before, after = {}, {}
            local h = TensorCore.getHeadingToTarget(boss.pos, DM.Center)
            for job in pairs(MG.Party) do
                local offset = directions[job]
                if offset then
                    local direction = h + math.pi * offset / 8
                    local length = cfg.kickType == 3 and 15 or cfg.kickType == 2 and (longKick[job] or 12) or 12
                    before[job] = TensorCore.getPosInDirection(boss.pos, direction, 4)
                    after[job] = TensorCore.getPosInDirection(boss.pos, direction, length)
                end
            end
            if next(before) then wave.BeforeKick, wave.AfterKick = before, after end
        end
        if canDraw(cfg) and elapsed > 4000 and DM.greenDrawer then
            local pos = posOf(currentPlayer())
            if pos then
                DM.greenDrawer:addArrow(pos.x, MG.drawerY, pos.z, TensorCore.getHeadingToTarget(boss.pos, pos), 9.6, 0.2, 0.4, 0.2, true)
            end
        end
        if cfg.guide then guideTo(wave.BeforeKick) end
    elseif elapsed < 12700 then
        if canDraw(cfg) and MG.OnCurrentPartyDo then
            local brush = drawer('Dmu_P3.Update.3', 0.1, 0.5, 0, 0.1, 2, 0.1)
            if brush then
                MG.OnCurrentPartyDo(function(_, member)
                    local pos = posOf(member)
                    if pos then brush:addCircle(pos.x, MG.drawerY, pos.z, 6) end
                end)
            end
        end
        if cfg.guide then guideTo(wave.AfterKick) end
    end
end

local function secondElementBuff(data, cfg)
    if MG.IsAnyMemberHasBuff and MG.IsAnyMemberHasBuff(1052) then DM.ChangeState('P3UltimaBlaster') end
    local jump = data.UmbraSmash
    if jump then
        local elapsed = jump.Start and TimeSince(jump.Timer) or 0
        if canDraw(cfg) and elapsed < 5400 then
            local farthest, pos
            local aiming = elapsed < 30
            if aiming or not jump.drawPos then farthest = farthestFromChaos(data) end
            if farthest and aiming then jump.LeadPlayer = jump.LeadPlayer or farthest; pos = farthest.pos
            elseif not aiming then jump.drawPos = jump.drawPos or farthest and farthest.pos; pos = jump.drawPos end
            if pos then
                local brush = drawer(aiming and 'Dmu_P3.Update.1' or 'Dmu_P3.Update.2', 1, 0, 0, 0.3, 2, 10)
                if brush then brush:addCircle(pos.x, MG.drawerY, pos.z, 19) end
            end
        end
        if not jump.LeadEnd then
            local pos = data.Elements and data.Elements.exPull
            if elapsed > 300 then jump.LeadEnd = true
            elseif cfg.guide and pos and MG.FrameDirect
                    and (cfg.superJump == 1 and MG.SelfPos == 'D3' or cfg.superJump == 2 and MG.SelfPos == 'D4') then
                MG.FrameDirect(pos.x, pos.z)
            end
        end
    end
    vacuumWave(data, cfg)
end

local function ultimaBlaster(data, cfg)
    local ultima = data.UltimaBlaster
    if not ultima then return end
    if ultima.StartTimer and ultima.StartTimer ~= 0 and TimeSince(ultima.StartTimer) > 14000 then
        DM.ChangeState('P3BlackHolePre')
    end
    if not cfg.guide and not canDraw(cfg) then return end
    local lines, marks = ultima.Lines, ultima.Markers
    if not ultima.DrawData and lines[1] and lines[2] and next(marks) then
        local first = getLiveEntity(lines[1].id, 'P3UltimaBlaster', 'line_1')
        local second = getLiveEntity(lines[2].id, 'P3UltimaBlaster', 'line_2')
        if first and second then
            local dir = TensorCore.getHeadingToTarget(DM.Center, first.pos)
            local sign = MG.GetClock(first.pos, second.pos) and 1 or -1
            local positions = {}
            for i = 1, 8 do
                local heading = dir + sign * (i - 1) * math.pi / 4
                positions[i] = { from = TensorCore.getPosInDirection(DM.Center, heading, 20),
                    target = TensorCore.getPosInDirection(DM.Center, heading + math.pi + sign * math.pi / 8, 19) }
            end
            ultima.DrawData = positions
        end
    end
    if not ultima.DrawData then return end
    ultima.GuideData, ultima.guideMarkerByJob = ultima.GuideData or {}, ultima.guideMarkerByJob or {}
    for job, member in pairs(MG.Party or empty) do
        local marker = marks[job]
        local entry = ultima.DrawData[markIndex[marker]]
        if cfg.guide and ultima.guideMarkerByJob[job] ~= marker then
            ultima.GuideData[job] = entry and entry.target
            ultima.guideMarkerByJob[job] = marker
        end
        if canDraw(cfg) and entry then
            local pos = posOf(currentEntity(member.id))
            local brush = pos and drawer('Dmu_P3.Update.4', 0, 0.5, 1, 0.3, 2, 1.5)
            if brush then
                local from = entry.from
                brush:addRect(from.x, MG.drawerY, from.z, 40, 10, TensorCore.getHeadingToTarget(from, pos))
            end
        end
    end
    if cfg.guide then guideTo(ultima.GuideData) end
end

local function prioritySelfMark(mark, cfg, player)
    local buff = getBuffType(player)
    local group = markGroup[buff]
    if not group or not MG.Party or not TensorCore.hasBuff then return end
    local same, priority = {}, priorityIndices(cfg.markOrderSelf)
    for job, member in pairs(MG.Party) do
        if validID(member.id) and TensorCore.hasBuff(member.id, buff) then same[#same + 1] = job end
    end
    if #same ~= group.count or not priority[MG.SelfPos] then return end
    table.sort(same, function(a, b)
        local left, right = priority[a] or math.huge, priority[b] or math.huge
        if left == right then return a < b end
        return left < right
    end)
    for i, job in ipairs(same) do
        if job == MG.SelfPos then
            local label = group.command .. i
            SendTextCommand('/mk ' .. label .. ' <me>')
            if MG.Info then MG.Info('当前为优先级摇号模式，计算结果为：' .. label) end
            mark.Finish = true
            return
        end
    end
end

local function markParty(mark, cfg)
    if not MG.Party or not MG.MarkParty then return end
    local buffs, counters, plan, seen = {}, {}, {}, {}
    local order = cfg.markOrder or roles
    if #order ~= 8 then return end
    for _, job in ipairs(order) do
        local member = MG.Party[job]
        local buff = getBuffType(member)
        local group = markGroup[buff]
        if not group or seen[member.id] then return end
        local offset = counters[buff] or 0
        local first = MG.HeadMark[group.first]
        if not first or offset >= group.count then return end
        buffs[job], counters[buff], seen[member.id] = buff, offset + 1, true
        plan[#plan + 1] = { member = member, id = first + offset }
    end
    for _, entry in ipairs(plan) do
        MG.MarkParty(entry.id, entry.member.id)
        if MG.IsVideo and MG.IsVideo() then
            MG.Info('对' .. entry.member.name .. '标注了“' .. MG.GetHeadMarkCN(entry.id) .. '”标记。')
        end
    end
    mark.BuffTypeMap, mark.MarkCnt, mark.Finish = buffs, counters, true
end

local function markPlayers(data, cfg, _, _, fill)
    local mark, mode = data.Mark, cfg.markType
    if not mark or mark.Finish then return end
    if mode == 5 then fill(); return end
    if mode == 3 then markParty(mark, cfg); return end
    if mode ~= 2 and mode ~= 4 then return end
    if cfg.delayMark and not mark.AnyHasMark and MG.OnCurrentPartyDo then
        MG.OnCurrentPartyDo(function(_, member)
            if validID(member.marker) then mark.AnyHasMark = true; return true end
        end)
    end
    if cfg.delayMark and not mark.AnyHasMark then return end
    local player = currentPlayer()
    if mode == 4 then prioritySelfMark(mark, cfg, player); return end
    if mark.JobDelay == nil then
        local index = priorityIndices(MG.JobPosName)[MG.SelfPos]
        if not index then return end
        mark.JobDelay = (index - 1) * 200
    end
    if not mark.JobDelayTimer or mark.JobDelayTimer == 0 then mark.JobDelayTimer = Now()
    elseif TimeSince(mark.JobDelayTimer) > mark.JobDelay then markSelfMacro(mark, player) end
end

local function firstTowerPut(data, cfg)
    local mark, mode = data.Mark, cfg.markType
    if mode and mode ~= 1 and mark and not mark.Finish2 and DM.ClearMarks then
        local player = currentPlayer()
        local marker = player and player.marker or Player and Player.marker
        if validID(marker) then
            DM.ClearMarks()
            mark.Finish2 = true
        end
    end
    guideTowerPut(data, cfg, true)
end

local function towerEnd(data, cfg)
    local positions = data.TakeTower and data.TakeTower.boomPos
    if canDraw(cfg) and DM.redDrawer and positions and positions[1] and positions[2] then
        for _, pos in ipairs(positions) do
            if finite(pos.x) and finite(pos.z) then DM.redDrawer:addCircle(pos.x, MG.drawerY, pos.z, 6) end
        end
    end
end

local holeRoutes = {
    P3BlackHoleAppear1 = { marks = { 'Attack1' }, alternate = { 'Attack2' }, option = 'takeLineAttack12' },
    P3BlackHole1_1 = { marks = { 'Attack1', 'Attack2' }, alternate = { 'Attack1', 'Attack1' }, option = 'takeLineAttack12' },
    P3BlackHoleAppear2 = { marks = { 'Attack1', 'Attack2', 'Attack3' } },
    P3BlackHole2_1 = { marks = { 'Bind1', 'Attack2', 'Attack3' }, fix = true },
    P3BlackHole2_2 = { marks = { 'Bind1', 'Bind2', 'Attack3' }, fix = true },
    P3BlackHoleAppear3 = { marks = { 'Bind1', 'Bind2', 'Bind3' } },
    P3BlackHole3_1 = { marks = { 'Stop1', 'Bind2', 'Bind3' }, fix = true },
    P3BlackHole3_2 = { marks = { 'Stop1', 'Stop2', 'Bind3' }, fix = true },
    P3BlackHoleAppear4 = { marks = { 'Stop1', 'Stop2' }, alternate = { 'Stop2', 'Stop2' }, option = 'takeLineStop22' },
    P3BlackHole4_1 = { marks = { 'Stop2' }, alternate = { 'Stop1' }, option = 'takeLineStop22' },
}
local handlers = {
    P3ElementsStart = elementsStart, P3ElementsBuff1 = firstElementBuff, P3ElementsBuff2 = secondElementBuff,
    P3UltimaBlaster = ultimaBlaster, P3BlackHoleStart = markPlayers, P3BlackHole4_2 = firstTowerPut,
    P3AoePut1 = guideTowerPut, P3AoePut2 = guideTowerFinal, P3TowerEnd = towerEnd,
}
for state, route in pairs(holeRoutes) do
    handlers[state] = function(data, cfg, _, frame)
        if not cfg.guide then return end
        local marks = route.option and cfg[route.option] and route.alternate or route.marks
        guideTakeLine(data, frame, { marks = marks, fix = route.fix, double = marks[2] ~= nil and marks[1] == marks[2] }, state)
    end
end
local stages = { 'P3ElementsBuff1', 'P3ElementsBuff2', 'P3UltimaBlaster', 'P3BlackHoleStart' }
local towerStages = { 'P3BlackHole4_2', 'P3AoePut1', 'P3AoePut2', 'P3TowerEnd' }

local function bigCircle(data, cfg)
    local elements = data.Elements
    if not elements or not elements.bigCircleTimer or elements.bigCircleTimer <= 0 then return end
    if TimeSince(elements.bigCircleTimer) >= 8500 then elements.bigCircleTimer = 0; return end
    if not canDraw(cfg) or not DM.purpleDrawer then return end
    local boss = getLiveEntity(data.ExDeath and data.ExDeath.id, 'P3Elements', 'big_circle_boss')
    if boss then DM.purpleDrawer:addCircle(boss.pos.x, MG.drawerY, boss.pos.z, 15) end
end

function Dmu_P3.Update()
    local data, cfg = Data(), Cfg()
    if not data or not cfg then Dmu_P3.ReleaseFace(true); return end
    local holes = resolveBlackHoles()
    getBoss(data)
    lockFaceCheck(data, cfg)
    loadMarkPlayer(data.BlackHolds)
    drawThunderIII(data, cfg)
    drawSlapHappy(data, cfg)
    drawTimedShapes(data, cfg)
    holes =     drawBlackHole(holes)
    drawImplosion(data, cfg)
    guideSlapHappy(data, cfg)
    drawTowerHeading(data, cfg)
    drawTowerGather()
    autoTargetEx(data, cfg)
    prepareTakeTowerGuides(data, cfg)
    bigCircle(data, cfg)
    local reads = {}
    if DM.InState('P3ElementsStart') then dispatch('P3ElementsStart', data, cfg, reads) end
    local elements = data.Elements
    if canDraw(cfg) and elements and not elements.Buff2End and (elements.ShortBuff or 0) > 0
            and (elements.LongBuff or 0) > 0 and DM.OverState('P3ElementsStart', true) and DM.BeLowState('P3ElementsBuff2', true) then
        drawFireWater(elements, elements.Buff1End and elements.LongBuff or elements.ShortBuff, reads)
    end
    for _, state in ipairs(stages) do
        if DM.InState(state) then dispatch(state, data, cfg, reads, holes, markSelfFill) end
    end
    if cfg.guide then
        local state = stateName()
        if holeRoutes[state] and DM.InState(state) then dispatch(state, data, cfg, reads, holes)
        else
            for name in pairs(holeRoutes) do
                if DM.InState(name) then dispatch(name, data, cfg, reads, holes); break end
            end
        end
    end
    for _, state in ipairs(towerStages) do
        if DM.InState(state) then dispatch(state, data, cfg) end
    end
end

function Dmu_P3.Init(dm, m)
    DM, MG = dm, m
    common = m.RaidCommon or dm.RaidCommon
    if not common and sourceDir then
        if not offlineCommon then offlineCommon = assert(loadfile(sourceDir .. '../../MuAiGuideSubs/RaidCommon.lua'))() end
        common = offlineCommon.new(m)
    end
    dispatch = common.createStateDispatcher(handlers)
    holeResolver = common.createPendingEntityResolver({
        filter = 'contentid=8343', timeoutMs = 1501, getModelID = entityModel, allowMissingY = true,
        validPosition = function(pos) return pos.x ~= 0 or pos.z ~= 0 end,
    })
    frameDrawers, towerStyle = {}, {}
    local data = Data()
    local black = data and data.BlackHolds
    if black and not black.seen then
        black.seen, black.closed, black.Object, black.wave, black.temp = {}, {}, {}, 0, nil
        black.sourceObject, black.guideData = {}, {}
    end
    local marks = m.HeadMark or empty
    catchMarkMap = {}
    for _, pair in ipairs({ { 'Bind1', 'Attack1' }, { 'Bind2', 'Attack2' }, { 'Stop1', 'Bind1' }, { 'Stop2', 'Bind2' } }) do
        if marks[pair[1]] then catchMarkMap[marks[pair[1]]] = marks[pair[2]] end
    end
end

return Dmu_P3
