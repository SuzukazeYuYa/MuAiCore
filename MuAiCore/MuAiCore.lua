local MuAiCore = {}
local AddonName = "MuAiCore"
local core = MuAiCore
local waitingForArgus2 = false
local pendingInitialization = false
local menuRegistered = false
local reloadOwner

local function tracebackError(err)
    if debug ~= nil and type(debug.traceback) == 'function' then
        return debug.traceback(tostring(err), 2)
    end
    return tostring(err)
end

local function diagnose(guide, level, message, data, key, moduleName)
    moduleName = moduleName or 'Bootstrap'
    if type(guide) == 'table' and type(guide.Diagnostic) == 'function' then
        guide.Diagnostic(level, moduleName, message, data, key)
        return
    end
    d('[MuAiCore][' .. level .. '][' .. moduleName .. '] ' .. message)
end

local function isValidGuide(guide)
    return type(guide) == 'table'
            and guide.IsInit == true
            and type(guide.Update) == 'function'
            and type(guide.DrawUIs) == 'function'
            and type(guide.DeleteFolder) == 'function'
            and type(guide.LogSystemLeave) == 'function'
end

local function isArgusDrawingReady()
    local drawer = Argus2 and Argus2.ShapeDrawer
    return drawer and type(drawer.new) == 'function'
end

local function callSafely(guide, operation, callback)
    if type(callback) ~= 'function' then return true end
    local ok, err = xpcall(callback, tracebackError)
    if not ok then
        diagnose(guide, 'ERROR', '重新加载时执行失败', { operation = operation, traceback = err }, operation)
    end
    return ok
end

local function filesBusy(guide)
    return type(guide) == 'table' and type(guide.UpdateFilesBusy) == 'function' and guide.UpdateFilesBusy()
end

local function bindReloadRequest(guide)
    guide.RequestReloadGuide = function()
        if MuAiGuide ~= guide then return false end
        if filesBusy(guide) then
            if type(guide.ShowMsgUI) == 'function' then
                guide.ShowMsgUI(3, { '更新进行中，完成后再重载 MuAiGuide。' })
            end
            return false
        end
        reloadOwner = guide
        return true
    end
end

local function initGuide(waitedForArgus2, manual)
    MuAiGuideRoot = GetLuaModsPath() .. "MuAiCore\\LuaFiles\\"
    local guidePath = MuAiGuideRoot .. 'MuAiGuide.lua'
    local previous = MuAiGuide
    if filesBusy(previous) then
        return false, 'busy'
    end
    if manual then
        diagnose(previous, 'INFO', '开始手动热重载MuAiGuide', { path = guidePath, version = previous.VERSION },
                'manual_reload_start', 'Lifecycle')
    else
        diagnose(previous, 'INFO', '开始加载MuAiGuide', { path = guidePath }, 'guide_load_start')
    end
    local candidate
    local loaded, loadError = xpcall(function()
        candidate = FileLoad(guidePath)
    end, tracebackError)
    if not loaded then
        diagnose(previous, 'ERROR', '加载MuAiGuide时发生Lua异常，保留当前可用实例', {
            path = guidePath,
            traceback = loadError,
        }, 'guide_load_exception')
        return false
    end
    if not isValidGuide(candidate) then
        if type(candidate) == 'table' and candidate ~= previous then
            callSafely(candidate, 'close_invalid_candidate', candidate.CloseWebRequests)
        end
        diagnose(type(candidate) == 'table' and candidate or previous,
                'ERROR', 'MuAiGuide初始化结果无效，保留当前可用实例', {
                    path = guidePath,
                    resultType = type(candidate),
                }, 'guide_load_invalid')
        return false
    end

    if candidate == previous then
        bindReloadRequest(candidate)
        return true
    end
    if candidate.Reactions and type(candidate.Reactions.adopt) == 'function' then
        local adopted = callSafely(previous or candidate, 'adopt_reactions', function()
            candidate.Reactions.adopt(type(previous) == 'table' and previous.Reactions)
        end)
        if not adopted then
            callSafely(candidate, 'close_invalid_candidate', candidate.CloseWebRequests)
            return false
        end
    end
    if type(previous) == 'table' then
        if manual then
            diagnose(previous, 'INFO', '手动热重载MuAiGuide成功', {
                fromVersion = previous.VERSION, toVersion = candidate.VERSION,
            }, 'manual_reload_complete', 'Lifecycle')
        end
        local script = previous.CurRaidScript
        if script ~= nil then
            if type(previous.Log) == 'function' then
                callSafely(previous, 'log_reload', function() previous.Log('Lifecycle', '重新初始化插件') end)
            end
            callSafely(previous, 'leave_previous_raid', script.OnLeave)
        end
        callSafely(previous, 'cancel_previous_guidance', previous.CancelDir)
        callSafely(previous, 'close_previous_ui', previous.CloseAllUI)
        callSafely(previous, 'close_previous_requests', previous.CloseWebRequests)
        callSafely(previous, 'flush_previous_log', previous.LogSystemLeave)
    end
    bindReloadRequest(candidate)
    MuAiGuide = candidate
    diagnose(candidate, 'INFO', 'MuAiGuide实例已激活', {
        path = guidePath,
        version = candidate.VERSION,
        waitedForArgus2 = waitedForArgus2 or nil,
    }, 'guide_activated')

    local downloadPath = GetLuaModsPath() .. "MuAiCore\\Temp\\Download\\"
    if FolderExists(downloadPath) then
        local deleted, deleteError = candidate.DeleteFolder(downloadPath)
        if deleted == false then
            diagnose(candidate, 'WARN', '无法清理旧下载目录', {
                path = downloadPath,
                error = deleteError,
            }, 'download_cleanup_failed')
        end
    end
    return true
