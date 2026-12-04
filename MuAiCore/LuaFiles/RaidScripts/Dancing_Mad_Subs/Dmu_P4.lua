local P4 = { StateName = 'P4' }
local DM, MG, common, dispatch, beamResolver, beamOwner
local frameDrawers, empty = {}, {}
local source = debug and debug.getinfo(1, 'S').source
local sourceDir = source and source:sub(1, 1) == '@' and (source:match('^@(.*[/\\])') or './')
-- 火水绘制在读条结束后须覆盖实际结算的帧级抖动。
local chaosAoeDrawDuration, beamWindow = 5500, 2000

local function Data()
    local pull = MG and MG.DancingMad
    return pull and pull.P4
end

local function active()
    local cfg = MG and MG.Config and MG.Config.DmuCfg
    if cfg and cfg.Enable ~= false and cfg.P4 and cfg.P4.enable ~= false then return Data(), cfg.P4 end
end

local function finite(n) return type(n) == 'number' and math.abs(n) < math.huge end
local function validID(id) return finite(id) and id > 0 and id % 1 == 0 end
local function object(value) return type(value) == 'table' or type(value) == 'userdata' end
local function position(pos) return object(pos) and finite(pos.x) and finite(pos.z) end
local function point(x, z) return { x = x, y = 0, z = z } end
local center = point(100, 100)
local function count(values)
    local n = 0
    for _ in pairs(values or empty) do n = n + 1 end
    return n
end

local function stateName()
    if DM.StateNames and MG.DancingMad then return DM.StateNames[MG.DancingMad.CurrentState] end
end

local function getEntity(id)
    local query = MG.GetFrameEntity or (TensorCore and TensorCore.mGetEntity)
    if validID(id) and query then return query(id) end
end

local function entityPos(ent)
    if object(ent) and ent.alive ~= false and position(ent.pos) then return ent.pos end
end

local function duration(buff)
    if object(buff) and finite(buff.duration) then return buff.duration end
end

local function canDraw(cfg) return cfg.draw and DM.drawersReady ~= false end
local function guideTo(points)
    if points and next(points) and MG.FrameMultiD then MG.FrameMultiD(points) end
end

local function debugGuideData(eventName, key, msg, guideData, data)
    if MG.LogDebugOnce then
        data = data or {}
        data.count, data.guide = count(guideData), guideData
        MG.LogDebugOnce(eventName, key, msg, data)
    end
end

function P4.ResetState()
    local function eye() return { type = false, Locked = false, wasDraw = false } end
    local function waterFire() return { Guide1 = {}, Guide2 = {}, AoeTimer = 0, Type = false } end
    return {
        MacroSend = false, Chaos = { CurrentIsReal = false, Timer = 0, CastType = 0 },
        ExDeath = { CurrentIsReal = false, Timer = 0, FirstJudge = false, JudgeTimer = 0, DrawTimer = 0 },
        ThunderWater = { ToEye2Timer = 0 }, WaterFire1 = waterFire(), WaterFire2 = waterFire(),
        Eye1 = eye(), Eye2 = eye(), MoveOrStopHasHit = false, StateVfx = {}, Buff = {}, CheckFinish = {},
    }
end

local realVfx = { [2913] = false, [2914] = true, [2915] = false, [2916] = true }
local deathBuffs = { [5543]=true, [5544]=true, [5545]=true, [5546]=true, [454]=true,
    [5464]=true, [1382]=true, [4888]=true, [5542]=true, [4887]=true, [5541]=true }
local chaosBuffs = { [5547]=true, [5548]=true }
local waves = {
    P4ExDeathBuff1 = { 'ExDeath', 1 }, P4ChaosBuff1 = { 'Chaos', 2 },
    P4ExDeathBuff2 = { 'ExDeath', 3 }, P4ChaosBuff2 = { 'Chaos', 4 }, P4ExDeathBuff3 = { 'ExDeath', 5 },
}
local function captureBuffs(data, name)
    local wave = waves[name]
    local current = DM.State and DM.State[name] or name
    if data.CheckFinish[current] then return end
    local timer = data[wave[1]].Timer
    if not finite(timer) or TimeSince(timer) <= 2000 then return end
    local vfx = data.StateVfx[wave[2]]
    local real = realVfx[vfx]
    if real == nil then
        if MG.LogOnce then MG.LogOnce('P4Buff', 'vfx_' .. name, '未获取真假VFX，Buff真假无法写入', { state = name }) end
        return
    end
    if not MG.OnCurrentPartyDo then return end
    local accepted, entries, summary = wave[1] == 'ExDeath' and deathBuffs or chaosBuffs, 0, {}
    MG.OnCurrentPartyDo(function(job, member)
        if not object(member) or member.alive == false or type(member.buffs) ~= 'table' then return end
        local map = data.Buff[job] or {}
        data.Buff[job] = map
        for _, buff in pairs(member.buffs) do
            local id = object(buff) and buff.id
            if accepted[id] and map[id] == nil then
                map[id] = real
                entries = entries + 1
                local item = tostring(id) .. '=' .. tostring(real)
                summary[job] = summary[job] and (summary[job] .. ',' .. item) or item
            end
        end
    end)
    if entries == 0 then
        if MG.LogOnce then MG.LogOnce('P4Buff', 'empty_' .. name, '本轮没有缓存到任何新Buff', { state = name, vfx = vfx }) end
        return
    end
    data.CheckFinish[current] = true
    if wave[2] == 5 then data.MacroReady = true end
    if MG.LogInfoOnce then
        MG.LogInfoOnce('P4Buff', 'state_' .. tostring(current), 'Buff真假缓存完成', {
            state = name, vfx = vfx, count = entries, buff = summary,
        })
    end
