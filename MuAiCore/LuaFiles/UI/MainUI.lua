local MainUI = {}
-- 新版外观：页签行改成窗口内的左右分栏——左栏竖排导航子窗口，右栏正文子窗口。
-- 必须用子窗口而不是同窗 SameLine/Indent：宿主的老式 Columns 切列只按窗口左边算，
-- 同窗右移的正文里一出现 Columns 就会把内容拉回窗口最左边，压到导航上。
local NAV_W = 112                -- 导航按钮宽（兜底值，实际按栏宽实测）
local NAV_PAD = 4                -- 导航子窗口的内边距
local NAV_CHILD_W = NAV_W + NAV_PAD * 2
local NAV_GAP = 8                -- 左右两栏间距
local BODY_W = 338               -- 正文子窗口宽：内宽 330，页内内容框都从 indent 10 起画到 320，
                                 -- 左右各留 10，中间一栏的内容才算真正居中
-- 有些页（妖星乱舞的 CatZ/DPS 减伤表最多六列）正文栏 338 放不下：展开时整窗临时加宽这一截，
-- 收起就收回。宽度取上一帧内容报上来的值，和高度一样允许一帧延迟。
local BODY_EXTRA_WIDE = 100
-- 窗口内容内边距（宿主 WindowPadding 默认 8）：标题栏下面那条分割线要按它往上顶回去贴住标题栏
local WIN_PAD = 8
local WIN_WIDE = 8 + NAV_CHILD_W + NAV_GAP + BODY_W + 8
-- 第三栏：职能页的「默认优先级」和基本页的「黑名单管理」共用这一栏，宽度各给各的，
-- 同一时刻只可能开一个（切页就把另一页的那个收起来）
local PANE3_W = NAV_CHILD_W     -- 默认优先级：和左栏等宽，左右对称
local PANE_BL_W = 260           -- 黑名单管理：类型下拉 + 勾选列表 + 手动ID，比默认优先级宽
local PANE_QR_W = 420           -- 赞助页的二维码：400 原图 + 左右各 10 内边距，按原尺寸显示
local PANE_FRU_W = 420          -- 副本设置页：光暗未来减伤设置表格加宽到第三栏
local PANE_DMU_W = 480          -- 副本设置页：妖星乱舞减伤表列多，给宽一点
-- 黑名单栏还要再宽 3 个中文字：副本名最长能到「欧米茄零式时空狭缝 德尔塔幻境1」这种，
-- 类型名也有「大型任务-零式」，只按 260 算会把结尾截掉。字宽取宿主的，字体缩放了也跟着变
local function cjkPad(count)
    local w = tonumber(GUI:CalcTextSize('中'))
    if not w or w <= 0 then w = 14 end
    return math.floor(w * count + 0.5)
end
-- 第三栏子窗口的内边距：上下统一 4；左右按栏各给——黑名单栏里是文字和列表，
-- 要跟正文列一样左右各留 10，不然文字紧贴栏边，一进裁剪区看着就像被切掉了
local PANE_PAD_Y = 4
local PANE_BL_PAD_X = 10
-- 第三栏整体右移几像素：栏左缘离竖线只有 3px、右缘离窗口右边有 8px，看着偏左不对称。
-- 子窗口右移这么多、宽度同步减这么多，右缘不动，栏内所有模块（默认优先级/黑名单/二维码）一起右移。
local PANE_SHIFT_X = 4
-- 三栏统一的顶部占位：子窗口顶边就是裁剪线，第一行文字贴着它上下都会被切掉半个字。
-- 导航栏、正文栏、第三栏都用这同一个值，三栏首行才算齐平
local COLUMN_PAD_TOP = 4
-- 正文子窗口高度：第一帧先给个估值，之后每帧按上一帧正文的实际高度回填，窗口高度跟着内容走
local BODY_H_DEFAULT, BODY_H_MIN = 430, 200
-- 整窗高度上限：页内容再多也不让窗口长过这个值，超出部分在正文栏里滚动。
-- 除正文栏以外的固定高度（页签行 + 分割线 + 底部版本区）每帧实测后存着，下一帧用它反推正文可用高度。
local MAX_WIN_H = 1000
local CHROME_H_GUESS = 220
local NAV_ITEM_H, NAV_ITEM_GAP = 30, 2
local QUICK_ITEM_H, QUICK_ITEM_GAP = 24, 2
-- 导航/快捷按钮上的图标：Image\NavIcons 下的 32px 线稿 PNG，按 16/14 画，左边距跟着设计稿
local NAV_ICON, NAV_ICON_PAD = 16, 10
local QUICK_ICON, QUICK_ICON_PAD = 14, 8
local ICON_TEXT_GAP = 6
local navIcons = {'Jobs', 'Basic', 'Raid', 'Tools', 'Dev', 'Sponsor'}
local quickIcons = {'Group', 'Home', 'Log'}
-- 页内所有 SameLine 偏移都是「正文起点 = 8」时代写的，统一走 sameLine() 留一个偏移口子
local PAD_X = 0
-- 标题分割线和下方各栏之间的留白。
local TAB_PAD_Y = 6
-- 正文列右对齐基准（相对正文起点）：330 = 正文内宽，右对齐元素的右边缘落在栏尾；
-- 页内内容框统一从 indent 10 起、到 320 收尾，所以栏尾和内容框右缘不是同一条线
local PANEL_RIGHT = 330
-- 版本信息区当前用的右对齐基准：平时是正文列的 332，画底部横条时切成整窗内右缘
local footerRight = PANEL_RIGHT
-- 说明性文字统一用这套灰：不抢主内容的视线，又比禁用色清楚。公共区也分享同一份。
local HINT_TEXT = {0.62, 0.64, 0.71}

-- SameLine 的偏移从窗口左边算，正文右移后页内所有偏移都要带上 PAD_X。
-- 无参调用必须原样转发：显式传间距 0 等于把宿主默认的 ItemSpacing.x 一起吃掉，
-- 元素会比原来左移几个像素（indent() 之类一改就整体错位），所以这里按参数个数分情况走。
local function sameLine(x, y)
    if x == nil then
        GUI:SameLine()
    elseif y == nil then
        GUI:SameLine(x + PAD_X)
    else
        GUI:SameLine(x + PAD_X, y)
    end
end
local slots4 = {'MT', 'H1', 'D1', 'D2'}
local slots8 = {'MT', 'ST', 'H1', 'H2', 'D1', 'D2', 'D3', 'D4'}
local roleColors = {MT = {0, 0.3, 1}, ST = {0, 0.3, 1}, H1 = {0, 1, 0}, H2 = {0, 1, 0}}
local dpsColor = {1, 0, 0}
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
-- 画图模式：单一模式只出「画图类型」下拉，混合模式出 4 个勾选框
local drawerModeLabels = { '单一模式', '混合模式' }
-- DrawerType 是标志位叠出来的，混合模式下可能是多个值相加；判断“是不是单独一种”
local function isSingleRenderType(value)
    for i = 1, #renderFlags do
        if renderFlags[i][1] == value then return true end
    end
    return false
end
local imageRoot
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

-- 8 个职能文字（MT/ST/H1/H2/D1-D4）预渲染成 72x48 的高清 PNG：
-- 宿主字体按点阵缩放，放大字号会糊；直接用图可以画得更大更清晰，且原图 2x 缩放后边缘仍锐利
local roleImages = {}
local function roleImage(label)
    if not roleImages[label] then roleImages[label] = imagePath('RoleLabel\\' .. label .. '.png') end
    return roleImages[label]
end

local navIconFiles = {}
-- 白底主题下浅色图标看不见，改用 Image\NavIcons\Dark 里的深色版；深色版没装时退回原图
local function navIconFile(name, dark)
    local key = (dark and 'd|' or 'n|') .. name
    if not navIconFiles[key] then
        local path = dark and imagePath('NavIcons\\Dark\\' .. name .. '.png') or nil
        if not (path and FileExists(path)) then path = imagePath('NavIcons\\' .. name .. '.png') end
        navIconFiles[key] = path
    end
    return navIconFiles[key]
end

local function indent(width, height)
    GUI:Dummy(width or 6, height or 0)
    sameLine()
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

local function drawMultiSelect(M)
    local guide = M.MultiGuide
    if not guide.onMap() then return end
    -- 指导模式单独占一块：上方补一条横线，和「当前职能」区分开。
    -- Separator 会把光标挪回行首，所以线后要按调用方同样的缩进重新缩进，否则复选框会贴到列最左边。
    GUI:Separator()
    indent(10)
    -- 行夹在上下两条分割线之间：往下挪 3px 才上下居中，画完再把下一行光标移回 3px，
    -- 下面的分割线位置保持不动。用屏幕坐标挪，SetCursorPosY 对 Checkbox/Button 不生效。
    -- sameLine() 会把 Y 重置回原始行顶，所以每个按钮前都要重新按 rowY 对齐，否则按钮会比文字高 3px
    local ROW_CENTER_DY = 3
    local baseX, baseY = GUI:GetCursorScreenPos()
    local rowY
    if type(baseY) == 'number' then rowY = baseY + ROW_CENTER_DY end
    local function alignRowY()
        if type(rowY) ~= 'number' then return end
        local sx = GUI:GetCursorScreenPos()
        if type(sx) == 'number' then GUI:SetCursorScreenPos(sx, rowY) end
    end
    alignRowY()
    local enabled, changed = GUI:Checkbox('指导模式', guide.enable)
    guide.enable = enabled
    if changed and not enabled then guide.initList() end
    M.UITool.Tooltip('可以显示其他队友当前应该去哪')
    -- 只要当前是指导地图（onMap() 在上面已拦住）就始终显示两个按钮，和复选框同一显示条件；
    -- 没打勾时压暗且不响应点击，打勾后才可交互
    sameLine()
    alignRowY()
    local function guideActions(allow)
        if guide.Count() > 1 then
            if clicked('清空指导', 100, 20) and allow then
                guide.initList()
                M.ShowMsgUI(3, {'已清空指导列表'})
            end
        elseif clicked('全选指导', 100, 20) and allow then
            guide.initList()
            for label in pairs(M.Party) do
                if label ~= M.SelfPos then guide.addPlayer(label) end
            end
        end
        sameLine()
        alignRowY()
        if clicked('还原颜色', 100, 20) and allow then
            guide.resetAllColor()
            M.ShowMsgUI(3, {'已还原默认指路颜色'})
        end
    end
    if enabled then
        guideActions(true)
    else
        GUI:PushStyleVar(GUI.StyleVar_Alpha, 0.45)
        local ok, err = pcall(guideActions, false)
        GUI:PopStyleVar()
        if not ok then error(err, 0) end
    end
    if type(rowY) == 'number' then
        local nx, ny = GUI:GetCursorScreenPos()
        if type(ny) == 'number' then GUI:SetCursorScreenPos(nx, ny - ROW_CENTER_DY) end
    end
end

