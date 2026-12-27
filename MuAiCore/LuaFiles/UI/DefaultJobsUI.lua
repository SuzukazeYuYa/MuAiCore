local DefaultJobsUI = {}

local function drawList(M, state, down)
    local order = M.Config.Main.JobOrder
    for index = 1, #order do
        local job = order[index]
        local name = M.GetJobFullNameById(job) or tostring(job)
        GUI:Selectable(string.format('%02d %s', index, name), state.selectedIndex == index,
            GUI.SelectableFlags_DontClosePopups, 0, 18)
        if down and GUI:IsItemHovered(GUI.HoveredFlags_AllowWhenBlockedByPopup
                + GUI.HoveredFlags_AllowWhenBlockedByActiveItem
                + GUI.HoveredFlags_AllowWhenOverlapped) then
            local from = state.dragStartIndex
            if from and from ~= index and order[from] ~= nil then
                order[from], order[index] = order[index], order[from]
            end
            state.dragStartIndex, state.selectedIndex = index, index
        end
        if index < #order then GUI:Separator() end
    end
    return GUI:GetCursorPosY()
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
    -- 左边留白从「那条竖线」算起：竖线画在栏起点内侧几个像素，按栏起点垫内容还是贴着线；
    -- 右边不按对称算，直接贴到栏的右边。
    local avail = tonumber(GUI:GetContentRegionAvailWidth())
    local listW = listWidth
    -- 实测：这一栏里 BeginChild 画的框不从光标起，而是右缩 4px、宽度也少 4px，
    -- 所以传参时把光标左移 4、宽度补 4，列表左框线才落在想要的位置上
    local INSET = 4
    if avail and avail > 48 then
        -- 和黑名单栏一致：统一顶线，只留 2px 免得列表边框压在那条竖线上
        local pad = 2
        if pad * 2 > avail - 40 then pad = 0 end
        local sx, sy = GUI:GetCursorScreenPos()
        if type(sx) == 'number' and type(sy) == 'number' then
            local left = sx + pad
            local line = tonumber(M.MainUI.paneLineX)
            if line and line > sx and line + pad < sx + avail - 40 then
                left = line + pad
            end
            GUI:SetCursorScreenPos(left - INSET, sy)
            listW = (sx + avail) - left + INSET
        end
    end
    -- 列表容器自己开子窗口，不用宿主 ListBoxHeader：后者画出来的框不从光标位置开始、
    -- 宽度也和传入值对不上，在这一栏里怎么算都居中不了；BeginChild 的矩形就是传入的宽高。
    -- 顺带推一套滚动条配色，默认滚动条底和栏底几乎同色，滚起来看不出来。
    GUI:PushStyleVar(GUI.StyleVar_WindowPadding, 4, 4)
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
    local visible = GUI:BeginChild('##DefaultJobs', listW, listHeight, true, 0)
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
