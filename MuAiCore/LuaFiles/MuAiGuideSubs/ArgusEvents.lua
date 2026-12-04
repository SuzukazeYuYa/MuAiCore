local ArgusEvents = {}
--[[
===========================
    Argus事件模块
===========================
]]

-- Lua 热重载只替换 handler。Argus 的注册函数换了，才向宿主重新注册。
local bridge = rawget(_G, 'MuAiCoreArgusEventBridge')
if type(bridge) ~= 'table' then
    bridge = { registered = {} }
    rawset(_G, 'MuAiCoreArgusEventBridge', bridge)
elseif type(bridge.registered) ~= 'table' then
    bridge.registered = {}
end

local registrations = {
    { 'OnEntityChannel', 'registerOnEntityChannel' },
    { 'OnEntityCast', 'registerOnEntityCast' },
    { 'OnMarkerAdd', 'registerOnMarkerAdd' },
    { 'OnAOECreate', 'registerOnAOECreateFunc' },
    { 'OnAuraChange', 'registerOnAuraChangeFunc' },
    { 'OnEventObjectScriptFunc', 'registerOnEventObjectScriptFunc' },
    { 'OnMapEffect', 'registerOnMapEffect' },
    { 'OnAddEntityVFX', 'registerOnAddEntityVFXFunc' },
    { 'OnAddGroundEffect', 'registerOnAddGroundEffectFunc' },
    { 'OnTetherChange', 'registerOnTetherChange' },
    { 'OnEntityAdd', 'registerOnEntityAddFunc' },
    { 'OnVisibilityChange', 'registerOnVisibilityChangeFunc' },
    { 'OnAnimationChange', 'registerOnAnimationChangeFunc' },
}

local function raidCallback(M, eventName)
    local script = M.CurRaidScript
    local callback = script ~= nil and script[eventName] or nil
    if type(callback) == 'function' then
        return callback
    end
end

local function raidCallbackResult(M, eventName, ok, ...)
    if ok then return ... end
    if type(M.Diagnostic) == 'function' then
        M.Diagnostic('ERROR', 'ArgusEvents', '副本事件处理失败',
                { event = eventName, error = tostring((...)) }, eventName)
    end
end

local function callRaidScript(M, eventName, ...)
    local callback = raidCallback(M, eventName)
    if callback ~= nil then
        return raidCallbackResult(M, eventName, pcall(callback, ...))
    end
end

local function createDispatcher(eventName)
    return function(...)
        local guide = rawget(_G, 'MuAiGuide')
        local handlers = type(guide) == 'table' and guide.ArgusEventHandlers or nil
        local handler = type(handlers) == 'table' and handlers[eventName] or nil
        if type(handler) == 'function' then
            return handler(...)
        end
    end
end

-- Argus.registerOnEntityCast 当前同时存在三值 table 与八值 payload。
-- 统一为 MuAiCore 既有的 entityID, spellID, castPos，不改变副本脚本签名。
local function normalizeEntityCast(entityID, spellID, castPosOrX, ...)
    if type(castPosOrX) == 'table' then
        return entityID, spellID, castPosOrX
    end

    local castPosY, castPosZ, heading, mainTargetID, targets = ...
    if castPosOrX == nil
            and castPosY == nil
            and castPosZ == nil
            and heading == nil
            and mainTargetID == nil
            and targets == nil
    then
        return entityID, spellID, nil
    end
    return entityID, spellID, {
        x = castPosOrX,
        y = castPosY,
        z = castPosZ,
        heading = heading,
        mainTargetID = mainTargetID,
        targets = targets,
    }
end

