local MultiGuide = {}
--[[
===========================
    多重指路数据模块
===========================
]]
--- 支持指导逻辑的副本，无法设置 
local mapsIds = { 1363 }
---@param M MuAiGuide
MultiGuide.init = function(M)
    local playerData = {}
    M.MultiGuide = {
        enable = false,
        maps = mapsIds,
        players = {},
    }

    local function memberIdentity(member)
        local contentId = member.contentid or member.contentID or member.contentId or member.ContentID
        if contentId ~= nil and tostring(contentId) ~= '' and tonumber(contentId) ~= 0 then
            return 'cid:' .. tostring(contentId)
        end
        if member.name ~= nil and member.name ~= '' then
            return 'name:' .. tostring(member.name)
        end
        return 'id:' .. tostring(member.id)
    end

    local function selectedPlayer(member)
        return { obj = member, identity = memberIdentity(member) }
    end

    M.MultiGuide.RefreshDic = function()
        local players = {}
        M.MultiGuide.players = players
        local count = M.Party and M.GetPartyCnt()
        if count ~= 4 and count ~= 8 then return end

        -- 重进副本时实体 ID 会变，用稳定身份重新关联已选择的队员。
        local byIdentity = {}
        for _, player in pairs(playerData) do
            local identity = player.identity
            if byIdentity[identity] == nil then
                byIdentity[identity] = player
            else
                byIdentity[identity] = false
            end
        end
        -- 只有两边的身份都唯一时，才允许换用新实体 ID。
        local unique = {}
        local identities = {}
        for job, member in pairs(M.Party) do
            local identity = memberIdentity(member)
            identities[job] = identity
            if unique[identity] == nil then
                unique[identity] = true
            else
                unique[identity] = false
            end
        end
        local main = M.Config.Main
        local refreshed = {}
        for job, member in pairs(M.Party) do
            local id, identity = member.id, identities[job]
            local player = playerData[id]
            if not player or player.identity ~= identity then
                player = unique[identity] and byIdentity[identity]
            end
            if id ~= nil and player then
                player.obj = member
                if job == M.SelfPos then
                    player.color = main.GuideColor
                else
                    player.color = main.MultiColor[job]
                end
                players[job], refreshed[id] = player, player
            end
        end
        playerData = refreshed
    end

    --- Multiplayer初始化玩家列表定义
    M.MultiGuide.initList = function()
        playerData = {}
        local member = M.Party and M.Party[M.SelfPos]
        if member then
            local count, player = M.GetPartyCnt(), M.GetPlayer()
            if (count == 4 or count == 8) and player and player.id ~= nil and player.id == member.id then
                playerData[player.id] = selectedPlayer(member)
            end
        end
        M.MultiGuide.RefreshDic()
        return next(playerData) ~= nil
    end

    M.MultiGuide.isPlayerInGuide = function(id)
        return playerData[id] ~= nil
    end

    --- 添加指定职能的玩家到多人指导列表
    --- @param playerJob string 玩家职能
    M.MultiGuide.addPlayer = function(playerJob)
        if not next(playerData) and not M.MultiGuide.initList() then return end
        local player = M.Party and M.Party[playerJob]
        if not player or player.id == nil then return end
        playerData[player.id] = selectedPlayer(player)
        M.InfoNoLog(string.format('已经将[%s]加入到指导列表。', tostring(player.name)))
        M.MultiGuide.RefreshDic()
    end

    --- Multiplayer移除玩家
    --- @param playerJob string 玩家职能
    M.MultiGuide.removePlayer = function(playerJob)
        local player = M.Party and M.Party[playerJob]
        if not player or player.id == nil then return end
        playerData[player.id] = nil
        M.InfoNoLog(string.format('已经将[%s]从指导列表中移除。', tostring(player.name)))
        M.MultiGuide.RefreshDic()
    end

    --- 判断当前玩家是否在可指导地图
    M.MultiGuide.onMap = function()
        local player = TensorCore.mGetPlayer() or Player
        return player ~= nil and table.contains(mapsIds, player.localmapid)
    end

    M.MultiGuide.onMapChange = function() 
        -- 弃用
    end
    
    M.MultiGuide.onPartyChange = function()
        M.MultiGuide.enable = false
        M.MultiGuide.initList()
    end
    
    M.MultiGuide.resetAllColor = function()
        M.Config.Main.MultiColor = {
            ['MT'] = { r = 1.0, g = 0.0, b = 0.0, a = 0.5 },
            ['ST'] = { r = 1.0, g = 0.5, b = 0.0, a = 0.5 },
            ['H1'] = { r = 1.0, g = 1.0, b = 0.0, a = 0.5 },
            ['H2'] = { r = 0.0, g = 1.0, b = 0.0, a = 0.5 },
            ['D1'] = { r = 0.0, g = 1.0, b = 1.0, a = 0.5 },
            ['D2'] = { r = 0.0, g = 0.0, b = 1.0, a = 0.5 },
            ['D3'] = { r = 0.2, g = 0.0, b = 0.5, a = 0.5 },
            ['D4'] = { r = 1.0, g = 0.3, b = 0.7, a = 0.5 }
        }
        M.MultiGuide.RefreshDic()
    end
    M.MultiGuide.Count = function()
        return table.size(playerData)
    end
end
return MultiGuide