end

local function doSendMacro(data, cfg)
    if not data.MacroReady or type(SendTextCommand) ~= 'function' or not MG.Party then return end
    local lines = { '动静剑：', '雷分散：', '石化眼：', '混沌火：', '动静剑：', '雷分散：', '石化眼：', '混沌水：' }
    local labels = {}
    for _, job in ipairs(MG.JobPosName or empty) do
        local member, map = MG.Party[job], data.Buff[job]
        if member and member.alive ~= false and validID(member.id) and map then
            local jobName = MG.GetJobNameById and MG.GetJobNameById(member.job) or job
            for buffID = 5543, 5548 do
                local real = map[buffID]
                if real ~= nil then
                    local remaining = duration(TensorCore.getBuff(member.id, buffID))
                    if remaining then
                        if buffID == 5543 then
                            local i = remaining > 35 and 7 or 3
                            if not labels[i] then
                                lines[i] = lines[i] .. (real and '真眼，背对点名：' or '假眼，看向点名：')
                                labels[i] = true
                            end
                            lines[i] = lines[i] .. jobName .. ' '
                        elseif buffID == 5544 and real or buffID == 5545 and not real then
                            local i = remaining > 30 and 6 or 2
                            lines[i] = lines[i] .. jobName .. ' '
                        elseif buffID == 5546 then
                            local i = remaining > 30 and 5 or 1
                            lines[i] = lines[i] .. jobName .. (real and ' 停，' or ' 动，')
                        elseif buffID >= 5547 then
                            local i = buffID == 5547 and 4 or 8
                            if not labels[i] then
                                local ring = (buffID == 5548) == real
                                lines[i], labels[i] = lines[i] .. (ring and '全体月环' or '全体钢铁'), true
                            end
                        end
                    end
                end
            end
        end
    end
    local prefix = (cfg.useEcho or MG.IsVideo and MG.IsVideo()) and '/e ' or '/p '
    for i, line in ipairs(lines) do
        if i == 1 then SendTextCommand(prefix .. '-------------------------- 第一轮 -------------------------')
        elseif i == 5 then SendTextCommand(prefix .. '-------------------------- 第二轮 -------------------------') end
        SendTextCommand(prefix .. line)
    end
    SendTextCommand(prefix .. '-------------------------- 宏结束 -------------------------')
    return true
end

local function fifthWave(data, cfg)
    captureBuffs(data, 'P4ExDeathBuff3')
    if cfg.sendMacro and not data.MacroSend and doSendMacro(data, cfg) then data.MacroSend = true end
end

local function releaseEyes(first, second)
    local heldFirst = first and (first.Locked or first.managed)
    local heldSecond = second and (second.Locked or second.managed)
    if not heldFirst and not heldSecond then return true end
    local legacy = first and first.Locked and not first.managed or second and second.Locked and not second.managed
    if not common then return false end
    if not common.unlockFace(legacy == true, legacy == true) then
        -- 接管后由 RaidCommon 记住尚未解开的锁。
        if heldFirst then first.managed, first.releasing = true, true end
        if heldSecond then second.managed, second.releasing = true, true end
        return false
    end
    if first then first.Locked, first.managed, first.releasing, first.LostTimer = false, nil, nil, nil end
    if second then second.Locked, second.managed, second.releasing, second.LostTimer = false, nil, nil, nil end
    return true
end

function P4.ReleaseFace(keepPending)
    local data = Data()
    if not data then return true end
    local ok = releaseEyes(data.Eye1, data.Eye2)
    if ok and not keepPending then
        if data.Eye1 then data.Eye1.LostTimer = nil end
        if data.Eye2 then data.Eye2.LostTimer = nil end
    end
    return ok
end

local function lockFace(eye, a, b, cfg)
    eye.LostTimer = nil
    local time = duration(a or b)
    if eye.Locked or eye.releasing or not (time and time < 1) then return end
    local player = MG.GetPlayer and MG.GetPlayer()
    local here = entityPos(player)
    if not here or not validID(player.id) then return end
    local first, second = eye.Owner[1], eye.Owner[2]
    local p1, p2 = a and entityPos(getEntity(first)), entityPos(getEntity(second))
    local target
    local checkedSecond = a and not b and p2 and validID(second)
    if checkedSecond then b = TensorCore.getBuff(second, 5543) end
    p1, p2 = a and p1, b and p2
    if player.id == first then target = p2
    elseif player.id == second then target = p1
    elseif p1 and p2 then target = point((p1.x + p2.x) / 2, (p1.z + p2.z) / 2)
    else target = p1 or p2 end
    if not target then return b, checkedSecond end
    local direction = TensorCore.getHeadingToTarget(target, here)
    if not finite(direction) then return b, checkedSecond end
    if not eye.type then direction = direction + math.pi end
    local locked, partial = common.lockFace(direction, cfg.harkLock)
    if locked or partial then eye.Locked, eye.managed, eye.releasing = locked, true, partial or nil end
    if locked and MG.Info then MG.Info('P4锁定面向开始，面向：' .. string.format('%.2f', direction)) end
    return b, checkedSecond
end

