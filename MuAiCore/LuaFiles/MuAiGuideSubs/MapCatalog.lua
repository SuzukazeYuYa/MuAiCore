local MapCatalog = {}
-- 副本目录：地图ID(TerritoryType) -> 副本名/类型/版本。
-- 数据在 LuaFiles\Data\MapCatalog.lua（国服数据表导出），首次用到时读一次，之后常驻内存。
-- 黑名单界面靠它把裸 ID 换成副本名，也靠它按类型/名字检索。

-- 界面上手工拆出来的子类型：数据表里它们都挂在父类型下（ContentType 本来就是同一个），
-- 加载后在内存里拆一次——新类型紧跟父类型后面，匹配到的行改挂到新类型。
-- 改这里而不是改 Data 里那张表，是因为那张表是脚本导出的（勿手改），下次重新导出就白改了。
-- 高难度讨伐（极）在各资料片的叫法都不一样，只能按名字里的标记认：
-- 歼殛战 / 幻想歼灭战 / 传奇征龙战 / 梦幻歼灭战 / 诗魂战 / 幽夜歼灭战 / 孤念歼灭战 /
-- 狂想作战 / 幻耀歼灭战 / 晖光歼灭战 / 暝暗歼灭战 / 终极之战 / 上位狩猎战 / 悲惶歼灭战 /
-- 忆想歼灭战 / 幻巧战。普通版（歼灭战 / 镇魂战 / 狩猎战 / 破坏作战…）都不含这些词，不会误伤。
local HARD_TRIAL_MARKS = {
    '歼殛战', '幻想歼灭战', '传奇征龙战', '梦幻歼灭战', '诗魂战', '幽夜歼灭战', '孤念歼灭战',
    '狂想作战', '幻耀歼灭战', '晖光歼灭战', '暝暗歼灭战', '终极之战', '上位狩猎战', '悲惶歼灭战',
    '忆想歼灭战', '幻巧战',
}
local function isHardTrial(name)
    for i = 1, #HARD_TRIAL_MARKS do
        if name:find(HARD_TRIAL_MARKS[i], 1, true) then return true end
    end
    return false
end

local SPLITS = {
    { parent = '大型任务', child = '大型任务-零式',
      match = function(name) return name:find('零式', 1, true) ~= nil end },
    { parent = '讨伐歼灭战', child = '讨伐歼灭战-殛', match = isHardTrial },
}

local function indexOfType(Types, name)
    for i = 1, #Types do
        if Types[i] == name then return i end
    end
    return nil
end

local function splitTypes(Types, Rows)
    for s = 1, #SPLITS do
        local spec = SPLITS[s]
        -- 已经拆过就跳过，重复调用不会把下标再挪一遍
        if not indexOfType(Types, spec.child) then
            local parent = indexOfType(Types, spec.parent)
            if parent then
                table.insert(Types, parent + 1, spec.child)
                local child = parent + 1
                -- 插进中间会让后面所有类型的下标整体后移一位，先把行里的下标补齐
                for i = 1, #Rows do
                    local row = Rows[i]
                    if type(row[3]) == 'number' and row[3] >= child then row[3] = row[3] + 1 end
                end
                -- 再把父类型里匹配的挑出来
                for i = 1, #Rows do
                    local row = Rows[i]
                    if row[3] == parent and type(row[2]) == 'string' and spec.match(row[2]) then
                        row[3] = child
                    end
                end
            end
        end
    end
end

local function ensure()
    if MapCatalog.Rows then return MapCatalog end
    MapCatalog.Types, MapCatalog.Rows, MapCatalog.byId = {}, {}, {}
    local path = MuAiGuideRoot .. 'Data\\MapCatalog.lua'
    local ok, loaded = pcall(FileLoad, path)
    if ok and type(loaded) == 'table' and type(loaded.Rows) == 'table' and type(loaded.Types) == 'table' then
        MapCatalog.Types, MapCatalog.Rows = loaded.Types, loaded.Rows
        splitTypes(MapCatalog.Types, MapCatalog.Rows)
    else
        MapCatalog.error = not ok and tostring(loaded) or '返回结构无效'
    end
    for i = 1, #MapCatalog.Rows do
        local row = MapCatalog.Rows[i]
        if row[1] then MapCatalog.byId[row[1]] = row end
    end
    return MapCatalog
end

--- 目录全部行：{ 地图ID, 副本名, 类型索引, 版本 }
function MapCatalog.rows()
    return ensure().Rows
end

--- 类型名列表，Rows[i][3] 是这里的下标
function MapCatalog.types()
    return ensure().Types
end

--- @return table|nil { 地图ID, 副本名, 类型索引, 版本 }
function MapCatalog.rowOf(mapId)
    if type(mapId) ~= 'number' then return nil end
    return ensure().byId[mapId]
end

--- 查不到名字时返回 nil，调用方自己决定显示什么
function MapCatalog.nameOf(mapId)
    local row = MapCatalog.rowOf(mapId)
    return row and row[2] or nil
end

--- 用于界面：'妖星乱舞绝境战 (1363)'；未知地图退回 '地图 1363'
function MapCatalog.titleOf(mapId)
    if type(mapId) ~= 'number' or mapId <= 0 then return '尚未就绪' end
    local row = MapCatalog.rowOf(mapId)
    return (row and row[2] or '未知地图') .. ' (' .. mapId .. ')'
end

--- 类型名，查不到返回空串
function MapCatalog.typeOf(mapId)
    local row = MapCatalog.rowOf(mapId)
    local types = ensure().Types
    return row and (types[row[3]] or '') or ''
end

function MapCatalog.init(M)
    ensure()
    M.MapCatalog = MapCatalog
    if MapCatalog.error and M.LogError then
        M.LogError('MapCatalog', '副本目录加载失败', { path = MuAiGuideRoot .. 'Data\\MapCatalog.lua', error = MapCatalog.error })
    end
end

return MapCatalog