end

core.InitMuAiGuide = function(waitedForArgus2) return (initGuide(waitedForArgus2)) end

core.Initialize = function()
    -- Argus 有时晚于 MuAiCore 就绪。先等到能创建画笔，再加载引导模块。
    if not isArgusDrawingReady() then
        pendingInitialization = true
        if not waitingForArgus2 then
            waitingForArgus2 = true
            diagnose(MuAiGuide, 'INFO', '等待 Argus2.ShapeDrawer 就绪，暂缓初始化 MuAiGuide', nil, 'guide_wait_argus2')
        end
        return
    end

    local initialized, reason = initGuide(waitingForArgus2)
    pendingInitialization = reason == 'busy'
    waitingForArgus2 = waitingForArgus2 and pendingInitialization
    if menuRegistered or not isValidGuide(MuAiGuide) then return initialized end

    if not initialized then bindReloadRequest(MuAiGuide) end

    local Icon = GetLuaModsPath() .. "MuAiCore\\Image\\MainIcon.png"
    local tooltip = "暮霭指路核心功能"
    ml_gui.ui_mgr:AddMember({ id = "MuAiCore",
                              name = "MuAiCore",
                              onClick = function()
                                  if not isValidGuide(MuAiGuide) or type(MuAiGuide.MainUI) ~= 'table' then
                                      d('[MuAiCore]界面不可用：初始化未完成')
                                      return
                                  end
                                  MuAiGuide.MainUI.open = not MuAiGuide.MainUI.open
                              end,
                              tooltip = tooltip, texture = Icon },
            "FFXIVMINION##MENU_HEADER"
    )
    menuRegistered = true
    return initialized
end

core.Update = function()
    if pendingInitialization then
        if core.Initialize() or not isArgusDrawingReady() then return end
    end
    if reloadOwner ~= nil then
        local previous = reloadOwner
        if previous ~= MuAiGuide then
            reloadOwner = nil
        elseif not pendingInitialization and isArgusDrawingReady() then
            local reloaded, reason = initGuide(false, true)
            if reason ~= 'busy' then
                reloadOwner = nil
                if not reloaded then
                    diagnose(previous, 'ERROR', '手动热重载MuAiGuide失败，保留当前实例', {
                        path = MuAiGuideRoot .. 'MuAiGuide.lua',
                    }, 'manual_reload_failed', 'Lifecycle')
                    if type(previous.ShowMsgUI) == 'function' then
                        previous.ShowMsgUI(3, { '重载MuAiGuide失败，当前实例已保留。' })
                    end
                end
            end
        end
    end
    if MuAiGuide and MuAiGuide.IsInit then
        if MuAiGuide.Reactions then MuAiGuide.Reactions.update() end
        MuAiGuide.Update()
    end
end

core.Draw = function()
    if (not waitingForArgus2 or isArgusDrawingReady()) and MuAiGuide and MuAiGuide.IsInit then
        if MuAiGuide.Reactions then MuAiGuide.Reactions.draw() end
        MuAiGuide.DrawUIs()
    end
end

RegisterEventHandler("Module.Initalize", core.Initialize, AddonName)
RegisterEventHandler("Gameloop.Update", core.Update, AddonName)
RegisterEventHandler("Gameloop.Draw", core.Draw, AddonName)
d("[MuAiCore]加载成功!")
