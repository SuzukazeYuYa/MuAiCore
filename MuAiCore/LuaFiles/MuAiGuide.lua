local M = {} ---@class MuAiGuide 识别符
--[[
===========================
    MuAiGuide逻辑总脚本
===========================
]]
M.VERSION = 363
M.GlobalGuideY = nil
M.IsInit = false;
-- String 修订号独立保存，避免 353.10 被当作浮点数 353.1。
-- 主分支更新时候，需要置空，否则影响分支切换
M.STRING_REVISION = nil
--- 输出信息到控制台 
--- @param msg string
M.Debug = function(msg)
    local info = "[MuAiCore]" .. msg
    d(info)
end

local compatibilityPath = MuAiGuideRoot .. 'MuAiGuideSubs\\MinionCompatibility.lua'
--- @type Compatibility
-- FileLoad 会把整段源码作为 chunk source；宿主格式化兼容函数时可能复制超长源码。
-- loadfile 保留 @文件路径，避免全局兼容函数携带整个文件作为调试名称。
local compatibilityChunk, compatibilityError = loadfile(compatibilityPath)
local compatibility
if compatibilityChunk then
    local ok, result = pcall(compatibilityChunk)
    if ok then compatibility = result else compatibilityError = result end
end
if type(compatibility) ~= 'table' or type(compatibility.install) ~= 'function' then
    M.Debug('宿主兼容模块加载失败：' .. compatibilityPath .. '；' .. tostring(compatibilityError or '返回值无效'))
    return M
end

local installedCompatibility = compatibility.install(M)
if #installedCompatibility > 0 then
    M.Debug('宿主兼容函数缺失，已安装本地实现：' .. table.concat(installedCompatibility, ','))
end

-- 代码加载顺序
local modules = {
    'LogSystem',
    'MenuCompatibility',
    'Tools',
    'MapCatalog',
    'NetWork',
    'ArgusEvents',
    'Config',
    'Reactions',
    'Develop',
    'Drawers',
    'Events',
    'FruFastCfg',
    'FruMitigCfg',
    'GameTools',
    'MultiGuide',
    'RaidCommon',
    'RaidMgr',
    'DmuMitigationUI',
    'UIMgr',
}

M.Debug("----------------------------- 初始化开始 -----------------------------")
local loadFailures = 0
for i = 1, #modules do
    local moduleName = modules[i]
    local curPath = MuAiGuideRoot .. 'MuAiGuideSubs' .. '\\' .. moduleName .. '.lua'
    M.Debug('加载:' .. moduleName)
    local loadOk = true
    local model
    if type(M.DiagnosticCall) == 'function' then
        loadOk, model = M.DiagnosticCall('ModuleLoader', '加载基础模块', function()
            return FileLoad(curPath)
        end, { module = moduleName, path = curPath })
    else
        model = FileLoad(curPath)
    end
    if not loadOk or type(model) ~= 'table' or type(model.init) ~= 'function' then
        loadFailures = loadFailures + 1
        M.Debug('加载失败，获取到内容如下：')
        M.Debug('-----------------------')
        d(model)
        M.Debug('-----------------------')
        if type(M.Diagnostic) == 'function' then
            M.Diagnostic('ERROR', 'ModuleLoader', '基础模块加载结果无效', {
                module = moduleName,
                path = curPath,
                result = model,
                resultType = type(model),
            }, 'invalid_' .. moduleName)
        end
    else
        local initOk = true
        if type(M.DiagnosticCall) == 'function' then
            initOk = M.DiagnosticCall('ModuleLoader', '初始化基础模块', function()
                model.init(M)
            end, { module = moduleName, path = curPath })
        else
            model.init(M)
        end
        if not initOk then
            loadFailures = loadFailures + 1
        end
    end
end

if loadFailures > 0 then
    if type(M.Diagnostic) == 'function' then
        M.Diagnostic('ERROR', 'ModuleLoader', '基础模块初始化未完成', {
            failures = loadFailures,
            total = #modules,
        }, 'module_load_summary')
    end
    return M
end

local initOk = M.DiagnosticCall('Lifecycle', '执行初始化收尾', function()
    M.FruMitigation.ChangeJob()
    M.DumCfgJobChange()
    -- MUAI_UPDATE_CHANNELS_BOOTSTRAP_BEGIN
    local updateChannels = FileLoad(MuAiGuideRoot .. 'MuAiGuideSubs\\UpdateChannels.lua')
    if type(updateChannels) ~= 'table' or type(updateChannels.init) ~= 'function' then
        error('更新渠道模块加载失败，无法保留分支选择。')
    end
    updateChannels.init(M)
    -- MUAI_UPDATE_CHANNELS_BOOTSTRAP_END
    M.CheckVersion(true)
    M.GetSponsorsList()
end, { version = M.VERSION })
if not initOk then
    return M
end

M.Debug('基础模块加载完成')
M.Debug("加载副本脚本")
-- 即使副本目录读取抛错，也把候选实例交回入口关闭已排队的网络请求。
local raidCallOk, raidLoadOk, failedFiles = M.DiagnosticCall('RaidLoader', '加载副本脚本目录', M.LoadRaidScripts)
if not raidCallOk or (not raidLoadOk and not failedFiles) then
    M.Diagnostic('ERROR', 'RaidLoader', '副本脚本初始化未完成', nil, 'initial_raid_load')
    return M
end
M.Debug("副本脚本加载完成")
M.IsInit = true
M.Diagnostic('INFO', 'Lifecycle', 'MuAiGuide初始化完成', {
    version = M.VERSION,
    diagnosticPath = M.GetDiagnosticLogPath(),
}, 'guide_initialized')
M.Debug("----------------------------- 初始化完成 -----------------------------")
return M
