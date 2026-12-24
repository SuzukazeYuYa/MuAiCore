local DrawBlackListUI = {}
-- 黑名单管理窗：把裸 ID 换成能认出来的副本名，勾选即改 Config.Main.DrawBlackList。
-- 副本目录来自 M.MapCatalog（LuaFiles\Data\MapCatalog.lua，国服数据表导出）。
-- 宿主输入法进不了中文，所以这里不做名字搜索框，靠类型筛选 + 滚动列表找。
local WIN_WIDTH = 300
local CONTENT_W = 280
local LIST_H = 300
local MANUAL_H = 86
-- 宿主的多行输入框不会自动折行（一行太长只会横向滚），所以手动ID 按固定条数插入换行排版
local MANUAL_PER_LINE = 6
local BTN_W, BTN_H = 136, 25
local BTN_GAP = 8
-- SameLine 的偏移从窗口左边算，窗口内容起点实测 8
local COL2 = 8 + BTN_W + BTN_GAP
local COMBO_W = 228
local TEXT_DIM = {0.62, 0.64, 0.71}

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
    GUI:TextColored(TEXT_DIM[1], TEXT_DIM[2], TEXT_DIM[3], 1, text)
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

-- 每行排 MANUAL_PER_LINE 个，纯排版用；再解析时换行不影响结果
local function wrapManual(ids)
    local lines = {}
    for i = 1, #ids, MANUAL_PER_LINE do
        local line = {}
        for j = i, math.min(i + MANUAL_PER_LINE - 1, #ids) do
            line[#line + 1] = tostring(ids[j])
        end
        lines[#lines + 1] = table.concat(line, ',')
    end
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

local function drawRows(rows, set, list)
    if #rows == 0 then
        dim('没有符合条件的副本')
        return
    end
    for i = 1, #rows do
        local row = rows[i]
        local checked, changed = GUI:Checkbox(rowLabel(row), set[row[1]] == true)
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
        M.ShowMsgUI(3, { pick and '当前筛选结果都已经在黑名单里了。' or '当前筛选结果都不在黑名单里。' })
    else
        M.ShowMsgUI(3, { string.format(pick and '已加入 %d 个地图。' or '已移除 %d 个地图。', count) })
    end
end

-- 加/移当前地图在基本页已经有『快速添加』『快速移除』，这里只报当前地图是哪个
local function drawCurrentMap(M)
    dim('当前地图: ' .. (M.MapCatalog.nameOf(currentMapId()) or '未知'))
end

-- 清空是整份名单的破坏性操作，单独放在窗口最底下
local function drawClearAll(M, list)
    if clicked('清空全部', CONTENT_W, BTN_H) then
        if #list == 0 then
            M.ShowMsgUI(3, { '黑名单已经是空的。' })
        else
            M.ShowMsgUI(1, { '确认清空全部 ' .. #list .. ' 个黑名单地图?' }, function()
                MuAiGuide.Config.Main.DrawBlackList = {}
            end)
        end
    end
    if GUI:IsItemHovered() then GUI:SetTooltip('把黑名单里的地图全部移除') end
end

local function drawManual(M, state, main, list)
    GUI:AlignFirstTextHeightToWidgets()
    GUI:Text('手动ID')
    if GUI:IsItemHovered() then GUI:SetTooltip('逗号分隔的地图ID, 和上面勾选的是同一份数据') end
    local joined = M.StringJoin(list, ',')
    if state.manualSync ~= joined then
        state.manual, state.manualSync = wrapManual(list), joined
    end
    local text, changed = GUI:InputTextMultiline('##blManual', state.manual or '', CONTENT_W, MANUAL_H,
            GUI.InputTextFlags_CharsNoBlank)
    if changed then
        local ids = parseIds(M, text)
        main.DrawBlackList = ids
        state.manualSync = M.StringJoin(ids, ',')
        -- 自己插换行，不然一长串挤在一行右边看不全
        state.manual = wrapManual(ids)
    end
end

local function drawContents(M, state)
    local main = M.Config.Main
    local list = main.DrawBlackList
    if type(list) ~= 'table' then
        list = {}
        main.DrawBlackList = list
    end
    if state.typeCombo == nil then state.typeCombo = 1 end
    local catalog = M.MapCatalog
    local types = catalog.types()

    -- 开关只在基本页有一处，加/移当前地图在基本页的『快速添加』『快速移除』也有，这里都不重复
    drawCurrentMap(M)

    GUI:Separator()
    GUI:AlignFirstTextHeightToWidgets(); GUI:Text('类型:')
    GUI:SameLine(0, 8)
    local items = typeList(types)
    local combo, picked = M.UITool.Combo('##blType', state.typeCombo, items, COMBO_W, #items)
    if picked then state.typeCombo = combo end
    -- 窗口窄了，只看已加入独占一行，不跟下拉挤
    local pickedNow, pickedChanged = GUI:Checkbox('只看已加入', state.onlyPicked == true)
    if pickedChanged then state.onlyPicked = pickedNow end
    if GUI:IsItemHovered() then GUI:SetTooltip('只列出已经在黑名单里的地图') end

    local set = memberSet(list)
    local rows = filteredRows(catalog, state, set)

    -- 全部类型下「本类」等于「所有副本」，一次勾掉 863 条没意义，所以这两个按钮只在选定类型时出现
    if (state.typeCombo or 1) > 1 then
        if clicked('全选本类', BTN_W, BTN_H) then bulkPick(M, rows, list, set, true) end
        GUI:SameLine(COL2)
        if clicked('取消本类', BTN_W, BTN_H) then bulkPick(M, rows, list, set, false) end
    end

    M.UITool.WithList('##blList', CONTENT_W, LIST_H, drawRows, rows, set, list)
    dim(string.format('匹配 %d 条 / 已加入 %d 个', #rows, #list))

    GUI:Separator()
    drawManual(M, state, main, list)
    GUI:Separator()
    drawClearAll(M, list)
    GUI:SetWindowSize(WIN_WIDTH, 0)
end

DrawBlackListUI.draw = function()
    local M = MuAiGuide
    local state = M.DrawBlackListUI
    if not state.open then return end
    if not M.MainUI or not M.MainUI.open then
        state.open = false
        return
    end
    M.UITool.PlaceNextToMain(M)
    GUI:SetNextWindowSize(WIN_WIDTH, 0, GUI.SetCond_Appearing)
    M.UITool.WithWindow('黑名单管理', state, drawContents, nil, M, state)
    M.SaveConfig(M.Config.MainPath, M.Config.MainFile, 'Main')
end

return DrawBlackListUI
