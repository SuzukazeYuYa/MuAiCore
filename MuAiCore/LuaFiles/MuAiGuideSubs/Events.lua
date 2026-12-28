local Events = {}
--[[
===========================
    事件模块
===========================
]]
local partyLoadRetryInterval = 500
local partyLoadRetryTimeout = 15000
local p1RaidSections = { 'kickRead', 'kickDraw', 'phaseBuffRead', 'subOther', 'commonDraw', 'commonGuide', 'dispatch' }
local gradientLevels = 32

local function percentileUpper(window, fraction)
    local rank = math.ceil(window.summary.samples * fraction)
    local seen = 0
    for bucket = 0, 200 do
        seen = seen + (window.buckets[bucket] or 0)
        if seen >= rank then return bucket / 10 end
    end
    return '>20'
end

local function recordP1RaidSample(window, stage, elapsed)
    local timing = window.raidTiming
    if timing.subMs == nil then return end

    local sections = window.raidSections
    sections.kickRead, sections.kickDraw = timing.kickReadMs or 0, timing.kickDrawMs
    sections.phaseBuffRead = timing.phaseBuffReadMs or 0
    sections.subOther = math.max(0, timing.subMs - sections.kickRead - sections.kickDraw - sections.phaseBuffRead)
    sections.commonDraw, sections.commonGuide = timing.commonDrawMs, timing.commonGuideMs
    sections.dispatch = math.max(0, elapsed - timing.subMs - timing.commonDrawMs - timing.commonGuideMs)
    local summary = window.raidSummary
    summary.samples = summary.samples + 1
    if timing.kickTeamScan then summary.kickScans = summary.kickScans + 1 end
    if timing.kickCarrierScan then summary.kickCarrierScans = summary.kickCarrierScans + 1 end
    if timing.phaseBuffReadMs ~= nil then summary.phaseBuffSamples = summary.phaseBuffSamples + 1 end
    if elapsed >= summary.peakMs then
        summary.peakMs, summary.stage = elapsed, stage
        local peak = summary.peakSectionsMs or {}
        for _, section in ipairs(p1RaidSections) do peak[section] = sections[section] end
        summary.peakSectionsMs = peak
    end
    if sections.subOther > summary.subOtherPeakMs then
        summary.subOtherPeakMs, summary.subOtherStage = sections.subOther, stage
    end
    if elapsed > 3 then
        summary.over3ms = summary.over3ms + 1
        local longest, cost = p1RaidSections[1], sections[p1RaidSections[1]]
        for i = 2, #p1RaidSections do
            local section = p1RaidSections[i]
            if sections[section] > cost then longest, cost = section, sections[section] end
        end
        summary.slowest[longest] = summary.slowest[longest] + 1
    end
end

local function recordStageSample(window, stage, start, beforeRaid, afterRaid, beforeTarget, afterTarget, finish)
    local total = finish - start
    local summary = window.summary
    summary.samples = summary.samples + 1
    local bucket = math.max(0, math.min(201, math.ceil(total * 10)))
    window.buckets[bucket] = (window.buckets[bucket] or 0) + 1
    local prep, raid, target = beforeRaid - start, afterRaid - beforeRaid, afterTarget - beforeTarget
    local other = (beforeTarget - afterRaid) + (finish - afterTarget)
    if total >= summary.peakMs then
        summary.peakMs, summary.stage = total, stage
        summary.prepMs, summary.raidMs, summary.targetMs, summary.otherMs = prep, raid, target, other
    end
    if total > 3 then
        summary.over3ms = summary.over3ms + 1
        if total > 5 then summary.over5ms = summary.over5ms + 1 end
        local longest = math.max(prep, raid, target, other)
        if longest == prep then summary.slowPrep = summary.slowPrep + 1
        elseif longest == raid then summary.slowRaid = summary.slowRaid + 1
        elseif longest == target then summary.slowTarget = summary.slowTarget + 1
        else summary.slowOther = summary.slowOther + 1 end
    end
