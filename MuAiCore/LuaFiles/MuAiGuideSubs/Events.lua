local Events = {}
--[[
===========================
    事件模块
===========================
]]
local lastMap, lastJob
local autoPopMap = { 887, 968, 1238, 1122, 1325, 1327, 1317, 1363 }
local partyLoadRetry
local partyLoadRetryInterval = 500
local partyLoadRetryTimeout = 15000
---@type MuAiGuide
local MG
local lastBattleTime = 0
local curState = FFXIV_Common_BotRunning
local rangeStyles

-- 每个副本阶段从第一帧开始抽取 1/8，阶段结束才写汇总。
local stageWindow
local summaryNumber = 0
local p1RaidSections = { 'kickRead', 'kickDraw', 'phaseBuffRead', 'subOther', 'commonDraw', 'commonGuide', 'dispatch' }

local function writePerformanceSummary(name, message, summary, key)
    local ok, err = pcall(MG.Diagnostic, 'INFO', name, message, summary, key)
    if not ok and type(d) == 'function' then
        d('[MuAiCore][' .. name .. '] 写入抽样汇总失败：' .. tostring(err))
    end
end

local function percentileUpper(window, fraction)
    local rank = math.ceil(window.summary.samples * fraction)
    local seen = 0
    for bucket = 0, 200 do
        seen = seen + (window.buckets[bucket] or 0)
        if seen >= rank then return bucket / 10 end
    end
    return '>20'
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
    local raid = MG.CurRaidScript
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
    local bucket = math.min(201, math.ceil(total * 10))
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

local isPartyReady = function()
    local count = MG.GetPartyCnt()
    return (count == 4 or count == 8) and MG.SelfPos ~= nil
end

local loadParty = function()
    MG.LoadParty()
    if isPartyReady() then
        partyLoadRetry = nil
        return
    end
    local now = Now()
    partyLoadRetry = {
        mapId = Player.localmapid,
        startedAt = now,
        lastAttemptAt = now,
    }
end

local retryPartyLoad = function(mapId)
    local retry = partyLoadRetry
    if retry == nil then
        return
    end
    if mapId ~= retry.mapId or not table.contains(autoPopMap, mapId) then
        partyLoadRetry = nil
        return
    end
    if isPartyReady() then
        partyLoadRetry = nil
        return
    end
    if TimeSince(retry.startedAt) >= partyLoadRetryTimeout then
        partyLoadRetry = nil
        MG.LogOnce('Events', 'party_load_retry_timeout_' .. tostring(retry.mapId),
                '进入副本后小队职能初始化超时', { mapId = retry.mapId })
        return
    end
    if TimeSince(retry.lastAttemptAt) < partyLoadRetryInterval then
        return
    end
    retry.lastAttemptAt = Now()
    local members = MG.GetPartyPlayers()
    local memberCount = table.size(members or {})
    if memberCount ~= 4 and memberCount < 8 then
        return
    end
    MG.LoadParty()
    if isPartyReady() then
        partyLoadRetry = nil
    end
end

local doPop = function()
    loadParty()
    if MG.MainUI.tabs ~= nil then
        for i = 1, 6 do
            MG.MainUI.tabs.tabs[i].isselected = i == 1
        end
    end
    MG.OpenUI("MainUI")
end

local checkAndPopMainUI = function()
    MG.CloseAllUI()
    if table.contains(autoPopMap, Player.localmapid) then
        if Player.localmapid == 1363 then
            -- 绝妖星
            if MG.Config.DmuCfg.Enable then
                doPop()
            end
        else
            doPop()
        end
    end
end

local isDrawBlackListOn = function()
    return MG.Config.Main.DrawBlackListEnable
            and MG.Config.Main.DrawBlackList
            and table.size(MG.Config.Main.DrawBlackList) > 0
end

--- 绘图黑名单控制
local disableDrawCheck = function()
    if isDrawBlackListOn() then
        if lastMap ~= Player.localmapid then
            if table.contains(MG.Config.Main.DrawBlackList, Player.localmapid) then
                MG.InfoNoLog("进入绘制黑名单区域，MoogleTelegraphs的[敌人范围]已关闭。")
                MoogleTelegraphs.Settings.DrawEnemyAoE = false
            elseif table.contains(MG.Config.Main.DrawBlackList, lastMap) then
                MG.InfoNoLog("离开绘制黑名单区域，MoogleTelegraphs的[敌人范围]已开启。")
                MoogleTelegraphs.Settings.DrawEnemyAoE = true
            end
        end
    end
end

local MoogleExCheck = function()
    if MoogleTelegraphs and MoogleTelegraphs.Settings then
        disableDrawCheck()
        if isDrawBlackListOn()
                and not table.contains(MG.Config.Main.DrawBlackList, Player.localmapid)
                and MoogleTelegraphs and MoogleTelegraphs.Settings
                and MoogleTelegraphs.Settings.DrawEnemyAoE == false
        then
            MoogleTelegraphs.Settings.DrawEnemyAoE = true
            MG.Info("当前已由MuAiCore管理莫古力敌人范围开关，检测MoogleTelegraphs的[敌人范围]被关闭，已将其恢复到开启状态。")
        end
    end
