local DmuMitigationUI = {}

local tankChoices = { '自己减伤', '自己无敌', '搭档减伤', '搭档无敌', '分摊' }
local p3Choices = { '自己减伤', '自己无敌', '搭档减伤', '搭档无敌', '分摊', '换T先吃', '换T后吃' }
local bossChoices = { 'ST', 'MT' }
local tankKeys = {
    'RevoltingRuinIII_1', 'LightingJudgment_1', 'RevoltingRuinIII_2', 'LightingJudgment_2',
    'UltimateEmbrace_1', 'WingOfDestruction', 'UltimateEmbrace_2',
    'ThunderIII_1', 'ThunderIII_2', 'ThunderIII_3', 'ThunderIII_4', 'ThunderIII_5',
    'ChaoticFlare_1', 'ChaoticFlare_2',
}
local teamKeys = {
    'Flaflare1', 'LightOfJudgment1', 'StatueDebuff2', 'LightOfJudgment2', 'Flaflare2',
    'TwinArms', 'Forsaken1', 'LightOfJudgment3', 'TwinArms2',
    'Bowbow', 'BlazeTsunami1', 'BlazeTsunami2', 'VacuumWave', 'ThunderIII_T_2',
    'ThunderIII_T_3', 'Shockwave1', 'Shockwave2', 'ThunderIII_T_4', 'Shockwave3', 'Blaze',
    'GrandCross1', 'GrandCross2', 'GrandCross3', 'UltimaUpsideDown1', 'UltimaUpsideDown2',
    'ConsecutiveUltima1', 'Flood_P5', 'MaddeningOrchestra1', 'ConsecutiveUltima2',
    'MaddeningOrchestra2', 'Forsaken1_P5', 'Forsaken2_P5',
}
local skills = {
    [19] = { '雪仇', '圣光幕帘', '圣光羽翼' }, [21] = { '雪仇', '摆脱' },
    [32] = { '雪仇', '暗黑布道' }, [37] = { '雪仇', '光之心' },
    [20] = { '牵制', '真言' }, [22] = { '牵制' }, [30] = { '牵制' },
    [34] = { '牵制' }, [39] = { '牵制' }, [41] = { '牵制' },
    [31] = { '扳手', '策动' }, [23] = { '大地神', '行吟' }, [38] = { nil, '桑巴' },
    [27] = { '混乱' }, [42] = { '混乱', '画盾' }, [25] = { '混乱' }, [35] = { '混乱', '抗死' },
}
local windows = {
    CatZDmuTankUI = {
        title = 'CatZ Dmu Mitigation Setting', config = 'DmuCatZCfg', tank = true,
        help = {
            '本插件仅为CatZ的时间轴提供减伤控制UI,',
            '如果需要对应的时间轴自行寻找CatZ的开源',
            '链接, 本插件不提供该时间轴文件.',
        },
    },
    DmuDpsUI = {
        title = 'Dmu Mitigation Setting', config = 'DmuDpsCfg',
        help = {
            '本插件暂时仅提供UI控制, 本人未制作相关减伤轴,',
            '有需要可以自行制作, 或使用其他人做好的时间轴, ',
            '本插件将尽可能的提供技术支持!',
        },
    },
}

local function roleOf(value)
    if value == 'mt' then return 'mt' end
    if value == 'ot' or value == 'st' then return 'ot' end
end

local function activePaladinProfile()
    return type(gACRSelectedProfiles) == 'table' and gACRSelectedProfiles[19] == 'RikuPLD3'
end

local function captureAssignment(cfg, p3)
    if not p3 or not activePaladinProfile() then return end
    local role, boss = roleOf(ACR_RikuPLD3_TankStance), p3.ExDeathTank
    if not role or (boss ~= 1 and boss ~= 2) then return end
    local assignment = cfg.PaladinAssignment
    if type(assignment) ~= 'table' then
        cfg.PaladinAssignment = { role = role, ExDeathTank = boss }
    elseif assignment.role ~= role or assignment.ExDeathTank ~= boss then
        assignment.role, assignment.ExDeathTank = role, boss
    end
end

local function loadAssignment(cfg, p3)
    local assignment = cfg.PaladinAssignment
    if type(assignment) ~= 'table' then return end
    local role, boss = roleOf(assignment.role), assignment.ExDeathTank
    if p3 and (boss == 1 or boss == 2) then p3.ExDeathTank = boss end
    if role and activePaladinProfile() then _G.ACR_RikuPLD3_TankStance = role end
