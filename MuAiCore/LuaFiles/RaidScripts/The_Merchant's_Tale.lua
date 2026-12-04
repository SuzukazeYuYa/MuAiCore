local G = { MapId = 1317, NameCN = '异闻商客奇谭' }

local _gridCenters = {}
local _boss1Center = { x = 375, y = -29.5, z = 530 }
local _boss2Center = { x = 170, y = -16, z = -815 }
local _boss3Center = { x = -760, y = -54, z = -805 }
local gridCount, gridWidth = 5, 40
local gridStep = gridWidth / gridCount
local gridMinX, gridMinZ = _boss1Center.x - gridWidth / 2, _boss1Center.z - gridWidth / 2
local clearHalfStep = gridStep / 2 - 0.001
local _skillIdCircle = { [46658]=true, [46660]=true, [46687]=true, [46689]=true,
    [47562]=true, [47564]=true, [47566]=true, [47568]=true }
local _skillIdRing = { [46659]=true, [46661]=true, [46668]=true, [46690]=true,
    [47563]=true, [47565]=true, [47567]=true, [47569]=true }
local _order, _order2 = { 'MT', 'H1', 'D1', 'D2' }, { 'H1', 'MT', 'D1', 'D2' }

local State = {
    Start = 0,
    Boss1_Start = 1000,
    Boss1_P1_Song = 1101, Boss1_P1_SongEnd = 1102, Boss1_P1_ForceMove = 1103, Boss1_P1_End = 1199,
    Boss1_P2_GroudWater = 1201, Boss1_P2_GroudWaterEnd = 1202, Boss1_P2_Treasure = 1203, Boss1_P2_End = 1299,
    Boss1_P3_Start = 1300, Boss1_P3_PutMark = 1301, Boss1_P3_Song = 1302, Boss1_P3_SongEnd = 1303,
    Boss1_P3_Song2 = 1304, Boss1_P3_Song2End = 1305, Boss1_P3_End = 1306,
    Boss2_Start = 2000,
    Boss2_P1_Start = 2100, Boss2_P1_GetBuff = 2101, Boss2_P1_GetLine = 2102, Boss2_P1_LineEnd = 2103,
    Boss2_P2_Start = 2200, Boss2_P2_Put = 2202,
    Boss2_P3_Start = 2300, Boss2_P3_GetBuff1 = 2301, Boss2_P3_GetBlade = 2302, Boss2_P3_GetLine = 2303,
    Boss2_P3_LineEnd = 2304, Boss2_P3_4Blade1 = 2305, Boss2_P3_4Blade2 = 2306, Boss2_P3_4Blade3 = 2307,
    Boss2_P3_4AddMark = 2308, Boss2_P3_4Blade4 = 2309, Boss2_P3_4BladeEnd = 2310, Boss2_P3_End = 2399,
    Boss2_P4_Start = 2400, Boss2_P4_GetStone = 2401, Boss2_P4_Linked = 2402, Boss2_P4_GetBuff = 2403,
    Boss2_P4_Blade1 = 2404, Boss2_P4_Blade2 = 2405, Boss2_P4_Blade3 = 2406, Boss2_P4_Blade4 = 2407,
    Boss2_P4_BladeEnd = 2408,
    Boss3_Start = 3000,
    Boss3_P1_Start = 3100, Boss3_P1_FireDance = 3102, Boss3_P1_End = 3199,
    Boss3_P2_Start = 3200, Boss3_P2_GetBuff = 3201, Boss3_P2_Turn1 = 3202, Boss3_P2_Turn2 = 3203,
    Boss3_P2_Turn3 = 3204, Boss3_P2_Turn4 = 3205, Boss3_P2_StartCarry = 3206, Boss3_P2_GetKeyBlanket = 3207,
    Boss3_P2_CarryEnd = 3208, Boss3_P2_End = 3299,
    Boss3_P3_Start = 3300, Boss3_P3_GetFirstFire = 3301, Boss3_P3_FirstPillar = 3302,
    Boss3_P3_GetPillar = 3303, Boss3_P3_GetBuff = 3304, Boss3_P3_End = 3399,
    Boss3_P4_Start = 3400, Boss3_P4_Tower1 = 3401, Boss3_P4_Tower2 = 3402, Boss3_P4_FireStone = 3403,
    Boss3_P4_End = 3499,
}

local function getData()
    return MuAiGuide and MuAiGuide.Merchant
end

local function getCfg()
    local config = MuAiGuide and MuAiGuide.Config
    return config and config.Main
end

local function getFrameEntity(id)
    if id == nil or not MuAiGuide then return end
    local query = MuAiGuide.GetFrameEntity or (TensorCore and TensorCore.mGetEntity)
    if query then return query(id) end
end

local function getPlayer()
    if MuAiGuide.GetPlayer then return MuAiGuide.GetPlayer() or Player end
    return Player
end

local function getCurBoss()
    local boss = MuAiGuide.CurRaidBoss
    if boss then return getFrameEntity(boss.id) end
end

local function finite(n)
    return type(n) == 'number' and math.abs(n) < math.huge
end

local function isObject(value)
    local kind = type(value)
    return kind == 'table' or kind == 'userdata'
end

local function validPosition(pos, withY)
    return isObject(pos) and finite(pos.x) and finite(pos.z) and (not withY or finite(pos.y))
end

local function getPos(entity, horizontalOnly)
    local pos = isObject(entity) and entity.pos
    if validPosition(pos, not horizontalOnly) then return pos end
end

local function changeState(state)
    local data = getData()
    if data and state then
        data.CurrentState = state
        if MuAiGuide.Debug then MuAiGuide.Debug('阶段切换：' .. tostring(state)) end
    end
end

-- 正常启动使用本次引导已装好的基座。独立 loadfile 从同一发布目录加载相同实现。
local sourcePath = debug and debug.getinfo(1, 'S').source
local sourceDir = sourcePath and sourcePath:match('^@(.*[/\\])')
local offlineModule, offlineOwner, offlineCommon
local function getCommon()
    local guide = MuAiGuide
    if guide and guide.RaidCommon then return guide.RaidCommon end
    if not offlineModule then
        local path = sourceDir and (sourceDir .. '../MuAiGuideSubs/RaidCommon.lua')
                or (MuAiGuideRoot .. 'MuAiGuideSubs\\RaidCommon.lua')
        offlineModule = assert(loadfile(path))()
    end
    if not offlineCommon or offlineOwner ~= guide then
        offlineOwner, offlineCommon = guide, offlineModule.new(guide)
    end
    return offlineCommon
end

local function createStateDispatcher(handlers)
    local dispatch
    return function(state, ...)
        if not dispatch then dispatch = getCommon().createStateDispatcher(handlers) end
        return dispatch(state, ...)
    end
end

local colors = { {1,0,0}, {1,1,0}, {0,0,1}, {0,1,0}, {1,0,1}, {0,1,1} }
local _redDrawer, _yellowDrawer, _blueDrawer, _greenDrawer, _purpleDrawer, _cyanDrawer
local frameDrawers, staticDrawers, drawers = {}, {}, {}
local lastCommon, lastFactory, lastShape, lastGUI, lastConvert, lastCreate, lastFlags
local function ensureDrawers()
    local shape = Argus2 and Argus2.ShapeDrawer
    local convert = GUI and GUI.ColorConvertFloat4ToU32
    if not shape or type(shape.new) ~= 'function' or type(convert) ~= 'function' then return false end
    local common, cfg = getCommon(), getCfg()
    local flags, create = cfg and cfg.DrawerType, MuAiGuide.CreateDrawer
    if not (_redDrawer and _yellowDrawer and _blueDrawer and _greenDrawer and _purpleDrawer and _cyanDrawer)
            or common ~= lastCommon or shape ~= lastShape or shape.new ~= lastFactory
            or GUI ~= lastGUI or convert ~= lastConvert or create ~= lastCreate or flags ~= lastFlags then
        lastCommon, lastShape, lastFactory, lastGUI, lastConvert, lastCreate, lastFlags =
                common, shape, shape.new, GUI, convert, create, flags
        for i, c in ipairs(colors) do
            drawers[i] = common.getFrameDrawer(frameDrawers, i, c[1], c[2], c[3], 0.3, 1, 0)
            if not drawers[i] then frameDrawers[i] = nil end
        end
        _redDrawer, _yellowDrawer, _blueDrawer, _greenDrawer, _purpleDrawer, _cyanDrawer = unpack(drawers)
    end
    return _redDrawer and _yellowDrawer and _blueDrawer and _greenDrawer and _purpleDrawer and _cyanDrawer
end

local function canDraw(cfg)
    return cfg.MerchantDraw and ensureDrawers()
end

local function getStaticDrawer(key, r, g, b, a)
    return getCommon().getStaticDrawer(staticDrawers, key, r, g, b, a, 0)
end

local function treasureData(timer)
    return { InState = timer ~= nil, Timer = timer or 0, Ids = {}, FirstBallIds = {},
        FirstBallFinish = false, AllBalls = {} }
end

local function fireDanceData()
    return { inState = false, state = 0, spellId = 0, tethers = {}, routeInfo = {} }
end

local function ringData()
    return { spellId = 0, spellType = 0 }
end

local bossStarts = {
    [14291] = { state = State.Boss1_Start, center = _boss1Center, init = function(d)
        d.SongStartTime1, d.SongStartTime2, d.SongStartTime3 = 0, 0, 0
        d.B1P1SongData, d.B1P3SongData = {}, {}
        d.spell45845 = { Timer = 0, Ids = {}, SafePoint = {}, LockingFace = false }
        d.aoeGroudWater = { Timer = 0, aoe = {}, WaitTime = 0 }
        d.spell45849 = treasureData()
        d.spell45866 = { InState = false, CurState = 0, Timer = 0, AoeInfo1 = {}, AoeInfo2 = {} }
    end },
    [14323] = { state = State.Boss2_Start, center = _boss2Center, init = function(d)
        d.spell46715, d.spellRingCircle, d.spellRingData = false, false, ringData()
    end },
    [14274] = { state = State.Boss3_Start, center = _boss3Center, init = function(d)
        d.fireDance = fireDanceData()
        d.B3P1Sub = { Timer = 0, entities = {}, ids = {}, marks = {}, AOEs = {}, spellId = 0 }
        d.B3P2FireDance = { Timer = 0, marks = {}, auras = {} }
        d.B3P2Phantom = { redOrb = {}, blanketIds = {}, blankets = {} }
        d.B3P3Fire, d.B3P3FireLink, d.B3P3Pillar = {}, {}, {}
        d.B3P4Tower1, d.B3P4Tower2, d.B3P4BladeAoes = {}, {}, {}
        d.B3P4FineStoneIndex, d.B3P4FineStoneIds = 1, {}
        d.B3P4FineStoneEnts, d.B3P4FineStoneMarks, d.B3P4linkGuidePos, d.B3P4linkGuideTable = {}, {}, {}, {}
    end },
}

local function initGlobalData(boss)
    local data = { State = State, CurrentState = State.Start, Timer = 0, Timer46574 = 0,
        Timer47031 = 0, mark20Timer = 0, mark20InState = false, mark22 = false }
    if boss then boss.init(data) end
    MuAiGuide.Merchant = data
    return data
end

