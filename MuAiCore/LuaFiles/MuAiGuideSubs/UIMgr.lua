local UIMgr = {}

local function finishScope(close, fn, ...)
    local ok, a, b, c, d = pcall(fn, ...)
    close()
    if not ok then error(a, 0) end
    return a, b, c, d
end

local function popWidth() GUI:PopItemWidth() end
local function popTree() GUI:TreePop() end
local function resetColumns() GUI:Columns(1) end
local function endWindow() GUI:End() end
local function endList() GUI:ListBoxFooter() end

local function positionReady(pos)
    return type(pos) == 'table' and type(pos.x) == 'number' and type(pos.y) == 'number'
            and math.abs(pos.x) < math.huge and math.abs(pos.y) < math.huge
end

local function clicked(label, width, height)
    GUI:Button(label, width, height)
    return GUI:IsItemClicked(0)
end

local function indent(width)
    if width and width > 0 then
        GUI:Dummy(width, 0)
        GUI:SameLine(0, 0)
    end
end

local function findPreset(list, name)
    if not name then return end
    name = name:lower()
    for i, entry in ipairs(list) do
        if entry:lower() == name then return i end
    end
end

local function openFolder(M, path)
    if not FolderExists(path) then FolderCreate(path) end
    local handle, err = io.popen('explorer "' .. path .. '"')
    if handle then
        local ok
        ok, err = handle:close()
        if ok then return end
    end
    if M.LogError then M.LogError('UI', '无法打开存档位置', { path = path, error = err }) end
end

local presetError = '已存在该名称文件或者名称不合法,无法创建!'

local function validPreset(M, name, reserved, list)
    return type(name) == 'string' and M.IsValidConfigName(name)
            and name:lower() ~= reserved:lower() and not findPreset(list, name)
end

