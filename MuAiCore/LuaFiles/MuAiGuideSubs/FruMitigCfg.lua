local FruMitigCfg = {}
-- 内置预设只列启用项和不同于默认值的坦克选项。
local meleeD1Targets = {
    'SinsMite', 'BurnishedGlory2', 'HallowedRay', 'AbsoluteZero', 'Relativity',
    'MemorySEnd', 'CrystallizeTime', 'FulgentBlade1', 'FulgentBlade2', 'FulgentBlade3',
}
local meleeField = { 'SinsMite', 'LightRampant', 'HouseOfLight', 'ShockwavePulsar', 'MornAfah1', 'Polarizing1', 'Polarizing2' }
local rangedField = {
    'BurnishedGlory1', 'DiamondDust', 'LightRampant', 'ShockwavePulsar', 'DarkLitDragonSong',
    'HallowedWings', 'FulgentBlade1', 'FulgentBlade2', 'FulgentBlade3',
}
local magicD2 = {
    Target = { 'BurnishedGlory1', 'HallowedRay', 'AbsoluteZero', 'ShellCrusher', 'DarkLitDragonSong', 'AkhMorn1', 'AkhMorn2', 'AkhMorn3' },
    Field = { 'BurnishedGlory1', 'AbsoluteZero', 'ShellCrusher', 'HallowedWings', 'Polarizing1' },
}
local magicD4 = {
    Target = { 'SinsMite', 'BurnishedGlory2', 'DiamondDust', 'LightRampant', 'Relativity',
        'MemorySEnd', 'CrystallizeTime', 'FulgentBlade1', 'FulgentBlade2', 'FulgentBlade3' },
    Field = { 'SinsMite', 'SinBound', 'AbsoluteZero', 'DarkWater', 'Polarizing1', 'Polarizing2' },
}
local meleeExtra = {
    Target = meleeD1Targets,
    Field = { 'BurnishedGlory2', 'HpOne', 'ShockwavePulsar2', 'CrystallizeTime', 'PandoraBox' },
}
local presets = {
    ['magic_d2_default.lua'] = magicD2,
    ['magic_d4_default.lua'] = magicD4,
    ['magic_pcmEx.lua'] = magicD4,
    ['magic_redmEx.lua'] = magicD2,
    ['melee_d1_default.lua'] = { Target = meleeD1Targets, Field = meleeField },
    ['melee_d2_default.lua'] = {
        Target = { 'BurnishedGlory1', 'DiamondDust', 'LightRampant', 'ShellCrusher', 'DarkLitDragonSong',
            'MornAfah2', 'AkhMorn1', 'AkhMorn2', 'AkhMorn3' },
        Field = meleeField,
    },
    ['melee_monkEx.lua'] = meleeExtra,
    ['melee_reaperEx.lua'] = meleeExtra,
    ['rdps_default_brd.lua'] = {
        Target = { 'BurnishedGlory2', 'LightRampant', 'HpOne', 'ShockwavePulsar2', 'CrystallizeTime', 'PandoraBox' },
        Field = rangedField,
    },
    ['rdps_default_dnc.lua'] = { Field = rangedField },
    ['rdps_default_mch.lua'] = {
        Target = { 'BurnishedGlory2', 'AbsoluteZero', 'ShellCrusher', 'CrystallizeTime', 'AkhMorn1', 'AkhMorn3' },
        Field = rangedField,
    },
    ['tank_mt_default.lua'] = {
        Target = { 'SinsMite', 'BurnishedGlory1', 'DiamondDust', 'LightRampant', 'AbsoluteZero', 'Relativity', 'DarkWater',
            'DarkLitDragonSong', 'CrystallizeTime', 'MornAfah2', 'FulgentBlade1', 'Polarizing1', 'AkhMorn2', 'FulgentBlade3' },
        Field = { 'SinsMite', 'BurnishedGlory2', 'SinBound', 'AbsoluteZero', 'ShockwavePulsar', 'MemorySEnd',
            'MornAfah1', 'MornAfah2', 'AkhMorn1', 'AkhMorn2', 'AkhMorn3' },
        Tank = { P1_Death2 = 4, P3_BlackRing = 3, P4_DarkestDance = 2, P4_AkhMorn1 = 3, P4_AkhMorn2 = 3, P5_Death2 = 2 },
    },
    ['tank_st_default.lua'] = {
        Target = { 'BurnishedGlory2', 'DiamondDust', 'HallowedRay', 'HouseOfLight', 'ShellCrusher', 'MemorySEnd',
            'MornAfah1', 'MornAfah2', 'AkhMorn1', 'FulgentBlade2', 'Polarizing2', 'AkhMorn3' },
        Field = { 'BurnishedGlory1', 'SinBound', 'HouseOfLight', 'Relativity', 'DarkWater', 'DarkLitDragonSong',
            'MornAfah2', 'Polarizing1', 'Polarizing2' },
        Tank = { P1_Death1 = 3, P1_Death2 = 2, P2_Open = 2, P3_DarkestDance = 3, P4_DarkestDance = 2,
            P4_AkhMorn1 = 3, P4_AkhMorn2 = 3, P5_Death2 = 2 },
    },
}
local empty = {}
local function defaultRow(info)
    local row = { p = info.p, Field = false }
    if not info.noTarget then row.Target = false end
    return row
