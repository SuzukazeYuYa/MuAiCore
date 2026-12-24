local MainUI = {}
local WIN_WIDE = 355
-- 页签行上下的留白：上下给一样多，文字才在分割线之间看着居中（原来只在上方留空，字贴着上分割线）
local TAB_PAD_Y = 6
-- 基本页右对齐基准：SameLine 的偏移是从窗口左边算的，332 让按钮右边缘落在 380，
-- 与『恢复本页默认设置』(310 宽, indent 起点 70) 的右边缘完全重合。
local PANEL_RIGHT = 332
-- 说明性文字统一用这套灰：不抢主内容的视线，又比禁用色清楚。公共区也分享同一份。
local HINT_TEXT = {0.62, 0.64, 0.71}
local slots4 = {'MT', 'H1', 'D1', 'D2'}
local slots8 = {'MT', 'ST', 'H1', 'H2', 'D1', 'D2', 'D3', 'D4'}
local roleColors = {MT = {0, 0.3, 1}, ST = {0, 0.3, 1}, H1 = {0, 1, 0}, H2 = {0, 1, 0}}
local dpsColor, fourPersonTank = {1, 0, 0}, {0, 0, 1}
local roleIcons = {MT = 'TankRole', ST = 'TankRole', H1 = 'HealerRole', H2 = 'HealerRole'}
local renderFlags = {
    {1, '地形扭曲', '贴合地面, 地面镂空地方画图也会镂空'},
    {2, '覆盖渲染', '不贴合地面, 显示在最上面, 覆盖所有游戏内容, 类似关闭A+后效果'},
    {16, '遮挡基准', '不贴合地面, 无视地形镂空, 部分情况下无视镂空会失效'},
    {256, 'UI渲染', '不贴合地面, 无视地面镂空, 但类似UI的实现方式, 可能导致画图错位'},
}
local renderLabels, renderHelp = {}, {}
for index, row in ipairs(renderFlags) do
    renderLabels[index] = row[2]
    renderHelp[index] = row[2] .. ': ' .. row[3] .. '\n\n'
    row[4] = row[2] .. '##' .. row[1]
end
local renderTooltip = table.concat(renderHelp)
local imageRoot, markImage
local jobImages, imageFiles = {}, {}

local function imagePath(file)
    if not imageRoot then imageRoot = GetLuaModsPath() .. 'MuAiCore\\Image\\' end
    if not imageFiles[file] then imageFiles[file] = imageRoot .. file end
    return imageFiles[file]
end

local function jobImage(job)
    if not jobImages[job] then jobImages[job] = imagePath('JobIcon\\' .. job .. '.png') end
    return jobImages[job]
end

local function indent(width, height)
    GUI:Dummy(width or 6, height or 0)
    GUI:SameLine()
end

local function clicked(label, width, height)
    GUI:Button(label, width, height)
    return GUI:IsItemClicked(0)
end

local function checkbox(config, key, label, tooltip)
    local value, changed = GUI:Checkbox(label, config[key])
    config[key] = value
    if tooltip and GUI:IsItemHovered() then GUI:SetTooltip(tooltip) end
    return value, changed
end

local function playerSnapshot()
    return (TensorCore and TensorCore.mGetPlayer and TensorCore.mGetPlayer()) or Player
end

local function jobLabel(label, color)
    GUI:TextColored(color[1], color[2], color[3], 1, label)
end

local function drawMultiSelect(M)
    local guide = M.MultiGuide
    if not guide.onMap() then return end
    local enabled, changed = GUI:Checkbox('指导模式', guide.enable)
    guide.enable = enabled
    if changed and not enabled then guide.initList() end
    M.UITool.Tooltip('可以显示其他队友当前应该去哪')
    if not enabled then return end
    GUI:SameLine()
    if guide.Count() > 1 then
        if clicked('清空指导', 100, 20) then
            guide.initList()
            M.ShowMsgUI(3, {'已清空指导列表'})
        end
    elseif clicked('全选指导', 100, 20) then
        guide.initList()
        for label in pairs(M.Party) do
            if label ~= M.SelfPos then guide.addPlayer(label) end
        end
    end
    GUI:SameLine()
    if clicked('还原颜色', 100, 20) then
        guide.resetAllColor()
        M.ShowMsgUI(3, {'已还原默认指路颜色'})
    end
end

local function multiMember(M, label, info, styleColor)
    local guide, config = M.MultiGuide, M.Config.Main
    local own = label == M.SelfPos
    local enabled = not own and guide.isPlayerInGuide(info.id)
    GUI:SameLine(90)
    if styleColor then
        GUI:PushStyleColor(GUI.Col_FrameBg, styleColor[1], styleColor[2], styleColor[3], styleColor[4])
    end
    local checked, value, changed = pcall(GUI.Checkbox, GUI, '##multiGuide_' .. label, enabled)
    if styleColor then GUI:PopStyleColor() end
    if not checked then error(value, 0) end
    if changed then
        if own then M.ShowMsgUI(3, {'无法修改自己是否在指导列表！'})
        elseif value then guide.addPlayer(label)
        else guide.removePlayer(label) end
    end
    GUI:SameLine(122)
    local color = own and config.GuideColor or config.MultiColor[label]
    local flags = GUI.ColorEditMode_NoInputs + (own and GUI.ColorEditMode_NoTooltip or 0)
    local r, g, b, a, edited = GUI:ColorEdit4('##guideToolColor_' .. label, color.r, color.g, color.b, color.a, flags)
    if own then
        M.UITool.Tooltip('你无法修改自己的指路颜色，请到基本设置修改！')
    elseif edited then
        config.MultiColor[label] = {r = r, g = g, b = b, a = a}
        guide.RefreshDic()
    end
end

local function movePartySlot(M, label)
    local state, party = M.MainUI, M.Party
    local from = state.mousePosition
    if from == label then return end
    if from then
        local source, target = party[from], party[label]
        if source or target then
            M.Debug('站位交换：' .. from .. '<==>' .. label)
            party[from], party[label] = target, source
            local player = M.GetPlayer()
            local id = player and player.id
            if source and (id and source.id == id or not id and M.SelfPos == from) then
                M.SelfPos = label
            elseif target and (id and target.id == id or not id and M.SelfPos == label) then
                M.SelfPos = from
            end
            M.MultiGuide.RefreshDic()
        end
    end
    state.mousePosition, state.selected = label, label
end

-- 25px 职业图标放进 34px 的行内区时，GUI:Image 会把图贴上边（实测上 3、下 6，明显偏高），
-- 所以布局只留 25x25 的 Dummy 占位，图改成屏幕坐标画在下移 2px 的位置。
local function jobIcon(path)
    local sx, sy = GUI:GetCursorScreenPos()
    GUI:AddImage(path, sx, sy + 2, sx + 25, sy + 27)
    GUI:Dummy(25, 25)
