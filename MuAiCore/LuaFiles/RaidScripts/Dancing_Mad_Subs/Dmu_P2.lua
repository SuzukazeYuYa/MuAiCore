local Dmu_P2 = { StateName = 'P2' }
local DM, MG
local frameDrawers, towerFlags, dispatch
local empty = {}
local roleOrder = {'MT', 'ST', 'H1', 'H2', 'D1', 'D2', 'D3', 'D4'}
local rolePriority = {}
for i, job in ipairs(roleOrder) do rolePriority[job] = i end
local markNames = {[715] = '摊', [716] = '钢', [717] = '扇'}
local kickRotation = {[47826] = 0, [47827] = math.pi}
local rallyWave = {[3] = 1, [5] = 2, [7] = 3}
local farNearDeathDrawDuration = 4000

function Dmu_P2.ResetState()
    local directions = {}
    for i = 1, 4 do directions[i] = { finish = false, skill = 0 } end
    return {
        Towers = {
            spawn = {}, temp = {}, guideDir = directions, markCnt = 0, Timer = 0, curMarks = {}, wave = 0,
            groupA = {}, groupB = {}, groupAStandByOrder = {}, doing = {}, standBy = {}, markCache = {}, markCacheAt = 0,
            GuideData = {}, GuideDataCache = {}, groupOrdersLast = {}, groupOrders = {},
            kickBoss = {}, kickPreSkill = 0, kickTimer = 0, kickDrawing = false, fixFlg = false, marked = {},
            logged = {},
        },
        Trine = { wave = 1, Count = 0, Sources = {}, TimerStart = 0, Timer = 0, DrawPos = {}, Triangles = {}, WingId = 0, WingTimer = 0, WingDone = false },
        FarNearDeath = { Timer = 0, OnDraw = false },
    }
end

local function data()
    local raid = MG and MG.DancingMad
    return raid and raid.P2
end

local function config()
    local cfg = MG and MG.Config and MG.Config.DmuCfg
    return cfg and cfg.P2
end

local function finite(n)
    return type(n) == 'number' and math.abs(n) < math.huge
end

local function validPos(pos)
    local kind = type(pos)
    return (kind == 'table' or kind == 'userdata') and finite(pos.x) and finite(pos.z)
end

local function frameEntity(id)
    local getEntity = MG.GetFrameEntity or (TensorCore and TensorCore.mGetEntity)
    if id and getEntity then return getEntity(id) end
end

local function copy(values)
    local result = {}
    for k, value in pairs(values or empty) do result[k] = value end
    return result
end

local function count(values)
    local n = 0
    for _ in pairs(values) do n = n + 1 end
    return n
end

local function includes(values, value)
    for _, v in ipairs(values or empty) do if v == value then return true end end
    return false
end

local function info(message)
    if MG.Info then MG.Info(message) end
end

local function logOnce(category, key, message, details)
    if MG.LogOnce then MG.LogOnce(category, key, message, details, true) end
end

local function echoEnabled()
    local main = MG.Config and MG.Config.Main
    return main and main.LogToEchoMsg
end

local function showOrder(t, roles, title)
    local labels = {}
    for i, job in ipairs(roles) do
        labels[i] = job .. '-' .. (markNames[t.curMarks[job]] or '?')
    end
    info(title .. table.concat(labels, ','))
end

local function completeStrategy(cfg)
    return cfg.completeConeLeft == true or cfg.fixType == 4
end

local function coneLeft(cfg)
    return cfg.fixType == 2 or completeStrategy(cfg)
end

local towerPoints = {
    { label = '上', x = 100, y = 0, z = 92 },
    { label = '右上', x = 105.657, y = 0, z = 94.343 },
    { label = '右', x = 108, y = 0, z = 100 },
    { label = '右下', x = 105.657, y = 0, z = 105.657 },
    { label = '下', x = 100, y = 0, z = 108 },
    { label = '左下', x = 94.343, y = 0, z = 105.657 },
    { label = '左', x = 92, y = 0, z = 100 },
    { label = '左上', x = 94.343, y = 0, z = 94.343 },
}

-- 每行左塔两项、右塔两项。原版以塔为基准，BBY 用场中相对坐标。
local pi = math.pi
local legacy = {
    odd = {
        {{3.6, -pi / 6}, {3.6, pi / 4}, {3.6, -pi * 3 / 4}, {3.6, pi / 4}},
        {{4.4, -pi / 4}, {4.4, pi * 3 / 10}, {4.4, pi / 4}, {4.4, pi / 4}},
    },
    even = {
        {{3.6, -pi / 5}, {3.6, 0}, {3.6, -pi * 17 / 36}, {3.6, pi * 17 / 36}},
        {{12, -pi * 17 / 20}, {4.4, -pi * 17 / 18}, {11, pi * 7 / 9}, {4.4, pi * 17 / 18}},
    },
    oddUptime = {
        {{1, pi}, {3, 0}, {3.6, 0}, {3.6, pi}},
        {{4.4, pi}, {4.4, 0}, {4.4, pi}, {4.4, pi}},
    },
}
local bby = {
    odd = {
        {{-6.30, 4.70}, {-5.66, 9.16}, {2.20, 6.50}, {8.19, 3.66}},
        {{-8.80, 2.50}, {-5.66, 11.66}, {8.70, 2.34}, {9.59, 3.45}},
    },
    even = {
        {{-9.51, 6.27}, {-8.30, 8.52}, {4.71, 7.72}, {8.69, 3.22}},
        {{-1.90, -3.50}, {-3.20, 2.40}, {3.97, -3.55}, {3.20, 2.40}},
    },
    oddUptime = {
        {{-4.95, 4.95}, {-8.00, 8.00}, {8.13, 8.13}, {5.66, 2.16}},
        {{-2.45, 2.45}, {-9.00, 9.00}, {2.25, 2.65}, {2.65, 2.25}},
    },
}
-- 偶数上扇下钢：13 左、24 右，闲人 1/3 近引分身，2/4 接扇。
local evenConeCircle = {
    {{-3.60, 2.80}, {3.60, 2.80}, {-7.50, 8.50}, {7.50, 8.50}},
    {{-3.50, -4.80}, {-9.50, 2.30}, {3.50, -4.80}, {9.50, 2.30}},
}

local function spawnPair(t, wave)
    local spawn = t.spawn and t.spawn[wave]
    if spawn and validPos(spawn.left) and validPos(spawn.right) then return spawn.left, spawn.right end
end

local function invalidInitial(t, reason)
    if reason ~= t.initialGroupError then
        t.initialGroupError = reason
        if MG.LogError then
            MG.LogError('P2Tower', '遗弃末世初始分组异常，暂停指路', { reason = reason }, true)
        end
    end
end

