local Dmu_P5 = { StateName = 'P5' }
local DM, MG, common, dispatch
local frameDrawers, styles, empty = {}, {}, {}
local offlineCommon
local source = debug and debug.getinfo(1, 'S').source
local sourceDir = source and source:sub(1, 1) == '@' and (source:match('^@(.*[/\\])') or './')
local chaosVortexDrawDuration = 5200

local function Cfg() return MG.Config.DmuCfg.P5 end
local function Data() return MG.DancingMad and MG.DancingMad.P5 end
local function finite(value) return type(value) == 'number' and math.abs(value) < math.huge end
local function validID(id) return finite(id) and id > 0 and id % 1 == 0 end
local function object(value) return type(value) == 'table' or type(value) == 'userdata' end
local function validPos(pos) return object(pos) and finite(pos.x) and finite(pos.z) end
local function canDraw() return Cfg().draw and DM.drawersReady ~= false end
local function plusEnabled() return ArgusDrawsPlus and ArgusDrawsPlus.getEnabled and ArgusDrawsPlus.getEnabled() end

local function currentEntity(id)
    local get = MG.GetFrameEntity or (TensorCore and TensorCore.mGetEntity)
    if validID(id) and get then return get(id) end
end

local function resetOrchestra() return { FirstHitTimer = 0, FirstHits = {} } end
local function newGroundFire()
    return { Info = {}, Lines = {}, PendingByEntity = {}, SeenStarts = {}, LineCount = 0, GroupCount = 0 }
end
local function point(x, z) return { x = x, y = 0, z = z } end
function Dmu_P5.ResetState()
    return {
        UltimaRepeater = {}, DisChannel = 0, Blood = { Aoe = {}, AoeOut = {}, GuideData = {}, drawData = {} },
        MaddeningOrchestra = resetOrchestra(),
        Celestriad = { groupBuffPos = {}, wave = 0, CastingTowers = {}, Guiding = {}, GuideData = {},
            GuideDataOut = {}, GuideDataIn = {}, castingCache = {}, CatastrophicChoiceId = 0 },
        GroundFire = newGroundFire(),
        Forsaken = { wave = 1, AoeInfos = {}, Guide = {}, hasCast = {} },
    }
end

local function groundFireGuideEnabled()
    local data, cfg = Data(), Cfg()
    return cfg.guide and cfg.groundFireGuide and (not data.DisChannel or data.DisChannel == 0
            or TimeSince(data.DisChannel) < chaosVortexDrawDuration - 2000)
end

local invincibleIds = { 82, 1836, 409, 811, 3255 }
local invincibleByTank = { [19] = 82, [21] = 409, [37] = 1836 }
local function hasInvincibleBuff(id, buffId)
    local buff = TensorCore.getBuff(id, buffId)
    return buff and finite(buff.duration) and buff.duration > 1.5
end

local function isTankInvincible(id)
    local mt = currentEntity(id)
    local job = mt and mt.job
    if invincibleByTank[job] then return hasInvincibleBuff(id, invincibleByTank[job]) end
    if job == 32 then
        -- 黑骑的两种无敌用当前快照确认具体状态。
        if type(mt.buffs) == 'table' then
            for _, buff in pairs(mt.buffs) do
                if (buff.id == 811 or buff.id == 3255) and finite(buff.duration) and buff.duration > 1.5 then
                    return hasInvincibleBuff(id, buff.id)
                end
            end
            return false
        end
        return hasInvincibleBuff(id, 811) or hasInvincibleBuff(id, 3255)
    end
    for _, candidate in ipairs(invincibleIds) do
        if hasInvincibleBuff(id, candidate) then return true end
    end
    return false
end

local function getBoss(data)
    if data.KefkaID then return currentEntity(data.KefkaID) end
    if data.Kefka then
        data.KefkaID = data.Kefka.id
        return currentEntity(data.KefkaID)
    end
    if not (Argus and Argus.getEntityModel and Argus.isEntityVisible
            and TensorCore.entityList and type(Now) == 'function') then return end
    local now = Now()
    if data.bossSearchTime and now >= data.bossSearchTime and now - data.bossSearchTime < 250 then return end
    data.bossSearchTime = now
    for _, entity in pairs(TensorCore.entityList('contentid=7131') or empty) do
        if object(entity) and validID(entity.id) and entity.alive ~= false
                and Argus.getEntityModel(entity.id) == 19511 and Argus.isEntityVisible(entity) then
            data.KefkaID, data.Kefka = entity.id, entity
            return entity
        end
    end
end

local function frameDrawer(key, ...)
    if MG.GetFrameDrawer then return MG.GetFrameDrawer(frameDrawers, key, ...) end
end

local function styledDrawer(key, gradient, ...)
    local drawer = frameDrawer(key, ...)
    if not drawer then return end
    local main = MG.Config.Main
    local flags = main and main.DrawerType
    local style = styles[key]
    if not style or style.drawer ~= drawer or style.flags ~= flags then
        if gradient and drawer.setGradient then drawer:setGradient(0, 0.15, 0) end
        if flags ~= nil and drawer.setRenderFlags then drawer:setRenderFlags(flags) end
        styles[key] = { drawer = drawer, flags = flags }
    end
    return drawer
end


local groundFireStep = math.sqrt(50)
local groundFireGroupWindow = 200
local groundFireCastMatchDistanceSq = 0.25 * 0.25

-- 地火状态分两层：Lines 记录日志还原出的真实七连爆炸，Guides 为八个职能分别保存两步法路线。
-- 攻略两步法以每名玩家所在的 3x3 小格为基准；左右列表示该小格会被哪一列地火扫过。
local groundFireGuidePos = {
    MT = { left = 3, right = 3, x = 100, z = 100 },
    ST = { left = 3, right = 3, x = 100, z = 100 },
    D1 = { left = 3, right = 3, x = 100, z = 100 },
    D2 = { left = 3, right = 3, x = 100, z = 100 },
    D3 = { left = 4, right = 2, x = 100, z = 90 },
    D4 = { left = 2, right = 4, x = 100, z = 110 },
    H1 = { left = 2, right = 2, x = 90, z = 100 },
    H2 = { left = 4, right = 4, x = 110, z = 100 },
}

local groundFireGuideRoles = { 'MT', 'ST', 'H1', 'H2', 'D1', 'D2', 'D3', 'D4' }

local function newGroundFireGuides()
    -- 八职能面对同一批爆炸，各自保留路线与落点。
    local guides, hits, seen = {}, {}, {}
    for _, job in ipairs(groundFireGuideRoles) do
        local pos = groundFireGuidePos[job]
        guides[job] = { left = pos.left, right = pos.right, x = pos.x, z = pos.z,
            Seen = seen, Rels = {}, Points = {}, Hits = hits, PointTriggers = {} }
    end
    return guides
end

local function resetGroundFire()
    local state = newGroundFire()
    state.Guides = newGroundFireGuides()
    Data().GroundFire = state
