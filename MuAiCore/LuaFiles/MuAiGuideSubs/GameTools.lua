local GameTools = {}
---@param M MuAiGuide
GameTools.init = function(M)
    -- 私有职能表固定不变，直接按 ID 查询；公开的 JobIds 仍保留原顺序和修改语义。
    local jobRoles = {
        [19] = 'tank', [21] = 'tank', [32] = 'tank', [37] = 'tank',
        [24] = 'healer', [28] = 'healer', [33] = 'healer', [40] = 'healer',
        [20] = 'melee', [22] = 'melee', [30] = 'melee', [34] = 'melee', [39] = 'melee', [41] = 'melee',
        [31] = 'range', [23] = 'range', [38] = 'range',
        [25] = 'magic', [27] = 'magic', [35] = 'magic', [42] = 'magic',
    }
    M.JobIds = {
        19, 21, 32, 37,
        24, 33, 40, 28,
        34, 20, 22, 30, 39, 41,
        31, 23, 38,
        27, 42, 25, 35
    }

    local JobName = {
        '骑士', '战士', '黑骑', '绝枪',
        '白魔', '占星', '贤者', '学者',
        '武士', '武僧', '龙骑', '忍者', '镰刀', '蝰蛇',
        '机工', '诗人', '舞者',
        '召唤', '画家', '黑魔', '赤魔'
    }

    local fullJobName = {
        '骑士', '战士', '暗黑骑士', '绝枪战士',
        '白魔法师', '占星术士', '贤者', '学者',
        '武士', '武僧', '龙骑士', '忍者', '钐镰客', '蝰蛇剑士',
        '机工士', '吟游诗人', '舞者',
        '召唤师', '绘灵法师', '黑魔法师', '赤魔法师'
    }

    M.JobPosName = { 'MT', 'ST', 'H1', 'H2', 'D1', 'D2', 'D3', 'D4' }

    ---@class MuAiGuide.HeadMark 标记枚举
    M.HeadMark = {
        Attack1 = 1, Attack2 = 2, Attack3 = 3, Attack4 = 4, Attack5 = 5,
        Attack6 = 15, Attack7 = 16, Attack8 = 17,
        Bind1 = 6, Bind2 = 7, Bind3 = 8,
        Stop1 = 9, Stop2 = 10,
        Square = 11, Circle = 12, Cross = 13, Triangle = 14,
    }

    local headMarkNames = { [11] = '方块', [12] = '圆圈', [13] = '十字', [14] = '三角' }
    M.GetHeadMarkCN = function(mark)
        if type(mark) ~= 'number' or mark < 1 then return nil end
        if mark <= 5 then return '攻击' .. mark end
        if mark <= 8 then return '止步' .. (mark - 5) end
        if mark <= 10 then return '禁止' .. (mark - 8) end
        if mark >= 15 and mark <= 17 then return '攻击' .. (mark - 9) end
        return headMarkNames[mark]
    end

    --- 当前职业ID是否是坦克
    M.IsTank = function(job)
        return jobRoles[job] == 'tank'
    end
    --- 当前职业ID是否是治疗
    M.IsHealer = function(job)
        return jobRoles[job] == 'healer'
    end
    --- 当前职业ID是否是近战
    M.IsMelee = function(job)
        return jobRoles[job] == 'melee'
    end
    --- 当前职业ID是否是远敏
    M.IsRange = function(job)
        return jobRoles[job] == 'range'
    end
    --- 当前职业ID是否是法师职业
    M.IsMagic = function(job)
        return jobRoles[job] == 'magic'
    end
    --- 当前职业ID是否是DPS职业
    M.IsDps = function(job)
        local role = jobRoles[job]
        return role == 'melee' or role == 'range' or role == 'magic'
    end

    --- 当前物体是否是玩家
    M.IsPlayer = function(entity)
        if not entity
                or not entity.job
                or entity.type ~= 1
                or not table.contains(M.JobIds, entity.job)
        then
            return false
        end
        return true
    end

    --- 获取职业名称
    --- @param job number 职业ID
    M.GetJobNameById = function(job, jobName)
        jobName = jobName or JobName
        for i = 1, #M.JobIds, 1 do
            if M.JobIds[i] == job then
                return jobName[i]
            end
        end
    end

    M.GetJobFullNameById = function(job)
        return M.GetJobNameById(job, fullJobName)
    end

    -- 只有这些副本会在进图时自动加载小队。其他地图手动加载仍按实际人数分配。
    local partySizes = {
        [887] = 8, [968] = 8, [1122] = 8, [1238] = 8, [1363] = 8,
        [1325] = 8, [1327] = 8, [1317] = 4,
    }
    M.GetExpectedPartySize = function(mapId)
        return partySizes[mapId]
    end

    local function validMemberId(id)
        return type(id) == 'number' and id > 0 and id < 0xE0000000 and id % 1 == 0
    end

    --- 读取小队列表
    ---@return table members
    ---@return boolean replayFallback 是否走了“分组列表只有自己”的回放兜底分支
    M.GetPartyPlayers = function()
        local curPt = TensorCore.getEntityGroupList('Party') or {}
        local members, seen = {}, {}
        local function addMember(ent)
            local id = ent and ent.id
            if validMemberId(id) and not seen[id] and M.IsPlayer(ent) and ent.name and ent.name ~= '' then
                members[#members + 1] = ent
                seen[id] = true
            end
        end
        -- 回放时宿主的分组列表可能只有自己：保持旧版的宽松收集，不校验第一个条目的 id 范围和职业，
        -- 其余队员从 entityList('Party') 补齐（同样不限定 id 上限，避免回放演员被 validMemberId 过滤）。
        if #curPt == 1 then
            local selfEnt = curPt[1]
            if selfEnt ~= nil then
                local id = selfEnt.id
                if id == nil or not seen[id] then
                    members[1] = selfEnt
                    if id ~= nil then seen[id] = true end
                end
            end
            for _, ent in pairs(TensorCore.entityList('Party') or {}) do
                local id = ent and ent.id
                if ent ~= nil and (id == nil or not seen[id])
                        and M.IsPlayer(ent) and ent.name and ent.name ~= '' then
                    members[#members + 1] = ent
                    if id ~= nil then seen[id] = true end
                end
            end
            return members, true
        end
        local addSelf = #curPt == 3 or #curPt == 7
        for _, ent in pairs(curPt) do addMember(ent) end
        -- 只补到本次结果，宿主的小队列表可能被多个调用方共享。
        if addSelf then addMember(Player) end
        return members, false
    end

    local getPartyMemberKey = function(member)
        if member == nil then
            return nil
        end
        local contentId = member.contentid or member.contentID or member.contentId or member.ContentID
        if contentId ~= nil and tostring(contentId) ~= '' and tonumber(contentId) ~= 0 then
            return 'cid:' .. tostring(contentId)
        end
        if member.name ~= nil and tostring(member.name) ~= '' then
            return 'name:' .. tostring(member.name)
        end
        if member.id ~= nil then
            return 'id:' .. tostring(member.id)
        end
        return nil
    end

    local getPartyMemberPairKey = function(member)
        local key = getPartyMemberKey(member)
        if key == nil or member == nil or member.job == nil then
            return nil
        end
        return key .. '#job:' .. tostring(member.job)
    end

    local getPartyMembersSignature = function(members)
        if members == nil or table.size(members) == 0 then
            return nil
        end
        local parts = {}
        for _, member in pairs(members) do
            local pairKey = getPartyMemberPairKey(member)
            if pairKey ~= nil then
                table.insert(parts, pairKey)
            end
        end
        table.sort(parts)
        return table.concat(parts, '|'), #parts
    end

    local buildPartyMemberLookup = function(members)
        local lookup = {}
        for _, member in pairs(members or {}) do
            local pairKey = getPartyMemberPairKey(member)
            if pairKey ~= nil then
                lookup[pairKey] = lookup[pairKey] or {}
                table.insert(lookup[pairKey], member)
            end
        end
        return lookup
    end

    M.RememberParty = function(reason)
        if M.Party == nil or M.GetPartyCnt() == 0 then
            return false
        end
        local roles = {}
        local members = {}
        for _, jobPos in ipairs(M.JobPosName) do
            local member = M.Party[jobPos]
            local pairKey = getPartyMemberPairKey(member)
            if pairKey ~= nil then
                roles[jobPos] = pairKey
                table.insert(members, member)
            end
        end
        local signature, count = getPartyMembersSignature(members)
        if signature == nil or count ~= M.GetPartyCnt() then
            return false
        end
        M.PartyMemory = {
            roles = roles,
            signature = signature,
            count = count,
            selfPos = M.SelfPos,
            reason = reason,
        }
        return true
    end

    local getRememberedParty = function(members)
        local memory = M.PartyMemory
        if memory == nil or memory.signature == nil or memory.roles == nil then
            return false
        end
        local signature, count = getPartyMembersSignature(members)
        if signature == nil or signature ~= memory.signature or count ~= memory.count then
            return false
        end
        local lookup = buildPartyMemberLookup(members)
        local restored = {}
        for _, jobPos in ipairs(M.JobPosName) do
            local pairKey = memory.roles[jobPos]
            if pairKey ~= nil then
                local list = lookup[pairKey]
                if list == nil or #list == 0 then
                    return false
                end
                restored[jobPos] = table.remove(list, 1)
            end
        end
        return restored
    end

    local lightPartySlots = { 'MT', 'H1', 'D1', 'D2' }
    local preferredLightSlots = {
        tank = { 'MT' }, healer = { 'H1' },
        melee = { 'D1', 'D2' }, magic = { 'D1', 'D2' }, range = { 'D2', 'D1' },
    }
    local preferredFullSlots = {
        tank = { 'MT', 'ST' }, healer = { 'H1', 'H2' },
        melee = { 'D1', 'D2' }, range = { 'D3' }, magic = { 'D4' },
    }

    local function assignParty(members)
        local jobOrder = M.Config.Main.JobOrder
        local count = #members
        table.sort(members, function(p1, p2)
            return M.IndexOf(jobOrder, p1.job) < M.IndexOf(jobOrder, p2.job)
        end)

        local slots = count == 4 and lightPartySlots or M.JobPosName
        local preferred = count == 4 and preferredLightSlots or preferredFullSlots
        local party, assigned = {}, {}
        for i = 1, #slots do
            local member = members[i]
            local choices = preferred[jobRoles[member.job]]
            if choices then
                for _, slot in ipairs(choices) do
                    if party[slot] == nil then
                        party[slot] = member
                        assigned[member] = true
                        break
                    end
                end
            end
        end
        -- 非标准阵容先保留已分配的位置，再按队伍顺序填空位。
        local nextMember = 1
        for _, slot in ipairs(slots) do
            if party[slot] == nil then
                while assigned[members[nextMember]] do nextMember = nextMember + 1 end
                party[slot] = members[nextMember]
                nextMember = nextMember + 1
            end
        end

        return party
    end

    -- 先核对整份名单，再发布职能，避免半队覆盖上一次手动调整的站位。
    local function checkedSelfPos(party, size)
        if not party or (size ~= 4 and size ~= 8) then return end
        local slots = size == 4 and lightPartySlots or M.JobPosName
        local player = M.GetPlayer()
        local playerId = player and player.id
        local seen, selfPos = {}, nil
        for _, slot in ipairs(slots) do
            local member = party[slot]
            local id = member and member.id
            if not validMemberId(id) or seen[id] then return end
            seen[id] = true
            if id == playerId then selfPos = slot end
        end
        return selfPos
    end

    -- 回放兜底用：本地玩家 id 可能与回放演员不一致，再按 contentid / 同名同服找自己。
    local function matchSelfPos(party, size)
        if not party or (size ~= 4 and size ~= 8) then return end
        local slots = size == 4 and lightPartySlots or M.JobPosName
        local player = M.GetPlayer()
        if not player then return end
        local playerId = player.id
        local playerCid = player.contentid or player.contentID or player.contentId or player.ContentID
        local playerName, playerHome = player.name, player.homeworld
        local byIdentity
        for _, slot in ipairs(slots) do
            local member = party[slot]
            if member then
                if playerId ~= nil and member.id == playerId then return slot end
                if byIdentity == nil then
                    local cid = member.contentid or member.contentID or member.contentId or member.ContentID
                    if playerCid ~= nil and tonumber(playerCid) ~= 0 and cid == playerCid then
                        byIdentity = slot
                    elseif type(playerName) == 'string' and playerName ~= '' and member.name == playerName
                            and (playerHome == nil or member.homeworld == nil or member.homeworld == playerHome) then
                        byIdentity = slot
                    end
                end
            end
        end
        return byIdentity
    end

    M.IsPartyReady = function(size)
        if M.SelfPos == nil or M.GetPartyCnt() ~= size then return false end
        local pos = checkedSelfPos(M.Party, size) or matchSelfPos(M.Party, size)
        return pos == M.SelfPos
    end

    M.LoadParty = function(forceReset, mapId)
        local expected = M.GetExpectedPartySize(mapId or (Player and Player.localmapid))
        local members, replayFallback = M.GetPartyPlayers()
        local count = #members
        local size = expected or count
        -- 非编成地图回放时 member 可能多于 8 个，仍按满编 8 人编队。
        if replayFallback and expected == nil and count > 8 then size = 8 end
        local restored, party, selfPos
        if count == size and (size == 4 or size == 8) then
            restored = forceReset ~= true and getRememberedParty(members)
            party = restored or assignParty(members)
            selfPos = checkedSelfPos(party, size)
            if selfPos == nil and replayFallback then selfPos = matchSelfPos(party, size) end
        elseif replayFallback and ((size == 4 and count == 4) or (size == 8 and count >= 8)) then
            -- 回放兜底：旧版允许成员数多于编成人数（宿主代理 + 回放演员），assignParty 只取前 size 人；
            -- 校验失败时仍发布名单，自己找不到只影响 SelfPos，不让整份小队列表作废。
            restored = forceReset ~= true and getRememberedParty(members)
            party = restored or assignParty(members)
            selfPos = checkedSelfPos(party, size) or matchSelfPos(party, size)
        end
        if party ~= nil and selfPos == nil and replayFallback then
            M.Party, M.SelfPos = party, nil
            if restored then
                M.Debug('复用小队列表记忆：队员和职业未变化')
            else
                M.RememberParty('load')
            end
            M.MultiGuide.onPartyChange()
            return false, count
        end
        if not selfPos then
            if M.Party == nil or next(M.Party) or M.SelfPos then
                M.Party, M.SelfPos = {}, nil
                M.MultiGuide.onPartyChange()
            end
            if forceReset or not expected then
                M.InfoNoLog(('小队职能未就绪, 已识别 %d 人.'):format(count))
            end
            return false, count
        end
        M.Party, M.SelfPos = party, selfPos
        if restored then
            M.Debug('复用小队列表记忆：队员和职业未变化')
        else
            M.RememberParty('load')
        end
        if restored and M.MultiGuide.Count() > 0 then
            M.MultiGuide.RefreshDic()
        else
            M.MultiGuide.onPartyChange()
        end
        return true, count
    end

    --- 计算当前小队成员数量（可靠）
    M.GetPartyCnt = function()
        if M.Party == nil then
            return 0
        end
        local count = 0
        for _, key in ipairs(M.JobPosName) do
            if M.Party[key] ~= nil then
                count = count + 1
            end
        end
        return count
    end

    --- 计算自己当前的职能
    M.GetSelfPos = function()
        M.SelfPos = nil
        local player = M.Party and M.GetPlayer()
        if not player or not player.id then return end
        for jobPos, ent in pairs(M.Party) do
            if ent.id == player.id then
                M.SelfPos = jobPos
                return jobPos
            end
        end
    end

    local function framePlayer()
        return (M.GetFramePlayer or TensorCore.mGetPlayer)()
    end

    local function frameEntity(id)
        return (M.GetFrameEntity or TensorCore.mGetEntity)(id)
    end

    --- 获取当前玩家表
    --- @return table | nil player
    M.GetPlayer = function()
        if M.Party and M.Develop and M.Develop.JobView then
            local testPlayer = M.Party[M.Develop.ViewedJob]
            if testPlayer then return frameEntity(testPlayer.id) end
        end
        return framePlayer()
    end

    --- 通过ID来获取其他玩家
    --- @return table | nil player
    M.GetOtherPlayer = function(id)
        if id == nil or M.Party == nil then return nil end
        for _, member in pairs(M.Party) do
            if member.id == id then
                return member
            end
        end
        return nil
    end

    --- 判断当前物体是否是自己
    --- @param entity table 查找到的entity
    --- @return boolean result 是否是自己
    M.IsMe = function(entity)
        local id = entity and entity.id
        if not id then return false end
        local player = M.GetPlayer()
        return player ~= nil and player.id == id
    end

    --- 判断当前物体是否是自己
    --- @param curJosPos string 当前职能
    --- @return boolean result 是否是自己
    M.IsMeByPos = function(curJosPos)
        if not M.Party or not table.contains(M.JobPosName, curJosPos) then
            return false
        end
        return M.IsMe(M.Party[curJosPos])
    end

    local function directionIndex(heading)
        if type(heading) == 'number' then
            for i = 1, 8 do
                if M.IsSameDirection(heading, (i - 1) * math.pi / 4) then return i end
            end
        end
        return 0
    end

    --- 计算目标点在中心点的相对方位 6点钟（C）逆时针 1~8
    --- @param center table 中心点的坐标 {x=number, z=number}
    --- @param target table 物品点的坐标 {x=number, z=number}
    --- @return number 方位 ID（1~8）
    M.GetDirectionIndex = function(center, target)
        return directionIndex(TensorCore.getHeadingToTarget(center, target))
    end

    --- 根据给定的站位表和heading输出8方位置
    --- @param tblStand table 站位表（C逆）
    --- @param heading number 方向
    --- @return string 方位名称
    M.GetGamePointByHeading = function(tblStand, heading)
        local index = directionIndex(heading)
        if index ~= 0 then return tblStand[index] end
        return nil
    end

    --- 从 startPos点出发，沿着 startPos => endPos 方向，获取距离为 distance 的点坐标
    --- @param startPos table 起点坐标
    --- @param endPos table 终点坐标
    --- @param distance number 距离，正值为朝向终点方向，负值为反向
    --- @return table targetPos 返回目标点的坐标，包含 x 和 z 分量
    M.GetPointAtDistance = function(startPos, endPos, distance)
        local heading = TensorCore.getHeadingToTarget(startPos, endPos)
        return TensorCore.getPosInDirection(startPos, heading, distance)
    end

    --- 计算基础搭档
    M.GetBasePartner = function(config)
        if config ~= nil then
            local jobPos = config.JobPos
            for i = 1, 8 do
                local curJob = jobPos[i]
                if curJob == M.SelfPos then
                    local pIndex
                    if i % 2 == 0 then
                        pIndex = i - 1
                    else
                        pIndex = i + 1
                    end
                    return jobPos[pIndex]
                end
            end
        else

            return  M.CalcPartner()
        end
    end

    local basePartners = {
        MT = 'D3', ST = 'D4', H1 = 'D1', H2 = 'D2',
        D1 = 'H1', D2 = 'H2', D3 = 'MT', D4 = 'ST',
    }
    M.CalcPartner = function(job)
        return basePartners[job or M.SelfPos]
    end

    --- 计算同为远程/近战搭档
    local rangeMeleePartners = {
        MT = 'D1', ST = 'D2', H1 = 'D3', H2 = 'D4',
        D1 = 'MT', D2 = 'ST', D3 = 'H1', D4 = 'H2',
    }
    M.GetRMPartner = function()
        return rangeMeleePartners[M.SelfPos]
    end

    ---查询给定实体或者实体id对应的实体是否有执行类型的线
    ---@param  entityID number|table
    ---@return boolean 是否存在
    ---@return TetherInfo 存在情况下，返回线对象
    M.HasLine = function(entityID, lineType)
        local tethers = Argus.getTethersOnEnt(entityID)
        if tethers == nil or table.size(tethers) == 0 then
            return false
        end
        for _, tether in pairs(tethers) do
            if tether.type == lineType then
                return true, tether
            end
        end
        return false
    end

    --- 标记给定实体
    ---@param marker MuAiGuide.HeadMark 标记类型（枚举）
    ---@param entityId number 标记对象
    M.MarkParty = function(marker, entityId)
        local action = ActionList and ActionList:Get(12, marker)
        if action ~= nil then action:Cast(entityId) end
    end

    --- 判断是否有成员有指定buff
    ---@param buffId number buffId
    ---@param time number buffTime
    ---@return boolean 是否有成员有指定buff
    M.IsAnyMemberHasBuff = function(buffId, time)
        if M.Party == nil then return false end
        for _, player in pairs(M.Party) do
            local debuff = TensorCore.getBuff(player.id, buffId)
            if debuff ~= nil then
                if time == nil then
                    return true
                elseif debuff.duration >= time then
                    return true
                end
            end
        end
        return false
    end

    --- 当前队伍遍历执行
    --- @param func function(job,curMember) return breakFlg
    M.OnCurrentPartyDo = function(func)
        if M.Party == nil then return end
        for job, oldMember in pairs(M.Party) do
            local curMember = frameEntity(oldMember.id)
            if curMember ~= nil then
                local breakFlag = func(job, curMember)
                if breakFlag then
                    break
                end
            end
        end
    end
    --- 获取刷新所有数据后的小队列表
    --- @param divTable table 可空，非空时表示拆分依据
    M.getCurParty = function(divTable)
        local include, out, selected = {}, nil, nil
        if divTable ~= nil then
            out, selected = {}, {}
            for _, job in pairs(divTable) do selected[job] = true end
        end
        if M.Party ~= nil then
            -- 帧外也复用本次成功的查询。返回表由各调用方独占。
            local entities = {}
            for job, oldMember in pairs(M.Party) do
                local id = oldMember.id
                if id ~= nil then
                    local member = entities[id] or frameEntity(id)
                    if member ~= nil then
                        entities[id] = member
                        local group = selected and not selected[job] and out or include
                        group[job] = member
                    end
                end
            end
        end
        if divTable == nil then return include end
        return include, out
    end

    M.GetCurRaidBoss = function()
        if M.CurRaidBoss ~= nil then
            return frameEntity(M.CurRaidBoss.id)
        end
        return nil
    end

    M.IsVideo = function()
        if M.Party == nil or next(M.Party) == nil then return false end
        local jobNameCnt = 0
        if M.inArr == nil then
            for _, member in pairs(M.Party) do
                local jobName = M.GetJobFullNameById(member.job)
                if jobName ~= nil and member.name == jobName then
                    jobNameCnt = jobNameCnt + 1
                end
            end
            M.inArr = jobNameCnt >= 7
        end
        return M.inArr
    end
end

return GameTools