local function initGroups(t, cfg)
    local m = t.curMarks
    local tankStack, dpsStack = 0, 0
    for i, job in ipairs(roleOrder) do
        if not markNames[m[job]] then return invalidInitial(t, '八人点名不完整') end
        if m[job] == 715 then
            if i <= 4 then tankStack = tankStack + 1 else dpsStack = dpsStack + 1 end
        end
    end
    if tankStack ~= 1 or dpsStack ~= 1 then return invalidInitial(t, '治疗坦克组与输出组各需一名分摊') end
    local a, b
    if m.MT == 715 or m.H1 == 715 then a, b = {'MT', 'H1'}, {'ST', 'H2'}
    else a, b = {'ST', 'H2'}, {'MT', 'H1'} end
    if m.D1 == 715 or m.D3 == 715 then a[3], a[4], b[3], b[4] = 'D1', 'D3', 'D2', 'D4'
    else a[3], a[4], b[3], b[4] = 'D2', 'D4', 'D1', 'D3' end
    local standbyOrder = t.groupAStandByOrder
    if coneLeft(cfg) then
        if not completeStrategy(cfg) then
            local first = m[a[1]] == 717 or m[a[2]] == 717
            local second = m[a[3]] == 717 or m[a[4]] == 717
            if first == second then return invalidInitial(t, 'A 组扇形二人组不唯一') end
            standbyOrder = first and copy(a) or {a[3], a[4], a[1], a[2]}
        end
        if m[b[1]] ~= 717 then b = {b[3], b[4], b[1], b[2]} end
    end
    t.groupA, t.groupB, t.groupAStandByOrder, t.initialGroupError = a, b, standbyOrder, nil
    if echoEnabled() then
        showOrder(t, a, '初始踩塔组：')
        showOrder(t, b, '初始闲人组：')
    end
end