end

local groundFireState = function()
    local state = Data().GroundFire
    if state == nil or state.Lines == nil then
        resetGroundFire()
        state = Data().GroundFire
    end
    state.Info = state.Info or {}
    state.Lines = state.Lines or {}
    state.PendingByEntity = state.PendingByEntity or {}
    state.SeenStarts = state.SeenStarts or {}
    state.LineCount = state.LineCount or 0
    state.GroupCount = state.GroupCount or 0
    state.Guides = state.Guides or newGroundFireGuides()
    return state
end

local groundFireGuideActive = function()
    local state = groundFireState()
    local enabled = groundFireGuideEnabled()
    if state.GuideEnabled ~= enabled then
        state.GuideEnabled = enabled
        state.Guides = newGroundFireGuides()
    end
    return enabled, state.Guides
end

local groundFireDirs = { { 3, 0 }, { 2, 1 } }
local function groundFireDirFromPair(a, b) return groundFireDirs[a][b] end

local cardinalX, cardinalZ = { 0, -5, 0, 5 }, { -5, 0, 5, 0 }
local function groundFireCardinalPoints(x, z, dir4, clockwise)
    local first, second, last = dir4 + 1, (dir4 + (clockwise and 3 or 1)) % 4 + 1, (dir4 + 2) % 4 + 1
    return { point(x + cardinalX[first], z + cardinalZ[first]),
        point(x + cardinalX[second], z + cardinalZ[second]), point(x + cardinalX[last], z + cardinalZ[last]) }
end

local groundFireDiagonalPoint = function(x, z, dirN4)
    local dx = (dirN4 == 0 or dirN4 == 1) and -2.5 or 2.5
    local dz = (dirN4 == 0 or dirN4 == 3) and -2.5 or 2.5
    return { x = x + dx, y = 0, z = z + dz }
end

local groundFirePointInHit = function(point, hit)
    local dx = point.x - hit.x
    local dz = point.z - hit.z
    return dx * dx + dz * dz < hit.radius * hit.radius
end

local updateGroundFirePointTriggers = function(state, index)
    -- 每个落点只取最大的可用顺序。向前一个落点移动时，只需继续查更早的顺序。
    -- 地火顺序始终为正数；找不到匹配时记 0，前面的落点也无需再查。
    local points, triggers = state.Points, {}
    local orders, byOrder = index.orders, index.byOrder
    local orderIndex = #orders
    for i = #points, 1, -1 do
        local point, triggerOrder = points[i], 0
        while orderIndex > 0 do
            local order = orders[orderIndex]
            orderIndex = orderIndex - 1
            local hits = byOrder[order]
            for j = 1, #hits do
                if groundFirePointInHit(point, hits[j]) then
                    triggerOrder = order
                    break
                end
            end
            if triggerOrder ~= 0 then break end
        end
        triggers[i] = triggerOrder
    end
    state.PointTriggers = triggers
end

