local DM = {
    MapId = 1363, NameCN = '妖星乱舞绝境战', Version = '0.0.1', ScriptName = 'Dancing_Mad',
    Center = { x = 100, y = 0, z = 100 },
}
local MG, common
local scriptsByPhase, eventErrors, drawerCache, guidePoints = {}, {}, {}, {}
local facePending, legacyEffects, releaseOnActivation = {}, nil, nil
local source = debug and debug.getinfo(1, 'S').source
local sourceDir = source and source:match('^@(.*[/\\])')

DM.StateNames = {
    'NotStart',
    'P1Start', 'P1TrueFalse1', 'P1LineKickBacked', 'P1TrueFalse2', 'P1TrueFalse1End', 'P1BeamEnd',
    'P1TowerBoom', 'P1BuffTurn1', 'P1DeathBfLine2', 'P1Line2Start', 'P1Line2_1', 'P1Line2_2',
    'P1DeathBfLine3', 'P1Line3_1', 'P1Line3_2', 'P1Turn2End', 'P1ShitBoom', 'P1TeleTrouncing',
    'P1TeleTrouncingGetBuff', 'P1ArrowPut', 'P1SleepOrConfused', 'P1Teleport', 'P1FireThunder', 'P1End',
    'P2Start', 'P2T8Start', 'P2T8InitMark', 'P2T8End', 'P2T8LastKick', 'P2TrineStart', 'P2End',
    'P3Start', 'P3ElementsStart', 'P3ElementsBuff1', 'P3ElementsBuff2', 'P3UltimaBlaster',
    'P3BlackHolePre', 'P3BlackHoleStart', 'P3BlackHoleAppear1', 'P3BlackHole1_1', 'P3BlackHole1_2',
    'P3BlackHoleAppear2', 'P3BlackHole2_1', 'P3BlackHole2_2', 'P3BlackHole2_3', 'P3BlackHoleAppear3',
    'P3BlackHole3_1', 'P3BlackHole3_2', 'P3BlackHole3_3', 'P3BlackHoleAppear4', 'P3BlackHole4_1',
    'P3BlackHole4_2', 'P3AoePut1', 'P3AoePut2', 'P3TowerEnd', 'P3End',
    'P4Start', 'P4ExDeathBuff1', 'P4ChaosBuff1', 'P4ExDeathBuff2', 'P4ChaosBuff2', 'P4ExDeathBuff3',
    'P4ExDeath3Judge', 'P4ThunderWater1', 'P4Eye1', 'P4WaterFire1', 'P4WaterFire1Put', 'P4ThunderWater2',
    'P4Eye2', 'P4WaterFire2', 'P4WaterFire2Put', 'P4End',
    'P5Start', 'P5BloodStart', 'P5Blood1End', 'P5Blood2End', 'P5Blood3End', 'P5MaddeningOrchestra',
    'P5MaddeningOrchestra1End', 'P5MaddeningOrchestra2End', 'P5UltimaRepeater2', 'P5CelestriadPre',
    'P5Celestriad', 'P5CelestriadGetData', 'P5CelestriadEnd', 'P5UltimaRepeater3', 'P5GroundFire',
    'P5MaddeningOrchestra2', 'P5MaddeningOrchestra2_1End', 'P5MaddeningOrchestra2_2End',
    'P5UltimaRepeater4', 'P5Forsaken', 'P5BeforeEnd', 'P5End',
}
DM.State = {}
local phases = {}
for index, name in ipairs(DM.StateNames) do
    DM.State[name], phases[index] = index, name:match('^(P[1-5])')
end
DM.ThunderType = { Left13 = 1, Left24 = 2, Right13 = 3, Right24 = 4 }
DM.IceType = { danger13 = 1, danger24 = 2 }

local function active()
    local cfg = MG and MG.Config and MG.Config.DmuCfg
    if cfg and cfg.Enable and MG.DancingMad then return MG.DancingMad, cfg end
end

local function finite(value)
    return type(value) == 'number' and math.abs(value) < math.huge
end

