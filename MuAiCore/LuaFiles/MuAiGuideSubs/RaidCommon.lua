local RaidCommon = {}

local function finite(value)
    return type(value) == 'number' and math.abs(value) < math.huge
end

local function validID(value)
    return finite(value) and value > 0 and value % 1 == 0
end

local function isObject(value)
    local kind = type(value)
    return kind == 'table' or kind == 'userdata'
end

local function matches(entity, entry, opts)
    if entity.alive ~= true then return false end
    local content = entity.contentid
    if entry.contentID ~= nil then
        if content ~= entry.contentID then return false end
    elseif not validID(content) or not opts.allowedContentIDs[content] then
        return false
    end
    if entry.modelID ~= nil then
        local model = entity.modelid
        if opts.getModelID then model = opts.getModelID(entity) end
        if model ~= entry.modelID then return false end
    end
    local pos = entity.pos
    return isObject(pos) and finite(pos.x) and finite(pos.z)
            and (finite(pos.y) or opts.allowMissingY and pos.y == nil)
            and (not opts.validPosition or opts.validPosition(pos))
end

local function hostTime()
    if type(Now) == 'function' then return Now() end
end

--- 时间单位为毫秒。一次 resolve 只扫描一次，结果按 runtime Entity ID 返回。
function RaidCommon.createPendingEntityResolver(opts)
    opts = opts or {}
    local now = opts.now or hostTime
    local timeout = opts.timeoutMs or 1000
    assert(finite(timeout) and timeout > 0, '实体解析超时须为正数')
    local allowed = opts.allowedContentIDs
    assert(allowed == nil or (type(allowed) == 'table' and type(opts.filter) == 'string' and opts.filter ~= ''),
        '事件不带 ContentID 时须提供明确的候选集合和过滤条件')
    local pending, resolver = {}, {}
    local lastTime

    local function readTime()
        local time = now()
        if not finite(time) then pending = {}; lastTime = nil; return end
        -- 宿主计时回绕时，丢弃旧窗口，避免跨轮误认实体。
        if lastTime and time < lastTime then pending = {} end
        lastTime = time
        return time
    end

    function resolver.register(entityID, contentID, deadline, modelID)
        if modelID == nil then modelID = opts.modelID end
        if not validID(entityID) or (not validID(contentID) and not (contentID == nil and allowed))
                or (modelID ~= nil and not validID(modelID)) then return false end
        local time = readTime()
        if time == nil then return false end
        if deadline == nil then deadline = time + timeout end
        if not finite(deadline) or deadline <= time then return false end
        local entry = pending[entityID]
        -- 同一个早到事件重复上报时，不延长已有采集窗口。
        if not entry or entry.deadline <= time or entry.contentID ~= contentID or entry.modelID ~= modelID then
            pending[entityID] = { contentID = contentID, modelID = modelID, deadline = deadline }
        end
        return true
    end

    function resolver.clear()
        pending, lastTime = {}, nil
    end

    local function expire(time)
        for id, entry in pairs(pending) do
            if time >= entry.deadline then pending[id] = nil end
        end
    end

    -- 同一帧已经用相同条件扫过时，直接复用这份结果。
    function resolver.resolve(candidates)
        if next(pending) == nil then return end
        local time = readTime()
        if time == nil then return end
        expire(time)
        if next(pending) == nil then return end
        if candidates == nil then
            if not TensorCore or type(TensorCore.entityList) ~= 'function' then return end
            local filter = opts.filter
            if filter == nil then
                local seen, ids = {}, {}
                for _, entry in pairs(pending) do
                    local id = entry.contentID
                    if not seen[id] then
                        seen[id] = true
                        ids[#ids + 1] = id
                    end
                end
                table.sort(ids)
                filter = 'contentid=' .. table.concat(ids, ';')
            end
            candidates = TensorCore.entityList(filter)
            local checkedAt = readTime()
            if checkedAt == nil then return end
            if checkedAt ~= time then expire(checkedAt) end
        end
        if type(candidates) ~= 'table' then return end
        local resolved
        for _, entity in pairs(candidates) do
            if isObject(entity) then
                local id = entity.id
                local entry = finite(id) and pending[id] or nil
                if entry and matches(entity, entry, opts) then
                    resolved = resolved or {}
                    resolved[id], pending[id] = entity, nil
                end
            end
        end
        return resolved
    end

    return resolver
end

function RaidCommon.newSet(list)
    local set = {}
    for _, value in ipairs(list) do set[value] = true end
    return set
end

function RaidCommon.createStateDispatcher(handlers)
    return function(state, ...)
        local handler = handlers[state]
        if handler then return handler(...) end
    end
end

local function sameColor(entry, r, g, b, a)
    return entry and entry.r == r and entry.g == g and entry.b == b and entry.a == a
end

local function getStaticDrawer(cache, key, r, g, b, a, ...)
    local factory = TensorCore and TensorCore.getStaticDrawer
    local convert = GUI and GUI.ColorConvertFloat4ToU32
    if type(factory) ~= 'function' or type(convert) ~= 'function' then return end
    local entry, count = cache[key], select('#', ...)
    if sameColor(entry, r, g, b, a) and entry.factory == factory and entry.convert == convert
            and entry.gui == GUI and entry.count == count then
        local sameArgs = true
        for index = 1, count do
            if entry[index] ~= select(index, ...) then sameArgs = false; break end
        end
        if sameArgs then return entry.drawer end
    end
    local drawer = factory(convert(GUI, r, g, b, a), ...)
    if drawer then
        cache[key] = { r = r, g = g, b = b, a = a, count = count,
            factory = factory, convert = convert, gui = GUI, drawer = drawer, ... }
    end
    return drawer
end

local function newFrameDrawer(shape, factory, convert, flags, r, g, b, a, width, gradient)
    if type(factory) ~= 'function' or type(convert) ~= 'function' then return end
    local color = convert(GUI, r, g, b, a or 0.3)
    local lineColor = convert(GUI, 1, 1, 1, width == 0 and 0 or 1)
    local lineSize = (width == nil or width == 0) and 1 or width
    local drawer = factory(shape, color, color, color, lineColor, lineSize)
    gradient = gradient or 3
    if drawer and gradient > 0 then
        if flags ~= nil and type(drawer.setRenderFlags) == 'function' then drawer:setRenderFlags(flags) end
        if type(drawer.setGradient) == 'function' then drawer:setGradient(gradient, 0.15, 2) end
    end
    return drawer
end

function RaidCommon.new(M)
    local controller = {
        newSet = RaidCommon.newSet,
        createStateDispatcher = RaidCommon.createStateDispatcher,
        createPendingEntityResolver = RaidCommon.createPendingEntityResolver,
        getStaticDrawer = getStaticDrawer,
    }
    local locked, hardLocked, releasing = false, false, false
    local toggle, setHard

    -- 只在宿主调用成功后更新已生效状态。用当初取得的函数解除对应的锁。
    local function callFace(fn, value, action)
        local ok, result = pcall(fn, value)
        if ok and result ~= false then return true end
        if M and M.LogError then
            M.LogError('RaidFace', '面向锁操作失败', { action = action, error = tostring(result) })
        end
        return false
    end

    function controller.isFaceLocked()
        return locked or hardLocked
    end

    local function faceProvider()
        return TensorCore and TensorCore.API and TensorCore.API.TensorACR
    end

    function controller.unlockFace(legacySoftLock, legacyHardLock)
        -- 接过旧脚本记录的锁。宿主暂不可用或释放失败时，保留状态以便重试。
        if legacySoftLock == true then locked = true end
        if legacyHardLock == true then hardLocked = true end
        releasing = controller.isFaceLocked()
        local acr = ((locked and not toggle) or (hardLocked and not setHard)) and faceProvider()
        local releaseHard = setHard or (acr and acr.setHardLockFace)
        local releaseSoft = toggle or (acr and acr.toggleLockFace)
        if hardLocked and type(releaseHard) == 'function' and callFace(releaseHard, false, 'hard_off') then hardLocked = false end
        if locked and type(releaseSoft) == 'function' and callFace(releaseSoft, false, 'lock_off') then locked = false end
        releasing = controller.isFaceLocked()
        if releasing then return false end
        toggle, setHard = nil, nil
        return true
    end

    controller.ReleaseAll = controller.unlockFace

    -- 第二个返回值只标记这次申请遗留的部分锁，供申请者负责后续清理。
    function controller.lockFace(heading, hardLock)
        if releasing or not finite(heading) then return false end
        local acr = faceProvider()
        if not acr then return false end
        local newToggle, newHard, setHeading = acr.toggleLockFace, acr.setHardLockFace, acr.setLockFaceHeading
        local wantHard = hardLock == true
        if type(newToggle) ~= 'function' or type(setHeading) ~= 'function'
                or (wantHard and type(newHard) ~= 'function') then return false end
        if type(newHard) ~= 'function' then newHard = nil end
        if controller.isFaceLocked() and (toggle ~= newToggle or setHard ~= newHard)
                and not controller.unlockFace() then return false end
        if not callFace(setHeading, heading, 'heading') then return false end
        toggle, setHard = newToggle, newHard
        if hardLocked ~= wantHard then
            if not callFace(setHard, wantHard, 'hard_lock') then return false end
            hardLocked = wantHard
        end
        if not locked then
            if not callFace(toggle, true, 'lock_on') then
                return false, not controller.unlockFace()
            end
            locked = true
        end
        return true
    end

    function controller.getFrameDrawer(cache, key, r, g, b, a, lineSize, gradient)
        if M and type(M.GetFrameDrawer) == 'function' then
            return M.GetFrameDrawer(cache, key, r, g, b, a, lineSize, gradient)
        end
        local shape = Argus2 and Argus2.ShapeDrawer
        local factory, convert = shape and shape.new, GUI and GUI.ColorConvertFloat4ToU32
        local main = M and M.Config and M.Config.Main
        local flags = main and main.DrawerType
        local create = M and M.CreateDrawer
        local entry = cache[key]
        if sameColor(entry, r, g, b, a) and entry.width == lineSize and entry.gradient == gradient
                and entry.flags == flags and entry.factory == factory and entry.shape == shape
                and entry.convert == convert and entry.gui == GUI and entry.create == create then return entry.drawer end
        local drawer
        if type(create) == 'function' then drawer = create(r, g, b, a, lineSize, gradient)
        else drawer = newFrameDrawer(shape, factory, convert, flags, r, g, b, a, lineSize, gradient) end
        if drawer then
            cache[key] = { r = r, g = g, b = b, a = a, width = lineSize, gradient = gradient,
                flags = flags, factory = factory, shape = shape, convert = convert, gui = GUI, create = create, drawer = drawer }
        end
        return drawer
    end

    return controller
end

function RaidCommon.init(M)
    M.RaidCommon = RaidCommon.new(M)
end

return RaidCommon