local function multiMember(M, label, info, theme)
    local guide, config = M.MultiGuide, M.Config.Main
    local own = label == M.SelfPos
    local enabled = not own and guide.isPlayerInGuide(info.id)
    -- 指导列（相对列表外框 77..114，中心 95.5）：复选框宽 20，左缘从 86 起才正好居中
    sameLine(86)
    -- 行内光标在行带顶部（给文字/图标留的偏移），控件本身矮一截会贴在行带上方；
    -- 复选框(20px)/色块(18px)相对 35px 行带往下放 4px 才上下居中（图标 25px 本来就是居中的）。
    local csx, csy = GUI:GetCursorScreenPos()
    if type(csx) == 'number' and type(csy) == 'number' then
        GUI:SetCursorScreenPos(csx, csy + 4)
    end
    -- 配色跟主题的勾选框强调色走：未勾用中性底，勾上用主题色底 + 亮勾；白底主题也改染成蓝
    local function col(key, r, g, b)
        local c = theme and theme[key]
        if c then return c[1], c[2], c[3], c[4] or 1 end
        return r, g, b, 1
    end
    local off = { col('checkOff', 0.20, 0.22, 0.28) }
    local offHover = { col('checkOffHover', 0.27, 0.30, 0.37) }
    local on = { col('checkOn', 0.20, 0.34, 0.62) }
    local onHover = { col('checkOnHover', 0.26, 0.43, 0.74) }
    local mark = { col('checkMarkOn', 0.85, 0.93, 1.00) }
    local bg = enabled and on or off
    local hover = enabled and onHover or offHover
    GUI:PushStyleColor(GUI.Col_FrameBg, bg[1], bg[2], bg[3], bg[4] or 1)
    GUI:PushStyleColor(GUI.Col_FrameBgHovered, hover[1], hover[2], hover[3], hover[4] or 1)
    GUI:PushStyleColor(GUI.Col_FrameBgActive, hover[1], hover[2], hover[3], hover[4] or 1)
    GUI:PushStyleColor(GUI.Col_CheckMark, mark[1], mark[2], mark[3], mark[4] or 1)
    local checked, value, changed = pcall(GUI.Checkbox, GUI, '##multiGuide_' .. label, enabled)
    GUI:PopStyleColor(4)
    if not checked then error(value, 0) end
    if changed then
        if own then M.ShowMsgUI(3, {'无法修改自己是否在指导列表!'})
        elseif value then guide.addPlayer(label)
        else guide.removePlayer(label) end
    end
    -- 颜色列（相对列表外框 114..158，中心 136）：色块宽 18，左缘 127 居中。
    -- sameLine 的 y 回到原行顶，不带复选框那次下移，所以色块这里要自己再往下挪 4px 才和复选框同心
    sameLine(127)
    csx, csy = GUI:GetCursorScreenPos()
    if type(csx) == 'number' and type(csy) == 'number' then
        GUI:SetCursorScreenPos(csx, csy + 4)
    end
    local color = own and config.GuideColor or config.MultiColor[label]
    local flags = GUI.ColorEditMode_NoInputs + (own and GUI.ColorEditMode_NoTooltip or 0)
    local r, g, b, a, edited = GUI:ColorEdit4('##guideToolColor_' .. label, color.r, color.g, color.b, color.a, flags)
    if own then
        M.UITool.Tooltip('你无法修改自己的指路颜色, 请到基本设置修改!')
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
-- 小队列表表头：以前是把 | 字符塞进一行文字里分列（'  | 职能 | 职业 | …'），
-- 字符本身有宽度、字形又细又短，和下面的列边界对不齐，整行看着像乱码。
-- 现在标签和竖线分开画：竖线用 AddLine 画在列边界上，标签按「正文里那一列的实际中心」落位。
-- 不能按列宽等分居中——正文的职能字是左对齐、名字是「图标右侧到内容右缘」居中，
-- 都不是等分列，硬套等分会整行歪。下面的数字全部按截图量的，坐标原点 = 正文栏内容左缘，
-- 列表外框（宽 310 的那个 child）落在 14..323。
local HEADER_H = 17
local headerLayout = {
    -- 不显示指导列：职能字 34..51（中心 42）、职业图标 85..107（中心 96）、名字 193..259（中心 226）
    plain = {
        bounds = { 14, 66, 130, 323 },
        labels = { { '职能', 42 }, { '职业', 96 }, { '小队成员', 226 } },
    },
    -- 指导模式：列表外框左边相对正文左缘是 14，列宽（相对外框）39/38/37/44/151，
    -- 颜色列不再留 62px 宽（颜色块和表头都贴左、右边空一大条），各列表头按对应列中心落位
    multi = {
        bounds = { 14, 53, 91, 128, 172, 323 },
        labels = { { '职能', 34 }, { '职业', 72 }, { '指导', 110 }, { '颜色', 150 }, { '小队成员', 248 } },
    },
}
local function drawPartyHeader(M)
    local layout = M.MultiGuide.enable and headerLayout.multi or headerLayout.plain
    local sx, sy = GUI:GetCursorScreenPos()
    if type(sx) ~= 'number' or type(sy) ~= 'number' then
        GUI:Text(M.MultiGuide.enable and '  职能   职业   指导   颜色        小队成员'
                or '  职能   职业           小队成员')
        return
    end
    -- 15 是这套字体的墨迹高（GetTextLineHeight 返回的是行框高，偏大），行内居中要按墨迹算
    local textY = sy + math.floor((HEADER_H - 15) * 0.5)
    for _, item in ipairs(layout.labels) do
        local textW = GUI:CalcTextSize(item[1])
        GUI:SetCursorScreenPos(math.floor(sx + item[2] - textW * 0.5), textY)
        GUI:Text(item[1])
    end
    local div = (M.UITool and M.UITool.Theme and M.UITool.Theme.separator) or { 0.30, 0.33, 0.42, 1 }
    for _, bx in ipairs(layout.bounds) do
        -- 和正文分隔线同色同粗细，看着才像表格框而不是又画了一串字符
        GUI:AddLine(math.floor(sx + bx), sy + 1, math.floor(sx + bx), sy + HEADER_H - 1,
                GUI:GetColorU32(div[1], div[2], div[3], div[4] or 1), 1)
    end
    GUI:SetCursorScreenPos(sx, sy)
    GUI:Dummy(0, HEADER_H)
end

-- 小队列表固定几何：每行等距 35px，上下各留 1px，行内光标距行带顶 3px。
-- 不再用容器自己的流式排版和 Separator 撑行：首行没有上一条分隔线、末行没有下一条分隔线，
-- 行高会跟着差 1~3px；这里按固定行带直接定位，所有行的视觉高度一致，内容高度也刚好等于列表高度。
local PARTY_LIST_W = 310
local PARTY_LIST_PAD_X = 4
local PARTY_LIST_PAD_Y = 1
local PARTY_ROW_PITCH = 35
local PARTY_ROW_OFFSET_Y = 3