local function object(value)
    return type(value) == 'table' or type(value) == 'userdata'
end

local function position(pos)
    return object(pos) and finite(pos.x) and finite(pos.z)
end

local function realBuff(buffId, job)
    local p4 = MG.DancingMad and MG.DancingMad.P4
    local buffs = p4 and p4.Buff and p4.Buff[job or MG.SelfPos]
    if buffs then return buffs[buffId] end
end

local facePhases = { 'P1', 'P3', 'P4' }
local faceSlots = {
    P1 = { flag = 'enable', 'AutoLookAt' },
    P3 = { flag = 'enable', 'LockFace' },
    P4 = { flag = 'Locked', 'Eye1', 'Eye2' },
}

local function releaseLegacyFace(phase)
    local pull = MG.DancingMad
    local data = pull and pull[phase]
    if not data then return true end
    local slots = faceSlots[phase]
    for _, name in ipairs(slots) do
        local holder = data[name]
        if holder and holder[slots.flag] then
            local adopt = not facePending[phase]
            if not common.unlockFace(adopt, adopt) then return false end
            for _, key in ipairs(slots) do
                if data[key] and data[key][slots.flag] then data[key][slots.flag] = false end
            end
            break
        end
    end
    return true
end

local function releasePhaseFace(phase, keepPending)
    local script = scriptsByPhase[phase]
    local release = script and script.ReleaseFace
    local ok
    if release then ok = release(keepPending) ~= false
    else ok = releaseLegacyFace(phase) end
    facePending[phase] = not ok or nil
    return ok
end

local function releaseControllerFace()
    local ok = not common.isFaceLocked() or common.unlockFace()
    facePending.common = not ok or nil
end

local function releaseFace(keepPending, phase)
    local ok = true
    if phase then
        ok = releasePhaseFace(phase, keepPending)
    else
        for _, name in ipairs(facePhases) do
            if not releasePhaseFace(name, keepPending) then ok = false end
        end
    end
    if ok then releaseControllerFace() end
end

local function resetPhase(phase)
    local script = scriptsByPhase[phase]
    return script and script.ResetState and script.ResetState() or {}
end

local function dataInit()
    releaseFace()
    local pull = {
        Init = true, CurrentState = DM.State.NotStart, Casting = {}, CastingCache = {}, IceThunderTimer = 0,
        IsRealBuff = realBuff,
    }
    MG.DancingMad = pull
    for phase = 1, 5 do
        local name = 'P' .. phase
        pull[name] = resetPhase(name)
    end
    MG.LogSystemInit()
    MG.Info(DM.NameCN .. '数据初始化完毕！')
end

local function showState()
    local pull = MG.DancingMad
    if pull then MG.Debug('当前副本阶段：' .. (DM.StateNames[pull.CurrentState] or '未知')) end
end

local function forceChange(name)
    local pull = active()
    if not pull then return end
    if not pull.Init then dataInit() end
    DM.ChangeState(name)
end

local function compareState(name)
    local pull = MG and MG.DancingMad
    return DM.State[name], pull and pull.CurrentState
end

function DM.ChangeState(name)
    local state, old = compareState(name)
    if not state then
        MG.LogError('Error', '切换状态失败，状态不存在：' .. tostring(name),
                { traceback = debug and debug.traceback and debug.traceback() }, true)
        error('ChangeState 收到未知阶段')
    end
    if not MG.DancingMad then return end
    local oldPhase = phases[old]
    if faceSlots[oldPhase] and old ~= state
            and (phases[state] ~= oldPhase or state == DM.State[oldPhase .. 'End']) then
        releaseFace(false, oldPhase)
    end
    MG.DancingMad.CurrentState = state
    MG.Info(DM.NameCN .. '阶段切换：' .. (DM.StateNames[old] or tostring(old)) .. ' -> ' .. name, false, true)
end

function DM.GoNextSate()
    local pull = MG and MG.DancingMad
    local cur = pull and pull.CurrentState
    local name = DM.StateNames[cur] and DM.StateNames[cur + 1]
    if name then DM.ChangeState(name) end
end