end

-- 每个调用点的内外圈独占样式。渐变透明度按原有 U32 颜色复用。
local function getRangeDrawer(key, color, alpha, width)
    local r, g, b = color.r, color.g, color.b
    local shapeDrawer = Argus2.ShapeDrawer
    local style = rangeStyles[key]
    if style == nil or style.r ~= r or style.g ~= g or style.b ~= b
            or style.width ~= width or style.factory ~= shapeDrawer.new then
        style = {
            r = r, g = g, b = b, width = width, factory = shapeDrawer.new,
            fill = GUI:ColorConvertFloat4ToU32(r, g, b, 0), outlines = {},
        }
        rangeStyles[key] = style
    end
    local outline = GUI:ColorConvertFloat4ToU32(r, g, b, alpha)
    local drawer = style.outlines[outline]
    if drawer == nil then
        drawer = shapeDrawer:new(style.fill, style.fill, style.fill, outline, width)
        style.outlines[outline] = drawer
    end
    return drawer
end

local attackRangeReMake = function(player)
    if not MG.Config.Main.AttackRangeReplace
            or MoogleTelegraphs == nil or MoogleTelegraphs.Settings == nil
            or player == nil or player.pos == nil
    then
        return
    end
    local curTarget = TensorCore.mGetTarget()
    if curTarget == nil or not curTarget.attackable or curTarget.type == 1 then
        return
    end
    MoogleTelegraphs.Settings.DrawAttackRange = false
    local targetPos = curTarget.pos
    local hitRange = curTarget.hitRadius or curTarget.hitradius
    if targetPos == nil or hitRange == nil then return end
    local curDistance = TensorCore.getDistance2d(player.pos, targetPos)
    local deltaDistance = curDistance - hitRange
    local alpha, color
    local radius
    local maxRange
    local job = player.job
    if not MG.IsTank(job) and not MG.IsMelee(job) then
        maxRange = 25.5
    else
        maxRange = 3.5
    end
    radius = hitRange + maxRange
    local minRange = maxRange - 1.5
    local inSideColor = MoogleTelegraphs.Settings.outlineRGB.rangeInside
    local outSideColor = MoogleTelegraphs.Settings.outlineRGB.rangeOutside
    if MoogleTelegraphs.Settings.AlwaysShowAttackRange then
        if deltaDistance >= maxRange then
            alpha = outSideColor.a
            color = outSideColor
        else
            alpha = inSideColor.a
            color = inSideColor
        end
    else
        if deltaDistance >= maxRange then
            alpha = outSideColor.a
            color = outSideColor
        elseif deltaDistance >= minRange then
            local sub = deltaDistance - minRange
            if sub < 1 then
                alpha = inSideColor.a * sub
            else
                alpha = inSideColor.a
            end
            color = inSideColor
        else
            return
        end
    end
    local key = deltaDistance >= maxRange and 'replaceOutside' or 'replaceInside'
    local drawer = getRangeDrawer(key, color, alpha, MoogleTelegraphs.Settings.outlineThickness.range)
    drawer:addCircle(targetPos.x, targetPos.y, targetPos.z, radius)
end

local attackRangeHackHelper = function(player)
    if not MG.Config.Main.AttackRangeHelper or player == nil or player.pos == nil then
        return
    end
    local hitRadius = player.hitradius or player.hitRadius
    if hitRadius == nil then return end
    local addRange = hitRadius - 0.5
    if math.abs(addRange) <= 0.001 then
        return
    end
    local curTarget = TensorCore.mGetTarget()
    if curTarget == nil or not curTarget.attackable then
        return
    end
    local targetPos = curTarget.pos
    local targetRadius = curTarget.hitradius or curTarget.hitRadius
    if targetPos == nil or targetRadius == nil then return end
    local curDistance = TensorCore.getDistance2d(player.pos, targetPos)
    local deltaDistance = curDistance - targetRadius + addRange
    local alpha, color, radius, maxRange
    local job = player.job
    if not MG.IsTank(job) and not MG.IsMelee(job) then
        maxRange = 25.5
    else
        maxRange = 3.5
    end
    radius = targetRadius - addRange + maxRange
    local minRange = maxRange - 1.5
    if deltaDistance >= maxRange then
        alpha = MG.Config.Main.OutRangeColor.a
        color = MG.Config.Main.OutRangeColor
    elseif deltaDistance >= minRange then
        local sub = deltaDistance - minRange
        if sub < 1 then
            alpha = MG.Config.Main.InRangeColor.a * sub
        else
            alpha = MG.Config.Main.InRangeColor.a
        end
        color = MG.Config.Main.InRangeColor
    else
        return
    end
    local key = deltaDistance >= maxRange and 'helperOutside' or 'helperInside'
    local drawer = getRangeDrawer(key, color, alpha, MG.Config.Main.LineSize)
    drawer:addCircle(targetPos.x, targetPos.y, targetPos.z, radius)