---@param M MuAiGuide
ArgusEvents.init = function(M)
    local handlers = {}
    M.ArgusEventHandlers = handlers

    --- 开始读条事件
    handlers.OnEntityChannel = function(entityID, spellID, targetID, channelTimeMax)
        callRaidScript(M, 'OnEntityChannel', entityID, spellID, targetID, channelTimeMax)
        local showSkillId = M.Develop.ShowSkillId and AnyoneCore ~= nil
        if showSkillId or M.Develop.PrintChannelInfo then
            local entity = TensorCore.mGetEntity(entityID)
            if entity == nil or entity.charType == 4 or entity.charType == 2 then
                return
            end
            if showSkillId then
                AnyoneCore.addTimedWorldTextOnEnt(
                        M.Develop.ShowTime * 1000,
                        'Spell:' .. tostring(spellID),
                        entityID,
                        GUI:ColorConvertFloat4ToU32(1, 1, 1, 1),
                        true,
                        1,
                        4
                )
            end
            if M.Develop.PrintChannelInfo then
                M.InfoNoLog('[' .. M.InfoTime()
                        .. ']开始读条，实体名称：' .. tostring(entity.name)
                        .. ', 技能ID：' .. tostring(spellID) .. '，判定时间：' .. tostring(channelTimeMax))
            end
        end
    end

    --- 读条结束事件
    handlers.OnEntityCast = function(entityID, spellID, ...)
        local callback = raidCallback(M, 'OnEntityCast')
        if callback ~= nil then
            raidCallbackResult(M, 'OnEntityCast', pcall(callback, normalizeEntityCast(entityID, spellID, ...)))
        end
        if M.Develop.PrintCastInfo then
            local entity = TensorCore.mGetEntity(entityID)
            if entity == nil or entity.charType == 4 or entity.charType == 2 then
                return
            end
            M.InfoNoLog('[' .. M.InfoTime()
                    .. ']OnEntityCast，实体名称：' .. tostring(entity.name) .. ',SpellID：' .. tostring(spellID))
        end
    end

    --- 添加标记事件
    handlers.OnMarkerAdd = function(entityID, markerID)
        callRaidScript(M, 'OnMarkerAdd', entityID, markerID)
        local showMarkId = M.Develop.ShowMarkId and AnyoneCore ~= nil
        if not showMarkId and not M.Develop.PrintMarkId then
            return
        end
        local entity = TensorCore.mGetEntity(entityID)
        if entity == nil then
            return
        end
        if showMarkId then
            AnyoneCore.addTimedWorldTextOnEnt(
                    M.Develop.ShowTime * 1000,
                    'Mark:' .. tostring(markerID),
                    entityID,
                    GUI:ColorConvertFloat4ToU32(1, 1, 1, 1),
                    true,
                    1,
                    2
            )
        end
        if M.Develop.PrintMarkId then
            M.InfoNoLog('[' .. M.InfoTime()
                    .. ']添加标记，实体名称：' .. tostring(entity.name) .. ', 标记ID：' .. tostring(markerID) .. '。')
        end
    end

    --- 注册 AOE 生成事件
    ---@param aoeInfo DirectionalAOE
    handlers.OnAOECreate = function(aoeInfo)
        callRaidScript(M, 'OnAOECreate', aoeInfo)
        if M.Develop.CacheAoeInfo then
            if M.Develop.AoeInfo[aoeInfo.aoeID] == nil then
                M.Develop.AoeInfo[aoeInfo.aoeID] = {}
            end
            table.insert(M.Develop.AoeInfo[aoeInfo.aoeID], aoeInfo)
        end
        if M.Develop.PrintAoeInfo then
            if aoeInfo.entityID then
                local entity = TensorCore.mGetEntity(aoeInfo.entityID)
                if entity ~= nil and entity.type == 1 then
                    return
                end
            end
            M.InfoNoLog('[' .. M.InfoTime()
                    .. ']AOE生成，名称：' .. tostring(aoeInfo.aoeName)
                    .. ', ID：' .. tostring(aoeInfo.aoeID)
                    .. '，类型：' .. tostring(aoeInfo.aoeCastType)
                    .. '，朝向：' .. tostring(aoeInfo.heading)
            )
        end
    end

    --- 注册场景物件脚本事件
    handlers.OnEventObjectScriptFunc = function(entityID, a1, a2, a3)
        callRaidScript(M, 'OnEventObjectScriptFunc', entityID, a1, a2, a3)
        if M.Develop.EventObjectScript then
            M.Info('[' .. M.InfoTime() .. ']OnEventObjectScriptFunc: |'
                    .. tostring(entityID) .. '| ' .. tostring(a1) .. '|' .. tostring(a2) .. '|' .. tostring(a3) .. '|。')
        end
    end

    --- 注册地图效果事件
    handlers.OnMapEffect = function(a1, a2, a3)
        callRaidScript(M, 'OnMapEffect', a1, a2, a3)
        if M.Develop.PrintMapEffect then
            M.Info('[' .. M.InfoTime() .. ']OnMapEffect: |'
                    .. tostring(a1) .. '|' .. tostring(a2) .. '|' .. tostring(a3) .. '|。')
        end
    end

    --- 注册实体 VFX 事件
    handlers.OnAddEntityVFX = function(vfxID, vfxName, primaryEntityID, secondaryEntityID, time, a5, a6)
        callRaidScript(M, 'OnAddEntityVFX', vfxID, vfxName, primaryEntityID, secondaryEntityID, time, a5, a6)
        if M.Develop.PrintVFXInfo then
            local entity = TensorCore.mGetEntity(primaryEntityID)
            if entity == nil then
                return
            end
            if M.Develop.VFXFilter then
                if vfxID > M.Develop.VFXFilterMax or vfxID < M.Develop.VFXFilterMin then
                    return
                end
                if entity.type == 1 and M.Develop.VFXFilterNoPlayer then
                    return
                end
            end
            M.Info('[' .. M.InfoTime() .. ']' .. tostring(entity.name)
                    .. 'AddVFX，vfxID：' .. tostring(vfxID)
                    .. '，vfxName：' .. tostring(vfxName)
                    .. '，Other：|' .. tostring(primaryEntityID)
                    .. '|' .. tostring(secondaryEntityID)
                    .. '|' .. tostring(time)
                    .. '|' .. tostring(a5)
                    .. '|' .. tostring(a6) .. '|'
            )
        end
    end

    -- 原样转发参数，包括 OnAddGroundEffect 的 19 个参数。
    for _, eventName in ipairs({ 'OnAuraChange', 'OnAddGroundEffect', 'OnTetherChange',
            'OnEntityAdd', 'OnVisibilityChange', 'OnAnimationChange' }) do
        handlers[eventName] = function(...)
            return callRaidScript(M, eventName, ...)
        end
    end

    local registerComplete = false
    -- Argus 可能晚于本模块就绪，也可能在同一张表里换掉注册函数。
    M.CheckArgusRegister = function()
        local argus = Argus
        if argus == nil then return end
        local allRegistered = true
        for _, registration in ipairs(registrations) do
            local eventName = registration[1]
            local registerFunction = argus[registration[2]]
            local registered = bridge.registered[eventName]
            if type(registerFunction) ~= 'function' then
                allRegistered = false
            elseif registered == true then
                -- 旧 Lua 实例已注册；从当前宿主引用开始跟踪变化。
                bridge.registered[eventName] = registerFunction
            elseif registered ~= registerFunction then
                local ok, err = pcall(registerFunction, createDispatcher(eventName))
                if ok then
                    bridge.registered[eventName] = registerFunction
                else
                    allRegistered = false
                    M.LogOnce('ArgusEvents', 'register_' .. eventName,
                            'Argus事件注册失败', { event = eventName, err = tostring(err) }, true)
                end
            end
        end
        if allRegistered and not registerComplete then
            M.Debug('ArgusEvents:所有Argus事件函数注册完成')
        end
        registerComplete = allRegistered
    end
end

ArgusEvents.normalizeEntityCast = normalizeEntityCast

return ArgusEvents