function DM.InState(name)
    local state, cur = compareState(name)
    return state ~= nil and state == cur
end

function DM.OverState(name, include)
    local state, cur = compareState(name)
    return state ~= nil and finite(cur) and (cur > state or include == true and cur == state)
end

function DM.BeLowState(name, include)
    local state, cur = compareState(name)
    return state ~= nil and finite(cur) and (cur < state or include == true and cur == state)
end

local effectIds = { 47764, 47768, 47771, 47774, 47775, 47776, 47777 }

local function namedUpvalue(fn, name)
    if type(fn) ~= 'function' or not debug or not debug.getupvalue then return end
    local index = 1
    while true do
        local key, value = debug.getupvalue(fn, index)
        if key == nil then return end
        if key == name then return value end
        index = index + 1
    end
end

local function adoptLegacyEffects()
    local get, set = Argus and Argus.getActionAOEType, Argus and Argus.setActionAOEType
    if not legacyEffects or type(get) ~= 'function' or type(set) ~= 'function' then return end
    if not MG.DancingMadEffects then
        local binding = { set = set, originals = {}, count = 0 }
        for _, id in ipairs(effectIds) do
            local old = legacyEffects[id]
            if old then
                local slots = {}
                if old.old0 ~= nil and get(id, 0) == 0 then slots[0] = old.old0; binding.count = binding.count + 1 end
                if old.old1 ~= nil and get(id, 1) == 0 then slots[1] = old.old1; binding.count = binding.count + 1 end
                if next(slots) then binding.originals[id] = slots end
            end
        end
        if binding.count > 0 then MG.DancingMadEffects = binding end
    end
    legacyEffects = nil
end

local function restoreEffects()
    adoptLegacyEffects()
    local binding = MG.DancingMadEffects
    if not binding then return end
    for id, old in pairs(binding.originals) do
        for slot = 0, 1 do
            if old[slot] ~= nil then
                local ok, result = pcall(binding.set, id, slot, old[slot])
                if ok and result ~= false then
                    old[slot], binding.count = nil, binding.count - 1
                elseif MG.LogOnce then
                    MG.LogOnce('DmuEffect', id .. ':' .. slot, '还原副本特效失败', { skill = id, slot = slot })
                end
            end
        end
        if not next(old) then binding.originals[id] = nil end
    end
    if binding.count == 0 then MG.DancingMadEffects = nil end
end

local function applyEffectBinder(enabled)
    if not enabled then restoreEffects(); return end
    adoptLegacyEffects()
    -- 同图热换会保留 MG，特效原值随它一起保留。
    local binding = MG.DancingMadEffects
    if binding and binding.count == #effectIds * 2 then return end
    local get, set = Argus and Argus.getActionAOEType, Argus and Argus.setActionAOEType
    if type(get) ~= 'function' or type(set) ~= 'function' then return end
    if not binding then
        binding = { set = set, originals = {}, count = 0 }
        MG.DancingMadEffects = binding
    end
    for _, id in ipairs(effectIds) do
        local old = binding.originals[id] or {}
        binding.originals[id] = old
        for slot = 0, 1 do
            if old[slot] == nil then
                local original = get(id, slot)
                if original ~= nil then
                    old[slot], binding.count = original, binding.count + 1
                    if set(id, slot, 0) == false then old[slot], binding.count = nil, binding.count - 1 end
                end
            end
        end
    end
end

local colors = {
    redDrawer = { 1, 0, 0 }, orangeDrawer = { 1, 0.5, 0 }, yellowDrawer = { 1, 1, 0 },
    blueDrawer = { 0, 0, 1 }, greenDrawer = { 0, 1, 0 }, purpleDrawer = { 1, 0, 1 },
    cyanDrawer = { 0, 1, 1 }, litBlue = { 0, 0.5, 1 },
    commonPurple = { 1, 0, 1 }, commonYellow = { 1, 1, 0 },
}
local drawerFlags, drawerFactory, drawerCreate, drawerGetter

