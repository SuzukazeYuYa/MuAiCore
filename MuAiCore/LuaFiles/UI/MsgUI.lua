local MsgUI = {}
local measureWindow, backgroundWindow = {}, {}
local source, lines

local function messageLines(message)
    if source ~= message then
        local parsed = {}
        for i, value in ipairs(message) do
            local text = tostring(value)
            local indented = text:sub(1, 4) == 'Tab|'
            parsed[i] = {text = indented and text:sub(5) or text, indented = indented}
        end
        source, lines = message, parsed
    end
    return lines
end

local function choose(state, label, callback, interactive)
    GUI:Button(label, 100, 25)
    if interactive and GUI:IsItemClicked(0) then
        state.open = false
        if callback then callback() end
    end
end

local function drawMessage(M, state, text, interactive)
    GUI:Text('                 MuAiGuide提示'); GUI:Separator()
    local spacing = #text == 1 and 10 or 5
    GUI:Dummy(0, spacing)
    for _, row in ipairs(text) do
        if row.indented then GUI:Dummy(20, 0); GUI:SameLine() end
        GUI:TextWrapped(row.text)
    end
    GUI:Dummy(0, spacing); GUI:Separator(); GUI:Dummy(0, 1)
    local okText, cancelText = state.OkText or '确认', state.CancelText or '取消'
    if state.Type == 1 then
        GUI:Dummy(30, 0); GUI:SameLine()
        choose(state, okText, state.OnOkClick, interactive)
        GUI:SameLine(0, 22); GUI:Dummy(35, 25); GUI:SameLine()
        choose(state, cancelText, state.OnCancelClick, interactive)
    elseif state.Type == 2 then
        GUI:Button('详细日志', 100, 25)
        if interactive and GUI:IsItemClicked(0) then
            -- MUAI_INSTALLER_V4_LOG_LINK: io.popen('start ' .. M.GetUpdateLogUrl())
            local handle, err = io.popen('start "" "' .. M.GetUpdateLogUrl() .. '"')
            local closed
            if handle then closed, err = handle:close() end
            if not closed then M.LogError('UI', '打开网页失败', {link = '更新日志', error = err}) end
        end
        GUI:SameLine(0, 15); GUI:Button('更新', 100, 25)
        if interactive and GUI:IsItemClicked(0) then
            M.CloseAllUI()
            M.ForceUpdate()
        end
        GUI:SameLine(0, 15)
        choose(state, cancelText, state.OnCancelClick, interactive)
    else
        GUI:Dummy(0, 25); GUI:SameLine(117)
        choose(state, okText, state.OnOkClick, interactive)
    end
    GUI:Dummy(0, 0.5)
end

local function measure(M, state, text)
    drawMessage(M, state, text, false)
    local _, height = GUI:GetWindowSize()
    measureWindow.height = height
end

local function drawTop(M, state, text)
    drawMessage(M, state, text, true)
    GUI:SetWindowFocus('MuAiMsgBoxBgWindow')
    GUI:SetWindowFocus('MuAiMsgBoxTopWindow')
end

local function emptyWindow() end

MsgUI.draw = function()
    local M = MuAiGuide
    local state = M.MsgUI
    if not state.open or type(state.MsgTable) ~= 'table' then return end
    local text = messageLines(state.MsgTable)
    local screenWidth, screenHeight = GUI:GetScreenSize()
    local tools = M.UITool
    GUI:SetNextWindowPos(-9999, -9999, GUI.SetCond_Always)
    GUI:SetNextWindowSize(350, 0, GUI.SetCond_Always)
    measureWindow.open, measureWindow.height = true, 0
    tools.WithWindow('居中使用的隐藏窗口', measureWindow, measure,
            { flags = GUI.WindowFlags_NoInputs, border = false }, M, state, text)

    GUI:SetNextWindowPos(0, 0, GUI.SetCond_Always)
    GUI:SetNextWindowSize(screenWidth, screenHeight, GUI.SetCond_Appearing)
    local flags = GUI.WindowFlags_NoTitleBar + GUI.WindowFlags_NoMove + GUI.WindowFlags_NoScrollbar + GUI.WindowFlags_NoCollapse
    backgroundWindow.open = true
    -- 遮罩层用调色板的 overlayBg（半透明黑，弹窗时压暗画面），并负责挡住鼠标；
    -- 必须显式覆盖调色板的 windowBg，否则内层压入的不透明深色会把画面盖住。
    -- 整屏遮罩不要描边，否则屏幕四边会出现一圈线。
    local ok, err = pcall(tools.WithWindow, 'MuAiMsgBoxBgWindow', backgroundWindow, emptyWindow,
            { flags = flags, colors = { windowBg = tools.Theme.overlayBg }, border = false })
    if not ok then error(err, 0) end

    GUI:SetNextWindowPos((screenWidth - 350) / 2, (screenHeight - measureWindow.height) / 2 - 50, GUI.SetCond_Always)
    GUI:SetNextWindowSize(350, 0, GUI.SetCond_Appearing)
    local topOk, topErr = pcall(tools.WithWindow, 'MuAiMsgBoxTopWindow', state, drawTop,
            flags + GUI.WindowFlags_NoResize, M, state, text)
    if not topOk then error(topErr, 0) end
end
return MsgUI