end

---@param M MuAiGuide
Events.init = function(M)
    local lastMap, lastJob, partyLoadRetry
    local lastBattleTime = 0
    local curState = FFXIV_Common_BotRunning
    local rangeStyles = {}

    -- 每个副本阶段从第一帧开始抽取 1/8，阶段结束才写汇总。
    local stageWindow
    local summaryNumber = 0

    local function writePerformanceSummary(name, message, summary, key)
        local ok, err = pcall(M.Diagnostic, 'INFO', name, message, summary, key)
        if not ok and type(d) == 'function' then
            d('[MuAiCore][' .. name .. '] 写入抽样汇总失败：' .. tostring(err))
        end
    end

    local function finishStageSample(reason)
        local window = stageWindow
        if window == nil then return end
        stageWindow = nil
        local summary = window.summary
        if summary.samples > 0 then
            -- 同一阶段在短时间重开且计时相同，也应写出各自的汇总。
            summaryNumber = summaryNumber + 1
            summary.summaryNumber = summaryNumber
            summary.endReason = reason
            summary.p95UpperMs = percentileUpper(window, 0.95)
            summary.p99UpperMs = percentileUpper(window, 0.99)
            writePerformanceSummary('RaidPerformance', '副本阶段引导更新抽样', summary,
                    'update_summary_' .. summary.mapId .. '_' .. summary.phase)
        end
        local details = window.raidSummary
        if details and details.samples > 0 then
            details.summaryNumber = summaryNumber
            details.endReason = reason
            writePerformanceSummary('P1RaidPerformance', '妖星 P1 副本更新分段抽样', details, 'p1_raid_summary')
        end
    end

    local function beginStageSample()
        local raid = M.CurRaidScript
        local phase, stage, pull
        if raid and raid.GetPerformanceStage and type(PerfClock) == 'function' then
            phase, stage, pull = raid.GetPerformanceStage()
        end
        local window = stageWindow
        if window and (raid ~= window.raid or phase ~= window.summary.phase or pull ~= window.pull) then
            finishStageSample('stage-change')
            window = nil
        end
        if not phase then return end
        if not window then
            window = {
                raid = raid, pull = pull, frames = 0, buckets = {},
                summary = {
                    mapId = raid.MapId, raid = raid.NameCN, phase = phase,
                    samples = 0, over3ms = 0, over5ms = 0, peakMs = 0,
                    slowPrep = 0, slowRaid = 0, slowTarget = 0, slowOther = 0,
                },
            }
            if raid.MapId == 1363 and phase == 'P1' then
                window.raidTiming, window.raidSections = {}, {}
                window.raidSummary = {
                    mapId = raid.MapId, phase = phase,
                    samples = 0, kickScans = 0, kickCarrierScans = 0, phaseBuffSamples = 0,
                    over3ms = 0, peakMs = 0, subOtherPeakMs = 0, slowest = {},
                }
                for _, section in ipairs(p1RaidSections) do window.raidSummary.slowest[section] = 0 end
            end
            stageWindow = window
        end
        window.frames = window.frames + 1
        if window.frames % 8 == 1 then
            local timing = window.raidTiming
            if timing then
                timing.subMs, timing.kickReadMs, timing.kickDrawMs, timing.phaseBuffReadMs = nil, nil, 0, nil
                timing.kickTeamScan, timing.kickCarrierScan = nil, nil
            end
            return PerfClock(), stage, window, timing
        end
    end

    local loadParty = function(mapId)
        local ready, count = M.LoadParty(nil, mapId)
        if ready then
            partyLoadRetry = nil
            return
        end
        local now = Now()
        partyLoadRetry = {
            mapId = mapId,
            count = count,
            startedAt = now,
            lastAttemptAt = now,
        }
    end

    local retryPartyLoad = function(mapId)
        local retry = partyLoadRetry
        if retry == nil then
            return
        end
        local expected = M.GetExpectedPartySize(mapId)
        if mapId ~= retry.mapId or not expected or M.IsPartyReady(expected) then
            partyLoadRetry = nil
            return
        end
        if TimeSince(retry.startedAt) >= partyLoadRetryTimeout then
            partyLoadRetry = nil
            local msg = ('小队职能初始化超时, 已识别 %d/%d 人, 请重新加载小队列表.'):format(retry.count, expected)
            M.LogOnce('Events', 'party_load_retry_timeout_' .. tostring(mapId),
                    msg, { mapId = mapId, count = retry.count, expected = expected })
            M.InfoNoLog(msg)
            return
        end
        if TimeSince(retry.lastAttemptAt) < partyLoadRetryInterval then
            return
        end
        retry.lastAttemptAt = Now()
        local ready, count = M.LoadParty(nil, mapId)
        retry.count = count
        if ready then partyLoadRetry = nil end
    end

    local doPop = function(mapId)
        loadParty(mapId)
        if M.MainUI.tabs ~= nil then
            for i = 1, 6 do
                M.MainUI.tabs.tabs[i].isselected = i == 1
            end
        end
        local popupMode = M.Config and M.Config.Main and tonumber(M.Config.Main.RosterPopupMode) or 1
        -- 弹出方式选项：1=小队列表独立小窗，2=完整主界面（直接弹完整界面也重置到小队列表页）
        if popupMode == 2 or not M.RosterWindow then
            if M.RosterWindow then M.RosterWindow.open = false end
            M.OpenUI('MainUI')
        else
            M.RosterWindow.open = true
        end
    end

    local checkAndPopMainUI = function()
        M.CloseAllUI()
        local mapId = Player.localmapid
        if M.GetExpectedPartySize(mapId) and (mapId ~= 1363 or M.Config.DmuCfg.Enable) then
            doPop(mapId)
        end
    end

    local isDrawBlackListOn = function()
        return M.Config.Main.DrawBlackListEnable
                and M.Config.Main.DrawBlackList
                and table.size(M.Config.Main.DrawBlackList) > 0
    end

    --- 绘图黑名单控制
    local disableDrawCheck = function(previousMap)
        if isDrawBlackListOn() then
            if previousMap ~= Player.localmapid then
                if table.contains(M.Config.Main.DrawBlackList, Player.localmapid) then
                    M.InfoNoLog("进入绘制黑名单区域, MoogleTelegraphs的[敌人范围]已关闭.")
                    MoogleTelegraphs.Settings.DrawEnemyAoE = false
                elseif table.contains(M.Config.Main.DrawBlackList, previousMap) then
                    M.InfoNoLog("离开绘制黑名单区域, MoogleTelegraphs的[敌人范围]已开启.")
                    MoogleTelegraphs.Settings.DrawEnemyAoE = true
                end
            end
        end
    end

    local MoogleExCheck = function(previousMap)
        if MoogleTelegraphs and MoogleTelegraphs.Settings then
            disableDrawCheck(previousMap)
            if isDrawBlackListOn()
                    and not table.contains(M.Config.Main.DrawBlackList, Player.localmapid)
                    and MoogleTelegraphs and MoogleTelegraphs.Settings
                    and MoogleTelegraphs.Settings.DrawEnemyAoE == false
            then
                MoogleTelegraphs.Settings.DrawEnemyAoE = true
                M.Info("当前已由MuAiCore管理莫古力敌人范围开关, 检测MoogleTelegraphs的[敌人范围]被关闭, 已将其恢复到开启状态.")
            end
        end
    end

    -- 各调用点独立缓存画笔，渐变只使用固定的透明度档位。
    local function getRangeDrawer(key, color, opacity, width)
        local r, g, b, a = color.r, color.g, color.b, color.a
        local shapeDrawer = Argus2.ShapeDrawer
        local style = rangeStyles[key]
        if style == nil or style.r ~= r or style.g ~= g or style.b ~= b or style.a ~= a
                or style.width ~= width or style.factory ~= shapeDrawer.new then
            style = {
                r = r, g = g, b = b, a = a, width = width, factory = shapeDrawer.new,
                fill = GUI:ColorConvertFloat4ToU32(r, g, b, 0), drawers = {},
            }
            rangeStyles[key] = style
        end
        local drawer = style.drawers[opacity]
        if drawer == nil then
            local outline = GUI:ColorConvertFloat4ToU32(r, g, b, a * opacity / gradientLevels)
            drawer = shapeDrawer:new(style.fill, style.fill, style.fill, outline, width)
            style.drawers[opacity] = drawer
        end
        return drawer
    end

    local function drawAttackRange(insideKey, outsideKey, targetPos, targetRadius, extraRange, distance, maxRange,
            inside, outside, width, alwaysShow)
        local deltaDistance = distance - targetRadius + extraRange
        local minRange = maxRange - 1.5
        local key, color, opacity
        if deltaDistance >= maxRange then
            key, color, opacity = outsideKey, outside, gradientLevels
        elseif alwaysShow or deltaDistance >= minRange then
            key, color = insideKey, inside
            local ratio = alwaysShow and 1 or math.min(1, deltaDistance - minRange)
            opacity = math.floor(ratio * gradientLevels + 0.5)
        else
            return
        end
        if color == nil or type(color.a) ~= 'number' or width == nil then return end
        local drawer = getRangeDrawer(key, color, opacity, width)
        drawer:addCircle(targetPos.x, targetPos.y, targetPos.z, targetRadius - extraRange + maxRange)
    end

    local function drawAttackRanges(player)
        if player == nil then return end
        local main = M.Config.Main
        local settings = main.AttackRangeReplace and MoogleTelegraphs and MoogleTelegraphs.Settings
        local colors, thickness
        if settings then
            colors, thickness = settings.outlineRGB, settings.outlineThickness
        end
        local replace = colors and colors.rangeInside and colors.rangeOutside and thickness and thickness.range
        local playerRadius = main.AttackRangeHelper and (player.hitradius or player.hitRadius)
        local extraRange = playerRadius and playerRadius - 0.5
        local helper = extraRange and math.abs(extraRange) > 0.001
        if not replace and not helper then return end
        local playerPos = player.pos
        if playerPos == nil then return end

        local target = TensorCore.mGetTarget()
        if target == nil or not target.attackable then return end
        local targetPos = target.pos
        if targetPos == nil then return end
        local lowerRadius, upperRadius = target.hitradius, target.hitRadius
        if lowerRadius == nil and upperRadius == nil then return end
        replace = replace and target.type ~= 1
        if not replace and not helper then return end

        local distance = TensorCore.getDistance2d(playerPos, targetPos)
        local job = player.job
        local maxRange = (M.IsTank(job) or M.IsMelee(job)) and 3.5 or 25.5
        if helper then
            drawAttackRange('helperInside', 'helperOutside', targetPos, lowerRadius or upperRadius, extraRange, distance, maxRange,
                    main.InRangeColor, main.OutRangeColor, main.LineSize)
        end
        if replace then
            settings.DrawAttackRange = false
            drawAttackRange('replaceInside', 'replaceOutside', targetPos, upperRadius or lowerRadius, 0, distance, maxRange,
                    colors.rangeInside, colors.rangeOutside, thickness.range, settings.AlwaysShowAttackRange)
        end
    end

    local checkHotKeyPress = function()
        if GUI:IsKeyDown(M.Config.Main.KeyBindFirst)
                and GUI:IsKeyPressed(M.Config.Main.KeyBindSecond)
        then
            local popupMode = M.Config and M.Config.Main and tonumber(M.Config.Main.RosterPopupMode) or 1
            local roster = M.RosterWindow
            -- 弹出方式选项：1=小队列表独立小窗，2=完整主界面（打开完整界面时切回小队列表页）
            if popupMode == 2 or not roster then
                if M.MainUI.open then
                    M.MainUI.open = false
                else
                    if roster then roster.open = false end
                    if M.MainUI.tabs ~= nil then
                        for i = 1, 6 do
                            M.MainUI.tabs.tabs[i].isselected = i == 1
                        end
                    end
                    M.MainUI.open = true
                end
            elseif roster.open then
                roster.open = false
            else
                M.MainUI.open = false
                roster.open = true
            end
        end
    end

    local onMapChange = function(previousMap)
        if Player.localmapid ~= nil then
            finishStageSample('map-change')
            partyLoadRetry = nil
            lastBattleTime = 0
            if M.RememberParty ~= nil then
                M.RememberParty('map-change')
            end
            M.Party = nil
            M.SelfPos = nil
            checkAndPopMainUI()
            M.RaidMapCheck()
            --M.MultiGuide.onMapChange()
            MoogleExCheck(previousMap)
            M.inArr = nil
            --MuAiGuide.Info("地图发生改变，当前地图为：" .. Player.localmapid)
        end
    end

    local onWipeCheck = function()
        if TensorReactions_CurrentCombatTimer ~= nil and TensorReactions_CurrentCombatTimer ~= 0 then
            if lastBattleTime ~= TensorReactions_CurrentCombatTimer then
                if lastBattleTime == nil
                        or lastBattleTime == 0
                        or TensorReactions_CurrentCombatTimer < lastBattleTime
                then
                    M.LogSystemInit()
                end
                lastBattleTime = TensorReactions_CurrentCombatTimer
            end
        else
            if lastBattleTime ~= nil and lastBattleTime ~= 0 then
                lastBattleTime = 0
                finishStageSample('wipe')
                M.Debug('团灭')
                M.OnWipe()
                if M.FlushDiagnosticLogs then M.FlushDiagnosticLogs() end
            end
        end
    end

    local onPlayerChangeJob = function()
        M.FruMitigation.ChangeJob()
        M.DumCfgJobChange()
    end

    local onMapChangeCheck = function(player, clearFrame)
        if not Player then return 0 end
        -- 稳定帧复用当前快照，切图边界和只有宿主代理的环境走直接观察。
        if player and player ~= Player and type(IsLoading) == 'function' then
            local snapshotMap = player.localmapid
            if snapshotMap and snapshotMap ~= 0 and snapshotMap == lastMap and not IsLoading() then
                return snapshotMap
            end
        end
        local mapId = Player.localmapid
        if mapId and mapId ~= 0 and lastMap ~= mapId then
            clearFrame()
            local previousMap = lastMap
            lastMap = mapId
            if M.DiagnosticCall then
                M.DiagnosticCall('Events', '切换地图', function() onMapChange(previousMap) end, { mapId = mapId })
            else
                onMapChange(previousMap)
            end
            lastMap = Player and Player.localmapid or mapId
            return lastMap or 0, true
        end
        return mapId or 0
    end

    local onJobChangeCheck = function(player)
        if player == nil then
            return
        end
        local job = player.job
        if job == nil then return end
        -- 仅在战斗职业下才需要进行该处理
        if lastJob ~= job and table.contains(M.JobIds, job) then
            onPlayerChangeJob()
            if lastJob ~= nil and lastJob > 0 then
                local previousName, currentName = M.GetJobFullNameById(lastJob), M.GetJobFullNameById(job)
                M.Debug('职业切换' .. tostring(previousName) .. ' -> ' .. tostring(currentName))
            end
            lastJob = job
        end
    end

    local onBotSateChange = function()
        if not M.Config.Main.ShowBotState then
            return
        end
        if curState ~= FFXIV_Common_BotRunning then
            if FFXIV_Common_BotRunning == true then
                TensorCore.sendParsedChatMessage("/e {color:0,255,0}Minion Bot Start!{resetcolor}")
            elseif FFXIV_Common_BotRunning == false then
                TensorCore.sendParsedChatMessage("/e {color:255,0,0}Minion Bot End!{resetcolor}")
            end
            curState = FFXIV_Common_BotRunning
        end
    end
    M.FlushPerformanceSummary = finishStageSample
    local frameEntities = {}
    local frameReady, framePlayer, frameMapId

    local function playerMatchesMap(player)
        if player == nil then return false end
        if frameMapId == nil or player == Player then return true end
        local playerMap = player.localmapid
        return playerMap == nil or playerMap == frameMapId
    end

    local function cacheFramePlayer(player)
        if not frameReady or not playerMatchesMap(player) then return end
        framePlayer = player
        local id = player.id
        if type(id) == 'number' and id > 0 and id < math.huge then frameEntities[id] = player end
    end

    M.GetFramePlayer = function()
        if frameReady and framePlayer then return framePlayer end
        local player = TensorCore.mGetPlayer()
        cacheFramePlayer(player)
        return player
    end

    -- 调用方只读快照；圆点专用的轻量查询结果不写入完整实体缓存。
    M.GetFrameEntity = function(id, resolve)
        if id == nil or id ~= id then return nil end
        local entity = frameReady and frameEntities[id] or nil
        if resolve then return resolve(id, entity) end
        if entity then return entity end
        entity = TensorCore.mGetEntity(id)
        if frameReady and entity then frameEntities[id] = entity end
        return entity
    end

    local function clearFrame()
        frameReady, framePlayer, frameMapId = nil, nil, nil
        for id in pairs(frameEntities) do frameEntities[id] = nil end
    end

    local function frameError(err)
        clearFrame()
        if type(err) == 'string' and debug and type(debug.traceback) == 'function' then
            return debug.traceback(err, 2)
        end
        return err
    end

    local function update()
        if MuAiGuide == nil then
            return
        end
        local started, stage, window, raidTiming
        if stageWindow or M.CurRaidScript then
            started, stage, window, raidTiming = beginStageSample()
        end
        M.CheckMenuMember()
        M.CheckArgusRegister()
        checkHotKeyPress()
        local player = M.GetFramePlayer()
        local mapId, changed = onMapChangeCheck(player, clearFrame)
        if mapId == 0 then clearFrame() end
        retryPartyLoad(mapId)
        if changed then player = TensorCore.mGetPlayer() end
        -- 已知仍属于旧地图的快照不进入缓存，下次查询仍能读到新玩家。
        frameMapId, frameReady = mapId, mapId ~= 0
        cacheFramePlayer(player)
        onJobChangeCheck(framePlayer or Player)
        local beforeRaid = started and PerfClock()
        M.OnRaidUpdate(mapId, raidTiming)
        local afterRaid = started and PerfClock()
        drawAttackRanges(framePlayer or Player)
        onWipeCheck()
        local beforeTarget = started and PerfClock()
        M.DrawTargetPos()
        if type(M.DrawConePreViewFrame) == 'function' then M.DrawConePreViewFrame() end
        local afterTarget = started and PerfClock()
        M.DrawAllLink()
        M.CheckNeedReload()
        if type(M.TickSponsors) == 'function' then M.TickSponsors() end
        onBotSateChange()
        if started and stageWindow == window and mapId == window.summary.mapId and M.CurRaidScript == window.raid then
            local finish = PerfClock()
            local phase, _, pull = window.raid.GetPerformanceStage()
            if phase == window.summary.phase and pull == window.pull then
                recordStageSample(window, stage, started, beforeRaid, afterRaid, beforeTarget, afterTarget, finish)
                if raidTiming then recordP1RaidSample(window, stage, afterRaid - beforeRaid) end
            end
        end
    end

    M.Update = function()
        local ok, err = xpcall(update, frameError)
        if not ok then error(err, 0) end
        clearFrame()
        if M.FlushDiagnosticLogsIfDue then M.FlushDiagnosticLogsIfDue() end
    end
end
return Events
