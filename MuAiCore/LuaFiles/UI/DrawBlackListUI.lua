local DrawBlackListUI = {}
-- 黑名单管理：把裸 ID 换成能认出来的副本名，勾选即改 Config.Main.DrawBlackList。
-- 副本目录来自 M.MapCatalog（LuaFiles\Data\MapCatalog.lua，国服数据表导出）。
-- 宿主输入法进不了中文，所以这里不做名字搜索框，靠类型筛选 + 滚动列表找。
-- 现在是主窗口右侧第三栏（子窗口），宽度由 MainUI 给：栏窄，标签跟控件分开排。
local MANUAL_H = 78
local BTN_H = 25
local TEXT_DIM = {0.62, 0.64, 0.71}
-- 颜色统一走调色板（跟随「常规设置-主题」），取不到时退回下面的写死值（即默认主题的取值）
local function themeColor(key, fallback)
    local theme = MuAiGuide and MuAiGuide.UITool and MuAiGuide.UITool.Theme
    return (theme and theme[key]) or fallback
end
-- 列表行距：宿主的 CheckBox 行高 + 行间距，随 UI 缩放变，所以只当首帧兜底值，
-- 真实值在第一帧画列表时量出来存进 state.rowPitch（见 drawRows）
local ROW_H = 24
-- 列表底边到「匹配」那一行的空隙：不留的话计数行就贴着列表裁出来的半行，看着像文字被截断
local LIST_GAP = 6
-- 距竖线的留白：栏里所有元素统一顶线，只留 2px，免得控件边框和那条 1px 竖线叠在一起
local PANE_PAD_X = 2

local typeItems

local function typeList(types)
    if typeItems and typeItems.owner == types then return typeItems end
    typeItems = { owner = types, '全部类型' }
    for i = 1, #types do typeItems[i + 1] = types[i] end
    return typeItems
end

local function clicked(label, width, height)
    GUI:Button(label, width, height)
    return GUI:IsItemClicked(0)
end

local function dim(text)
    local c = themeColor('textDim', TEXT_DIM)
    GUI:TextColored(c[1], c[2], c[3], 1, text)
end

local function currentMapId()
    local player = (TensorCore and TensorCore.mGetPlayer and TensorCore.mGetPlayer()) or Player
    return player and player.localmapid
end

local function memberSet(list)
    local set = {}
    for i = 1, #list do set[list[i]] = true end
    return set
end