local function defineColors()
    local shape = Argus2 and Argus2.ShapeDrawer
    local factory = shape and shape.new
    local hasHost = type(factory) == 'function' and GUI and type(GUI.ColorConvertFloat4ToU32) == 'function'
    local getter, create = MG.GetFrameDrawer, MG.CreateDrawer
    if not hasHost and (getter or not create) then DM.drawersReady = false; return false end
    local main = MG.Config and MG.Config.Main
    local flags = main and main.DrawerType
    if not DM.drawersReady or flags ~= drawerFlags or factory ~= drawerFactory
            or create ~= drawerCreate or getter ~= drawerGetter then
        drawerFlags, drawerFactory, drawerCreate, drawerGetter = flags, factory, create, getter
        local ready = true
        for key, color in pairs(colors) do
            local drawer = common.getFrameDrawer(drawerCache, key, color[1], color[2], color[3], 0.3, 2)
            DM[key], ready = drawer, ready and drawer ~= nil
        end
        DM.drawersReady = ready
    end
    return DM.drawersReady
end

local commonIds = { [47774] = 'IceType', [47768] = 'IceType', [47775] = 'ThunderType', [47777] = 'ThunderType' }

function DM.CalcThunderType(aoe)
    if not object(aoe) or not finite(aoe.heading) or not finite(aoe.x) then return end
    local h = MG.SetHeading2Pi(aoe.heading)
    local x = aoe.x
    if MG.IsSameDirection(h, math.pi * 7 / 4) then
        if x > 100 and x < 107 then return DM.ThunderType.Right13 end
        if x > 107 and x < 114 then return DM.ThunderType.Right24 end
    elseif MG.IsSameDirection(h, math.pi / 4) then
        if x > 93 and x < 100 then return DM.ThunderType.Left13 end
        if x > 86 and x < 93 then return DM.ThunderType.Left24 end
    end
end

function DM.CalcIceType(aoe)
    if not object(aoe) or not finite(aoe.heading) then return end
    local h, diag = MG.SetHeading2Pi(aoe.heading), math.pi / 4
    if MG.IsSameDirection(h, diag) or MG.IsSameDirection(h, 5 * diag) then return DM.IceType.danger24 end
    if MG.IsSameDirection(h, 3 * diag) or MG.IsSameDirection(h, 7 * diag) then return DM.IceType.danger13 end
end

-- 每项依次为近点、远点、中点的 x/z，最后一项表示同向。
local mix = {
    { { 104,101.6568, 98.3432,96, 101,100.4,true }, { 104,96, 90,110, 101,99,false } },
    { { 101.6568,104, 96,98.3432, 101,100.4,true }, { 96,104, 110,90, 99,101,false } },
    { { 96,96, 110,110, 99,99,false }, { 96,101.6568, 101.6568,96, 99,100.4,true } },
    { { 104,104, 90,90, 101,101,false }, { 98.3432,104, 104,98.3432, 99.6,101,true } },
}
local function point(x, z)
    return { x = x, y = 0, z = z }
end

function DM.CalcMixPoint(thunder, ice)
    local row = mix[thunder] and mix[thunder][ice]
    if row then return point(row[1], row[2]), point(row[3], row[4]), point(row[5], row[6]), row[7] end
end

local function arrived(pull, aoe)
    if finite(aoe.startTime) then return aoe.startTime end
    local times = pull.CastingArrival
    if not times then
        times = setmetatable({}, { __mode = 'k' })
        pull.CastingArrival = times
    end
    if times[aoe] == nil then times[aoe] = Now() end
    return times[aoe]
end

local function resetIceThunder(pull)
    local cache = pull.CastingCache
    if cache and not next(cache) and (pull.IceType or pull.ThunderType or pull.IceThunderTimer ~= 0) then
        pull.IceType, pull.ThunderType, pull.IceThunderTimer = nil, nil, 0
    end
end

