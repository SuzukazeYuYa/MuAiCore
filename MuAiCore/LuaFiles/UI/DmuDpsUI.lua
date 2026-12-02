local DmuDpsUI = {}
local wide = 350
local key2 = {
    'Flaflare1',
    'LightOfJudgment1',
    'StatueDebuff2',
    'LightOfJudgment2',
    'Flaflare2',
    'TwinArms',
    'Forsaken1',
    'LightOfJudgment3',
    'TwinArms2',
    'Bowbow',
    'BlazeTsunami1',
    'BlazeTsunami2',
    'VacuumWave',
    'ThunderIII_T_2',
    'ThunderIII_T_3',
    'Shockwave1',
    'Shockwave2',
    'ThunderIII_T_4',
    'Shockwave3',
    'Blaze',
    'GrandCross1',
    'GrandCross2',
    'GrandCross3',
    'UltimaUpsideDown1',
    'UltimaUpsideDown2',
    'ConsecutiveUltima1',
    'Flood_P5',
    'MaddeningOrchestra1',
    'ConsecutiveUltima2',
    'MaddeningOrchestra2',
    'Forsaken1_P5',
    'Forsaken2_P5',
}
local jobMap = {
    --- Melee
    [34] = { "牵制" },
    [20] = { "牵制", "真言" },
    [22] = { "牵制" },
    [30] = { "牵制" },
    [39] = { "牵制" },
    [41] = { "牵制" },
    --- Range
    [31] = { "扳手", "策动", },
    [23] = { "大地神", "行吟", },
    [38] = { nil, "桑巴" },
    --- Magic
    [27] = { "混乱" },
    [42] = { "混乱", "画盾" },
    [25] = { "混乱", },
    [35] = { "混乱", "抗死" },
}

-- Config.lua predates these two team-mitigation rows. Keep the migration local
-- to this UI and fill only fields that are absent from the active config.
local teamMitigationDefaults = {
    StatueDebuff2 = {
        p = 1,
        team = true,
        Target = false,
        Field = false,
        nameCn = '传毒/踩泥',
        time = 118.1,
    },
    Flood_P5 = {
        p = 5,
        team = true,
        Target = false,
        Field = false,
        nameCn = '洪水/地水',
        time = 990.3,
    },
}

local ensureTeamMitigationConfig = function(M, config)
    if config == nil then
        config = M.CreateDmuMigCfg()
    end
    assert(type(config) == 'table', 'Dmu mitigation config must be a table')
    for key, defaultConfig in pairs(teamMitigationDefaults) do
        local currentConfig = config[key]
        if currentConfig == nil then
            currentConfig = {}
            config[key] = currentConfig
        else
            assert(type(currentConfig) == 'table', 'Dmu mitigation entry must be a table: ' .. key)
        end
        if currentConfig.p == nil then
            currentConfig.p = defaultConfig.p
        end
        if currentConfig.team == nil then
            currentConfig.team = defaultConfig.team
        end
        if currentConfig.Target == nil then
            currentConfig.Target = defaultConfig.Target
        end
        if currentConfig.Field == nil then
            currentConfig.Field = defaultConfig.Field
        end
        if currentConfig.nameCn == nil then
            currentConfig.nameCn = defaultConfig.nameCn
        end
        if currentConfig.time == nil then
            currentConfig.time = defaultConfig.time
        end
    end
    return config
end

local singleLine = false
local newFileName = ""
local fileListIndex = 1