end
local function drawPartyRows(M, slots, partyCount, down)
    GUI:Separator()
    -- 一行的行高：职业图标 25px、Selectable 24px，取两者里矮的那个当名字的居中容器
    local ROW_H = 24
    -- 名字在行内的下移量。GetTextLineHeight 在这里返回行框高度(≈24)而不是墨迹高度，
    -- 按它算恒为 0~2px 等于没动；实测 12 偏下、6 偏上，9 再量仍低 1px，取 8 与图标/职能字同心。
    local NAME_DY = 8
    local multi, state = M.MultiGuide.enable, M.MainUI
    local theme = M.UITool and M.UITool.Theme
    -- 复选框底色用固定色：原先取宿主主题 FrameBg 再乘 1.5，是不同主题差异最大的一处。
    local styleColor = (multi and partyCount > 0 and theme) and theme.multiCheck or nil
    for index, label in ipairs(slots) do
        local own = label == M.SelfPos
        if own then
            markImage = markImage or imagePath('mark.png')
            GUI:Dummy(0, 5)
            GUI:SameLine(297); GUI:Image(markImage, 15, 25)
            GUI:SameLine(-1); GUI:Image(markImage, 15, 25, 1, 0, 0, 1)
            GUI:SameLine(multi and 12 or 20)
        else
            indent(multi and 0 or 8, 5)
        end
        GUI:AlignFirstTextHeightToWidgets()
        GUI:SetWindowFontSize(1.3)
        jobLabel(label, roleColors[label] or dpsColor)
        GUI:SetWindowFontSize(1)
        GUI:SameLine(multi and 46 or 70)
        local member, text = M.Party[label]
        if member and member.job and member.name then
            jobIcon(jobImage(member.job))
            if multi then multiMember(M, label, member, styleColor) end
            GUI:SameLine(0, 25)
            text = member.name
            if own and M.IsVideo() then text = M.GetJobFullNameById(member.job) or tostring(member.job) end
        else
            jobIcon(jobImage(roleIcons[label] or 'DPSRole'))
            GUI:SameLine(0, 25)
            text = '未知玩家' .. index
        end
        -- 名字不交给 Selectable 画：它的 label 贴着行顶，和旁边 25px 的图标不在同一重心上。
        -- 这里让 Selectable 只当点击区，名字按行高自己算垂直居中位置。
        local nameX, rowY = GUI:GetCursorPosX(), GUI:GetCursorPosY()
        local rowW, rowSX, rowSY = GUI:GetContentRegionAvailWidth(), GUI:GetCursorScreenPos()
        GUI:Selectable('##' .. label, state.selected == label, GUI.SelectableFlags_DontClosePopups, rowW, ROW_H)
        -- 拖动命中按行矩形自己算：label 是隐藏的（'##'），ImGui 的 IsItemHovered 对这种项不可靠
        if partyCount > 0 and down
            and GUI:IsMouseHoveringRect(rowSX, rowSY, rowSX + rowW, rowSY + ROW_H, true) then
            movePartySlot(M, label)
        end
        local nextX, nextY = GUI:GetCursorPosX(), GUI:GetCursorPosY()
        -- 水平居中按像素算：以前靠拼空格近似，空格宽度和实际字距对不上，名字会整体偏左
        GUI:SetCursorPos(nameX + math.max(0, math.floor((rowW - GUI:CalcTextSize(text)) * 0.5)), rowY + NAME_DY)
        GUI:Text(text)
        GUI:SetCursorPos(nextX, nextY)
        if index <= #slots then GUI:Separator() end
    end
end

-- 和右侧 22px 按钮同一行时，TextColored 会把字贴在行顶，墨迹几乎与按钮框顶齐平（22px 框装 15px 墨迹，留白 1:6），
-- 所以文字改用屏幕坐标画：实测 AddText 的 y 锚点比行首 sy 低 2px，取 sy+5 让墨迹落进按钮框内 3:4 的位置。
-- Dummy 只负责撑住原来的行高，不动按钮位置。
local function textBesideButton(r, g, b, text)
    local sx, sy = GUI:GetCursorScreenPos()
    GUI:AddText(sx, sy + 5, GUI:GetColorU32(r, g, b, 1), text)
    GUI:Dummy(1, 24)
end
local drawJobTab = function(M)
    local count, state = M.GetPartyCnt(), M.MainUI
    M.Party = M.Party or {}
    if count == 0 then
        for _, label in ipairs(slots8) do M.Party[label] = nil end
    end
    if M.SelfPos then
        GUI:BulletText('当前职能:')
        GUI:SetWindowFontSize(2.5)
        indent(10)
        jobLabel(M.SelfPos, count == 4 and M.SelfPos == 'MT' and fourPersonTank or roleColors[M.SelfPos] or dpsColor)
        if M.Develop.JobView then GUI:SameLine(); GUI:TextColored(1, 0, 0, 1, '[DEBUG]') end
        GUI:SetWindowFontSize(1)
        indent(10)
        drawMultiSelect(M)
        GUI:AlignFirstTextHeightToWidgets()
        textBesideButton(0, 1, 0, '※拖动角色名修改职能')
    else
        GUI:AlignFirstTextHeightToWidgets()
        textBesideButton(1, 0, 0, '  当前没有加入队伍')
    end
    GUI:SameLine(195, 0)
    if clicked('默认顺序设置>>', 135, 25) then M.DefaultJobsUI.open = not M.DefaultJobsUI.open end
    GUI:Dummy(1, 1); GUI:Separator(); GUI:Dummy(1, 1)
    GUI:Text(M.MultiGuide.enable and '  |职能|职业|指导|颜色|       小队成员      |'
        or '  | 职能 | 职业 |          小队成员         |')
    indent()
    local down = GUI:IsMouseDown(0) and not GUI:IsMouseReleased(0)
    if not down then state.mousePosition, state.selected = nil, nil end
    local tools = M.UITool
    -- 拖动途中有 11px 的行间距，逐行命中断在那里，会永远换不了位；所以“还在拖”按整个列表判。
    local listH = count == 4 and 150 or 290
    local listSX, listSY = GUI:GetCursorScreenPos()
    tools.WithWidth(303, tools.WithList, '##Jobs', 310, listH,
        drawPartyRows, M, count == 4 and slots4 or slots8, count, down)
    if state.mousePosition and not GUI:IsMouseHoveringRect(listSX, listSY, listSX + 310, listSY + listH, true) then
        state.mousePosition = nil
    end
    indent()
    if clicked('重新加载小队列表', 310, 30) then M.LoadParty(true) end
