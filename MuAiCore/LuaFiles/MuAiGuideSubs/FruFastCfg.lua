local FruFastCfg = {}

-- 只列与主配置默认值不同的规则，切换攻略时保留当前绘图开关。
local mgl = {
    ApocalypseType = 1,
    CrystallizeTimeKnockBack = 2,
    DarkLightWingsType = 1,
    DarkLightWingsTakeTowerType = 2,
}

local japan = {
    PosInfo = { 'C', '2', 'B', '1', 'A', '4', 'D', '3' },
    JobPos = { 'ST', 'D2', 'H2', 'D4', 'MT', 'D3', 'H1', 'D1' },
    ProteanType = 2,
    FruUtopainSkyPosInfo = { 'D4', 'D2', 'H2', 'ST', 'MT', 'D3', 'H1', 'D1' },
    CatchTwoUp = { 'H1', 'H2', 'ST', 'MT' },
    FruLightFireDir = 2,
    FruLightFireRestPos = { '1', '2', '3', '4' },
    TakeTowerType = 3,
    DDChangeType = 2,
    DDGroupType = 2,
    DDRunType = 2,
    MirrorPosMelee1 = { 'MT', 'D1', 'D2', 'ST' },
    MirrorPosRange = { 'H2', 'D4', 'D3', 'H1' },
    MirrorSameDistanceType = 2,
    FruLightRampantOrder = { 'H1', 'H2', 'MT', 'ST', 'D1', 'D2', 'D3', 'D4' },
    FruLightRampantDropType = 2,
    UltimateRelativityType = 2,
    ApocalypseGroupType = 3,
    ApocalypseType = 1,
    DarkLitOrder = { 'H1', 'H2', 'MT', 'ST', 'D1', 'D2', 'D3', 'D4' },
    DarkLitChangeType = 2,
    CrystallizeTimePriority = { 'H1', 'MT', 'ST', 'D1', 'D2', 'D3', 'D4', 'H2' },
    CrystallizeTimeBuffType = 2,
    CrystallizeTimeKnockCType = 1,
    DarkLightWingsType = 1,
    DarkLightWingsTakeTowerType = 2,
}

local mlm = {
    CatchTwoUp = { 'MT', 'ST', 'D3', 'D4' },
    CatchTwoDown = { 'D1', 'D2', 'H1', 'H2' },
    FruLightFirePriority = { 'MT', 'ST', 'H1', 'H2', 'D1', 'D2', 'D3', 'D4' },
    TakeTowerType = 1,
    MirrorPosMelee1 = { 'ST', 'D2', 'D1', 'MT' },
    ApocalypseGroupType = 2,
    CrystallizeTimePriority = { 'MT', 'ST', 'H1', 'H2', 'D1', 'D2', 'D3', 'D4' },
    CrystallizeTimeType = 2,
    CrystallizeTimeKnockBack = 2,
    CrystallizeTimeKnockCType = 1,
    CrystallizeMark = { D = 1, B = 2, ['3'] = 3, ['4'] = 4 },
    DarkLightWingsType = 1,
}

local drawingOptions = { 'drawAknMorn', 'drawShit', 'drawWinLight', 'drawWinPolarizing' }
local function applyPreset(M, delta, message)
    local config = M.CreateFruDefaultCfg()
    for key, value in pairs(delta) do
        config[key] = type(value) == 'table' and table.deepcopy(value) or value
    end
    for _, key in ipairs(drawingOptions) do
        config[key] = M.Config.FruCfg[key]
    end
    M.Config.FruCfg = config
    M.InfoNoLog(message)
end

---@param M MuAiGuide
FruFastCfg.init = function(M)
    M.FastFruMgl = function() applyPreset(M, mgl, '已切换为莫古力&MMW攻略默认配置.') end
    M.FastFruJapanConfig = function() applyPreset(M, japan, '已切换为日基攻略默认配置.') end
    M.FastFruMLM = function() applyPreset(M, mlm, '已切换到莫灵喵默认设置, 请根据组内情况调整可选配置.') end
end

return FruFastCfg