function UIMgr.setupTools(M)
    local ui = {}
    M.UITool = ui

    function ui.WithWidth(width, fn, ...)
        GUI:PushItemWidth(width)
        return finishScope(popWidth, fn, ...)
    end

    function ui.WithTree(label, opened, fn, ...)
        if opened ~= nil then GUI:SetNextTreeNodeOpened(opened, GUI.SetCond_Always) end
        if GUI:TreeNode(label) then return finishScope(popTree, fn, ...) end
    end

    function ui.WithColumns(count, id, border, fn, ...)
        GUI:Columns(count, id, border)
        return finishScope(resetColumns, fn, ...)
    end

    function ui.WithWindow(name, state, fn, flags, ...)
        local visible, open, drawWhenClipped
        if type(flags) == 'table' then drawWhenClipped, flags = flags.drawWhenClipped, flags.flags end
        if flags == nil then visible, open = GUI:Begin(name, state.open)
        else visible, open = GUI:Begin(name, state.open, flags) end
        state.visible = visible
        if open ~= nil then state.open = open end
        if visible or drawWhenClipped then return finishScope(endWindow, fn, ...) end
        endWindow()
    end

    function ui.WithList(label, width, height, fn, ...)
        if GUI:ListBoxHeader(label, width, height) then return finishScope(endList, fn, ...) end
    end

    function ui.PlaceNextToMain(guide)
        local pos = guide.MainUI and guide.MainUI.uiPos
        if positionReady(pos) then GUI:SetNextWindowPos(pos.x, pos.y) end
    end

    function ui.AddLabel(label, normal, space)
        GUI:AlignFirstTextHeightToWidgets()
        if normal then GUI:Text(label) else GUI:BulletText(label) end
        GUI:SameLine(space or 0, 0)
    end

    function ui.Combo(label, value, items, width, ...)
        if width then return ui.WithWidth(width, GUI.Combo, GUI, label, value, items, ...) end
        return GUI:Combo(label, value, items, ...)
    end

    function ui.Checkbox(label, value)
        return GUI:Checkbox(label, value == true)
    end

    function ui.Tooltip(text)
        if GUI:IsItemHovered() then GUI:SetTooltip(text) end
    end

    local function editColor(label, color)
        color.r, color.g, color.b, color.a = GUI:ColorEdit4(label, color.r, color.g, color.b, color.a,
                GUI.ColorEditMode_NoInputs)
    end

    function ui.ColorRow(label, color, width)
        if width then return ui.WithWidth(width, editColor, label, color) end
        return editColor(label, color)
    end

    -- 输入草稿和校验提示保留至输入修正，配置只接收成功解析的值。
    function ui.CsvInput(state, key, label, value, parse, width)
        local edit = state[key]
        if not edit or edit.source ~= value then
            edit = { source = value, text = value or '' }
            state[key] = edit
        end
        local text, changed
        if width then
            text, changed = ui.WithWidth(width, GUI.InputText, GUI, label, edit.text, GUI.InputTextFlags_CharsNoBlank)
        else
            text, changed = GUI:InputText(label, edit.text, GUI.InputTextFlags_CharsNoBlank)
        end
        local result
        if changed then
            edit.text = text
            local reason
            result, reason = parse(text)
            if result ~= nil then edit.error = nil else edit.error = reason or '输入格式不正确' end
        end
        if edit.error then GUI:TextColored(1, 0, 0, 1, edit.error) end
        return result, changed and result ~= nil
    end

    function ui.DrawPresetBar(guide, opts)
        local config = guide.Config
        local state = opts.state.preset
        if not state then state = {}; opts.state.preset = state end
        local indexOwner, indexKey = state, 'index'
        if opts.indexKey then indexOwner, indexKey = config, opts.indexKey end
        local modeOwner, modeKey = state, 'creating'
        if opts.newModeKey then modeOwner, modeKey = config, opts.newModeKey end
        if state.job ~= nil and state.job ~= opts.job then
            indexOwner[indexKey], modeOwner[modeKey] = 1, false
            state.draft, state.list, state.error = nil, nil, nil
        end
        state.job = opts.job

        local list = config[opts.listKey]
        if type(list) ~= 'table' or list[1] == nil then
            list = { 'None' }
            config[opts.listKey] = list
        end
        local index = indexOwner[indexKey] or 1
        if state.list and state.list ~= list then index = findPreset(list, state.list[index]) or 1 end
        if not list[index] then index = 1 end
        indexOwner[indexKey], state.list = index, list

        if opts.explorer then
            GUI:AlignFirstTextHeightToWidgets()
            GUI:BulletText('配置文件工具')
            GUI:SameLine(0, 60)
            if clicked('打开存档位置', 150, 22) then openFolder(guide, opts.path) end
        end
        indent(opts.indent)
        if modeOwner[modeKey] then
            ui.AddLabel('新配置名：', false)
            local text, changed = ui.WithWidth(200, GUI.InputText, GUI, '##NewFileName', state.draft or '',
                    GUI.InputTextFlags_CharsNoBlank)
            if changed then
                state.draft = text
                state.error = not validPreset(guide, text, opts.reserved, list)
            end
            indent(opts.indent)
            if clicked('确认', 100, 20) then
                local name = state.draft
                state.error = not validPreset(guide, name, opts.reserved, list)
                if state.error then
                    if opts.onInvalid then opts.onInvalid(presetError) else guide.ShowMsgUI(3, { presetError }) end
                elseif guide.SaveFileConfig(opts.path, name, config[opts.configKey]) then
                    list[#list + 1] = name
                    indexOwner[indexKey], modeOwner[modeKey] = #list, false
                    state.draft, state.error = nil, nil
                end
            end
            GUI:SameLine()
            if clicked('取消', 100, 20) then
                modeOwner[modeKey], state.draft, state.error = false, nil, nil
            end
            if state.error then GUI:TextColored(1, 0, 0, 1, presetError) end
            return
        end

        local selection, changed = ui.Combo('##configIndex', index, list, 300, opts.rows or 30)
        if changed and list[selection] then index, indexOwner[indexKey] = selection, selection end
        local name = index > 1 and list[index] or nil
        indent(opts.indent)
        if name then
            if clicked('加载此配置', 90, 20) then
                local loaded = guide.LoadFileConfig(opts.path, name, opts.default())
                config[opts.configKey] = loaded
                if opts.afterLoad then opts.afterLoad(loaded) end
            end
            GUI:SameLine()
        end
        if clicked('新建配置', 90, 20) then
            modeOwner[modeKey], state.draft, state.error = true, nil, nil
        end
        if name then
            GUI:SameLine()
            if clicked('保存到此配置', 100, 20) then
                if name:lower() == opts.reserved:lower() then
                    guide.ShowMsgUI(3, { presetError })
                else
                    guide.SaveFileConfig(opts.path, name, config[opts.configKey])
                end
            end
        end
    end
end

function UIMgr.init(M)
    UIMgr.setupTools(M)
    M.UIMap, M.UINames = {}, {}
    function M.LoadUI(isReload)
        if isReload and M.UpdateFilesBusy and M.UpdateFilesBusy() then return false end
        local path = MuAiGuideRoot .. 'UI'
        local fileNames = FolderList(path)
        if type(fileNames) ~= 'table' then
            if M.LogError then M.LogError('UI', '无法读取界面目录', { path = path }) end
            return false
        end
        local map, names = {}, {}
        for _, fileName in pairs(fileNames) do
            local name = type(fileName) == 'string' and fileName:match('^([^/\\]+)%.lua$')
            if name then
                local ok, module = pcall(FileLoad, path .. '\\' .. fileName)
                if ok and type(module) == 'table' and type(module.draw) == 'function' then
                    M[name] = M[name] or { open = false, visible = false }
                    map[name], names[#names + 1] = module, name
                elseif M.LogError then
                    M.LogError('UI', '加载界面失败', { window = name, error = not ok and tostring(module) or nil })
                end
            end
        end
        M.UIMap, M.UINames = map, names
        if M.MainUI and not positionReady(M.MainUI.uiPos) then M.MainUI.uiPos = {} end
        return true
    end

    M.LoadUI()
    local lastRefresh
    function M.DrawUIs()
        if M.Develop.UIRefresh then
            local now = Now()
            if not lastRefresh or now < lastRefresh or now - lastRefresh >= 500 then
                lastRefresh = now
                M.LoadUI(true)
            end
        else
            lastRefresh = nil
        end
        local allClosed = true
        local modules = M.UIMap
        for _, name in ipairs(M.UINames) do
            local state = M[name]
            allClosed = allClosed and state ~= nil and state.open == false
            if state and state.open then
                local ok, err = pcall(modules[name].draw)
                if not ok then
                    state.open, state.visible = false, false
                    if M.LogError then M.LogError('UI', '绘制界面失败：' .. tostring(err), { window = name }) end
                end
            end
        end
        if not allClosed and M.MainUI and not M.MainUI.open then M.CloseAllUI({ 'MsgUI' }) end
    end

    --- 弹窗类型 1 为确认/取消，2 为更新，3 为单确认。
    function M.ShowMsgUI(kind, lines, onOKClick, onCancelClick, okText, cancelText)
        local state = M.MsgUI
        state.Type, state.MsgTable, state.open = kind, lines, true
        state.OnOkClick, state.OnCancelClick = onOKClick, onCancelClick
        state.OkText, state.CancelText = okText, cancelText
    end

    function M.ShowQRCodeUI(showType)
        M.QRCodeUI.type = showType
        M.OpenUI('QRCodeUI')
    end

    function M.OpenUI(name) M[name].open = true end
    function M.CloseUI(name) M[name].open = false end

    function M.CloseAllUI(except)
        for _, name in ipairs(M.UINames) do
            if not except or not table.contains(except, name) then M[name].open = false end
        end
    end
end

return UIMgr