local function OnUpdateSpell45866(mmd, cfg)
    local spell = mmd.spell45866
    if not spell or not spell.InState then return end

    local elapsed = TimeSince(spell.Timer)
    if elapsed >= 10000 then
        spell.InState, spell.CurState, spell.Timer = false, 0, 0
        spell.AoeInfo1, spell.AoeInfo2 = {}, {}
        return
    end
    -- 引导与绘图共用阶段计时，关闭绘图时仍继续推进。
    local aoes = spell.AoeInfo1
    spell.CurState = elapsed >= 6500 and 2 or (#aoes > 0 and 1 or 0)
    if #aoes == 0 or not canDraw(cfg) then return end
    local offset = spell.CurState == 2 and math.pi / 2 or 0
    for _, aoe in ipairs(aoes) do
        if finite(aoe.heading) then
            _purpleDrawer:addCone(_boss1Center.x, _boss1Center.y, _boss1Center.z, 30, math.pi / 2, aoe.heading + offset)
        end
    end
end

local treasureFilters = { 'contentid=2015004', 'contentid=2015005' }

local function collectTreasureBalls(spell)
    local seen = spell.IdSet
    if not seen then
        seen = getCommon().newSet(spell.Ids)
        spell.IdSet = seen
    end
    -- 两种球分别查询，保留宿主同类型枚举顺序与后续绘图叠加顺序。
    for kind, filter in ipairs(treasureFilters) do
        for _, ent in pairs(TensorCore.entityList(filter) or {}) do
            local id = ent.id
            if id and not seen[id] then
                seen[id] = true
                spell.Ids[#spell.Ids + 1] = id
                spell.AllBalls[#spell.AllBalls + 1] = { id = id, entity = ent, type = kind }
            end
        end
    end
end

local function syncTreasureFirstBalls(spell, elapsed)
    local count = #spell.AllBalls
    -- 六颗球可能是八球出齐前的中间状态，采集结束后才确认六球方案。
    local expected = count == 8 and 2 or (elapsed >= 7500 and count == 6 and 1 or nil)
    spell.FirstBallCount = expected
    spell.FirstBallFinish = expected ~= nil and #spell.FirstBallIds >= expected
end

local function OnUpdateSpell45849(mmd, cfg)
    local spell = mmd.spell45849
    if not spell or not spell.InState then return end
    local elapsed = TimeSince(spell.Timer)
    if elapsed < 7500 and #spell.AllBalls < 8 then collectTreasureBalls(spell) end
    if not spell.FirstBallCount then syncTreasureFirstBalls(spell, elapsed) end
    if elapsed < 7500 or elapsed >= 27000 then return end
    local firstWave = elapsed < 20000
    if (firstWave and not spell.FirstBallFinish) or not canDraw(cfg) then return end
    local firstCount = math.min(spell.FirstBallCount or #spell.FirstBallIds, #spell.FirstBallIds)
    if spell.FirstBallSetCount ~= firstCount then
        local firstSet = {}
        for i = 1, firstCount do firstSet[spell.FirstBallIds[i]] = true end
        spell.FirstBallSet, spell.FirstBallSetCount = firstSet, firstCount
    end
    for _, ball in ipairs(spell.AllBalls) do
        -- 兼容热重载前的记录格式，绘制时统一取当前帧的坐标。
        local id = ball.id or (ball.entity and ball.entity.id)
        local firstBall = spell.FirstBallSet[id]
        local donut = firstWave and ball.type == 2
        if donut or ball.type == 1 and (firstWave and firstBall or not firstWave and not firstBall) then
            local entity = id and getFrameEntity(id)
            local pos = entity and entity.pos
            if validPosition(pos, true) then
                if donut then
                    _redDrawer:addDonut(pos.x, pos.y, pos.z, 4, 20)
                else
                    local drawer = firstWave and _yellowDrawer or _redDrawer
                    drawer:addCircle(pos.x, pos.y, pos.z, 18)
                end
            end
        end
    end
end

local function nearestMark20Point(pos)
    local x, z = pos.x, pos.z
    if type(x) == 'number' and type(z) == 'number'
            and x >= gridMinX and x < gridMinX + gridWidth
            and z >= gridMinZ and z < gridMinZ + gridWidth then
        local row = _gridCenters[math.floor((z - gridMinZ) / gridStep) + 1]
        local point = row and row[math.floor((x - gridMinX) / gridStep) + 1]
        -- 格线附近沿用宿主距离和原遍历顺序，保留等距时画出的格子。
        if point and math.abs(x - point.x) < clearHalfStep and math.abs(z - point.z) < clearHalfStep then
            return point
        end
    end
    local bestDistance, bestPoint = 100000000, nil
    for _, row in pairs(_gridCenters) do
        for _, point in pairs(row) do
            local distance = TensorCore.getDistance2d(pos, point)
            if distance < bestDistance then
                bestDistance, bestPoint = distance, point
            end
        end
    end
    return bestPoint
end

local function OnUpdateMark20()
    local data = getData()
    if not data or not data.mark20InState then return end
    if TimeSince(data.mark20Timer) >= 7000 then
        data.mark20InState, data.mark20Timer = false, 0
        return
    end
    local player = Player or getPlayer()
    if not player or not MuAiGuide.Party or not ensureDrawers() then return end
    for _, member in pairs(MuAiGuide.Party) do
        if member.id and member.id ~= player.id then
            local entity = getFrameEntity(member.id)
            local pos = entity and entity.pos
            local point = pos and finite(pos.x) and finite(pos.z) and nearestMark20Point(pos)
            if point then _yellowDrawer:addCross(point.x, _boss1Center.y, point.z, 40, 8, math.pi) end
        end
    end
end

local moveOffsets = { {2161,0}, {2162,math.pi}, {2163,math.pi/2}, {2164,-math.pi/2} }
local function OnUpDateMoveChecker()
    local player = getPlayer()
    local pos = getPos(player)
    if not pos or not finite(pos.h) then return end
    for _, effect in ipairs(moveOffsets) do
        if TensorCore.hasBuff(player.id, effect[1]) then
            local drawer = getStaticDrawer('forcedMove', 1, 1, 0, 0.7)
            if drawer then drawer:addArrow(pos.x, pos.y, pos.z, pos.h + effect[2], 18, 0.05, 0.3, 0.15, true) end
            return
        end
    end
end

local ringNorthZ, ringSouthZ = _boss2Center.z - 7.5, _boss2Center.z + 7.5
local function OnUpdateSpellRingCircle(data, player)
    if not data.spellRingCircle then return end
    local timer, ring = data.spellRingTimer, data.spellRingData
    if not timer or TimeSince(timer) >= 7000 then
        data.spellRingCircle, data.spellRingTimer, data.spellRingData = false, nil, ringData()
        return
    end
    local first, second, aim = ring.spellMark1, ring.spellMark2, ring.spellMarkAim
    if not player or not first or not second or not aim or ring.spellId == 0 then return end
    local cfg, circle, id = getCfg(), _skillIdCircle[ring.spellId], player.id
    if cfg.MerchantGuide then
        local z
        if id == aim.id then z = ringNorthZ
        elseif id == first.id then z = circle and ringSouthZ or _boss2Center.z
        elseif id == second.id then z = circle and _boss2Center.z or ringSouthZ
        elseif ring.spellType == 1 then z = ringNorthZ
        elseif ring.spellType == 2 then z = _boss2Center.z end
        if z then MuAiGuide.FrameDirect(_boss2Center.x, z) end
    end
    if not canDraw(cfg) then return end
    local time = TimeSince(timer)
    local p2 = getPos(getFrameEntity(second.id))
    if time < 5000 then
        local p1 = getPos(getFrameEntity(first.id))
        if circle then
            if p2 then _yellowDrawer:addDonut(p2.x, p2.y, p2.z, 8, 60) end
            if p1 then _redDrawer:addCircle(p1.x, p1.y, p1.z, 8) end
        else
            if p1 then _redDrawer:addDonut(p1.x, p1.y, p1.z, 8, 40) end
            if p2 then _yellowDrawer:addCircle(p2.x, p2.y, p2.z, 8) end
        end
    elseif p2 then
        if circle then _redDrawer:addDonut(p2.x, p2.y, p2.z, 8, 60)
        else _redDrawer:addCircle(p2.x, p2.y, p2.z, 8) end
    end
    if time < 5500 then
        local pos = getPos(getFrameEntity(aim.id))
        if pos then
            local stack = ring.spellType == 1 and id ~= first.id and id ~= second.id
            local drawer = stack and _greenDrawer or _purpleDrawer
            drawer:addCircle(pos.x, pos.y, pos.z, 5)
        end
    end
end

local b2 = {}
do
    local directions = {
        up = {axis = 'z', cross = 'x', sign = -1, heading = 0, farOnPositive = true},
        right = {axis = 'x', cross = 'z', sign = 1, heading = 3 * math.pi / 2, farOnPositive = true},
        down = {axis = 'z', cross = 'x', sign = 1, heading = math.pi, farOnPositive = false},
        left = {axis = 'x', cross = 'z', sign = -1, heading = math.pi / 2, farOnPositive = false},
    }
    local directionOrder = {'up', 'right', 'down', 'left'}
    local p4HeadingOrder = {'up', 'right', 'left', 'down'}
    local safe = {
        {4781, 'down', 'left', 103, 104}, {4782, 'down', 'right', 102, 104},
        {4777, 'up', 'left', 103, 101}, {4778, 'up', 'right', 102, 101},
    }
    local seen = setmetatable({}, {__mode = 'k'})
    local center = _boss2Center

    function b2.pos(entity)
        return getPos(entity, true)
    end

    function b2.tethers(id)
        local query = Argus and Argus.getTethersOnEnt
        local tethers = id and type(query) == 'function' and query(id)
        if type(tethers) == 'table' then return tethers end
    end

    function b2.blades()
        local query = TensorCore.entityList
        local list = type(query) == 'function' and query('contentid=14326')
        if type(list) == 'table' then return list end
    end

    function b2.findTurnBlade(entity, buff, blades)
        local pos, model = b2.pos(entity), Argus and Argus.getEntityModel
        if not pos or type(model) ~= 'function' or not blades then return end
        local axis, cross = 'x', 'z'
        if buff == 4775 then axis, cross = 'z', 'x' end
        for _, blade in pairs(blades) do
            local point = b2.pos(blade)
            if point and blade.id and model(blade.id) == 19228
                    and math.abs(point[axis] - center[axis]) > 18
                    and point[cross] - 2 < pos[cross] and pos[cross] < point[cross] + 2
                    and MuAiGuide.HasLine(blade.id, 115) then
                return blade
            end
        end
    end

    function b2.turnSource(entity, buff)
        if not entity or not entity.id then return end
        local tethers = b2.tethers(entity.id)
        if not tethers or not next(tethers) then return b2.findTurnBlade(entity, buff, b2.blades()) end
        for _, tether in pairs(tethers) do
            if tether.type == 115 then
                local links = b2.tethers(tether.partnerid)
                if links then
                    for _, other in pairs(links) do
                        local id = other.partnerid
                        if id and id ~= entity.id then
                            local blade = getFrameEntity(id)
                            -- 第一条转线端点暂不可读时等待，后续链接可能属于其他机制。
                            return b2.pos(blade) and blade or nil
                        end
                    end
                end
            end
        end
    end

    local function edge(pos, threshold, order)
        for _, name in ipairs(order or directionOrder) do
            local dir = directions[name]
            if (pos[dir.axis] - center[dir.axis]) * dir.sign > threshold then return name end
        end
    end

    function b2.turnPosition(name, player, blade, threshold)
        local side = edge(blade, threshold)
        if not side then return end
        local dir = directions[name]
        local axis, cross, sign = dir.axis, dir.cross, dir.sign
        if side == name then return {[axis] = player[axis], [cross] = blade[cross]} end
        if directions[side].axis ~= axis and (blade[axis] - player[axis]) * sign < 3 then
            return {[axis] = blade[axis] - sign * 3, [cross] = player[cross]}
        end
    end

    function b2.collect(rows, ids, list, model, classify, visible)
        if not list or not model and type(visible) ~= 'function' then return end
        local getModel = Argus and Argus.getEntityModel
        if model and type(getModel) ~= 'function' then return end
        local known = seen[ids]
        if not known then
            known = getCommon().newSet(ids)
            seen[ids] = known
        end
        for _, ent in pairs(list) do
            local pos = b2.pos(ent)
            local id = pos and ent.id
            if pos and id and not known[id]
                    and (model and getModel(id) == model or not model and visible(ent)) then
                local direction = classify and edge(pos, 18)
                if direction or not classify then
                    known[id] = true
                    ids[#ids + 1] = id
                    rows[#rows + 1] = classify and {entity = ent, dirType = direction} or ent
                end
            end
        end
    end

    function b2.atRuntime(entity)
        local id = type(entity) == 'number' and entity or entity and entity.id
        return id and getFrameEntity(id)
    end

    local function bySide(rows, side)
        for _, row in pairs(rows) do
            if row.dirType == side then return row end
        end
    end

    function b2.guide(point)
        if validPosition(point) then MuAiGuide.FrameDirect(point.x, point.z) end
    end

    function b2.fourBlades(mmd, wave, player, guide)
        local blade = mmd.B2P3Blade or {}
        mmd.B2P3Blade = blade
        local key = 'Big' .. wave
        blade.BigIds, blade[key] = blade.BigIds or {}, blade[key] or {}
        local rows, ids = blade[key], blade.BigIds
        local limit = wave * 4
        if #ids < limit then
            b2.collect(rows, ids, b2.blades(), 19227, true)
            return
        end
        if not guide or #ids ~= limit then return end
        local option
        for _, pair in ipairs(safe) do
            if TensorCore.hasBuff(player.id, pair[1]) then option = pair; break end
        end
        if wave ~= 4 then
            if not option then return end
            local vertical, horizontal = bySide(rows, option[2]), bySide(rows, option[3])
            local x = vertical and b2.pos(b2.atRuntime(vertical.entity))
            local z = horizontal and b2.pos(b2.atRuntime(horizontal.entity))
            if x and z then MuAiGuide.FrameDirect(x.x, z.z) end
            return
        end
        local side = mmd.B2P3SafePos
        if option then
            if MuAiGuide.HasLine(player.id, option[4]) then side = option[2]
            elseif MuAiGuide.HasLine(player.id, option[5]) then side = option[3] end
            mmd.B2P3SafePos = side
        end
        local dir = directions[side]
        local row = dir and bySide(rows, side)
        local pos = row and b2.pos(b2.atRuntime(row.entity))
        if pos then
            local far = (pos[dir.cross] > center[dir.cross]) == dir.farOnPositive
            b2.guide({[dir.axis] = pos[dir.axis] - dir.sign * (far and 38 or 2), [dir.cross] = pos[dir.cross]})
        end
    end

    function b2.bladeEnd(side)
        local dir = directions[side]
        if dir then b2.guide({[dir.axis] = center[dir.axis] - dir.sign * 3, [dir.cross] = center[dir.cross]}) end
    end

    local function sameSide(a, b)
        return a < 0 and b < 0 or a > 0 and b > 0
    end

    function b2.stoneBlade(mmd, wave, guide)
        mmd.P4Blade, mmd.P4BladeIds = mmd.P4Blade or {}, mmd.P4BladeIds or {}
        mmd.P4Blade[wave] = mmd.P4Blade[wave] or {}
        local rows, ids, limit = mmd.P4Blade[wave], mmd.P4BladeIds, wave * 4
        if #ids < limit then
            b2.collect(rows, ids, b2.blades(), 19518, true)
            return
        end
        if not guide or #ids ~= limit then return end
        local cache = mmd.P4BladeGuidePos or {}
        mmd.P4BladeGuidePos = cache
        if cache[wave] then b2.guide(cache[wave]); return end
        local side, stones = mmd.P4SelfSafeDir, mmd.P4Stone
        local dir = directions[side]
        local row = dir and bySide(rows, side)
        local blade = row and b2.pos(b2.atRuntime(row.entity))
        -- 结晶位置由放置阶段确定，后续计算使用放置时的位置。
        local first = stones and b2.pos(stones[1])
        local second = stones and b2.pos(stones[2])
        if not blade or not first or not second then return end
        local axis, cross = dir.axis, dir.cross
        local stone = sameSide(blade[cross] - center[cross], first[cross] - center[cross]) and first or second
        if not finite(stone.y) then return end
        for _, candidate in pairs(rows) do
            local pos = candidate ~= row and b2.pos(b2.atRuntime(candidate.entity))
            if pos and math.abs(pos[cross] - center[cross]) > 18
                    and sameSide(pos[axis] - center[axis], stone[axis] - center[axis]) then
                local target = directions[edge(pos, 18, p4HeadingOrder)]
                cache[wave] = target and TensorCore.getPosInDirection(stone, target.heading, 4)
                return
            end
        end
    end
end

local b3Empty = {}

local function fireDancePositions()
    local positions = {}
    for _, member in pairs(MuAiGuide.Party or b3Empty) do
        if not member.id then return end
        local pos = getPos(getFrameEntity(member.id))
        if not pos then return end
        positions[#positions + 1] = { id = member.id, x = pos.x, y = pos.y, z = pos.z }
    end
    if #positions == 4 then return positions end
end

local function boss3PartyHasBuff(buff, readBuff)
    for _, member in pairs(MuAiGuide.Party or b3Empty) do
        if member.id and readBuff(member.id, buff) then return true end
    end
end

local function calcCurHeading(mark, heading)
    if not finite(heading) then return end
    if mark == 645 or mark == 625 then return heading + math.pi / 2 end
    if mark == 644 or mark == 624 then return heading - math.pi / 2 end
end

local function boss3FireDance2(dance, nextState, wave, boss, positions)
    local timer = dance.Timer
    if (not timer or timer == 0 or TimeSince(timer) > 2100) and boss3PartyHasBuff(2941, TensorCore.hasBuff) then
        dance.curDir, dance.Timer = (dance.curDir or 0) + math.pi, Now()
        changeState(nextState)
        return
    end
    local aura = dance.auras and dance.auras[wave]
    local mark = dance.marks and dance.marks[wave]
    local heading = calcCurHeading(mark, dance.curDir)
    if (aura ~= 2751 and aura ~= 2752) or not heading then return end
    local cfg = getCfg()
    if canDraw(cfg) then
        local bossPos = getPos(boss)
        positions = positions or fireDancePositions()
        if bossPos and positions then
            local nearest, farthest, low, high
            for _, pos in ipairs(positions) do
                local distance = TensorCore.getDistance2d(pos, bossPos)
                if not nearest or distance < low or distance == low and pos.id < nearest.id then
                    nearest, low = pos, distance
                end
                if not farthest or distance > high or distance == high and pos.id > farthest.id then
                    farthest, high = pos, distance
                end
            end
            local green = aura == 2751 and farthest or nearest
            local purple = aura == 2751 and nearest or farthest
            _greenDrawer:addCircle(green.x, green.y, green.z, 3.5)
            _purpleDrawer:addCircle(purple.x, purple.y, purple.z, 3.5)
            _redDrawer:addRect(_boss3Center.x, _boss3Center.y, _boss3Center.z, 20, 40, heading)
        end
    end
    if not cfg.MerchantGuide then return end
    local m = MuAiGuide
    local index = m.SelfPos and m.IndexOf(_order, m.SelfPos)
    if not index or index == 0 then return end
    local base = index ~= wave and dance.mid or (aura == 2752 and dance.far or dance.near)
    if not base then return end
    local offset = 0.5
    if wave == 1 then
        local aoeHeading = dance.aoeInfo and dance.aoeInfo.heading
        if not finite(aoeHeading) or not finite(dance.guideDir) then return end
        if m.IsSameDirection(aoeHeading, dance.guideDir) then
            offset = 2.5
        else
            local side = m.IsSameDirection(dance.guideDir, math.pi / 2) and 1
                or m.IsSameDirection(dance.guideDir, 3 * math.pi / 2) and -1
            if side then base = { x = base.x + 0.5 * side, y = base.y, z = base.z } end
        end
    end
    -- 指路走安全侧，与红区朝向相反，保留宿主原来的正负角写法。
    local angle = (mark == 645 or mark == 625) and -math.pi / 2 or math.pi / 2
    local pos = TensorCore.getPosInDirection(base, dance.curDir + angle, offset)
    if pos then m.FrameDirect(pos.x, pos.z) end
end

local function OnUpdateSpell46715(mmd, boss)
    if not mmd.spell46715 then return end
    local timer = mmd.spell46715Timer
    if not timer or timer == 0 or TimeSince(timer) >= 5000 then
        mmd.spell46715, mmd.spell46715Timer = false, 0
        return
    end
    if not canDraw(getCfg()) then return end
    local pos = getPos(boss)
    if pos and finite(pos.h) then _redDrawer:addRect(pos.x, pos.y, pos.z, 40, 60, pos.h) end
end

local function getNextTower(fromDir, towerList)
    if not finite(fromDir) then return end
    local m = MuAiGuide
    local curDir, maxDir = m.SetHeading2Pi(fromDir), nil
    for i = 1, 8 do
        local dir = (2 * i - 1) * math.pi / 8
        if dir < curDir and (not maxDir or dir > maxDir) then maxDir = dir end
    end
    local startDir = maxDir or 15 * math.pi / 8
    local best, bestIndex = nil, 16
    for _, tower in pairs(towerList) do
        if tower.job == nil and finite(tower.x) and finite(tower.z) then
            local dir = TensorCore.getHeadingToTarget(_boss3Center, tower)
            if finite(dir) then
                dir = m.SetHeading2Pi(dir)
                for i = 0, bestIndex - 1 do
                    if m.IsSameDirection(dir, m.SetHeading2Pi(startDir - i * math.pi / 8)) then
                        best, bestIndex = tower, i
                        break
                    end
                end
            end
        end
    end
    return best
end

local towerRules = {
    up = { 'z', -1, 'x', 'left' }, down = { 'z', 1, 'x', 'left' },
    left = { 'x', -1, 'z', 'up' }, right = { 'x', 1, 'z', 'up' },
}
local tetherDirections = { 'down', 'right', 'up', 'left' }
local function linkedTowerInfo(mmd)
    local links = {}
    if not Argus or not Argus.getTethersOnEnt or not MuAiGuide.Party then return end
    if not mmd.B3P4BladeAoes then return end
    local count = 0
    for job, member in pairs(MuAiGuide.Party) do
        if not member.id then return end
        local pos, heading
        for _, tether in pairs(Argus.getTethersOnEnt(member.id) or b3Empty) do
            if tether.type == 17 and tether.partnerid then
                pos = getPos(getFrameEntity(tether.partnerid))
                local aoe = mmd.B3P4BladeAoes[tether.partnerid]
                heading = aoe and aoe.heading
                break
            end
        end
        local buff = TensorCore.getBuff(member.id, 2939)
        if not pos or not finite(heading) or not buff or not finite(buff.duration) then return end
        local dx, dz = pos.x - _boss3Center.x, pos.z - _boss3Center.z
        local position = dz < -18 and 'up' or dx > 18 and 'right' or dz > 18 and 'down' or dx < -18 and 'left'
        local dir
        for i, name in ipairs(tetherDirections) do
            if MuAiGuide.IsSameDirection(heading, (i - 1) * math.pi / 2) then dir = name; break end
        end
        if not position or not dir then return end
        links[job] = { LinkedPos = position, LinkedDir = dir, IsFirst = buff.duration < 7, PartnerPos = pos }
        count = count + 1
    end
    if count == 4 then return links end
end

local function bindTowers(links, towers, wave)
    local guide, assigned = {}, {}
    for job, info in pairs(links) do
        if info.IsFirst == (wave == 1) then
            local rule = towerRules[info.LinkedPos]
            if not rule or not info.LinkedDir then return end
            local axis, sign, lateral = rule[1], rule[2], rule[3]
            local half = info.LinkedDir == rule[4] and -1 or 1
            local best
            for _, tower in pairs(towers) do
                if finite(tower[axis]) and finite(tower[lateral])
                        and (tower[lateral] - _boss3Center[lateral]) * half > 0
                        and (not best or (tower[axis] - best[axis]) * sign > 0) then
                    best = tower
                end
            end
            if not best or assigned[best] or best.job and best.job ~= job then return end
            guide[job], assigned[best] = best, job
        end
    end
    for tower, job in pairs(assigned) do tower.job = job end
    return guide
end

local function guideToTower(mmd, towers, wave)
    local timer = mmd.Timer46574
    local resolved = timer and timer ~= 0
    if resolved and TimeSince(timer) >= 1000 then
        mmd.Timer46574 = 0
        changeState(wave == 1 and State.Boss3_P4_Tower1 or State.Boss3_P4_Tower2)
        return
    end
    local m = MuAiGuide
    if not getCfg().MerchantGuide or not m.SelfPos or not towers or #towers ~= 4 then return end
    mmd.B3P4linkGuidePos = mmd.B3P4linkGuidePos or {}
    local positions = mmd.B3P4linkGuidePos[wave]
    if not positions or not positions[1] or not positions[2] then
        local links = mmd.B3P4linkDirInfo
        if not links or not links[m.SelfPos] then
            links = linkedTowerInfo(mmd)
            if not links or not links[m.SelfPos] then return end
            mmd.B3P4linkDirInfo = links
        end
        mmd.B3P4linkGuideTable = mmd.B3P4linkGuideTable or {}
        local guide = mmd.B3P4linkGuideTable[wave] or bindTowers(links, towers, wave)
        if not guide then return end
        mmd.B3P4linkGuideTable[wave] = guide
        local tower, waitPos = guide[m.SelfPos]
        if tower then
            local dir = TensorCore.getHeadingToTarget(_boss3Center, tower)
            local distance = TensorCore.getDistance2d(_boss3Center, tower)
            if not finite(dir) or not finite(distance) then return end
            waitPos = TensorCore.getPosInDirection(_boss3Center, dir, distance + 1)
        else
            local from = wave == 1 and links[m.SelfPos].PartnerPos or getPos(getPlayer())
            if not from then return end
            tower = getNextTower(TensorCore.getHeadingToTarget(_boss3Center, from), towers)
            waitPos = tower
        end
        if not tower or not waitPos then return end
        positions = { { x = waitPos.x, z = waitPos.z }, { x = tower.x, z = tower.z } }
        mmd.B3P4linkGuidePos[wave] = positions
    end
    local pos = positions[resolved and 2 or 1]
    m.FrameDirect(pos.x, pos.z)
end

local function drawStoneDir(mmd, wave)
    local ents = mmd.B3P4FineStoneEnts and mmd.B3P4FineStoneEnts[wave]
    local mark = mmd.B3P4FineStoneMarks and mmd.B3P4FineStoneMarks[wave]
    local aoe = mmd.B3P4FineStoneDirAoe
    if not ents or #ents < 2 or not aoe or not finite(aoe.heading) then return end
    local heading = calcCurHeading(mark, aoe.heading + math.pi * (wave - 1))
    if not heading then return end
    for _, ent in ipairs(ents) do
        local pos = getPos(ent)
        if pos then _redDrawer:addCross(pos.x, pos.y, pos.z, 40, 10, 0) end
    end
    _redDrawer:addRect(_boss3Center.x, _boss3Center.y, _boss3Center.z, 20, 40, heading)
end

local Boss_14291_Update, releaseBoss1Face
do
    local function getP1Higher(player)
        local m = MuAiGuide
        player = player or getPlayer()
        if not player or not player.id or not m.SelfPos then return end
        local selfIndex = m.IndexOf(_order, m.SelfPos)
        if selfIndex == 0 then return end
        local selfBuff = not not TensorCore.hasBuff(player.id, 4726)
        for job, member in pairs(m.Party or b3Empty) do
            if member.id and member.id ~= player.id and (not not TensorCore.hasBuff(member.id, 4726)) == selfBuff then
                local otherIndex = m.IndexOf(_order, job)
                if otherIndex > 0 then return selfIndex < otherIndex end
            end
        end
    end

    local forceOffsets = { 0, math.pi, -math.pi / 2, math.pi / 2 }

    releaseBoss1Face = function(mmd)
        if not mmd then return false end
        local owner = mmd.B1FaceOwner
        local charge, treasure = mmd.spell45845, mmd.spell45849
        local legacy = not owner and ((charge and charge.LockingFace) or (treasure and treasure.P1LockingFace))
        if not owner and not legacy then return false end
        if getCommon().unlockFace(legacy) then
            if owner and owner.LockingFace then owner.LockingFace = false end
            if owner and owner.P1LockingFace then owner.P1LockingFace = false end
            if charge then charge.LockingFace = false end
            if treasure then treasure.P1LockingFace = false end
            mmd.B1FaceOwner = nil
        end
        return true
    end

    local function forceMoveFinished(spell, move)
        if move ~= nil then
            spell.Seen1257 = true
            return finite(move.duration) and move.duration < 2
        end
        if spell.Seen1257 then return true end
        -- 方向状态先消失，1257 可能下一次服务器更新才到。
        if spell.ForceMoveMissingAt == nil then
            spell.ForceMoveMissingAt = Now()
            return false
        end
        return TimeSince(spell.ForceMoveMissingAt) >= 600
    end

    local function changeStateByForceMoveEnd(mmd, state)
        local party = MuAiGuide.Party
        if not party or not next(party) then return false end
        for _, ent in pairs(party) do
            if not ent.id or TensorCore.hasBuff(ent.id, 1257) then return false end
            for id = 2161, 2164 do
                if TensorCore.hasBuff(ent.id, id) then return false end
            end
        end
        if mmd.B1FaceOwner and not forceMoveFinished(mmd.B1FaceOwner) then return false end
        releaseBoss1Face(mmd)
        changeState(state)
        return true
    end

    local songShapes = {
        [2741] = { 'contentid=14292', 42, 8 },
        [2742] = { 'contentid=14293', 42, 8 },
        [2743] = { 'contentid=14294', 42, 8 },
        [2744] = { 'contentid=14295', 42, 8 },
        [2745] = { 'contentid=14296', 20, math.pi, true },
        [2746] = { 'contentid=14297', 45, math.pi / 3, true },
    }
    local songTiming = { 7000, 12600, 15600, 18600, 21600 }
    local encoreTiming = { 1000, 8000, 11000, 14000, 17000 }

    local function drawSongShape(entity, shape)
        local pos = entity and entity.pos
        if not validPosition(pos, true) or not finite(pos.h) or not Argus.isEntityVisible(entity) then return end
        if shape[4] then
            _redDrawer:addCone(pos.x, pos.y, pos.z, shape[2], shape[3], pos.h)
        else
            _redDrawer:addRect(pos.x, pos.y, pos.z, shape[2], shape[3], pos.h)
        end
        return true
    end

    local function drawSongAoe(cache, vfxID)
        local shape = songShapes[vfxID]
        if not shape or not Argus or not Argus.isEntityVisible then return end
        local ids = cache[vfxID]
        if ids then
            for _, id in ipairs(ids) do drawSongShape(getFrameEntity(id), shape) end
            return
        end
        for _, ent in pairs(TensorCore.entityList(shape[1]) or {}) do
            if ent.id then
                ids = ids or {}
                ids[#ids + 1] = ent.id
                drawSongShape(ent, shape)
            end
        end
        cache[vfxID] = ids
    end

    local function updateSong(mmd, cfg, ids, started, timings, nextState)
        if not started or started == 0 then return end
        local elapsed = TimeSince(started)
        if elapsed >= timings[5] then
            changeState(nextState)
            return
        end
        if elapsed < timings[1] or not ids or #ids < 4 or not canDraw(cfg) then return end
        local cache = mmd.B1SongEntities
        if not cache or cache.state ~= mmd.CurrentState or cache.started ~= started then
            cache = { state = mmd.CurrentState, started = started }
            mmd.B1SongEntities = cache
        end
        for wave = 1, 4 do
            if elapsed < timings[wave + 1] then
                drawSongAoe(cache, ids[wave])
                return
            end
        end
    end

    local chargeForce = { buff = 'BuffType', offset = 'offsetH', lock = 'LockingFace', limit = 2 }
    local treasureForce = { buff = 'P1BuffType', offset = 'P1OffsetH', lock = 'P1LockingFace', limit = 1.3 }

    local function pointTo(pos)
        if validPosition(pos) then MuAiGuide.FrameDirect(pos.x, pos.z) end
    end

    local function forceMoveGuide(mmd, cfg, spell, player, spec, before, target)
        if not cfg.MerchantLockFace then pointTo(target); return end
        if not player or not player.id or not validPosition(player.pos) or not validPosition(target) then
            releaseBoss1Face(mmd)
            return
        end
        if not spell[spec.buff] then
            for index, offset in ipairs(forceOffsets) do
                local id = 2160 + index
                if TensorCore.hasBuff(player.id, id) then
                    spell[spec.buff], spell[spec.offset] = id, offset
                    break
                end
            end
        end

        local common = getCommon()
        local buffID = spell[spec.buff]
        local buff = buffID and TensorCore.getBuff(player.id, buffID)
        if buff then
            spell.ForceMoveMissingAt, spell.Seen1257 = nil, nil
            if finite(buff.duration) and buff.duration < spec.limit and not common.isFaceLocked()
                    and spell[spec.offset] and validPosition(before) and TensorCore.getDistance2d(player.pos, before) < 1 then
                local heading = TensorCore.getHeadingToTarget(player.pos, target) + spell[spec.offset]
                common.lockFace(heading, false)
                if common.isFaceLocked() then
                    mmd.B1FaceOwner, spell[spec.lock] = spell, true
                end
            end
            pointTo(before)
        else
            if mmd.B1FaceOwner == spell and forceMoveFinished(spell, TensorCore.getBuff(player.id, 1257)) then
                releaseBoss1Face(mmd)
            end
            pointTo(target)
        end
    end

    local function updateChargeClones(spell)
        if not spell.Timer or TimeSince(spell.Timer) <= 4100 then return false end
        local points = spell.DangerPoints or { _boss1Center }
        spell.DangerPoints = points
        local ids = spell.Ids
        if #ids < 6 then
            local seen = spell.IdSet or getCommon().newSet(ids)
            spell.IdSet = seen
            for _, entity in pairs(TensorCore.entityList('contentid=14291') or {}) do
                local pos, id = entity.pos, entity.id
                if id and not seen[id] and validPosition(pos, true) and TensorCore.getDistance2d(_boss1Center, pos) > 14 then
                    seen[id] = true
                    ids[#ids + 1] = id
                end
            end
        end
        local complete = #ids == 6
        for i, id in ipairs(ids) do
            local entity = getFrameEntity(id)
            local pos = entity and entity.pos
            points[i + 1] = validPosition(pos, true) and pos or false
            if not points[i + 1] then complete = false end
        end
        return complete
    end

    local function chargeSafePoints(points, heading)
        local safe = {}
        for i = 1, 4 do
            local angle = MuAiGuide.SetHeading2Pi(heading - (2 * i - 1) * math.pi / 4)
            local pos = TensorCore.getPosInDirection(_boss1Center, angle, 22.624)
            local danger = false
            for _, point in ipairs(points) do
                if TensorCore.getDistance2d(point, pos) < 12 then danger = true; break end
            end
            if not danger then
                pos.h = angle
                safe[#safe + 1] = pos
                if #safe == 2 then break end
            end
        end
        return safe
    end

    local function updateCharge(mmd, cfg, boss)
        if changeStateByForceMoveEnd(mmd, mmd.State.Boss1_P1_End) then return end
        local spell = mmd.spell45845
        if not spell then return end
        local complete = updateChargeClones(spell)
        if spell.DangerPoints and canDraw(cfg) then
            for _, pos in ipairs(spell.DangerPoints) do
                if pos then _redDrawer:addCircle(pos.x, pos.y, pos.z, 12) end
            end
        end
        if not cfg.MerchantGuide then return end
        local player = MuAiGuide.GetPlayer()
        if not player then
            if cfg.MerchantLockFace then releaseBoss1Face(mmd) end
            return
        end
        if spell.GuidePos1 then
            forceMoveGuide(mmd, cfg, spell, player, chargeForce, spell.GuidePos1, spell.GuidePos2)
        elseif complete and boss and boss.pos and finite(boss.pos.h) then
            if #spell.SafePoint < 2 then spell.SafePoint = chargeSafePoints(spell.DangerPoints, boss.pos.h) end
            if #spell.SafePoint == 2 then
                local higher = getP1Higher(player)
                if higher == nil then return end
                spell.GuidePos2 = spell.SafePoint[higher and 1 or 2]
                spell.GuidePos1 = TensorCore.getPosInDirection(_boss1Center, spell.GuidePos2.h, 3)
            end
        end
    end

    local waterDistances = { 16.26345596729059, 4.949747468305833, 6.363961030678928, 17.67766952966369 }
    local waterTimings = { 5000, 7000, 9000, 11000, 13000 }
    local waterFields = {
        { 'GuidePos1', 'GuidePosOffset1', 'GuidePosOffset2' },
        { 'GuidePos2', 'GuidePos2Offset1', 'GuidePos2Offset2' },
    }

    local function drawWater(water, elapsed)
        if not water.DrawPos then
            water.DrawPos = { {}, {}, {}, {}, {} }
            for _, aoe in ipairs(water.aoe) do
                if validPosition(aoe, true) then
                    local start = { x = aoe.x, y = aoe.y, z = aoe.z }
                    local heading = TensorCore.getHeadingToTarget(start, _boss1Center)
                    for wave, positions in ipairs(water.DrawPos) do
                        local pos = TensorCore.getPosInDirection(start, heading, (wave - 1) * 8 + 4)
                        pos.h = heading + math.pi / 2
                        positions[#positions + 1] = pos
                    end
                end
            end
            return
        end
        for wave, limit in ipairs(waterTimings) do
            if elapsed < limit then
                for _, pos in ipairs(water.DrawPos[wave]) do
                    _redDrawer:addCenteredRect(pos.x, pos.y, pos.z, 40, 8, pos.h)
                end
                return
            end
        end
    end

    local function buildWaterOffsets(water, aoes)
        if not aoes or #aoes < 2 or not finite(water.GuideDir) then return end
        local guide = MuAiGuide
        local dir = guide.SetHeading2Pi(water.GuideDir)
        local clockwise
        for _, aoe in ipairs(aoes) do
            if finite(aoe.heading) then
                local heading = guide.SetHeading2Pi(aoe.heading)
                if guide.IsSameDirection(dir + math.pi / 4, heading) then clockwise = true; break end
                if guide.IsSameDirection(dir - math.pi / 4, heading) then clockwise = false; break end
            end
        end
        if clockwise == nil then return end
        local isInner = guide.SelfPos == 'MT' or guide.SelfPos == 'D1'
        local firstIsBack = guide.SelfPos == 'MT' or guide.SelfPos == 'H1'
        local base = TensorCore.getPosInDirection(_boss1Center, water.GuideDir,
                isInner and 5.65685424949238 or 16.97056274847714)
        local offset = clockwise and -math.pi / 8 or math.pi / 8
        local nearDir, farDir = water.GuideDir + offset, water.GuideDir - offset
        local near, far = waterFields[firstIsBack and 2 or 1], waterFields[firstIsBack and 1 or 2]
        water[near[2]] = TensorCore.getPosInDirection(base, nearDir, 1.5)
        water[near[3]] = TensorCore.getPosInDirection(base, farDir, 1.5)
        water[far[2]] = TensorCore.getPosInDirection(base, farDir + math.pi, 1.5)
        water[far[3]] = TensorCore.getPosInDirection(base, nearDir + math.pi, 1.5)
    end

    local function updateWater(mmd, cfg)
        local water, cones = mmd.aoeGroudWater, mmd.spell45866
        if not water or #water.aoe < 2 then return end
        local elapsed = TimeSince(water.Timer)
        if elapsed > 15000 then changeState(mmd.State.Boss1_P2_GroudWaterEnd); return end
        if canDraw(cfg) then drawWater(water, elapsed) end
        if not cfg.MerchantGuide then return end

        local guide = MuAiGuide
        if not water.GuidePos1 then
            local first, second = water.aoe[1], water.aoe[2]
            if not validPosition(first, true) or not validPosition(second, true) or not guide.SelfPos then return end
            local rank = guide.IndexOf(_order2)
            if not waterDistances[rank] then return end
            local mid = { x = (first.x + second.x) / 2, y = (first.y + second.y) / 2, z = (first.z + second.z) / 2 }
            local dir = TensorCore.getHeadingToTarget(_boss1Center, mid)
            local delta = 1.414213562373095
            if rank >= 3 then dir, delta = dir + math.pi, -delta end
            water.GuideDir = dir
            water.GuidePos1 = TensorCore.getPosInDirection(_boss1Center, dir, waterDistances[rank])
            water.GuidePos2 = TensorCore.getPosInDirection(_boss1Center, dir, waterDistances[rank] + delta)
            water.WaitTime = 5000 + (rank - 1) * 2000
            return
        end
        if not water.GuidePosOffset1 or guide.Develop and guide.Develop.ScRefresh then
            buildWaterOffsets(water, cones and cones.AoeInfo1)
        end
        local fields = waterFields[elapsed < water.WaitTime and 1 or 2]
        local index = water.GuidePosOffset1 and cones and (cones.CurState or 0) + 1 or 1
        pointTo(water[fields[index] or fields[1]])
    end

    local function updateTreasure(mmd, cfg)
        if changeStateByForceMoveEnd(mmd, mmd.State.Boss1_P2_End) then return end
        local spell = mmd.spell45849
        if not cfg.MerchantGuide or not spell or not spell.FirstBallFinish then return end
        local player = MuAiGuide.GetPlayer()
        if not player then
            if cfg.MerchantLockFace then releaseBoss1Face(mmd) end
            return
        end
        local aoes = mmd.spell45866 and mmd.spell45866.AoeInfo1
        local canAdvance = aoes and #aoes >= 2 and not spell.P1GuidePos2
        if not spell.P1GuidePos1 or canAdvance then
            local id = spell.FirstBallIds[1]
            local danger = id and getFrameEntity(id)
            if not danger or not validPosition(danger.pos) then return end
            local higher = getP1Higher(player)
            if higher == nil then return end
            local direction = TensorCore.getHeadingToTarget(_boss1Center, danger.pos) + math.pi
            local side = higher and 1 or -1
            local base = direction + side * math.pi / 4
            local distance = 8 * 1.5 * math.sqrt(2)
            if not spell.P1GuidePos1 then
                local middle = TensorCore.getPosInDirection(_boss1Center, base, distance)
                local face = TensorCore.getHeadingToTarget(middle, _boss1Center)
                spell.P1GuidePos1 = TensorCore.getPosInDirection(middle, face, 18)
            end
            if canAdvance then
                local same = false
                for _, aoe in ipairs(aoes) do
                    if finite(aoe.heading) and MuAiGuide.IsSameDirection(aoe.heading, direction) then same = true; break end
                end
                spell.P1TargetPos = TensorCore.getPosInDirection(_boss1Center, base + side * (same and 0.06 or -0.06), distance)
                spell.P1GuidePos2 = TensorCore.getPosInDirection(spell.P1TargetPos, base + math.pi, 18)
            end
        end
        if not spell.P1GuidePos2 then pointTo(spell.P1GuidePos1); return end
        forceMoveGuide(mmd, cfg, spell, player, treasureForce, spell.P1GuidePos2, spell.P1TargetPos)
    end

    local boss1Spread = { MT = { 6, -14 }, H1 = { -14, -6 }, D1 = { -6, 14 }, D2 = { 14, 6 } }

    local function updateBoss1Spread(mmd, cfg)
        local party = MuAiGuide.Party
        if party then
            for _, ent in pairs(party) do
                if ent.id and TensorCore.hasBuff(ent.id, 2941) then changeState(mmd.State.Boss1_P3_PutMark); return end
            end
        end
        local offset = boss1Spread[MuAiGuide.SelfPos]
        if cfg.MerchantGuide and offset then
            MuAiGuide.FrameDirect(_boss1Center.x + offset[1], _boss1Center.z + offset[2])
        end
    end

    local updateBoss1State = createStateDispatcher({
        [State.Boss1_P1_Song] = function(mmd, cfg)
            updateSong(mmd, cfg, mmd.B1P1SongData, mmd.SongStartTime1, songTiming, State.Boss1_P1_SongEnd)
        end,
        [State.Boss1_P1_ForceMove] = updateCharge,
        [State.Boss1_P2_GroudWater] = updateWater,
        [State.Boss1_P2_Treasure] = updateTreasure,
        [State.Boss1_P3_Start] = updateBoss1Spread,
        [State.Boss1_P3_Song] = function(mmd, cfg)
            updateSong(mmd, cfg, mmd.B1P3SongData, mmd.SongStartTime2, songTiming, State.Boss1_P3_SongEnd)
        end,
        [State.Boss1_P3_Song2] = function(mmd, cfg)
            updateSong(mmd, cfg, mmd.B1P3SongData, mmd.SongStartTime3, encoreTiming, State.Boss1_P3_Song2End)
        end,
    })

    Boss_14291_Update = function()
        local mmd = getData()
        if not mmd or not mmd.CurrentState then return end
        local current, cfg, boss = mmd.CurrentState, getCfg(), getCurBoss()
        if boss and boss.alive == false and current < State.Boss2_Start then
            if mmd.B1FaceOwner then releaseBoss1Face(mmd) end
            changeState(State.Boss2_Start)
            return
        end
        OnUpdateMark20()
        OnUpdateSpell45866(mmd, cfg)
        OnUpdateSpell45849(mmd, cfg)
        if current >= State.Boss1_P1_ForceMove and current < State.Boss1_P1_End then
            current = State.Boss1_P1_ForceMove
        end
        local moving = current == State.Boss1_P1_ForceMove and mmd.spell45845
                or current == State.Boss1_P2_Treasure and mmd.spell45849
        local owner = mmd.B1FaceOwner
        if owner and owner ~= moving then releaseBoss1Face(mmd) end
        if moving and cfg.MerchantAimTool and canDraw(cfg) then OnUpDateMoveChecker() end
        updateBoss1State(current, mmd, cfg, boss)
    end
end

local Boss_14323_Update
do
    local directions = {
        {4785, 'left', 103, 19}, {4786, 'right', 102, 10},
        {4783, 'down', 104, 10}, {4779, 'up', 101, 10},
    }
    local directionByBuff = {}
    for _, row in ipairs(directions) do directionByBuff[row[1]] = row end
    local axisByBuff = {[4784] = {'x', 'z', -1}, [4775] = {'z', 'x', 1}}
    local center = _boss2Center
    local p2Offsets = {MT = {15, -15}, H1 = {-15, -15}, D1 = {-15, 15}, D2 = {15, 15}}
    local partyRank = {}
    for rank, role in ipairs(_order) do partyRank[role] = rank end

    local function directionBuff(id)
        for _, row in ipairs(directions) do
            if TensorCore.hasBuff(id, row[1]) then return row[1] end
        end
    end

    local function firstDirection(mmd, id)
        if mmd.B2P1DirectionPlayer ~= id then
            mmd.B2P1DirectionPlayer, mmd.B2P1DirectionBuff = id, nil
        end
        if not mmd.B2P1DirectionBuff then mmd.B2P1DirectionBuff = directionBuff(id) end
        return directionByBuff[mmd.B2P1DirectionBuff]
    end

    local function bladeBuff(id)
        if TensorCore.hasBuff(id, 4784) then return 4784 end
        if TensorCore.hasBuff(id, 4775) then return 4775 end
    end

    local function anyBuff(party, first, second)
        for _, member in pairs(party) do
            local id = member.id
            if id and (TensorCore.hasBuff(id, first) or second and TensorCore.hasBuff(id, second)) then return true end
        end
    end

    local function getDirection(mmd, player)
        if firstDirection(mmd, player.id) then changeState(mmd.State.Boss2_P1_GetBuff) end
    end

    local function waitDirectionLink(mmd, _, party)
        for _, member in pairs(party) do
            local tethers = b2.tethers(member.id)
            if tethers then
                for _, tether in pairs(tethers) do
                    local kind = tether.type
                    if type(kind) == 'number' and kind >= 101 and kind <= 104 then
                        changeState(mmd.State.Boss2_P1_GetLine)
                        return
                    end
                end
            end
        end
    end

    local function directionLink(mmd, player, party, guide)
        if anyBuff(party, 2518, 4787) then changeState(mmd.State.Boss2_P1_LineEnd) end
        local position = b2.pos(player)
        if not guide or not position then return end
        local M = MuAiGuide
        if not mmd.B2P1HasTurnLink and M.HasLine(player.id, 115) then mmd.B2P1HasTurnLink = true end
        if mmd.B2P1HasTurnLink then
            local blade
            if mmd.B2P1SmallBlade then
                blade = b2.atRuntime(mmd.B2P1SmallBlade)
            else
                blade = b2.turnSource(player)
                mmd.B2P1SmallBlade = blade
            end
            local point = b2.pos(blade)
            local row = point and firstDirection(mmd, player.id)
            if row then b2.guide(b2.turnPosition(row[2], position, point, row[4])) end
            return
        end
        local row = firstDirection(mmd, player.id)
        if not row or M.HasLine(player.id, row[3]) then return end
        for _, member in pairs(party) do
            if member.id and M.HasLine(member.id, row[3]) then
                local source = b2.pos(getFrameEntity(member.id))
                if source then M.FrameTakeLine(center, source, position) end
                return
            end
        end
    end

    local function spreadStones(mmd, _, party, guide)
        if anyBuff(party, 2940) then changeState(mmd.State.Boss2_P2_Put) end
        local offset = guide and p2Offsets[MuAiGuide.SelfPos]
        if offset then MuAiGuide.FrameDirect(center.x + offset[1], center.z + offset[2]) end
    end

    local function startBlades(mmd, _, party)
        if anyBuff(party, 4784, 4775) then changeState(mmd.State.Boss2_P3_GetBuff1) end
    end

    local function collectSmallBlades(mmd)
        local blade = mmd.B2P3Blade or {}
        mmd.B2P3Blade = blade
        blade.Small, blade.SmallId = blade.Small or {}, blade.SmallId or {}
        if #blade.SmallId < 4 then
            b2.collect(blade.Small, blade.SmallId, b2.blades(), 19227)
        elseif #blade.SmallId == 4 then
            changeState(mmd.State.Boss2_P3_GetBlade)
        end
    end

    local approach = {
        [4784] = {{x = center.x, z = center.z - 5}, {x = center.x, z = center.z + 5}},
        [4775] = {{x = center.x - 5, z = center.z}, {x = center.x + 5, z = center.z}},
    }
    local function seekBlade(mmd, player, party, guide)
        local unlinked = {}
        for _, member in pairs(party) do
            local id = member.id
            local tethers = b2.tethers(id)
            if tethers and next(tethers) then
                for _, tether in pairs(tethers) do
                    if tether.type == 115 then changeState(mmd.State.Boss2_P3_GetLine); return end
                end
            elseif id then
                unlinked[#unlinked + 1] = id
            end
        end
        local playerBuff, buffRead
        local blades = #unlinked > 0 and b2.blades()
        if blades and next(blades) then
            for _, id in ipairs(unlinked) do
                local buff = bladeBuff(id)
                if id == player.id then playerBuff, buffRead = buff, true end
                local member = id == player.id and player or getFrameEntity(id)
                if b2.findTurnBlade(member, buff, blades) then changeState(mmd.State.Boss2_P3_GetLine); return end
            end
        end
        local pos = guide and b2.pos(player)
        if not pos then return end
        if not buffRead then playerBuff = bladeBuff(player.id) end
        local points = approach[playerBuff]
        if points then
            local distance = TensorCore.getDistance2d
            mmd.P3GetLineGuidePos0 = distance(pos, points[1]) < distance(pos, points[2]) and points[1] or points[2]
        end
        b2.guide(mmd.P3GetLineGuidePos0)
    end

    local function resolveBladePosition(player, party)
        local buff = bladeBuff(player.id)
        local axes = axisByBuff[buff]
        local pos = axes and b2.pos(player)
        local source = pos and b2.pos(b2.turnSource(player, buff))
        if not source then return end
        local axis, cross, crossSign = axes[1], axes[2], axes[3]
        local offset = source[axis] - center[axis]
        if math.abs(offset) > 18 then
            return {[axis] = center[axis] + (offset > 0 and -19 or 19), [cross] = source[cross]}
        end
        local other, otherSource
        for _, member in pairs(party) do
            local id = member.id
            if id and id ~= player.id and TensorCore.hasBuff(id, buff) then
                local partner = getFrameEntity(id)
                other = b2.pos(partner)
                otherSource = other and b2.pos(b2.turnSource(partner, buff))
            end
        end
        if not otherSource then return end
        offset = otherSource[axis] - center[axis]
        local sign
        if math.abs(offset) > 18 then sign = offset > 0 and 1 or -1
        else sign = pos[cross] > other[cross] and crossSign or -crossSign end
        return {[axis] = center[axis] + sign * 19, [cross] = center[cross] + sign * crossSign * 5}
    end

    local function bladeLink(mmd, player, party, guide)
        if not guide then return end
        local dev = MuAiGuide.Develop
        if not mmd.P3GetLineGuidePos or dev and dev.ScRefresh then
            mmd.P3GetLineGuidePos = resolveBladePosition(player, party) or mmd.P3GetLineGuidePos
        end
        b2.guide(mmd.P3GetLineGuidePos)
    end

    local function collectStones(mmd)
        mmd.P4Stone, mmd.P4StoneIds = mmd.P4Stone or {}, mmd.P4StoneIds or {}
        if #mmd.P4StoneIds < 2 then
            local visible = Argus and Argus.isEntityVisible
            if type(visible) ~= 'function' or type(TensorCore.entityList) ~= 'function' then return end
            local entities = TensorCore.entityList('contentid=14324')
            if type(entities) == 'table' then
                b2.collect(mmd.P4Stone, mmd.P4StoneIds, entities, nil, false, visible)
            end
        elseif #mmd.P4StoneIds == 2 then
            changeState(mmd.State.Boss2_P4_GetStone)
        end
    end

    local function stonePosition(mmd, player, party, guide)
        if mmd.P4_GetStoneGuidePos then
            local timer = mmd.B2P4StoneTimer
            if timer and TimeSince(timer) < 5500 then
                if guide then b2.guide(mmd.P4_GetStoneGuidePos) end
            else
                changeState(mmd.State.Boss2_P4_Linked)
            end
            return
        end
        local stones = mmd.P4Stone
        local first, second = stones and b2.pos(stones[1]), stones and b2.pos(stones[2])
        local selfRank = partyRank[MuAiGuide.SelfPos]
        local tethers = selfRank and b2.tethers(player.id)
        if not first or not second or not tethers then return end
        local partner
        for _, tether in pairs(tethers) do
            if tether.type == 163 and tether.partnerid then partner = getFrameEntity(tether.partnerid); break end
        end
        if not partner or not partner.id then return end
        local otherRank
        for job, member in pairs(party) do
            if member.id == partner.id then otherRank = partyRank[job]; break end
        end
        if not otherRank or otherRank == selfRank then return end
        local heading = TensorCore.getHeadingToTarget(first, second)
        if type(heading) ~= 'number' then return end
        heading = heading + math.pi / 2
        local one = TensorCore.getPosInDirection(center, heading, 27)
        local two = TensorCore.getPosInDirection(center, heading + math.pi, 28)
        if not validPosition(one) or not validPosition(two) then return end
        if one.z > two.z then one, two = two, one end
        mmd.P4_GetStoneGuidePos, mmd.B2P4StoneTimer = selfRank < otherRank and one or two, Now()
    end

    local function stoneLinked(mmd, player)
        mmd.P4Blade, mmd.P4BladeIds = mmd.P4Blade or {{}, {}, {}, {}}, mmd.P4BladeIds or {}
        if mmd.P4SelfSafeDir then
            changeState(mmd.State.Boss2_P4_GetBuff)
        else
            local row = directionByBuff[directionBuff(player.id)]
            mmd.P4SelfSafeDir = row and row[2]
        end
    end

    local function fourBlades(wave)
        return function(mmd, player, _, guide)
            if wave ~= 1 or not mmd.spell46715 then b2.fourBlades(mmd, wave, player, guide) end
        end
    end

    local function stoneBlade(wave)
        return function(mmd, _, _, guide) b2.stoneBlade(mmd, wave, guide) end
    end

    local lastWave = fourBlades(4)
    local dispatch = createStateDispatcher({
        [State.Boss2_P1_Start] = getDirection, [State.Boss2_P1_GetBuff] = waitDirectionLink,
        [State.Boss2_P1_GetLine] = directionLink, [State.Boss2_P2_Start] = spreadStones,
        [State.Boss2_P3_Start] = startBlades, [State.Boss2_P3_GetBuff1] = collectSmallBlades,
        [State.Boss2_P3_GetBlade] = seekBlade, [State.Boss2_P3_GetLine] = bladeLink,
        [State.Boss2_P3_4Blade1] = fourBlades(1), [State.Boss2_P3_4Blade2] = fourBlades(2),
        [State.Boss2_P3_4Blade3] = fourBlades(3), [State.Boss2_P3_4AddMark] = lastWave, [State.Boss2_P3_4Blade4] = lastWave,
        [State.Boss2_P3_4BladeEnd] = function(mmd, _, _, guide) if guide then b2.bladeEnd(mmd.B2P3SafePos) end end,
        [State.Boss2_P4_Start] = collectStones, [State.Boss2_P4_GetStone] = stonePosition, [State.Boss2_P4_Linked] = stoneLinked,
        [State.Boss2_P4_GetBuff] = stoneBlade(1), [State.Boss2_P4_Blade1] = stoneBlade(2),
        [State.Boss2_P4_Blade2] = stoneBlade(3), [State.Boss2_P4_Blade3] = stoneBlade(4),
    })
    local noParty = {}
    Boss_14323_Update = function()
        local mmd = getData()
        if not mmd or not mmd.CurrentState then return end
        local boss = getCurBoss()
        if boss and boss.alive == false and mmd.CurrentState < mmd.State.Boss3_Start then
            changeState(mmd.State.Boss3_Start)
            return
        end
        local M = MuAiGuide
        local player = M.GetPlayer and M.GetPlayer()
        OnUpdateSpell46715(mmd, boss)
        OnUpdateSpellRingCircle(mmd, player)
        if not player or not player.id then return end
        dispatch(mmd.CurrentState, mmd, player, M.Party or noParty, getCfg().MerchantGuide)
    end
end

local Boss_14274_Update, prepareFirstFire
do
    local function boss3Visible(entity)
        return Argus and Argus.isEntityVisible and entity and Argus.isEntityVisible(entity)
    end

    local function boss3List(filter)
        return TensorCore.entityList and TensorCore.entityList(filter) or b3Empty
    end

    local function appendVisible(filter, ids, seen, limit, add)
        if #ids >= limit or not (Argus and Argus.isEntityVisible) then return end
        for _, entity in pairs(boss3List(filter)) do
            local id = entity.id
            if id and not seen[id] and boss3Visible(entity) and getPos(entity) then
                seen[id], ids[#ids + 1] = true, id
                add(entity)
                if #ids >= limit then return end
            end
        end
    end

    local function drawVisibleCross(entity)
        local pos = boss3Visible(entity) and getPos(entity)
        if pos then _redDrawer:addCross(pos.x, pos.y, pos.z, 40, 10, 0) end
        return pos
    end

    -- 预警石没有固定数量。仅活跃绘制阶段补扫新石，已见实体逐帧取当前坐标。
    local function drawVisibleStones(cache)
        if not (Argus and Argus.isEntityVisible) then return end
        if not cache.scannedAt or TimeSince(cache.scannedAt) >= 250 then
            local ids = {}
            cache.scannedAt, cache.ids = Now(), ids
            for _, ent in pairs(boss3List('contentid=14277')) do
                if ent.id and drawVisibleCross(ent) then ids[#ids + 1] = ent.id end
            end
        else
            for _, id in ipairs(cache.ids) do drawVisibleCross(getFrameEntity(id)) end
        end
    end

    local function buildFireDanceRoute(dance, bossPos)
        if not bossPos or not finite(dance.aoeHeading) then return end
        local total = 0
        for _ in pairs(dance.tethers) do total = total + 1 end
        if total < 3 and Argus and Argus.getCurrentTethers then
            for id, tethers in pairs(Argus.getCurrentTethers() or b3Empty) do
                if not dance.tethers[id] then dance.tethers[id] = tethers end
            end
            return
        end
        if total ~= 3 then return end
        local routes = {}
        for id, tethers in pairs(dance.tethers) do
            for _, tether in pairs(tethers) do
                local from, target = getFrameEntity(id), getFrameEntity(tether.targetid)
                local start, finish = getPos(from), getPos(target)
                if not start or not finish then return end
                local heading = TensorCore.getHeadingToTarget(start, finish)
                if not finite(heading) then return end
                routes[#routes + 1] = {
                    startEnt = from, endEnt = target, index = #routes + 1,
                    drawPoint = { x = (start.x + finish.x) / 2, y = (start.y + finish.y) / 2, z = (start.z + finish.z) / 2 },
                    heading = heading, drawHeading = heading + dance.aoeHeading,
                    width = TensorCore.getDistance2d(start, finish),
                }
                break
            end
        end
        local path, tail = {}, bossPos
        for i = 1, 3 do
            local nextRoute, nextIndex
            for index, route in pairs(routes) do
                if TensorCore.getDistance2d(route.startEnt.pos, tail) < 0.5 then
                    nextRoute, nextIndex = route, index
                    break
                elseif TensorCore.getDistance2d(route.endEnt.pos, tail) < 0.5 then
                    route.startEnt, route.endEnt = route.endEnt, route.startEnt
                    route.heading, route.drawHeading = route.heading + math.pi, route.drawHeading + math.pi
                    nextRoute, nextIndex = route, index
                    break
                end
            end
            if not nextRoute then return end
            path[i], tail, routes[nextIndex] = nextRoute, nextRoute.endEnt.pos, nil
        end
        dance.routeInfo, dance.state = path, 1
    end

    local function updateFireDanceRoute(dance, bossPos)
        local route = dance.routeInfo and dance.routeInfo[dance.state]
        local finish = route and getPos(route.endEnt)
        if not bossPos or not finish then return end
        if TensorCore.getDistance2d(bossPos, finish) < 0.5 then
            dance.state = dance.state + 1
            return
        end
        if not canDraw(getCfg()) then return end
        local arrow = getStaticDrawer('boss3JumpArrow', 0, 1, 0, 1)
        -- 热换时旧路线没有缓存朝向，按已经排序过的起终点补算。
        for i = dance.state, #dance.routeInfo do
            local info = dance.routeInfo[i]
            if not info.heading then
                local from, to = getPos(info.startEnt), getPos(info.endEnt)
                if not from or not to or not finite(dance.aoeHeading) then return end
                info.heading = TensorCore.getHeadingToTarget(from, to)
                info.drawHeading = info.heading + dance.aoeHeading
                info.width = TensorCore.getDistance2d(from, to)
            end
        end
        for i = dance.state, math.min(dance.state + 1, #dance.routeInfo) do
            local info = dance.routeInfo[i]
            local drawer = i == dance.state and _redDrawer or _yellowDrawer
            local pos = info.drawPoint
            drawer:addRect(pos.x, pos.y, pos.z, 43, info.width, info.drawHeading)
        end
        if not arrow then return end
        for i = dance.state, #dance.routeInfo do
            local info = dance.routeInfo[i]
            local pos = getPos(info.startEnt)
            if pos then arrow:addArrow(pos.x, pos.y, pos.z, info.heading, info.width - 1, 0.2, 1, 0.5, true) end
        end
    end

    local jumpSpread = { [45434] = true, [45435] = true, [45444] = true }
    local function updateJump(mmd, boss)
        local dance, bossPos = mmd.fireDance, getPos(boss)
        if not dance or not bossPos then return end
        if dance.state == 0 then return buildFireDanceRoute(dance, bossPos) end
        if dance.state <= 3 then return updateFireDanceRoute(dance, bossPos) end
        local timer = mmd.B3P1ImpactTimer
        local elapsed = timer and timer ~= 0 and TimeSince(timer) or 0
        if elapsed > 4500 then
            mmd.B3P1ImpactTimer = 0
            mmd.fireDance = { inState = false, state = 0, spellId = 0, tethers = {}, routeInfo = {} }
            changeState(State.Boss3_P1_FireDance)
            return
        end
        if not canDraw(getCfg()) then return end
        local tail = dance.routeInfo and dance.routeInfo[3]
        local pos = tail and getPos(tail.endEnt)
        if elapsed < 2000 and pos then _redDrawer:addDonut(pos.x, pos.y, pos.z, 8, 45) end
        if elapsed >= 3500 then return end
        local m = MuAiGuide
        if jumpSpread[dance.spellId] then
            for _, member in pairs(m.Party or b3Empty) do
                pos = getPos(getFrameEntity(member.id))
                if pos then _purpleDrawer:addCircle(pos.x, pos.y, pos.z, 4) end
            end
            return
        end
        local player = getPlayer()
        local playerPos = getPos(player)
        if not playerPos then return end
        local drawer = _greenDrawer
        for _, member in pairs(m.Party or b3Empty) do
            if member.id ~= player.id then
                local memberPos = getPos(getFrameEntity(member.id))
                if not memberPos then return end
                if TensorCore.getDistance2d(memberPos, playerPos) > 4 then drawer = _yellowDrawer; break end
            end
        end
        drawer:addCircle(playerPos.x, playerPos.y, playerPos.z, 4)
    end

    local cloneHeading = { [646] = -math.pi / 2, [628] = -math.pi / 2, [647] = math.pi / 2, [629] = math.pi / 2 }
    local function updateCloneDance(mmd)
        local sub = mmd.B3P1Sub
        if not sub then return end
        if sub.Timer and sub.Timer ~= 0 and TimeSince(sub.Timer) > 5000
                and boss3PartyHasBuff(2937, TensorCore.getBuff) then
            return changeState(State.Boss3_P1_End)
        end
        if not canDraw(getCfg()) then return end
        if #sub.ids < 4 then
            sub.seen = sub.seen or getCommon().newSet(sub.ids)
            appendVisible('contentid=14275', sub.ids, sub.seen, 4, function(entity)
                sub.entities[#sub.entities + 1] = entity
            end)
        end
        if #sub.ids == 4 then
            local matched = 0
            for _, id in ipairs(sub.ids) do
                local aoe = sub.AOEs[id]
                if aoe and finite(aoe.heading) and cloneHeading[sub.marks[id]] then matched = matched + 1 end
            end
            if matched == 4 then
                for _, ent in ipairs(sub.entities) do
                    local pos = getPos(ent)
                    if pos then _redDrawer:addRect(pos.x, pos.y, pos.z, 40, 60, sub.AOEs[ent.id].heading + cloneHeading[sub.marks[ent.id]]) end
                end
            end
        end
        local spell = sub.spellId
        local paired = spell and spell >= 45538 and spell <= 45540
        if not paired and spell ~= 45536 and spell ~= 45537 then return end
        local m = MuAiGuide
        local player = paired and getPlayer()
        if paired and (not player or not player.job) then return end
        local selfDps = player and m.IsDps(player.job)
        local drawer = paired and _greenDrawer or _purpleDrawer
        for _, member in pairs(m.Party or b3Empty) do
            if not paired or member.job and m.IsDps(member.job) ~= selfDps then
                local pos = getPos(getFrameEntity(member.id))
                if pos then drawer:addCircle(pos.x, pos.y, pos.z, 6) end
            end
        end
    end

    local function recordDanceAura(dance, boss)
        local timer = dance.PhaseTimer
        if not timer or timer == 0 or not dance.auras or #dance.auras >= 4 then return end
        local elapsed = TimeSince(timer)
        if elapsed >= 500 then
            dance.PhaseTimer = 0
        elseif elapsed > 100 and boss and Argus and Argus.getEntityAuras then
            local _, aura = Argus.getEntityAuras(boss)
            if aura == 2751 or aura == 2752 then
                dance.auras[#dance.auras + 1], dance.PhaseTimer = aura, 0
            end
        end
    end

    local function chooseDanceSide(dance, side)
        local center = _boss3Center
        dance.near = center
        dance.far = { x = center.x + 10 * side, y = center.y, z = center.z }
        dance.mid = { x = center.x + 5 * side, y = center.y, z = center.z }
        dance.guideDir = side == 1 and math.pi / 2 or 3 * math.pi / 2
    end

    local function updateDanceStart(mmd)
        local dance = mmd.B3P2FireDance
        if dance and dance.auras and dance.auras[1] and dance.marks and dance.marks[1]
                and dance.aoeInfo and finite(dance.aoeInfo.heading) then
            dance.curDir = dance.aoeInfo.heading
            chooseDanceSide(dance, 1)
            changeState(State.Boss3_P2_GetBuff)
        end
    end

    local function updateDanceFirst(mmd, boss)
        local dance = mmd.B3P2FireDance
        if not dance or not dance.aoeInfo or not finite(dance.aoeInfo.heading) then return end
        local positions = fireDancePositions()
        if not positions then return end
        if MuAiGuide.IsSameDirection(dance.aoeInfo.heading, math.pi / 2) then
            local west = 0
            for _, pos in ipairs(positions) do
                if pos.x <= _boss3Center.x then west = west + 1 end
            end
            if west > 2 then chooseDanceSide(dance, -1) end
        end
        boss3FireDance2(dance, State.Boss3_P2_Turn1, 1, boss, positions)
    end

    local function danceTurn(wave, nextState)
        return function(mmd, boss)
            local dance = mmd.B3P2FireDance
            if dance then boss3FireDance2(dance, nextState, wave, boss) end
        end
    end

    local function findBlueBlanket(phantom)
        if not phantom.blueOrbOldPos then
            for _, ent in pairs(boss3List('contentid=14278')) do
                local pos = boss3Visible(ent) and getPos(ent)
                if pos then phantom.blueOrbOldPos = pos; break end
            end
        end
        if not phantom.blueOrbOldPos then return end
        local ids, blankets = phantom.blanketIds, phantom.blankets
        if #ids < 3 then
            phantom.blanketSeen = phantom.blanketSeen or getCommon().newSet(ids)
            appendVisible('contentid=14276', ids, phantom.blanketSeen, 3, function(entity)
                blankets[#blankets + 1] = entity
            end)
        end
        if #ids ~= 3 or phantom.checkedBlankets then return end
        phantom.checkedBlankets = true
        for _, blanket in ipairs(blankets) do
            local pos = getPos(blanket)
            if pos and TensorCore.getDistance2d(pos, phantom.blueOrbOldPos) < 0.5 then
                phantom.blanketWithBlueOrb = blanket
                return
            end
        end
    end

    local function phantomTriangle(phantom)
        local t = TensorCore
        local a = getPos(getFrameEntity(phantom.blanketIds[1]))
        local b = getPos(getFrameEntity(phantom.blanketIds[2]))
        local c = getPos(getFrameEntity(phantom.blanketIds[3]))
        if not a or not b or not c then return end
        local ab, bc, ac = t.getDistance2d(a, b), t.getDistance2d(b, c), t.getDistance2d(a, c)
        local apex, left, right
        if math.abs(ab - bc) < 0.1 then apex, left, right = b, a, c
        elseif math.abs(ab - ac) < 0.1 then apex, left, right = a, b, c
        elseif math.abs(ac - bc) < 0.1 then apex, left, right = c, a, b
        else return end
        local mid = { x = (left.x + right.x) / 2, y = _boss3Center.y, z = (left.z + right.z) / 2 }
        local dir = t.getHeadingToTarget(apex, mid)
        if not finite(dir) then return end
        return {
            t.getPosInDirection(apex, dir - math.pi / 4, 22.5),
            t.getPosInDirection(apex, dir, 28.5),
            t.getPosInDirection(apex, dir + math.pi / 4, 22.5),
        }
    end

    local function choosePhantomGuide(phantom)
        local m = MuAiGuide
        local player = getPlayer()
        if not player or not player.id then return end
        local points = phantomTriangle(phantom)
        local ice = phantom.blueOrbNewPos
        if not points or not ice then return end
        local inIce, outside = {}, nil
        for i = 1, 3 do
            local pos = points[i]
            if not pos then return end
            if math.abs(pos.x - ice.x) < 5 or math.abs(pos.z - ice.z) < 5 then
                inIce[#inIce + 1] = pos
            elseif not outside then
                outside = pos
            end
        end
        if not TensorCore.hasBuff(player.id, 4617) then return outside end
        local count, otherJob = 0
        for job, member in pairs(m.Party or b3Empty) do
            if member.id and TensorCore.hasBuff(member.id, 4617) then
                count = count + 1
                if member.id ~= player.id then otherJob = job end
            end
        end
        if count == 2 and m.SelfPos and otherJob then
            local own, other = m.IndexOf(_order, m.SelfPos), m.IndexOf(_order, otherJob)
            if own > 0 and other > 0 then return inIce[own < other and 1 or 2] end
        elseif count == 3 then
            return inIce[TensorCore.hasBuff(player.id, 4615) and 2 or 1]
        end
    end

    local function updatePhantom(mmd)
        if boss3PartyHasBuff(2941, TensorCore.hasBuff) then return changeState(State.Boss3_P2_End) end
        local phantom = mmd.B3P2Phantom
        if not phantom then return end
        local cfg, aoe = getCfg(), phantom.aoeInfo
        local draw = canDraw(cfg)
        if draw and aoe and finite(aoe.heading) then
            _redDrawer:addRect(_boss3Center.x, _boss3Center.y, _boss3Center.z, 28.5, 56.6, aoe.heading)
        end
        if mmd.CurrentState == State.Boss3_P2_StartCarry then
            if phantom.blanketWithBlueOrb then changeState(State.Boss3_P2_GetKeyBlanket)
            else findBlueBlanket(phantom) end
        elseif mmd.CurrentState == State.Boss3_P2_CarryEnd and phantom.blanketWithBlueOrb then
            phantom.blueOrbNewPos = phantom.blueOrbNewPos or getPos(getFrameEntity(phantom.blanketWithBlueOrb.id))
            if phantom.blueOrbNewPos and cfg.MerchantGuide then
                local guide = phantom.GuidePos
                if guide then MuAiGuide.FrameDirect(guide.x, guide.z)
                else phantom.GuidePos = choosePhantomGuide(phantom) end
            end
        end
        if not draw then return end
        local pos = phantom.blueOrbNewPos
        if pos then
            _cyanDrawer:addCross(pos.x, pos.y, pos.z, 40, 10, 0)
            _redDrawer:addCenteredRect(pos.x, pos.y, pos.z, 10, 10, 0)
        end
        phantom.visibleStones = phantom.visibleStones or {}
        drawVisibleStones(phantom.visibleStones)
        for _, member in pairs(MuAiGuide.Party or b3Empty) do
            local buff = member.id and TensorCore.getBuff(member.id, 4615)
            if buff and finite(buff.duration) and buff.duration < 6 then
                local memberPos = getPos(getFrameEntity(member.id))
                if memberPos then _blueDrawer:addCircle(memberPos.x, memberPos.y, memberPos.z, 13) end
            end
        end
    end

    prepareFirstFire = function(mmd)
        local fire = mmd.B3P3Fire
        if not fire or #fire < 4 then return end
        local bias = 0
        for _, aoe in ipairs(fire) do
            if not finite(aoe.z) then return end
            local dz = aoe.z - _boss3Center.z
            if dz < -11 then bias = bias + 1 elseif dz > 11 then bias = bias - 1 end
        end
        local offset = bias > 0 and -19 or 19
        mmd.B3P3FireType = bias > 0 and 'up' or 'down'
        mmd.B3P3FireGuidePos = { x = _boss3Center.x + offset, z = _boss3Center.z + offset }
    end

    local function updateFirstFire(mmd)
        local pos = mmd.B3P3FireGuidePos
        if pos then
            if getCfg().MerchantGuide then MuAiGuide.FrameDirect(pos.x, pos.z) end
        else
            prepareFirstFire(mmd)
        end
    end

    local function updatePillarBuff()
        local player = getPlayer()
        if player and player.id and TensorCore.hasBuff(player.id, 769) then changeState(State.Boss3_P3_GetBuff) end
    end

    local function innerPillar(pillars, i, sign)
        local first, second = pillars[i], pillars[i + 1]
        if not first or not second or not finite(first.z) or not finite(second.z) then return end
        return (first.z - second.z) * sign > 0 and first or second
    end

    local function updateFinalFire(mmd)
        if boss3PartyHasBuff(2937, TensorCore.hasBuff) then return changeState(State.Boss3_P3_End) end
        if not getCfg().MerchantGuide then return end
        local m = MuAiGuide
        local pos = mmd.B3P3FireGuidePos2
        if not pos or m.Develop and m.Develop.ScRefresh then
            local side, link = mmd.B3P3FireType, mmd.B3P3FireLink
            if (side ~= 'up' and side ~= 'down') or not link or link.isHigh == nil
                    or (link.buff ~= 4844 and link.buff ~= 4845) then return end
            local sign = side == 'up' and 1 or -1
            local z = _boss3Center.z + 19 * sign
            if (link.buff == 4844) == link.isHigh then
                local pillars = mmd.B3P3Pillar
                if not pillars then return end
                local first, last = innerPillar(pillars, 1, sign), innerPillar(pillars, 7, sign)
                if not first or not last or not finite(last.x) then return end
                if (last.x - _boss3Center.x) * sign < 10 then last = first end
                z = (link.isHigh and first.z or last.z) + 10.5 * sign
            end
            pos = { x = _boss3Center.x + (link.isHigh and -19 or 19) * sign, z = z }
            mmd.B3P3FireGuidePos2 = pos
        end
        m.FrameDirect(pos.x, pos.z)
    end

    local function updateTowerWait(mmd)
        if boss3PartyHasBuff(2937, TensorCore.hasBuff) then return changeState(State.Boss3_P4_FireStone) end
        if canDraw(getCfg()) then
            mmd.B3P4VisibleStones = mmd.B3P4VisibleStones or {}
            drawVisibleStones(mmd.B3P4VisibleStones)
        end
    end

    local function updateFireStone(mmd)
        local timer = mmd.Timer47031
        if not timer or timer == 0 then return end
        local elapsed = TimeSince(timer)
        if elapsed >= 29000 then return changeState(State.Boss3_P4_End) end
        if elapsed < 2000 or not canDraw(getCfg()) then return end
        local ids, stones = mmd.B3P4FineStoneIds, mmd.B3P4FineStoneEnts
        if #ids < 8 then
            mmd.B3P4FineStoneSeen = mmd.B3P4FineStoneSeen or getCommon().newSet(ids)
            appendVisible('contentid=14277', ids, mmd.B3P4FineStoneSeen, 8, function(entity)
                local wave = math.ceil(#ids / 2)
                local entries = stones[wave] or {}
                stones[wave] = entries
                entries[#entries + 1] = entity
                mmd.B3P4FineStoneIndex = math.floor(#ids / 2) + 1
            end)
        end
        local wave = elapsed < 20000 and 1 or elapsed < 23000 and 2 or elapsed < 26000 and 3 or 4
        drawStoneDir(mmd, wave)
    end

    local dispatchBoss3 = createStateDispatcher({
        [State.Boss3_P1_Start] = updateJump,
        [State.Boss3_P1_FireDance] = updateCloneDance,
        [State.Boss3_P2_Start] = updateDanceStart,
        [State.Boss3_P2_GetBuff] = updateDanceFirst,
        [State.Boss3_P2_Turn1] = danceTurn(2, State.Boss3_P2_Turn2),
        [State.Boss3_P2_Turn2] = danceTurn(3, State.Boss3_P2_Turn3),
        [State.Boss3_P2_Turn3] = danceTurn(4, State.Boss3_P2_Turn4),
        [State.Boss3_P2_StartCarry] = updatePhantom,
        [State.Boss3_P2_GetKeyBlanket] = updatePhantom,
        [State.Boss3_P2_CarryEnd] = updatePhantom,
        [State.Boss3_P3_GetFirstFire] = updateFirstFire,
        [State.Boss3_P3_GetPillar] = updatePillarBuff,
        [State.Boss3_P3_GetBuff] = updateFinalFire,
        [State.Boss3_P4_Start] = function(mmd) guideToTower(mmd, mmd.B3P4Tower1, 1) end,
        [State.Boss3_P4_Tower1] = function(mmd) guideToTower(mmd, mmd.B3P4Tower2, 2) end,
        [State.Boss3_P4_Tower2] = updateTowerWait,
        [State.Boss3_P4_FireStone] = updateFireStone,
    })

    Boss_14274_Update = function()
        local mmd = getData()
        if not mmd or not mmd.CurrentState then return end
        local boss = getCurBoss()
        local state = mmd.CurrentState
        if boss and boss.alive == false and state < State.Boss3_P4_End then
            return changeState(State.Boss3_P4_End)
        end
        if state >= State.Boss3_P2_Start and state <= State.Boss3_P2_Turn4 and mmd.B3P2FireDance then
            recordDanceAura(mmd.B3P2FireDance, boss)
        end
        dispatchBoss3(state, mmd, boss)
    end
end

local function initGroud()
    if #_gridCenters ~= 0 then return end
    for row = 1, gridCount do
        local points = {}
        _gridCenters[row] = points
        for col = 1, gridCount do
            points[col] = { x = gridMinX + (col - 0.5) * gridStep, y = _boss1Center.y,
                z = gridMinZ + (row - 0.5) * gridStep }
        end
    end
end

local function InitBoss(entityID)
    local ent = getFrameEntity(entityID)
    local boss = ent and bossStarts[ent.contentid]
    if not boss or ent.alive == false then return end
    if not releaseBoss1Face(getData()) then getCommon().ReleaseAll() end
    initGlobalData(boss)
    MuAiGuide.CurRaidBoss, MuAiGuide.GlobalGuideY = ent, boss.center.y
    if ent.contentid == 14291 then initGroud() end
    changeState(boss.state)
    if MuAiGuide.Info then MuAiGuide.Info('异闻商客奇谭数据已初始化！') end
end

local function activeData()
    local cfg, data = getCfg(), getData()
    if cfg and cfg.Merchant and data and finite(data.CurrentState) and data.CurrentState ~= State.Start
            and MuAiGuide.CurRaidBoss then
        return data, cfg
    end
end

local function advance(minimum, state, data)
    if data.CurrentState < minimum then changeState(state) end
end

local function register(target, handler, ids)
    for _, id in ipairs(ids) do target[id] = handler end
end

do
    local openingCast = { [45803]=true, [45837]=true, [45870]=true, [45872]=true, [45873]=true,
        [46632]=true, [46638]=true, [46681]=true, [46686]=true, [46720]=true, [48136]=true,
        [45515]=true, [45516]=true, [45517]=true }
    local channels = {}
    register(channels, function(d, id)
        if d.fireDance and d.CurrentState < State.Boss3_P1_Start then
            changeState(State.Boss3_P1_Start)
            d.fireDance.spellId, d.fireDance.inState = id, true
        end
    end, {45434,45435,45444,45436,45437,45445})
    channels[45448] = function(d) if d.fireDance and d.fireDance.inState then d.B3P1ImpactTimer = Now() end end
    register(channels, function(d)
        if d.B3P2FireDance then advance(State.Boss3_P2_Start, State.Boss3_P2_Start, d) end
    end, {45467,45468})
    register(channels, function(d)
        if d.B3P3Fire then advance(State.Boss3_P3_Start, State.Boss3_P3_Start, d) end
    end, {45481,45482,45492})
    channels[45506] = function(d)
        if d.B3P2Phantom then advance(State.Boss3_P2_CarryEnd, State.Boss3_P2_CarryEnd, d) end
    end
    channels[45519] = function(d)
        if d.fireDance then advance(State.Boss3_P1_End, State.Boss3_P1_End, d) end
    end
    register(channels, function(d, id)
        if d.B3P1Sub and d.CurrentState <= State.Boss3_P2_Start then d.B3P1Sub.spellId, d.B3P1Sub.Timer = id, Now() end
    end, {45536,45537,45538,45539,45540})
    register(channels, function(d)
        if d.spell45845 then
            d.spell45845.Timer = Now()
            advance(State.Boss1_P1_ForceMove, State.Boss1_P1_ForceMove, d)
        end
    end, {45845,45809,45776})
    register(channels, function(d)
        if not d.spell45845 then return end
        if d.CurrentState < State.Boss1_P1_Song then
            d.SongStartTime1 = Now()
            changeState(State.Boss1_P1_Song)
        else
            d.SongStartTime2 = Now()
            changeState(State.Boss1_P3_Song)
        end
    end, {45772,45773,45844})
    channels[45849] = function(d) if d.spell45849 then d.spell45849 = treasureData(Now()) end end
    register(channels, function(d) if d.spell45845 then changeState(State.Boss1_P3_Start) end end,
        {45852,45783,45784,45817,45818,45855})
    channels[46693] = function(d)
        local step = d.CurrentState
        if step == State.Boss2_Start then changeState(State.Boss2_P1_Start)
        elseif step >= State.Boss2_P2_Put and step < State.Boss2_P3_Start then changeState(State.Boss2_P3_Start)
        elseif step >= State.Boss2_P3_LineEnd and step < State.Boss2_P4_Start then changeState(State.Boss2_P3_4Blade1) end
    end
    channels[46704] = function(d, _, cfg)
        if d.spellRingData and cfg.MerchantGuide then MuAiGuide.DirectTo(_boss2Center.x, _boss2Center.z, 3600) end
    end
    register(channels, function(d)
        if d.spellRingData then d.spell46715Timer, d.spell46715 = Now(), true end
    end, {46715,46716,46642,46679,46680})
    channels[46720] = function(d)
        if d.spellRingData and d.CurrentState > State.Boss2_P3_Start and d.CurrentState < State.Boss2_P4_Start then
            changeState(State.Boss2_P4_Start)
        end
    end
    channels[46754] = function(d)
        if d.B3P2Phantom then advance(State.Boss3_P2_StartCarry, State.Boss3_P2_StartCarry, d) end
    end
    register(channels, function(d) if d.B3P4Tower1 then d.Timer47031 = Now() end end, {47031,47032})
    channels[47041] = function(d)
        if d.B3P4Tower1 then advance(State.Boss3_P4_Start, State.Boss3_P4_Start, d) end
    end

    function G.OnEntityChannel(entityID, spellID)
        local cfg = getCfg()
        if not cfg or not cfg.Merchant or type(spellID) ~= 'number' then return end
        if openingCast[spellID] and (TensorReactions_CurrentCombatTimer or 0) < 15 then
            InitBoss(entityID)
            return
        end
        local data = activeData()
        if not data then return end
        local handle = channels[spellID]
        if handle then handle(data, spellID, cfg)
        elseif data.spellRingData and (_skillIdCircle[spellID] or _skillIdRing[spellID]) then
            data.spellRingTimer, data.spellRingCircle, data.spellRingData.spellId = Now(), true, spellID
        end
    end
end

do
    local rightMarks = {
        [State.Boss2_P1_GetLine] = State.Boss2_P1_LineEnd, [State.Boss2_P3_GetLine] = State.Boss2_P3_LineEnd,
        [State.Boss2_P3_4Blade1] = State.Boss2_P3_4Blade2, [State.Boss2_P3_4Blade2] = State.Boss2_P3_4Blade3,
        [State.Boss2_P3_4Blade3] = State.Boss2_P3_4AddMark, [State.Boss2_P3_4AddMark] = State.Boss2_P3_4Blade4,
        [State.Boss2_P3_4Blade4] = State.Boss2_P3_4BladeEnd, [State.Boss2_P3_4BladeEnd] = State.Boss2_P3_End,
        [State.Boss2_P4_GetBuff] = State.Boss2_P4_Blade1, [State.Boss2_P4_Blade1] = State.Boss2_P4_Blade2,
        [State.Boss2_P4_Blade2] = State.Boss2_P4_Blade3, [State.Boss2_P4_Blade3] = State.Boss2_P4_Blade4,
        [State.Boss2_P4_Blade4] = State.Boss2_P4_BladeEnd,
    }
    local ringMarkers = { [332]='spellMark1', [333]='spellMark2', [652]='spellMarkAim' }
    local flameMarkers = { [644]=true, [624]=true, [645]=true, [625]=true }
    local subMarkers = { [646]=true, [647]=true, [628]=true, [629]=true }

    function G.OnMarkerAdd(entityID, markerID)
        local data = activeData()
        if not data or not finite(entityID) or entityID <= 0 then return end
        local state = data.CurrentState
        if markerID == 20 then
            data.mark20Timer, data.mark20InState = Now(), true
        elseif markerID == 22 then
            data.mark22Timer, data.mark22 = Now(), true
        elseif markerID == 136 or markerID == 137 then
            if not data.lastRightMarkTime or TimeSince(data.lastRightMarkTime) > 700 then
                data.lastRightMarkTime = Now()
                if rightMarks[state] then changeState(rightMarks[state]) end
            end
        elseif markerID == 499 then
            data.mark499Timer, data.mark499 = Now(), true
            if data.spellRingData and state <= State.Boss2_P2_Start then changeState(State.Boss2_P2_Start) end
        elseif data.spellRingData and ringMarkers[markerID] then
            data.spellRingData[ringMarkers[markerID]] = { id = entityID }
        elseif data.B3P2FireDance and flameMarkers[markerID] then
            if state <= State.Boss3_P2_Turn4 then
                table.insert(data.B3P2FireDance.marks, markerID)
                data.B3P2FireDance.PhaseTimer = Now()
            elseif state > State.Boss3_P4_Start then
                table.insert(data.B3P4FineStoneMarks, markerID)
            end
        elseif data.B3P1Sub and subMarkers[markerID] and state < State.Boss3_P2_Start then
            data.B3P1Sub.marks[entityID] = markerID
        end
    end
end

do
    local function tryPillarLink(data)
        local player = getPlayer()
        local playerId = player and player.id
        local party = MuAiGuide.Party
        local own = MuAiGuide.SelfPos
        if not finite(playerId) or playerId <= 0 or not party or not own or not MuAiGuide.IndexOf then return end
        local ownIndex = MuAiGuide.IndexOf(_order, own)
        if ownIndex <= 0 then return end
        local high, low = TensorCore.hasBuff(playerId, 4844), TensorCore.hasBuff(playerId, 4845)
        if not high and not low then return end
        for job, member in pairs(party) do
            local id = member.id
            if finite(id) and id > 0 and id ~= playerId then
                local otherIndex = MuAiGuide.IndexOf(_order, job)
                local buff = (high and TensorCore.hasBuff(id, 4844) and 4844)
                        or (low and TensorCore.hasBuff(id, 4845) and 4845)
                if buff and otherIndex > 0 then
                    data.B3P3FireLink.isHigh, data.B3P3FireLink.buff = ownIndex < otherIndex, buff
                    return true
                end
            end
        end
    end

    local aoeHandlers = {}
    register(aoeHandlers, function(d, aoe)
        if d.fireDance and d.CurrentState < State.Boss3_P2_Start and finite(aoe.heading) then d.fireDance.aoeHeading = aoe.heading end
    end, {45434,45435,45436,45437,45444,45445})
    register(aoeHandlers, function(d, aoe)
        if not d.B3P2Phantom or not finite(aoe.heading) then return end
        if d.CurrentState < State.Boss3_P3_Start then d.B3P2Phantom.aoeInfo = aoe
        elseif d.CurrentState >= State.Boss3_P4_Start and finite(aoe.entityID) then d.B3P4BladeAoes[aoe.entityID] = aoe end
    end, {45438,45439,45449,45450,45451,45452,45584})
    register(aoeHandlers, function(d, aoe)
        if d.B3P2FireDance and d.CurrentState < State.Boss3_P3_Start and finite(aoe.heading) then d.B3P2FireDance.aoeInfo = aoe end
    end, {45467,45468})
    register(aoeHandlers, function(d, aoe)
        if d.B3P1Sub and d.CurrentState < State.Boss3_P2_Start and finite(aoe.entityID) and finite(aoe.heading) then
            d.B3P1Sub.AOEs[aoe.entityID] = aoe
        end
    end, {45478,45479})
    -- 本地 Action 表的 45486 至 45488 都叫焰光。保留已有 45488 的采集范围。
    aoeHandlers[45488] = function(d, aoe, cfg)
        if not d.B3P3Fire or d.CurrentState >= State.Boss3_P3_End or not finite(aoe.x) or not finite(aoe.z) then return end
        if cfg.MerchantDraw and finite(aoe.y) and finite(aoe.aoeLength) and ensureDrawers() then
            _redDrawer:addTimedCircle(5700, aoe.x, aoe.y, aoe.z, aoe.aoeLength)
        end
        local fires = d.B3P3Fire
        if #fires < 4 then
            fires[#fires + 1] = aoe
            if #fires == 4 then
                if d.CurrentState < State.Boss3_P3_GetFirstFire then
                    changeState(State.Boss3_P3_GetFirstFire)
                else
                    -- 火柱先到时只补齐几何，保留已经推进的阶段。
                    prepareFirstFire(d)
                end
            end
        end
    end
    register(aoeHandlers, function(d, aoe)
        if not d.B3P3Pillar or d.CurrentState >= State.Boss3_P3_End or not finite(aoe.x) or not finite(aoe.z) then return end
        if #d.B3P3Pillar < 8 then table.insert(d.B3P3Pillar, aoe) end
        if not d.B3P3FireLink.buff and tryPillarLink(d) and d.CurrentState < State.Boss3_P3_FirstPillar then
            changeState(State.Boss3_P3_FirstPillar)
        end
        if #d.B3P3Pillar == 8 then advance(State.Boss3_P3_GetPillar, State.Boss3_P3_GetPillar, d) end
    end, {45526,45527,40750,40751,40735,40736,40737})
    aoeHandlers[45532] = function(d, aoe)
        if not d.B3P4Tower1 or d.CurrentState >= State.Boss3_P4_Tower2 or not finite(aoe.x) or not finite(aoe.z) then return end
        local wave = #d.B3P4Tower1 < 4 and d.B3P4Tower1 or d.B3P4Tower2
        if wave and #wave < 4 then wave[#wave + 1] = aoe end
    end
    register(aoeHandlers, function(d, aoe)
        if not d.aoeGroudWater or not finite(aoe.x) or not finite(aoe.y) or not finite(aoe.z) then return end
        local water = d.aoeGroudWater
        if water.Timer == 0 then water.Timer = Now() end
        advance(State.Boss1_P2_GroudWater, State.Boss1_P2_GroudWater, d)
        table.insert(water.aoe, aoe)
    end, {45788,45789,45823,45824,45862,45863})
    aoeHandlers[45844] = function(d)
        if d.spell45845 then d.SongStartTime3 = Now(); changeState(State.Boss1_P3_Song2) end
    end
    register(aoeHandlers, function(d, aoe)
        local spell = d.spell45866
        if not spell or not finite(aoe.x) or not finite(aoe.y) or not finite(aoe.z) or not finite(aoe.heading) then return end
        if not spell.InState then spell.InState, spell.Timer = true, Now() end
        table.insert(#spell.AoeInfo1 < 2 and spell.AoeInfo1 or spell.AoeInfo2, aoe)
    end, {45865,45866})
    register(aoeHandlers, function(d) if d.B3P4Tower1 then d.Timer46574 = Now() end end, {46573,46574})
    local function timedCross(aoe, cfg, duration, heading)
        if cfg.MerchantDraw and finite(aoe.x) and finite(aoe.y) and finite(aoe.z) and finite(heading) and ensureDrawers() then
            _redDrawer:addTimedCross(duration, aoe.x, aoe.y, aoe.z, 60, 8, heading)
        end
    end
    aoeHandlers[46705] = function(d, aoe, cfg)
        if not d.spellRingData then return end
        if d.CurrentState > State.Boss2_P4_Start then
            timedCross(aoe, cfg, 5000, 0)
            timedCross(aoe, cfg, 5000, math.pi / 4)
        end
        if d.CurrentState >= State.Boss2_P4_Start then advance(State.Boss2_P4_Linked, State.Boss2_P4_Linked, d) end
    end
    register(aoeHandlers, function(_, aoe, cfg) timedCross(aoe, cfg, 3000, aoe.heading) end, {46707,46708})
    register(aoeHandlers, function(d, aoe)
        if d.B3P4Tower1 and finite(aoe.heading) then d.B3P4FineStoneDirAoe = aoe end
    end, {47031,47032})

    function G.OnAOECreate(aoeInfo)
        if not isObject(aoeInfo) then return end
        local data, cfg = activeData()
        local handle = data and aoeHandlers[aoeInfo.aoeID]
        if handle then handle(data, aoeInfo, cfg) end
    end
end

function G.OnEventObjectScriptFunc(entityID)
    local data = activeData()
    local spell = data and data.spell45849
    if not spell or not spell.InState then return end
    local entity = getFrameEntity(entityID)
    if not entity or entity.contentid ~= 2015004 then return end
    local ids = spell.FirstBallIds
    if #ids < (spell.FirstBallCount or 2) then
        for _, id in ipairs(ids) do if id == entityID then return end end
        ids[#ids + 1] = entityID
    end
    syncTreasureFirstBalls(spell, TimeSince(spell.Timer))
    advance(State.Boss1_P2_Treasure, State.Boss1_P2_Treasure, data)
end

function G.OnAddEntityVFX(vfxID)
    local data = activeData()
    if not data or type(vfxID) ~= 'number' then return end
    if data.spell45845 and vfxID >= 2741 and vfxID <= 2746 then
        local song = data.CurrentState < State.Boss1_P1_End and data.B1P1SongData or data.B1P3SongData
        table.insert(song, vfxID)
    elseif data.spellRingData and (vfxID == 2727 or vfxID == 2726) then
        data.spellRingData.spellType = vfxID == 2727 and 1 or 2
    end
end

local performancePhases = { [14291] = 'Boss1', [14323] = 'Boss2', [14274] = 'Boss3' }
local performanceStateNames = {}
for name, state in pairs(State) do performanceStateNames[state] = name end

function G.GetPerformanceStage()
    local data = activeData()
    local phase = data and performancePhases[MuAiGuide.CurRaidBoss.contentid]
    if phase then return phase, performanceStateNames[data.CurrentState], data end
end

local updateBoss = createStateDispatcher({
    [14291] = Boss_14291_Update, [14323] = Boss_14323_Update, [14274] = Boss_14274_Update,
})

function G.Update()
    if not MuAiGuide then return end
    local data, cfg = activeData()
    local common = getCommon()
    if not data or not cfg.MerchantGuide or not cfg.MerchantLockFace then
        if not releaseBoss1Face(data or getData()) and common.isFaceLocked() then common.ReleaseAll() end
    elseif not data.B1FaceOwner then
        releaseBoss1Face(data)
    end
    if data then updateBoss(MuAiGuide.CurRaidBoss.contentid) end
end

function G.OnWipe()
    if not MuAiGuide then return end
    if not releaseBoss1Face(getData()) then getCommon().ReleaseAll() end
    MuAiGuide.CurRaidBoss, MuAiGuide.GlobalGuideY = nil, nil
    initGlobalData()
end

function G.OnLeave()
    if not MuAiGuide then return end
    if not releaseBoss1Face(getData()) then getCommon().ReleaseAll() end
    MuAiGuide.Merchant, MuAiGuide.CurRaidBoss, MuAiGuide.GlobalGuideY = nil, nil, nil
end

function G.OnEnter()
    G.OnWipe()
    if MuAiGuide and MuAiGuide.Develop and MuAiGuide.Develop.Reg then MuAiGuide.Develop.Reg('Merchant') end
end

return G