local function addId(list, id)
    if type(id) ~= 'number' or id <= 0 then return false end
    for i = 1, #list do
        if list[i] == id then return false end
    end
    list[#list + 1] = id
    return true
end

local function removeId(list, id)
    if not id then return false end
    for i = #list, 1, -1 do
        if list[i] == id then
            table.remove(list, i)
            return true
        end
    end
    return false
end

-- 手动ID 框里的分隔符随便写（逗号、空格、换行都行），只抓数字
local function parseIds(M, text)
    local ids, seen = {}, {}
    for part in tostring(text or ''):gmatch('%d+') do
        local id = tonumber(part)
        if id and id > 0 and not seen[id] then
            seen[id] = true
            ids[#ids + 1] = id
        end
    end
    return ids
end

-- 输入框里能放字的宽度要比控件宽少一截：左右内边距 + 出现竖向滚动条时占的宽度。
-- 少算会横向滚（得拖才能看全），多算则每行排得太短、右边空一条
local WRAP_RESERVE = 20
-- 宿主的 CalcTextSize 报的宽度比输入框里实际渲染的宽一截（同一串 ID 截图实测：实际约 6.9px/字，
-- CalcTextSize 折算约 9.5px/字，差三成多）。不补这个系数，一行只排得下 6 个、右边空出一大条，
-- 所以按实际渲染宽度放宽
local WRAP_SCALE = 1.33

-- 一个 ID 一行放几个：按实测字宽贪心排，再解析时换行不影响结果。
-- 以前是按「每个 ID 52px」估算的，字宽随字体/UI 缩放变，估大了每行只排得下 5 个、右边空一大条，
-- 栏加宽了也不会跟着变，所以改成逐个量文字宽度
local function wrapManual(ids, width)
    local inner = ((tonumber(width) or 0) - WRAP_RESERVE) * WRAP_SCALE
    if inner < 60 then inner = 60 end
    local commaW = tonumber(GUI:CalcTextSize(',')) or 4
    local lines, line, lineW = {}, {}, 0
    for i = 1, #ids do
        local text = tostring(ids[i])
        local w = tonumber(GUI:CalcTextSize(text)) or (#text * 7)
        local need = (#line > 0) and (w + commaW) or w
        if #line > 0 and lineW + need > inner then
            lines[#lines + 1] = table.concat(line, ',')
            line, lineW = {}, 0
            need = w
        end
        line[#line + 1] = text
        lineW = lineW + need
    end
    if #line > 0 then lines[#lines + 1] = table.concat(line, ',') end
    return table.concat(lines, '\n')
end

-- 行内只留中文名；同名不同地图靠 ##bl<id> 区分控件 ID
local function rowLabel(row)
    return row[2] .. '##bl' .. row[1]
end

local function matches(row, typeIndex, onlyPicked, set)
    if typeIndex > 0 and row[3] ~= typeIndex then return false end
    if onlyPicked and not set[row[1]] then return false end
    return true
end

-- 目录是静态的，筛选条件不变就复用上一帧的结果
local function filteredRows(catalog, state, set)
    local typeIndex = (state.typeCombo or 1) - 1
    local onlyPicked = state.onlyPicked == true
    local rows = catalog.rows()
    local cache = state.cache
    if cache and cache.typeIndex == typeIndex and cache.onlyPicked == onlyPicked
            and cache.total == #rows and cache.picked == #set then
        return cache.rows
    end
    local picked = {}
    for i = 1, #rows do
        if matches(rows[i], typeIndex, onlyPicked, set) then picked[#picked + 1] = rows[i] end
    end
    state.cache = { typeIndex = typeIndex, onlyPicked = onlyPicked, total = #rows, picked = #set, rows = picked }
    return picked
end

-- 勾选框：宿主的 Checkbox 方框在这套深色主题里和列表底几乎同色、边框宽度又是 0，
-- 于是只看得见打勾后的绿色对勾、看不见方框本身。所以方框和对勾全部自己画，
-- 宿主的 Checkbox 只留标签和点击区（它的 FrameBg/CheckMark 在 drawRows 里压成透明）。
local CHECK_BG_OFF = {0.20, 0.22, 0.28}
local CHECK_BG_OFF_HOVER = {0.27, 0.30, 0.37}
local CHECK_BG_ON = {0.15, 0.36, 0.25}
local CHECK_BG_ON_HOVER = {0.19, 0.44, 0.31}
local CHECK_BORDER_OFF = {0.48, 0.52, 0.64}
local CHECK_BORDER_ON = {0.40, 0.88, 0.58}
local CHECK_MARK = {0.55, 1.00, 0.70}

-- 自己画的方框 + 对勾。box 用宿主 FrameHeight 当边长，跟标签行高对得上
-- 颜色取自调色板（checkOff/checkOn/...），跟着主题一起变色，默认主题下就是原来那套绿框亮勾
local function drawCheckBox(on, hovered, bx, by, box)
    local bg = on and (hovered and themeColor('checkOnHover', CHECK_BG_ON_HOVER)
            or themeColor('checkOn', CHECK_BG_ON))
            or (hovered and themeColor('checkOffHover', CHECK_BG_OFF_HOVER)
            or themeColor('checkOff', CHECK_BG_OFF))
    local bd = on and themeColor('checkBorderOn', CHECK_BORDER_ON)
            or themeColor('checkBorderOff', CHECK_BORDER_OFF)
    GUI:AddRectFilled(bx, by, bx + box, by + box, GUI:GetColorU32(bg[1], bg[2], bg[3], 1), 3)
    GUI:AddRect(bx, by, bx + box, by + box, GUI:GetColorU32(bd[1], bd[2], bd[3], 1), 3)
    if not on then return end
    local mark = themeColor('checkMarkOn', CHECK_MARK)
    -- 对勾按方格边长取比例，UI 缩放变了也不会画歪或溢出
    local x0, y0 = bx + box * 0.24, by + box * 0.53
    local x1, y1 = bx + box * 0.42, by + box * 0.70
    local x2, y2 = bx + box * 0.77, by + box * 0.31
    local th = box >= 18 and 2 or 1
    GUI:AddLine(x0, y0, x1, y1, GUI:GetColorU32(mark[1], mark[2], mark[3], 1), th)
    GUI:AddLine(x1, y1, x2, y2, GUI:GetColorU32(mark[1], mark[2], mark[3], 1), th)
end

-- 宿主的方框在这里一律压成透明：列表行、单独一行的勾选项都走同一套自绘方框，
-- 不然「只看已加入」用宿主默认的灰框浅勾、列表里是绿框亮勾，两种打钩风格混在一栏里
local function transparentCheck(label, on)
    GUI:PushStyleColor(GUI.Col_FrameBg, 0, 0, 0, 0)
    GUI:PushStyleColor(GUI.Col_FrameBgHovered, 0, 0, 0, 0)
    GUI:PushStyleColor(GUI.Col_FrameBgActive, 0, 0, 0, 0)
    GUI:PushStyleColor(GUI.Col_CheckMark, 0, 0, 0, 0)
    local checked, changed = GUI:Checkbox(label, on)
    GUI:PopStyleColor(4)
    return checked, changed
end

local function checkBoxSize()
    local box = tonumber(GUI:GetFrameHeight()) or 18
    if box > 26 then box = 26 elseif box < 10 then box = 18 end
    return box
end

-- 单独一行、带标签的勾选项：方框自绘，标签和点击区交给宿主的 Checkbox
local function labeledCheck(label, on)
    local box = checkBoxSize()
    local sx, sy = GUI:GetCursorScreenPos()
    if type(sx) == 'number' and type(sy) == 'number' then
        local frameH = tonumber(GUI:GetFrameHeight()) or box
        local textW = tonumber(GUI:CalcTextSize(label)) or 60
        local hovered = GUI:IsMouseHoveringRect(sx, sy, sx + frameH + 6 + textW, sy + frameH, true) or false
        drawCheckBox(on, hovered, sx, sy + math.floor((frameH - box) * 0.5), box)
    end
    return transparentCheck(label, on)
end

local function drawRows(rows, set, list, state)
    if #rows == 0 then
        dim('没有符合条件的副本')
        return
    end
    local rowH = (state and state.rowPitch and state.rowPitch > 8) and state.rowPitch or ROW_H
    local box = checkBoxSize()
    local probeY = GUI:GetCursorPosY()
    for i = 1, #rows do
        local row = rows[i]
        local on = set[row[1]] == true
        -- 方框画在 Checkbox 之前：宿主那个框随后压成透明，只留标签和点击区，所以这里画的才看得见
        local sx, sy = GUI:GetCursorScreenPos()
        if type(sx) == 'number' and type(sy) == 'number' then
            local rowW = tonumber(GUI:GetContentRegionAvailWidth()) or 0
            local hovered = rowW > 8
                    and GUI:IsMouseHoveringRect(sx, sy, sx + rowW, sy + rowH, true) or false
            drawCheckBox(on, hovered, sx, sy + math.floor((rowH - box) * 0.5), box)
        end
        local checked, changed = transparentCheck(rowLabel(row), on)
        if i == 1 and state then
            -- 顺手量真实行距：写死常量在别的 UI 缩放下又会把末行切一半
            local pitch = GUI:GetCursorPosY() - probeY
            if pitch > 8 then state.rowPitch = pitch end
        end
        if changed then
            if checked then
                addId(list, row[1])
                set[row[1]] = true
            else
                removeId(list, row[1])
                set[row[1]] = nil
            end
        end
    end
end

-- 列表容器自己开子窗口，不用宿主 ListBoxHeader：
-- 后者画出来的框并不从光标位置开始、宽度也和传入值对不上，在这一栏里怎么算都居中不了；
-- BeginChild 的矩形就是传进去的宽高，位置就是当前光标，左右留白完全可控。
-- 顺带把滚动条配色一起推了：默认的滚动条底色和这条栏的底几乎同色，滚起来根本看不出来。
local LIST_INNER_PAD = 4
-- 实测：这一栏里 BeginChild 画出来的框并不从光标起，而是右缩 4px、同时宽度也少 4px
-- （右框线正好落在 光标+传入宽度），于是列表左缘比下面的手动ID 框、清空全部按钮多缩进 4px，
-- 看着就是整体偏右、左边多一条空白。传参时把光标左移这么多、宽度补回来即可对齐。
local LIST_FRAME_INSET = 4
local function drawListBox(width, height, rows, set, list, state)
    local sx, sy = GUI:GetCursorScreenPos()
    if type(sx) == 'number' and type(sy) == 'number' then
        GUI:SetCursorScreenPos(sx - LIST_FRAME_INSET, sy)
    end
    GUI:PushStyleVar(GUI.StyleVar_WindowPadding, LIST_INNER_PAD, LIST_INNER_PAD)
    local sbBg = themeColor('listScrollBg', {0.10, 0.11, 0.14})
    local sbGrab = themeColor('listScrollGrab', {0.40, 0.43, 0.52})
    local sbHover = themeColor('scrollGrabHovered', {0.50, 0.54, 0.64})
    local sbActive = themeColor('scrollGrabActive', {0.60, 0.65, 0.76})
    GUI:PushStyleColor(GUI.Col_ScrollbarBg, sbBg[1], sbBg[2], sbBg[3], 1)
    GUI:PushStyleColor(GUI.Col_ScrollbarGrab, sbGrab[1], sbGrab[2], sbGrab[3], 1)
    GUI:PushStyleColor(GUI.Col_ScrollbarGrabHovered, sbHover[1], sbHover[2], sbHover[3], 1)
    GUI:PushStyleColor(GUI.Col_ScrollbarGrabActive, sbActive[1], sbActive[2], sbActive[3], 1)
    GUI:BeginChild('##blList', width + LIST_FRAME_INSET, height, true, 0)
    drawRows(rows, set, list, state)
    GUI:EndChild()
    GUI:PopStyleColor(4)
    GUI:PopStyleVar(1)
end

local function bulkPick(M, rows, list, set, pick)
    local count = 0
    for i = 1, #rows do
        local id = rows[i][1]
        if pick then
            if addId(list, id) then
                set[id] = true
                count = count + 1
            end
        elseif removeId(list, id) then
            set[id] = nil
            count = count + 1
        end
    end
    if count == 0 then
        M.ShowMsgUI(3, { pick and '当前筛选结果都已经在黑名单里了.' or '当前筛选结果都不在黑名单里.' })
    else
        M.ShowMsgUI(3, { string.format(pick and '已加入 %d 个地图.' or '已移除 %d 个地图.', count) })
    end
end

-- 加/移当前地图在基本页已经有『快速添加』『快速移除』，这里只报当前地图是哪个
local function drawCurrentMap(M)
    dim('当前地图: ' .. (M.MapCatalog.nameOf(currentMapId()) or '不在副本'))
end

-- 清空是整份名单的破坏性操作，单独放在栏内最底下
local function drawClearAll(M, list, width)
    if clicked('清空全部', width, BTN_H) then
        if #list == 0 then
            M.ShowMsgUI(3, { '黑名单已经是空的.' })
        else
            M.ShowMsgUI(1, { '确认清空全部 ' .. #list .. ' 个黑名单地图?' }, function()
                MuAiGuide.Config.Main.DrawBlackList = {}
            end)
        end
    end
    if GUI:IsItemHovered() then GUI:SetTooltip('把黑名单里的地图全部移除') end
end

local function drawManual(M, state, main, list, width, height)
    GUI:AlignFirstTextHeightToWidgets()
    GUI:Text('手动ID')
    if GUI:IsItemHovered() then GUI:SetTooltip('逗号分隔的地图ID, 和上面勾选的是同一份数据') end
    local joined = M.StringJoin(list, ',')
    -- 宽度也算进缓存键：栏宽/字体变了要按新宽度重排，不然换行位置还是旧的
    if state.manualSync ~= joined or state.manualW ~= width then
        state.manual, state.manualSync, state.manualW = wrapManual(list, width), joined, width
    end
    local text, changed = GUI:InputTextMultiline('##blManual', state.manual or '', width, height,
            GUI.InputTextFlags_CharsNoBlank)
    if changed then
        local ids = parseIds(M, text)
        main.DrawBlackList = ids
        state.manualSync = M.StringJoin(ids, ',')
        -- 自己插换行，不然一长串挤在一行右边看不全
        state.manual = wrapManual(ids, width)
    end
end

-- 主窗口右侧第三栏用：宽度、高度都由 MainUI 给，这里不出窗口、不改窗口尺寸。
-- 底部「手动ID」「清空全部」是固定块，先预留出高度，剩下的才给列表，列表才不会把底部顶出栏外。
local function drawContents(M, width, height)
    local state = M.DrawBlackListUI
    local main = M.Config.Main
    local list = main.DrawBlackList
    if type(list) ~= 'table' then
        list = {}
        main.DrawBlackList = list
    end
    if state.typeCombo == nil then state.typeCombo = 1 end
    local catalog = M.MapCatalog
    local types = catalog.types()
    -- 栏内容的上边界（子窗口内边距处）：贴底那颗按钮要按它算出栏底的绝对位置
    -- 顶部占位不在这里加，MainUI 对三栏统一垫 COLUMN_PAD_TOP
    local topY = GUI:GetCursorPosY()

    -- 开关只在基本页有一处，加/移当前地图在基本页的『快速添加』『快速移除』也有，这里都不重复
    drawCurrentMap(M)

    GUI:Separator()
    GUI:AlignFirstTextHeightToWidgets(); GUI:Text('类型:')
    GUI:SameLine(0, 6)
    local items = typeList(types)
    local comboW = width - 44
    if comboW < 90 then comboW = 90 end
    local combo, picked = M.UITool.Combo('##blType', state.typeCombo, items, comboW, #items)
    if picked then state.typeCombo = combo end
    local pickedNow, pickedChanged = labeledCheck('只看已加入', state.onlyPicked == true)
    if pickedChanged then state.onlyPicked = pickedNow end
    if GUI:IsItemHovered() then GUI:SetTooltip('只列出已经在黑名单里的地图') end

    local set = memberSet(list)
    local rows = filteredRows(catalog, state, set)

    -- 全部类型下「本类」等于「所有副本」，一次勾掉 863 条没意义，所以这两个按钮只在选定类型时出现
    local halfW = math.floor((width - 8) / 2)
    if (state.typeCombo or 1) > 1 then
        if clicked('全选本类', halfW, BTN_H) then bulkPick(M, rows, list, set, true) end
        GUI:SameLine(0, 8)
        if clicked('取消本类', halfW, BTN_H) then bulkPick(M, rows, list, set, false) end
    end

    -- 底部固定块（匹配计数 + 两条分割线 + 手动ID 标题 + 手动ID 框 + 清空全部）的真实高度：
    -- 上一帧量到的就存这里。第一帧先按估算值排，之后全按实测走——
    -- 估偏几像素整栏内容就超出子窗口，宿主的裁剪就会切掉一行字
    local manualH = MANUAL_H
    local used = GUI:GetCursorPosY() - topY
    local pitch = (state.rowPitch and state.rowPitch > 8) and state.rowPitch or ROW_H
    local bottomH = (state.bottomH and state.bottomH > 40) and state.bottomH or (manualH + 82)
    -- 列表底到「匹配」那行的实际占用：Dummy 高度 + 宿主默认行距
    local listToBlock = LIST_GAP + 4
    local shrink = 0
    -- 列表高度必须是整行的倍数：不是整数倍时宿主会把最后一行从中间裁掉，看着就是文字被截断
    -- 再扣 4：列表外框自带的内边距也要留出来
    local function listLines()
        return math.floor((height - used - (bottomH - shrink) - listToBlock - 4) / pitch)
    end
    local lines = listLines()
    if lines < 3 then
        -- 栏矮的时候先压手动ID 框，列表至少留三行
        manualH = math.max(46, MANUAL_H - (3 - lines) * pitch)
        shrink = MANUAL_H - manualH
        lines = listLines()
        if lines < 2 then lines = 2 end
    end
    local listH = lines * pitch
    drawListBox(width, listH, rows, set, list, state)
    GUI:Dummy(0, LIST_GAP)
    local blockTop = GUI:GetCursorPosY()
    dim(string.format('匹配 %d 条 / 已加入 %d 个', #rows, #list))

    GUI:Separator()
    drawManual(M, state, main, list, width, manualH)
    GUI:Separator()
    -- 底部块实测高度（清空全部那颗按钮还没画，补上按钮高和行距）。
    -- 栏矮时手动ID 框会被压过，所以按满高手动ID 框折算，存下来的永远是“满配”的高度
    state.bottomH = (GUI:GetCursorPosY() - blockTop) - manualH + MANUAL_H + BTN_H + 4
    -- 清空全部贴栏底：行距取整会剩几像素，别让这颗按钮悬在半空
    local bottomY = topY + height - BTN_H
    if GUI:GetCursorPosY() < bottomY then GUI:SetCursorPosY(bottomY) end
    drawClearAll(M, list, width)
    -- 报给 MainUI：这一栏想要的高度（前置行 + 9 行列表 + 底部块），
    -- 整窗按它撑高，栏里就不会因为高度不够被裁、也不会出滚动
    return used + pitch * 9 + listToBlock + bottomH + 8
end

DrawBlackListUI.drawPane = function(M, width, height)
    -- 这一栏的 WindowPadding 到底生效到什么程度不可靠，所以左边留白自己算，
    -- 而且要从「那条竖线」算：竖线画在栏起点内侧几个像素，按栏起点垫边距内容就还是贴着线。
    -- 右缘不再按对称算，直接贴到栏的右边（PANE_EXTRA_W 那 10px 就体现在这里）
    local avail = tonumber(GUI:GetContentRegionAvailWidth())
    if avail and avail > 60 then
        local pad = PANE_PAD_X
        if pad * 2 > avail - 80 then pad = 0 end
        local sx, sy = GUI:GetCursorScreenPos()
        if type(sx) == 'number' and type(sy) == 'number' then
            local left = sx + pad
            local line = tonumber(M.MainUI.paneLineX)
            -- 竖线在栏内（sx 到 sx+avail 之间）时以它为准，留白才是“离线的距离”
            if line and line > sx and line + pad < sx + avail - 40 then
                left = line + pad
            end
            GUI:SetCursorScreenPos(left, sy)
            width = (sx + avail) - left
        end
    end
    return drawContents(M, width, height)
end

DrawBlackListUI.draw = function()
    -- 已经并进主窗口第三栏（见 MainUI 的 drawMainWindow），这里不再单独开窗；
    -- open 状态仍由 UIMgr 的绘制循环和 MainUI 持有，所以留一个空实现，模块才能被 LoadUI 收进 UIMap
end

return DrawBlackListUI