end

local function drawBindKeys(M)
    local config, main, tools = M.Config, M.Config.Main, M.UITool
    indent()
    GUI:AlignFirstTextHeightToWidgets()
    GUI:Text('UI开启快捷键：  ')
    GUI:NextColumn()
    local index, changed = tools.Combo('##KEYBNIN1', main.KeyBindFirst - 15, config.Key1, 60, #config.Key1)
    if changed then main.KeyBindFirst = index + 15 end
    GUI:SameLine(); GUI:Text('+'); GUI:SameLine()
    local key = main.KeyBindSecond
    index, changed = tools.Combo('##KEYBNIN2', key - (key <= 90 and 64 or 165), config.Key2, 40, #config.Key2)
    if changed then main.KeyBindSecond = index + (index <= 26 and 64 or 165) end
    GUI:Dummy(0, 0); GUI:NextColumn()
end

local function colorPreview(M, label, color, previewLabel, preview)
    indent()
    M.UITool.ColorRow(label, color)
    GUI:NextColumn()
    if clicked(previewLabel, 140, 20) then preview() end
    GUI:NextColumn()
end

local function drawerSettings(M, main, tools)
    GUI:Separator(); GUI:Dummy(0, 3); GUI:NextColumn()
    indent(3); GUI:Text('A+画图设置:')
    GUI:NextColumn(); GUI:Dummy(); GUI:NextColumn()
    indent()
    local mix, changed = checkbox(main, 'DrawerMix', '混合模式##DrawerMix', '使用多个画图模式进行混合, 由于部分效果优先级过高可能混合无效')
    GUI:NextColumn(); GUI:Dummy(); GUI:NextColumn()
    if mix then
        for i, row in ipairs(renderFlags) do
            if i % 2 == 1 then indent(15) end
            local value = row[1]
            local active = main.DrawerType % (value * 2) >= value
            local checked, edited = GUI:Checkbox(row[4], active)
            tools.Tooltip(row[3])
            if edited and checked ~= active then main.DrawerType = main.DrawerType + (checked and value or -value) end
            GUI:NextColumn()
        end
    else
        if changed then main.DrawerType = renderFlags[4][1] end
        local selected = 1
        for i, row in ipairs(renderFlags) do
            if main.DrawerType == row[1] then selected = i; break end
        end
        GUI:Dummy(0, 0); GUI:SameLine(20, 0)
        GUI:AlignFirstTextHeightToWidgets(); GUI:Text(' 画图类型:  '); GUI:NextColumn()
        local choice, edited = tools.Combo('##DrawerType', selected, renderLabels, nil, #renderLabels)
        if edited and renderFlags[choice] then main.DrawerType = renderFlags[choice][1] end
        tools.Tooltip(renderTooltip)
    end
end

local function drawBaseOptions(M)
    local main, tools = M.Config.Main, M.UITool
    indent()
    checkbox(main, 'LogToEchoMsg', '聊天栏提示信息')
    GUI:NextColumn()
    checkbox(main, 'TTS', '开启TTS播报')
    GUI:Separator(); GUI:Dummy(0, 0); GUI:NextColumn()
    colorPreview(M, '指路工具颜色', main.GuideColor, '指路工具预览', M.DrawGuidePreView)
    colorPreview(M, '分摊连线颜色', main.GuidePairColor, '分摊连线预览', M.DrawGuidePreViewGather)
    GUI:Separator()
    indent()
    local show = checkbox(main, 'ShowTargetPos', '显示目标位置')
    GUI:NextColumn()
    if show then
        checkbox(main, 'ShowTargetPosTank', '包含坦克职业')
        GUI:NextColumn()
        indent()
        tools.ColorRow('目标位置颜色', main.TargetPosColor)
        GUI:NextColumn()
        GUI:AlignFirstTextHeightToWidgets(); GUI:Text('大小:'); GUI:SameLine()
        main.TargetPosSize = tools.WithWidth(85, GUI.SliderFloat, GUI, '##TargetPointSize', main.TargetPosSize, 1, 30)
    end
    GUI:NextColumn()
    indent()
    checkbox(main, 'LogEnable', '输出调试日志##LogEnable', '战斗日志写入MuAiCore\\Log；关键诊断始终写入Log\\Diagnostics，并脱敏队员名称')
    GUI:NextColumn()
    checkbox(main, 'ShowBotState', '显示BOT状态##ShowBotState', 'BOT状态切换时, 在默语终显示当前状态')
    if ArgusDrawsPlus and type(ArgusDrawsPlus.getEnabled) == 'function' and ArgusDrawsPlus.getEnabled() then
        drawerSettings(M, main, tools)
    end
end

local function editCurrentMap(M, mapId, add)
    if type(mapId) ~= 'number' or mapId <= 0 then
        M.ShowMsgUI(3, {'当前地图尚未就绪。'})
        return
    end
    local mapLabel = tostring(mapId)
    local prompt = add and ('是确认将当前地图ID[' .. mapLabel .. ']添加到黑名单')
        or ('是确认将当前地图ID[' .. mapLabel .. ']从黑名单移除？')
    M.ShowMsgUI(1, {prompt}, function()
        local list = M.Config.Main.DrawBlackList
        if add then
            if table.contains(list, mapId) then
                M.ShowMsgUI(3, {'当前地图ID' .. mapLabel .. '已经在黑名单中，无法重复添加！'})
            else
                list[#list + 1] = mapId
                M.ShowMsgUI(3, {'添加成功！'})
            end
            return
        end
        for i = #list, 1, -1 do
            if list[i] == mapId then
                table.remove(list, i)
                M.ShowMsgUI(3, {'移除成功！'})
                return
            end
        end
        M.ShowMsgUI(3, {'当前地图ID' .. mapLabel .. '不在黑名单中，无法移除！'})
    end)
end

-- 三个 100 宽按钮平分 310 内容框：间隙 5，右边缘与下面的『恢复本页默认设置』齐平。
-- 关掉开关时这一行只当占位提示，不接任何点击。
local function blacklistActions(M, enabled)
    local tools = M.UITool
    if clicked('快速添加', 100, 25) and enabled then
        local player = playerSnapshot()
        editCurrentMap(M, player and player.localmapid, true)
    end
    tools.Tooltip('将当前地图ID添加到黑名单')
    GUI:SameLine(0, 5)
    if clicked('快速移除', 100, 25) and enabled then
        local player = playerSnapshot()
        editCurrentMap(M, player and player.localmapid, false)
    end
    tools.Tooltip('将当前地图ID从黑名单移除')
    GUI:SameLine(0, 5)
    if clicked('管理黑名单', 100, 25) and enabled then
        if M.DrawBlackListUI then
            M.OpenUI('DrawBlackListUI')
        else
            M.ShowMsgUI(3, {'黑名单界面没有加载成功，请重载 MuAiCore 后再试。'})
        end
    end
    tools.Tooltip('按副本名或类型挑选')
end

local function drawBlacklist(M)
    local main = M.Config.Main
    GUI:Separator(); GUI:Dummy(0, 0)
    indent()
    local enabled = checkbox(main, 'DrawBlackListEnable', '开启绘制黑名单', '在指定地图自动关闭Argus自动绘图\n\n在副本内添加需要再进一次副本才有效\n\n副本外添加后立刻生效')
    local list = main.DrawBlackList or {}
    -- 只报数量，具体是哪些副本去『管理黑名单』里看；没开开关就直说
    indent()
    GUI:TextColored(HINT_TEXT[1], HINT_TEXT[2], HINT_TEXT[3], 1,
        enabled and string.format('已屏蔽 %d 个', #list) or '当前未开启黑名单')
    indent()
    if enabled then
        blacklistActions(M, true)
        return
    end
    -- 关着的时候按钮留着当占位，压暗且点不动
    GUI:PushStyleVar(GUI.StyleVar_Alpha, 0.45)
    local ok, err = pcall(blacklistActions, M, false)
    GUI:PopStyleVar()
    if not ok then error(err, 0) end
end

local drawBaseSettingTab = function(M)
    -- v4 安装器按固定文本校验下方入口。绑定键分栏由 pcall 保证恢复单列后再抛错。
    -- MUAI_UPDATE_CHANNELS_SETTINGS_BEGIN
    M.DrawUpdateBranchSettings()
    -- MUAI_UPDATE_CHANNELS_SETTINGS_END
    GUI:Columns(2, 'BindKey', false)
    local ok, err = pcall(drawBindKeys, M)
    GUI:Columns(1)
    if not ok then error(err, 0) end
    M.UITool.WithColumns(2, 'AutoUpdate', false, drawBaseOptions, M)
    drawBlacklist(M)
    GUI:Separator(); GUI:Dummy(0, 0); indent()
    GUI:AlignFirstTextHeightToWidgets()
    if clicked('恢复本页默认设置', 310, 35) then
        M.ShowMsgUI(1, {'恢复默认操作不可逆，确定吗？'}, M.LoadDefWithOutRaidSetting)
    end
end

-- 原来堆在页签顶部的【使用说明】按副本拆成对应关系挂到各自的子页签里，内容一条不丢；
-- 剩下两句通用说明移进标题的 tooltip，免得每次都要往上翻着对。
-- 一个副本可能不止一条轴（绝伊甸的指路和绘图就是两条），所以每条副本给一列表
local timelineHints = {
    Alexander = { { path = 'String\\TheEpicOfAlexander' } },
    Dragonsong = { { path = 'String\\DragonsongsReprise' } },
    Omega = { { path = 'MuAi\\MuAiGuideTop' } },
    Fru = {
        { label = '指路', path = 'MuAi\\MuaiGuideFru' },
        { label = '绘图', path = 'String\\FuturesRewritten' },
    },
    M11S = { { path = 'MuAi\\MuAiGeneral', global = true } },
    M12S = { { path = 'MuAi\\MuAiGeneral', global = true } },
}
local timelineNote = '部分副本采用时间轴开发, 需要继承对应时间;\n上述外均无需继承, 到下面的设置中开启即可!'

-- 子页签正文比页签标题再让进一个字符宽：贴死窗口左边框看着太挤。
-- 宽度按当前字体实测，不写死像素；只在第一次用到时量。
local bodyShift
local function bodyIndent()
    if not bodyShift then
        local width = GUI:CalcTextSize('A')
        bodyShift = math.floor((tonumber(width) or 8) + 0.5)
    end
    indent(bodyShift)
end

-- 只有真有对应时间轴的副本才写这几行（绝妖星没有，就不写）；
-- M11S/M12S 用的是全局轴，属于特例，用黄字和普通时间轴区分开；
-- 一个副本有多条轴时用括号里的名字区分是给哪个功能继承的。
-- 缩进和收尾都在这里做完，免得上层多套一层 indent 让这一行和下面正文错位。
local function timelineHint(key)
    local hints = timelineHints[key]
    if not hints then return end
    for _, hint in ipairs(hints) do
        bodyIndent()
        GUI:AlignFirstTextHeightToWidgets()
        local prefix = hint.global and '全局轴继承' or '时间轴继承'
        if hint.label then prefix = prefix .. '(' .. hint.label .. ')' end
        prefix = prefix .. ': '
        if hint.global then
            GUI:TextColored(1, 1, 0, 1, prefix .. hint.path)
        else
            GUI:TextColored(0, 1, 1, 1, prefix .. hint.path)
        end
    end
    GUI:Dummy(0, 4)
end

-- 手风琴：同组标题互斥展开，点已展开的那个就整组收起（0 = 全收起）。
-- 开合只认 state.open；点击先记 state.next、下一帧开头才生效，
-- 这样同一帧里箭头和内容出自同一个状态，不会出现错位帧（错位帧会连带高度跳变，看着就是闪）。
local function accordion(state, index, label, tooltip)
    local shouldOpen = state.open == index
    GUI:SetNextTreeNodeOpened(shouldOpen, GUI.SetCond_Always)
    local nowOpen = GUI:CollapsingHeader(label)
    -- 点击时 ImGui 已把标题翻转，返回值与期望不一致即说明被点了
    if type(nowOpen) == 'boolean' and nowOpen ~= shouldOpen and state.next == nil then
        state.next = nowOpen and index or 0
    end
    if tooltip and GUI:IsItemHovered() then GUI:SetTooltip(tooltip) end
    return state.open == index
end

local function flushAccordion(state)
    if state.next ~= nil then state.open, state.next = state.next, nil end
end

local raidGroup, ultimateGroup, savageGroup = {}, {}, {}
local raids = {'FruConfigUI', 'FruMitigationUI', 'DancingMadUI', 'CatZDmuTankUI', 'DmuDpsUI'}
local dmuWindows = {'DancingMadUI', 'CatZDmuTankUI', 'DmuDpsUI'}

local function closeWindows(M, names, except)
    for _, name in ipairs(names) do
        if name ~= except and M[name] then M[name].open = false end
    end
end

local function toggleRaidWindow(M, name)
    M[name].open = not M[name].open
    closeWindows(M, raids, name)
end

-- 每个绝境战一个子页签，页签名承担了原来 BulletText 的作用，正文里不再重复副本名
local ultimateSections = {
    {
        '亚历山大绝境战',
        'Alexander',
        function()
            GUI:Text('由String开发, 无设置, 仅支持野队一套')
        end,
    },
    {
        '幻想龙诗绝境战',
        'Dragonsong',
        function()
            GUI:Text('由String开发, 无设置, 仅支持野队一套')
        end,
    },
    {
        '欧米茄绝境检定战',
        'Omega',
        function()
            GUI:Text('无设置, 仅支持野队一套')
        end,
    },
    {
        '光暗未来绝境战',
        'Fru',
        function(M, job)
            if clicked('指路设置', 150, 25) then
                M.ConfigFruInit = false
                toggleRaidWindow(M, 'FruConfigUI')
            end
            GUI:SameLine(0, 8)
            if clicked('减伤设置', 150, 25) then
                if not job then
                    M.InfoNoLog('当前玩家尚未就绪。')
                elseif M.IsHealer(job) then
                    M.InfoNoLog('不支持治疗职业<se.1>')
                else
                    toggleRaidWindow(M, 'FruMitigationUI')
                end
                closeWindows(M, dmuWindows)
            end
        end,
    },
    {
        '妖星乱舞绝境战',
        'Dmu',
        function(M, job)
            local config = M.Config
            local enabled, changed = checkbox(config.DmuCfg, 'Enable', '开启相关功能##DmuEnable', '是否开启妖星乱舞绝境战相关功能')
            if enabled then
                bodyIndent()
                if clicked('设置绘制指路', 150, 25) then toggleRaidWindow(M, 'DancingMadUI') end
                local child, label, other
                if job and M.IsTank(job) then
                    child, label, other = 'CatZDmuTankUI', 'CatZTankUI', 'DmuDpsUI'
                elseif job and M.IsDps(job) then
                    child, label, other = 'DmuDpsUI', 'DPS减伤UI', 'CatZDmuTankUI'
                end
                if child then
                    M[other].open = false
                    GUI:SameLine(0, 8)
                    if clicked(label, 150, 25) then toggleRaidWindow(M, child) end
                end
            end
            if changed then M.SaveConfig(config.DmuGuidePath, config.DmuGuideFile, 'DmuCfg') end
        end,
    },
}

local function drawUltimate(M, job)
    for index, section in ipairs(ultimateSections) do
        indent()
        if accordion(ultimateGroup, index, section[1]) then
            timelineHint(section[2])
            bodyIndent()
            section[3](M, job)
        end
    end
end

local m11sNotes = {
    '   请注意: 绘图包含全部机制, 为防止花眼',
    '   建议使用时请注意关闭其他绘图, 并将地',
    '   图ID 1325 添加到屏蔽黑名单！',
}
local m12sNotes = {
    '  添加一些额外的绘图, 包括:',
    '    1.门神, 致命灾变',
    '    2.本体, 1运, 火暗点名',
    '    3.本体, 4运, 踩塔激光, 击退',
    '    4.本体, 4运, 远近',
}
local m11sOptions = {
    {'M11SKickType', '##m11sKickType', '王者陨石闲人踩塔方式: ', 15, {'直飞', '斜飞'}},
    {'M11SGatherType', '##m11sGatherType', '陨石狂奔22分摊方式: ', 31, {'X字', '十字'}},
}
local m12sFaceOptions = {'传统', 'UpTime', '一字', 'MMW'}
local m12sMethodOptions = {'盗火改', 'NOCCHH'}
local m12sToggles = {
    {'M12SAutoFace2', '本体2运自动面向正上'},
    {'M12SP2is13', '本体3运1|3分组撞球（仅奶妈有用）'},
}

local function notes(messages)
    for _, text in ipairs(messages) do GUI:TextColored(1, 0, 1, 1, text) end
end

local function setChoice(tools, config, key, id, options, width)
    local choice, changed = tools.Combo(id, config[key], options, width, #options)
    if changed then config[key] = choice end
end

local function drawSavage(M)
    local main, tools = M.Config.Main, M.UITool
    indent()
    if accordion(savageGroup, 1, '阿卡狄亚零式-重量级3') then
        timelineHint('M11S')
        bodyIndent()
        if checkbox(main, 'M11SExDraw', '开启绘图') then notes(m11sNotes) end
        bodyIndent()
        checkbox(main, 'M11SOrbitalOmenAllMelee', '星轨链远程职业也场中处理')
        for _, row in ipairs(m11sOptions) do
            bodyIndent(); GUI:AlignFirstTextHeightToWidgets(); GUI:Text(row[3]); GUI:SameLine(0, row[4])
            setChoice(tools, main, row[1], row[2], row[5], 65)
        end
    end
    indent()
    if not accordion(savageGroup, 2, '阿卡狄亚零式-重量级4') then return end
    timelineHint('M12S')
    bodyIndent()
    local face = checkbox(main, 'M12SAutoFace1', '门神1运自动面向, 面向方式:')
    GUI:SameLine(0, 15)
    if face then setChoice(tools, main, 'M12SAutoFaceType', '##FaceType', m12sFaceOptions, 80) end
    for _, row in ipairs(m12sToggles) do bodyIndent(); checkbox(main, row[1], row[2]) end
    bodyIndent(); GUI:AlignFirstTextHeightToWidgets(); GUI:Text('本体4运打法：'); GUI:SameLine(0, 45)
    setChoice(tools, main, 'M12SP4Type', '##M12SP4Type', m12sMethodOptions, 80)
    bodyIndent()
    checkbox(main, 'M12SP4UpTime', '近战优化')
    GUI:SameLine(); GUI:Dummy(6, 0); GUI:SameLine(0, 36)
    if checkbox(main, 'M12SP4SendMacro', '发宏') then
        GUI:TextColored(1, 0, 0, 1, '   注意：宏的很快, 有被看出开了的风险！')
    end
    bodyIndent()
    if checkbox(main, 'M12SExDraw', '追加绘图') then notes(m12sNotes) end
end

local merchantToggles = {
    {'MerchantDraw', '开启绘图##Merchant'},
    {'MerchantGuide', '开启指路##Merchant', '  注意：唯一解机制的指路无法关闭！'},
    {'MerchantAimTool', '老1强制移动目标箭头##Merchant'},
    {'MerchantLockFace', '老1强制移动自动面向##Merchant', '  需要严格站在指路位置圈内！'},
}

local function drawMerchant(main)
    indent()
    if not GUI:CollapsingHeader('异闻商客奇谭') then return end
    indent(6, 5)
    local enabled = checkbox(main, 'Merchant', '全局开关##Merchant')
    GUI:TextColored(0, 1, 0, 1, '  攻略：MMW全2，如攻略不同建议关闭指路')
    GUI:Separator()
    if not enabled then return end
    for index, row in ipairs(merchantToggles) do
        indent(6, 5)
        if checkbox(main, row[1], row[2]) then
            if index == 1 then
                GUI:TextColored(1, 0, 1, 1, '  防止花眼请关闭其他绘图, 并将1317加入到')
                GUI:TextColored(1, 0, 1, 1, '  黑名单, 并停用Anyone全局')
                GUI:SameLine(); GUI:TextColored(1, 1, 0, 1, '[AMT]')
                GUI:SameLine(); GUI:TextColored(1, 0, 1, 1, '开头全部')
                GUI:TextColored(1, 0, 1, 1, '  ArgusDraws+用户请一定关闭加亮！')
            elseif row[3] then
                GUI:TextColored(1, 0, 1, 1, row[3])
            end
        end
        if index < #merchantToggles then GUI:Separator() end
    end
end

local drawRaidSettingTab = function(M)
    flushAccordion(raidGroup)
    flushAccordion(ultimateGroup)
    flushAccordion(savageGroup)
    if accordion(raidGroup, 1, '绝境战', timelineNote) then
        local player = playerSnapshot()
        drawUltimate(M, player and player.job)
    end
    if accordion(raidGroup, 2, '零式', timelineNote) then drawSavage(M) end
    if accordion(raidGroup, 3, '其他') then drawMerchant(M.Config.Main) end
end

local function setSpeed(kind, value, backwards, strafe, walking)
    local player = Player
    if player and type(player.SetSpeed) == 'function' and backwards and strafe and walking then
        player:SetSpeed(kind, value, backwards, strafe, walking)
        return true
    end
end

local function applyWalking(M, value)
    if value ~= gDevHackRunningSpeed
            and setSpeed(1, value, gDevHackBackwardsSpeed, gDevHackStrafeSpeed, gDevHackWalkingSpeed) then
        gDevHackRunningSpeed = value
        M.InfoNoLog('移动速度修改为：' .. value)
    end
end

local function restoreWalking()
    if Player and type(Player.ResetSpeed) == 'function' then
        Player:ResetSpeed(1)
        gDevHackRunningSpeed = 6.0
        gDevHackWalkingSpeed, gDevHackBackwardsSpeed, gDevHackStrafeSpeed =
            2.4000000953674, 2.4000000953674, 2.4000000953674
        gDevHackWalkRatio = gDevHackRunningSpeed / gDevHackWalkingSpeed
    end
end

local function applyZoom(_, value)
    if value ~= gDevHackMaxZoom and Hacks and type(Hacks.SetCamMaxZoom) == 'function' and gDevHackMinZoom then
        Hacks:SetCamMaxZoom(gDevHackMinZoom, value)
        gDevHackMaxZoom = value
    end
end

local function restoreZoom()
    if Hacks and type(Hacks.ResetCamMaxZoom) == 'function' then
        Hacks:ResetCamMaxZoom()
        gDevHackMaxZoom, gDevHackMinZoom = 20.0, 1.5
    end
end

local function applyMount(M, value)
    if value ~= gDevHackMountRunningSpeed
            and setSpeed(2, value, gDevHackMountBackwardsSpeed, gDevHackMountStrafeSpeed, gDevHackMountWalkingSpeed) then
        gDevHackMountRunningSpeed = value
        M.InfoNoLog('地面坐骑速度修改为：' .. value)
    end
end

local function restoreMount()
    if setSpeed(2, 9.0, gDevHackMountBackwardsSpeed, gDevHackMountStrafeSpeed, gDevHackMountWalkingSpeed) then
        gDevHackMountRunningSpeed = 9.0
    end
end

local hackRows = {
    {'SpeedHack', '##hackSpeed', '   移动速度作弊： ', '应用移动', '还原移动', applyWalking, restoreWalking},
    {'HackZoom', '##hackZoom', '   最大视距作弊： ', '应用视距', '还原视距', applyZoom, restoreZoom},
    {'MountSpeedHack', '##hackMountSpeed', '   地面坐骑速度： ', '应用坐骑', '还原坐骑', applyMount, restoreMount},
}
local function numeric(value)
    local number = tonumber(value)
    if number and number == number and math.abs(number) < math.huge then return number end
end

local drawToolsTab = function(M)
    local main, tools = M.Config.Main, M.UITool
    GUI:BulletText('Mini内置Hack功能'); GUI:Dummy(0, 3)
    for _, row in ipairs(hackRows) do
        local key = row[1]
        GUI:Text(row[3]); GUI:SameLine()
        local text, changed = tools.WithWidth(35, GUI.InputText, GUI, row[2], tostring(main[key] or ''), GUI.InputTextFlags_CharsNoBlank)
        if changed then main[key] = numeric(text) end
        GUI:SameLine()
        if clicked(row[4], 75, 20) then
            local value = numeric(main[key])
            if value then row[6](M, value) end
        end
        GUI:SameLine()
        if GUI:Button(row[5], 75, 20) then row[7]() end
    end
    GUI:Separator(); GUI:Dummy(0, 2); GUI:BulletText('目标圈HACK辅助功能')
    indent(8)
    checkbox(main, 'AttackRangeHelper', '绘制原始攻击范围')
    GUI:SameLine(0, 25)
    local replace = GUI:Checkbox('接管攻击距离显示', main.AttackRangeReplace)
    if replace ~= main.AttackRangeReplace then
        local settings = MoogleTelegraphs and MoogleTelegraphs.Settings
        if replace and not settings then
            M.InfoNoLog('接管攻击距离显示需要先加载 MoogleTelegraphs。')
        else
            main.AttackRangeReplace = replace
            if settings then settings.DrawAttackRange = not replace end
            M.InfoNoLog(replace and '已接管攻击范围显示。' or '已取消接管攻击范围显示。')
        end
    end
    if main.AttackRangeHelper then
        indent(8)
        tools.ColorRow('范围外颜色', main.OutRangeColor)
        GUI:SameLine(0, 69)
        tools.ColorRow('范围内颜色', main.InRangeColor)
        GUI:AlignFirstTextHeightToWidgets(); GUI:Text('  边缘线宽度 '); GUI:SameLine()
        main.LineSize = tools.WithWidth(80, GUI.SliderFloat, GUI, '##LineSize', main.LineSize, 1, 10)
    end
end

local developerEvents = {
    {'1.OnMarkerAdd', {'ShowMarkId', '实体上显示MarkId'}, {'PrintMarkId', '当实体AddMark时将信息输出到聊天栏'}},
    {'2.OnEntityChannel', {'ShowSkillId', '实体上显示读条ID'}, {'PrintChannelInfo', '当实体读条时将信息输出到聊天栏'}},
    {'3.OnEntityCast', {'PrintCastInfo', '当实体技能判定时将信息输出到聊天栏'}},
    {'4.OnAOECreate', {'CacheAoeInfo', '缓存AOE信息'}, {'PrintAoeInfo', '当AOE生成时将信息输出到聊天栏'}},
    {'5.OnMapEffect', {'PrintMapEffect', '将OnMapEffect信息输出到聊天栏'}},
    {'6.ObjectScript', {'EventObjectScript', '将OEventObjectScript输出到聊天栏'}},
    {'7.OnAddEntityVFX', {'PrintVFXInfo', '将entityVFX信息输出到聊天栏'}},
}
local vfxLimits = {
    {'VFXFilterMax', '##VFXIdMax', '  VFX ID最大值:'},
    {'VFXFilterMin', '##VFXIdMin', '  VFX ID最小值:'},
}

local function developerView(M)
    local dev = M.Develop
    GUI:BulletText('指路视角')
    indent()
    if dev.JobView then
        if clicked('取消视角', 280, 20) then
            dev.JobView = false
            M.GetSelfPos()
            M.InfoNoLog('退出视角调试, 视角还原到：' .. (M.SelfPos or '等待玩家'))
        end
        return
    end
    local index = M.IndexOf(M.JobPosName, dev.ViewedJob)
    local choice, changed = M.UITool.Combo('作为第一视角', index, M.JobPosName, 40, #M.JobPosName)
    if changed then dev.ViewedJob = M.JobPosName[choice] end
    GUI:SameLine(0, 50)
    if clicked('开始', 120, 20) then
        if not M.SelfPos then
            M.ShowMsgUI(3, {'当前没有加入小队！'})
        elseif not table.contains(M.JobPosName, dev.ViewedJob) then
            M.ShowMsgUI(3, {'填写有误！请重新填写'})
        else
            dev.JobView = true
            M.GetSelfPos()
            M.InfoNoLog('进入视角调试模式, 当前视角：' .. (M.SelfPos or '等待玩家'))
        end
    end
end

local function drawDeveloperEvents(M)
    local dev, tools = M.Develop, M.UITool
    indent()
    checkbox(dev, 'ShowTetherInfo', '显示所有实体连线信息')
    GUI:Dummy(6, 5); GUI:BulletText('Events')
    indent(); GUI:AlignFirstTextHeightToWidgets(); GUI:Text('公共显示时间(s) '); GUI:SameLine()
    dev.ShowTime = tools.WithWidth(180, GUI.SliderInt, GUI, '##ShowAddMarkTime', dev.ShowTime, 1, 100) or dev.ShowTime
    for _, event in ipairs(developerEvents) do
        indent(3)
        GUI:Text(event[1])
        for i = 2, #event do
            indent()
            checkbox(dev, event[i][1], event[i][2])
        end
    end
    if dev.PrintVFXInfo then
        indent()
        if checkbox(dev, 'VFXFilter', '过滤VFX') then
            for _, row in ipairs(vfxLimits) do
                GUI:AlignFirstTextHeightToWidgets(); GUI:Text(row[3]); GUI:SameLine()
                local value, changed = tools.WithWidth(120, GUI.InputInt, GUI, row[2], dev[row[1]])
                if changed then dev[row[1]] = value end
            end
            indent()
            checkbox(dev, 'VFXFilterNoPlayer', '不显示玩家角色VFX')
        end
    end
end

local drawDeveloperTab = function(M)
    indent()
    GUI:TextColored(1, 0, 0, 1, '※本页内容为开发工具，请勿乱动！')
    GUI:Separator(); GUI:Dummy(0, 0)
    developerView(M)
    GUI:Separator(); GUI:Dummy(0, 0); GUI:BulletText('调试')
    indent()
    if clicked('刷新UI', 120, 20) then M.LoadUI(true) end
    GUI:SameLine(205, 0)
    checkbox(M.Develop, 'UIRefresh', '持续刷新')
    GUI:Dummy(6, 0); indent()
    if clicked('重载副本脚本', 120, 20) then M.LoadRaidScripts(true) end
    GUI:SameLine(205, 0)
    if clicked('重载MuAiGuide', 120, 20) then
        if type(M.RequestReloadGuide) == 'function' then
            M.RequestReloadGuide()
        else
            M.ShowMsgUI(3, {'当前根入口版本较旧，请使用 Minion 的 Reload 完成重载。'})
        end
    end
    GUI:Dummy(6, 0); indent()
    if clicked('显示日志弹窗', 120, 20) and M.LogInfo and next(M.LogInfo) then M.ShowMsgUI(2, M.LogInfo) end
    GUI:Separator(); GUI:Dummy(0, 0)
    if GUI:CollapsingHeader('工具') then drawDeveloperEvents(M) end
end

local supportImages = {{'wechatPay', 'WeChatPay.png'}, {'alipay', 'AliPay.png'}}
local supportWindows = {'QRCodeUI', 'SponsorUI'}
-- 黑名单管理挂在基本页，切走别的页签就一起收起，免得留在屏幕上盖住别的内容
local blacklistWindows = {'DrawBlackListUI'}
local drawSupportTab = function(M)
    GUI:TextColored(0, 1, 0, 1, '如果您觉得本插件很棒, 可以点击下方按钮进行打赏.')
    for index, row in ipairs(supportImages) do
        if index > 1 then GUI:SameLine(185) end
        GUI:ImageButton(row[1], imagePath(row[2]), 155, 155)
        if GUI:IsItemClicked(0) then
            M.ShowQRCodeUI(index)
            M.SponsorUI.open = false
        end
    end
    if clicked('赞助者&鸣谢名单', 340, 30) then
        M.QRCodeUI.open = false
        M.SponsorUI.open = not M.SponsorUI.open
    end
end
local function closeLinkHandle(M, linkName, handle, err)
    if handle then
        local closed
        closed, err = handle:close()
        if closed then return end
    end
    M.LogError('UI', '打开网页失败', { link = linkName, error = err })
end

-- 公共区在六个页签底部重复出现，样式上刻意和页面设置项拉开距离：
-- 一条双分隔线切出独立的底部条，正文压成灰字，动作用的按钮收小一号。
-- 这样切页签时它读起来是窗口的公共信息，而不是本页自己的设置项。
local COMMON_TEXT = HINT_TEXT
local COMMON_BTN_W, COMMON_BTN_H = 120, 18

local function commonLine(text)
    GUI:AlignFirstTextHeightToWidgets()
    GUI:TextColored(COMMON_TEXT[1], COMMON_TEXT[2], COMMON_TEXT[3], 1, text)
end

---@param M MuAiGuide
local drawCommon = function(M)
   -- GUI:Separator()
    GUI:Dummy(0, 1)
    GUI:Separator()
    GUI:Dummy(0, 6)

    commonLine('· BUG反馈,QQ群1106367633')
    GUI:SameLine(PANEL_RIGHT - COMMON_BTN_W, 0)
    if clicked('点此加入', COMMON_BTN_W, COMMON_BTN_H) then
        closeLinkHandle(M, 'QQ群', io.popen('start "" "https://qm.qq.com/q/BGzv02jsiI"'))
        M.InfoNoLog('加群答案为：MuAiCore(注意大小写)<se.1>')
    end

    commonLine('· GitHub主页（说明书）')
    GUI:SameLine(PANEL_RIGHT - COMMON_BTN_W, 0)
    if clicked('点击打开', COMMON_BTN_W, COMMON_BTN_H) then
        closeLinkHandle(M, 'GitHub 主页', io.popen('start "" "https://github.com/SuzukazeYuYa/MuAiCore"'))
    end

    commonLine('· 更新详细版本日志')
    GUI:SameLine(PANEL_RIGHT - COMMON_BTN_W, 0)
    if clicked('点击查看', COMMON_BTN_W, COMMON_BTN_H) then
        -- MUAI_INSTALLER_V4_LOG_LINK: io.popen('start ' .. M.GetUpdateLogUrl())
        closeLinkHandle(M, '更新日志', io.popen('start "" "' .. M.GetUpdateLogUrl() .. '"'))
    end

    GUI:Dummy(0, 4)
    GUI:Separator()
    GUI:Dummy(0, 3)
    commonLine('· 版本信息')
    -- MUAI_UPDATE_CHANNELS_STATUS_BEGIN
    if type(M.DrawUpdateBranchStatus) == 'function' then
        M.DrawUpdateBranchStatus()
        return
    end
    -- MUAI_UPDATE_CHANNELS_STATUS_END
    if M.LatestVer == nil then
        if M.VersionState == 'checking' then
            commonLine('   正在检查在线版本，请稍候…')
            commonLine('   失败会自动重试两次。')
        else
            GUI:TextColored(1, 1, 0, 1, '   获取在线版本信息失败！请检查网络状态，')
            GUI:TextColored(1, 1, 0, 1, '   或点击上方链接查看版本状态！')
        end
        GUI:AlignFirstTextHeightToWidgets()
        commonLine('                      ver.' .. M.VERSION .. ' ')
        GUI:SameLine(PANEL_RIGHT - 120, 0)
        if clicked('尝试检查版本', 120, COMMON_BTN_H) then
            M.CheckVersion()
        end
    else
        if M.LatestVer > M.VERSION then
            GUI:TextColored(0, 1, 0, 1, '  有新的版本: ver.' .. M.LatestVer .. '   当前版本: ver.' .. M.VERSION)
            GUI:TextColored(1, 1, 0, 1, '  提示：如无法正常更新，请点击上方链接手动覆盖！')
            -- 更新按钮单独一行右对齐，跟公共区其它按钮同一条右边缘
            GUI:Dummy(0, 0)
            GUI:SameLine(PANEL_RIGHT - 200, 0)
            if clicked('点击此处进行更新', 200, COMMON_BTN_H) then
                if M.LogInfo ~= nil then
                    M.ShowMsgUI(2, M.LogInfo)
                else
                    M.ForceUpdate()
                end
            end
        else
            GUI:AlignFirstTextHeightToWidgets()
            GUI:TextColored(0, 1, 0, 1, '   当前已是最新版本: ver.' .. M.VERSION .. '   ')
            GUI:SameLine(PANEL_RIGHT - 100, 0)
            if clicked('检查更新', 100, COMMON_BTN_H) then
                M.CheckVersion()
            end
        end
    end
end

local function drawMainWindow(M, renderers, footer)
    local x, y = GUI:GetWindowPos()
    if type(x) == 'number' and type(y) == 'number' then
        M.MainUI.uiPos.x, M.MainUI.uiPos.y = x + WIN_WIDE, y
    end
    if M.MainUI.visible and not GUI:IsWindowCollapsed() then
        GUI:Separator()
        GUI:Dummy(0, TAB_PAD_Y)
        GUI:Dummy(2, 2)
        GUI:SameLine()
        GUI:AlignFirstTextHeightToWidgets()
        GUI:Text('|')
        GUI:SameLine()
        local tabindex = GUI_DrawTabs(M.MainUI.tabs)
        GUI:Dummy(0, TAB_PAD_Y)
        if M.RaidLoadFailures and #M.RaidLoadFailures > 0 then
            GUI:TextWrapped('副本脚本加载失败：' .. table.concat(M.RaidLoadFailures, '、'))
            if GUI:Button('重新加载副本脚本') then M.LoadRaidScripts(true) end
        end
        local draw = renderers[tabindex]
        if draw then draw(M) end
        if tabindex ~= 1 then M.DefaultJobsUI.open = false end
        if tabindex ~= 6 then closeWindows(M, supportWindows) end
        if tabindex ~= 3 then closeWindows(M, raids) end
        if tabindex ~= 2 then closeWindows(M, blacklistWindows) end
        footer(M)
    end
    GUI:SetWindowSize(WIN_WIDE, 0)
end

local drawTabs
local windowOptions = { drawWhenClipped = true }
MainUI.draw = function()
    local M = MuAiGuide
    -- 公共区（drawCommon）和更新状态区（UpdateChannels）共用同一套右对齐基准与灰字色
    if M.MainUI then
        M.MainUI.panelRight, M.MainUI.commonText = PANEL_RIGHT, COMMON_TEXT
    end
    if not drawTabs then drawTabs = {drawJobTab, drawBaseSettingTab, drawRaidSettingTab, drawToolsTab, drawDeveloperTab, drawSupportTab} end
    if not M.MainUI.tabs then M.MainUI.tabs = GUI_CreateTabs('职能,基本,副本,辅助,开发,赞助') end
    GUI:SetNextWindowSize(WIN_WIDE, 0, GUI.SetCond_Appearing)
    M.UITool.WithWindow('MuAiCore Setting', M.MainUI, drawMainWindow, windowOptions, M, drawTabs, drawCommon)
    M.SaveConfig(M.Config.MainPath, M.Config.MainFile, 'Main')
end
return MainUI