end

local checkHotKeyPress = function()
    if GUI:IsKeyDown(MG.Config.Main.KeyBindFirst)
            and GUI:IsKeyPressed(MG.Config.Main.KeyBindSecond)
    then
        MG.MainUI.open = not MG.MainUI.open
    end
end

local onMapChange = function()
    if Player.localmapid ~= nil then
        finishStageSample('map-change')
        partyLoadRetry = nil
        lastBattleTime = 0
        if MG.RememberParty ~= nil then
            MG.RememberParty('map-change')
        end
        MG.Party = nil
        MG.SelfPos = nil
        checkAndPopMainUI()
        MG.RaidMapCheck()
        --MG.MultiGuide.onMapChange()
        MoogleExCheck()
        MG.inArr = nil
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
                MG.LogSystemInit()
            end
            lastBattleTime = TensorReactions_CurrentCombatTimer
        end
    else
        if lastBattleTime ~= nil and lastBattleTime ~= 0 then
            lastBattleTime = 0
            finishStageSample('wipe')
            MG.Debug('团灭')
            MG.OnWipe()
        end
    end
end

local onPlayerChangeJob = function()
    MG.FruMitigation.ChangeJob()
    MG.DumCfgJobChange()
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
        onMapChange()
        lastMap = Player and Player.localmapid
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
    if lastJob ~= job and table.contains(MG.JobIds, job) then
        onPlayerChangeJob()
        if lastJob ~= nil and lastJob > 0 then
            MG.Debug('职业切换' .. MG.GetJobFullNameById(lastJob) .. ' -> ' .. MG.GetJobFullNameById(Player.job))
        end
        lastJob = Player.job
    end
end

local onBotSateChange = function()
    if not MG.Config.Main.ShowBotState then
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
---@param M MuAiGuide
Events.init = function(M)
    rangeStyles = {}
    M.FlushPerformanceSummary = finishStageSample
    local frameEntities = {}
    local frameReady, framePlayer, frameMapId

    local function playerMatchesMap(player)
        if player == nil then return false end
        if frameMapId == nil or player == Player then return true end
        local playerMap = player.localmapid
        return playerMap == nil or playerMap == frameMapId
    end

    M.GetFramePlayer = function()
        if frameReady and framePlayer then return framePlayer end
        local player = TensorCore.mGetPlayer()
        if frameReady and playerMatchesMap(player) then framePlayer = player end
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
        if MG == nil then
            MG = MuAiGuide
        end
        local started, stage, window, raidTiming
        if stageWindow or MG.CurRaidScript then
            started, stage, window, raidTiming = beginStageSample()
        end
        if MG.NativeCore then MG.NativeCore.update() end
        MG.CheckMenuMember()
        MG.CheckArgusRegister()
        checkHotKeyPress()
        local player = M.GetFramePlayer()
        local mapId, changed = onMapChangeCheck(player, clearFrame)
        if mapId == 0 then clearFrame() end
        retryPartyLoad(mapId)
        if changed then player = TensorCore.mGetPlayer() end
        -- 已知仍属于旧地图的快照不进入缓存，下次查询仍能读到新玩家。
        frameMapId, frameReady = mapId, mapId ~= 0
        framePlayer = frameReady and playerMatchesMap(player) and player or nil
        onJobChangeCheck(Player and (player or Player))
        local beforeRaid = started and PerfClock()
        MG.OnRaidUpdate(mapId, raidTiming)
        local afterRaid = started and PerfClock()
        local rangePlayer = framePlayer or Player
        attackRangeHackHelper(rangePlayer)
        attackRangeReMake(rangePlayer)
        onWipeCheck()
        local beforeTarget = started and PerfClock()
        MG.DrawTargetPos()
        local afterTarget = started and PerfClock()
        MG.DrawAllLink()
        MG.CheckNeedReload()
        onBotSateChange()
        if started and stageWindow == window and mapId == window.summary.mapId and MG.CurRaidScript == window.raid then
            local finish = PerfClock()
            local phase, _, pull = window.raid.GetPerformanceStage()
            if phase == window.summary.phase and pull == window.pull then
                recordStageSample(window, stage, started, beforeRaid, afterRaid, beforeTarget, afterTarget, finish)
                if raidTiming then recordP1RaidSample(window, stage, afterRaid - beforeRaid) end
            end
        end
    end

    M.Update = function()
        frameReady = true
        local ok, err = xpcall(update, frameError)
        if not ok then error(err, 0) end
        clearFrame()
    end
end
return Events
