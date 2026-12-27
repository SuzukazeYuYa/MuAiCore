local SponsorUI = {}
local imageRoot, sponsorList, iconRevision, sponsorRows, thanksList, thanksRows

local function buildRows(list, checkIcon)
    local rows = {}
    for _, member in pairs(list or {}) do
        local icon = imageRoot .. 'HeadIcons/' .. member.icon .. '.png'
        if checkIcon and not FileExists(icon) then icon = imageRoot .. 'HeadIcons/mini.png' end
        rows[#rows + 1] = {name = member.id, icon = icon}
    end
    return rows
end

local function drawName(name)
    GUI:Dummy(20, 5)
    GUI:Text(name)
end

local function drawGrid(rows)
    for _, row in ipairs(rows) do
        GUI:Image(row.icon, 40, 40)
        GUI:SameLine(); GUI:BeginGroup()
        local ok, err = pcall(drawName, row.name)
        GUI:EndGroup()
        if not ok then error(err, 0) end
        GUI:NextColumn()
    end
end

local function prepareRows(M)
    if not imageRoot then imageRoot = (GetLuaModsPath() .. 'MuAiCore/Image/'):gsub('\\', '/') end
    M.FinalSponsorList = M.FinalSponsorList or M.LocalSponsorList
    if not sponsorRows or sponsorList ~= M.FinalSponsorList or iconRevision ~= M.SponsorIconsRevision then
        sponsorRows, sponsorList, iconRevision = buildRows(M.FinalSponsorList, true), M.FinalSponsorList, M.SponsorIconsRevision
    end
    if not thanksRows or thanksList ~= M.ThxList then
        thanksRows, thanksList = buildRows(M.ThxList, false), M.ThxList
    end
end

-- 手风琴：两个名单小节互斥展开，点已展开的那个就收起（0 = 全收起）。
-- 开合只认 state.open；点击先记 state.next、本帧末尾才生效，
-- 这样同一帧里箭头和内容出自同一个状态，不会出现错位帧（错位帧会连带高度跳变，看着就是闪）。
local function accordion(state, index, label)
    local shouldOpen = state.open == index
    GUI:SetNextTreeNodeOpened(shouldOpen, GUI.SetCond_Always)
    local nowOpen = GUI:CollapsingHeader(label)
    if type(nowOpen) == 'boolean' and nowOpen ~= shouldOpen and state.next == nil then
        state.next = nowOpen and index or 0
    end
    return state.open == index
end

-- 展开名单时整窗加宽：名单是三列「头像 + 名字」，20px 分摊到三列几乎看不出来，
-- 名字照样被截，所以按正文栏同一档的加宽量（100）来，三列每列多出三十多像素
local SPONSOR_EXTRA_W = 100

-- 并进赞助页：两段名单各做成一个可折叠小节，放在两张打赏图下面。
-- 窗口本身、宽度都由 MainUI 决定，所以这里只画名单内容和说明文字。
SponsorUI.drawInline = function(M)
    prepareRows(M)
    local tools = M.UITool
    local state = M.SponsorUI
    if not state then state = {}; M.SponsorUI = state end
    if type(state.open) ~= 'number' then state.open = 0 end
    local prevOpen = state.open
    GUI:Dummy(0, 2)
    if accordion(state, 1, '鸣谢名单') then
        GUI:TextColored(0, 1, 0, 1, '感谢在开发中的帮助'); GUI:SameLine()
        GUI:TextColored(1, 1, 0, 1, '(不分先后)')
        tools.WithColumns(3, 'ThanksList', false, drawGrid, thanksRows)
    end
    if accordion(state, 2, '赞助者名单') then
        GUI:TextColored(0, 1, 0, 1, '感谢支持'); GUI:SameLine()
        GUI:TextColored(1, 1, 0, 1, '(不分先后)')
        tools.WithColumns(3, 'SponsorList', false, drawGrid, sponsorRows)
        local sponsorTip = M.SponsorState == 'loading' and '   正在获取最新赞助名单...'
                or (M.SponsorState == 'fail' and '   在线名单获取失败, 当前为本地名单, 稍后自动重试' or nil)
        if sponsorTip then GUI:TextColored(1, 1, 0, 1, sponsorTip) end
        GUI:Dummy(0, 4)
        GUI:TextColored(1, 0, 0, 1, '注意:赞助仅代表您个人支持本插件, 无任何特殊权限')
    end
    if state.next ~= nil then state.open, state.next = state.next, nil end
    -- 展开名单那一下就把第三栏二维码收起来：两个都开着，窗口又宽又得挤，看名单还得关一次码
    if state.open ~= 0 and state.open ~= prevOpen and M.QRCodeUI then
        M.QRCodeUI.open = false
    end
    -- 展开任一名单时主窗口加宽 100px 给名单腾地方；收起就还原（跨帧生效，与副本页加宽同一套机制）
    if state.open ~= 0 and M.MainUI and not (M.QRCodeUI and M.QRCodeUI.open) then
        M.MainUI.bodyExtra = SPONSOR_EXTRA_W
    end
end

SponsorUI.draw = function()
    -- 已经并进赞助页（见 MainUI 的 drawSupportTab），这里不再单独开窗
end
return SponsorUI
