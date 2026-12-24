local MapCatalog = {}
-- 副本目录：地图ID(TerritoryType) -> 副本名/类型/版本。
-- 数据在 LuaFiles\Data\MapCatalog.lua（国服数据表导出），首次用到时读一次，之后常驻内存。
-- 黑名单界面靠它把裸 ID 换成副本名，也靠它按类型/名字检索。

local function ensure()
    if MapCatalog.Rows then return MapCatalog end
    MapCatalog.Types, MapCatalog.Rows, MapCatalog.byId = {}, {}, {}
    local path = MuAiGuideRoot .. 'Data\\MapCatalog.lua'
    local ok, loaded = pcall(FileLoad, path)
    if ok and type(loaded) == 'table' and type(loaded.Rows) == 'table' and type(loaded.Types) == 'table' then
        MapCatalog.Types, MapCatalog.Rows = loaded.Types, loaded.Rows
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
