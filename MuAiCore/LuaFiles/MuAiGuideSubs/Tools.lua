local Tools = {}
local fullTurn = 2 * math.pi
--[[
===========================
    通用工具方法
===========================
]]
---@param M MuAiGuide
Tools.init = function(M)
    local defaultClockCenter = { x = 100, z = 100 }

    --- 计算索引位置
    --- @param orderTable table 基于哪个优先级序列的表
    --- @param value any 元素成员
    --- @return number index 索引
    M.IndexOf = function(orderTable, value)
        value = value or M.SelfPos
        for i = 1, #orderTable, 1 do
            if value == orderTable[i] then
                return i
            end
        end
        return 0
    end

    --- 字符串分割
    --- @param str string 待分割的字符串
    --- @param mark string 分隔符（默认为","）
    --- @return table 分割后的列表
    M.StringSplit = function(str, mark)
        mark = mark or ","
        local input = string.gsub(str, "，", ",")
        input = string.gsub(input, "%s", "")
        local t = {}
        if input == "" then
            return t
        end
        local pattern = "([^" .. mark .. "]+)"
        for match in string.gmatch(input, pattern) do
            table.insert(t, match)
        end
        return t
    end

    --- 列表进行拼接
    --- @param tbl table 表
    --- @param mark string 分隔符
    --- @return string result 拼合后的字符串
    M.StringJoin = function(tbl, mark)
        if tbl == nil then return "" end
        local parts = {}
        for i, v in ipairs(tbl) do
            parts[i] = tostring(v)
        end
        return table.concat(parts, mark)
    end

    --- 将表B合并到表A中
    M.Append = function(tblA, tblB)
        local tbl = {}
        for _, v in ipairs(tblA) do
            table.insert(tbl, v)
        end
        for _, v in ipairs(tblB) do
            table.insert(tbl, v)
        end
        return tbl
    end

    --- 计算2个弧度之间的夹角（0~π）
    M.GetAngleRadian = function(r1, r2)
        local diff = math.abs(r2 % fullTurn - r1 % fullTurn)
        return math.min(diff, fullTurn - diff)
    end

    --- 判断2个数是否相等
    --- @return boolean 是否相当
    M.IsSame = function(n1, n2)
        if n1 == nil or n2 == nil then
            return n1 == nil and n2 == nil
        end
        if n1 == n2 then
            return true
        end
        local diff = math.abs(n1 - n2)
        if diff < 0.05 then
            return true
        end
        return false
    end

    --- 将给定弧度调整到0~2π
    M.SetHeading2Pi = function(heading)
        -- 处理零值
        if M.IsSame(heading, 0) then
            return 0
        end
        local result = heading % fullTurn
        if M.IsSame(result, 0) or M.IsSame(result, fullTurn) then
            return 0
        end
        return result
    end

    --- 判断2个弧度是否在同一方位
    M.IsSameDirection = function(angle1, angle2, tolerance)
        return M.GetAngleRadian(angle1, angle2) <= (tolerance or 0.05)
    end

    --- 判断点A到B的顺逆
    --- @return boolean true 顺时针，false 逆时针
    M.GetClock = function(posA, posB, O)
        O = O or defaultClockCenter
        -- 保持减法、乘法和叉乘的原顺序，省去每次比较的临时向量表。
        local OAx, OAz = posA.x - O.x, posA.z - O.z
        local OBx, OBz = posB.x - O.x, posB.z - O.z
        local crossProduct = OAx * OBz - OAz * OBx
        -- 非标准坐标系，叉乘结果要反着来
        if crossProduct > 0 then
            return true
        elseif crossProduct < 0 then
            return false
        end
    end

    --- 移除文件扩展名
    M.RemoveExtension = function(filename)
        local dotIndex = filename:match(".*()%.")
        if dotIndex then
            return filename:sub(1, dotIndex - 1)
        else
            return filename
        end
    end

    --- 不区分大小写方式判断表格存在元素
    M.ContainsIgnoreCase = function(tbl, target)
        if type(tbl) ~= "table" or type(target) ~= "string" then
            return false
        end
        for _, value in ipairs(tbl) do
            if type(value) == "string" and string.lower(value) == string.lower(target) then
                return true
            end
        end
        return false
    end

    M.ShuffleListInPlace = function(tbl)
        for i = #tbl, 2, -1 do
            local j = math.random(i)
            tbl[i], tbl[j] = tbl[j], tbl[i]
        end
    end

    M.GetMidPos = function(posA, posB)
        return {
            x = (posA.x + posB.x) / 2,
            y = (posA.y + posB.y) / 2,
            z = (posA.z + posB.z) / 2,
        }
    end

    M.VectorXZAdd = function(v1, v2)
        return { x = v1.x + v2.x, y = 0, z = v1.z + v2.z }
    end
end
return Tools