local function lostEye(eye)
    if not eye.Locked or eye.releasing then return end
    if eye.LostTimer == nil or eye.LostTimer == 0 then eye.LostTimer = Now() end
    if TimeSince(eye.LostTimer) >= 1000 and releaseEyes(eye) and MG.Info then MG.Info('P4锁定面向结束。') end
end

local function eyeBuffs(data, eye, wave)
    local owners = eye.Owner
    local a, b
    if owners and #owners >= 2 then
        if validID(owners[1]) then a = TensorCore.getBuff(owners[1], 5543) end
        if not a and validID(owners[2]) then b = TensorCore.getBuff(owners[2], 5543) end
        return a, b, true
    end
    if not MG.Party then return end
    local found, real = {}, false
    for job, member in pairs(MG.Party) do
        if object(member) and validID(member.id) then
            local buff = TensorCore.getBuff(member.id, 5543)
            local seconds = duration(buff)
            if seconds and seconds < 10 then
                found[#found + 1] = member.id
                if not a then a = buff else b = buff end
                local map = data.Buff[job]
                real = real or (map and map[5543] == true)
                if #found == 2 then break end
            end
        end
    end
    if #found > 0 then eye.Owner, eye.type = found, real == true end
    if #found == 2 and MG.LogDebugOnce then
        local info = { owner = MG.LogEntityList and MG.LogEntityList(found) or found, real = eye.type }
        if wave == 1 then MG.LogDebugOnce('P4Eye', 'owner_1', '第一次石化眼目标缓存', info)
        else MG.LogDebugOnce('P4Eye', 'owner_2', '第二次石化眼目标缓存', info) end
    end
    return a, b, owners ~= nil and #owners > 0 or #found == 2
end

local function drawEye(eye, a, b, checkedSecond, cfg)
    if not canDraw(cfg) or eye.wasDraw or #eye.Owner < 2 then return end
    local first, second = eye.Owner[1], eye.Owner[2]
    if cfg.eyeEffect == 1 then
        if not AnyoneCore or not GUI or not AnyoneCore.addTimedWorldTextOnEnt then return end
        if a and not b and not checkedSecond then b = TensorCore.getBuff(second, 5543) end
        local color = GUI:ColorConvertFloat4ToU32(1, 1, 1, 1)
        local text = eye.type and 'Real' or 'Fake'
        for i, id in ipairs(eye.Owner) do
            local seconds = duration(i == 1 and a or i == 2 and b or nil)
            if seconds then AnyoneCore.addTimedWorldTextOnEnt(seconds * 1000 + 1000, text, id, color, true, 2, 1) end
        end
    else
        local seconds = duration(a or b)
        if not seconds or seconds > 8 or not (Argus and Argus.addMarkerToEntity) then return end
        local mark = eye.type and 680 or 681
        if a then Argus.addMarkerToEntity(first, mark) end
        if a or b then Argus.addMarkerToEntity(second, mark) end
    end
    eye.wasDraw = true
end

local leftTH, leftDPS, rightTH, rightDPS = point(95, 95), point(105, 105), point(105, 95), point(95, 105)
local leftFakeTH, leftFakeDPS = point(98.5, 98.5), point(101.5, 101.5)
local rightFakeTH, rightFakeDPS = point(101.5, 98.5), point(98.5, 101.5)
local eyeFix = {
    { th = leftTH, dps = leftDPS, real = rightTH, fakeTH = leftFakeTH, fakeDPS = leftFakeDPS, offset = point(0.354, -0.354) },
    { th = leftTH, dps = leftDPS, real = rightDPS, fakeTH = leftFakeTH, fakeDPS = leftFakeDPS, offset = point(-0.354, 0.354) },
    { th = rightTH, dps = rightDPS, real = leftTH, fakeTH = rightFakeTH, fakeDPS = rightFakeDPS, offset = point(-0.354, -0.354) },
    { th = rightTH, dps = rightDPS, real = leftDPS, fakeTH = rightFakeTH, fakeDPS = rightFakeDPS, offset = point(0.354, 0.354) },
}
local mmw = {
    { gather = point(100, 106), real = point(100, 110), fake = point(100, 101) },
    { gather = point(100, 94), real = point(100, 90), fake = point(100, 99) },
}
local function firstGroup(job)
    for i, role in ipairs(MG.JobPosName or empty) do if role == job then return i <= 4 end end
end

local function offset(p, delta) return point(p.x + delta.x, p.z + delta.z) end
local origin = point(0, 0)
local function buildEyeGuide(eye, wave, cfg)
    local mode, thunder = cfg.eyeType, eye.thunder
    local template = wave == 1 and eyeFix[thunder]
    if wave == 1 and not template then
        if MG.LogDebugOnce then
            MG.LogDebugOnce('P4Eye', 'waiting_eye1_thunder', '第一次石化眼等待雷类型赋值', {
                hasThunderType = thunder ~= nil, owner = MG.LogEntityList and MG.LogEntityList(eye.Owner) or eye.Owner,
            })
        end
        return
    end
    local points, wanted = {}, mode == 2 and 2 or 8
    local angle, gather
    if mode == 3 and wave == 1 and cfg.baseOnDanger then
        angle = TensorCore.getHeadingToTarget(origin, template.offset)
        gather = TensorCore.getPosInDirection(DM.Center, angle, 6)
    end
    local eyes = eye.Owner
    for job, member in pairs(MG.Party or empty) do
        local id = object(member) and member.id
        local owner, th = id == eyes[1] or id == eyes[2], firstGroup(job)
        if mode == 2 then
            if owner then points[job] = template and offset(center, template.offset) or center end
        elseif mode == 1 and th ~= nil then
            if wave == 1 then
                local base = owner and (eye.type and template.real or th and template.fakeTH or template.fakeDPS)
                        or (th and template.th or template.dps)
                points[job] = offset(base, template.offset)
            elseif owner then
                points[job] = eye.type and point(105, 100) or point(100, th and 98 or 102)
            else
                points[job] = point(100, th and 94 or 106)
            end
        elseif mode == 3 then
            if angle then
                if not owner then points[job] = gather
                elseif th ~= nil then
                    local base = th and template.fakeTH or template.fakeDPS
                    points[job] = eye.type and TensorCore.getPosInDirection(base, angle, 8) or offset(base, template.offset)
                end
            else
                local positions = mmw[wave == 2 and 1 or (thunder == 2 or thunder == 4) and 1 or 2]
                points[job] = owner and (eye.type and positions.real or positions.fake) or positions.gather
            end
        end
    end
    return points, count(points) == wanted
end

local function updateEye(data, cfg, wave)
    local eye = data['Eye' .. wave]
    if not eye then return end
    local a, b, known = eyeBuffs(data, eye, wave)
    if not (a or b) then
        if cfg.autoLook then lostEye(eye) end
        if known then DM.ChangeState(wave == 1 and 'P4WaterFire1' or 'P4WaterFire2') end
        return
    end
    local checkedSecond
    if cfg.autoLook then
        local secondBuff
        secondBuff, checkedSecond = lockFace(eye, a, b, cfg)
        b = secondBuff or b
    end
    if not eye.Owner or #eye.Owner < 2 then return end
    drawEye(eye, a, b, checkedSecond, cfg)
    if not cfg.guide then return end
    local key = wave == 1 and '1' or '2'
    if not eye.GuideReady or eye.GuideMode ~= cfg.eyeType or eye.GuideBase ~= cfg.baseOnDanger then
        local points, ready = buildEyeGuide(eye, wave, cfg)
        if not points then return end
        eye.GuidePos, eye.GuideReady, eye.GuideMode, eye.GuideBase = points, ready, cfg.eyeType, cfg.baseOnDanger
        debugGuideData('P4Eye', 'guide_' .. key, wave == 1 and '第一次石化眼指路数据生成' or '第二次石化眼指路数据生成',
                points, { real = eye.type, thunderType = wave == 1 and eye.thunder or nil })
    elseif MG.LogInfoOnce then
        MG.LogInfoOnce('P4Eye', 'draw_' .. key, wave == 1 and '第一次石化眼指路已激活' or '第二次石化眼指路已激活',
                { count = count(eye.GuidePos) })
    end
    guideTo(eye.GuidePos)
end

local function readThunderWater(data, cfg, wave)
    local player, buff
    if canDraw(cfg) and not data.MoveOrStopHasHit and (not data.HitWave or data.HitWave == wave) then
        player = MG.GetPlayer()
        if player then buff = TensorCore.getBuff(player.id, 5546) end
    end
    local function hasBomb(id)
        if player and player.id == id then return buff ~= nil end
        return TensorCore.hasBuff(id, 5546) == true
    end
    local tw, wantPresent = data.ThunderWater, wave == 2
    local preferred = wantPresent and tw.LastBombJob
    local party = MG.Party or empty
    local member = party[preferred]
    if object(member) and validID(member.id) and hasBomb(member.id) then return true, player, buff end
    for job, member in pairs(party) do
        if object(member) and validID(member.id) and job ~= preferred and hasBomb(member.id) == wantPresent then
            tw.LastBombJob = wantPresent and job or nil
            return true, player, buff
        end
    end
    tw.LastBombJob = nil
    return false, player, buff
end

local function drawStop(data, cfg, wave, player, buff)
    local seconds = duration(buff)
    if not player or not seconds or data.MoveOrStopHasHit then return end
    if not data.HitWave then
        data.HitWave = seconds < 15 and 1 or 2
        return
    end
    local truth = (data.Buff[MG.SelfPos] or empty)[5546]
    if data.HitWave ~= wave or type(truth) ~= 'boolean' then return end
    if cfg.moveEffect == 1 and AnyoneCore and AnyoneCore.addTimedWorldTextOnEnt and GUI then
        AnyoneCore.addTimedWorldTextOnEnt(seconds * 1000 + 1000, truth and 'Stop' or 'Move',
            player.id, GUI:ColorConvertFloat4ToU32(1, 1, 1, 1), true, 1.5, 2.5)
    elseif cfg.moveEffect ~= 1 and seconds < 5.1 and Argus and Argus.addPlayerMarker then
        Argus.addPlayerMarker(truth and 227 or 225)
    else
        return
    end
    data.MoveOrStopHasHit = true
end

local function getDrawer(key, r, g, b, a, width)
    return (MG.GetFrameDrawer or common.getFrameDrawer)(frameDrawers, key, r, g, b, a, width)
end

local thunderTypes = { [5544] = 5545, [5545] = 5544 }
local thunderBuffIDs = { 5544, 5545 }
local function thunderBuff(id, buffs)
    for _, buffID in ipairs(thunderBuffIDs) do
        local seconds = duration(TensorCore.getBuff(id, buffID))
        if seconds and seconds < 10 then
            local truth = buffs[buffID]
            if type(truth) ~= 'boolean' then return end
            return truth and buffID or thunderTypes[buffID]
        end
    end
    return 0
end

local function thunderGuidePoint(job, buffType, disType)
    if buffType == 5544 then
        return point(firstGroup(job) == (disType == 1) and 109 or 91, 100)
    end
    return point(100, firstGroup(job) and 91 or 109)
end

local function thunderIce(tw, points)
    if tw.Guide2Offset then return tw.Guide2Offset end
    local ice = DM.IceType or empty
    if not tw.IceType or (tw.IceType ~= ice.danger13 and tw.IceType ~= ice.danger24) then return end
    local sign = tw.IceType == ice.danger13 and 1 or -1
    local shifted = {}
    for job, pos in pairs(points) do
        local x, z = pos.x - 100, pos.z - 100
        shifted[job] = point(pos.x + sign * z / 9, pos.z + sign * x / 9)
    end
    tw.Guide2Offset = shifted
    debugGuideData('P4ThunderWater', 'guide_wave_2_offset', '第二次雷水冰偏移指路数据生成', shifted, { iceType = tw.IceType })
    return shifted
end

local function updateThunderWater(data, cfg, wave)
    local transition, player, buff = readThunderWater(data, cfg, wave)
    local tw = data.ThunderWater
    if (wave == 1 and transition) or (wave == 2 and not transition) then
        if wave == 1 then
            DM.ChangeState('P4Eye1')
        elseif tw.ToEye2Timer == 0 then
            tw.ToEye2Timer = Now()
        elseif TimeSince(tw.ToEye2Timer) > 1200 then
            DM.ChangeState('P4Eye2')
        end
    end
    MG.LogInfoOnce('P4ThunderWater', 'start_wave_' .. wave, '雷水处理开始', { wave = wave })
    local draw = canDraw(cfg)
    if draw then drawStop(data, cfg, wave, player, buff) end
    local key = 'Guide' .. wave
    local points = cfg.guide and tw[key]
    local building = cfg.guide and not points and {}
    local complete = true
    if draw or building then
        for job, member in pairs(MG.Party or empty) do
            local kind = object(member) and validID(member.id) and thunderBuff(member.id, data.Buff[job] or empty)
            if draw and (kind == 5544 or kind == 5545) then
                local pos = entityPos(getEntity(member.id))
                local drawer = kind == 5545 and DM.cyanDrawer or kind == 5544 and getDrawer('ThunderWater.1', 1, 0.5, 0)
                if pos and drawer then drawer:addCircle(pos.x, MG.drawerY, pos.z, 8) end
            end
            if building then
                if kind then building[job] = thunderGuidePoint(job, kind, cfg.disType) else complete = false end
            end
        end
    end
    if building and complete and next(building) then
        points, tw[key] = building, building
        debugGuideData('P4ThunderWater', 'guide_wave_' .. wave, '雷水指路数据生成', points, { wave = wave })
    end
    if not points or not next(points) then return end
    local shifted = wave == 2 and thunderIce(tw, points)
    guideTo(shifted or points)
    local info = { count = count(shifted or points) }
    if wave == 1 then
        MG.LogInfoOnce('P4ThunderWater', 'draw_wave_1', '第一次雷水指路已激活', info)
    elseif shifted then
        MG.LogInfoOnce('P4ThunderWater', 'draw_wave_2_offset', '第二次雷水偏移指路已激活', info)
    else
        MG.LogInfoOnce('P4ThunderWater', 'draw_wave_2', '第二次雷水指路已激活', info)
    end
end

local function waterFire(data, wave)
    local phase = wave == 1 and data.WaterFire1 or data.WaterFire2
    local truth = (data.Buff[MG.SelfPos] or empty)[5546 + wave]
    if type(truth) == 'boolean' then phase.Type, phase.TypeKnown = truth, true end
    return phase
end

local function waterFire2Points(phase)
    local near, far, _, same = DM.CalcMixPoint(phase.ThunderType, phase.IceType)
    if not position(near) or (same and not position(far)) then return {} end
    local points = {}
    MG.OnCurrentPartyDo(function(job, member)
        local pos = entityPos(member)
        if not pos then return end
        local base = near
        if same and TensorCore.getDistance2d(pos, near) >= TensorCore.getDistance2d(pos, far) then base = far end
        local dir = TensorCore.getHeadingToTarget(DM.Center or center, base)
        if finite(dir) then points[job] = TensorCore.getPosInDirection(DM.Center or center, dir, phase.Type and 2 or 8) end
    end)
    debugGuideData('P4WaterFire', 'guide_2_put', '第二次火水放置后指路数据生成', points, {
        thunderType = phase.ThunderType, iceType = phase.IceType, same = same, type = phase.Type, near = near, far = far,
    })
    return points
end

local function updateWaterFire(data, cfg, wave, put)
    local phase = waterFire(data, wave)
    if put and wave == 1 and (phase.TypeKnown and phase.Type
            or phase.AoeTimer and TimeSince(phase.AoeTimer) > 4700) then
        DM.ChangeState('P4ThunderWater2')
    end
    if put and wave == 2 and (phase.ThunderType == nil or phase.IceType == nil) then
        MG.LogDebugOnce('P4WaterFire', 'waiting_2_put', '第二次火水等待冰雷类型赋值', {
            hasThunderType = phase.ThunderType ~= nil, hasIceType = phase.IceType ~= nil,
        })
        return
    end
    if not cfg.guide or (put and not phase.TypeKnown) then return end
    local key = put and 'Guide2' or 'Guide1'
    local points = phase[key]
    if count(points) < 8 then
        if put and wave == 2 then
            points = waterFire2Points(phase)
        else
            points = {}
            for job in pairs(MG.Party or empty) do
                points[job] = put and phase.Type and point(100, firstGroup(job) and 90 or 110) or center
            end
            if not put then
                local label = wave == 1 and '第一次火水指路数据生成' or '第二次火水集合指路数据生成'
                debugGuideData('P4WaterFire', 'guide_' .. wave, label, points, { type = phase.Type })
            end
        end
        phase[key] = points
    end
    if not next(points or empty) then return end
    guideTo(points)
    local info = { count = count(points), type = phase.Type }
    if wave == 1 and not put then
        MG.LogInfoOnce('P4WaterFire', 'draw_1', '第一次火水指路已激活', info)
    elseif wave == 1 then
        MG.LogInfoOnce('P4WaterFire', 'draw_1_put', '第一次火水放置后指路已激活', info)
    elseif put then
        MG.LogInfoOnce('P4WaterFire', 'draw_2_put', '第二次火水放置后指路已激活', info)
    else
        MG.LogInfoOnce('P4WaterFire', 'draw_2_before_put', '第二次火水集合指路已激活', info)
    end
end

local beamSpells = {
    [50069] = { key = 'DeathBeamObj', message = '死者暗黑光读条缓存', r = 0, b = 1, width = 20 },
    [50068] = { key = 'AliveBeamObj', message = '生者暗黑光读条缓存', r = 1, b = 1, width = 20 },
    [50070] = { key = 'DothBeamObj', message = '生死之境读条缓存', r = 1, b = 0, width = 3 },
}
local beamOrder = { 50069, 50068, 50070 }

local function prepareBeams(ex)
    if beamOwner == ex then return end
    beamOwner, beamResolver = ex, common.createPendingEntityResolver({
        timeoutMs = beamWindow, validPosition = function(pos) return finite(pos.h) end,
    })
    ex.BeamContent, ex.PendingBeams = {}, {}
end

local function resolveBeams(ex)
    prepareBeams(ex)
    local pending, time = ex.PendingBeams, Now()
    for id, item in pairs(pending) do
        if time >= item.deadline then
            pending[id] = nil
        elseif not item.registered and ex.BeamContent[id] then
            item.registered = beamResolver.register(id, ex.BeamContent[id], item.deadline)
        end
    end
    for id, ent in pairs(beamResolver.resolve() or empty) do
        local item = pending[id]
        if item then ex[item.key], pending[id] = ent, nil end
    end
end

local function truthEither(buffs, one, two)
    local a, b = buffs[one], buffs[two]
    if a == nil then return b end
    if b == nil or a == b then return a end
end

local function judgeBuff(id, buffs)
    local function has(buffID) return TensorCore.hasBuff(id, buffID) end
    local same, living
    if has(5464) or has(1382) then
        same = truthEither(buffs, 5464, 1382)
    elseif has(454) and buffs[454] ~= nil then
        same = not buffs[454]
    end
    if has(4887) or has(5541) then
        living = truthEither(buffs, 4887, 5541)
    elseif has(4888) or has(5542) then
        local truth = truthEither(buffs, 4888, 5542)
        if truth ~= nil then living = not truth end
    end
    if same ~= nil and living ~= nil then return same == living end
end

local function updateJudge(data, cfg)
    fifthWave(data, cfg)
    local ex = data.ExDeath
    resolveBeams(ex)
    local death, alive, both = entityPos(ex.DeathBeamObj), entityPos(ex.AliveBeamObj), entityPos(ex.DothBeamObj)
    if not death or not alive or not both then return end
    if not ex.deathDrawPos or not ex.aliveDrawPos then
        ex.deathDir = TensorCore.getHeadingToTarget(both, death)
        ex.aliveDir = TensorCore.getHeadingToTarget(both, alive)
        if not finite(ex.deathDir) or not finite(ex.aliveDir) then return end
        ex.deathDrawPos = TensorCore.getPosInDirection(death, ex.deathDir, 2)
        ex.aliveDrawPos = TensorCore.getPosInDirection(alive, ex.aliveDir, 2)
    end
    if canDraw(cfg) then
        local starts, headings = { ex.deathDrawPos, ex.aliveDrawPos, both }, { death.h, alive.h, both.h }
        for i, spell in ipairs(beamOrder) do
            local def, pos, heading = beamSpells[spell], starts[i], headings[i]
            if position(pos) and finite(heading) then
                local drawer = getDrawer('Dmu_P4.Update.' .. i, def.r, 0, def.b, nil, 1)
                if drawer then drawer:addRect(pos.x, MG.drawerY, pos.z, 40, def.width, heading) end
            end
        end
    end
    if not cfg.guide then return end
    if count(ex.GuideData) < 8 then
        local points = {}
        for job, member in pairs(MG.Party or empty) do
            local buffs = data.Buff[job]
            if buffs and validID(member.id) and member.alive ~= false then
                local goAlive = judgeBuff(member.id, buffs)
                if goAlive ~= nil then
                    points[job] = TensorCore.getPosInDirection(DM.Center or center, goAlive and ex.aliveDir or ex.deathDir, 5)
                end
            end
        end
        ex.GuideData = points
        debugGuideData('P4ExDeath', 'guide_buff_3', '执行Buff指路数据生成', points)
    else
        MG.LogInfoOnce('P4ExDeath', 'draw_buff_3', '执行Buff指路已激活', { count = count(ex.GuideData) })
    end
    guideTo(ex.GuideData)
end

local thunderStarts = { [50067] = true, [50068] = true, [50081] = true, [50082] = true }
local exFrom = { P4Start = 'P4ExDeathBuff1', P4ChaosBuff1 = 'P4ExDeathBuff2', P4ChaosBuff2 = 'P4ExDeathBuff3' }
local chaosFrom = { P4ExDeathBuff1 = 'P4ChaosBuff1', P4ExDeathBuff2 = 'P4ChaosBuff2' }
local chaosSpell = { [47902] = 5547, [47904] = 5547, [47903] = 5548, [47905] = 5548 }

function P4.OnEntityAdd(entityID, _, contentID)
    local data = active()
    if not data or not validID(entityID) or not validID(contentID) or not DM.BeLowState('P4ThunderWater1') then return end
    local ex = data.ExDeath
    prepareBeams(ex)
    ex.BeamContent[entityID] = contentID
end

function P4.OnEntityChannel(entityID, spellID, targetID, channelTimeMax)
    local data, cfg = active()
    if not data then return end
    if spellID == 49884 then
        MG.LogInfoOnce('P4Config', 'start', 'P4配置快照', {
            enable = MG.Config.DmuCfg.Enable, logEnable = (MG.Config.Main or empty).LogEnable, p4 = cfg,
        })
    end
    local def = beamSpells[spellID]
    if thunderStarts[spellID] or def then
        MG.Log('P4ThunderWater', '雷水相关读条开始', {
            spellID = spellID, state = stateName(), entityID = entityID,
            target = MG.LogEntityID and MG.LogEntityID(targetID), channelTimeMax = channelTimeMax,
        })
    end
    if not def or not validID(entityID) or not DM.BeLowState('P4ThunderWater1') then return end
    local ex = data.ExDeath
    prepareBeams(ex)
    if ex[def.key] then return end
    local ent, time = getEntity(entityID), Now()
    if entityPos(ent) and ent.alive == true and ent.id == entityID and finite(ent.pos.h)
            and (not ex.BeamContent[entityID] or ex.BeamContent[entityID] == ent.contentid) then
        ex[def.key] = ent
    else
        ex[def.key] = { id = entityID }
        ex.PendingBeams[entityID] = { key = def.key, deadline = time + beamWindow }
    end
    ex.DrawTimer = time
    MG.Log('P4ExDeath', def.message, {
        spellID = spellID, state = stateName(), entityID = entityID, channelTimeMax = channelTimeMax,
    })
end

local function nextState(mapping)
    local name = stateName()
    if name then return mapping[name] end
    for from, to in pairs(mapping) do
        if DM.InState(from) then return to end
    end
end

function P4.OnEntityCast(_, spellID)
    local data = active()
    if not data then return end
    if spellID == 47892 then
        local to = nextState(exFrom)
        if to then data.ExDeath.Timer = Now(); DM.ChangeState(to) end
    elseif chaosSpell[spellID] then
        local to = nextState(chaosFrom)
        if to then
            data.Chaos.Timer, data.Chaos.CastType = Now(), chaosSpell[spellID]
            DM.ChangeState(to)
        end
    elseif spellID == 47774 or spellID == 47768 then
        if DM.InState('P4WaterFire2Put') then DM.ChangeState('P4End') end
    elseif thunderStarts[spellID] and DM.BeLowState('P4ThunderWater1') then
        MG.Log('P4ThunderWater', '收到雷水起始结算读条', { spellID = spellID, state = stateName() })
        DM.ChangeState('P4ThunderWater1')
    end
end

local function phaseWindow(first, last, inclusive)
    return DM.OverState(first, true) and DM.BeLowState(last, inclusive)
end

local function elementalAOE(data, aoe, ice)
    local inSecond = phaseWindow('P4Eye2', 'P4WaterFire2Put', true)
    local p4w = data.WaterFire2
    if ice then
        if phaseWindow('P4WaterFire1Put', 'P4Eye2') then
            data.ThunderWater.IceType = DM.CalcIceType(aoe)
            MG.LogDebugOnce('P4ThunderWater', 'ice_wave_2', '第二次雷水冰类型缓存', {
                aoeID = aoe.aoeID, iceType = data.ThunderWater.IceType,
            })
        elseif inSecond then
            p4w.IceType = DM.CalcIceType(aoe)
            MG.LogDebugOnce('P4WaterFire', 'ice_wave_2', '第二次火水冰类型缓存', { aoeID = aoe.aoeID, iceType = p4w.IceType })
        end
    elseif phaseWindow('P4ThunderWater1', 'P4WaterFire1', true) and data.Eye1.thunder == nil then
        data.Eye1.thunder = DM.CalcThunderType(aoe)
        if data.Eye1.thunder ~= nil then
            MG.LogDebugOnce('P4Eye', 'eye1_thunder', '第一次石化眼雷类型缓存',
                { aoeID = aoe.aoeID, thunderType = data.Eye1.thunder })
        end
    elseif inSecond then
        if p4w.ThunderType == nil then
            p4w.ThunderType = DM.CalcThunderType(aoe)
            if p4w.ThunderType ~= nil then
                MG.LogDebugOnce('P4WaterFire', 'thunder_wave_2', '第二次火水雷类型缓存',
                    { aoeID = aoe.aoeID, thunderType = p4w.ThunderType })
            end
        end
        p4w.AoeTimer = Now()
    end
end

local function waterFireAOE(data, cfg, aoe, wave)
    local phase = waterFire(data, wave)
    local info = { aoeID = aoe.aoeID, x = aoe.x, z = aoe.z, type = phase.Type }
    if wave == 1 then
        MG.LogDebugOnce('P4WaterFire', 'aoe_wave_1', '第一次火水AOE生成', info)
        phase.AoeTimer = Now()
    else
        MG.LogDebugOnce('P4WaterFire', 'aoe_wave_2', '第二次火水AOE生成', info)
    end
    if canDraw(cfg) and phase.TypeKnown and position(aoe) and MG.CreateDrawer then
        local drawer
        if wave == 1 then drawer = MG.CreateDrawer(1, 0, 0, 0.1, 2, 0.1)
        else drawer = MG.CreateDrawer(0, 0.5, 1, 0.2, 2, 0.1) end
        if drawer then
            if phase.Type == (wave == 1) then
                drawer:addTimedCircle(chaosAoeDrawDuration, aoe.x, MG.drawerY, aoe.z, 6)
            else
                drawer:addTimedDonut(chaosAoeDrawDuration, aoe.x, MG.drawerY, aoe.z, 6, wave == 1 and 30 or 40)
            end
        end
    end
    local name = 'P4WaterFire' .. wave
    if DM.InState(name) then DM.ChangeState(name .. 'Put') end
end

function P4.OnAOECreate(aoe)
    local data, cfg = active()
    if not data or not object(aoe) then return end
    local id = aoe.aoeID
    if id == 47774 or id == 47768 or id == 47775 or id == 47777 then
        elementalAOE(data, aoe, id == 47774 or id == 47768)
    elseif id == 47906 or id == 47907 or id == 47908 or id == 47909 then
        if phaseWindow('P4WaterFire1', 'P4WaterFire1Put', true) then
            waterFireAOE(data, cfg, aoe, 1)
        elseif phaseWindow('P4WaterFire2', 'P4WaterFire2Put', true) then
            waterFireAOE(data, cfg, aoe, 2)
        end
    end
end

function P4.OnAddEntityVFX(vfxID)
    local data = active()
    if not data or realVfx[vfxID] == nil then return end
    if MG.Info then MG.Info('真假读条，当前VFX：' .. vfxID, false, true) end
    local signals = data.StateVfx
    signals[#signals + 1] = vfxID
    MG.Log('P4Buff', '真假VFX缓存', { vfxID = vfxID, state = stateName(), count = #signals })
    if DM.InState('P4ExDeathBuff3') and (vfxID == 2915 or vfxID == 2916) then DM.ChangeState('P4ExDeath3Judge') end
end

local handlers = {
    P4ExDeathBuff3 = fifthWave, P4ExDeath3Judge = updateJudge,
    P4ThunderWater1 = function(data, cfg) updateThunderWater(data, cfg, 1) end,
    P4ThunderWater2 = function(data, cfg) updateThunderWater(data, cfg, 2) end,
    P4Eye1 = function(data, cfg) updateEye(data, cfg, 1) end,
    P4Eye2 = function(data, cfg) updateEye(data, cfg, 2) end,
    P4WaterFire1 = function(data, cfg) updateWaterFire(data, cfg, 1, false) end,
    P4WaterFire1Put = function(data, cfg) updateWaterFire(data, cfg, 1, true) end,
    P4WaterFire2 = function(data, cfg) updateWaterFire(data, cfg, 2, false) end,
    P4WaterFire2Put = function(data, cfg) updateWaterFire(data, cfg, 2, true) end,
}
local function captureHandler(name) return function(data) captureBuffs(data, name) end end
for name in pairs(waves) do
    if not handlers[name] then handlers[name] = captureHandler(name) end
end

local function maintainEye(data, eye, wave, name)
    if not eye or not eye.Locked or name == ('P4Eye' .. wave) then return end
    local a, b = eyeBuffs(data, eye, wave)
    if a or b then eye.LostTimer = nil else lostEye(eye) end
end

function P4.Update()
    local data, cfg = active()
    if not data then P4.ReleaseFace(true); return end
    local name = stateName()
    if not name then
        for candidate in pairs(handlers) do
            if DM.InState(candidate) then name = candidate; break end
        end
    end
    if cfg.autoLook then
        local first, second = data.Eye1, data.Eye2
        local pendingFirst = first and first.releasing and first
        local pendingSecond = second and second.releasing and second
        if pendingFirst or pendingSecond then
            local lost = pendingFirst and pendingFirst.LostTimer or pendingSecond and pendingSecond.LostTimer
            if releaseEyes(pendingFirst, pendingSecond) and lost and MG.Info then MG.Info('P4锁定面向结束。') end
        end
        maintainEye(data, first, 1, name)
        maintainEye(data, second, 2, name)
    else
        P4.ReleaseFace(true)
    end
    dispatch(name, data, cfg)
end

function P4.Init(dm, m)
    DM, MG = dm, m
    common = MG.RaidCommon or DM.RaidCommon
    if not common then
        local path = sourceDir and sourceDir .. '../../MuAiGuideSubs/RaidCommon.lua'
                or MuAiGuideRoot .. 'MuAiGuideSubs\\RaidCommon.lua'
        common = assert(loadfile(path))().new(MG)
    end
    dispatch, frameDrawers = common.createStateDispatcher(handlers), {}
    beamResolver, beamOwner = nil, nil
    if MG.Develop then
        MG.Develop.TempDebug = function()
            local data, cfg = active()
            if data then doSendMacro(data, cfg) end
        end
    end
end

return P4