end

local function createTankDefault()
    return {
        P1_Death1 = 1, P1_Death2 = 1, P2_Open = 1, P3_BlackRing = 1, P3_DarkestDance = 1,
        P4_DarkestDance = 1, P4_AkhMorn1 = 1, P4_AkhMorn2 = 1, P5_Death1 = 1, P5_Death2 = 1,
    }
end

local function enableColumn(config, keys, column)
    for _, key in ipairs(keys or empty) do
        local row = config[key]
        if row and row[column] ~= nil then row[column] = true end
    end
end

---@param M MuAiGuide
FruMitigCfg.init = function(M)
    M.FruMitigation = {}
    M.FruMitigation.AoeNames = {
        --- P1
        { key = "SinsMite", p = 1, name = "罪雷/罪焰", macroInfo = "开场" },
        { key = "BurnishedGlory1", p = 1, name = "光焰圆光1", macroInfo = "光焰圆光1" },
        { key = "BurnishedGlory2", p = 1, name = "光焰圆光2", macroInfo = "光焰圆光2" },
        --- P2
        { key = "DiamondDust", p = 2, name = "钻石星尘", macroInfo = "DD AOE" },
        { key = "SinBound", p = 2, name = "罪神圣", macroInfo = "DD跑圈", noTarget = true },
        { key = "HallowedRay", p = 2, name = "神圣射线", macroInfo = "激光" },
        { key = "LightRampant", p = 2, name = "光之失控", macroInfo = "光暴" },
        { key = "HouseOfLight", p = 2, name = "光之海啸", macroInfo = "最后踩塔" },
        { key = "AbsoluteZero", p = 2, name = "绝对零度", macroInfo = "狂暴读条" },
        --- P3
        { key = "HpOne", p = 3, name = "清1血", macroInfo = "清1血" },
        { key = "Relativity", p = 3, name = "时间压缩", macroInfo = "1运AOE" },
        { key = "ShockwavePulsar", p = 3, name = "罪熔毁", macroInfo = "1运中间" },
        { key = "ShellCrusher", p = 3, name = "脉冲星辰波1", macroInfo = "1运后AOE" },
        { key = "DarkWater", p = 3, name = "黑暗狂水", macroInfo = "击退分摊" },
        { key = "ShockwavePulsar2", p = 3, name = "脉冲星辰波2", macroInfo = "狂暴前AOE" },
        { key = "MemorySEnd", p = 3, name = "记忆终结", macroInfo = "狂暴读条" },
        --- P4
        { key = "DarkLitDragonSong", p = 4, name = "光暗龙诗", macroInfo = "1运AOE" },
        { key = "MornAfah1", p = 4, name = "无尽顿悟1", macroInfo = "无尽顿悟1" },
        { key = "CrystallizeTime", p = 4, name = "时间结晶", macroInfo = "二运AOE" },
        { key = "HallowedWings", p = 4, name = "神圣之翼", macroInfo = "击退", noTarget = true },
        { key = "MornAfah2", p = 4, name = "无尽顿悟2", macroInfo = "无尽顿悟2" },
        --- P5
        { key = "FulgentBlade1", p = 5, name = "光尘之剑1", macroInfo = "1地火" },
        { key = "AkhMorn1", p = 5, name = "死亡轮回1", macroInfo = "1分摊" },
        { key = "Polarizing1", p = 5, name = "星灵之剑1", macroInfo = "1挡枪" },
        { key = "PandoraBox", p = 5, name = "潘多拉盒子", macroInfo = "潘多拉" },
        { key = "FulgentBlade2", p = 5, name = "光尘之剑2", macroInfo = "2地火" },
        { key = "AkhMorn2", p = 5, name = "死亡轮回2", macroInfo = "2分摊" },
        { key = "Polarizing2", p = 5, name = "星灵之剑2", macroInfo = "2挡枪" },
        { key = "FulgentBlade3", p = 5, name = "光尘之剑3", macroInfo = "3地火" },
        { key = "AkhMorn3", p = 5, name = "死亡轮回3", macroInfo = "3分摊" },
    }
    M.FruMitigation.JobMap = {
        -- 坦克
        [19] = { '雪仇', '幕帘' }, [21] = { '雪仇', '摆脱' },
        [32] = { '雪仇', '步道' }, [37] = { '雪仇', '光心' },
        -- 近战
        [34] = { '牵制' }, [20] = { '牵制', '真言' }, [22] = { '牵制' },
        [30] = { '牵制' }, [39] = { '牵制' }, [41] = { '牵制' },
        -- 远程
        [31] = { '扳手', '策动' }, [23] = { '大地神', '行吟' }, [38] = { nil, '桑巴' },
        -- 法系
        [27] = { '混乱' }, [42] = { '混乱', '画盾' }, [25] = { '混乱' }, [35] = { '混乱', '抗死' },
    }
    local mitigation = M.FruMitigation
    -- 共用轴可能同时继承两条坦克轴。只允许当前职业读取自己的减伤方案。
    mitigation.TankForJob = function(job)
        local player = Player
        if not player or player.job ~= job or not M.IsTank(job) then return nil end
        local cfg = M.Config and M.Config.FruMitigation
        if type(cfg) == 'table' and type(cfg.Tank) == 'table' then return cfg.Tank end
    end

    mitigation.LoadDefault = function(job)
        if job == nil and Player then job = Player.job end
        local config = { AutoLB1 = false, AutoLB2 = false }
        for _, info in ipairs(mitigation.AoeNames) do
            config[info.key] = defaultRow(info)
        end
        if job ~= nil and M.IsTank(job) then config.Tank = createTankDefault() end
        return config
    end

    mitigation.ChangeJob = function()
        local player = Player
        local job = player and player.job
        if not job or player.type ~= 1 then return end
        local jobName = M.GetJobNameById(job)
        if not jobName then return end
        local path = M.Config.FruMitigationPath .. '\\' .. jobName
        local file = M.Config.FruMitigationFile
        local config = M.LoadConfig(path, file, mitigation.LoadDefault(job))
        M.Config.FruMitigation = config
        M.Config.FruMitigationPrevious = table.deepcopy(config)
        M.Config.FruMitigationCustomList = M.LoadFileList(path, { file })
        M.Config.FruMitigationCustomListIndex = 1
    end

    local function loadPreset(preset)
        local job = Player and Player.job
        local config = mitigation.LoadDefault(job)
        if not preset then return config end
        enableColumn(config, preset.Target, 'Target')
        -- 镰刀只有牵制，旧预设里的团减开关对它无效。
        if job ~= 39 then enableColumn(config, preset.Field, 'Field') end
        if preset.Tank then
            config.Tank = config.Tank or createTankDefault()
            for key, value in pairs(preset.Tank) do config.Tank[key] = value end
        end
        return config
    end

    mitigation.LoadDefaultByName = function(fileName)
        local preset = presets[fileName]
        if not preset then M.InfoNoLog('读取默认配置失败, 已关闭全部开关.') end
        M.Config.FruMitigation = loadPreset(preset)
    end

    -- 只补指定技能，保留先前选好的另一项和坦克设置。
    mitigation.LoadDefaultByNameEx = function(fileName, isTarget)
        local config = loadPreset(presets[fileName])
        local current = M.Config.FruMitigation
        if type(current) ~= 'table' then
            current = mitigation.LoadDefault()
            M.Config.FruMitigation = current
        end
        local column = isTarget and 'Target' or 'Field'
        for _, info in ipairs(mitigation.AoeNames) do
            local key = info.key
            local row = current[key]
            if type(row) ~= 'table' then
                row = defaultRow(info)
                current[key] = row
            end
            if info.noTarget then row.Target = nil end
            row[column] = config[key][column]
        end
    end
end
return FruMitigCfg