end

local migrations = {
    StatueDebuff2 = { p = 1, team = true, Target = false, Field = false, nameCn = '传毒/踩泥', time = 118.1 },
    Flood_P5 = { p = 5, team = true, Target = false, Field = false, nameCn = '洪水/地水', time = 990.3 },
}

local function repairRows(cfg, keys, defaults, paladin)
    local repaired
    for _, key in ipairs(keys) do
        local row, default = cfg[key], defaults[key]
        if type(row) ~= 'table' then
            if row ~= nil or not migrations[key] then repaired = key end
            row = {}
            cfg[key] = row
        end
        for field, value in pairs(default) do
            if type(row[field]) ~= type(value) then
                if row[field] ~= nil or not migrations[key] then repaired = key end
                row[field] = value
            end
        end
        if paladin and type(row.Passage) ~= 'boolean' then
            if row.Passage ~= nil then repaired = key end
            row.Passage = false
        end
    end
    return repaired
end

local function drawTankRows(cfg, keys, first, last, p3, phase)
    local choices = phase == 3 and p3Choices or tankChoices
    if phase == 3 and p3 then
        GUI:AlignFirstTextHeightToWidgets()
        GUI:Text('  谁拉艾克斯迪斯')
        GUI:NextColumn()
        p3.ExDeathTank = GUI:Combo('##ExDeathTank', p3.ExDeathTank, bossChoices, #bossChoices)
        GUI:NextColumn()
    end
    for i = first, last do
        local key = keys[i]
        local row = cfg[key]
        GUI:AlignFirstTextHeightToWidgets()
        GUI:Text('  ' .. row.nameCn)
        GUI:NextColumn()
        row.value = GUI:Combo('##' .. key, row.value, choices, #choices)
        GUI:NextColumn()
    end
end

local teamFields = { 'Target', 'Field', 'Passage' }
-- 列宽的基准比例（原来按 360~480 的独立窗口写死）。内嵌进正文栏后可用宽度只有三百出头，
-- 写死宽度会让最后一列溢出被裁，所以按实际可用宽度等比缩放，列之间的比例保持不变。
local function teamColumnBase(tank)
    return { 68, 100, 80, tank and 100 or 80, 100 }
end
local function drawTeamRows(cfg, keys, first, last, jobSkills, _, tank, avail)
    local base, count = teamColumnBase(tank), 2
    for column = 1, #teamFields do
        if jobSkills[column] then count = count + 1 end
    end
    local total = 0
    for index = 1, count do total = total + (base[index] or 100) end
    local factor = (avail and avail > 0 and total > avail) and (avail / total) or 1
    for index = 1, count - 1 do
        GUI:SetColumnWidth(index - 1, math.floor((base[index] or 100) * factor))
    end
    for i = first, last do
        local key = keys[i]
        local row = cfg[key]
        GUI:AlignFirstTextHeightToWidgets()
        GUI:Text('  ' .. row.time)
        GUI:NextColumn()
        GUI:AlignFirstTextHeightToWidgets()
        GUI:Text(row.nameCn)
        GUI:NextColumn()
        for column, field in ipairs(teamFields) do
            local label = jobSkills[column]
            if label then
                row[field] = GUI:Checkbox(label .. '##' .. key, row[field])
                GUI:NextColumn()
            end
        end
    end
end

local function drawPhases(ui, cfg, keys, columns, id, border, render, context, tank)
    local first = 1
    while first <= #keys do
        local phase, last = cfg[keys[first]].p, first
        while last < #keys and cfg[keys[last + 1]].p == phase do last = last + 1 end
        GUI:Separator()
        GUI:BulletText('P' .. phase)
        GUI:Separator()
        local avail = tonumber(GUI:GetContentRegionAvailWidth()) or 0
        ui.WithColumns(columns, id, border, render, cfg, keys, first, last, context, phase, tank, avail)
        first = last + 1
    end
end

function DmuMitigationUI.init(M)
    local defaults = M.CreateDmuMigCfg()
    for key, row in pairs(migrations) do defaults[key] = row end
    local function ensure(cfg, showTank, paladin)
        local invalid = cfg ~= nil and type(cfg) ~= 'table'
        if type(cfg) ~= 'table' then cfg = M.CreateDmuMigCfg() end
        local repaired = showTank and repairRows(cfg, tankKeys, defaults)
        repaired = repairRows(cfg, teamKeys, defaults, paladin) or repaired
        if invalid or repaired then
            M.LogError('UI', '已修复损坏的妖星减伤配置', { entry = repaired })
        end
        return cfg
    end

    -- 「死刑」和「团减」互斥：同组标题只能开一个，点已展开的那个就收起。
    -- 和主界面同一套写法：点击只记待生效的 index，下一帧开头才生效，箭头和内容不会出自不同状态而闪。
    local function flushSection(state)
        if state.nextSection ~= nil then state.section, state.nextSection = state.nextSection, nil end
        state.section = state.section or 0
    end

    local function sectionHeader(state, index, label)
        local shouldOpen = state.section == index
        GUI:SetNextTreeNodeOpened(shouldOpen, GUI.SetCond_Always)
        local nowOpen = GUI:CollapsingHeader(label)
        if type(nowOpen) == 'boolean' and nowOpen ~= shouldOpen and state.nextSection == nil then
            state.nextSection = nowOpen and index or 0
        end
        return state.section == index
    end

    local function drawBody(ui, window, state, opts, skill, p3)
        local paladin, tank = skill[3] ~= nil, window.tank
        -- 换配置/换人后强制回到「团减」展开、「死刑」收起（互斥组只认 state.section 一处）
        if paladin and state.revealTeam == true then
            state.section, state.nextSection = 2, nil
            state.revealTeam = nil
        end
        flushSection(state)
        for _, line in ipairs(window.help) do GUI:TextColored(1, 1, 0, 1, line) end
        ui.DrawPresetBar(M, opts)
        local cfg = M.Config[window.config]
        if tank then
            if paladin and roleOf(ACR_RikuPLD3_TankStance) == 'ot' then
                GUI:TextColored(1, 0.8, 0, 1, '枪刃搭档需另排 P1 无敌, P3 仍为 1/4.')
            end
            if sectionHeader(state, 1, '死刑') then
                drawPhases(ui, cfg, tankKeys, 2, 'CNName and Value', false, drawTankRows, p3)
            end
        end
        if not tank or sectionHeader(state, 2, '团减') then
            if paladin then GUI:Text('羽翼: ACR 自动覆盖最多队友, 单跳后取消.') end
            local columns = 2 + (skill[1] and 1 or 0) + (skill[2] and 1 or 0) + (paladin and 1 or 0)
            drawPhases(ui, cfg, teamKeys, columns, 'TeamValue', not tank, drawTeamRows, skill, tank)
        end
    end

    -- 独立窗口版：内容画完再把窗口收到固定宽（内嵌进页里时不能改窗口尺寸）
    local function drawContents(ui, window, state, opts, skill, p3, width)
        drawBody(ui, window, state, opts, skill, p3)
        GUI:SetWindowSize(width, 0)
    end

    -- 内嵌进主界面正文栏用：不做窗口尺寸、不依赖 state.open，其余（职业校验、配置修复、
    -- 预设工具、表格）和独立窗口完全一致。
    function M.DrawDmuMitigationInline(name)
        local state, window = M[name], windows[name]
        if not state or not window then return end
        local player = TensorCore and TensorCore.mGetPlayer and TensorCore.mGetPlayer() or Player
        local job = player and player.job
        local skill, tank = job and skills[job], window.tank
        if not skill or (tank and not M.IsTank(job)) or (not tank and not M.IsDps(job)) then
            GUI:Text(tank and '当前职业没有 CatZ 坦克减伤配置.' or '当前职业没有妖星减伤配置.')
            return
        end
        local paladin, ui, config = skill[3] ~= nil, M.UITool, M.Config
        local key = window.config
        local cfg = ensure(config[key], tank, paladin)
        config[key] = cfg
        local p3 = config.DmuCfg and config.DmuCfg.P3
        if paladin then captureAssignment(cfg, p3) end
        local opts = state.presetOptions
        if not opts or opts.job ~= job then
            opts = {
                state = state, configKey = key, job = job, reserved = 'Config',
                listKey = 'DmuMitigJobConfigs', newModeKey = 'DmuMitigNewMode', indent = 20, explorer = true,
                default = M.CreateDmuMigCfg,
                afterLoad = function(loaded)
                    local fixed = ensure(loaded, tank, paladin)
                    config[key] = fixed
                    if paladin then loadAssignment(fixed, config.DmuCfg and config.DmuCfg.P3) end
                end,
            }
            state.presetOptions = opts
        end
        opts.path = config.DmuMitig .. '\\' .. job
        drawBody(ui, window, state, opts, skill, p3)
        cfg = config[key]
        if paladin then captureAssignment(cfg, p3) end
        local previousKey = key .. 'Previous'
        if M.SaveConfigJob(opts.path, 'Config.lua', cfg, config[previousKey]) then
            config[previousKey] = table.deepcopy(cfg)
        end
        local previous = config.DmuCfgPrevious and config.DmuCfgPrevious.P3
        if tank and p3 and previous and p3.ExDeathTank ~= previous.ExDeathTank then
            M.SaveConfig(config.DmuGuidePath, config.DmuGuideFile, 'DmuCfg')
        end
    end

    -- 第三栏宽度：只有骑士（PLD，带圣光羽翼这一列）需要 480，其余职业按原来的列数收窄，
    -- 不能让 DPS/其他坦克也撑到 480 在右边空一大片
    function M.DmuMitigationPaneWidth(name)
        local window = windows[name]
        if not window then return 340 end
        local player = TensorCore and TensorCore.mGetPlayer and TensorCore.mGetPlayer() or Player
        local job = player and player.job
        local skill = job and skills[job]
        if not skill then return 340 end
        local paladin = skill[3] ~= nil
        if window.tank then
            return paladin and 480 or 380
        end
        return (skill[1] and skill[2]) and 360 or 340
    end

    -- 第三栏用：在子窗口里直接画减伤表，并返回内容高度给 MainUI 撑窗口
    function M.DrawDmuMitigationPane(name)
        local y0 = tonumber(GUI:GetCursorPosY()) or 0
        M.DrawDmuMitigationInline(name)
        local y1 = tonumber(GUI:GetCursorPosY()) or y0
        return math.max(1, y1 - y0)
    end

    function M.DrawDmuMitigationUI(name)
        local state = M[name]
        if not state.open then return end
        local window = windows[name]
        local player = TensorCore and TensorCore.mGetPlayer and TensorCore.mGetPlayer() or Player
        local job = player and player.job
        local skill = skills[job]
        local tank = window.tank
        if not skill or (tank and not M.IsTank(job)) or (not tank and not M.IsDps(job)) then
            state.open = false
            return
        end
        local paladin, ui, config = skill[3] ~= nil, M.UITool, M.Config
        local key = window.config
        local cfg = ensure(config[key], tank, paladin)
        config[key] = cfg
        local p3 = config.DmuCfg and config.DmuCfg.P3
        if paladin then captureAssignment(cfg, p3) end
        local path = config.DmuMitig .. '\\' .. job
        local opts = state.presetOptions
        if not opts or opts.job ~= job then
            opts = {
                state = state, configKey = key, job = job, reserved = 'Config',
                listKey = 'DmuMitigJobConfigs', newModeKey = 'DmuMitigNewMode', indent = 20, explorer = true,
                default = M.CreateDmuMigCfg,
                afterLoad = function(loaded)
                    local fixed = ensure(loaded, tank, paladin)
                    config[key] = fixed
                    if paladin then loadAssignment(fixed, config.DmuCfg and config.DmuCfg.P3) end
                end,
            }
            state.presetOptions = opts
        end
        opts.path = path
        local width = tank and (paladin and 480 or 380) or (skill[1] and skill[2] and 360 or 340)
        ui.PlaceNextToMain(M)
        GUI:SetNextWindowSize(width, 0, GUI.SetCond_Appearing)
        ui.WithWindow(window.title, state, drawContents, nil, ui, window, state, opts, skill, p3, width)
        cfg = config[key]
        if paladin then captureAssignment(cfg, p3) end
        local previousKey = key .. 'Previous'
        if M.SaveConfigJob(path, 'Config.lua', cfg, config[previousKey]) then
            config[previousKey] = table.deepcopy(cfg)
        end
        local previous = config.DmuCfgPrevious and config.DmuCfgPrevious.P3
        if tank and p3 and previous and p3.ExDeathTank ~= previous.ExDeathTank then
            M.SaveConfig(config.DmuGuidePath, config.DmuGuideFile, 'DmuCfg')
        end
    end
end

return DmuMitigationUI