local function cleanCasts(pull, entries, entityID)
    if not entries or not next(entries) then return end
    if entityID then
        local aoe = entries[entityID]
        if object(aoe) and finite(aoe.duration) and aoe.duration >= 0
                and TimeSince(arrived(pull, aoe)) > aoe.duration * 1000 - 200 then entries[entityID] = nil end
        return
    end
    for id, aoe in pairs(entries) do
        if not object(aoe) then
            entries[id] = nil
        else
            local limit = finite(aoe.duration) and aoe.duration >= 0 and aoe.duration * 1000 + 1500 or 12000
            if TimeSince(arrived(pull, aoe)) >= limit then entries[id] = nil end
        end
    end
end

local function recordCast(pull, aoe)
    if not object(aoe) or not finite(aoe.entityID) or aoe.entityID <= 0 then return end
    local field = commonIds[aoe.aoeID]
    if not field or not pull.Casting or not pull.CastingCache then return end
    arrived(pull, aoe)
    local id, cache = aoe.entityID, pull.CastingCache
    pull.Casting[id] = aoe
    if not next(cache) or not finite(pull.IceThunderTimer) then pull.IceThunderTimer = Now()
    elseif TimeSince(pull.IceThunderTimer) >= 1000 then return end
    cache[id] = aoe
    if not pull[field] then
        local calc = field == 'IceType' and DM.CalcIceType or DM.CalcThunderType
        pull[field] = calc(aoe)
    end
end

local function commonPhase(pull, cfg)
    local state = pull.CurrentState
    if state == nil then return end
    if phases[state] == 'P1' and state < DM.State.P1End then return cfg.P1 end
    if phases[state] == 'P4' and state < DM.State.P4End then return cfg.P4 end
end

function DM.CommonDraw()
    local pull, cfg = active()
    local phase = pull and commonPhase(pull, cfg)
    if not phase or not phase.draw or not pull.Casting or not next(pull.Casting) or not defineColors() then return end
    local bind = cfg.BindEffect
    local drawer, y = bind and DM.commonPurple or DM.commonYellow, bind and MG.drawerY or 0
    if not finite(y) then return end
    for _, aoe in pairs(pull.Casting) do
        if position(aoe) and finite(aoe.heading) then
            local x, z, h = aoe.x, aoe.z, aoe.heading
            if aoe.aoeCastType == 13 then
                if bind then drawer:addCone(x, y, z, 30, math.pi / 2, h)
                else drawer:addCone(x, y, z, 30, math.pi / 2, h, true) end
            elseif aoe.aoeCastType == 12 then
                if bind then drawer:addRect(x, y, z, 40, 10, h)
                else drawer:addRect(x, y, z, 40, 10, h, true) end
            end
        end
    end
end

function DM.CommonGuide()
    local pull, cfg = active()
    local phase = pull and commonPhase(pull, cfg)
    if not phase or not phase.guide or DM.notGuideState[DM.StateNames[pull.CurrentState]]
            or not pull.CastingCache or not next(pull.CastingCache) then return end
    local player = MG.GetPlayer and MG.GetPlayer()
    if not object(player) or not position(player.pos) then return end
    local thunder, ice = pull.ThunderType, pull.IceType
    if not thunder or not ice then return end
    local points = guidePoints[thunder]
    if not points then points = {}; guidePoints[thunder] = points end
    local pair = points[ice]
    if not pair then
        local near, far, _, same = DM.CalcMixPoint(thunder, ice)
        if not near or not far then return end
        pair = { near = near, far = far, same = same }
        points[ice] = pair
    end
    local guide = pair.far
    if not pair.same and (MG.IsTank(player.job) or MG.IsMelee(player.job))
            or TensorCore.getDistance2d(pair.near, player.pos) < TensorCore.getDistance2d(pair.far, player.pos) then
        guide = pair.near
    end
    if position(guide) then MG.FrameDirect(guide.x, guide.z) end
end

function DM.ClearMarks()
    for i = 1, 8 do SendTextCommand('/mk clear <' .. i .. '>') end
    MG.Debug('执行清除标记。')
end

