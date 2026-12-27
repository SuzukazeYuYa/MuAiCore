local DefaultJobsUI = {}

-- 与小队列表保持一致：每行固定 26px 行带，内容高 18px、距行带顶 4px。
-- 高亮铺满整格（左右贴列表外框、上下贴分隔线），直角，分隔线随后画在上层。
local ROW_H = 18
local ROW_PITCH = 26
local ROW_OFFSET_Y = 4

local function drawList(M, state, down)
    local order = M.Config.Main.JobOrder
    local theme = M.UITool and M.UITool.Theme
    local sep = (theme and theme.separator) or { 0.30, 0.33, 0.42, 1 }
    local sepCol = GUI:GetColorU32(sep[1], sep[2], sep[3], sep[4] or 1)
    local hc = (theme and theme.rowHover) or { 0.72, 0.76, 0.88, 0.10 }
    local hb = (theme and theme.rowHoverBorder) or { 0.72, 0.76, 0.88, 0.14 }
    -- 子窗口内边距是「左右 4、上下 0」，内容起点就是窗口顶；滚动时该坐标已经带上滚动偏移
    local originX, originY = GUI:GetCursorScreenPos()
    local winX, winY = GUI:GetWindowPos()
    local winW, winH = GUI:GetWindowSize()
    local rowW = tonumber(GUI:GetContentRegionAvailWidth())
    if not rowW or rowW <= 0 then
        rowW = (type(winW) == 'number' and winW > 16 and winW - 8) or 112
    end
    local cellLeft = (type(winX) == 'number' and winX) or (type(originX) == 'number' and originX - 4) or 0
    local cellRight = (type(originX) == 'number' and originX + rowW + 4) or (cellLeft + rowW + 8)
    local totalH = #order * ROW_PITCH
    for index = 1, #order do
        local job = order[index]
        local name = M.GetJobFullNameById(job) or tostring(job)
        local cellTop = originY + (index - 1) * ROW_PITCH
        local cellBottom = cellTop + ROW_PITCH
        local selected = state.selectedIndex == index
        -- 命中区按整格算（不含右侧滚动条），和列表行高亮同大
        local cellHovered = GUI:IsMouseHoveringRect(cellLeft, cellTop, cellRight, cellBottom, true)
        if cellHovered or selected then
            -- 上方分隔线/外框占 1px，填充从 cellTop + 1 起，下一条分隔线随后压住底边
            local bgA = hc[4] or 0.10
            if selected and not cellHovered then bgA = math.min(1, bgA * 1.5) end
            GUI:AddRectFilled(cellLeft, cellTop + 1, cellRight, cellBottom,
                    GUI:GetColorU32(hc[1], hc[2], hc[3], bgA), 0)
            GUI:AddRect(cellLeft, cellTop + 1, cellRight, cellBottom,
                    GUI:GetColorU32(hb[1], hb[2], hb[3], hb[4] or 0.14), 0)
        end
        if type(originX) == 'number' and type(originY) == 'number' then
            GUI:SetCursorScreenPos(originX, cellTop + ROW_OFFSET_Y)
        end
        -- 自己画整格高亮后，Selectable 只负责点击/拖拽命中（label 用 '##' 隐藏），三个 Header 色压成全透明
        GUI:PushStyleColor(GUI.Col_Header, 0, 0, 0, 0)
        GUI:PushStyleColor(GUI.Col_HeaderHovered, 0, 0, 0, 0)
        GUI:PushStyleColor(GUI.Col_HeaderActive, 0, 0, 0, 0)
        GUI:Selectable('##job' .. index, selected,
            GUI.SelectableFlags_DontClosePopups, rowW, ROW_H)
        GUI:PopStyleColor(3)
        -- 标签自己画才能按整行 26px 行带垂直居中：宿主 Selectable 的文字贴着行带顶部。
        -- 15 是这套字体的墨迹高，AddText 锚点比墨迹顶略高，+1 才真正落在行带中间（同 nav 图标按钮）。
        if type(originX) == 'number' and type(cellTop) == 'number' then
            local tc = (theme and theme.text) or { 0.92, 0.92, 0.94, 1 }
            local textY = cellTop + math.floor((ROW_PITCH - 15) * 0.5) + 1
            GUI:AddText(originX, textY, GUI:GetColorU32(tc[1], tc[2], tc[3], 1),
                string.format('%02d %s', index, name))
        end
        if down and cellHovered then
            local from = state.dragStartIndex
            if from and from ~= index and order[from] ~= nil then
                order[from], order[index] = order[index], order[from]
            end
            state.dragStartIndex, state.selectedIndex = index, index
        end
        if index < #order then
            local y = math.floor(cellBottom)
            GUI:AddLine(math.floor(cellLeft), y, math.floor(cellRight), y, sepCol, 1)
        end
    end
    -- 撑出完整内容高度（滚动条范围），滚动后各行仍按 originY + 固定行距落位
    if type(originX) == 'number' and type(originY) == 'number' then
        GUI:SetCursorScreenPos(originX, originY + totalH)
        GUI:Dummy(1, 1)
    end
    return totalH