DmuDpsUI.draw = function()
    local M = MuAiGuide
    if not M.DmuDpsUI.open then
        return
    end
    local player = TensorCore and TensorCore.mGetPlayer and TensorCore.mGetPlayer() or Player
    local job = player and player.job
    if not M.IsDps(job) then
        M.DmuDpsUI.open = false
        return
    end
    M.Config.DmuDpsCfg = ensureTeamMitigationConfig(M, M.Config.DmuDpsCfg)
    local jobValue = jobMap[job]
    local fileList = M.Config.DmuMitigJobConfigs
    local filePath = M.Config.DmuMitig .. '\\' .. job
    GUI:SetNextWindowPos(M.MainUI.uiPos.x, M.MainUI.uiPos.y)
    GUI:SetNextWindowSize(wide, 0, GUI.SetCond_Appearing)
    if jobValue[1] == nil or jobValue[2] == nil then
        singleLine = true
        wide = 340
    else
        singleLine = false
        wide = 360
    end
    M.DmuDpsUI.visible, M.DmuDpsUI.open = GUI:Begin("Dmu Mitigation Setting", M.DmuDpsUI.open)
    if M.DmuDpsUI.visible then
        GUI:TextColored(1, 1, 0, 1, '本插件暂时仅提供UI控制，本人未制作相关减伤轴,')
        GUI:TextColored(1, 1, 0, 1, '有需要可以自行制作, 或使用其他人做好的时间轴, ')
        GUI:TextColored(1, 1, 0, 1, '本插件将尽可能的提供技术支持!')
        ------------------------------------------------
        GUI:AlignFirstTextHeightToWidgets()
        GUI:BulletText('配置文件工具')
        GUI:SameLine(0, 60)
        GUI:Button('打开存档位置', 150, 22)
        if GUI:IsItemClicked(0) then
            if (not FolderExists(filePath)) then
                FolderCreate(filePath)
            end
            local cmd = string.format('explorer "%s"', filePath)
            local handle = io.popen(cmd)
            if handle then
                handle:close()
            end
        end
        if M.Config.DmuMitigNewMode then
            GUI:Dummy(20, 0)
            GUI:SameLine(0, 0)
            M.UITool.AddLabel("新配置名：", false)
            GUI:PushItemWidth(200)
            local havaSame = false
            local NewFileName, NewFileNameChanged = GUI:InputText("##NewFileName", newFileName, GUI.InputTextFlags_CharsNoBlank)
            if NewFileNameChanged then
                local fileName = NewFileName
                if M.ContainsIgnoreCase(fileList, fileName)
                        or string.lower(fileName) == "guideconfig"
                        or not M.IsValidConfigName(NewFileName)
                then
                    GUI:TextColored(1, 0, 0, 1, "已存在该名称文件或者名称不合法,无法创建!")
                    havaSame = true
                else
                    newFileName = NewFileName
                end
            end
            GUI:PopItemWidth()
            GUI:Dummy(20, 0)
            GUI:SameLine(0, 0)
            GUI:Button("确认", 100, 20)
            if GUI:IsItemClicked(0) then
                if not havaSame and M.IsValidConfigName(newFileName) then
                    if M.SaveFileConfig(filePath, newFileName, M.Config.DmuDpsCfg) then
                        M.Config.DmuMitigNewMode = false
                        if newFileName ~= fileList[fileListIndex] then
                            table.insert(fileList, newFileName)
                        end
                    end
                else
                    M.ShowMsgUI(3, { "已存在该名称文件或者名称不合法,无法创建!" })
                end
            end
            GUI:SameLine()
            GUI:Button("取消", 100, 20)
            if GUI:IsItemClicked(0) then
                newFileName = fileList[fileListIndex]
                M.Config.DmuMitigNewMode = false
            end
        else
            GUI:Dummy(20, 0)
            GUI:SameLine(0, 0)
            GUI:PushItemWidth(300)
            local configIndex, configIndexChange = GUI:Combo("##configIndex", fileListIndex, fileList, 30)
            if configIndexChange then
                fileListIndex = configIndex
                newFileName = fileList[fileListIndex]
            end
            GUI:PopItemWidth()
            if fileListIndex == 1 then
                GUI:Dummy(20, 0)
                GUI:SameLine(0, 0)
                GUI:Button("新建配置", 90, 20)
                if GUI:IsItemClicked(0) then
                    newFileName = ""
                    M.Config.DmuMitigNewMode = true
                end
            else
                GUI:Dummy(20, 0)
                GUI:SameLine(0, 0)
                GUI:Button("加载此配置", 90, 20)
                if GUI:IsItemClicked(0) then
                    local fileName = fileList[fileListIndex]
                    local defCfg = M.CreateDmuMigCfg()
                    M.Config.DmuDpsCfg = M.LoadFileConfig(filePath, fileName, defCfg)
                    M.Config.DmuDpsCfg = ensureTeamMitigationConfig(M, M.Config.DmuDpsCfg)
                end
                GUI:SameLine()
                GUI:Button("新建配置", 90, 20)
                if GUI:IsItemClicked(0) then
                    newFileName = ""
                    M.Config.DmuMitigNewMode = true
                end
                GUI:SameLine()
                GUI:Button("保存到此配置", 100, 20)
                if GUI:IsItemClicked(0) then
                    M.SaveFileConfig(filePath, newFileName, M.Config.DmuDpsCfg)
                end
            end
        end

        --GUI:Separator()
        ------------------------------------------------
        local curP = 0

        if singleLine then
            GUI:Columns(3, 'TeamValue', true)
            GUI:SetColumnWidth(0, 68)
            GUI:SetColumnWidth(1, 100)
            GUI:SetColumnWidth(2, 80)
        else
            GUI:Columns(4, 'TeamValue', true)
            GUI:SetColumnWidth(0, 68)
            GUI:SetColumnWidth(1, 100)
            GUI:SetColumnWidth(2, 80)
            GUI:SetColumnWidth(3, 80)
        end
        for i = 1, #key2 do
            local curConfig = M.Config.DmuDpsCfg[key2[i]]
            if curP ~= curConfig.p then
                GUI:Columns(1)
                GUI:Separator()
                GUI:BulletText('P' .. curConfig.p)
                GUI:Separator()
                if singleLine then
                    GUI:Columns(3)
                    GUI:SetColumnWidth(0, 68)
                    GUI:SetColumnWidth(1, 100)
                    GUI:SetColumnWidth(2, 80)
                else
                    GUI:Columns(4)
                    GUI:SetColumnWidth(0, 68)
                    GUI:SetColumnWidth(1, 100)
                    GUI:SetColumnWidth(2, 80)
                    GUI:SetColumnWidth(3, 80)
                end
                curP = curConfig.p
            end
            GUI:AlignFirstTextHeightToWidgets()
            GUI:Text('  ' .. curConfig.time)
            GUI:NextColumn()
            GUI:AlignFirstTextHeightToWidgets()
            GUI:Text(curConfig.nameCn)
            GUI:NextColumn()
            if jobValue[1] ~= nil then
                curConfig.Target = GUI:Checkbox(jobValue[1] .. "##" .. key2[i], curConfig.Target)
                GUI:NextColumn()
            end
            if jobValue[2] ~= nil then
                curConfig.Field = GUI:Checkbox(jobValue[2] .. "##" .. key2[i], curConfig.Field)
                GUI:NextColumn()
            end
        end
    end
    GUI:SetWindowSize(wide, 0)
    if M.SaveConfigJob(filePath, 'Config.lua', M.Config.DmuDpsCfg, M.Config.DmuDpsCfgPrevious) then
        M.Config.DmuDpsCfgPrevious = table.deepcopy(M.Config.DmuDpsCfg)
    end
    GUI:End()
end
return DmuDpsUI
