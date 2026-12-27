local RaidMgr = {}
--[[
===========================
    Raid管理器
===========================
]]
-- 旧安装器只覆盖文件；即使首次升级仍残留旧入口，也不能重新加载已退役功能。
local retiredRaidScripts = {
    ['Occult_Crescent.lua'] = true,
    ['Occult_Crescent_North.lua'] = true,
}

--- 初始化
---@param M MuAiGuide
RaidMgr.init = function(M)
    local raidScript
    local releaseRetryAt
    local function releaseRaidResources()
        releaseRetryAt = nil
        local common = M.RaidCommon
        if common and type(common.ReleaseAll) == 'function' then
            local ok, released = M.DiagnosticCall('RaidLifecycle', '释放副本面向锁', common.ReleaseAll)
            if not ok or released == false then releaseRetryAt = Now() end
        end
    end

    -- 副本切换统一走离开/进入生命周期，避免重载或地图变化时重复触发脚本回调。
    local leaveCurrentRaid = function()
        local current = M.CurRaidScript
        if current == nil then
            return
        end
        M.Log('Lifecycle', '离开副本：' .. tostring(current.NameCN))
        M.Debug('离开副本：' .. tostring(current.NameCN))
        if type(current.OnLeave) == 'function' then
            M.DiagnosticCall('RaidLifecycle', '离开副本', current.OnLeave, { mapID = current.MapId })
        end
        releaseRaidResources()
        M.LogSystemLeave()
        M.CurRaidScript = nil
        M.CurRaidBoss = nil
    end

    -- 进入副本
    local enterRaid = function(script)
        M.CurRaidScript = script
        M.LogSystemEnter()
        if type(script.OnEnter) == 'function' then
            script.OnEnter()
        end
        M.Debug('进入副本：' .. tostring(script.NameCN))
    end

    --- 读取副本脚本
    M.LoadRaidScripts = function(isReload)
        if isReload and M.UpdateFilesBusy and M.UpdateFilesBusy() then
            M.ShowMsgUI(3, { '更新进行中, 完成后再重载副本脚本.' })
            return false
        end
        local previousCurrent = M.CurRaidScript
        local currentMapId = Player ~= nil and Player.localmapid or nil
        local preserveCurrentState = isReload
                and previousCurrent ~= nil
                and previousCurrent.MapId == currentMapId

        local loadedScripts = {}
        local folderPath = MuAiGuideRoot .. "RaidScripts"
        local list = FolderList(folderPath)
        if type(list) ~= 'table' then
            M.Diagnostic('ERROR', 'RaidLoader', '读取副本脚本目录失败', {
                path = folderPath,
                result = list,
                resultType = type(list),
            }, 'folder_list')
            return false
        end
        local files = {}
        for _, fileName in pairs(list) do
            if type(fileName) == 'string' and fileName:match('%.lua$') and not retiredRaidScripts[fileName] then
                files[#files + 1] = fileName
            end
        end
        M.Diagnostic('INFO', 'RaidLoader', isReload and '开始热重载副本脚本' or '开始加载副本脚本', {
            currentMapID = currentMapId,
            files = #files,
        }, isReload and 'reload_start' or 'initial_start')
        local failedFiles = {}
        local cnter = 0
        for _, fileName in ipairs(files) do
            M.Debug('   加载副本脚本：' .. fileName)
            local filePath = folderPath .. "\\" .. fileName
            local loadOk, script = M.DiagnosticCall('RaidLoader', '加载副本脚本', function()
                return FileLoad(filePath)
            end, { file = fileName, path = filePath })
            if not loadOk or type(script) ~= 'table' or script.MapId == nil then
                failedFiles[#failedFiles + 1] = fileName
                M.Debug('   加载副本脚本：' .. fileName .. '加载失败，获取到内容如下：')
                M.Debug('-----------------------')
                d(script)
                M.Debug('-----------------------')
                M.Diagnostic('ERROR', 'RaidLoader', '副本脚本加载结果无效', {
                    file = fileName,
                    path = filePath,
                    result = script,
                    resultType = type(script),
                }, 'invalid_' .. tostring(fileName))
            else
                local initOk = true
                if script.Init ~= nil then
                    -- 此处为脚本定义初始化，和进入副本之后逻辑不同
                    if type(script.Init) ~= 'function' then
                        initOk = false
                        M.Diagnostic('ERROR', 'RaidLoader', '副本脚本Init不是函数', {
                            file = fileName,
                            mapID = script.MapId,
                            resultType = type(script.Init),
                        }, 'invalid_init_' .. tostring(fileName))
                    else
                        initOk = M.DiagnosticCall('RaidLoader', '初始化副本脚本', function()
                            script.Init(M)
                        end, { file = fileName, mapID = script.MapId })
                    end
                end
                if initOk then
                    loadedScripts[script.MapId] = script
                    M.Debug('   加载副本脚本：' .. fileName .. '成功')
                    cnter = cnter + 1
                else
                    failedFiles[#failedFiles + 1] = fileName
                end
            end
        end
        if preserveCurrentState then
            local reloadedCurrent = loadedScripts[currentMapId]
            if reloadedCurrent ~= nil then
                -- 手动热重载只替换函数实现，不触发 OnLeave/OnEnter，保留当前机制进度。
                releaseRaidResources()
                M.CurRaidScript = reloadedCurrent
            else
                -- 当前副本脚本加载失败时继续使用旧实例，便于修正代码后再次重载。
                loadedScripts[currentMapId] = previousCurrent
                M.CurRaidScript = previousCurrent
            end
        end
        raidScript = loadedScripts
        table.sort(failedFiles)
        M.RaidLoadFailures = failedFiles
        local allLoaded = #failedFiles == 0
        M.Diagnostic(allLoaded and 'INFO' or 'ERROR', 'RaidLoader',
                isReload and '副本脚本热重载完成' or '副本脚本加载完成', {
                    failed = #files - cnter,
                    loaded = cnter,
                    total = #files,
                }, isReload and 'reload_complete' or 'initial_complete')
        if isReload then
            if allLoaded then
                M.InfoNoLog('重载副本脚本成功.')
            else
                M.InfoNoLog('重载副本脚本失败, 部分脚本未能正确加载.')
            end
        end
        return allLoaded, failedFiles
    end
    M.RaidMapCheck = function(mapId)
        if mapId == nil then mapId = Player and Player.localmapid end
        local nextScript = raidScript and raidScript[mapId] or nil
        if M.CurRaidScript == nextScript then
            return
        end
        leaveCurrentRaid()
        if nextScript ~= nil then
            enterRaid(nextScript)
        end
    end

    M.OnRaidUpdate = function(mapId, p1Timing)
        if mapId == nil then mapId = Player and Player.localmapid end
        -- 离本后仍会更新地图；宿主暂时拒绝时继续尝试解除旧锁。
        if releaseRetryAt and TimeSince(releaseRetryAt) >= 250 then releaseRaidResources() end
        local currentScript = raidScript and raidScript[mapId] or nil
        if M.CurRaidScript ~= currentScript then
            M.RaidMapCheck(mapId)
        end
        local update = M.CurRaidScript and M.CurRaidScript.Update
        if type(update) == 'function' then
            if p1Timing and mapId == 1363 then
                update(p1Timing)
            else
                update()
            end
        end
        -- 小工具扩展
        local tools = raidScript and raidScript[-1]
        if tools and type(tools.Update) == 'function' then
            tools.Update()
        end
    end

    M.OnWipe = function()
        local currentScript = raidScript and Player and raidScript[Player.localmapid] or nil
        local current = currentScript ~= nil and currentScript == M.CurRaidScript
        if current and type(currentScript.OnWipe) == 'function' then
            M.DiagnosticCall('RaidLifecycle', '处理团灭', currentScript.OnWipe, { mapID = currentScript.MapId })
        end
        releaseRaidResources()
        if current then M.LogSystemWipe() end
    end
end
return RaidMgr
