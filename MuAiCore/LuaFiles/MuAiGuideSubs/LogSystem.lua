local LogSystem = {}
--[[
===================================
    日志系统
    开发: String
    修改: MuAi
===================================
]]

local DIAGNOSTIC_MAX_BYTES = 1024 * 1024
local DIAGNOSTIC_MAX_FILES = 20
local DIAGNOSTIC_MAX_LINE_BYTES = 16 * 1024
local DIAGNOSTIC_MAX_FIELDS = 32
local DIAGNOSTIC_THROTTLE_SECONDS = 10
local DIAGNOSTIC_MAX_THROTTLES = 512
local DIAGNOSTIC_MAX_ONCE_KEYS = 512
local DIAGNOSTIC_FLUSH_MS = 1000
local DIAGNOSTIC_BUFFER_BYTES = 64 * 1024
local DIAGNOSTIC_BUFFER_LINES = 64
local COMBAT_LOG_MAX_BYTES = 1024 * 1024
local COMBAT_LOG_MAX_FILES = 1000
local COMBAT_LOG_TRIM_BATCH = 32

local onceLogData = {}
local diagnosticOnceData, diagnosticOnceKeys = {}, {}
local nextDiagnosticOnce = 1
local logCache = {}
local logCacheBytes = 0
local logCacheTruncated = false
local curFileName
local sessionActive = false
local activeGuide
local combatLogFiles

local diagnosticState = {
    bytes = 0,
    disabled = false,
    fileName = nil,
    filePath = nil,
    part = 1,
    sessionName = nil,
    throttles = {},
    throttleCount = 0,
    buffer = {},
    bufferBytes = 0,
}

local logValue

local consoleWrite = function(msg)
    if type(d) == 'function' then
        d('[MuAiCore]' .. tostring(msg))
    end
end

local escapePattern = function(str)
    return tostring(str):gsub('(%W)', '%%%1')
end

local safeFileName = function(str)
    return tostring(str):gsub('[\\/:*?"<>|]', '_')
end

local getLogPath = function()
    return GetLuaModsPath() .. 'MuAiCore\\Log'
end

local getDiagnosticPath = function()
    return getLogPath() .. '\\Diagnostics'
end

local ensureFolder = function(path)
    if FolderExists(path) then
        return true
    end
    return FolderCreate(path) == true
end

local function logFileEntry(name)
    return { name = name, time = name:match('(%d%d%d%d%d%d%d%d_%d%d%d%d%d%d)') or name }
end

local function olderLogFile(left, right)
    if left.time == right.time then
        return left.name < right.name
    end
    return left.time < right.time
end