local function drawPartyRows(M, slots, partyCount, down)
    -- 列表里各行的行高：职业图标 25px、Selectable 24px，取两者里矮的那个当名字的居中容器
    local ROW_H = 24
    -- 名字在行内的下移量。GetTextLineHeight 在这里返回行框高度(≈24)而不是墨迹高度，
    -- 按它算恒为 0~2px 等于没动；实测 12 偏下、6 偏上，9 再量仍低 1px，取 8 与图标/职能字同心。
    local NAME_DY = 8
    local multi, state = M.MultiGuide.enable, M.MainUI
    local theme = M.UITool and M.UITool.Theme
    -- 指导模式复选框的颜色同样从当前主题调色板取（checkOff/checkOn/checkMarkOn）
    local styleTheme = (multi and partyCount > 0) and theme or nil
    local originX, originY = GUI:GetCursorScreenPos()
    -- 高亮铺满整个格子：用子窗口实际矩形当行宽，纵向按固定行带取上下边界
    local winX, winY = GUI:GetWindowPos()
    local winW, winH = GUI:GetWindowSize()
    local cellX = (type(winX) == 'number' and winX) or (type(originX) == 'number' and originX - PARTY_LIST_PAD_X) or 0
    local cellY = (type(winY) == 'number' and winY) or (type(originY) == 'number' and originY) or 0
    local cellW = (type(winW) == 'number' and winW > 8 and winW) or PARTY_LIST_W
    local cellH = (type(winH) == 'number' and winH > 8 and winH)
            or (#slots * PARTY_ROW_PITCH + PARTY_LIST_PAD_Y * 2)
    for index, label in ipairs(slots) do
        if type(originX) == 'number' and type(originY) == 'number' then
            GUI:SetCursorScreenPos(originX, originY + PARTY_LIST_PAD_Y
                    + (index - 1) * PARTY_ROW_PITCH + PARTY_ROW_OFFSET_Y)
        end
        local own = label == M.SelfPos
        local rowColor = roleColors[label] or dpsColor
        -- 行高亮全部自己画，不用图片（mark.png 的金色括号贴在行首行尾，行里一有内容就显脏，
        -- 而且它把职能字顶到 x=20，和自己以外那些行 x=8 不在一条线上）。
        -- 也不能交给 Selectable：它是在行内容之后提交的，hover 底色会盖在已画好的职能字和职业图标上，
        -- 只有提交在它之后的名字是亮的，于是看着"悬浮只有名字亮"。所以这里先算行矩形、在内容之前铺底色，
        -- 再把 Selectable 的三个 Header 色压成全透明，让它只当点击区（见下面 Selectable 处）。
        -- 行高亮与格子同大：左右贴到列表外框，上下贴到分隔线/外框，分隔线和外框随后会盖在最上层
        local cellTop = cellY + PARTY_LIST_PAD_Y + (index - 1) * PARTY_ROW_PITCH
        local cellBottom
        if index == #slots then
            cellBottom = cellY + cellH - PARTY_LIST_PAD_Y
        else
            cellBottom = cellY + PARTY_LIST_PAD_Y + index * PARTY_ROW_PITCH
        end
        local hovered = cellW > 8 and GUI:IsMouseHoveringRect(cellX, cellTop, cellX + cellW, cellBottom, true) or false
        if own or hovered then
            if own then
                -- 自己那一行：职能色淡染 + 左侧 3px 竖条，悬浮时再提亮一档
                GUI:AddRectFilled(cellX, cellTop, cellX + cellW, cellBottom,
                        GUI:GetColorU32(rowColor[1], rowColor[2], rowColor[3], hovered and 0.24 or 0.16), 0)
                GUI:AddRect(cellX, cellTop, cellX + cellW, cellBottom,
                        GUI:GetColorU32(rowColor[1], rowColor[2], rowColor[3], 0.35), 0)
                GUI:AddRectFilled(cellX + 1, cellTop, cellX + 3, cellBottom,
                        GUI:GetColorU32(rowColor[1], rowColor[2], rowColor[3], 0.85), 0)
            else
                -- 其它行悬浮：中性冷色薄底，不去抢职能色；白底主题下取深色版（见调色板 rowHover）
                local hc = (theme and theme.rowHover) or { 0.72, 0.76, 0.88, 0.10 }
                local hb = (theme and theme.rowHoverBorder) or { 0.72, 0.76, 0.88, 0.14 }
                GUI:AddRectFilled(cellX, cellTop, cellX + cellW, cellBottom,
                        GUI:GetColorU32(hc[1], hc[2], hc[3], hc[4] or 0.10), 0)
                GUI:AddRect(cellX, cellTop, cellX + cellW, cellBottom,
                        GUI:GetColorU32(hb[1], hb[2], hb[3], hb[4] or 0.14), 0)
            end
        end
        -- 职能列画 PNG（不再用放大字体，避免糊）：按列宽水平居中，垂直与 25px 职业图标同心
        local sx0, sy0 = GUI:GetCursorScreenPos()
        local roleColW = multi and 39 or 52
        -- 1.3 倍显示：原 34x22 → 44x29；高度变了但墨迹中心仍和 35px 行带中心/职业图标对齐
        local roleImgW, roleImgH = 44, 29
        local roleLeft = (type(cellX) == 'number' and cellX) or (type(sx0) == 'number' and sx0 - PARTY_LIST_PAD_X) or 0
        if type(sy0) == 'number' then
            local imgX = math.floor(roleLeft + (roleColW - roleImgW) * 0.5)
            GUI:SetCursorScreenPos(imgX, sy0)
            GUI:AddImage(roleImage(label), imgX, sy0 + 1, imgX + roleImgW, sy0 + 1 + roleImgH)
            GUI:Dummy(roleImgW, roleImgH)
        end
        sameLine(multi and 46 or 70)
        local member, text = M.Party[label]
        if member and member.job and member.name then
            jobIcon(jobImage(member.job))
            if multi then multiMember(M, label, member, styleTheme) end
            sameLine(0, 25)
            text = member.name
            if own and M.IsVideo() then text = M.GetJobFullNameById(member.job) or tostring(member.job) end
        else
            jobIcon(jobImage(roleIcons[label] or 'DPSRole'))
            sameLine(0, 25)
            text = '未知玩家' .. index
        end
        -- 名字不交给 Selectable 画：它的 label 贴着行顶，和旁边 25px 的图标不在同一重心上。
        -- 这里让 Selectable 只当点击区，名字按行高自己算垂直居中位置。
        local nameX, rowY = GUI:GetCursorPosX(), GUI:GetCursorPosY()
        local rowW, rowSX, rowSY = GUI:GetContentRegionAvailWidth(), GUI:GetCursorScreenPos()
        -- 三个 Header 色压成全透明：行底色上面已经画过了，这里只留点击/拖拽命中，不再二次上色
        GUI:PushStyleColor(GUI.Col_Header, 0, 0, 0, 0)
        GUI:PushStyleColor(GUI.Col_HeaderHovered, 0, 0, 0, 0)
        GUI:PushStyleColor(GUI.Col_HeaderActive, 0, 0, 0, 0)
        GUI:Selectable('##' .. label, state.selected == label, GUI.SelectableFlags_DontClosePopups, rowW, ROW_H)
        GUI:PopStyleColor(3)
        -- 拖动命中按行矩形自己算：label 是隐藏的（'##'），ImGui 的 IsItemHovered 对这种项不可靠
        if partyCount > 0 and down
            and GUI:IsMouseHoveringRect(rowSX, rowSY, rowSX + rowW, rowSY + ROW_H, true) then
            movePartySlot(M, label)
        end
        local nextX, nextY = GUI:GetCursorPosX(), GUI:GetCursorPosY()
        -- 水平居中按像素算：以前靠拼空格近似，空格宽度和实际字距对不上，名字会整体偏左。
        -- 指导模式按「小队成员」列中心（外框左边 + (158+309)/2）居中，不再按剩余宽度居中，
        -- 否则会被前面色块后的 SameLine 间距带偏、和表头对不上。
        local textW = GUI:CalcTextSize(text)
        local textX = nameX + math.max(0, math.floor((rowW - textW) * 0.5))
        if multi and type(cellX) == 'number' and type(rowSX) == 'number' then
            textX = nameX + (cellX + (158 + 309) * 0.5 - textW * 0.5 - rowSX)
        end
        GUI:SetCursorPos(textX, rowY + NAME_DY)
        GUI:Text(text)
        GUI:SetCursorPos(nextX, nextY)
    end
end

-- 和右侧 22px 按钮同一行时，TextColored 会把字贴在行顶，墨迹几乎与按钮框顶齐平（22px 框装 15px 墨迹，留白 1:6），
-- 所以文字改用屏幕坐标画：实测 AddText 的 y 锚点比行首 sy 低 2px，取 sy+5 让墨迹落进按钮框内 3:4 的位置。
-- Dummy 只负责撑住原来的行高，不动按钮位置。
local function textBesideButton(r, g, b, text)
    local tool = MuAiGuide and MuAiGuide.UITool
    if tool and tool.TextRGB then r, g, b = tool.TextRGB(r, g, b) end
    local sx, sy = GUI:GetCursorScreenPos()
    GUI:AddText(sx, sy + 5, GUI:GetColorU32(r, g, b, 1), text)
    GUI:Dummy(1, 24)
end

-- 双箭头图标：用两条折线画 << / >>，替代原来直接拼在按钮文字里的 ">>" 字符（字符太丑且不能随展开状态翻转）
local function addDoubleChevron(xLeft, cy, expanded, color)
    local w, h, stride, th = 4, 4.5, 4, 1.6
    for i = 0, 1 do
        local x0 = xLeft + i * stride
        local xTip = expanded and x0 or (x0 + w)
        local xBack = expanded and (x0 + w) or x0
        GUI:AddLine(xBack, cy - h, xTip, cy, color, th)
        GUI:AddLine(xTip, cy, xBack, cy + h, color, th)
    end
end

-- 带展开/收起双箭头的按钮：label 隐藏交给宿主只画按钮底，文字和图标自己按居中排（兼容禁用 Alpha）
-- textW 是文字实际墨迹宽（宿主 CalcTextSize 对中文偏大，所以这里由调用方给实测值）
local function chevronButton(id, label, width, height, expanded, textW)
    local sx, sy = GUI:GetCursorScreenPos()
    GUI:Button('##' .. id, width, height)
    local clickedNow = GUI:IsItemClicked(0)
    if type(sx) == 'number' and type(sy) == 'number' then
        local theme = MuAiGuide and MuAiGuide.UITool and MuAiGuide.UITool.Theme
        local tc = (theme and theme.text) or { 0.92, 0.92, 0.94, 1 }
        local color = GUI:GetColorU32(tc[1], tc[2], tc[3], 1)
        local iconW, gap = 8, 4
        local startX = sx + math.floor((width - (textW + gap + iconW)) * 0.5 + 0.5)
        GUI:AddText(startX, sy + math.floor((height - 15) * 0.5) + 1, color, label)
        addDoubleChevron(startX + textW + gap, sy + height * 0.5, expanded, color)
    end
    return clickedNow
end
-- opts.hideDefaultOrder：作为独立窗口呼出时不显示「默认顺序设置」按钮（那是主界面第三栏的开关）
local drawJobTab = function(M, opts)
    local count, state = M.GetPartyCnt(), M.MainUI
    M.Party = M.Party or {}
    if count == 0 then
        for _, label in ipairs(slots8) do M.Party[label] = nil end
    end
    -- 默认顺序设置按钮跟「当前职能/当前没有加入队伍」同一行，贴内容右缘（185+135=320）
    local function defaultOrderButton(dy)
        if opts and opts.hideDefaultOrder then return end
        sameLine(185, 0)
        if dy and dy ~= 0 then
            local bx, by = GUI:GetCursorScreenPos()
            if type(bx) == 'number' and type(by) == 'number' then
                GUI:SetCursorScreenPos(bx, by + dy)
            end
        end
        if chevronButton('DefaultOrderBtn', '默认顺序设置', 135, 25, M.DefaultJobsUI.open, 88) then
            M.DefaultJobsUI.open = not M.DefaultJobsUI.open
        end
    end
    if M.SelfPos then
        -- 当前职能：去掉前面的圆点，自己画「当前职能:」+ 高清职能图（72x48，素材 1:1），
        -- 标签与图片同高居中、间距只留 4px；按钮挂到这一行的右上角，画完把下一行压到图底之下
        local rowX, rowTop = GUI:GetCursorScreenPos()
        local label = M.SelfPos
        local imgW, imgH = 72, 48
        local labelText = '当前职能:'
        local labelShiftX = 8   -- 整行左缘太贴窗边，和下方复选框/表格左缘对齐
        -- 「当前职能:」实际墨迹宽约 62px（含冒号）；72x48 素材左右各有约 19px 透明留白（图里的“白边”）。
        -- 用透明留白盖住文字尾部太狠会贴脸（上一版冒号和 D4 几乎叠上），墨迹间保留约 10px 视觉间距。
        local labelInkW, imgPadL, inkGap = 58, 19, 14
        if type(rowX) == 'number' and type(rowTop) == 'number' then
            local labelX = rowX + labelShiftX
            local imgX = labelX + labelInkW - imgPadL + inkGap
            local textY = rowTop + math.floor((imgH - 15) * 0.5) + 2
            local theme = M.UITool and M.UITool.Theme
            local tc = (theme and theme.text) or { 0.92, 0.94, 0.97, 1 }
            GUI:AddText(labelX, textY, GUI:GetColorU32(tc[1], tc[2], tc[3], 1), labelText)
            GUI:AddImage(roleImage(label), imgX, rowTop, imgX + imgW, rowTop + imgH)
            if M.Develop.JobView then
                GUI:AddText(imgX + imgW + 6, textY, GUI:GetColorU32(1, 0, 0, 1), '[DEBUG]')
            end
            GUI:Dummy((imgX - rowX) + imgW, imgH)
        end
        -- 按钮顶到右上角（顶边和图片顶边齐平、右缘贴内容右缘）
        defaultOrderButton()
        local ax, ay = GUI:GetCursorScreenPos()
        if type(ax) == 'number' and type(ay) == 'number' and type(rowTop) == 'number' then
            local rowBottom = rowTop + imgH + 4
            if ay < rowBottom then GUI:SetCursorScreenPos(ax, rowBottom) end
        end
        drawMultiSelect(M)
    else
        GUI:AlignFirstTextHeightToWidgets()
        textBesideButton(1, 0, 0, '  当前没有加入队伍')
        defaultOrderButton()
    end
    GUI:Dummy(1, 1); GUI:Separator(); GUI:Dummy(1, 1)
    drawPartyHeader(M)
    indent()
    local down = GUI:IsMouseDown(0) and not GUI:IsMouseReleased(0)
    if not down then state.mousePosition, state.selected = nil, nil end
    local tools = M.UITool
    -- 拖动途中有固定行间距，逐行命中断在空隙里会永远换不了位；所以“还在拖”按整个列表判。
    local slots = count == 4 and slots4 or slots8
    local listH = #slots * PARTY_ROW_PITCH + PARTY_LIST_PAD_Y * 2
    local listSX, listSY = GUI:GetCursorScreenPos()
    local listX, listY, listW, listHgt = listSX, listSY, PARTY_LIST_W, listH
    tools.WithWidth(303, function()
        -- 自己开子窗口而不用 ListBoxHeader：后者自带滚动且内边距不受控，
        -- 这里关掉滚动条和滚轮滚动，列表高度按行数算到刚好放得下，内容不会溢出。
        GUI:PushStyleVar(GUI.StyleVar_WindowPadding, PARTY_LIST_PAD_X, 0)
        local bg = (tools.Theme and tools.Theme.frameBg) or { 0.12, 0.13, 0.16, 1 }
        local pushedBg = false
        if GUI.Col_ChildWindowBg ~= nil then
            GUI:PushStyleColor(GUI.Col_ChildWindowBg, bg[1], bg[2], bg[3], bg[4] or 1)
            pushedBg = true
        end
        GUI:BeginChild('##Jobs', PARTY_LIST_W, listH, false,
                (GUI.WindowFlags_NoScrollbar or 0) + (GUI.WindowFlags_NoScrollWithMouse or 0))
        -- 子窗口在旧版宿主里可能右缩 4px，实际外框以当前子窗口位置为准，边框和命中区不会偏
        local cx, cy = GUI:GetWindowPos()
        local cw, ch = GUI:GetWindowSize()
        if type(cx) == 'number' and type(cy) == 'number' then
            listX, listY = cx, cy
            if type(cw) == 'number' and cw > 0 then listW = cw end
            if type(ch) == 'number' and ch > 0 then listHgt = ch end
        end
        drawPartyRows(M, slots, count, down)
        GUI:EndChild()
        if pushedBg then GUI:PopStyleColor(1) end
        GUI:PopStyleVar(1)
    end)
    -- 小队列表外框与行间分隔线：直角方形描边，颜色跟当前主题的分割线一致；行线按固定行带等距画
    if type(listX) == 'number' and type(listY) == 'number' then
        local sep = (tools.Theme and tools.Theme.separator) or { 0.30, 0.33, 0.42, 1 }
        local col = GUI:GetColorU32(sep[1], sep[2], sep[3], sep[4] or 1)
        for index = 1, #slots - 1 do
            local y = math.floor(listY + PARTY_LIST_PAD_Y + index * PARTY_ROW_PITCH)
            GUI:AddLine(math.floor(listX), y, math.floor(listX + listW), y, col, 1)
        end
        GUI:AddRect(listX, listY, listX + listW, listY + listHgt, col, 0)
    end
    if state.mousePosition and not GUI:IsMouseHoveringRect(listX, listY, listX + listW, listY + listHgt, true) then
        state.mousePosition = nil
    end
    if M.SelfPos then
        indent()
        GUI:AlignFirstTextHeightToWidgets()
        -- 提示文本用低饱和度的柔和绿：原来的纯绿(0,1,0)太扎眼
        textBesideButton(0.46, 0.66, 0.51, '提示: 拖动角色名修改职能')
    end
    indent()
    if clicked('重新加载小队列表', 310, 30) then M.LoadParty(true) end
end

local popupModeLabels = {'小队列表', '完整界面'}
local function drawBindKeys(M)
    local config, main, tools = M.Config, M.Config.Main, M.UITool
    local popupMode = main.RosterPopupMode == 2 and 2 or 1
    -- 弹出方式：决定直接弹出（进本）和快捷键打开的是小窗口还是完整主界面
    indent()
    GUI:AlignFirstTextHeightToWidgets()
    GUI:Text('弹出方式:  ')
    GUI:NextColumn()
    local modeIndex, modeChanged = tools.Combo('##RosterPopupMode', popupMode, popupModeLabels, 140, #popupModeLabels)
    if modeChanged then main.RosterPopupMode = modeIndex end
    tools.Tooltip('弹出时显示的内容:\n小队列表 = 只弹小队列表小窗口\n完整界面 = 打开完整主界面并切到小队列表页')
    GUI:NextColumn()
    indent()
    GUI:AlignFirstTextHeightToWidgets()
    GUI:Text((main.RosterPopupMode == 2 and '完整界面快捷键:  ' or '小队列表快捷键:  '))
    GUI:NextColumn()
    local index, changed = tools.Combo('##KEYBNIN1', main.KeyBindFirst - 15, config.Key1, 60, #config.Key1)
    if changed then main.KeyBindFirst = index + 15 end
    sameLine(); GUI:Text('+'); sameLine()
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
    -- 画图模式改下拉：选单一模式才出「画图类型」下拉，选混合模式才出 4 个勾选框
    GUI:AlignFirstTextHeightToWidgets(); GUI:Text(' 画图模式:  ')
    GUI:NextColumn()
    local modeIndex, modeChanged = tools.Combo('##DrawerMixMode', main.DrawerMix and 2 or 1,
            drawerModeLabels, nil, #drawerModeLabels)
    if modeChanged then main.DrawerMix = (modeIndex == 2) end
    tools.Tooltip('单一模式: 只用一种画图类型\n混合模式: 多个画图类型叠加, 部分效果优先级过高可能混合无效')
    -- 这一行只占「文本 + 下拉」两格：换列一次就回到第一列的新行。
    -- 多补一对 NextColumn 会把下面的行整体顶到第二列去（标签跑右边、下拉掉到左边）
    GUI:NextColumn()
    local mix = main.DrawerMix == true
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
        -- 从混合切回单一：DrawerType 里可能叠着好几个标志位，先归到一个合法单值，下拉才有选中项
        if modeChanged and not isSingleRenderType(main.DrawerType) then main.DrawerType = renderFlags[4][1] end
        local selected = 1
        for i, row in ipairs(renderFlags) do
            if main.DrawerType == row[1] then selected = i; break end
        end
        -- 和上面「画图模式」用同一个 indent()：老式 Columns 换列后缩进会丢，
        -- 直接 SameLine 会让这一行比上面那行左出十几像素，两行标签的左缘就对不上
        indent()
        GUI:AlignFirstTextHeightToWidgets(); GUI:Text(' 画图类型:  '); GUI:NextColumn()
        local choice, edited = tools.Combo('##DrawerType', selected, renderLabels, nil, #renderLabels)
        if edited and renderFlags[choice] then main.DrawerType = renderFlags[choice][1] end
        tools.Tooltip(renderTooltip)
    end
    -- 预览单独占一行放最后：老式 Columns 不认 Indent，插在小节中间会跟上下行错开，
    -- 放第一列正好和上面那排勾选框的方框左缘对齐。
    -- 混合模式那支是 4 个勾选框（偶数次换列后停回第一列），单选那支停在第二列，
    -- 这里按分支补一次换列，两种情况才都落在下一行的第一列
    if mix then GUI:NextColumn() end
    GUI:NextColumn()
    -- 按钮跟上面几行的标签统一用 indent()，左缘才对得齐（不垫的话会顶到列的最左边）
    indent()
    if clicked('画图预览', 140, 20) then M.DrawConePreView() end
    tools.Tooltip('从你当前位置, 按当前朝向画一个 90 度扇形, 画 5 秒.\n用来确认"画图模式"里的实际效果')
    GUI:NextColumn()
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
        GUI:AlignFirstTextHeightToWidgets(); GUI:Text('大小:'); sameLine()
        main.TargetPosSize = tools.WithWidth(85, GUI.SliderFloat, GUI, '##TargetPointSize', main.TargetPosSize, 1, 30)
    end
    GUI:NextColumn()
    indent()
    checkbox(main, 'LogEnable', '输出调试日志##LogEnable', '战斗日志写入MuAiCore\\Log; 关键诊断始终写入Log\\Diagnostics, 并脱敏队员名称')
    GUI:NextColumn()
    checkbox(main, 'ShowBotState', '显示BOT状态##ShowBotState', 'BOT状态切换时, 在默语终显示当前状态')
    if ArgusDrawsPlus and type(ArgusDrawsPlus.getEnabled) == 'function' and ArgusDrawsPlus.getEnabled() then
        drawerSettings(M, main, tools)
    end
end

local function editCurrentMap(M, mapId, add)
    if type(mapId) ~= 'number' or mapId <= 0 then
        M.ShowMsgUI(3, {'当前地图尚未就绪.'})
        return
    end
    local mapLabel = tostring(mapId)
    local prompt = add and ('是确认将当前地图ID[' .. mapLabel .. ']添加到黑名单')
        or ('是确认将当前地图ID[' .. mapLabel .. ']从黑名单移除?')
    M.ShowMsgUI(1, {prompt}, function()
        local list = M.Config.Main.DrawBlackList
        if add then
            if table.contains(list, mapId) then
                M.ShowMsgUI(3, {'当前地图ID' .. mapLabel .. '已经在黑名单中, 无法重复添加!'})
            else
                list[#list + 1] = mapId
                M.ShowMsgUI(3, {'添加成功!'})
            end
            return
        end
        for i = #list, 1, -1 do
            if list[i] == mapId then
                table.remove(list, i)
                M.ShowMsgUI(3, {'移除成功!'})
                return
            end
        end
        M.ShowMsgUI(3, {'当前地图ID' .. mapLabel .. '不在黑名单中, 无法移除!'})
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
    sameLine(0, 5)
    if clicked('快速移除', 100, 25) and enabled then
        local player = playerSnapshot()
        editCurrentMap(M, player and player.localmapid, false)
    end
    tools.Tooltip('将当前地图ID从黑名单移除')
    sameLine(0, 5)
    if chevronButton('BlacklistMapBtn', '地图设置', 100, 25,
            M.DrawBlackListUI and M.DrawBlackListUI.open, 58) and enabled then
        if M.DrawBlackListUI then
            -- 黑名单管理并进了主窗口右侧第三栏，按钮改成开合：再点一次收起
            M.DrawBlackListUI.open = not M.DrawBlackListUI.open
        else
            M.ShowMsgUI(3, {'黑名单界面没有加载成功, 请重载 MuAiCore 后再试.'})
        end
    end
    tools.Tooltip('按副本名或类型挑选, 在主窗口右侧展开')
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

-- 常规设置最上方：主题下拉。选中即切换整窗配色（含第三栏），并写回配置
local function drawThemeSetting(M)
    local tools, main = M.UITool, M.Config.Main
    local themes = tools.Themes
    local labels = {}
    for i = 1, #themes do labels[i] = themes[i].name end
    GUI:Dummy(6, 0)
    GUI:SameLine()
    GUI:AlignFirstTextHeightToWidgets()
    GUI:Text('主题颜色:  ')
    GUI:NextColumn()
    local selected, changed = tools.Combo('##ThemeSelect', tools.ThemeIndex(main.Theme), labels, 140, #labels)
    if changed and themes[selected] then tools.SetTheme(themes[selected].key) end
    tools.Tooltip('切换界面配色主题, 立即生效')
    GUI:NextColumn()
end

local drawBaseSettingTab = function(M)
    M.UITool.WithColumns(2, 'ThemeSetting', false, drawThemeSetting, M)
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
        M.ShowMsgUI(1, {'恢复默认操作不可逆, 确定吗?'}, M.LoadDefWithOutRaidSetting)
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
-- 一格的宽度（按当前字体实测）。内嵌整块正文要用 GUI:Indent 才能让每一行都对齐；
-- bodyIndent 是 Dummy+SameLine，只影响紧随的那一条，套在多行内容前面会让标题和正文错位。
local function bodyShiftWidth()
    if not bodyShift then
        local width = GUI:CalcTextSize('A')
        bodyShift = math.floor((tonumber(width) or 8) + 0.5)
    end
    return bodyShift
end

local function bodyIndent()
    indent(bodyShiftWidth())
end

-- 只有真有对应时间轴的副本才写这几行（绝妖星没有，就不写）；
-- M11S/M12S 用的是全局轴，属于特例，用黄字和普通时间轴区分开；
-- 一个副本有多条轴时用括号里的名字区分是给哪个功能继承的。
-- 缩进都在这里做完，免得上层多套一层 indent 让这一行和下面正文错位；提示后面不再补空行，紧跟正文。
-- noIndent 用于外层已经用 GUI:Indent 整块缩进过的场合，避免再叠一次。
local function timelineHint(key, noIndent)
    local hints = timelineHints[key]
    if not hints then return end
    for _, hint in ipairs(hints) do
        if not noIndent then bodyIndent() end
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
end

-- 绝境战支持情况提示行：指路/画图两项。宿主字体里没有 √/× 字形，改成用折线自己画绿色对勾 / 红色叉
local function supportMark(ok, r, g, b)
    local color = GUI:GetColorU32(r, g, b, 1)
    local sx, sy = GUI:GetCursorScreenPos()
    if type(sx) == 'number' and type(sy) == 'number' then
        local cy = sy + 11
        if ok then
            GUI:AddLine(sx + 1, cy - 1, sx + 4.5, cy + 3, color, 1.8)
            GUI:AddLine(sx + 4.5, cy + 3, sx + 10, cy - 5, color, 1.8)
        else
            GUI:AddLine(sx + 1, cy - 4, sx + 9, cy + 4, color, 1.8)
            GUI:AddLine(sx + 9, cy - 4, sx + 1, cy + 4, color, 1.8)
        end
    end
    GUI:Dummy(11, 22)
end

local function ultimateSupportLine(drawOk)
    local theme = MuAiGuide and MuAiGuide.UITool and MuAiGuide.UITool.Theme
    local tc = (theme and theme.text) or { 0.92, 0.92, 0.94, 1 }
    -- 白底主题不走 TextRGB 压暗（会把红绿压到 0.26 明度，发黑），单独给一组更亮、仍有辨识度的红绿
    local light = theme and theme.light
    local okCol = light and { 0.12, 0.66, 0.30 } or { 0.36, 0.78, 0.48 }
    local noCol = light and { 0.88, 0.25, 0.25 } or { 0.95, 0.38, 0.38 }
    GUI:AlignFirstTextHeightToWidgets()
    GUI:TextColored(tc[1], tc[2], tc[3], 1, '支持情况: 指路')
    GUI:SameLine(0, 4)
    supportMark(true, okCol[1], okCol[2], okCol[3])
    GUI:SameLine(0, 14)
    GUI:TextColored(tc[1], tc[2], tc[3], 1, '画图')
    GUI:SameLine(0, 4)
    if drawOk then
        supportMark(true, okCol[1], okCol[2], okCol[3])
    else
        supportMark(false, noCol[1], noCol[2], noCol[3])
    end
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

local raidGroup, ultimateGroup, savageGroup, fruGroup, dmuGroup = {}, {}, {}, {}, {}
-- 副本设置页的层级台阶：一级 16px。
-- 注意：这个宿主的 GUI:Indent(w) 会忽略传入的宽度，只按 style.IndentSpacing 缩进一格，
-- 所以台阶宽度得靠 PushStyleVar(StyleVar_IndentSpacing) 定，层级靠 Indent() 嵌套累积。
local RAID_STEP = 16
local raids = {'FruConfigUI', 'FruMitigationUI', 'DancingMadUI', 'CatZDmuTankUI', 'DmuDpsUI'}

local function closeWindows(M, names, except)
    for _, name in ipairs(names) do
        if name ~= except and M[name] then M[name].open = false end
    end
end

local function toggleRaidWindow(M, name)
    M[name].open = not M[name].open
    closeWindows(M, raids, name)
end

-- 副本设置页的第三栏：光暗未来减伤 / 妖星减伤（坦克或 DPS 二选一）同一时刻只开一个
local mitigationPanes = {'FruMitigationUI', 'CatZDmuTankUI', 'DmuDpsUI'}
local function closeMitigationPanes(M, keep)
    for _, name in ipairs(mitigationPanes) do
        if name ~= keep and M[name] and M[name].open then M[name].open = false end
    end
end
local function toggleMitigationPane(M, name)
    local state = M[name]
    if not state then return end
    local target = not state.open
    closeMitigationPanes(M, name)
    state.open = target
end

-- 减伤设置入口按钮：贴正文内容右缘（panelRight - 110），并在“支持情况”这一行里上下居中
-- （按钮高 25、文字墨迹高约 15，按钮顶边比行顶再抬 5px 才和文字同心）
local function mitigationEntryButton(M, id, expanded)
    local btnW = 110
    local rightX = ((M.MainUI and M.MainUI.panelRight) or 330) - btnW
    sameLine(rightX, 0)
    local sx, sy = GUI:GetCursorScreenPos()
    if type(sx) == 'number' and type(sy) == 'number' then
        GUI:SetCursorScreenPos(sx, sy - 5)
    end
    return chevronButton(id, '减伤设置', btnW, 25, expanded, 58)
end

-- 每个绝境战一个子页签，页签名承担了原来 BulletText 的作用，正文里不再重复副本名
local ultimateSections = {
    {
        '亚历山大绝境战',
        'Alexander',
        function()
            ultimateSupportLine(true)
            GUI:Text('由String开发, 无设置, 仅支持野队一套')
        end,
    },
    {
        '幻想龙诗绝境战',
        'Dragonsong',
        function()
            ultimateSupportLine(true)
            GUI:Text('由String开发, 无设置, 仅支持野队一套')
        end,
    },
    {
        '欧米茄绝境检定战',
        'Omega',
        function()
            ultimateSupportLine(false)
            GUI:Text('无设置, 仅支持野队一套')
        end,
    },
    {
        '光暗未来绝境战',
        'Fru',
        function(M, job)
            ultimateSupportLine(true)
            -- 减伤设置改到右侧第三栏，入口按钮在支持情况这一行贴右缘并与文字上下居中
            local fruState = M.FruMitigationUI
            if mitigationEntryButton(M, 'FruMitPaneBtn', fruState and fruState.open) then
                toggleMitigationPane(M, 'FruMitigationUI')
            end
            -- 指路设置不再套父折叠节点「指路设置」，直接在绝境战正文里展开
            if M.MainUI then M.MainUI.bodyExtra = BODY_EXTRA_WIDE end
            local mods = M.UIMap or {}
            local mod = mods.FruConfigUI
            if mod and mod.drawContents then
                mod.drawContents(M, M.FruConfigUI)
            else
                GUI:Text('指路设置模块未加载')
            end
        end,
    },
    {
        '妖星乱舞绝境战',
        'Dmu',
        function(M, job)
            local config = M.Config
            -- 妖星乱舞的表格列多，338 的正文栏放不下：这一节展开期间整窗就加宽，收起自动收回
            if M.MainUI then M.MainUI.bodyExtra = BODY_EXTRA_WIDE end
            local enabled, changed = checkbox(config.DmuCfg, 'Enable', '开启相关功能##DmuEnable', '是否开启妖星乱舞绝境战相关功能')
            -- 妖星乱舞上面有打钩行，支持情况提示放到打钩行下面
            ultimateSupportLine(true)
            local child
            if job and M.IsTank(job) then
                child = 'CatZDmuTankUI'
            elseif job and M.IsDps(job) then
                child = 'DmuDpsUI'
            end
            -- 换职业后旧的减伤栏状态跟着清掉，避免第三栏挂着不匹配的减伤表
            for _, name in ipairs({'CatZDmuTankUI', 'DmuDpsUI'}) do
                if name ~= child and M[name] and M[name].open then M[name].open = false end
            end
            if child then
                local paneState = M[child]
                if mitigationEntryButton(M, 'DmuMitPaneBtn_' .. child, paneState and paneState.open) then
                    toggleMitigationPane(M, child)
                end
            end
            if enabled then
                -- 绘制指路不再套父折叠节点「绘制指路」，直接显示在妖星乱舞正文里
                local mods = M.UIMap or {}
                local mod = mods.DancingMadUI
                if M.DancingMadUI then M.DancingMadUI.open = false end
                if mod and mod.drawContents then
                    mod.drawContents(M, M.DancingMadUI)
                else
                    GUI:Text('绘制指路模块未加载')
                end
            end
            if changed then M.SaveConfig(config.DmuGuidePath, config.DmuGuideFile, 'DmuCfg') end
        end,
    },
}

local function drawUltimate(M, job)
    -- 减伤第三栏只在对应副本的绝境战页签展开时保留：
    -- 展开别的绝境战、折叠全部绝境战/切到零式或其他时，自动收起减伤栏
    local keep
    if ultimateGroup.open == 4 then
        keep = 'FruMitigationUI'
    elseif ultimateGroup.open == 5 then
        if job and M.IsTank(job) then
            keep = 'CatZDmuTankUI'
        elseif job and M.IsDps(job) then
            keep = 'DmuDpsUI'
        end
    end
    closeMitigationPanes(M, keep)
    for index, section in ipairs(ultimateSections) do
        -- 绝境战名：一级子节点
        GUI:Indent()
        local open = accordion(ultimateGroup, index, section[1])
        if open then
            -- 正文（时间轴提示 + 各绝境战设置）：在一级之上再进一级
            GUI:Indent()
            timelineHint(section[2], true)
            section[3](M, job)
            GUI:Unindent()
        end
        GUI:Unindent()
    end
end

local m11sNotes = {
    '   请注意: 绘图包含全部机制, 为防止花眼',
    '   建议使用时请注意关闭其他绘图, 并将地',
    '   图ID 1325 添加到屏蔽黑名单!',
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
    {'M12SP2is13', '本体3运1|3分组撞球(仅奶妈有用)'},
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
    GUI:Indent()
    local openM11S = accordion(savageGroup, 1, '阿卡狄亚零式-重量级3')
    if openM11S then
        GUI:Indent()
        timelineHint('M11S', true)
        if checkbox(main, 'M11SExDraw', '开启绘图') then notes(m11sNotes) end
        checkbox(main, 'M11SOrbitalOmenAllMelee', '星轨链远程职业也场中处理')
        for _, row in ipairs(m11sOptions) do
            GUI:AlignFirstTextHeightToWidgets(); GUI:Text(row[3]); sameLine(0, row[4])
            setChoice(tools, main, row[1], row[2], row[5], 65)
        end
        GUI:Unindent()
    end
    GUI:Unindent()

    GUI:Indent()
    local openM12S = accordion(savageGroup, 2, '阿卡狄亚零式-重量级4')
    if openM12S then
        GUI:Indent()
        timelineHint('M12S', true)
        local face = checkbox(main, 'M12SAutoFace1', '门神1运自动面向, 面向方式:')
        sameLine(0, 15)
        if face then setChoice(tools, main, 'M12SAutoFaceType', '##FaceType', m12sFaceOptions, 80) end
        for _, row in ipairs(m12sToggles) do checkbox(main, row[1], row[2]) end
        GUI:AlignFirstTextHeightToWidgets(); GUI:Text('本体4运打法: '); sameLine(0, 45)
        setChoice(tools, main, 'M12SP4Type', '##M12SP4Type', m12sMethodOptions, 80)
        checkbox(main, 'M12SP4UpTime', '近战优化')
        sameLine(); GUI:Dummy(6, 0); sameLine(0, 36)
        if checkbox(main, 'M12SP4SendMacro', '发宏') then
            GUI:TextColored(1, 0, 0, 1, '   注意: 宏的很快, 有被看出开了的风险!')
        end
        if checkbox(main, 'M12SExDraw', '追加绘图') then notes(m12sNotes) end
        GUI:Unindent()
    end
    GUI:Unindent()
end

local merchantToggles = {
    {'MerchantDraw', '开启绘图##Merchant'},
    {'MerchantGuide', '开启指路##Merchant', '  注意: 唯一解机制的指路无法关闭!'},
    {'MerchantAimTool', '老1强制移动目标箭头##Merchant'},
    {'MerchantLockFace', '老1强制移动自动面向##Merchant', '  需要严格站在指路位置圈内!'},
}

local function drawMerchant(main)
    GUI:Indent()
    local open = GUI:CollapsingHeader('异闻商客奇谭')
    if not open then
        GUI:Unindent()
        return
    end
    GUI:Indent()
    local enabled = checkbox(main, 'Merchant', '全局开关##Merchant')
    GUI:TextColored(0, 1, 0, 1, '  攻略: MMW全2, 如攻略不同建议关闭指路')
    GUI:Separator()
    if enabled then
        for index, row in ipairs(merchantToggles) do
            if checkbox(main, row[1], row[2]) then
                if index == 1 then
                    GUI:TextColored(1, 0, 1, 1, '  防止花眼请关闭其他绘图, 并将1317加入到')
                    GUI:TextColored(1, 0, 1, 1, '  黑名单, 并停用Anyone全局')
                    sameLine(); GUI:TextColored(1, 1, 0, 1, '[AMT]')
                    sameLine(); GUI:TextColored(1, 0, 1, 1, '开头全部')
                    GUI:TextColored(1, 0, 1, 1, '  ArgusDraws+用户请一定关闭加亮!')
                elseif row[3] then
                    GUI:TextColored(1, 0, 1, 1, row[3])
                end
            end
            if index < #merchantToggles then GUI:Separator() end
        end
    end
    GUI:Unindent()
    GUI:Unindent()
end

-- 中文自动换行：按实际字宽贪心断行，但收尾标点不许落到下一行行首。
-- 宿主自带的 TextWrapped 是逐字符硬断的，逗号句号常被顶到行首，读起来很别扭。
local WRAP_NO_START = {
    ['，'] = true, ['。'] = true, ['、'] = true, ['；'] = true, ['：'] = true,
    ['！'] = true, ['？'] = true, ['）'] = true, ['」'] = true, ['』'] = true,
    ['】'] = true, ['》'] = true, [','] = true, ['.'] = true, ['!'] = true,
    ['?'] = true, [')'] = true, ['%'] = true,
}
local wrapCache = {}

local function utf8Chars(text)
    local chars, i, n = {}, 1, #text
    while i <= n do
        local b = text:byte(i)
        local len = (b >= 240 and 4) or (b >= 224 and 3) or (b >= 192 and 2) or 1
        chars[#chars + 1] = text:sub(i, i + len - 1)
        i = i + len
    end
    return chars
end

local function wrapLines(text, maxW)
    local key = text .. '|' .. tostring(math.floor(maxW + 0.5))
    local cached = wrapCache[key]
    if cached then return cached end
    local chars = utf8Chars(text)
    local lines, i, n = {}, 1, #chars
    while i <= n do
        local j = i
        while j < n and GUI:CalcTextSize(table.concat(chars, '', i, j + 1)) <= maxW do
            j = j + 1
        end
        -- 断点后面紧跟收尾标点：把一个字顺延到下一行，标点就跟着它走，不在行首
        if j < n and WRAP_NO_START[chars[j + 1]] and j > i then j = j - 1 end
        lines[#lines + 1] = table.concat(chars, '', i, j)
        i = j + 1
    end
    wrapCache[key] = lines
    return lines
end

local function drawWrapText(text, maxW)
    local w = maxW or tonumber(GUI:GetContentRegionAvailWidth()) or BODY_W
    for _, line in ipairs(wrapLines(text, w)) do GUI:Text(line) end
end

local drawRaidSettingTab = function(M)
    flushAccordion(raidGroup)
    flushAccordion(ultimateGroup)
    flushAccordion(savageGroup)
    flushAccordion(fruGroup)
    flushAccordion(dmuGroup)
    -- 页首说明：保持原意每句一行，只把句子略微收短，避免自动换行把“下方/关闭”这类词从中间劈开
    GUI:Text('注意事项:')
    GUI:Text('1. 部分副本需继承时间轴/全局轴, 详见副本设置.')
    GUI:Text('2. 没有时间轴的属于插件实现, 不需要继承!')
    GUI:Text('3. 插件功能如需关闭, 请在下方对应副本中关闭.')
    GUI:Dummy(0, 4)
    -- 台阶宽度：宿主 GUI:Indent(w) 不吃宽度参数，这里把 IndentSpacing 定成 RAID_STEP，
    -- 之后所有 Indent() 一格就是 RAID_STEP，层级靠嵌套累加。
    -- 用 pcall 兜底：万一这个宿主不支持压 StyleVar，就退回默认台阶，层级依然是嵌套的。
    local stepped = false
    if GUI.StyleVar_IndentSpacing then
        stepped = pcall(GUI.PushStyleVar, GUI, GUI.StyleVar_IndentSpacing, RAID_STEP)
    end
    -- 没展开「绝境战」大节点（包括切去零式/其他）就关掉所有减伤第三栏
    if raidGroup.open ~= 1 then closeMitigationPanes(M) end
    if accordion(raidGroup, 1, '绝境战', timelineNote) then
        local player = playerSnapshot()
        drawUltimate(M, player and player.job)
    end
    if accordion(raidGroup, 2, '零式', timelineNote) then drawSavage(M) end
    if accordion(raidGroup, 3, '其他') then drawMerchant(M.Config.Main) end
    if stepped then pcall(GUI.PopStyleVar, GUI, 1) end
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
        M.InfoNoLog('移动速度修改为: ' .. value)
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
        M.InfoNoLog('地面坐骑速度修改为: ' .. value)
    end
end

local function restoreMount()
    if setSpeed(2, 9.0, gDevHackMountBackwardsSpeed, gDevHackMountStrafeSpeed, gDevHackMountWalkingSpeed) then
        gDevHackMountRunningSpeed = 9.0
    end
end

local hackRows = {
    {'SpeedHack', '##hackSpeed', '   移动速度作弊: ', '应用移动', '还原移动', applyWalking, restoreWalking},
    {'HackZoom', '##hackZoom', '   最大视距作弊: ', '应用视距', '还原视距', applyZoom, restoreZoom},
    {'MountSpeedHack', '##hackMountSpeed', '   地面坐骑速度: ', '应用坐骑', '还原坐骑', applyMount, restoreMount},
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
        GUI:Text(row[3]); sameLine()
        local text, changed = tools.WithWidth(35, GUI.InputText, GUI, row[2], tostring(main[key] or ''), GUI.InputTextFlags_CharsNoBlank)
        if changed then main[key] = numeric(text) end
        sameLine()
        if clicked(row[4], 75, 20) then
            local value = numeric(main[key])
            if value then row[6](M, value) end
        end
        sameLine()
        if GUI:Button(row[5], 75, 20) then row[7]() end
    end
    GUI:Separator(); GUI:Dummy(0, 2); GUI:BulletText('目标圈HACK辅助功能')
    indent(8)
    checkbox(main, 'AttackRangeHelper', '绘制原始攻击范围')
    sameLine(0, 25)
    local replace = GUI:Checkbox('接管攻击距离显示', main.AttackRangeReplace)
    if replace ~= main.AttackRangeReplace then
        local settings = MoogleTelegraphs and MoogleTelegraphs.Settings
        if replace and not settings then
            M.InfoNoLog('接管攻击距离显示需要先加载 MoogleTelegraphs.')
        else
            main.AttackRangeReplace = replace
            if settings then settings.DrawAttackRange = not replace end
            M.InfoNoLog(replace and '已接管攻击范围显示.' or '已取消接管攻击范围显示.')
        end
    end
    if main.AttackRangeHelper then
        indent(8)
        tools.ColorRow('范围外颜色', main.OutRangeColor)
        sameLine(0, 69)
        tools.ColorRow('范围内颜色', main.InRangeColor)
        GUI:AlignFirstTextHeightToWidgets(); GUI:Text('  边缘线宽度 '); sameLine()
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
            M.InfoNoLog('退出视角调试, 视角还原到: ' .. (M.SelfPos or '等待玩家'))
        end
        return
    end
    local index = M.IndexOf(M.JobPosName, dev.ViewedJob)
    local choice, changed = M.UITool.Combo('作为第一视角', index, M.JobPosName, 40, #M.JobPosName)
    if changed then dev.ViewedJob = M.JobPosName[choice] end
    sameLine(0, 50)
    if clicked('开始', 120, 20) then
        if not M.SelfPos then
            M.ShowMsgUI(3, {'当前没有加入小队!'})
        elseif not table.contains(M.JobPosName, dev.ViewedJob) then
            M.ShowMsgUI(3, {'填写有误!请重新填写'})
        else
            dev.JobView = true
            M.GetSelfPos()
            M.InfoNoLog('进入视角调试模式, 当前视角: ' .. (M.SelfPos or '等待玩家'))
        end
    end
end

local function drawDeveloperEvents(M)
    local dev, tools = M.Develop, M.UITool
    indent()
    checkbox(dev, 'ShowTetherInfo', '显示所有实体连线信息')
    GUI:Dummy(6, 5); GUI:BulletText('Events')
    indent(); GUI:AlignFirstTextHeightToWidgets(); GUI:Text('公共显示时间(s) '); sameLine()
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
                GUI:AlignFirstTextHeightToWidgets(); GUI:Text(row[3]); sameLine()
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
    GUI:TextColored(1, 0, 0, 1, '※本页内容为开发工具, 请勿乱动!')
    GUI:Separator(); GUI:Dummy(0, 0)
    developerView(M)
    GUI:Separator(); GUI:Dummy(0, 0); GUI:BulletText('调试')
    indent()
    if clicked('刷新UI', 120, 20) then M.LoadUI(true) end
    sameLine(205, 0)
    checkbox(M.Develop, 'UIRefresh', '持续刷新')
    GUI:Dummy(6, 0); indent()
    if clicked('重载副本脚本', 120, 20) then M.LoadRaidScripts(true) end
    sameLine(205, 0)
    if clicked('重载MuAiGuide', 120, 20) then
        if type(M.RequestReloadGuide) == 'function' then
            M.RequestReloadGuide()
        else
            M.ShowMsgUI(3, {'当前根入口版本较旧, 请使用 Minion 的 Reload 完成重载.'})
        end
    end
    GUI:Dummy(6, 0); indent()
    if clicked('显示日志弹窗', 120, 20) and M.LogInfo and next(M.LogInfo) then M.ShowMsgUI(2, M.LogInfo) end
    GUI:Separator(); GUI:Dummy(0, 0)
    GUI:BulletText('开发工具')
    drawDeveloperEvents(M)
end

local supportImages = {{'wechatPay', 'WeChatPay.png'}, {'alipay', 'AliPay.png'}}
local supportWindows = {'QRCodeUI'}
-- 黑名单管理挂在基本页，切走别的页签就一起收起，免得留在屏幕上盖住别的内容
local blacklistWindows = {'DrawBlackListUI'}
local drawSupportTab = function(M)
    -- 两张打赏图贴左边起排铺满内容框：160 + 6 间距 + 160 = 326，左右都不留白
    -- （原来第二张用绝对 x=185 排，中间空出 25px；也不要再额外缩进，左边会空一截）
    for index, row in ipairs(supportImages) do
        if index > 1 then sameLine(0, 6) end
        GUI:ImageButton(row[1], imagePath(row[2]), 160, 160)
        if GUI:IsItemClicked(0) then
            -- 二维码并进第三栏：点同一个图再点一次收起那栏，点另一张就换成那张
            if M.QRCodeUI.open and M.QRCodeUI.type == index then
                M.QRCodeUI.open = false
            else
                M.ShowQRCodeUI(index)
            end
        end
    end
    -- 名单并进本页：鸣谢名单、赞助者名单各一个可折叠小节，就排在两张打赏图下面
    local sponsor = M.UIMap and M.UIMap.SponsorUI
    if sponsor and sponsor.drawInline then sponsor.drawInline(M) end
end
local function closeLinkHandle(M, linkName, handle, err)
    if handle then
        local closed
        closed, err = handle:close()
        if closed then return end
    end
    M.LogError('UI', '打开网页失败', { link = linkName, error = err })
end

-- 三个外链入口原来是公共区里的三行字+按钮，新版外观收进左侧导航底部
local function openFeedbackGroup(M)
    closeLinkHandle(M, 'QQ群', io.popen('start "" "https://qm.qq.com/q/BGzv02jsiI"'))
    M.InfoNoLog('加群答案为: MuAiCore(注意大小写)<se.1>')
end

local function openHomepage(M)
    closeLinkHandle(M, 'GitHub 主页', io.popen('start "" "https://github.com/SuzukazeYuYa/MuAiCore"'))
end

local function openUpdateLog(M)
    -- MUAI_INSTALLER_V4_LOG_LINK: io.popen('start ' .. M.GetUpdateLogUrl())
    closeLinkHandle(M, '更新日志', io.popen('start "" "' .. M.GetUpdateLogUrl() .. '"'))
end

-- 公共区在六个页签底部重复出现，样式上刻意和页面设置项拉开距离：
-- 一条双分隔线切出独立的底部条，正文压成灰字，动作用的按钮收小一号。
-- 这样切页签时它读起来是窗口的公共信息，而不是本页自己的设置项。
local COMMON_TEXT = HINT_TEXT
local COMMON_BTN_W, COMMON_BTN_H = 120, 18

-- 底部公共区的缩进：标题「版本信息」与左栏「查看日志」文字左对齐，下面的数据行再缩进 1 个汉字
local function footerIndent(M, sub)
    local ui = M and M.MainUI
    local px = sub and ui and ui.footerSubIndent or ui and ui.footerIndent
    if type(px) == 'number' and px > 0 then
        GUI:Dummy(px, 0)
        GUI:SameLine(0, 0)
    end
    GUI:AlignFirstTextHeightToWidgets()
end

local function commonLine(M, text, sub)
    footerIndent(M, sub)
    GUI:TextColored(COMMON_TEXT[1], COMMON_TEXT[2], COMMON_TEXT[3], 1, text)
end

---@param M MuAiGuide
local drawCommon = function(M)
    GUI:Separator()
    -- 版本信息行上方只留 1px：正文与底部公共区贴紧一点，避免中间空出一大条
    GUI:SetCursorPosY(GUI:GetCursorPosY() + 1)
    footerIndent(M)
    GUI:TextColored(COMMON_TEXT[1], COMMON_TEXT[2], COMMON_TEXT[3], 1, '版本信息')
    -- MUAI_UPDATE_CHANNELS_STATUS_BEGIN
    if type(M.DrawUpdateBranchStatus) == 'function' then
        M.DrawUpdateBranchStatus()
        return
    end
    -- MUAI_UPDATE_CHANNELS_STATUS_END
    if M.LatestVer == nil then
        if M.VersionState == 'checking' then
            commonLine(M, '正在检查在线版本, 请稍候...', true)
            commonLine(M, '失败会自动重试两次.', true)
        else
            footerIndent(M, true)
            GUI:TextColored(1, 1, 0, 1, '获取在线版本信息失败!请检查网络状态, ')
            footerIndent(M, true)
            GUI:TextColored(1, 1, 0, 1, '或点击上方链接查看版本状态!')
        end
        footerIndent(M, true)
        GUI:TextColored(COMMON_TEXT[1], COMMON_TEXT[2], COMMON_TEXT[3], 1, 'ver.' .. M.VERSION)
        sameLine(footerRight - 120, 0)
        if clicked('尝试检查版本', 120, COMMON_BTN_H) then
            M.CheckVersion()
        end
    else
        if M.LatestVer > M.VERSION then
            footerIndent(M, true)
            GUI:TextColored(0, 1, 0, 1, '有新的版本: ver.' .. M.LatestVer .. '   当前版本: ver.' .. M.VERSION)
            footerIndent(M, true)
            GUI:TextColored(1, 1, 0, 1, '提示: 如无法正常更新, 请点击上方链接手动覆盖!')
            -- 更新按钮单独一行右对齐，跟公共区其它按钮同一条右边缘
            GUI:Dummy(0, 0)
            sameLine(footerRight - 200, 0)
            if clicked('点击此处进行更新', 200, COMMON_BTN_H) then
                if M.LogInfo ~= nil then
                    M.ShowMsgUI(2, M.LogInfo)
                else
                    M.ForceUpdate()
                end
            end
        else
            footerIndent(M, true)
            -- 单独给低饱和柔和绿：纯绿(0,1,0)在白底主题的全局提亮后太亮太扎眼
            GUI:TextColored(0.46, 0.78, 0.56, 1, '当前已是最新版本: ver.' .. M.VERSION .. '   ')
            sameLine(footerRight - 100, 0)
            if clicked('检查更新', 100, COMMON_BTN_H) then
                M.CheckVersion()
            end
        end
    end
end

-- 带图标的按钮：Button 的 label 走 '##' 当纯点击区，图标和文字按屏幕坐标自己画。
-- 这样图标才能和文字一样在按钮里垂直居中（宿主按钮的文字是固定居中的，没法在里面塞图）。
local function iconButton(id, text, iconName, width, height, iconSize, iconPad, r, g, b, darkIcon, border)
    local sx, sy = GUI:GetCursorScreenPos()
    GUI:Button('##' .. id, width, height)
    local clickedNow = GUI:IsItemClicked(0)
    if type(sx) == 'number' and type(sy) == 'number' then
        -- 按钮描边：圆角跟 FrameRounding(6) 对齐，1px 线贴在按钮矩形外沿
        if border then
            GUI:AddRect(sx, sy, sx + width, sy + height,
                    GUI:GetColorU32(border[1], border[2], border[3], border[4] or 1), 6)
        end
        local iconX = sx + iconPad
        local iconY = sy + math.floor((height - iconSize) * 0.5)
        GUI:AddImage(navIconFile(iconName, darkIcon), iconX, iconY, iconX + iconSize, iconY + iconSize)
        -- 15 是这套字体的墨迹高；AddText 的锚点比墨迹顶略高，+1 之后才真正落在框内居中
        GUI:AddText(iconX + iconSize + ICON_TEXT_GAP, sy + math.floor((height - 15) * 0.5) + 1,
                GUI:GetColorU32(r, g, b, 1), text)
    end
    return clickedNow
end

-- 导航按钮宽度：按「子窗口左边缘 → 右边缘」实测，不写死 NAV_W。
-- 宿主不同版本对子窗口内边距的处理不一致（有的把它算进光标原点，有的只把内容宽度收窄，
-- 结果是右边缘白留一截），用光标位置反推才能让按钮正好铺满整列。
local function navButtonWidth(navSX)
    local cx = GUI:GetCursorScreenPos()
    if type(cx) == 'number' and type(navSX) == 'number' then
        local w = math.floor(navSX + NAV_CHILD_W - cx + 0.5)
        if w > 0 then return w end
    end
    return NAV_W
end

-- 左侧竖排导航：选中的整条高亮，未选中的深灰底；底部贴住三个外链入口
local function drawSidebar(M, bodyH, navSX)
    local tabs = M.MainUI.tabs
    local theme = (M.UITool and M.UITool.Theme) or {}
    local itemBg = theme.navItem or {0.115, 0.120, 0.165, 1}
    local hoverBg = theme.navItemHover or {0.170, 0.185, 0.250, 1}
    local selectedBg = theme.navSelected or {0.160, 0.210, 0.500, 1}
    local navText = theme.navText or {0.760, 0.780, 0.840, 1}
    local itemBorder = theme.navBorder or {0.330, 0.370, 0.490, 1}
    local selectedBorder = theme.navSelectedBorder or {0.360, 0.500, 0.920, 1}
    local light = theme.light == true
    -- 行距自己用 Dummy 精确控制：宿主默认 ItemSpacing.y 会让每个按钮下面再空一截，
    -- 那样「按钮 + Dummy(间距)」实际间隔是 2*ItemSpacing + 间距，看着比设定值大一倍
    GUI:PushStyleVar(GUI.StyleVar_ItemSpacing, 0, 0)
    local btnW = navButtonWidth(navSX)
    -- 选中项悬浮时不再套用普通项的高亮色（白底主题下普通项 hover 是浅灰，会把白字淹没），
    -- 只在选中底色上略微提亮，保持选中态辨识度
    local selectedHoverBg = {
        selectedBg[1] + (1 - selectedBg[1]) * 0.10,
        selectedBg[2] + (1 - selectedBg[2]) * 0.10,
        selectedBg[3] + (1 - selectedBg[3]) * 0.10,
        selectedBg[4],
    }
    local picked, current
    for index, tab in ipairs(tabs.tabs) do
        local selected = tab.isselected
        if selected then current = index end
        local bg = selected and selectedBg or itemBg
        local hbg = selected and selectedHoverBg or hoverBg
        GUI:PushStyleColor(GUI.Col_Button, bg[1], bg[2], bg[3], bg[4])
        GUI:PushStyleColor(GUI.Col_ButtonHovered, hbg[1], hbg[2], hbg[3], hbg[4])
        GUI:PushStyleColor(GUI.Col_ButtonActive, hbg[1], hbg[2], hbg[3], hbg[4])
        local tr, tg, tb = navText[1], navText[2], navText[3]
        -- 选中底色特别亮（如初雪白的浅蓝高亮）时改用深色文字和深色图标，否则白字看不清
        local selectedOnLight = light and selected
                and (selectedBg[1] * 0.2126 + selectedBg[2] * 0.7152 + selectedBg[3] * 0.0722) > 0.55
        if selected and not selectedOnLight then tr, tg, tb = 1, 1, 1 end
        local hit = iconButton(tab.selected.name, tab.selected.name, navIcons[index] or 'Jobs',
                btnW, NAV_ITEM_H, NAV_ICON, NAV_ICON_PAD, tr, tg, tb,
                light and (not selected or selectedOnLight),
                selected and selectedBorder or itemBorder)
        GUI:PopStyleColor(); GUI:PopStyleColor(); GUI:PopStyleColor()
        if hit then picked = index end
        GUI:Dummy(0, NAV_ITEM_GAP)
    end
    if picked and picked ~= current then
        for index, tab in ipairs(tabs.tabs) do tab.isselected = index == picked end
        current = picked
    end

    -- 快捷入口贴底：导航子窗口高度和正文一致，按剩余空间把三个按钮推到最下面
    local quick = {
        {'加入QQ群', openFeedbackGroup},
        {'打开主页', openHomepage},
        {'查看日志', openUpdateLog},
    }
    local quickTotal = #quick * QUICK_ITEM_H + (#quick - 1) * QUICK_ITEM_GAP
    local bottomY = (bodyH or BODY_H_DEFAULT) - NAV_PAD - quickTotal
    if GUI:GetCursorPosY() < bottomY then GUI:SetCursorPosY(bottomY) end
    for index, entry in ipairs(quick) do
        -- 记录快捷入口按钮的实际屏幕左缘，底部「版本信息」按它与「查看日志」按钮左对齐
        if index == 1 then
            local qsx = GUI:GetCursorScreenPos()
            if type(qsx) == 'number' then
                M.MainUI.quickLeftX = qsx
            end
        end
        GUI:PushStyleColor(GUI.Col_Button, itemBg[1], itemBg[2], itemBg[3], itemBg[4])
        GUI:PushStyleColor(GUI.Col_ButtonHovered, hoverBg[1], hoverBg[2], hoverBg[3], hoverBg[4])
        GUI:PushStyleColor(GUI.Col_ButtonActive, hoverBg[1], hoverBg[2], hoverBg[3], hoverBg[4])
        local hit = iconButton(entry[1], entry[1], quickIcons[index] or 'Log',
                btnW, QUICK_ITEM_H, QUICK_ICON, QUICK_ICON_PAD, navText[1], navText[2], navText[3], light, itemBorder)
        GUI:PopStyleColor(); GUI:PopStyleColor(); GUI:PopStyleColor()
        if hit then entry[2](M) end
        if index < #quick then GUI:Dummy(0, QUICK_ITEM_GAP) end
    end
    GUI:PopStyleVar()
    return current or 1
end

-- 左栏「全部显示」需要的最小高度：上下内边距 + 一排页签 + 中间一点空 + 底部三个快捷入口。
-- 窗口最低高度就按它来（正文内容更高时窗口会自己长高，这里只是底线）
local NAV_QUICK_GAP = 8
local function navNeedHeight(M)
    local count = 6
    local tabs = M.MainUI and M.MainUI.tabs and M.MainUI.tabs.tabs
    if type(tabs) == 'table' and #tabs > 0 then count = #tabs end
    local tabBlock = count * (NAV_ITEM_H + NAV_ITEM_GAP)
    local quickBlock = 3 * QUICK_ITEM_H + 2 * QUICK_ITEM_GAP
    return NAV_PAD * 2 + tabBlock + NAV_QUICK_GAP + quickBlock
end

-- 栏与栏之间的竖分割线：两个子窗口各有自己的底色，只靠色差分开太糊，补一条 1px 线
local function drawColumnDivider(M, sx, sy, height)
    if type(sx) ~= 'number' or type(sy) ~= 'number' then return end
    local theme = (M.UITool and M.UITool.Theme) or {}
    local div = theme.separator or {0.30, 0.33, 0.42, 1}
    GUI:AddLine(math.floor(sx), sy, math.floor(sx), sy + height,
            GUI:GetColorU32(div[1], div[2], div[3], div[4] or 1), 1)
end

-- 第三栏放哪个模块：职能页放「默认优先级」，基本页放「黑名单管理」，赞助页放收款二维码。
-- 按当前页取，而不是看谁先开的，两页都还标着 open 时也不会画错栏
local function paneFor(M, tabindex)
    local map = M.UIMap
    if not map then return nil end
    if tabindex == 1 and M.DefaultJobsUI and M.DefaultJobsUI.open and map.DefaultJobsUI then
        return map.DefaultJobsUI, PANE3_W, 'jobs', NAV_PAD
    end
    if tabindex == 2 and M.DrawBlackListUI and M.DrawBlackListUI.open and map.DrawBlackListUI then
        return map.DrawBlackListUI, PANE_BL_W + cjkPad(3), 'blacklist', PANE_BL_PAD_X
    end
    -- 副本设置页：光暗未来减伤 / 妖星乱舞减伤（坦克或 DPS）进第三栏，内容可能很长，允许栏内滚动
    if tabindex == 3 then
        if M.FruMitigationUI and M.FruMitigationUI.open and map.FruMitigationUI then
            return map.FruMitigationUI, PANE_FRU_W, 'frumit', PANE_BL_PAD_X, true
        end
        local dmuName
        if M.CatZDmuTankUI and M.CatZDmuTankUI.open and map.CatZDmuTankUI then
            dmuName = 'CatZDmuTankUI'
        elseif M.DmuDpsUI and M.DmuDpsUI.open and map.DmuDpsUI then
            dmuName = 'DmuDpsUI'
        end
        if dmuName then
            -- 只有骑士需要 480 宽（多一列圣光羽翼），其余坦克 380、DPS 340/360，避免右侧大片空白
            local w = type(M.DmuMitigationPaneWidth) == 'function'
                    and M.DmuMitigationPaneWidth(dmuName) or PANE_DMU_W
            return map[dmuName], w, 'dmumit', PANE_BL_PAD_X, true
        end
    end
    if tabindex == 6 and M.QRCodeUI and M.QRCodeUI.open and map.QRCodeUI then
        return map.QRCodeUI, PANE_QR_W, 'qrcode', PANE_BL_PAD_X
    end
    return nil
end

local function drawMainWindow(M, renderers, footer)
    local winW = WIN_WIDE
    local x, y = GUI:GetWindowPos()
    if M.MainUI.visible and not GUI:IsWindowCollapsed() then
        if not M.UITool.WindowTitle(M.MainUI, WIN_PAD, TAB_PAD_Y) then return end
        -- 标题、分割线和正文上方留白都已经计入光标位置。
        local chromeTop = GUI:GetCursorPosY()
        local bodyH = M.MainUI.bodyH or BODY_H_DEFAULT
        -- 本帧的加宽请求由页内容写入（下面画内容前先清空），宽度用上一帧收集到的值
        local extra = tonumber(M.MainUI.bodyExtra) or 0
        M.MainUI.bodyExtra = nil
        local bodyW = BODY_W + extra
        winW = WIN_WIDE + extra
        -- 左栏：导航。按钮宽度按子窗口实测（navButtonWidth），正好铺满整列不留右侧白边
        local navSX, navSY = GUI:GetCursorScreenPos()
        GUI:PushStyleVar(GUI.StyleVar_WindowPadding, NAV_PAD, NAV_PAD)
        GUI:BeginChild('##MuAiNav', NAV_CHILD_W, bodyH, false,
                (GUI.WindowFlags_NoScrollbar or 0) + (GUI.WindowFlags_NoScrollWithMouse or 0))
        -- 首列不垫顶部占位：导航按钮直接贴栏顶（正文栏、第三栏仍保留 COLUMN_PAD_TOP）
        local tabindex = drawSidebar(M, bodyH, navSX)
        GUI:EndChild()
        GUI:PopStyleVar()
        -- 第三栏是否真的展开要看当前页：切到别的页当场就不画，窗口宽度当帧就收回去
        local paneModule, paneW, paneKey, panePadX, paneScroll = paneFor(M, tabindex)
        local paneShown = paneModule ~= nil
        panePadX = panePadX or NAV_PAD
        if paneShown then winW = WIN_WIDE + extra + NAV_GAP + paneW end
        if type(x) == 'number' and type(y) == 'number' then
            -- 主窗口右边缘给别的窗口定位用，第三栏展开时要把那一节算进去
            M.MainUI.uiPos.x, M.MainUI.uiPos.y = x + winW, y
        end
        -- 两栏之间补一条竖分割线：两个子窗口各有自己的底色，只靠色差分开太糊
        drawColumnDivider(M, navSX and navSX + NAV_CHILD_W + NAV_GAP * 0.5, navSY, bodyH)
        GUI:SameLine(0, NAV_GAP)
        -- 右栏：正文。整页内容都画在这个子窗口里，页内的老式 Columns 只按子窗口左边算，
        -- 不会跑回主窗口左边去压导航
        GUI:BeginChild('##MuAiBody', bodyW, bodyH, false)
        -- 和左右两栏一样的顶部占位，三栏首行齐平
        GUI:Dummy(0, COLUMN_PAD_TOP)
        if M.RaidLoadFailures and #M.RaidLoadFailures > 0 then
            GUI:TextWrapped('副本脚本加载失败: ' .. table.concat(M.RaidLoadFailures, ', '))
            if GUI:Button('重新加载副本脚本') then M.LoadRaidScripts(true) end
        end
        local draw = renderers[tabindex]
        -- 页内右对齐基准跟着正文栏宽度走（模块都用 M.MainUI.panelRight 对齐右边缘）
        M.MainUI.panelRight = PANEL_RIGHT + extra
        if draw then draw(M) end
        if tabindex ~= 1 then M.DefaultJobsUI.open = false end
        if tabindex ~= 6 then closeWindows(M, supportWindows) end
        if tabindex ~= 3 then closeWindows(M, raids) end
        if tabindex ~= 2 then closeWindows(M, blacklistWindows) end
        -- 正文实际占的高度回填给下一帧：子窗口高度跟内容走，窗口高度也就跟着内容走。
        -- 这里只算页内容，底部版本区画在子窗口外面，不进这个高度。
        -- 下限只保证左栏能全部显示（页签 + 底部三个快捷入口，见 navNeedHeight）：
        -- 以前拿「职能页高度」当下限，别的页内容少就整片空着，窗口白白撑高
        -- 正文底部只留 2px：留 8px 时正文末尾到版本信息区之间空出一大条
        local contentH = GUI:GetCursorPosY() + 2
        local minH = navNeedHeight(M)
        if minH < BODY_H_MIN then minH = BODY_H_MIN end
        if contentH < minH then contentH = minH end
        -- 第三栏展开时整窗还要够高：按上一帧量到的栏内容高度把高度撑开，
        -- 栏里就不出现滚动条（滚动条挡行尾、也影响拖动换位的手感）
        if paneShown and paneKey then
            local need = M.MainUI.paneHeights and M.MainUI.paneHeights[paneKey]
            if type(need) == 'number' and need > 0 then
                local paneNeed = need + PANE_PAD_Y * 2 + COLUMN_PAD_TOP + 2
                if contentH < paneNeed then contentH = paneNeed end
            end
        end
        -- 整窗高度不超上限：正文栏再高也压回「上限 - 除正文外的固定高度」，
        -- 被压掉的部分在正文栏里滚动（窗口本身不会长过高出屏幕）
        local maxBodyH = MAX_WIN_H - (M.MainUI.chromeH or CHROME_H_GUESS)
        if maxBodyH < BODY_H_MIN then maxBodyH = BODY_H_MIN end
        if contentH > maxBodyH then contentH = maxBodyH end
        M.MainUI.bodyH = contentH
        GUI:EndChild()
        -- 第三栏：默认优先级 / 黑名单管理。跟正文并排，高度和另外两栏一致。
        -- 切到别的页时上面已经把 open 置 false，paneShown 当帧就是 false，不会有空白栏
        if paneShown then
            -- 竖线位置按已知宽度算，不依赖光标：导航栏右缘 + 正文宽 + 半个间距
            local divX = navSX and navSX + NAV_CHILD_W + NAV_GAP + bodyW + NAV_GAP * 0.5
            -- 竖线画在栏起点内侧几个像素，栏里的模块得按「竖线」而不是「栏起点」来算左边留白，
            -- 否则内容看着就是贴着线。这里把线的屏幕 X 交给下面的 drawPane
            M.MainUI.paneLineX = divX
            -- 右移 PANE_SHIFT_X 并同步减宽，栏右缘保持不动，只把栏内内容整体往右挪一点
            GUI:SameLine(0, NAV_GAP + PANE_SHIFT_X)
            GUI:PushStyleVar(GUI.StyleVar_WindowPadding, panePadX, PANE_PAD_Y)
            -- 连滚轮滚动一起关掉：栏里的列表自己有滚动条，栏本身一被滚就会把最上面那行顶出裁剪区；
            -- 减伤表这类长内容则保留正常滚动（超出窗高上限时还能滚着看）
            local paneFlags = 0
            if not paneScroll then
                paneFlags = (GUI.WindowFlags_NoScrollbar or 0) + (GUI.WindowFlags_NoScrollWithMouse or 0)
            end
            GUI:BeginChild('##MuAiPane3', paneW - PANE_SHIFT_X, bodyH, false, paneFlags)
            GUI:Dummy(0, COLUMN_PAD_TOP)
            local ok, need = pcall(paneModule.drawPane, M, paneW - PANE_SHIFT_X - panePadX * 2,
                    bodyH - PANE_PAD_Y * 2 - COLUMN_PAD_TOP)
            GUI:EndChild()
            GUI:PopStyleVar()
            if ok then
                -- 栏里报上来的内容高度记下来，下一帧把整窗高度撑到刚好放得下：
                -- 栏里不出现滚动条（滚动条既挡行尾也影响拖动换位的手感）
                if type(need) == 'number' and need > 0 then
                    M.MainUI.paneHeights = M.MainUI.paneHeights or {}
                    M.MainUI.paneHeights[paneKey] = need
                end
            elseif M.LogError then
                M.LogError('UI', '第三栏绘制失败：' .. tostring(need), { window = tostring(paneKey) })
            end
            drawColumnDivider(M, divX, navSY, bodyH)
        end
        -- 版本信息区：横跨整窗压在两个子窗口下面。它自带的那条 Separator 正好就是横分割线，
        -- 竖分割线画到导航子窗口底为止，两者在角上接上。
        -- 右对齐基准取整窗内右缘（winW - 8，跟窗口左右内边距一样），这样右下角按钮的右边缘
        -- 落在正文列/第三栏的右缘上，和左边贴边的文字左右对称，不会右边空一截
        local footerBase = winW - 8
        local footerTopY = GUI:GetCursorPosY()
        -- 底部文字缩进：和左栏快捷入口按钮（「查看日志」）左缘对齐，数据行再多缩进一个汉字
        local footerCurX = GUI:GetCursorScreenPos()
        local footerIndentPx = 0
        if type(footerCurX) == 'number' then
            local quickLeftX = M.MainUI.quickLeftX
            if type(quickLeftX) ~= 'number' and type(navSX) == 'number' then
                quickLeftX = navSX
            end
            if type(quickLeftX) == 'number' then
                footerIndentPx = math.max(0, quickLeftX - footerCurX)
            end
        end
        local footerCharW = tonumber(GUI:CalcTextSize('中')) or 15
        M.MainUI.footerIndent = footerIndentPx
        -- CalcTextSize 的字宽比实际墨迹宽略大（含字距），直接加整宽视觉上会超过 1 个汉字，按 0.75 折算
        M.MainUI.footerSubIndent = footerIndentPx + math.floor(footerCharW * 0.75 + 0.5)
        local panelRightSaved = M.MainUI.panelRight
        M.MainUI.panelRight = footerBase
        footerRight = footerBase
        footer(M)
        -- 最下方的空白：内容内边距在 Begin 期是 0，原本自动的 8px 底边距没了，
        -- 这里补回来（WIN_PAD + 3），窗口底部才和以前一样不至于贴着按钮被裁掉
        GUI:Dummy(0, WIN_PAD)
        footerRight = PANEL_RIGHT
        M.MainUI.panelRight = panelRightSaved
        -- 实测这一帧除正文栏以外的固定高度，下一帧用它给正文栏算可用高度（整窗不超 MAX_WIN_H）。
        M.MainUI.chromeH = chromeTop + (GUI:GetCursorPosY() - footerTopY)
    end
    GUI:SetWindowSize(winW, 0)
end

local drawTabs
-- 独立「小队列表」窗口（UI\RosterWindow.lua）复用这个页的内容
MainUI.drawJobTab = drawJobTab
MainUI.draw = function()
    local M = MuAiGuide
    -- 公共区（drawCommon）和更新状态区（UpdateChannels）共用同一套右对齐基准与灰字色，
    -- 这里的基准是正文列内的值，实际绘制时再按 PAD_X 右移（见 drawMainWindow）
    if M.MainUI then
        M.MainUI.panelRight, M.MainUI.commonText = PANEL_RIGHT, COMMON_TEXT
    end
    if not drawTabs then drawTabs = {drawJobTab, drawBaseSettingTab, drawRaidSettingTab, drawToolsTab, drawDeveloperTab, drawSupportTab} end
    if not M.MainUI.tabs then M.MainUI.tabs = GUI_CreateTabs('小队列表,常规设置,副本设置,辅助功能,开发工具,赞助&鸣谢') end
    GUI:SetNextWindowSize(WIN_WIDE, 0, GUI.SetCond_Appearing)
    -- 之前可能被折起来过（折叠状态存在宿主的窗口布局里），这里强制展开一次
    GUI:SetNextWindowCollapsed(false, GUI.SetCond_Always)
    M.UITool.WithWindow('MuAiCore Setting', M.MainUI, drawMainWindow, M.UITool.TitleOptions(), M, drawTabs, drawCommon)
    M.SaveConfig(M.Config.MainPath, M.Config.MainFile, 'Main')
end
return MainUI
