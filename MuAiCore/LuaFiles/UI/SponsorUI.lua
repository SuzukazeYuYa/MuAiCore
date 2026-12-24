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

local function drawSection(tools, title, description, columns, rows)
    GUI:Dummy(20, 20); GUI:SameLine()
    GUI:Image(imageRoot .. title, 330, 35)
    GUI:TextColored(0, 1, 0, 1, description); GUI:SameLine()
    GUI:TextColored(1, 1, 0, 1, '(不分先后)')
    GUI:Dummy(20, 5)
    tools.WithColumns(3, columns, false, drawGrid, rows)
end

local function drawContents(M)
    if not imageRoot then imageRoot = (GetLuaModsPath() .. 'MuAiCore/Image/'):gsub('\\', '/') end
    M.FinalSponsorList = M.FinalSponsorList or M.LocalSponsorList
    if not sponsorRows or sponsorList ~= M.FinalSponsorList or iconRevision ~= M.SponsorIconsRevision then
        sponsorRows, sponsorList, iconRevision = buildRows(M.FinalSponsorList, true), M.FinalSponsorList, M.SponsorIconsRevision
    end
    if not thanksRows or thanksList ~= M.ThxList then
        thanksRows, thanksList = buildRows(M.ThxList, false), M.ThxList
    end
    GUI:Dummy(20, 5)
    drawSection(M.UITool, 'thx_title.png', '          感谢在开发中的帮助', 'ThanksList', thanksRows)
    GUI:Dummy(20, 20)
    drawSection(M.UITool, 'sponsor_title.png', '                感谢支持', 'SponsorList', sponsorRows)
    local sponsorTip = M.SponsorState == 'loading' and '   正在获取最新赞助名单…'
            or (M.SponsorState == 'fail' and '   在线名单获取失败，当前为本地名单，稍后自动重试' or nil)
    if sponsorTip then
        GUI:Dummy(20, 5)
        GUI:TextColored(1, 1, 0, 1, sponsorTip)
    end
    GUI:Dummy(20, 10); GUI:Separator(); GUI:Dummy(20, 10)
    GUI:Text(' 如果您也登上赞助名单, 可通过以下两种方式:')
    GUI:Text('   1.请在打赏后截图给作者进行添加(金额不限)')
    GUI:Text('   2.以前打赏过的朋友, 可以直接联系作者添加')
    GUI:TextColored(1, 0, 0, 1, ' 注意:赞助仅代表您个人支持本插件, 无任何特殊权限')
    GUI:Dummy(20, 5); GUI:Text(' 祝大家玩的开心！'); GUI:Dummy(20, 15)
    GUI:SetWindowSize(400, 0)
end

SponsorUI.draw = function()
    local M = MuAiGuide
    if not M.SponsorUI.open then return end
    M.UITool.PlaceNextToMain(M)
    GUI:SetNextWindowSize(400, 0, GUI.SetCond_Appearing)
    M.UITool.WithWindow('鸣谢&赞助者名单', M.SponsorUI, drawContents, nil, M)
end
return SponsorUI