-- 每条线连续追加七枚地火。旧版保留的战斗状态也从已有 Hits 建立同一份索引。
local function groundFireHitIndex(shared)
    local hits = shared.Hits
    local hitCount = #hits
    local index = shared.HitIndex
    if not index or not index.orders or index.hits ~= hits or index.count > hitCount then
        index = { hits = hits, count = 0, byOrder = {}, orders = {}, firstByLine = {} }
        shared.HitIndex = index
    end
    local orders, byOrder = index.orders, index.byOrder
    for i = index.count + 1, hitCount do
        local hit = hits[i]
        local order = hit.order
        local group = byOrder[order]
        if not group then
            group = {}
            byOrder[order] = group
            local pos = #orders + 1
            while pos > 1 and orders[pos - 1] > order do
                orders[pos] = orders[pos - 1]
                pos = pos - 1
            end
            orders[pos] = order
        end
        group[#group + 1] = hit
        if hit.step == 0 then index.firstByLine[hit.lineID] = i end
    end
    index.count = hitCount
    return index
end

local groundFireTriggerResolved = function(state, pointIndex, byOrder)
    local triggerOrder = state.PointTriggers[pointIndex]
    if triggerOrder == nil then
        return false
    elseif triggerOrder == 0 then
        return true
    end
    local candidates = byOrder[triggerOrder]
    if not candidates then return false end
    local found = false
    for _, hit in ipairs(candidates) do
        if groundFirePointInHit(state.Points[pointIndex], hit) then
            found = true
            if not hit.resolved then
                return false
            end
        end
    end
    return found
end

local updateGroundFireCurrentPoint = function(state, byOrder)
    local pointIndex
    for i = 1, #state.Points do
        if not groundFireTriggerResolved(state, i, byOrder) then
            break
        end
        pointIndex = i
    end
    state.CurrentPointIndex = pointIndex
end

local tryBuildGroundFireRoute = function(state)
    local r = state.Rels
    local relCount = #r
    local isRel = function(rel)
        return rel == 1 or rel == 2
    end
    local buildFull = function(dir4, clockwise)
        if dir4 == nil or state.Done then return end
        state.Done = true
        state.Points = groundFireCardinalPoints(state.x, state.z, dir4, clockwise)
    end

    -- 信息未收齐时先给第一步斜角；收齐 14/25/36 的相对列关系后再补完整路线。
    if relCount <= 3 and isRel(r[relCount]) and not state.InitialDone then
        local dirN4 = relCount == 2 and (r[relCount] == 1 and 2 or 0) or (r[relCount] == 1 and 3 or 1)
        state.InitialDone = true
        state.Points = { groundFireDiagonalPoint(state.x, state.z, dirN4) }
    end

    if relCount == 2 then
        if isRel(r[1]) and isRel(r[2]) then
            buildFull(groundFireDirFromPair(r[1], r[2]), r[1] == r[2])
        elseif isRel(r[1]) and r[2] == 0 and not state.HalfDone then
            local dirN4 = r[1] == 1 and 3 or 1
            state.HalfDone = true
            state.Points = { groundFireDiagonalPoint(state.x, state.z, dirN4),
                groundFireDiagonalPoint(state.x, state.z, (dirN4 + 2) % 4) }
        end
    elseif relCount == 3 and r[1] == 0 and isRel(r[2]) and isRel(r[3]) then
        buildFull(groundFireDirFromPair(r[3], r[2]), r[2] ~= r[3])
    elseif relCount == 4 then
        if r[1] == 0 and r[2] == 0 and isRel(r[3]) and isRel(r[4]) then
            buildFull(groundFireDirFromPair(r[3], r[4]), r[3] == r[4])
        elseif isRel(r[1]) and r[2] == 0 and isRel(r[4]) and not state.Done then
            local points = groundFireCardinalPoints(state.x, state.z,
                    groundFireDirFromPair(r[1], r[4]), r[1] == r[4])
            state.Done = true
            local count = #state.Points
            state.Points[count + 1], state.Points[count + 2] = points[2], points[3]
        end
    end
end

local recordGroundFireGuideRelation = function(state, line)
    -- 每组两条平行线只取靠 3x3 小格一侧的一条做 14/25/36 判定；另一条仍参与真实范围计算。
    local col = (math.floor(((line.pos[1].x - 70) / 5) + 0.5) % 7) + 1
    if col > 3 then return end
    local candidateCol = line.pos[1].x < 100 and state.left or state.right
    table.insert(state.Rels, (col + 1 - candidateCol) % 3)
    tryBuildGroundFireRoute(state)
end

local recordGroundFireGuideLine = function(line)
    local enabled, guides = groundFireGuideActive()
    if not enabled then return end
    local shared = guides[groundFireGuideRoles[1]]
    if shared.Seen[line.id] then return end
    shared.Seen[line.id] = true
    for step = 0, 6 do
        local pos = line.pos[step + 1]
        table.insert(shared.Hits, {
            lineID = line.id, step = step, order = line.group * 10 + step,
            x = pos.x, z = pos.z, radius = line.radius, resolved = false,
        })
    end
    for _, job in ipairs(groundFireGuideRoles) do
        recordGroundFireGuideRelation(guides[job], line)
    end
    -- 同一事件中先完成全部路线变化，再一次求解；不延迟到下一帧。
    local index = groundFireHitIndex(shared)
    local byOrder = index.byOrder
    for _, job in ipairs(groundFireGuideRoles) do
        local state = guides[job]
        updateGroundFirePointTriggers(state, index)
        updateGroundFireCurrentPoint(state, byOrder)
    end
end

---@param aoeInfo DirectionalAOE
local startGroundFire = function(aoeInfo)
    if not (validID(aoeInfo.entityID) and validPos(aoeInfo) and finite(aoeInfo.heading)) then return end
    if not Cfg().draw and not groundFireGuideActive() then return end
    local state = groundFireState()
    local startKey = tostring(aoeInfo.entityID)
            .. ':' .. tostring(math.floor(aoeInfo.x * 100 + 0.5))
            .. ':' .. tostring(math.floor(aoeInfo.z * 100 + 0.5))
            .. ':' .. tostring(math.floor(aoeInfo.heading * 10000 + 0.5))
    if state.SeenStarts[startKey] then return end
    state.SeenStarts[startKey] = true
    -- 同一批两条平行线在日志中几乎同时出现，按 200ms 窗口归为同一组。
    local now = Now()
    if state.LastGroupAt == nil or now - state.LastGroupAt > groundFireGroupWindow then
        state.GroupCount = state.GroupCount + 1
        state.LastGroupAt = now
    end
    state.LineCount = state.LineCount + 1
    local line = { id = state.LineCount, entityID = aoeInfo.entityID, group = state.GroupCount,
        radius = tonumber(aoeInfo.aoeLength) or 6, pos = {}, resolvedStep = 0, active = false }
    local dx, dz = math.sin(aoeInfo.heading) * groundFireStep, math.cos(aoeInfo.heading) * groundFireStep
    for step = 0, 6 do
        line.pos[step + 1] = point(aoeInfo.x + dx * step, aoeInfo.z + dz * step)
    end
    table.insert(state.Lines, line)
    state.PendingByEntity[line.entityID] = line
    recordGroundFireGuideLine(line)
end

local groundFireCastPosition = function(entityID, castPos)
    if validPos(castPos) then return castPos end
    local entity = currentEntity(entityID)
    if entity and validPos(entity.pos) then return entity.pos end
end

local findGroundFireLineForStep = function(pos)
    if not pos then return end
    -- 后续爆炸按实测施法坐标匹配预计算轨迹，并优先较早组，防止并行线路串线。
    local bestLine, bestIndex, bestDistanceSq
    for _, line in ipairs(groundFireState().Lines) do
        local index = line.resolvedStep + 1
        local target = line.pos[index]
        if line.active and target ~= nil then
            local dx = target.x - pos.x
            local dz = target.z - pos.z
            local distanceSq = dx * dx + dz * dz
            if distanceSq <= groundFireCastMatchDistanceSq
                    and (bestDistanceSq == nil
                    or line.group < bestLine.group
                    or line.group == bestLine.group and distanceSq < bestDistanceSq
                    or line.group == bestLine.group and distanceSq == bestDistanceSq and line.id < bestLine.id)
            then
                bestLine = line
                bestIndex = index
                bestDistanceSq = distanceSq
            end
        end
    end
    return bestLine, bestIndex
end

local markGroundFireGuideResolved = function(line, resolvedIndex)
    local enabled, guides = groundFireGuideActive()
    if not enabled then return end
    local index = groundFireHitIndex(guides[groundFireGuideRoles[1]])
    local first = index.firstByLine[line.id]
    if first then
        for i = first, first + resolvedIndex - 1 do index.hits[i].resolved = true end
    end
    -- resolved 不参与触发顺序求解；结算只推进各自的当前落点。
    for _, job in ipairs(groundFireGuideRoles) do
        updateGroundFireCurrentPoint(guides[job], index.byOrder)
    end
end

local castGroundFire = function(entityID, spellID, castPos)
    local state = groundFireState()
    local line, resolvedIndex
    if spellID == 47932 then
        line = state.PendingByEntity[entityID]
        resolvedIndex = 1
    else
        line, resolvedIndex = findGroundFireLineForStep(groundFireCastPosition(entityID, castPos))
    end
    if line == nil or resolvedIndex == nil or resolvedIndex <= line.resolvedStep then return end
    line.resolvedStep = resolvedIndex
    if not line.active then
        line.active = true
        state.PendingByEntity[entityID] = nil
        table.insert(state.Info, line)
    end
    markGroundFireGuideResolved(line, resolvedIndex)
end

local drawingGroundFireGuide = function()
    local enabled, guides = groundFireGuideActive()
    if not enabled then return end
    -- FrameMultiD 按当前玩家职能取点，因此指导者模式与本人模式使用同一份机制状态。
    local guideData = {}
    for _, job in ipairs(groundFireGuideRoles) do
        local state = guides[job]
        guideData[job] = state.Points[state.CurrentPointIndex]
    end
    if next(guideData) then MG.FrameMultiD(guideData, 0.45) end
end

local function drawGroundFire()
    local count = Cfg().groundCnt
    if not canDraw() or not finite(count) or count <= 0 then return end
    local drawers = { DM.redDrawer, DM.orangeDrawer, DM.yellowDrawer, DM.cyanDrawer, DM.greenDrawer }
    for _, line in ipairs(groundFireState().Info) do
        for offset = 0, count - 1 do
            local pos = line.pos[line.resolvedStep + offset + 1]
            if pos ~= nil then
                local drawer = drawers[math.min(offset + 1, 5)]
                if drawer then drawer:addCircle(pos.x, MG.drawerY, pos.z, line.radius) end
            end
        end
    end
end

local towerFilter = 'contentid=2015294;2015295;2015296'
local towerColors, towerBuffs = { 'TowerFire', 'TowerIce', 'TowerThunder' }, { 2902, 2903, 2998 }
local allowedTowers = { [2015294] = true, [2015295] = true, [2015296] = true }
local function towersActive() return DM.InState('P5Celestriad') or DM.InState('P5CelestriadGetData') end

local function towerDiagnostic(state, reason)
    if not MG.LogOnce then return end
    MG.LogOnce('P5Celestriad', reason, '三星踩塔数据尚未齐全', {
        reason = reason, wave = state.wave, effects = table.size(state.effects or empty),
        fire = #(state.TowerFire or empty), ice = #(state.TowerIce or empty),
        thunder = #(state.TowerThunder or empty), marked = state.markedCount or 0,
        unmarked = state.unmarkedCount or 0, active = table.size(state.lit or state.castingCache),
    }, true)
end

local function orderTowerGroup(all, group)
    for _, tower in ipairs(group) do all[#all + 1] = tower end
    if #group ~= 3 then return end
    local center, anchor, angles = DM.Center, group[1], {}
    for _, tower in ipairs(group) do if tower.id < anchor.id then anchor = tower end end
    local base = math.atan2(anchor.pos.z - center.z, anchor.pos.x - center.x)
    -- 同色三塔相邻。用同组塔为极角起点，避免跨过 ±π 时首尾颠倒。
    for _, tower in ipairs(group) do
        local angle = math.atan2(tower.pos.z - center.z, tower.pos.x - center.x) - base
        angles[tower.id] = (angle + math.pi) % (math.pi * 2) - math.pi
    end
    table.sort(group, function(a, b)
        if angles[a.id] == angles[b.id] then return a.id < b.id end
        return angles[a.id] < angles[b.id]
    end)
end

local function collectTowers(state, towers)
    local groups, all, index = { {}, {}, {} }, {}, {}
    for id, tower in pairs(towers) do
        if validID(id) and object(tower) and tower.id == id and allowedTowers[tower.contentid]
                and tower.alive ~= false and validPos(tower.pos) and (tower.pos.x ~= 0 or tower.pos.z ~= 0) then
            local group = groups[tower.contentid - 2015293]
            group[#group + 1], index[id] = tower, tower
        end
    end
    for i, name in ipairs(towerColors) do
        orderTowerGroup(all, groups[i])
        state[name] = groups[i]
    end
    state.AllTowers, state.towersByID, state.indexedTowers = all, index, all
end

local function towerByID(state, id)
    if state.AllTowers ~= state.indexedTowers then
        state.towersByID = {}
        for _, tower in ipairs(state.AllTowers or empty) do state.towersByID[tower.id] = tower end
        state.indexedTowers = state.AllTowers
    end
    return state.towersByID and state.towersByID[id]
end

local function stopResolving(state)
    if state.resolver then state.resolver.clear() end
end

local function sameTowerPoint(a, b)
    return math.abs(a.x - b.x) < 0.1 and math.abs(a.z - b.z) < 0.1
end

local function onTowerRing(x, z)
    local dx, dz = x - DM.Center.x, z - DM.Center.z
    return math.abs(dx * dx + dz * dz - 100) <= 1
end

-- 三星的地效自带完整落点。只保存本轮的九个地效，亮塔时再按物件 ID 确认激活。
function Dmu_P5.OnAddGroundEffect(id, kind, flags, _, key, a1, _, _, _, _, _, _, _, _, status, _, x, y, z)
    local data = Data()
    if not data or not DM.InState('P5Celestriad') or kind ~= 7 or flags ~= 5 or status ~= 2
            or not allowedTowers[key] or not validID(id) or id == 0xE0000000 or id ~= a1
            or not finite(x) or not finite(y) or not finite(z) or not onTowerRing(x, z) then return end
    local state = data.Celestriad
    if not state.effects or state.settled or state.layoutReady then return end
    local effects, pos = state.effects, { x = x, y = y, z = z }
    for otherID, effect in pairs(effects) do
        local samePoint = sameTowerPoint(effect.pos, pos)
        if otherID == id or samePoint then
            if otherID == id and samePoint and key == effect.contentid then return end
            towerDiagnostic(state, 'conflicting_effect')
            return
        end
    end
    effects[id] = { id = id, contentid = key, pos = pos }
end

-- 地效尚未收齐时，由已亮塔的 ID 核实整批实体。只用同帧的完整快照，不跨帧拼接实体。
local function readTowerSnapshot(state)
    if table.size(state.lit) < 4 then return end
    local result = {}
    for id, tower in pairs(TensorCore.entityList(towerFilter) or empty) do
        if validID(id) and object(tower) and tower.id == id and allowedTowers[tower.contentid]
                and tower.alive == true and validPos(tower.pos) and finite(tower.pos.y)
                and onTowerRing(tower.pos.x, tower.pos.z) then
            local model = tower.modelid or (Argus and Argus.getEntityModel and Argus.getEntityModel(id))
            if model ~= tower.contentid then return end
            for _, other in pairs(result) do
                if sameTowerPoint(other.pos, tower.pos) then return end
            end
            result[id] = { id = id, contentid = tower.contentid, pos = point(tower.pos.x, tower.pos.z) }
        end
    end
    if table.size(result) ~= 9 then return end
    for id, effect in pairs(state.effects) do
        local tower = result[id]
        if not tower or tower.contentid ~= effect.contentid or not sameTowerPoint(tower.pos, effect.pos) then return end
    end
    for id in pairs(state.lit) do if not result[id] then return end end
    return result
end

local function recordTower(state, tower)
    if state.wave >= 3 or not validPos(tower.pos) then return end
    local direction = TensorCore.getHeadingToTarget(DM.Center, tower.pos)
    if not finite(direction) then return end
    local cache = state.castingCache
    cache[tower.id] = { Obj = tower, dir = direction }
    if table.size(cache) == 4 then
        state.wave = state.wave + 1
        state.CastingTowers[state.wave], state.castingCache = cache, {}
        MG.Info('第' .. state.wave .. '波踩塔。', false, true)
        if state.wave == 3 then stopResolving(state) end
    end
end

local function resolveTowers(state, candidates)
    if not state.resolver or state.wave >= 3 then return end
    local resolved = state.resolver.resolve(candidates)
    for _, tower in pairs(resolved or empty) do recordTower(state, tower) end
end

local function findNextTower(casting, pos, headings)
    local heading = TensorCore.getHeadingToTarget(DM.Center, pos)
    if not finite(heading) then return end
    for i = 1, 9 do
        local direction = heading - math.pi * 2 / 9 * i
        for id, tower in pairs(casting) do
            local angle = headings[id]
            if not angle then
                angle = TensorCore.getHeadingToTarget(DM.Center, tower.Obj.pos)
                headings[id] = angle
            end
            if finite(angle) and MG.IsSameDirection(direction, angle, 0.1) then return id, tower.Obj end
        end
    end
end

local function guideTowers(state)
    local wave = state.wave
    local casting, start = state.CastingTowers[wave], state.groupBuffPos[wave]
    if state.settled == wave or not (Cfg().guide and casting and start and state.groupNoBuff) then return end
    local guide = state.GuideData[wave]
    if not guide or table.size(guide) < 8 then
        local nextStart, used, occupied, headings = {}, {}, {}, {}
        guide = {}
        for job, pos in pairs(start) do
            local id, tower = findNextTower(casting, pos, headings)
            if tower then
                guide[job] = tower.pos
                if not used[id] then occupied[#occupied + 1], used[id] = id, true end
                local group = state[towerColors[tower.contentid - 2015293]]
                if wave < 3 and group and group[3] then nextStart[job] = group[3].pos end
            end
        end
        if #occupied ~= 3 or table.size(guide) ~= 6 or #state.groupNoBuff ~= 2 then
            return
        end
        for id, tower in pairs(casting) do
            if not used[id] then
                for _, job in ipairs(state.groupNoBuff) do guide[job] = tower.Obj.pos end
                break
            end
        end
        state.GuideData[wave], state.Guiding[wave] = guide, occupied
        if wave < 3 then state.groupBuffPos[wave + 1] = nextStart end
    end
    local choice = state.CatastrophicChoiceId
    if not next(guide) then return end
    if choice == 0 then MG.FrameMultiD(guide); return end
    local key = choice == 49742 and 'GuideDataOut' or 'GuideDataIn'
    local cache = state[key] or {}
    state[key] = cache
    if cache[wave] then MG.FrameMultiD(cache[wave]); return end
    local points, radius = {}, choice == 49742 and 11 or 8
    for job, pos in pairs(guide) do
        local target = MG.GetPointAtDistance(DM.Center, pos, radius)
        if not validPos(target) then return end
        points[job] = point(target.x, target.z)
    end
    cache[wave] = points
    MG.FrameMultiD(points)
end

local function drawTowerChoice(state, boss)
    local choice = state.CatastrophicChoiceId
    if not canDraw() or (choice ~= 49742 and choice ~= 49743) or not (boss and validPos(boss.pos)) then return end
    local plus, out = plusEnabled(), choice == 49742
    local key = 'Dmu_P5.Update.' .. (out and (plus and 7 or 8) or (plus and 9 or 10))
    local drawer
    if plus then drawer = styledDrawer(key, true, 0, 0, 0, 1, 2, -1)
    else drawer = frameDrawer(key, 1, 0, 0, out and 0.3 or 0.4, 2) end
    if not drawer then return end
    local x, z = boss.pos.x, boss.pos.z
    if out then drawer:addCircle(x, MG.drawerY, z, 10)
    else drawer:addDonut(x, MG.drawerY, z, 10, 25) end
end

-- 六人的属性和九座塔可能分批到达，完整的初始分组只读取一次。
local function collectTowerParty(state)
    if state.initialColors or not TensorCore.hasBuff then return end
    local colors, unmarked, seen, counts = {}, {}, {}, {0, 0, 0}
    for job, member in pairs(MG.Party or empty) do
        if not validID(member.id) or seen[member.id] then return end
        seen[member.id] = true
        for i, buff in ipairs(towerBuffs) do
            if TensorCore.hasBuff(member.id, buff) then
                if colors[job] then return end
                colors[job] = towerColors[i]
                counts[i] = counts[i] + 1
            end
        end
        if not colors[job] then unmarked[#unmarked + 1] = job end
    end
    state.markedCount, state.unmarkedCount = table.size(colors), #unmarked
    if counts[1] == 2 and counts[2] == 2 and counts[3] == 2 and #unmarked == 2 then
        state.initialColors, state.groupNoBuff = colors, unmarked
    end
end

local function collectTowerFrame(state)
    if state.settled then return end
    collectTowerParty(state)
    if state.effects and not state.layoutReady then
        local towers = table.size(state.effects) == 9 and state.effects or readTowerSnapshot(state)
        if not towers then return end
        collectTowers(state, towers)
    end
    for _, color in ipairs(towerColors) do
        if not state[color] or #state[color] ~= 3 then
            if state.effects then return end
            -- 热重载时可能已错过三星读条，沿用当前阶段的实体解析器。
            local towers = TensorCore.entityList(towerFilter) or empty
            collectTowers(state, towers)
            resolveTowers(state, towers)
            return
        end
    end
    if state.effects and not state.layoutReady then
        state.layoutReady = true
        for id in pairs(state.lit) do
            local tower = towerByID(state, id)
            if tower then recordTower(state, tower) end
        end
    end
    if not state.groupBuffPos[1] then
        if not state.initialColors then return end
        local starts = {}
        for job, color in pairs(state.initialColors) do starts[job] = state[color][3].pos end
        state.groupBuffPos[1] = starts
        if state.wave == 0 and not state.effects then return end
    end
    DM.ChangeState('P5CelestriadGetData')
    return true
end

local function updateTowers(data, boss, phase)
    local state = data.Celestriad
    -- 钢铁和月环只取决于本体读条，塔或属性尚未收齐时也要画。
    drawTowerChoice(state, boss)
    if phase == 'P5Celestriad' and not collectTowerFrame(state) then return end
    resolveTowers(state)
    guideTowers(state)
end

function Dmu_P5.OnEventObjectScriptFunc(id, a1, a2)
    local data = Data()
    if not data or not towersActive() or not validID(id) then return end
    local state = data.Celestriad
    if a1 == 16 and a2 == 32 and state.wave < 3 then
        -- 亮塔与地效可能跨帧到达，先记住本波激活的物件，重复回调不重复计数。
        if state.lit then
            if state.lit[id] then return end
            state.lit[id] = true
            if not state.layoutReady then return end
        end
        local tower = towerByID(state, id)
        if tower then
            if tower.alive ~= false then recordTower(state, tower) end
        elseif not state.effects and common and common.createPendingEntityResolver then
            state.resolver = state.resolver or common.createPendingEntityResolver {
                filter = towerFilter, timeoutMs = 2000, allowedContentIDs = allowedTowers,
                validPosition = function(pos) return pos.x ~= 0 or pos.z ~= 0 end,
            }
            state.resolver.register(id)
        end
    elseif a1 == 1 and a2 == 64 then
        local casting = state.CastingTowers[state.wave]
        local wasLit = state.lit and state.lit[id]
        if state.lit then state.lit[id] = nil end
        if casting and casting[id] then
            if state.settled == state.wave then return end
            if not state.groupBuffPos[1] then towerDiagnostic(state, 'missing_party') end
        elseif state.castingCache[id] or (wasLit and state.wave == 0 and not state.layoutReady) then
            -- 等到实际熄塔才结束本波，不能拿下一波第一座塔填补上一波的空缺。
            towerDiagnostic(state, 'incomplete_wave')
            state.castingCache = {}
            state.wave = state.wave + 1
        else
            return
        end
        state.settled = state.wave
        stopResolving(state)
        if state.wave == 3 then DM.ChangeState('P5CelestriadEnd') end
    end
end

local function partyPoint(pos)
    local guide = {}
    for job in pairs(MG.Party or empty) do guide[job] = pos end
    return next(guide) and guide
end

local floodPos = { point(100, 98), point(102, 100), point(100, 102), point(98, 100) }
local bloodGuide = { 'Cross34', 'Cross14', 'Cross12', 'Cross12' }

local function inBlood(aoe, pos)
    if not (validPos(aoe) and validPos(pos) and finite(aoe.heading)) then return false end
    local dist = (pos.x - aoe.x) * math.cos(aoe.heading) - (pos.z - aoe.z) * math.sin(aoe.heading)
    return math.abs(dist) <= 5
end

local function findBloodCross(data, index, cross, opposite)
    if data[cross] then return end
    for _, pos in ipairs(floodPos) do
        if inBlood(data.Aoe[index], pos) and inBlood(data.Aoe[index + 1], pos) then
            local dis = TensorCore.getDistance2d(DM.Center, pos)
            local dir = TensorCore.getHeadingToTarget(DM.Center, pos)
            data[cross], data[opposite] = pos, TensorCore.getPosInDirection(DM.Center, dir + math.pi, dis)
            return
        end
    end
end

local function drawCurBlood(blood, drawer, wave)
    local inner, outer = blood.Aoe[wave], blood.AoeOut[wave]
    if not (drawer and validPos(inner) and validPos(outer) and finite(inner.heading) and finite(outer.heading)) then return end
    drawer:addRect(inner.x, MG.drawerY, inner.z, 40, 10, inner.heading)
    drawer:addRect(outer.x, MG.drawerY, outer.z, 40, 10, outer.heading)
end

local function arrowData(from, to)
    if not (validPos(from) and validPos(to)) then return end
    local h = TensorCore.getHeadingToTarget(from, to)
    local l = TensorCore.getDistance2d(from, to)
    return { h = h, l = l, p = TensorCore.getPosInDirection(from, h, 0.55) }
end

local function drawBloodArrow(data, wave)
    local cache = data.drawData or {}
    data.drawData = cache
    cache.first = cache.first or arrowData(data.Cross34, data.Cross14)
    cache.second = cache.second or arrowData(data.Cross14, data.Cross12)
    if not (cache.first and cache.second) then return end
    local start = wave < 3 and 1 or 3
    for i = start, start == 1 and 2 or 3 do
        local arrow = i == 1 and cache.first or cache.second
        local drawer = frameDrawer('drawBloodArrow.' .. i, 0, 1, 0, 1, 1)
        if drawer and validPos(arrow.p) then
            drawer:addArrow(arrow.p.x, 0, arrow.p.z, arrow.h, arrow.l - 1.3, 0.1, 0.3, 0.2, true)
        end
    end
end

local function updateBlood(data, _, wave)
    local blood = data.Blood
    findBloodCross(blood, 1, 'Cross12', 'Cross34')
    findBloodCross(blood, 2, 'Cross23', 'Cross14')
    if canDraw() then
        drawBloodArrow(blood, wave)
        local last = math.min(wave + 1, 4)
        if blood.Aoe[last] and blood.AoeOut[last] then
            drawCurBlood(blood, DM.redDrawer, wave)
            if wave < 4 then drawCurBlood(blood, DM.yellowDrawer, last) end
        end
    end
    local pos = blood[bloodGuide[wave]]
    if Cfg().guide and pos then
        local index = math.min(wave, 3)
        local guide = blood.GuideData[index]
        if guide then MG.FrameMultiD(guide)
        else blood.GuideData[index] = partyPoint(pos) end
    end
end

local ultimaRepeater = {}
for i, role in ipairs(groundFireGuideRoles) do
    if i <= 2 then ultimaRepeater[role] = point(100, 92)
    elseif i <= 4 then ultimaRepeater[role] = point(94.34, 105.66)
    else ultimaRepeater[role] = point(105.66, 105.66) end
end

local function updateUltimaRepeater(data)
    if not Cfg().guide then return end
    local index = MG.DancingMad.CurrentState
    if not index then return end
    local record = data.UltimaRepeater[index]
    if record and record.StIn then
        local guide = record.StIn
        if record.curMt and record.StOut and isTankInvincible(record.curMt.id) then guide = record.StOut end
        MG.FrameMultiD(guide)
        return
    end
    record = { StIn = ultimaRepeater }
    data.UltimaRepeater[index] = record
    local mt = TensorCore.getEntityByGroup('Main Tank', 'Nearest')
    local party = MG.Party
    if not (mt and validID(mt.id) and party) then return end
    record.curMt = { id = mt.id }
    local stRole = party.MT and party.MT.id == mt.id and 'ST' or 'MT'
    if party[stRole] then
        local guide = {}
        for job, pos in pairs(ultimaRepeater) do guide[job] = pos end
        guide[stRole], record.StOut = point(106, 94), guide
    end
end

local orchestraRed, orchestraBlue = 5350, 5351
local orchestraOut = { MT = 9, H1 = 14, H2 = 14, D3 = 14, D4 = 14 }
local orchestraNext = {
    P5MaddeningOrchestra = 'P5MaddeningOrchestra1End',
    P5MaddeningOrchestra1End = 'P5MaddeningOrchestra2End',
    P5MaddeningOrchestra2End = 'P5UltimaRepeater2',
    P5MaddeningOrchestra2 = 'P5MaddeningOrchestra2_1End',
    P5MaddeningOrchestra2_1End = 'P5MaddeningOrchestra2_2End',
    P5MaddeningOrchestra2_2End = 'P5UltimaRepeater4',
}
local function isTankRole(job) return job == 'MT' or job == 'ST' end
local function orchestraCircle(index, pos, radius)
    if not validPos(pos) then return end
    local red = index % 2 == 1
    if index == 3 or index == 4 then red = not red end
    local drawer = frameDrawer('Dmu_P5.Update.' .. index, red and 1 or 0, 0.5, red and 0 or 1, 0.2, 2)
    if drawer then drawer:addCircle(pos.x, MG.drawerY, pos.z, radius) end
end

local function orchestraFirst(data, _, state)
    local orchestra = data.MaddeningOrchestra
    local nextState
    if MG.IsAnyMemberHasBuff(2941) then
        nextState = orchestraNext[state]
        DM.ChangeState(nextState)
        orchestra.FirstHitTimer = Now()
    end
    if canDraw() and MG.OnCurrentPartyDo then
        MG.OnCurrentPartyDo(function(_, member)
            if member then orchestraCircle(MG.IsTank(member.job) and 1 or 2, member.pos, 5) end
        end)
    end
    if orchestra.Guide1 and table.size(orchestra.Guide1) >= 8 then
        if Cfg().guide then MG.FrameMultiD(orchestra.Guide1) end
    else
        local cfg, guide, out = Cfg(), {}, {}
        local order = cfg.jobOrder or empty
        for i = 1, 8 do
            local job = order[i]
            if job then
                local direction = (i - 1) * math.pi / 4 + (cfg.isLeaning and math.pi / 8 or 0)
                guide[job] = TensorCore.getPosInDirection(DM.Center, direction, isTankRole(job) and 10 or 7.5)
                out[job] = TensorCore.getPosInDirection(DM.Center, direction, orchestraOut[job] or 11)
            end
        end
        orchestra.Guide1, orchestra.GuideOut = guide, out
    end
    return nextState
end

local function drawOrchestraFirstHit()
    local mt = MG.Party and MG.Party.MT
    local mtID, positions, mtPos = mt and mt.id, {}, nil
    for _, member in ipairs(MG.GetPartyPlayers() or empty) do
        if validID(member.id) and validPos(member.pos) then
            local distance = TensorCore.getDistance2d(DM.Center, member.pos)
            if finite(distance) then
                positions[#positions + 1] = { id = member.id, pos = member.pos, distance = distance }
                if member.id == mtID then mtPos = member.pos end
            end
        end
    end
    table.sort(positions, function(a, b)
        if a.distance == b.distance then return a.id < b.id end
        return a.distance < b.distance
    end)
    for i = 1, math.min(#positions, 3) do orchestraCircle(3, positions[i].pos, 5) end
    local currentMT = not mtPos and currentEntity(mtID)
    orchestraCircle(4, mtPos or currentMT and currentMT.pos, 5)
end

local function orchestraSecond(data, _, state)
    local orchestra, party = data.MaddeningOrchestra, MG.Party or empty
    if canDraw() and MG.GetPartyPlayers then drawOrchestraFirstHit() end
    local elapsed = TimeSince(orchestra.FirstHitTimer)
    local first = orchestra.FirstHits or {}
    orchestra.FirstHits = first
    if orchestra.Guide2 and table.size(orchestra.Guide2) >= 8 then
        if Cfg().guide then MG.FrameMultiD(orchestra.Guide2) end
    elseif elapsed > 500 then
        local inside, outside = orchestra.Guide1 or empty, orchestra.GuideOut or empty
        local guide = { MT = point(100, 90), ST = point(100, 90) }
        for job, member in pairs(party) do
            if not isTankRole(job) and validID(member.id) then
                if TensorCore.hasBuff(member.id, 2941) then
                    if not table.contains(first, job) then first[#first + 1] = job end
                    guide[job] = outside[job]
                else guide[job] = inside[job] end
            end
        end
        orchestra.Guide2 = guide
    end
    if elapsed > 4200 then
        for job, member in pairs(party) do
            if not isTankRole(job) and validID(member.id) and not table.contains(first, job)
                    and TensorCore.hasBuff(member.id, 2941) then
                local nextState = orchestraNext[state]
                DM.ChangeState(nextState)
                return nextState
            end
        end
    end
end

local function orchestraThird(data, _, state)
    local orchestra = data.MaddeningOrchestra
    if not orchestra.Guide3 or table.size(orchestra.Guide3) < 8 then
        local guide, red, blue = {}, nil, nil
        for job, member in pairs(MG.Party or empty) do
            if not isTankRole(job) then guide[job] = point(100, 111)
            elseif validID(member.id) then
                if TensorCore.hasBuff(member.id, orchestraRed) then guide[job], red = point(100, 80.5), member
                elseif TensorCore.hasBuff(member.id, orchestraBlue) then guide[job], blue = point(100, 92.5), member end
            end
        end
        orchestra.Guide3, orchestra.RedBuff, orchestra.BlueBuff = guide, red, blue
    end
    local red, blue = orchestra.RedBuff, orchestra.BlueBuff
    if not (red and blue and table.size(orchestra.Guide3) >= 8) then return end
    if canDraw() then
        local redEntity, blueEntity = currentEntity(red.id), currentEntity(blue.id)
        orchestraCircle(5, redEntity and redEntity.pos, 26)
        orchestraCircle(6, blueEntity and blueEntity.pos, 6)
    end
    if Cfg().guide then MG.FrameMultiD(orchestra.Guide3) end
    if not TensorCore.hasBuff(red.id, orchestraRed) and not TensorCore.hasBuff(blue.id, orchestraBlue) then
        DM.ChangeState(orchestraNext[state])
    end
end

local function drawBlackHoles(state)
    local draw = Cfg().showBlackHole and canDraw()
    local plus = draw and plusEnabled()
    local out = plus and 8.1 or 8.1 - 0.035
    local inner, live = out - (plus and 0.15 or 0.08), 0
    local infos = state.AoeInfos
    for i = 1, #infos do
        local info = infos[i]
        local elapsed = finite(info.startTime) and TimeSince(info.startTime)
        local duration = finite(info.duration) and info.duration * 1000
        if validPos(info) and elapsed and duration and elapsed < duration and not state.hasCast[info.entityID] then
            live = live + 1
            infos[live] = info
            if draw then
                local stage = elapsed < 2500 and 11 or (elapsed < duration - 500 and 12 or 13)
                local drawer = styledDrawer('Dmu_P5.Update.' .. stage, false,
                    stage == 11 and 0 or 1, stage == 13 and 0 or 1, 0, 1, 0, 0)
                if drawer then drawer:addDonut(info.x, MG.drawerY, info.z, inner, out) end
            end
        end
    end
    for i = #infos, live + 1, -1 do infos[i] = nil end
end

local function updateForsaken(data)
    local state, cfg = data.Forsaken, Cfg()
    drawBlackHoles(state)
    if not (cfg.guide and cfg.forsakenType == 1 and finite(cfg.forsakenTypeStart)) then return end
    local wave = state.wave
    if state.Guide[wave] then MG.FrameMultiD(state.Guide[wave]); return end
    local start = -math.pi / 4 + (cfg.forsakenTypeStart - 1) * math.pi / 2
    local direction = MG.SetHeading2Pi(start - math.pi / 2 * (wave - 1))
    state.Guide[wave] = partyPoint(TensorCore.getPosInDirection(DM.Center, direction, 9.5))
end

local function beforeEnd(data, boss)
    drawBlackHoles(data.Forsaken)
    local hp = boss and boss.hp and boss.hp.current
    if not (boss and (boss.alive == false or finite(hp) and hp <= 0)) then return end
    MG.InfoNoLog('-----------------------------------------------')
    MG.InfoNoLog('  恭喜通关' .. DM.NameCN .. '!')
    MG.InfoNoLog('  感谢使用本插件，了解更多信息，')
    MG.InfoNoLog('  欢迎加入QQ群1106367633。')
    MG.InfoNoLog('  Powered by MuAi 2026-06')
    MG.InfoNoLog('-----------------------------------------------')
    DM.ChangeState('P5End')
end

local function advanceIfBelow(state)
    if DM.BeLowState(state) then DM.ChangeState(state) end
end

local function channelUltima(data, id)
    if validID(id) and not data.KefkaID then data.KefkaID = id end
    local unfinished = towersActive()
    if unfinished then towerDiagnostic(data.Celestriad, 'incomplete_at_ultima') end
    if unfinished or DM.InState('P5CelestriadEnd') then DM.ChangeState('P5UltimaRepeater3') end
end

local function channelOrchestra(data)
    advanceIfBelow('P5MaddeningOrchestra')
    if DM.InState('P5GroundFire') then
        data.MaddeningOrchestra = resetOrchestra()
        DM.ChangeState('P5MaddeningOrchestra2')
    end
end

local function channelVortex(data)
    data.DisChannel = Now()
    if not (canDraw() and MG.CreateDrawer) then return end
    local color = plusEnabled() and 0.3 or 1
    local drawer = MG.CreateDrawer(color, 0, color, 0.1, 2, -1)
    if not drawer then return end
    for _, member in pairs(MG.Party or empty) do
        if validID(member.id) then drawer:addTimedCircleOnEnt(chaosVortexDrawDuration, member.id, 5) end
    end
end

local channelHandlers = {
    [47936] = channelUltima, [47952] = channelOrchestra,
    [47934] = channelVortex, [47935] = channelVortex,
}
local channelStates = { [49471] = 'P5BloodStart', [47938] = 'P5CelestriadPre', [47931] = 'P5GroundFire' }

function Dmu_P5.OnEntityChannel(id, spell)
    local data = Data()
    if not data then return end
    local handler, state = channelHandlers[spell], channelStates[spell]
    if handler then handler(data, id)
    elseif state then advanceIfBelow(state)
    elseif spell == 49742 or spell == 49743 then
        data.Celestriad.CatastrophicChoiceId = spell
        if DM.InState('P5Celestriad') then towerDiagnostic(data.Celestriad, 'waiting_at_choice') end
    elseif spell == 47925 then DM.ChangeState('P5Forsaken')
    elseif spell == 47930 then DM.ChangeState('P5BeforeEnd') end
end

function Dmu_P5.OnEntityCast(id, spell, castPos)
    local data = Data()
    if not data then return end
    if spell == 47951 then
        if DM.OverState('P5BloodStart', true) and DM.BeLowState('P5Blood3End', true) then DM.GoNextSate() end
    elseif spell == 47938 and DM.BeLowState('P5Celestriad') then
        data.Celestriad.effects, data.Celestriad.lit = {}, {}
        DM.ChangeState('P5Celestriad')
    elseif spell == 49742 or spell == 49743 then data.Celestriad.CatastrophicChoiceId = 0
    elseif spell == 47932 or spell == 47933 then castGroundFire(id, spell, castPos)
    elseif spell == 47934 or spell == 47935 then resetGroundFire(); data.DisChannel = 0
    elseif spell == 47927 and validID(id) then data.Forsaken.hasCast[id] = true end
end

function Dmu_P5.OnAOECreate(info)
    local data = Data()
    if not data or not object(info) then return end
    if info.aoeID == 49539 and finite(info.x) then
        local inside = (info.x > 105 and info.x < 120) or (info.x < 95 and info.x > 80)
        local aoes = inside and data.Blood.Aoe or data.Blood.AoeOut
        aoes[#aoes + 1] = info
    elseif info.aoeID == 47932 then startGroundFire(info)
    elseif info.aoeID == 47927 then table.insert(data.Forsaken.AoeInfos, info)
    elseif info.aoeID == 47928 then data.Forsaken.wave = data.Forsaken.wave + 1 end
end

local handlers = {
    P5Start = updateUltimaRepeater, P5UltimaRepeater2 = updateUltimaRepeater,
    P5UltimaRepeater3 = updateUltimaRepeater, P5UltimaRepeater4 = updateUltimaRepeater,
    P5MaddeningOrchestra = orchestraFirst, P5MaddeningOrchestra2 = orchestraFirst,
    P5MaddeningOrchestra1End = orchestraSecond, P5MaddeningOrchestra2_1End = orchestraSecond,
    P5MaddeningOrchestra2End = orchestraThird, P5MaddeningOrchestra2_2End = orchestraThird,
    P5Celestriad = updateTowers, P5CelestriadGetData = updateTowers,
    P5Forsaken = updateForsaken, P5BeforeEnd = beforeEnd,
}
for i, state in ipairs({ 'P5BloodStart', 'P5Blood1End', 'P5Blood2End', 'P5Blood3End' }) do
    handlers[state] = function(data, boss) updateBlood(data, boss, i) end
end

function Dmu_P5.Init(dm, m)
    DM, MG, frameDrawers, styles = dm, m, {}, {}
    common = m.RaidCommon or dm.RaidCommon
    if not common and sourceDir then
        if not offlineCommon then offlineCommon = assert(loadfile(sourceDir .. '../../MuAiGuideSubs/RaidCommon.lua'))() end
        common = offlineCommon.new(m)
    end
    dispatch = common and common.createStateDispatcher(handlers) or function(state, ...)
        if handlers[state] then return handlers[state](...) end
    end
    local data = Data()
    if not data then return end
    -- 热重载时统一旧地火记录的共享表，保留各自路线和落点。
    local guides = data.GroundFire and data.GroundFire.Guides
    local shared = guides and guides[groundFireGuideRoles[1]]
    if shared then
        for _, job in ipairs(groundFireGuideRoles) do
            if guides[job] then guides[job].Hits, guides[job].Seen = shared.Hits, shared.Seen end
        end
    end
    if data.Celestriad then
        for id, entry in pairs(data.Celestriad.castingCache or empty) do
            if not (finite(entry.dir) and entry.Obj and validPos(entry.Obj.pos)) then
                data.Celestriad.castingCache[id] = nil
            end
        end
    end
    local forsaken = data.Forsaken
    if forsaken then
        local cast = {}
        for id, value in pairs(forsaken.hasCast or empty) do
            if value == true then cast[id] = true
            elseif validID(value) then cast[value] = true end
        end
        forsaken.hasCast, forsaken.AoeInfos = cast, forsaken.AoeInfos or {}
    end
end

function Dmu_P5.Update()
    local data = Data()
    if not data then return end
    local boss = getBoss(data)
    drawGroundFire()
    drawingGroundFireGuide()
    local state = DM.StateNames and DM.StateNames[MG.DancingMad.CurrentState]
    if not DM.StateNames then
        for name in pairs(handlers) do if DM.InState(name) then state = name; break end end
    end
    if data.Celestriad and state ~= 'P5Celestriad' and state ~= 'P5CelestriadGetData' then
        stopResolving(data.Celestriad)
        data.Celestriad.effects, data.Celestriad.lit = nil, nil
    end
    -- 乐章转段仍在同一帧画出新一段的提示。
    for _ = 1, 4 do
        if not state then break end
        state = dispatch(state, data, boss, state)
    end
end

return Dmu_P5
