local QRCodeUI = {}
local imageFiles = {'WeChatPayCode.png', 'AliPayCode.png'}
local imageRoot

local function drawCode(state)
    local file = imageFiles[state.type]
    if file then
        if not imageRoot then imageRoot = GetLuaModsPath() .. 'MuAiCore\\Image\\' end
        GUI:Image(imageRoot .. file, 400, 600)
    else
        state.open = false
    end
    GUI:SetWindowSize(415, 0)
end

QRCodeUI.draw = function()
    local M = MuAiGuide
    local state = M.QRCodeUI
    if not state.open then return end
    M.UITool.PlaceNextToMain(M)
    GUI:SetNextWindowSize(400, 0, GUI.SetCond_Appearing)
    M.UITool.WithWindow('Support Me', state, drawCode, nil, state)
end
return QRCodeUI