local function logEventError(phase, event, key, err)
    local message = tostring(err)
    local saved = eventErrors[key]
    if not saved or saved.message ~= message then saved = { message = message, suppressed = 0 }; eventErrors[key] = saved end
    if not saved.logged or TimeSince(saved.logged) >= 10000 then
        MG.LogError('Error', phase .. '执行' .. event .. '失败', { err = message, suppressed = saved.suppressed }, true)
        saved.logged, saved.suppressed = Now(), 0
    else
        saved.suppressed = saved.suppressed + 1
    end
end

local function forward(event, pull, cfg, ...)
    if pull.Init and pull.IsRealBuff ~= realBuff then pull.IsRealBuff = realBuff end
    local phase = phases[pull.CurrentState]
    local script, options = scriptsByPhase[phase], cfg[phase]
    local handler = script and script[event]
    if not options or not options.enable or not handler then return end
    DM.drawersReady = options.draw and defineColors() or false
    local key = phase .. ':' .. event
    local ok, err = pcall(handler, ...)
    if ok then eventErrors[key] = nil else logEventError(phase, event, key, err) end
end

for _, event in ipairs({
    'OnMarkerAdd', 'OnAuraChange', 'OnEventObjectScriptFunc', 'OnMapEffect', 'OnAddEntityVFX',
    'OnAddGroundEffect', 'OnTetherChange', 'OnEntityAdd', 'OnVisibilityChange', 'OnAnimationChange',
}) do
    DM[event] = function(...)
        local pull, cfg = active()
        if pull then forward(event, pull, cfg, ...) end
    end
end

local nextPhase = { [49740] = 'P2Start', [49890] = 'P3Start', [49891] = 'P3Start', [49884] = 'P4Start', [47936] = 'P5Start' }
local markTips = { '关闭，需要有人开狗！', '随机标记自己！', '标记全队！', '优先级标记自身！' }

function DM.OnEntityChannel(entityID, spellID, ...)
    local pull, cfg = active()
    if not pull then return end
    local state = nextPhase[spellID]
    if spellID == 50179 and finite(TensorReactions_CurrentCombatTimer) and TensorReactions_CurrentCombatTimer < 30 then
        dataInit()
        DM.ChangeState('P1Start')
        pull = MG.DancingMad
    elseif state and DM.BeLowState(state) then
        DM.ChangeState(state)
        local p3 = cfg.P3
        local tip = state == 'P3Start' and p3 and p3.markHit and markTips[p3.markType]
        if tip then
            local msg = 'P3二运标记类型为：' .. tip
            MG.Info(msg)
            TensorCore.addAlertText(0, msg, 1, 2, true)
            TensorCore.showRaidWarning(msg, 0, 4)
        end
    end
    forward('OnEntityChannel', pull, cfg, entityID, spellID, ...)
end

function DM.OnAOECreate(aoe)
    local pull, cfg = active()
    if not pull or not object(aoe) then return end
    forward('OnAOECreate', pull, cfg, aoe)
    recordCast(pull, aoe)
end

function DM.OnEntityCast(entityID, ...)
    local pull, cfg = active()
    if not pull then return end
    forward('OnEntityCast', pull, cfg, entityID, ...)
    if not finite(entityID) then return end
    cleanCasts(pull, pull.Casting, entityID)
    cleanCasts(pull, pull.CastingCache, entityID)
    resetIceThunder(pull)
end

function DM.GetPerformanceStage()
    local pull = active()
    local phase = pull and phases[pull.CurrentState]
    if phase then return phase, DM.StateNames[pull.CurrentState], pull end
end