end

-- 主窗口右侧第三栏用：只画列表，窗口本身、宽高都由 MainUI 决定，
-- 这样默认优先级跟职能表并排，不用再单独开一个窗口。
-- 返回列表实际内容高度（含分隔线），MainUI 拿它把整窗高度撑到刚好放得下，避免出现滚动条：
-- 滚动条会挡住行尾，也让拖动换位的手感变差。
DefaultJobsUI.drawPane = function(M, listWidth, listHeight)
    local state = M.DefaultJobsUI
    local down = GUI:IsMouseDown(0) and not GUI:IsMouseReleased(0)
    if not down then state.dragStartIndex, state.selectedIndex = nil, nil end
    -- 宽度用栏里实测的可用宽，不用外面算的 paneW - panePadX*2：
    -- 这一栏的 WindowPadding 实际没生效（内容从栏左缘起排），外面减掉的那截就成了一条只有右侧才有的空白。
    -- 列表直接铺满栏内容区，不能再把子窗口往左挪出栏裁剪区：之前按竖线左移 4px 补偿后，
    -- 子窗口左框线落到栏裁剪区外被裁掉，第三栏左上角就只剩上/右/下三条边。
    local avail = tonumber(GUI:GetContentRegionAvailWidth())
    local listW = (avail and avail > 48) and avail or listWidth
    local listH = listHeight
    -- 列表容器自己开子窗口，不用宿主 ListBoxHeader：后者画出来的框不从光标位置开始、
    -- 宽度也和传入值对不上，在这一栏里怎么算都居中不了；BeginChild 的矩形就是传入的宽高。
    -- 外框交给 BeginChild 自己画（border=true，框线从光标起画，左右上下都在栏裁剪区内）；
    -- 不在 EndChild 后另画 AddRect：列表左缘就贴着栏裁剪线，手动描边仍会被切掉左框线。
    -- 纵向内边距留 0：行高亮按固定 26px 行带贴到上下分隔线，整体高度也刚好等于行数 * 26。
    GUI:PushStyleVar(GUI.StyleVar_WindowPadding, 4, 0)
    -- 滚动条颜色取调色板（跟随主题），默认主题下仍是原来那套灰蓝
    local theme = (M.UITool and M.UITool.Theme) or {}
    local function sc(key, r, g, b) return theme[key] or { r, g, b } end
    local sbBg = sc('listScrollBg', 0.10, 0.11, 0.14)
    local sbGrab = sc('listScrollGrab', 0.40, 0.43, 0.52)
    local sbHover = sc('scrollGrabHovered', 0.50, 0.54, 0.64)
    local sbActive = sc('scrollGrabActive', 0.60, 0.65, 0.76)
    GUI:PushStyleColor(GUI.Col_ScrollbarBg, sbBg[1], sbBg[2], sbBg[3], 1)
    GUI:PushStyleColor(GUI.Col_ScrollbarGrab, sbGrab[1], sbGrab[2], sbGrab[3], 1)
    GUI:PushStyleColor(GUI.Col_ScrollbarGrabHovered, sbHover[1], sbHover[2], sbHover[3], 1)
    GUI:PushStyleColor(GUI.Col_ScrollbarGrabActive, sbActive[1], sbActive[2], sbActive[3], 1)
    -- 列表被裁掉时仍要配对结束子窗口。绘制失败也先恢复外栏的样式，再交给主窗口记录。
    local visible = GUI:BeginChild('##DefaultJobs', listW, listH, true, 0)
    local ok, result = true, nil
    if visible then ok, result = pcall(drawList, M, state, down) end
    GUI:EndChild()
    GUI:PopStyleColor(4)
    GUI:PopStyleVar(1)
    if not ok then error(result, 0) end
    return type(result) == 'number' and result or 0
end

DefaultJobsUI.draw = function()
    -- 已经并进主窗口第三栏（见 MainUI 的 drawMainWindow），这里不再单独开窗；
    -- 但 open 状态仍由 MonoBehaviour 的 UI 循环持有，所以留一个空实现避免重复绘制
end
return DefaultJobsUI
