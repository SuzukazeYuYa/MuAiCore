local NetWork = {}
--[[
===========================
    HTTP处理模块
===========================
]]

-- 赞助列表来自远端，但格式只是受限的 Lua table；这里严格解析数据，禁止直接执行响应内容。
local function skipWhitespace(text, index)
    while index <= #text and text:sub(index, index):match("%s") do
        index = index + 1
    end
    return index
end

local function parseIdentifier(text, index)
    index = skipWhitespace(text, index)
    local startIndex, endIndex = text:find("[%a_][%w_]*", index)
    if startIndex ~= index then
        return nil, index
    end
    return text:sub(startIndex, endIndex), endIndex + 1
end

local function parseQuotedString(text, index)
    index = skipWhitespace(text, index)
    local quote = text:sub(index, index)
    if quote ~= "'" and quote ~= '"' then
        return nil, index, 'expected quoted string'
    end

    local result = {}
    index = index + 1
    while index <= #text do
        local char = text:sub(index, index)
        if char == quote then
            return table.concat(result), index + 1
        end
        if char == "\\" then
            local escaped = text:sub(index + 1, index + 1)
            local replacements = {
                n = "\n",
                r = "\r",
                t = "\t",
                ["\\"] = "\\",
                ["'"] = "'",
                ['"'] = '"',
            }
            if replacements[escaped] == nil then
                return nil, index, 'unsupported escape sequence'
            end
            result[#result + 1] = replacements[escaped]
            index = index + 2
        else
            if char:match("%c") then
                return nil, index, 'control character in string'
            end
            result[#result + 1] = char
            index = index + 1
        end
    end
    return nil, index, 'unterminated string'
end

local function expectChar(text, index, expected)
    index = skipWhitespace(text, index)
    if text:sub(index, index) ~= expected then
        return nil, 'expected ' .. expected
    end
    return index + 1
end

local function parseSponsorsList(text)
    if type(text) ~= 'string' or #text == 0 or #text > 65536 then
        return nil, 'invalid response size'
    end

    local index = skipWhitespace(text, text:sub(1, 3) == '\239\187\191' and 4 or 1)
    local keyword
    keyword, index = parseIdentifier(text, index)
    if keyword ~= 'return' then
        return nil, 'expected return'
    end

    local err
    index, err = expectChar(text, index, '{')
    if index == nil then
        return nil, err
    end

    local result = {}
    while true do
        index = skipWhitespace(text, index)
        if text:sub(index, index) == '}' then
            index = index + 1
            break
        end

        index, err = expectChar(text, index, '{')
        if index == nil then
            return nil, err
        end

        local idKey
        idKey, index = parseIdentifier(text, index)
        if idKey ~= 'id' then
            return nil, 'expected id field'
        end
        index, err = expectChar(text, index, '=')
        if index == nil then
            return nil, err
        end
        local id
        id, index, err = parseQuotedString(text, index)
        if id == nil then
            return nil, err
        end

        index, err = expectChar(text, index, ',')
        if index == nil then
            return nil, err
        end
        local iconKey
        iconKey, index = parseIdentifier(text, index)
        if iconKey ~= 'icon' then
            return nil, 'expected icon field'
        end
        index, err = expectChar(text, index, '=')
        if index == nil then
            return nil, err
        end
        local icon
        icon, index, err = parseQuotedString(text, index)
        if icon == nil then
            return nil, err
        end

        index = skipWhitespace(text, index)
        if text:sub(index, index) == ',' then
            index = index + 1
        end
        index, err = expectChar(text, index, '}')
        if index == nil then
            return nil, err
        end

        if id == '' or #id > 96 or id:find('%c')
                or icon == '' or #icon > 64
                or not icon:match('^[%w_%-]+$')
        then
            return nil, 'invalid sponsor fields'
        end
        result[#result + 1] = { id = id, icon = icon }
        if #result > 100 then
            return nil, 'too many sponsors'
        end

        index = skipWhitespace(text, index)
        if text:sub(index, index) == ',' then
            index = index + 1
        end
    end

    index = skipWhitespace(text, index)
    if index <= #text then
        return nil, 'unexpected trailing content'
    end
    if #result == 0 then
        return nil, 'empty sponsor list'
    end
    return result
end

local function saveSponsorIcon(directory, path, body)
    if body:sub(1, 8) ~= '\137PNG\r\n\26\n' then return false, 'invalid PNG response' end
    if FileExists(path) then return true end
    if not FolderExists(directory) then
        local parent = directory:match('^(.*)/[^/]+$')
        if parent and not FolderExists(parent) then FolderCreate(parent) end
        FolderCreate(directory)
        if not FolderExists(directory) then return false, '无法创建赞助头像目录' end
    end
    local pid = type(GetCurrentPID) == 'function' and tonumber(GetCurrentPID())
    local temporary = path .. (pid and pid > 0 and pid % 1 == 0 and ('.' .. pid) or '') .. '.tmp'
    local file, err = io.open(temporary, 'wb')
    if file == nil then return false, err end
    local ok, written, writeError = pcall(file.write, file, body)
    local closeOk, closed, closeError = pcall(file.close, file)
    local alreadySaved = false
    if ok and written and closeOk and closed then
        -- 完整关闭临时文件后再用同目录改名发布，纹理读取不会看到半个 PNG。
        local renamed
        renamed, err = os.rename(temporary, path)
        if renamed then return true end
        alreadySaved = FileExists(path)
    else
        err = not ok and written or writeError or not closeOk and closed or closeError
    end
    FileDelete(temporary)
    if FileExists(temporary) then return false, tostring(err) .. '，临时头像清理失败' end
    if alreadySaved then return true end
    return false, err
end

---@param M MuAiGuide
NetWork.init = function(M)
    M.FinalSponsorList = nil
    M.SponsorState = 'idle'
    M.SponsorIconsRevision = M.SponsorIconsRevision or 0
    M.LocalSponsorList = {
        { id = 'W', icon = 'W' },
        { id = 'Master Lee', icon = 'MasterLee' },
        { id = 'Jackpot', icon = 'Jackpot' },
        { id = '芝麻酷豆', icon = 'SesameCoolBean' },
        { id = '一箱老雪', icon = 'Snowbeer' },
        { id = '楪祈', icon = 'Inori' },
    }

    M.ThxList = {
        { id = 'kaze', icon = 'kaze' },
        { id = 'megaminx', icon = 'megaminx' },
        { id = 'ppu', icon = 'ppu' },
        { id = 'Shippo', icon = 'Shippo' },
        { id = 'String', icon = 'String' },
        { id = 'catZ', icon = 'catZ' },
        { id = 'Master Lee', icon = 'MasterLee' },
        { id = 'Jackpot', icon = 'Jackpot' },
        { id = 'Rikuduo', icon = 'Rikuduo' },
        { id = '倦', icon = 'juan' },
        { id = '蛙', icon = 'fog' },
        { id = 'SEA_AI', icon = 'SEA_AI' },
    }
    M.ShuffleListInPlace(M.LocalSponsorList)
    M.ShuffleListInPlace(M.ThxList)
    M.ParseSponsorsList = parseSponsorsList

    -- 名单请求失败后按 5s / 15s 重试两次：冷启动第一帧的 HTTP 通道常常还没就绪，
    -- 只发一次就会整局停在本地 6 人名单上（日志：远端赞助名单不可用|HTTP request timed out）。
    local sponsorRetryDelays = { 5000, 15000 }
    local sponsorRetryStep, sponsorRetryAt = 0, nil
    local sponsorLoading = false

    -- 只补下载本地缺失的头像。一次最多 4 个在途，其余排队等后续帧继续补，
    -- 不再像以前那样一次调用只排 4 个、之后整局不再补。
    local iconUrl = "https://muai-guide-main-1435131442.cos.ap-shanghai.myqcloud.com/HeadIcons/"
    local iconDirectory = (GetLuaModsPath() .. 'MuAiCore/Image/HeadIcons'):gsub('\\', '/')
    local iconQueue, iconTracked, iconInFlight, iconScanAt = {}, {}, 0, nil
    local iconConcurrency = 4

    local function queueMissingIcons()
        for _, spName in pairs(M.FinalSponsorList or {}) do
            local icon = spName.icon
            -- 同一个头像一局只补一次：失败就按缺失处理，避免每秒重扫时无限重试。
            if iconTracked[icon] == nil and not FileExists(iconDirectory .. '/' .. icon .. '.png') then
                iconTracked[icon] = true
                iconQueue[#iconQueue + 1] = icon
            end
        end
    end

    local function pumpIconDownloads()
        while iconInFlight < iconConcurrency and #iconQueue > 0 do
            local icon = table.remove(iconQueue, 1)
            local iconPath = iconDirectory .. '/' .. icon .. '.png'
            if not FileExists(iconPath) then
                local started, startError = M.WebRequestAsync('sponsor_icon_' .. icon, iconUrl .. icon .. '.png',
                        function(body, requestError)
                            iconInFlight = iconInFlight - 1
                            local saved, saveError = false, requestError
                            if body ~= nil then saved, saveError = saveSponsorIcon(iconDirectory, iconPath, body) end
                            if saved then
                                M.SponsorIconsRevision = M.SponsorIconsRevision + 1
                            else
                                M.LogOnce('Network', 'sponsor-icon-' .. icon,
                                        '赞助头像下载失败，已跳过缺失头像', { icon = icon, err = saveError }, true)
                            end
                        end)
                if started then
                    iconInFlight = iconInFlight + 1
                else
                    -- 传输层队列满或通道未就绪：放回队首，下一帧再试。
                    iconTracked[icon] = nil
                    table.insert(iconQueue, 1, icon)
                    if startError ~= nil then
                        M.LogOnce('Network', 'sponsor-icon-download-unavailable',
                                '赞助头像下载未启动，稍后重试', { icon = icon, err = startError }, true)
                    end
                    break
                end
            end
        end
    end

    local function scheduleSponsorRetry()
        sponsorRetryStep = sponsorRetryStep + 1
        local delay = sponsorRetryDelays[sponsorRetryStep]
        if delay ~= nil then sponsorRetryAt = Now() + delay end
    end

    local requestSponsors
    requestSponsors = function(isAuto)
        if sponsorLoading then return end
        sponsorLoading = true
        if not isAuto then sponsorRetryStep, sponsorRetryAt = 0, nil end
        M.SponsorState = 'loading'
        local function complete(resp, requestError)
            sponsorLoading = false
            local sponsors, parseError
            if resp ~= nil then sponsors, parseError = parseSponsorsList(resp) end
            if sponsors ~= nil then
                M.FinalSponsorList = sponsors
                M.ShuffleListInPlace(M.FinalSponsorList)
                M.SponsorState = 'ok'
                sponsorRetryStep, sponsorRetryAt = 0, nil
            else
                M.SponsorState = 'fail'
                if requestError ~= nil or parseError ~= nil then
                    M.LogError('Network', '远端赞助名单不可用，已使用本地名单',
                            { err = requestError or parseError }, true)
                end
                if isAuto then scheduleSponsorRetry() end
            end
            queueMissingIcons()
            pumpIconDownloads()
        end
        local accepted, err = M.WebRequestAsync('sponsors',
                'https://muai-guide-main-1435131442.cos.ap-shanghai.myqcloud.com/sponsorsList.txt', complete)
        if not accepted then complete(nil, err) end
    end

    M.GetSponsorsList = function()
        -- 启动后先显示本地名单，等远端请求完成再更新。
        M.FinalSponsorList = M.LocalSponsorList
        M.ShuffleListInPlace(M.FinalSponsorList)
        requestSponsors(true)
    end

    -- 每帧调用：到点重发名单请求，并把还没下载的头像分批补完。
    M.TickSponsors = function()
        if sponsorRetryAt ~= nil and Now() >= sponsorRetryAt then
            sponsorRetryAt = nil
            requestSponsors(true)
        end
        local nowSec = os.time()
        if iconScanAt == nil or nowSec ~= iconScanAt then
            iconScanAt = nowSec
            queueMissingIcons()
        end
        if #iconQueue > 0 then pumpIconDownloads() end
    end

end

return NetWork