local function marksInOrder(jobs, marks)
    if not jobs or #jobs ~= 4 then return end
    local buckets, seen = {[715] = {}, [716] = {}, [717] = {}}, {}
    for _, job in ipairs(jobs) do
        local bucket = buckets[marks[job]]
        if not bucket or not rolePriority[job] or seen[job] then return end
        seen[job] = true
        bucket[#bucket + 1] = job
    end
    return buckets[715], buckets[716], buckets[717]
end

local function twoConesThenCircles(jobs, marks, byRole)
    if byRole then
        local ordered = {}
        for _, job in ipairs(roleOrder) do
            if includes(jobs, job) then ordered[#ordered + 1] = job end
        end
        jobs = ordered
    end
    local _, circle, cone = marksInOrder(jobs, marks)
    if cone and #cone == 2 and #circle == 2 then return {cone[1], cone[2], circle[1], circle[2]} end
end

local function firstA(group, marks)
    if #group ~= 4 then return end
    for i, job in ipairs(group) do
        if marks[job] == 717 then
            local base = i <= 2 and 1 or 3
            local other = 4 - base
            local steel = marks[group[other]] == 716 and other or other + 1
            return {group[2 * base + 1 - i], job, group[steel], group[other * 2 + 1 - steel]}
        end
    end
end

local function firstB(group, marks, useConeLeft)
    if #group ~= 4 then return end
    local a, b, c, d = unpack(group)
    if marks[a] ~= 716 then return {a, b, d, c} end
    if useConeLeft then return {c, d, b, a} end
    return {d, c, a, b}
end

local function calcGroupOrder(t, wave, cfg)
    local prior, cache = t.groupOrdersLast[wave - 1], t.markCache
    local complete = completeStrategy(cfg)
    local useEven = not complete and cfg.evenConeCircle == true and wave % 2 == 0
    local order, eighth
    if wave == 1 then
        t.groupOrders[wave] = firstA(t.groupA, t.curMarks)
        return
    elseif useEven and wave == 8 then
        order = twoConesThenCircles(t.groupA, t.curMarks, true)
    elseif count(cache) >= 4 then
        if wave == 4 then
            if useEven then
                order = twoConesThenCircles(t.groupB, t.curMarks, true)
                eighth = twoConesThenCircles(t.groupA, cache, true)
            else
                order = firstB(t.groupB, t.curMarks, coneLeft(cfg))
                eighth = twoConesThenCircles(prior, cache, false)
            end
            if not eighth then order = nil end
        elseif wave == 8 and coneLeft(cfg) then
            order = twoConesThenCircles(t.groupA, t.curMarks, false)
        elseif wave % 2 == 0 then
            order = twoConesThenCircles(prior, cache, false)
        else
            local stack, circle, cone = marksInOrder(prior, cache)
            if stack and #stack == 2 and #cone == 1 and #circle == 1 then
                order = {stack[1], cone[1], circle[1], stack[2]}
            end
        end
    end
    if order then
        t.groupOrders[wave] = order
        if eighth then t.groupOrders[8] = eighth end
        t.markCache, t.markCacheAt = {}, 0
    elseif useEven then
        logOnce('P2Tower', 'even_cone_circle_incomplete_' .. wave,
            '偶数塔上扇下钢：点名或上轮站位不完整，暂不指路', {wave = wave})
    elseif count(cache) >= 4 then
        local cachedJobs = {}
        for job in pairs(cache) do cachedJobs[#cachedJobs + 1] = job end
        table.sort(cachedJobs)
        logOnce('P2Tower', 'tower_order_incomplete_' .. wave,
            '遗弃末世第' .. wave .. '轮点名与预期踩塔组不匹配，暂不指路',
            {wave = wave, cached = table.concat(cachedJobs, ','), prior = prior and table.concat(prior, ',') or ''})
    end
end

local function completeStandby(t, wave)
    local group = wave == 8 and t.groupOrders[7] or t.standBy
    local valid = group and #group == 4
    for _, job in ipairs(group or empty) do
        if not includes(t.standBy, job) then valid = false; break end
    end
    if valid and wave == 8 then
        local m = t.curMarks
        if m[group[1]] == 715 and m[group[2]] == 717 and m[group[3]] == 716 and m[group[4]] == 715
                and group[1] ~= group[4] then
            return copy(group)
        end
    elseif valid then
        local standby = twoConesThenCircles(group, t.curMarks, false)
        if standby then return standby end
    end
    logOnce('P2Tower', 'complete_cone_left_incomplete_' .. wave,
        '完全扇左钢右：闲人点名或上轮站位不完整，暂不指路', {wave = wave})
end

local function toWorld(left, right, relative)
    local center = DM.Center
    if not validPos(center) then return end
    if relative then
        local mid = MG.GetMidPos(left, right)
        if not validPos(mid) then return end
        local x, z = mid.x - center.x, mid.z - center.z
        local length = math.sqrt(x * x + z * z)
        if not finite(length) or length <= 0.001 then return end
        x, z = x / length, z / length
        return function(pos)
            return {x = center.x + pos[1] * z + pos[2] * x, y = center.y or 0,
                z = center.z + pos[1] * -x + pos[2] * z}
        end
    end
    local dirL, dirR = TensorCore.getHeadingToTarget(center, left), TensorCore.getHeadingToTarget(center, right)
    if not finite(dirL) or not finite(dirR) then return end
    return function(pos, i)
        if i <= 2 then return TensorCore.getPosInDirection(left, dirL + pos[2], pos[1]) end
        return TensorCore.getPosInDirection(right, dirR + pos[2], pos[1])
    end
end

local function checkStandBy(order, standby)
    for i, job in ipairs(standby) do if includes(order, job) then return i end end
end

local function fixStandBy(order, standby, index)
    if not index or not standby[index] then return end
    for _, job in ipairs(MG.JobPosName or roleOrder) do
        if not includes(order, job) and not includes(standby, job) then
            info('有人站位错误，或者小队列表不正确！踩塔组和闲人组均存在[' .. standby[index] .. ']尝试修复序列。')
            local updated = copy(standby)
            updated[index] = job
            return updated
        end
    end
end

local function solvePoints(t, wave, cfg)
    local old, order = t.GuideData[wave], t.groupOrders[wave]
    if old and count(old) == 8 then return old end
    if not order then calcGroupOrder(t, wave, cfg); return end
    local left, right = spawnPair(t, wave)
    if not left then return end
    local standby = t.standBy
    local complete = completeStrategy(cfg)
    if complete then
        standby = completeStandby(t, wave)
    elseif cfg.fixType == 2 and wave >= 4 and wave < 8 then
        standby = t.groupAStandByOrder
    end
    if #order ~= 4 or not standby or #standby ~= 4 then return end
    local index = checkStandBy(order, standby)
    if index then
        -- 完全方案以已确认点名分侧，职责冲突时等待完整证据。
        if complete then return end
        standby = fixStandBy(order, standby, index)
        if not standby then return end
    end
    local odd = wave % 2 == 1
    local useEven = not odd and not complete and cfg.evenConeCircle == true
    local relative = cfg.useBbyPos == true or useEven
    local style = cfg.useBbyPos == true and bby or legacy
    local template = useEven and evenConeCircle or odd and (cfg.fixType == 3 and style.oddUptime or style.odd) or style.even
    local project = toWorld(left, right, relative)
    if not project then return end
    local points = {}
    for i = 1, 4 do
        local doingPos, standbyPos = project(template[1][i], i), project(template[2][i], i)
        if not validPos(doingPos) or not validPos(standbyPos) then return end
        points[order[i]], points[standby[i]] = doingPos, standbyPos
    end
    if count(points) ~= 8 then return end
    t.standBy = standby == t.groupAStandByOrder and copy(standby) or standby
    t.GuideData[wave], t.fixFlg = points, false
    return points
end

local function allAt(pos)
    if not validPos(pos) or not MG.Party or not next(MG.Party) then return end
    local points = {}
    for job in pairs(MG.Party) do points[job] = pos end
    return points
end

local function footPositions(t, wave, skill, cfg)
    if wave == 8 and cfg.endTower == 1 then
        return {x = 100, y = 0, z = 90}, {x = 100, y = 0, z = 110}
    end
    local left, right = spawnPair(t, wave)
    if not left then return end
    local mid = MG.GetMidPos(left, right)
    if not validPos(mid) then return end
    if wave == 8 then
        if skill == 47827 then return mid end
        local heading = TensorCore.getHeadingToTarget(mid, DM.Center)
        if finite(heading) then return mid, TensorCore.getPosInDirection(DM.Center, heading, 10) end
    else
        local heading = TensorCore.getHeadingToTarget(left, right)
        if not finite(heading) then return end
        if skill == 47827 then return TensorCore.getPosInDirection(mid, heading - pi / 2, 3) end
        return TensorCore.getPosInDirection(mid, heading + pi / 2, 15)
    end
end

local function guideGatherPoint(t, index, wave, finishPoints, cfg)
    local current = t.guideDir and t.guideDir[index]
    if not current then return end
    local last = wave == 8
    if current.finish and not last then
        if finishPoints then MG.FrameMultiD(finishPoints, 0.3) end
        return
    end
    local skill = current.skill
    if not kickRotation[skill] then return end
    if not (current.guideData and next(current.guideData)) or last and not (current.backData and next(current.backData)) then
        local start, far = footPositions(t, wave, skill, cfg)
        local initial = allAt(start)
        local back = initial
        if last and skill == 47826 then back = allAt(far) end
        if not initial or last and not back then return end
        current.guideData = initial
        if last then current.backData = back end
    end
    MG.FrameMultiD(last and current.finish and current.backData or current.guideData)
end

-- 近 U 原版用分摊玩家实时坐标修正扇形点，沿用原两根交点的取舍。
local function getFarIntersection(heading, pos, radius)
    local ox, oz = DM.Center.x, DM.Center.z
    local ch, sh = math.cos(heading), math.sin(heading)
    local dx, dz = ox - pos.x, oz - pos.z
    local b, c = 2 * (dx * ch + dz * sh), dx ^ 2 + dz ^ 2 - radius ^ 2
    local delta = b * b - 4 * c
    if delta < 0 then return end
    local root = math.sqrt(delta)
    local a, other = (-b - root) / 2, (-b + root) / 2
    local t = math.abs(a) > math.abs(other) and a or other
    return {x = ox + t * ch, z = oz + t * sh}
end

local function legacyType3FixPos(t, wave, points)
    local self = MG.SelfPos
    if wave % 2 == 0 or not includes(t.doing, self) or t.curMarks[self] ~= 717 then return points end
    local left = spawnPair(t, wave)
    if not left then return points end
    for _, job in ipairs(t.doing) do
        if t.curMarks[job] == 715 then
            local member = MG.Party and MG.Party[job]
            local player = member and frameEntity(member.id)
            local pos = player and player.pos
            if validPos(pos) and TensorCore.getDistance2d(pos, left) < 4 then
                local heading = TensorCore.getHeadingToTarget(DM.Center, left)
                local point = finite(heading) and getFarIntersection(heading, pos, 4.6)
                if validPos(point) and TensorCore.getDistance2d(point, left) < 3.8 then
                    local adjusted = copy(points)
                    adjusted[self] = point
                    return adjusted
                end
                break
            end
        end
    end
    return points
end

local function drawer(key, r, g, b, a, size, gradient, flags)
    local value = MG.GetFrameDrawer and MG.GetFrameDrawer(frameDrawers, key, r, g, b, a, size, gradient)
    if value and flags ~= nil then
        local previous = towerFlags[key]
        if not previous or previous.drawer ~= value or previous.flags ~= flags then
            value:setRenderFlags(flags)
            towerFlags[key] = {drawer = value, flags = flags}
        end
    end
    return value
end

local function updateFeet(t, canDraw)
    if not t or not t.kickTimer or t.kickTimer == 0 or DM.OverState('P2TrineStart', true) then return end
    local elapsed, bosses = TimeSince(t.kickTimer), t.kickBoss or empty
    local drawing = canDraw and t.kickDrawing and next(bosses)
    if elapsed > 5600 or drawing and elapsed >= 5500 then
        t.kickTimer, t.kickBoss, t.kickDrawing = 0, {}, false
        return
    end
    local rotation = kickRotation[t.kickPreSkill]
    if not drawing or rotation == nil then return end
    local pen
    for _, id in ipairs(bosses) do
        local caster = frameEntity(id)
        local pos = caster and caster.pos
        if validPos(pos) and finite(pos.h) then
            pen = pen or drawer('drawAllThingEnding.1', 1, 0.5, 0, nil, 2)
            if pen then pen:addRect(pos.x, MG.drawerY, pos.z, 25, 50, pos.h + rotation) end
        end
    end
end

-- 双腕/破坏之翼：47821 打凯夫卡左侧半场，47822 打右侧半场，半场界线随 BOSS 面向旋转。
-- 安全方向 = BOSS 面向 ±π/2（47821 安全在左 h-π/2，47822 安全在右 h+π/2），
-- 直接指路到安全方向距场中 1 米的位置。
local function wingDangerGuide(trine, bossHeading)
    if not (MG.Party and MG.FrameMultiD) then return end
    if not (finite(bossHeading) and TensorCore and TensorCore.getPosInDirection and DM.Center) then return end
    local safeHeading = bossHeading + (trine.WingId == 47821 and -pi / 2 or pi / 2)
    local safePoint = TensorCore.getPosInDirection(DM.Center, safeHeading, 1)
    if not validPos(safePoint) then return end
    local centerX, centerZ = DM.Center.x, DM.Center.z
    local nx, nz = safePoint.x - centerX, safePoint.z - centerZ
    local guide = {}
    for job, member in pairs(MG.Party) do
        local ent = member and frameEntity(member.id)
        local pos = ent and ent.pos
        if validPos(pos) then
            local dot = (pos.x - centerX) * nx + (pos.z - centerZ) * nz
            if dot < 0 then
                guide[job] = { x = safePoint.x, y = 0, z = safePoint.z }
            end
        end
    end
    if next(guide) then MG.FrameMultiD(guide) end
end

local function updateWings(trine, canDraw, guideEnabled)
    if not trine or not trine.WingTimer or trine.WingTimer == 0 or not trine.WingId or trine.WingId == 0 then return end
    -- 持续时间以 entityChannel -> entityCast 为准；这里只留一个兜底超时防止漏掉 Cast 事件时卡死
    if TimeSince(trine.WingTimer) > 12000 then
        trine.WingId, trine.WingTimer = 0, 0
    elseif (canDraw and DM.purpleDrawer) or guideEnabled then
        if not trine.boss then
            local list, model = TensorCore.entityList, Argus and Argus.getEntityModel
            if not list or not model then return end
            for _, ent in pairs(list('contentid=7131') or empty) do
                if ent.id and model(ent.id) == 19506 then trine.boss = ent.id end
            end
        else
            local id = type(trine.boss) == 'number' and trine.boss or trine.boss.id
            local boss = frameEntity(id)
            local pos = boss and boss.pos
            if validPos(pos) and finite(pos.h) then
                local heading = pos.h + (trine.WingId == 47821 and pi / 2 or -pi / 2)
                if canDraw and DM.purpleDrawer then
                    DM.purpleDrawer:addRect(100, MG.drawerY, 100, 20, 40, heading)
                end
                if guideEnabled then wingDangerGuide(trine, pos.h) end
            elseif canDraw and DM.purpleDrawer then
                logOnce('P2Trine', 'missing_wing_boss_' .. tostring(id), '终末双腕绘制跳过：当前帧Boss实体不可用')
            end
        end
    end
end

local function byCenterDistance(a, b)
    if a.distance == b.distance then return a.id < b.id end
    return a.distance < b.distance
end

local function centerPositions(members, getEntity)
    local result, center = {}, DM.Center
    for _, member in pairs(members or empty) do
        local current = member
        if type(getEntity) == 'function' and member.id then
            current = getEntity(member.id)
        end
        local pos, id = current and current.pos, current and current.id
        if finite(id) and validPos(pos) then
            local dx, dz = pos.x - center.x, pos.z - center.z
            local distance = dx * dx + dz * dz
            if finite(distance) then result[#result + 1] = {id = id, x = pos.x, z = pos.z, distance = distance} end
        end
    end
    table.sort(result, byCenterDistance)
    return result
end

local function drawCircle(pen, pos, radius)
    if pen then pen:addCircle(pos.x, MG.drawerY, pos.z, radius) end
end

local function updateFarNear(farNear, canDraw)
    if not farNear or not farNear.OnDraw or not farNear.Timer or farNear.Timer <= 0 then return end
    if TimeSince(farNear.Timer) >= farNearDeathDrawDuration then
        farNear.OnDraw, farNear.Timer = false, 0
    elseif canDraw and DM.purpleDrawer and MG.GetPartyPlayers then
        -- 加括号只取第一个返回值：GetPartyPlayers() 现在还会返回 replayFallback，
        -- 直接传参会把第二个布尔值当成 getEntity 参数导致 attempt to call boolean
        local members = MG.GetPartyPlayers()
        local party = centerPositions(members)
        if #party == 8 then
            drawCircle(DM.purpleDrawer, party[1], 6)
            drawCircle(DM.purpleDrawer, party[8], 6)
        else
            logOnce('P2FarNearDeath', 'incomplete_party',
                '远近死刑绘制跳过：当前队员实体不完整', {count = #party})
        end
    end
end

local function drawTowerHeading(t)
    if not t or t.wave == 0 or DM.OverState('P2T8End', true) then return end
    local left, right = spawnPair(t, t.wave)
    if not left then return end
    local mid = MG.GetMidPos(left, right)
    local heading = validPos(mid) and TensorCore.getHeadingToTarget(DM.Center, mid)
    if not finite(heading) then return end
    local start = TensorCore.getPosInDirection(DM.Center, heading, 20)
    local pen = validPos(start) and drawer('drawTowerHeading.1', 1, 1, 1, 1, 1)
    if pen then pen:addArrow(start.x, 0, start.z, heading + pi, 39.5, 0.05, 0.5, 0.5, true) end
end

local function drawPlacedMark(t, job, member, leftDistance, query, flags)
    local pos, mark = member.pos, t.curMarks[job]
    if mark == 715 then
        if job ~= MG.SelfPos then drawCircle(DM.greenDrawer, pos, 5); return end
        local nearby = 0
        for otherJob, other in pairs(MG.Party) do
            if otherJob ~= job then
                local current = other.id and query(other.id)
                if current and validPos(current.pos) and TensorCore.getDistance2d(pos, current.pos) < 5.1 then
                    nearby = nearby + 1
                end
            end
        end
        drawCircle(nearby == 2 and DM.greenDrawer or DM.yellowDrawer, pos, 5)
        if nearby == 3 and leftDistance < 4 then
            local lead = t.standBy and MG.Party[t.standBy[2]]
            local entity = lead and query(lead.id)
            if entity and validPos(entity.pos) then
                drawCircle(drawer('Dmu_P2.Update.2', 1, 0, 0, 1, 0, 0, flags), entity.pos, 0.5)
            end
        end
    elseif mark == 716 then
        drawCircle(DM.redDrawer, pos, 5)
    elseif mark == 717 then
        local nearest, distance = nil, 1000
        for otherJob, other in pairs(MG.Party) do
            if otherJob ~= job and other.id ~= member.id then
                local current = other.id and query(other.id)
                if current and validPos(current.pos) then
                    local d = TensorCore.getDistance2d(current.pos, pos)
                    if d < distance then nearest, distance = current.pos, d end
                end
            end
        end
        local heading = nearest and TensorCore.getHeadingToTarget(pos, nearest)
        if finite(heading) then
            local pen = drawer('Dmu_P2.Update.3', 0, 0.6, 1, 0.3, 2, 13)
            if pen then pen:addCone(pos.x, MG.drawerY, pos.z, 40, pi / 2, heading) end
        end
    end
end

local function drawWave(t, wave, left, right)
    local query = MG.GetFrameEntity
    if not query then
        local entities = {}
        query = function(id)
            if id and not entities[id] then entities[id] = frameEntity(id) end
            return entities[id]
        end
    end
    local main = MG.Config.Main
    local flags = main and main.DrawerType
    local pen = drawer('Dmu_P2.Update.1', 1, 0, 0, 1, 0, 0, flags)
    if pen then
        local getEnabled = ArgusDrawsPlus and ArgusDrawsPlus.getEnabled
        local plus = type(getEnabled) == 'function' and getEnabled()
        local outer = plus and 4 or 4 - 0.035
        local inner = outer - (plus and 0.12 or 0.05)
        pen:addDonut(left.x, MG.drawerY, left.z, inner, outer)
        pen:addDonut(right.x, MG.drawerY, right.z, inner, outer)
    end
    for job, member in pairs(MG.Party or empty) do
        local current = includes(t.doing, job) and member.id and query(member.id)
        local pos = current and current.pos
        if validPos(pos) then
            local distance = TensorCore.getDistance2d(pos, left)
            if distance < 4 or TensorCore.getDistance2d(pos, right) < 4 then
                drawPlacedMark(t, job, current, distance, query, flags)
            end
        end
    end
    if wave % 2 == 0 then
        local party = centerPositions(MG.Party, query)
        if #party >= 4 then
            for i = 1, 4 do drawCircle(DM.purpleDrawer, party[i], 5) end
        else
            logOnce('P2Tower', 'incomplete_party_wave_' .. wave,
                '塔绘制跳过：当前队员实体不足四人', {wave = wave, count = #party})
        end
    end
end

local function towerWave(t, cfg, canDraw)
    if not t or t.wave == 0 then return end
    local wave = t.wave
    local left, right = spawnPair(t, wave)
    if not left then return end
    local points = solvePoints(t, wave, cfg)
    if points and echoEnabled() then
        t.logged = t.logged or {}
        if not t.logged[wave] then
            showOrder(t, t.groupOrders[wave], ' 踩塔顺序：')
            showOrder(t, t.standBy, ' 闲人顺序：')
            t.logged[wave] = true
        end
    end
    if canDraw then drawWave(t, wave, left, right) end
    if not cfg.guide or not points then return end
    if cfg.fixType == 3 and cfg.useBbyPos ~= true then points = legacyType3FixPos(t, wave, points) end
    local index = rallyWave[wave]
    if index then guideGatherPoint(t, index, wave, points, cfg)
    else MG.FrameMultiD(points, 0.3) end
end

local trineOffsets = {
    left = {{-5.773, 0}, {2.887, -5}, {2.887, 5}},
    right = {{5.773, 0}, {-2.887, -5}, {-2.887, 5}},
}
local function recordTrine(trine, object, a1, a2, a3, sourceId)
    local appear = a1 == 16 and a2 == 32 or a2 == 16 and a3 == 32
    if not appear or not validPos(object.pos) then return end
    sourceId = sourceId or object.id
    if sourceId then
        trine.Sources = trine.Sources or {}
        if trine.Sources[sourceId] then return end
        trine.Sources[sourceId] = true
    end
    -- 共 7 个小三角，按出现顺序固定为 3 / 1 / 3 三轮，不依赖事件时间间隔。
    trine.Count = (trine.Count or 0) + 1
    if trine.Count > 7 then return end
    local wave = trine.Count <= 3 and 1 or trine.Count == 4 and 2 or 3
    trine.wave = wave
    local points = trine.DrawPos[wave] or {}
    trine.DrawPos[wave] = points
    trine.Triangles = trine.Triangles or {}
    local triangles = trine.Triangles[wave] or {}
    trine.Triangles[wave] = triangles
    local now = Now()
    if trine.TimerStart == 0 then trine.TimerStart = now end
    local pos2 = object.pos
    -- 2015154 = 顶点朝右(A)，2015155 = 顶点朝左(B)；不要按位置猜方向，西北角朝右三角会被判反。
    local left = object.contentid == 2015155
    local triangle = { x = pos2.x, z = pos2.z, points = {} }
    for _, offset in ipairs(left and trineOffsets.left or trineOffsets.right) do
        local point = {x = pos2.x + offset[1], y = 0, z = pos2.z + offset[2]}
        points[#points + 1] = point
        triangle.points[#triangle.points + 1] = point
    end
    triangles[#triangles + 1] = triangle
    trine.Timer = now
end

local trineDangerRadius = 6.5
local trineSector = pi / 6 - 0.05
-- 小三角中心可能与正北略有偏差；留出足够容差，避免把 A 方向的小三角当成非 A 方向选给人群。
local trineATolerance = 0.35

local function trineAngleCW(cx, cz, x, z)
    local angle = math.atan2(x - cx, -(z - cz))
    if angle < 0 then angle = angle + 2 * pi end
    if angle >= 2 * pi then angle = angle - 2 * pi end
    if angle < trineATolerance or 2 * pi - angle < trineATolerance then angle = 0 end
    return angle
end

local function trinePolar(center, angle, radius)
    return center.x + math.sin(angle) * radius, center.z - math.cos(angle) * radius
end

local function trineSafe(x, z, center, danger)
    local dx, dz = x - center.x, z - center.z
    if dx * dx + dz * dz > 19.6 * 19.6 then return false end
    for _, point in ipairs(danger or empty) do
        local px, pz = x - point.x, z - point.z
        if px * px + pz * pz < trineDangerRadius * trineDangerRadius then return false end
    end
    return true
end

local function trineDangerPoints(trine)
    local danger = {}
    for wave = 2, 3 do
        for _, point in ipairs(trine.DrawPos and trine.DrawPos[wave] or empty) do
            if validPos(point) then danger[#danger + 1] = point end
        end
    end
    return danger
end

-- 以 A 点为 12 点方向（场地北侧）：角度从 A 起顺时针增大。
-- clockwise=true 按顺时针排序；includeA 决定 A 点方向上的第一轮小三角是否可选。
local function trineZoneOrder(trine, center, clockwise, includeA)
    local first = trine.Triangles and trine.Triangles[1] or empty
    local list = {}
    for _, triangle in ipairs(first) do
        local angle = trineAngleCW(center.x, center.z, triangle.x, triangle.z)
        local atA = angle == 0
        if includeA or not atA then
            local distance
            if clockwise then
                distance = angle
            else
                distance = atA and 0 or 2 * pi - angle
            end
            list[#list + 1] = { triangle = triangle, angle = angle, distance = distance }
        end
    end
    table.sort(list, function(a, b)
        if math.abs(a.distance - b.distance) < 1e-6 then return a.angle < b.angle end
        return a.distance < b.distance
    end)
    return list
end

-- 第一个小三角区域内、离场中最近且不在后续轮次危险圈里的点。
local function trineMTPoint(triangle, center, danger)
    local points = triangle and triangle.points
    if not points or #points < 3 then return nil end
    local p1, p2, p3 = points[1], points[2], points[3]
    local divisions = 20
    local best, bestDist
    for i = 0, divisions do
        for j = 0, divisions - i do
            local k = divisions - i - j
            local x = (p1.x * i + p2.x * j + p3.x * k) / divisions
            local z = (p1.z * i + p2.z * j + p3.z * k) / divisions
            if trineSafe(x, z, center, danger) then
                local dx, dz = x - center.x, z - center.z
                local dist = dx * dx + dz * dz
                if not bestDist or dist < bestDist then
                    best, bestDist = { x = x, z = z }, dist
                end
            end
        end
    end
    return best
end

local function trineOffsetPoint(center, angle, radius, offset, danger)
    local x, z = trinePolar(center, angle + offset, radius)
    if trineSafe(x, z, center, danger) then return { x = x, z = z } end
end

-- 双 T 安全区贴边站位：在同一安全方向上优先最靠外，再取最接近该方向的位置。
local function trineSTPoint(center, angle, danger)
    local width = math.floor(trineSector / 0.1 + 1e-6)
    for radius = 19.5, 15.0, -0.5 do
        for step = 0, width do
            if step == 0 then
                local point = trineOffsetPoint(center, angle, radius, 0, danger)
                if point then return point end
            else
                local offset = step * 0.1
                local point = trineOffsetPoint(center, angle, radius, offset, danger)
                if point then return point end
                point = trineOffsetPoint(center, angle, radius, -offset, danger)
                if point then return point end
            end
        end
    end
end

local function trinePointClear(x, z, hazards, clearance)
    local limit = clearance * clearance
    for _, point in ipairs(hazards or empty) do
        local dx, dz = x - point.x, z - point.z
        if dx * dx + dz * dz < limit then return false end
    end
    return true
end

local function trineInsideArena(x, z, center, radius)
    local dx, dz = x - center.x, z - center.z
    return dx * dx + dz * dz <= radius * radius
end

-- 从理想点出发环形搜索，找离理想点最近且避开危险圈的点。
local function trineAdjustAway(ideal, center, hazards, clearance, searchRadius)
    if trineInsideArena(ideal.x, ideal.z, center, 19.0)
            and trinePointClear(ideal.x, ideal.z, hazards, clearance) then
        return ideal
    end
    for radius = 0.25, searchRadius + 1e-6, 0.25 do
        local best, bestScore
        for i = 0, 47 do
            local angle = 2 * pi * i / 48
            local x = ideal.x + math.cos(angle) * radius
            local z = ideal.z + math.sin(angle) * radius
            if trineInsideArena(x, z, center, 19.0)
                    and trinePointClear(x, z, hazards, clearance) then
                local dx, dz = x - center.x, z - center.z
                local score = radius - math.sqrt(dx * dx + dz * dz) * 0.01
                if not bestScore or score < bestScore then
                    best, bestScore = { x = x, y = 0, z = z }, score
                end
            end
        end
        if best then return best end
    end
    return ideal
end

-- 近死刑 MT 落点：在第三轮危险三角中找最靠近场中的那个三角，
-- 取与第一轮双 T 安全方向最接近的边中点方向，从该三角中心沿射线走出所有钢铁圈，
-- 再在该方向附近向内收拢到离场中最近的安全点，最后外移 1.5 米并做一次避圈修正。
local function trineTankNearPoint(trine, center, tankTriangle, routePoint)
    local thirdTriangles = trine.Triangles and trine.Triangles[3]
    local hazards = trine.DrawPos and trine.DrawPos[3]
    if not thirdTriangles or #thirdTriangles == 0 or not hazards or #hazards == 0 then return nil end
    local routeTarget = routePoint or tankTriangle
    local firstThird = thirdTriangles[1]
    local cacheKey = string.format('%.2f:%.2f:%.2f:%.2f:%d:%d', tankTriangle.x, tankTriangle.z,
            routeTarget.x, routeTarget.z, #thirdTriangles, #hazards)
    if #thirdTriangles == 3 and firstThird then
        cacheKey = cacheKey .. string.format(':%.2f:%.2f', firstThird.x, firstThird.z)
    end
    local cache = trine.NearPointCache
    if cache and cache.key == cacheKey then
        return cache.point or nil
    end
    local central, centralDist
    for _, triangle in ipairs(thirdTriangles) do
        local dx, dz = triangle.x - center.x, triangle.z - center.z
        local dist = dx * dx + dz * dz
        if not centralDist or dist < centralDist then
            central, centralDist = triangle, dist
        end
    end
    if not central or not central.points or #central.points < 3 then return nil end
    local routeX, routeZ = routeTarget.x - central.x, routeTarget.z - central.z
    local routeLen = math.sqrt(routeX * routeX + routeZ * routeZ)
    if routeLen < 1e-6 then return nil end
    routeX, routeZ = routeX / routeLen, routeZ / routeLen
    local dirX, dirZ, bestDot
    for i = 1, 3 do
        local a, b = central.points[i], central.points[i % 3 + 1]
        local mx, mz = (a.x + b.x) / 2 - central.x, (a.z + b.z) / 2 - central.z
        local length = math.sqrt(mx * mx + mz * mz)
        if length > 1e-6 then
            mx, mz = mx / length, mz / length
            local dot = mx * routeX + mz * routeZ
            if not bestDot or dot > bestDot then dirX, dirZ, bestDot = mx, mz, dot end
        end
    end
    if not dirX then return nil end

    local destination
    for radius = 0, 13.0 + 1e-6, 0.1 do
        local x, z = central.x + dirX * radius, central.z + dirZ * radius
        if trineInsideArena(x, z, center, 19.0)
                and trinePointClear(x, z, hazards, trineDangerRadius) then
            destination = { x = x, y = 0, z = z }
            break
        end
    end
    if not destination then
        trine.NearPointCache = { key = cacheKey, point = false }
        return nil
    end

    local best = destination
    local dx0, dz0 = best.x - center.x, best.z - center.z
    local bestScore = math.sqrt(dx0 * dx0 + dz0 * dz0)
    for radius = 0.2, 2.0 + 1e-6, 0.2 do
        for i = 0, 31 do
            local angle = 2 * pi * i / 32
            local x = destination.x + math.cos(angle) * radius
            local z = destination.z + math.sin(angle) * radius
            if trineInsideArena(x, z, center, 19.0)
                    and trinePointClear(x, z, hazards, trineDangerRadius) then
                local ox, oz = x - central.x, z - central.z
                local ol = math.sqrt(ox * ox + oz * oz)
                if ol > 0 and (ox * dirX + oz * dirZ) / ol >= 0.5 then
                    local cx, cz = x - center.x, z - center.z
                    local tx, tz = x - destination.x, z - destination.z
                    local score = math.sqrt(cx * cx + cz * cz) + math.sqrt(tx * tx + tz * tz) * 0.05
                    if score < bestScore - 1e-6 then
                        best, bestScore = { x = x, y = 0, z = z }, score
                    end
                end
            end
        end
    end
    local outX, outZ = best.x - center.x, best.z - center.z
    local outLen = math.sqrt(outX * outX + outZ * outZ)
    if outLen > 1e-6 then
        local newLen = math.min(outLen + 1.5, 19.0)
        best = { x = center.x + outX / outLen * newLen, y = 0,
                 z = center.z + outZ / outLen * newLen }
    end
    local result = trineAdjustAway(best, center, hazards, trineDangerRadius, 1.5)
    trine.NearPointCache = { key = cacheKey, point = result }
    return result
end

local function updateTrineGuide(trine, cfg)
    if not trine or not cfg or not cfg.guide or not trine.WingDone then return end
    if not (DM.Center and MG.FrameMultiD and MG.Party) then return end
    if not trine.TimerStart or trine.TimerStart <= 0 then return end
    local elapsed = TimeSince(trine.TimerStart)
    if elapsed >= 15000 then
        trine.WingDone = false
        return
    end
    -- 第一轮爆炸结束（11 秒）且后续轮次数据齐全后才开始指路。
    if elapsed < 11000 then return end
    local draw = trine.DrawPos or empty
    if #(draw[2] or empty) == 0 or #(draw[3] or empty) == 0 then return end
    local center = DM.Center
    local danger = trineDangerPoints(trine)
    local swapped = cfg.trineSafeType == 2
    -- 常规：双 T 从 A（含 A）逆时针第一个，人群从 A（不含 A）顺时针第一个。
    -- 备用：双 T 从 A（含 A）顺时针第一个，人群从 A（不含 A）逆时针第一个。
    local tankZones = trineZoneOrder(trine, center, swapped, true)
    local crowdZones = trineZoneOrder(trine, center, not swapped, false)
    local useNearLobe = elapsed >= 13000
    local mt, st
    for _, zone in ipairs(tankZones) do
        -- 第一轮双 T 安全落点作为路线方向基准；近死刑夹角点沿该方向选择缺口。
        local baseMt = trineMTPoint(zone.triangle, center, danger)
        local mtPoint = trineTankNearPoint(trine, center, zone.triangle, baseMt)
        if mtPoint and not useNearLobe and not trinePointClear(mtPoint.x, mtPoint.z, danger, trineDangerRadius) then
            mtPoint = nil
        end
        if not mtPoint then mtPoint = baseMt end
        local stPoint = trineSTPoint(center, zone.angle, danger)
        if mtPoint and stPoint then
            mt, st = mtPoint, stPoint
            break
        end
    end
    if not mt or not st then return end
    local crowdZone = crowdZones[1]
    local crowd = crowdZone and crowdZone.triangle
    if not crowd then return end
    crowd = { x = crowd.x, y = 0, z = crowd.z }
    local guide = {}
    for job in pairs(MG.Party) do
        local target = job == 'MT' and mt or job == 'ST' and st or crowd
        guide[job] = { x = target.x, y = 0, z = target.z }
    end
    if next(guide) then MG.FrameMultiD(guide) end
end

local function updateTrine(trine, cfg, canDraw)
    if not trine or not trine.TimerStart or trine.TimerStart <= 0 then return end
    local elapsed = TimeSince(trine.TimerStart)
    if elapsed >= 15000 then
        trine.WingDone = false
        DM.ChangeState('P2End')
        return
    end
    if not canDraw or not trine.DrawPos then return end
    local index = elapsed < 11000 and 1 or elapsed < 13000 and 2 or 3
    for _, pos in ipairs(trine.DrawPos[index] or empty) do
        if validPos(pos) then drawCircle(DM.redDrawer, pos, 6) end
    end
    if cfg.trineDrawType == 2 and elapsed > 7000 and index < 3 then
        for _, pos in ipairs(trine.DrawPos[index + 1] or empty) do
            if validPos(pos) then drawCircle(DM.yellowDrawer, pos, 6) end
        end
    end
end

local function priorOrder(t)
    if not MG.OnCurrentPartyDo then return end
    local left, right = spawnPair(t, t.wave)
    local center = DM.Center
    if not left or not validPos(center) then return end
    -- 以已出现的塔轴作为角度切口，避免北塔跨角度零点时翻转左右。
    local vx, vz = (left.x + right.x) / 2 - center.x, (left.z + right.z) / 2 - center.z
    if vx == 0 and vz == 0 then return end
    local players, seen = {}, {}
    MG.OnCurrentPartyDo(function(job, member)
        local pos = member and member.pos
        if not seen[job] and rolePriority[job] and includes(t.doing, job) and validPos(pos) then
            local x, z = pos.x - center.x, pos.z - center.z
            local angle = math.atan2(vx * z - vz * x, vx * x + vz * z)
            if finite(angle) then
                if angle == -pi then angle = pi end
                seen[job] = true
                players[#players + 1] = {angle = angle, job = job}
                return #players == 4
            end
        end
    end)
    if #players ~= 4 then return end
    table.sort(players, function(a, b)
        if a.angle == b.angle then return a.job < b.job end
        return a.angle > b.angle
    end)
    return {players[1].job, players[2].job, players[3].job, players[4].job}
end

function Dmu_P2.OnMapEffect(a1, a2, a3)
    local d = data()
    local t = d and d.Towers
    local point = towerPoints[a1]
    if not t or not point or t.wave >= 8 or a2 ~= 1 or a3 ~= 2
            or not DM.OverState('P2T8Start', true) or not DM.BeLowState('P2T8End') then return end
    local first = t.temp[1]
    if not first then t.temp[1] = point; return end
    if first == point then return end
    t.temp[2] = point
    if #t.temp == 2 then
        local left, right = first, point
        if MG.GetClock(first, point) then left, right = point, first end
        if t.wave > 0 then
            local order = priorOrder(t)
            if order then t.groupOrdersLast[t.wave] = order end
        end
        local wave = t.wave + 1
        t.wave, t.spawn[wave], t.temp = wave, {left = left, right = right}, {}
        if wave <= 3 or wave == 8 then t.doing, t.standBy = copy(t.groupA), copy(t.groupB)
        else t.doing, t.standBy = copy(t.groupB), copy(t.groupA) end
        if wave == 8 then t.Timer = Now() end
        info('第' .. wave .. '轮：')
    end
end

function Dmu_P2.OnMarkerAdd(entityID, marker)
    local d = data()
    local t, cfg = d and d.Towers, config()
    if not t or not cfg or not markNames[marker] or not entityID then return end
    for job, member in pairs(MG.Party or empty) do
        if rolePriority[job] and member.id == entityID then
            local ready = #t.groupA == 4 and #t.groupB == 4
            if ready or not t.curMarks[job] then t.markCnt = t.markCnt + 1 end
            t.curMarks[job] = marker
            if ready then
                -- 未被消费的旧批次点名间隔超过 2 秒视为过期，避免错组或缺员永久堵死后续波次。
                if next(t.markCache) and t.markCacheAt and t.markCacheAt > 0 and TimeSince(t.markCacheAt) > 2000 then
                    t.markCache = {}
                end
                if t.markCache[job] or count(t.markCache) < 4 then
                    t.markCache[job] = marker
                    t.markCacheAt = Now()
                end
            elseif t.markCnt >= 8 then
                initGroups(t, cfg)
                if DM.BeLowState('P2T8InitMark') then DM.ChangeState('P2T8InitMark') end
            end
            return
        end
    end
end

local function currentDirection(t)
    if not t or not t.guideDir or not t.wave then return end
    local wave = t.wave
    return t.guideDir[wave <= 3 and 1 or wave <= 5 and 2 or wave <= 7 and 3 or 4]
end

function Dmu_P2.OnEntityChannel(entityID, spell)
    local d = data()
    if not d then return end
    if spell == 47804 or spell == 47839 or spell == 47840 then
        local state = spell == 47804 and 'P2T8Start' or 'P2TrineStart'
        if DM.BeLowState(state) then DM.ChangeState(state) end
    elseif kickRotation[spell] then
        local direction = currentDirection(d.Towers)
        if direction then direction.skill = spell end
    elseif spell == 47836 or spell == 47837 then
        local t = d.Towers
        local direction = currentDirection(t)
        if not direction or not entityID then return end
        direction.finish, t.kickPreSkill = true, direction.skill
        if not includes(t.kickBoss, entityID) then t.kickBoss[#t.kickBoss + 1] = entityID end
        t.kickTimer, t.kickDrawing = Now(), true
    elseif (spell == 47821 or spell == 47822) and d.Trine then
        d.Trine.WingId, d.Trine.WingTimer, d.Trine.WingDone = spell, Now(), false
    elseif spell == 50311 and d.FarNearDeath then
        d.FarNearDeath.OnDraw, d.FarNearDeath.Timer = true, Now()
    end
end

function Dmu_P2.OnEntityCast(_, spell)
    local d = data()
    if d and d.FarNearDeath and (spell == 50311 or spell == 47823) then
        d.FarNearDeath.OnDraw, d.FarNearDeath.Timer = false, 0
        if d.Trine then d.Trine.WingDone = false end
    end
    -- 双腕读条结束：停止双腕指路和矩形绘制，开始异三角安全区指路。
    if d and d.Trine and (spell == 47821 or spell == 47822) then
        d.Trine.WingId, d.Trine.WingTimer = 0, 0
        d.Trine.WingDone = true
    end
end

function Dmu_P2.OnEventObjectScriptFunc(entityID, a1, a2, a3)
    local d = data()
    if not d then return end
    local object = frameEntity(entityID)
    if not object then
        logOnce('P2Trine', 'missing_event_object_' .. tostring(entityID), '异三角事件物体不可用，跳过本次回调', {entityID = entityID})
    elseif d.Trine and (object.contentid == 2015154 or object.contentid == 2015155) then
        recordTrine(d.Trine, object, a1, a2, a3, entityID)
    end
end

local function towerEnd(t, cfg)
    if not t then return end
    if cfg.guide then guideGatherPoint(t, 4, 8, nil, cfg) end
    if t.kickTimer and t.kickTimer > 0 and TimeSince(t.kickTimer) > 5000 then DM.ChangeState('P2T8LastKick') end
end

local stages = {
    P2T8InitMark = function(d, cfg, canDraw) towerWave(d.Towers, cfg, canDraw) end,
    P2T8End = function(d, cfg) towerEnd(d.Towers, cfg) end,
    P2TrineStart = function(d, cfg, canDraw) updateTrine(d.Trine, cfg, canDraw) end,
}
local stageNames = {'P2T8InitMark', 'P2T8End', 'P2TrineStart'}

function Dmu_P2.Init(dm, m)
    DM, MG = dm, m
    frameDrawers, towerFlags = {}, {}
    local common = m.RaidCommon
    if common and common.createStateDispatcher then
        dispatch = common.createStateDispatcher(stages)
    else
        -- 独立 loadfile 时只分发本模块状态。
        dispatch = function(state, ...)
            local handler = stages[state]
            if handler then return handler(...) end
        end
    end
end

function Dmu_P2.Update()
    local d, cfg = data(), config()
    if not d or not cfg then return end
    local t, canDraw = d.Towers, cfg.draw and DM.drawersReady ~= false
    updateFeet(t, canDraw)
    if canDraw then drawTowerHeading(t) end
    updateWings(d.Trine, canDraw, cfg.guide)
    updateTrineGuide(d.Trine, cfg)
    updateFarNear(d.FarNearDeath, canDraw)
    if t and t.wave == 8 and t.Timer and TimeSince(t.Timer) > 10000 and DM.BeLowState('P2T8End') then
        DM.ChangeState('P2T8End')
        if cfg.towerGuide and DM.ClearMarks then DM.ClearMarks() end
    end
    if DM.StateNames then dispatch(DM.StateNames[MG.DancingMad.CurrentState], d, cfg, canDraw); return end
    for _, state in ipairs(stageNames) do
        if DM.InState(state) then dispatch(state, d, cfg, canDraw) end
    end
end

return Dmu_P2