local listFiles = function(path, matcher)
    if not FolderExists(path) then
        return {}, true
    end
    local listed = FolderList(path)
    if type(listed) ~= 'table' then
        return {}, false
    end
    local files = {}
    for _, name in pairs(listed) do
        if type(name) == 'string' and matcher(name) then
            files[#files + 1] = logFileEntry(name)
        end
    end
    table.sort(files, olderLogFile)
    return files, true
end

local trimFilesForNew = function(path, matcher, maxFiles)
    local files, listed = listFiles(path, matcher)
    if not listed then
        consoleWrite('[WARN][LogSystem] 读取诊断日志目录失败：' .. path)
        return false
    end
    local remaining = #files
    for i = 1, #files do
        if remaining < maxFiles then return true end
        local oldest = files[i].name
        local filePath = path .. '\\' .. oldest
        if (type(FileDelete) == 'function' and FileDelete(filePath) == true)
                or FileExists(filePath) == false then
            remaining = remaining - 1
        else
            consoleWrite('[WARN][LogSystem] 删除过期日志失败：' .. tostring(oldest))
        end
    end
    return remaining < maxFiles
end

local function indexCombatLogs(path)
    local files, listed = listFiles(path, function(name)
        return name:match('%.log$') ~= nil
    end)
    if not listed then
        consoleWrite('[WARN][LogSystem] 读取战斗日志目录失败：' .. path)
        return false
    end
    combatLogFiles = files
    return true
end

local function trimCombatLogsForSave(path)
    local files = combatLogFiles
    local count = #files
    if count < COMBAT_LOG_MAX_FILES then
        return true
    end

    -- 批量腾出空间。被占用的旧文件保留在索引中，下次再试。
    local target = count - COMBAT_LOG_MAX_FILES + COMBAT_LOG_TRIM_BATCH
    local removed, kept = 0, 0
    for i = 1, count do
        local entry = files[i]
        local deleted = false
        if removed < target then
            local name = entry.name
            local filePath = path .. '\\' .. name
            deleted = (type(FileDelete) == 'function' and FileDelete(filePath) == true)
                    or FileExists(filePath) == false
            if not deleted then consoleWrite('[WARN][LogSystem] 删除过期战斗日志失败：' .. name) end
        end
        if deleted then
            removed = removed + 1
        else
            kept = kept + 1
            files[kept] = entry
        end
    end
    for i = kept + 1, count do files[i] = nil end
    return kept < COMBAT_LOG_MAX_FILES
end

local function rememberCombatLog(name)
    local files = combatLogFiles
    local entry = logFileEntry(name)
    -- 正常按时间追加。同秒同名后缀或系统时间回拨时保持旧的排序顺序。
    local first, last = 1, #files
    while first <= last do
        local middle = math.floor((first + last) / 2)
        local current = files[middle]
        if current.name == name then
            return
        elseif olderLogFile(current, entry) then
            first = middle + 1
        else
            last = middle - 1
        end
    end
    table.insert(files, first, entry)
end

local getRoleByEntityID = function(entityID)
    if activeGuide == nil or activeGuide.Party == nil then
        return nil
    end
    for job, member in pairs(activeGuide.Party) do
        if member ~= nil and member.id == entityID then
            return job
        end
    end
    return nil
end

local function plainScalar(value)
    local kind = type(value)
    return kind == 'nil' or kind == 'string' or kind == 'number' or kind == 'boolean'
end

-- 宿主实体可以通过元表读取字段。只在脱敏所需的字段或遍历顺序变化时重建规则。
local contextParty, contextPartyRevision, emptyParty = {}, 0, {}
local function partyRevision()
    local party = activeGuide and activeGuide.Party
    local valid = party == nil or type(party) == 'table'
    local count, changed = 0, false
    for role, member in pairs(valid and party or emptyParty) do
        local name, id
        local kind = type(member)
        if kind == 'table' or kind == 'userdata' then
            name, id = member.name, member.id
        else
            valid = false
        end
        if not plainScalar(role) or not plainScalar(name) or not plainScalar(id) then valid = false end

        count = count + 1
        local old = contextParty[count]
        if old == nil or old.role ~= role or old.name ~= name or old.id ~= id then
            local pattern, replacement
            if name ~= nil and name ~= '' then
                pattern = escapePattern(name)
                replacement = tostring(role):gsub('%%', '%%%%')
            end
            contextParty[count] = {
                role = role, name = name, id = id, pattern = pattern, replacement = replacement,
            }
            changed = true
        end
    end
    if changed or count ~= #contextParty then
        for i = #contextParty, count + 1, -1 do contextParty[i] = nil end
        contextPartyRevision = contextPartyRevision + 1
    end
    if valid then return contextPartyRevision end
end

local safeString = function(str)
    str = tostring(str):gsub('\r', '\\r'):gsub('\n', '\\n')
    for i = 1, #contextParty do
        local rule = contextParty[i]
        if rule.pattern then str = str:gsub(rule.pattern, rule.replacement) end
    end
    return str
end

local logPos = function(pos)
    if pos == nil then
        return 'nil'
    end
    return string.format('{x=%.3f,y=%.3f,z=%.3f}',
            tonumber(pos.x or 0) or 0,
            tonumber(pos.y or 0) or 0,
            tonumber(pos.z or 0) or 0)
end

local sortedKeys = function(tbl)
    local keys = {}
    for key, _ in pairs(tbl) do
        table.insert(keys, key)
    end
    table.sort(keys, function(left, right)
        return tostring(left) < tostring(right)
    end)
    return keys
end

local logTable = function(tbl, deep, seen)
    if seen[tbl] then
        return '{<cycle>}'
    end
    if tbl.x ~= nil and tbl.z ~= nil then
        return logPos(tbl)
    end
    if tbl.id ~= nil and (tbl.pos ~= nil or tbl.job ~= nil or tbl.contentid ~= nil or tbl.name ~= nil) then
        local role = getRoleByEntityID(tbl.id)
        local info = '{entity=' .. tostring(role or tbl.id)
        if tbl.job ~= nil then
            info = info .. ',job=' .. tostring(tbl.job)
        end
        if tbl.contentid ~= nil then
            info = info .. ',contentid=' .. tostring(tbl.contentid)
        end
        if tbl.pos ~= nil then
            info = info .. ',pos=' .. logPos(tbl.pos)
        end
        return info .. '}'
    end
    if deep >= 2 then
        return '{...}'
    end

    seen[tbl] = true
    local parts = {}
    local keys = sortedKeys(tbl)
    for i = 1, math.min(#keys, DIAGNOSTIC_MAX_FIELDS) do
        local key = keys[i]
        table.insert(parts, safeString(key) .. '=' .. logValue(tbl[key], deep + 1, seen))
    end
    if #keys > DIAGNOSTIC_MAX_FIELDS then
        table.insert(parts, '...')
    end
    seen[tbl] = nil
    return '{' .. table.concat(parts, ',') .. '}'
end

logValue = function(value, deep, seen)
    deep = deep or 0
    seen = seen or {}
    if value == nil then
        return 'nil'
    end
    if type(value) == 'table' then
        return logTable(value, deep, seen)
    end
    if type(value) == 'string' then
        return safeString(value)
    end
    return safeString(value)
end

local getDebugTime = function()
    if activeGuide ~= nil and activeGuide.InfoTime ~= nil then
        return activeGuide.InfoTime()
    end
    return tostring(TensorReactions_CurrentCombatTimer or 0)
end

local logEnable = function(force)
    if force then
        return true
    end
    return activeGuide ~= nil
            and activeGuide.Config ~= nil
            and activeGuide.Config.Main ~= nil
            and activeGuide.Config.Main.LogEnable == true
end

local createDiagnosticSessionName = function()
    local path = getDiagnosticPath()
    local baseName = safeFileName('MuAiCore_' .. os.date('%Y%m%d_%H%M%S'))
    local candidate = baseName
    local suffix = 2
    local function sessionExists(sessionName)
        local escaped = escapePattern(sessionName)
        return #listFiles(path, function(name)
            return name == sessionName .. '.log'
                    or name:match('^' .. escaped .. '_part%d+%.log$') ~= nil
        end) > 0
    end
    while sessionExists(candidate) do
        candidate = baseName .. '_' .. suffix
        suffix = suffix + 1
    end
    return candidate
end

local formatDiagnosticLine = function(level, moduleName, msg, data, formattedContext, formattedMessage)
    local line = '[' .. os.date('%Y-%m-%d %H:%M:%S') .. ']'
            .. '[' .. safeString(level) .. ']'
            .. '[' .. safeString(moduleName) .. '] '
            .. (formattedMessage or safeString(msg))
    if data ~= nil then
        line = line .. '|' .. (formattedContext or logValue(data, 0, {}))
    end
    if #line > DIAGNOSTIC_MAX_LINE_BYTES then
        line = line:sub(1, DIAGNOSTIC_MAX_LINE_BYTES - 18) .. '...[line-truncated]'
    end
    return line
end

local openDiagnosticFile = function()
    if diagnosticState.disabled then
        return false
    end
    local path = getDiagnosticPath()
    if not ensureFolder(path) then
        consoleWrite('[ERROR][LogSystem] 创建诊断日志目录失败：' .. path)
        diagnosticState.disabled = true
        return false
    end
    if not trimFilesForNew(path, function(name)
        return name:match('^MuAiCore_%d%d%d%d%d%d%d%d_%d%d%d%d%d%d.*%.log$') ~= nil
    end, DIAGNOSTIC_MAX_FILES) then
        diagnosticState.disabled = true
        return false
    end

    if diagnosticState.sessionName == nil then
        diagnosticState.sessionName = createDiagnosticSessionName()
    end
    local fileName = diagnosticState.sessionName
    if diagnosticState.part > 1 then
        fileName = fileName .. '_part' .. tostring(diagnosticState.part)
    end
    diagnosticState.fileName = fileName .. '.log'
    diagnosticState.filePath = path .. '\\' .. diagnosticState.fileName
    diagnosticState.bytes = 0

    if type(FileWrite) ~= 'function' then
        consoleWrite('[ERROR][LogSystem] 宿主未提供 FileWrite，诊断日志无法持久化')
        diagnosticState.disabled = true
        return false
    end
    local header = formatDiagnosticLine('INFO', 'Lifecycle', '诊断会话开始', {
        mapID = Player ~= nil and Player.localmapid or nil,
        version = activeGuide ~= nil and activeGuide.VERSION or nil,
    }) .. '\n'
    if FileWrite(diagnosticState.filePath, header, false) ~= true then
        consoleWrite('[ERROR][LogSystem] 创建诊断日志失败：' .. diagnosticState.filePath)
        diagnosticState.disabled = true
        return false
    end
    diagnosticState.bytes = #header
    return true
end

local function diagnosticClock()
    if type(Now) == 'function' then return Now() end
    return os.time() * 1000
end

-- 一次写入多行。跨文件边界时按完整行分批，保留原有大小限制。
local function flushDiagnosticLogs()
    if diagnosticState.disabled then return false end
    local lines = diagnosticState.buffer
    if #lines == 0 then return true end
    diagnosticState.buffer, diagnosticState.bufferBytes = {}, 0
    local first = 1
    while first <= #lines do
        if diagnosticState.filePath == nil and not openDiagnosticFile() then return false end
        local bytes, last = 0, first - 1
        while last < #lines and diagnosticState.bytes + bytes + #lines[last + 1] <= DIAGNOSTIC_MAX_BYTES do
            last = last + 1
            bytes = bytes + #lines[last]
        end
        if last >= first then
            local content = table.concat(lines, '', first, last)
            if FileWrite(diagnosticState.filePath, content, true) ~= true then
                consoleWrite('[ERROR][LogSystem] 追加诊断日志失败：' .. tostring(diagnosticState.filePath))
                diagnosticState.disabled = true
                return false
            end
            diagnosticState.bytes = diagnosticState.bytes + bytes
            first = last + 1
        end
        if first <= #lines then
            diagnosticState.part = diagnosticState.part + 1
            diagnosticState.filePath = nil
        end
    end
    diagnosticState.lastFlushAt = diagnosticClock()
    return true
end

local function queueDiagnosticLine(line, immediate)
    if diagnosticState.disabled then return false end
    local buffer = diagnosticState.buffer
    buffer[#buffer + 1] = line .. '\n'
    diagnosticState.bufferBytes = diagnosticState.bufferBytes + #line + 1
    if immediate or #buffer >= DIAGNOSTIC_BUFFER_LINES or diagnosticState.bufferBytes >= DIAGNOSTIC_BUFFER_BYTES then
        return flushDiagnosticLogs()
    end
    return true
end

local diagnosticKey = function(moduleName, key, msg)
    return safeString(moduleName) .. ':' .. safeString(key or msg)
end

local writeSuppressedSummary = function(cacheKey, state)
    if state == nil or state.suppressed == nil or state.suppressed <= 0 then
        return true
    end
    local summaryLevel = state.level or 'INFO'
    local written = queueDiagnosticLine(formatDiagnosticLine(summaryLevel, state.moduleName,
            '重复诊断已节流', {
                key = cacheKey,
                originalLevel = summaryLevel,
                originalMessage = state.safeMessage,
                repeats = state.suppressed,
                windowSeconds = DIAGNOSTIC_THROTTLE_SECONDS,
            }))
    state.suppressed = 0
    return written
end

-- 按最近一次写入顺序淘汰。过期键和满容量时的最旧键先写出已抑制次数。
local function unlinkThrottle(state)
    local previous, following = state.previous, state.following
    if previous then previous.following = following else diagnosticState.oldestThrottle = following end
    if following then following.previous = previous else diagnosticState.newestThrottle = previous end
end

local function appendThrottle(state)
    local tail = diagnosticState.newestThrottle
    state.previous, state.following = tail, nil
    if tail then tail.following = state else diagnosticState.oldestThrottle = state end
    diagnosticState.newestThrottle = state
end

local function evictThrottle(state)
    writeSuppressedSummary(state.key, state)
    unlinkThrottle(state)
    diagnosticState.throttles[state.key] = nil
    diagnosticState.throttleCount = diagnosticState.throttleCount - 1
end

local function expireThrottles(now)
    local oldest = diagnosticState.oldestThrottle
    while oldest do
        local age = now - oldest.lastWrittenAt
        if age >= 0 and age < DIAGNOSTIC_THROTTLE_SECONDS then return end
        evictThrottle(oldest)
        oldest = diagnosticState.oldestThrottle
    end
end

local function flushDiagnosticSuppressed()
    partyRevision()
    expireThrottles(os.time())
    local state = diagnosticState.oldestThrottle
    while state do
        writeSuppressedSummary(state.key, state)
        state = state.following
    end
end

-- 固定字段的重复诊断可直接比较原值。复杂对象仍沿用原来的格式化逻辑。
local function snapshotContext(data)
    if plainScalar(data) then return { kind = type(data), value = data } end
    if type(data) ~= 'table' or getmetatable(data) ~= nil then return nil end
    local values, count = {}, 0
    for key, value in pairs(data) do
        if not plainScalar(key) or not plainScalar(value) then return nil end
        count = count + 1
        if count > DIAGNOSTIC_MAX_FIELDS then return nil end
        values[key] = value
    end
    return { kind = 'table', values = values, count = count }
end

local function sameContext(snapshot, data)
    if snapshot == nil or snapshot.kind ~= type(data) then return false end
    if snapshot.kind ~= 'table' then return rawequal(snapshot.value, data) end
    if getmetatable(data) ~= nil then return false end
    local count = 0
    for key, value in pairs(data) do
        if not rawequal(snapshot.values[key], value) then return false end
        count = count + 1
    end
    return count == snapshot.count
end

local writeDiagnostic = function(level, moduleName, msg, data, key, knownPartyRevision)
    if diagnosticState.disabled then return false end
    level = string.upper(tostring(level or 'INFO'))
    moduleName = tostring(moduleName or 'Core')
    msg = tostring(msg or '')
    local immediate = level == 'ERROR' or moduleName == 'Lifecycle' or moduleName == 'Bootstrap'
    local revision = knownPartyRevision or partyRevision()
    local cacheKey = diagnosticKey(moduleName, key, msg)
    local now = os.time()
    expireThrottles(now)
    local state = diagnosticState.throttles[cacheKey]
    local context, signature, formattedMessage
    local cached = state ~= nil and revision ~= nil and state.partyRevision == revision
            and state.level == level and state.message == msg and sameContext(state.contextSnapshot, data)
    if cached then
        context, signature, formattedMessage = state.context, state.signature, state.safeMessage
    else
        context = data ~= nil and logValue(data, 0, {}) or ''
        formattedMessage = safeString(msg)
        signature = level .. '|' .. formattedMessage .. '|' .. context
    end

    if state ~= nil and state.signature == signature then
        if not cached then
            state.message, state.contextSnapshot, state.partyRevision = msg, snapshotContext(data), revision
        end
        state.suppressed = state.suppressed + 1
        if immediate then flushDiagnosticLogs() end
        return false
    end
    if state ~= nil then
        writeSuppressedSummary(cacheKey, state)
        unlinkThrottle(state)
    else
        if diagnosticState.throttleCount >= DIAGNOSTIC_MAX_THROTTLES then
            evictThrottle(diagnosticState.oldestThrottle)
        end
        state = { key = cacheKey }
        diagnosticState.throttles[cacheKey] = state
        diagnosticState.throttleCount = diagnosticState.throttleCount + 1
    end
    state.lastWrittenAt, state.level, state.message, state.moduleName = now, level, msg, moduleName
    state.signature, state.context, state.safeMessage = signature, context, formattedMessage
    state.contextSnapshot = snapshotContext(data)
    state.partyRevision, state.suppressed = revision, 0
    appendThrottle(state)
    return queueDiagnosticLine(formatDiagnosticLine(level, moduleName, msg, data, context, formattedMessage), immediate)
end

local createLogFileName = function()
    if activeGuide == nil then
        return false
    end
    local baseName
    if activeGuide.CurRaidScript == nil or activeGuide.CurRaidScript.NameCN == nil then
        if Player == nil or Player.localmapid == nil or Player.localmapid == 0 then
            activeGuide.Debug('创建新日志失败: 当前副本未找到且玩家地图为空！')
            return false
        end
        baseName = safeFileName('Map_' .. tostring(Player.localmapid) .. '_' .. os.date('%Y%m%d_%H%M%S'))
    else
        baseName = safeFileName(activeGuide.CurRaidScript.NameCN .. '_' .. os.date('%Y%m%d_%H%M%S'))
    end
    local path = getLogPath()
    if not ensureFolder(path) then
        activeGuide.Debug('创建战斗日志目录失败：' .. path)
        return false
    end
    local suffix = 2
    curFileName = baseName .. '.log'
    while FileExists(path .. '\\' .. curFileName) do
        curFileName = baseName .. '_' .. suffix .. '.log'
        suffix = suffix + 1
    end
    activeGuide.Debug('创建新日志: ' .. curFileName)
    return true
end

-- 动态实体会产生新键。诊断缓存满时淘汰最早加入的键。
local function getOnceRecord(eventName, key)
    local cacheKey = eventName .. ':' .. tostring(key)
    local record = diagnosticOnceData[cacheKey]
    if record then return record, cacheKey end
    local oldest = diagnosticOnceKeys[nextDiagnosticOnce]
    if oldest then diagnosticOnceData[oldest] = nil end
    diagnosticOnceKeys[nextDiagnosticOnce] = cacheKey
    nextDiagnosticOnce = nextDiagnosticOnce % DIAGNOSTIC_MAX_ONCE_KEYS + 1
    record = {}
    diagnosticOnceData[cacheKey] = record
    return record, cacheKey
end

local clearLogData = function()
    onceLogData = {}
    diagnosticOnceData, diagnosticOnceKeys = {}, {}
    nextDiagnosticOnce = 1
    logCache = {}
    logCacheBytes = 0
    logCacheTruncated = false
    curFileName = nil
end

local appendCombatLog = function(eventName, msg, data, force)
    if not logEnable(force) then
        return false
    end
    partyRevision()
    local line = '[' .. getDebugTime() .. '][' .. eventName .. '] ' .. safeString(msg)
    if data ~= nil then
        line = line .. '|' .. logValue(data, 0, {})
    end
    if logCacheTruncated or logCacheBytes + #line + 1 > COMBAT_LOG_MAX_BYTES then
        logCacheTruncated = true
        return false
    end
    table.insert(logCache, line)
    logCacheBytes = logCacheBytes + #line + 1
    return true
end

local saveLog = function()
    if #logCache == 0 and not logCacheTruncated then
        return true
    end
    if curFileName == nil and not createLogFileName() then
        return false
    end
    local path = getLogPath()
    if not FolderExists(path) then
        combatLogFiles = nil
        if not ensureFolder(path) then
            activeGuide.Debug('创建战斗日志目录失败：' .. path)
            return false
        end
    end
    if (combatLogFiles == nil and not indexCombatLogs(path)) or not trimCombatLogsForSave(path) then
        activeGuide.Debug('战斗日志保留策略执行失败，未保存新日志')
        return false
    end

    local content = table.concat(logCache, '\n')
    if logCacheTruncated then
        local notice = '[' .. getDebugTime() .. '][LogSystem] [问题] 战斗日志达到大小上限，后续内容已停止缓存'
                .. '|{limitBytes=' .. tostring(COMBAT_LOG_MAX_BYTES) .. '}'
        if content ~= '' then
            content = content .. '\n'
        end
        content = content .. notice
    end
    local filePath = path .. '\\' .. curFileName
    if FileSave(filePath, content) then
        rememberCombatLog(curFileName)
        activeGuide.Debug('保存日志' .. curFileName .. '成功！')
        return true
    end
    activeGuide.Debug('保存日志' .. curFileName .. '失败！')
    return false
end

local function flushCombatLog()
    if not saveLog() then return false end
    clearLogData()
    return true
end

---@param M MuAiGuide
LogSystem.init = function(M)
    activeGuide = M
    local rawDebug = M.Debug

    --- 获取战斗时间（保留3位）
    M.InfoTime = function()
        return string.format('%.3f', tonumber(TensorReactions_CurrentCombatTimer) or 0)
    end

    -- 普通诊断返回是否已接收。需要立刻读到文件时，显式调用 FlushDiagnosticLogs。
    M.Diagnostic = function(level, moduleName, msg, data, key)
        return writeDiagnostic(level, moduleName, msg, data, key)
    end

    M.FlushDiagnosticLogs = flushDiagnosticLogs

    M.FlushDiagnosticLogsIfDue = function()
        if #diagnosticState.buffer == 0 then return end
        local now = diagnosticClock()
        if now < diagnosticState.lastFlushAt or now - diagnosticState.lastFlushAt >= DIAGNOSTIC_FLUSH_MS then
            return flushDiagnosticLogs()
        end
    end

    M.DiagnosticFlush = function()
        flushDiagnosticSuppressed()
        return flushDiagnosticLogs()
    end

    M.GetDiagnosticLogPath = function()
        return diagnosticState.filePath
    end

    -- 每层同步调用复用独立记录，递归调用不互相覆盖；返回后清掉临时引用。
    local diagnosticFrames, diagnosticDepth = {}, 0
    local function newDiagnosticFrame()
        local frame = {}
        frame.run = function()
            frame.first, frame.second, frame.third, frame.fourth = frame.fn()
        end
        frame.onError = function(err)
            local stack = tostring(err)
            if debug ~= nil and type(debug.traceback) == 'function' then
                stack = debug.traceback(tostring(err), 2)
            end
            local details, context = {}, frame.context
            if type(context) == 'table' then
                for key, value in pairs(context) do details[key] = value end
            elseif context ~= nil then
                details.context = context
            end
            details.error, details.traceback = tostring(err), stack
            writeDiagnostic('ERROR', frame.moduleName, frame.operation .. '失败', details, frame.operation)
            return stack
        end
        return frame
    end
    M.DiagnosticCall = function(moduleName, operation, fn, context)
        if type(fn) ~= 'function' then
            error('DiagnosticCall requires a function')
        end
        diagnosticDepth = diagnosticDepth + 1
        local frame = diagnosticFrames[diagnosticDepth]
        if frame == nil then frame = newDiagnosticFrame(); diagnosticFrames[diagnosticDepth] = frame end
        frame.fn, frame.context, frame.moduleName, frame.operation = fn, context, moduleName, operation
        local ok, caught = xpcall(frame.run, frame.onError)
        local first, second, third, fourth = frame.first, frame.second, frame.third, frame.fourth
        frame.fn, frame.context, frame.moduleName, frame.operation = nil, nil, nil, nil
        frame.first, frame.second, frame.third, frame.fourth = nil, nil, nil, nil
        diagnosticDepth = diagnosticDepth - 1
        if not ok then
            return false, caught
        end
        return true, first, second, third, fourth
    end

    M.Debug = function(msg, moduleName, data)
        rawDebug(msg)
        writeDiagnostic('DEBUG', moduleName or 'Console', msg, data, msg)
    end

    partyRevision()
    openDiagnosticFile()
    diagnosticState.lastFlushAt = diagnosticClock()
    -- 热重载先构建候选实例，旧实例随后才保存最后一份战斗日志。
    if MuAiGuide == nil or MuAiGuide == M then
        indexCombatLogs(getLogPath())
    end

    M.InfoNoLog = function(msg, ttsOn)
        if M.Config ~= nil and M.Config.Main ~= nil and not M.Config.Main.LogToEchoMsg then
            return
        end
        TensorCore.sendParsedChatMessage('/e {color:0,255,0}{resetcolor}' .. msg)
        if ttsOn
                and M.Config ~= nil
                and M.Config.Main ~= nil
                and M.Config.Main.TTS == true
        then
            TensorCore.addAlertText(0, msg, 1, 2, true)
        end
    end

    --- 输出消息到聊天栏
    --- @param msg string
    M.Info = function(msg, ttsOn, arrOnly)
        if M.CurRaidScript ~= nil then
            M.Log('State', msg)
        end
        if not M.Config.Main.LogToEchoMsg then
            return
        end
        if arrOnly then
            if M.IsVideo() then
                TensorCore.sendParsedChatMessage('/e {color:0,255,0}{resetcolor}' .. '[' .. M.InfoTime() .. ']' .. msg)
            end
        else
            TensorCore.sendParsedChatMessage('/e {color:0,255,0}{resetcolor}' .. msg)
        end
        if ttsOn and M.Config.Main.TTS == true then
            TensorCore.addAlertText(0, msg, 1, 2, true)
        end
    end

    M.LogCount = function(tbl)
        local count = 0
        for _, _ in pairs(tbl or {}) do
            count = count + 1
        end
        return count
    end

    M.LogEntityID = function(entityID)
        return getRoleByEntityID(entityID) or tostring(entityID)
    end

    M.LogEntityList = function(list)
        local result = {}
        for i = 1, #(list or {}) do
            table.insert(result, M.LogEntityID(list[i]))
        end
        return table.concat(result, ',')
    end

    M.Log = function(eventName, msg, data, force)
        writeDiagnostic('INFO', eventName, msg, data, msg)
        if appendCombatLog(eventName, msg, data, force) then
            rawDebug('[' .. eventName .. '] ' .. safeString(msg))
        end
    end

    M.LogError = function(eventName, msg, data, force)
        writeDiagnostic('ERROR', eventName, msg, data, msg)
        if appendCombatLog(eventName, '[问题]' .. msg, data, force) then
            rawDebug('[' .. eventName .. '] [问题]' .. safeString(msg))
        end
    end

    local logLevelOnce = function(level, eventName, key, msg, data, force)
        local record, cacheKey = getOnceRecord(eventName, key)
        local written = false
        if not record.diagnosed then
            record.diagnosed = true
            written = writeDiagnostic(level, eventName, msg, data, key)
        end
        if onceLogData[cacheKey] or not logEnable(force) then
            return written
        end
        onceLogData[cacheKey] = true
        return appendCombatLog(eventName, msg, data, force) or written
    end

    M.LogInfoOnce = function(eventName, key, msg, data, force)
        return logLevelOnce('INFO', eventName, key, msg, data, force)
    end

    M.LogDebugOnce = function(eventName, key, msg, data, force)
        return logLevelOnce('DEBUG', eventName, key, msg, data, force)
    end

    M.LogOnce = function(eventName, key, msg, data, force)
        local record, cacheKey = getOnceRecord(eventName, key)
        -- 相同上下文无需每帧脱敏或读时钟。新证据仍交给诊断模块记录。
        local revision = partyRevision()
        if record.message ~= msg or revision == nil
                or record.partyRevision ~= revision or not sameContext(record.context, data) then
            record.diagnosed = true
            record.message, record.context, record.partyRevision = msg, snapshotContext(data), revision
            writeDiagnostic('WARN', eventName, msg, data, key, revision)
        end
        if onceLogData[cacheKey] or not logEnable(force) then
            return
        end
        onceLogData[cacheKey] = true
        if appendCombatLog(eventName, msg, data, force) then
            rawDebug('[' .. eventName .. '] ' .. safeString(msg))
        end
    end

    M.LogSystemEnter = function()
        local saved = flushCombatLog()
        if saved then
            sessionActive = false
            if logEnable() then saved = createLogFileName() end
        end
        flushDiagnosticLogs()
        return saved
    end

    M.LogSystemLeave = function()
        if M.FlushPerformanceSummary then M.FlushPerformanceSummary('leave') end
        flushDiagnosticSuppressed()
        local saved = flushCombatLog()
        if saved then sessionActive = false end
        flushDiagnosticLogs()
        return saved
    end

    --- 日志系统-团灭
    M.LogSystemWipe = function()
        if M.FlushPerformanceSummary then M.FlushPerformanceSummary('wipe') end
        flushDiagnosticSuppressed()
        local saved = flushCombatLog()
        if saved then
            sessionActive = false
            if logEnable() then saved = createLogFileName() end
        end
        flushDiagnosticLogs()
        return saved
    end

    --- 日志系统初始化（需要在副本初始化时候调用）
    M.LogSystemInit = function()
        if not logEnable() then
            if not flushCombatLog() then
                return false
            end
            sessionActive = false
            return true
        end
        -- 如果 wipe 触发失败数据没有清空，在下一次初始化时保存上一把并新建日志。
        if sessionActive then
            if not flushCombatLog() or not createLogFileName() then
                return false
            end
        elseif curFileName == nil and not createLogFileName() then
            return false
        end
        sessionActive = true
        return true
    end

    M.DiagnosticConfig = {
        maxBytes = DIAGNOSTIC_MAX_BYTES,
        maxFiles = DIAGNOSTIC_MAX_FILES,
        maxLineBytes = DIAGNOSTIC_MAX_LINE_BYTES,
        throttleSeconds = DIAGNOSTIC_THROTTLE_SECONDS,
        maxThrottles = DIAGNOSTIC_MAX_THROTTLES,
        maxOnceKeys = DIAGNOSTIC_MAX_ONCE_KEYS,
        flushIntervalMs = DIAGNOSTIC_FLUSH_MS,
    }
end

return LogSystem
