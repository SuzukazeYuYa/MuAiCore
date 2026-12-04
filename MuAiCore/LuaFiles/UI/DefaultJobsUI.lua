local DefaultJobsUI = {}
local height, width = 550, 130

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
end

local function drawContents(M, state, down)
    M.UITool.WithList('##DefaultJobs', width - 20, height, drawList, M, state, down)
    GUI:SetWindowSize(width, 0)
end

DefaultJobsUI.draw = function()
    local M = MuAiGuide
    local state = M.DefaultJobsUI
    if not state.open then return end
    local down = GUI:IsMouseDown(0) and not GUI:IsMouseReleased(0)
    if not down then state.dragStartIndex, state.selectedIndex = nil, nil end
    M.UITool.PlaceNextToMain(M)
    GUI:SetNextWindowSize(width, 0, GUI.SetCond_Appearing)
    M.UITool.WithWindow('默认优先级', state, drawContents, nil, M, state, down)
    M.SaveConfig(M.Config.MainPath, M.Config.MainFile, 'Main')
end
return DefaultJobsUI