function DM.Update(p1Timing)
    local pull, cfg = active()
    if not pull then
        if MG then releaseFace(true); restoreEffects() end
        releaseOnActivation = nil
        return
    end
    local develop = MG.Develop
    if develop and develop.DateTable == 'DancingMad' and develop.ForceChange ~= forceChange then
        develop.LogState, develop.ForceChange = showState, forceChange
    end
    applyEffectBinder(cfg.BindEffect)
    cleanCasts(pull, pull.Casting)
    cleanCasts(pull, pull.CastingCache)
    resetIceThunder(pull)
    local phase = phases[pull.CurrentState]
    if releaseOnActivation then
        releaseOnActivation = nil
        releaseFace(true)
    else
        if facePending.common then releaseControllerFace() end
        for _, name in ipairs(facePhases) do
            local options = cfg[name]
            local stopped = name == phase and (not options or not options.enable or pull.CurrentState == DM.State[name .. 'End'])
            if stopped or facePending[name] then releaseFace(false, name) end
        end
    end
    local beforeSub = p1Timing and PerfClock()
    if p1Timing then forward('Update', pull, cfg, p1Timing) else forward('Update', pull, cfg) end
    local beforeDraw = p1Timing and PerfClock()
    DM.CommonDraw()
    local beforeGuide = p1Timing and PerfClock()
    DM.CommonGuide()
    if p1Timing then
        p1Timing.commonGuideMs = PerfClock() - beforeGuide
        p1Timing.commonDrawMs, p1Timing.subMs = beforeGuide - beforeDraw, beforeDraw - beforeSub
    end
end

function DM.Init(M)
    MG, scriptsByPhase, eventErrors, guidePoints, drawerCache = M, {}, {}, {}, {}
    DM.SubScripts, DM.drawersReady, facePending = {}, nil, {}
    -- 仅接管旧版仍屏蔽的技能。候选脚本验证期间只读取原快照。
    local previous = M.CurRaidScript or (MuAiGuide and MuAiGuide ~= M and MuAiGuide.CurRaidScript)
    releaseOnActivation = previous and previous.MapId == DM.MapId and M.DancingMad ~= nil
    local binder = previous and previous.MapId == DM.MapId and not previous.OnLeave
            and namedUpvalue(previous.Update, 'applyEffectBinder')
    legacyEffects = namedUpvalue(binder, 'effectSwitch') == true and namedUpvalue(binder, 'closeList') or nil
    common = M.RaidCommon
    if not common then
        local path = sourceDir and sourceDir .. '../MuAiGuideSubs/RaidCommon.lua'
                or MuAiGuideRoot .. 'MuAiGuideSubs\\RaidCommon.lua'
        common = assert(loadfile(path))().new(M)
    end
    DM.RaidCommon = common
    DM.notGuideState = common.newSet({ 'P1BuffTurn1', 'P4WaterFire2', 'P4WaterFire2Put' })
    local folder = MuAiGuideRoot .. 'RaidScripts\\Dancing_Mad_Subs'
    local files = FolderList(folder)
    if type(files) ~= 'table' then
        M.LogError('RaidLoader', '读取绝妖星子脚本目录失败', { path = folder })
        return
    end
    for _, name in pairs(files) do
        if type(name) == 'string' and name:match('^Dmu_P[1-5]%.lua$') then
            local script = FileLoad(folder .. '\\' .. name)
            if type(script) == 'table' and type(script.Init) == 'function' then
                script.Init(DM, M)
                DM.SubScripts[#DM.SubScripts + 1] = script
                scriptsByPhase[script.StateName] = script
            else
                M.LogError('RaidLoader', '加载绝妖星子脚本失败', { file = name })
            end
        end
    end
end

local function resetLifecycle()
    releaseFace()
    releaseOnActivation = nil
    eventErrors = {}
    MG.DancingMad = { CurrentState = DM.State.NotStart }
end

function DM.OnEnter()
    resetLifecycle()
    MG.Develop.Reg('DancingMad')
    MG.Develop.LogState, MG.Develop.ForceChange = showState, forceChange
    MG.Log('State', '副本开始：' .. DM.NameCN)
end

function DM.OnWipe()
    resetLifecycle()
    MG.Log('State', '灭团重置：' .. DM.NameCN)
end

function DM.OnLeave()
    releaseFace()
    releaseOnActivation = nil
    restoreEffects()
    MG.DancingMad = nil
    local develop = MG.Develop
    if develop and develop.ForceChange == forceChange then develop.LogState, develop.ForceChange = nil, nil end
    eventErrors, guidePoints, drawerCache = {}, {}, {}
    for key in pairs(colors) do DM[key] = nil end
    DM.drawersReady = nil
end

return DM
