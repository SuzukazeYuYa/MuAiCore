local FruConfigUI = {}
local options = {
    ProteanType = { 'TH逆,D顺', '全顺时针' },
    FruLightFireDir = { '上下', '左右' },
    FruLightFireType = { '内外互换', '闲人固定' },
    TakeTowerType = { '填充数数', '固定和补位', '日野主流' },
    DDChangeType = { '同组互换', '全体顺时针' },
    DDRunType = { '全体成员都逆', '仅分身在45度逆' },
    SkatingHit = { 'TTS', '噪音', '关闭' },
    MirrorSameDistanceType = { '远左近右', '顺时针' },
    FruLightRampantType = { '正六芒星', '新灰九式' },
    FruLightRampantDropType = { '莫古力', '田园郡' },
    UltimateRelativityType = { '灰九式', '日野摇号' },
    ApocalypseGroupType = { '预站位', '莫莫科技', '日野主流', '双分组' },
    ApocalypseChangePos = { '不调整站位', '调整站位' },
    ApocalypseType = { '车头基准', '人群基准', '起点基准' },
    ApocalypseJapan = { '地火基准', '安置基准' },
    DanceTaker = { 'MT', 'ST' },
    DarkLitChangeType = { '左边两人', '右边两人' },
    CrystallizeTimeBuffType = { '往下躲大圈', '赤暴走开冲' },
    CrystallizeTimeType = { 'BUFF固定', '科技标点', '自动手摇结果' },
    CrystallizeTimeKnockBack = { 'Y字击退', '角落击退' },
    CrystallizeTimeKnockCType = { '外标点', '内标点' },
    DarkLightWingsType = { 'MT无脑', '人群无脑' },
    DarkLightWingsTakeTowerType = { '固定踩塔', '顺序踩塔' },
}
local defaultPosInfo = { 'C', '3', 'B', '2', 'A', '1', 'D', '4' }
local buffIds = { 2460, 2454, 2462, 2461 }
local buffNames = { '暗焰', '分摊', '冰封', '狂水' }
local buffPositions = { 7, 3, 2, 8 }
local buffOrder = { 1, 2, 4, 3 }
local markKeys = { 'D', 'B', '4', '3' }
local markPositions = { 7, 3, 8, 2 }
local fixedTowers = { { 'FixTowerUp', '上塔: ' }, { 'FixTowerMid', '中塔: ' }, { 'FixTowerDown', '下塔: ' } }
local wingSlots = { 'Down', 'Left', 'Right' }
local fixedWingLabels = { '正下塔: ', '左上塔: ', '右上塔: ' }
local orderedWingLabels = { '正下塔: ', '安全半场: ', '危险半场: ' }
local polarizingLabels = { '第1挡: ', '第2挡: ', '第3挡: ', '第4挡: ' }

-- 版面尺寸：标签列宽按当前字体实测（字体随用户设置变化，写死只会留一片空白或挤掉控件），
-- 窗口宽度按"标签列 + 最宽控件"收紧，不再按旧版 410 预留。
local WIN_WIDTH = 360
local COMBO_W = 110
local INPUT_W = 130
local GAP = 4

local labelCol -- 首帧量出最宽标签后固定，避免每行各算一次导致列抖动
local function labelWidth(text)
    -- 标签文本统一以「: 」结尾，量列宽时去掉尾随空格，省出来的都留给控件
    local trimmed = text:gsub('%s+$', '')
    labelCol = math.max(labelCol or 0, GUI:CalcTextSize(trimmed) + GAP)
    return labelCol
end

-- 控件宽度收口：room 是本行起点处的可用宽度（含块缩进）。
-- 传 0 表示吃满标签列以外的剩余宽度（8 个站位的长列表用），其余按需求宽度但不超过剩余宽度，
-- 免得尾巴被正文子窗口右边缘裁掉。
local function controlWidth(width, room)
    local avail = (tonumber(room) or 0) - (labelCol or 0)
    if avail < 40 then avail = 40 end
    if not width or width <= 0 then return avail end
    return math.min(width, avail)
end

local function hint(text)
    if text then GUI:TextColored(0, 1, 1, 1, text) end
end

-- 悬停提示：说明性长文本放在这里，不再占正文行。
local function tip(text)
    if text and GUI:IsItemHovered() then GUI:SetTooltip(text) end
end

-- 标签占固定一列，控件因此总从同一 x 起排；inline 表示紧接上一个控件排在同一行。
-- 注意：控件列必须用「相对间距」定位（labelCol - 本行标签宽），不能用 GUI:SameLine(labelCol)：
-- 那个入参是窗口左边缘的绝对 x，不随 GUI:Indent 的块缩进走，一缩进控件就会压到标签上。
local function field(text, inline)
    if inline then
        GUI:SameLine(0, 14)
        GUI:Text(text)
        GUI:SameLine(0, GAP)
        return
    end
    GUI:AlignFirstTextHeightToWidgets()
    GUI:Text(text)
    GUI:SameLine(0, labelWidth(text) - GUI:CalcTextSize(text))
end

local function combo(M, cfg, key, label, width, items, inline)
    local room = GUI:GetContentRegionAvailWidth()
    if label then field(label, inline) end
    local value, changed = M.UITool.Combo('##' .. key, cfg[key], items or options[key],
        controlWidth(width or COMBO_W, room), 4)
    if changed then cfg[key] = value end
    return cfg[key]
end

local function split(text)
    return MuAiGuide.StringSplit(text, ',')
end

local function splitPositions(text)
    local values = split(text)
    if #values == 8 then return values end
    return nil, '场地标点必须填写 8 项.'
end

local function csv(M, state, cfg, key, label, width, inline, id, parse)
    local room = GUI:GetContentRegionAvailWidth()
    if label then field(label, inline) end
    id = id or '##' .. key
    local text = cfg[key] and M.StringJoin(cfg[key], ',') or ''
    local value, changed = M.UITool.CsvInput(state, id, id, text, parse or split,
        controlWidth(width or INPUT_W, room))
    if changed then cfg[key] = value end
end

local function posLabel(cfg, index)
    return cfg.PosInfo and cfg.PosInfo[index] or defaultPosInfo[index]
end

local function button(label, width)
    GUI:Button(label, width or 96, 22)
    return GUI:IsItemClicked(0)
end

local defaultExplain = table.concat({
    '1.国服野队为当前主流, 细节自行查看和修改.',
    '2.基本上mmw仅需改动P2光爆和P3地火, 默认为六芒星, 车头法原版.',
    '   其他均已自动调好, 不需要修改设置.',
    '3.MLM攻略目前在适配中, 大体上已经完成, 如果有问题',
    '   请反馈时候帮忙提供一个卫月回放!',
    '4.各类繁杂的设置仅供缝合攻略使用, 能不动尽量别动.',
}, '\n')

local function defaults(M)
    GUI:TextColored(1, 1, 0, 1, '※以下为默认值, 多打法部分需自调')
    -- 四个一键配置排 2×2，一行四个会把窗口撑宽
    if button('国野主流') then
        M.Config.FruCfg = M.CreateFruDefaultCfg()
        M.InfoNoLog('已切换为国服野队主流配置, 但是细节仍需检查<se.3>.')
    end
    GUI:SameLine(0, 12)
    if button('日基') then M.FastFruJapanConfig() end

    if button('莫力/MMW') then M.FastFruMgl() end
    GUI:SameLine(0, 12)
    if button('莫灵喵') then M.FastFruMLM() end
    GUI:Dummy(0, 2)
    GUI:TextColored(1, 1, 0, 1, '一键配置说明(悬停查看)')
    tip(defaultExplain)
end

local function presets(M, state)
    M.UITool.DrawPresetBar(M, {
        state = state, path = M.Config.FruGuidePath, configKey = 'FruCfg',
        listKey = 'FruCustomList', indexKey = 'FruCustomListIndex',
        reserved = 'GuideConfig', default = M.CreateFruDefaultCfg, rows = 30, onInvalid = M.InfoNoLog,
        presetWidth = 220,
    })
end

local function basics(M, state, cfg)
    csv(M, state, cfg, 'JobPos', '基础八方: ', 0)
    csv(M, state, cfg, 'PosInfo', '场地标点: ', 140, false, nil, splitPositions)
    tip('按 C 开始逆时针一周填写, 共 8 项.会影响 UI 上的站位显示.')
end

local function protean(M, state, cfg)
    combo(M, cfg, 'ProteanType', '分散方式: ', 90)
    csv(M, state, cfg, 'FruUtopainSkyPosInfo', '雾龙站位: ', 0)
end

local function catchTwo(M, state, cfg)
    GUI:TextColored(0, 1, 1, 1, '※含优先级设置, 如高换反着写即可')
    csv(M, state, cfg, 'CatchTwoUp', '上方分组: ', 100)
    csv(M, state, cfg, 'CatchTwoDown', '下方分组: ', 100)
    csv(M, state, cfg, 'CatchTwoDownFall', '需要换位时: ', 60)
    GUI:SameLine(0, 6)
    GUI:Text('补位')
end

local function lightFire(M, state, cfg)
    csv(M, state, cfg, 'FruLightFirePriority', '优先级: ', 0)
    local direction = combo(M, cfg, 'FruLightFireDir', '处理方式: ', 60)
    -- 方向分组单独占一行：和「处理方式」并排就是一行四元素，窗口会被撑宽
    if direction == 1 then
        combo(M, cfg, 'FruLightFireType', '方向分组: ', 90)
    else
        cfg.FruLightFireType = 1
        GUI:TextColored(0, 1, 0, 1, '仅支持内外互换')
    end
    if cfg.FruLightFireType == 1 then
        csv(M, state, cfg, 'FruLightFireRestPos', '闲人站位: ', 80)
        tip(direction == 1 and '左上, 右上, 左下, 右下分别对应几号闲人'
                or '左上, 左下, 右上, 右下分别对应几号闲人')
    end
end

local function takeTower(M, state, cfg)
    local strategy = combo(M, cfg, 'TakeTowerType', '基本方案: ', 100)
    if strategy == 1 then
        csv(M, state, cfg, 'FallTowerOrder', '填充优先级: ', 0)
    elseif strategy == 2 or strategy == 3 then
        --GUI:Text('成员设置: ')
        --GUI:SameLine(0, 8)
        --GUI:TextColored(0, 1, 0, 1, strategy == 2 and '第一个固定，第二个补位' or '对应位置以及优先级')
        if strategy == 2 then
            -- 三行各占一行、标签走同一列，字体变大也不会互相挤掉
            for _, row in ipairs(fixedTowers) do
                csv(M, state, cfg, row[1], row[2], 60)
            end
        else
            csv(M, state, cfg, 'JapanTowerFix', '固定: ', 70)
            csv(M, state, cfg, 'JapanTowerFall', '补位: ', 70)
        end
    end
end

local function diamond(M, state, cfg)
    combo(M, cfg, 'DDChangeType', '重叠时: ', 100)
    tip('点名和冰花重叠时的处理方式')
    -- 标点不变时直接复用分组文案，仍识别同一张表中的外部编辑。
    local positions = state.diamondPositions or {}
    local changed = state.diamondGroups == nil
    for i = 1, 8 do
        local label = posLabel(cfg, i)
        if positions[i] ~= label then
            changed = true
            positions[i] = label
        end
    end
    if changed then
        local p = positions
        state.diamondPositions = p
        state.diamondGroups = {
            p[5] .. p[6] .. p[7] .. p[8] .. '/' .. p[4] .. p[3] .. p[2] .. p[1],
            p[4] .. p[5] .. p[6] .. p[7] .. '/' .. p[3] .. p[2] .. p[1] .. p[8],
        }
    end
    combo(M, cfg, 'DDGroupType', '左右分组: ', 120, state.diamondGroups)
    combo(M, cfg, 'DDRunType', '跑圈方式: ', 130)
    combo(M, cfg, 'SkatingHit', '滑冰提示: ', 70)
end

local function mirrors(M, state, cfg)
    local sameDistance = combo(M, cfg, 'MirrorSameDistanceType', '等距时: ', 100)
    tip('白镜子与两个红镜子等距时的处理方式: ' .. (options.MirrorSameDistanceType[sameDistance or 1] or ''))
    csv(M, state, cfg, 'MirrorPosRange', '远程站位: ', INPUT_W)
    tip('远程站位: ※面向红镜子')
    GUI:AlignFirstTextHeightToWidgets()
    GUI:Text('近战站位: ')
    csv(M, state, cfg, 'MirrorPosMelee1', '  第一波: ', 115)
    tip('第一波站位: ※背对蓝镜子')
    csv(M, state, cfg, 'MirrorPosMelee2', '  第二波: ', 115)
    tip('第二波站位: ※面向红镜子')
end

local function lightRampant(M, state, cfg)
    if combo(M, cfg, 'FruLightRampantType', '基本方案: ', 100) == 1 then
        csv(M, state, cfg, 'FruLightRampantOrder', '优先级: ', 0)
        combo(M, cfg, 'FruLightRampantDropType', '放圈方式: ', 90)
    end
end

local relativityHints = { '   ※看小队列表获取优先级', '   ※日基自动摇号定优先级' }
local apocalypseGroupHints = {
    '   ※左右预站位, 低优先级交换, 含车头法', '   ※莫灵喵标记攻击左非攻击右',
    '   ※上下预站位, 高优先级交换', '   ※双分组固定站位',
}
local apocalypseHints = {
    '   ※车头固定, 其他人去下一点',
    '   ※人群固定, 车头去人群下一点',
    '   ※地火起点固定, 去自己起点最近点',
}

local function relativity(M, _, cfg)
    hint(relativityHints[combo(M, cfg, 'UltimateRelativityType', '处理方案: ', 100)])
end

local function danceTaker(M, cfg, key)
    combo(M, cfg, key, '暗夜引导: ', 60, options.DanceTaker)
    GUI:SameLine(0, 8)
    GUI:TextColored(1, 0, 0, 1, 'T 必填')
    tip('※T 玩家必填, 其他人随意!')
end

local function apocalypse(M, _, cfg)
    local strategy = combo(M, cfg, 'ApocalypseGroupType', '处理方案: ', 100)
    hint(apocalypseGroupHints[strategy])
    if strategy <= 2 then
        if strategy == 1 and combo(M, cfg, 'ApocalypseChangePos', '换位后: ', 110) == 2 then
            hint('   ※按第1次分摊相对位置分散')
        end
        hint(apocalypseHints[combo(M, cfg, 'ApocalypseType', '分散方案: ', 100)])
    elseif strategy == 3 then
        if cfg.ApocalypseType > 2 then cfg.ApocalypseType = 1 end
        combo(M, cfg, 'ApocalypseType', '分散方案: ', 100, options.ApocalypseJapan)
    end
    danceTaker(M, cfg, 'P3DarkestDanceTaker')
end

local function darkLit(M, state, cfg)
    csv(M, state, cfg, 'DarkLitOrder', '优先级: ', 0)
    combo(M, cfg, 'DarkLitChangeType', '翻花绳换位人: ', 100)
    tip('翻花绳四边形时的换位人: ' .. (options.DarkLitChangeType[cfg.DarkLitChangeType or 1] or ''))
    danceTaker(M, cfg, 'P4DarkestDanceTaker')
end

-- 贡品 / 标记按场地相对位置摆（左列、右列、第二行右移），不是对齐用的表格：
-- 行首缩进走 indent，同行第二个格子用 gap 承接上一个控件。
local buffCells = { { indent = 12 }, { gap = 96 }, { indent = 38 }, { gap = 46 } }
local markCells = { { indent = 12 }, { gap = 150 }, { indent = 46 }, { gap = 92 } }

local function posCell(cellDef, pos)
    if cellDef.indent then
        GUI:Dummy(cellDef.indent, 0)
        GUI:SameLine()
    else
        GUI:SameLine(0, cellDef.gap)
    end
    GUI:Text('[' .. pos .. ']')
    GUI:SameLine(0, 6)
end

local function crystallizeBuffs(M, cfg)
    local assignments = cfg.CrystallizeTimeByBuff
    for i, index in ipairs(buffOrder) do
        local buff = tonumber(assignments[index])
        posCell(buffCells[i], posLabel(cfg, buffPositions[index]))
        local choice, changed = M.UITool.Combo('##POS' .. index, math.max(1, M.IndexOf(buffIds, buff) or 0), buffNames, 60, 4)
        if changed and buffIds[choice] then
            for oldIndex = 1, 4 do
                if tonumber(assignments[oldIndex]) == buffIds[choice] then
                    assignments[index], assignments[oldIndex] = assignments[oldIndex], buff
                    break
                end
            end
        end
    end
end

local function validMarks(draft)
    local seen = {}
    for _, key in ipairs(markKeys) do
        local mark = tonumber(draft[key])
        if not mark or mark < 1 or mark > 4 or mark % 1 ~= 0 or seen[mark] then return false end
        seen[mark] = true
    end
    return true
end

local function crystallizeMarks(M, state, cfg)
    local source = cfg.CrystallizeMark
    local saved, draft = state.markSaved, state.markDraft
    local changed = false
    local sourceChanged = source ~= state.markSource or not saved
    if not sourceChanged then
        for _, key in ipairs(markKeys) do
            if source[key] ~= saved[key] then sourceChanged = true; break end
        end
    end
    if sourceChanged then
        saved, draft = {}, {}
        for _, key in ipairs(markKeys) do
            saved[key], draft[key] = source[key], tostring(source[key] or '')
        end
        state.markSource, state.markSaved, state.markDraft = source, saved, draft
        state.MarkInputRight = validMarks(draft)
    end
    GUI:Text('※攻击 1 到 4 的标记位置')
    for index, key in ipairs(markKeys) do
        posCell(markCells[index], posLabel(cfg, markPositions[index]))
        local text, edited = M.UITool.WithWidth(26, GUI.InputText, GUI, '##CrystallizeMark' .. key,
                draft[key], GUI.InputTextFlags_CharsNoBlank)
        if edited then
            draft[key] = text
            changed = true
        end
    end
    if changed then
        state.MarkInputRight = validMarks(draft)
        if state.MarkInputRight then
            for _, key in ipairs(markKeys) do
                local value = tonumber(draft[key])
                source[key], saved[key] = value, value
            end
        end
    end
    if not state.MarkInputRight then GUI:TextColored(1, 0, 0, 1, '错误, 请检查填写的内容!') end
end

local pickupTakes = {
    [2] = '※科技算法已更新, 兼容所有科技, 无需额外设置.\n1.仅攻击 1-4, 仍需保证优先级正确.\n2.三种标记, 会先看BUFF, 再 1左2右, 不必优先级正确.',
    [3] = '※蓝BUFF自动给自己标攻击 1~4, 根据标记指路.\n※红BUFF根据优先级分左右, 请保证优先级正确!',
}

local function crystallize(M, state, cfg)
    csv(M, state, cfg, 'CrystallizeTimePriority', '优先级: ', 0)
    if combo(M, cfg, 'CrystallizeTimeBuffType', '红冰不分摊: ', 110) == 2 then
        hint('  ※赤暴走含自动疾跑')
    end
    local pickup = combo(M, cfg, 'CrystallizeTimeType', '贡品拾取: ', 120)
    tip(pickupTakes[pickup])
    GUI:Dummy(0, 2)
    GUI:AlignFirstTextHeightToWidgets()
    GUI:Text('贡品拾取位置: ')
    if pickup == 1 then crystallizeBuffs(M, cfg) else crystallizeMarks(M, state, cfg) end
    GUI:Separator()
    local knockBack = combo(M, cfg, 'CrystallizeTimeKnockBack', '击退方案: ', 100)
    if knockBack == 1 then
        hint('   ※Y字击退自动开启防击退')
    elseif knockBack == 2 then
        combo(M, cfg, 'CrystallizeTimeKnockCType', '回返位置: ', 100)
    end
end

local function wingTower(M, state, cfg)
    if combo(M, cfg, 'DarkLightWingsType', '基本方案: ', 100) == 1 then
        hint('  ※MT无脑去1塔对面, 人群看左右刀')
        combo(M, cfg, 'DarkLightWingsTakeTowerType', '踩塔方案: ', 100)
    else
        hint('  ※人群无脑下塔左, 坦克拉刀保下半场')
        cfg.DarkLightWingsTakeTowerType = 1
    end
    GUI:AlignFirstTextHeightToWidgets()
    GUI:Text('踩塔位置: ')
    GUI:Text('  快捷设置: ')
    local fixed = cfg.DarkLightWingsTakeTowerType == 1
    if fixed then
        GUI:Dummy(16, 2)
        GUI:SameLine()
        if button('近战踩下塔', 110) then
            cfg.DarkLightWings = { Down = { 'D1', 'D2' }, Left = { 'H1', 'H2' }, Right = { 'D3', 'D4' } }
            M.InfoNoLog('近战踩1塔.')
        end
        GUI:SameLine(0, 10)
        if button('治疗踩下塔', 110) then
            cfg.DarkLightWings = { Down = { 'H1', 'H2' }, Left = { 'D1', 'D2' }, Right = { 'D3', 'D4' } }
            M.InfoNoLog('治疗踩1塔.')
        end
        GUI:Dummy(0, 2)
    end
    local fieldKey = fixed and 'DarkLightWings' or 'DarkLightWings2'
    -- 旧存盘配置可能没有这张子表，补空表而不是让 csv 去索引 nil
    if type(cfg[fieldKey]) ~= 'table' then cfg[fieldKey] = {} end
    local labels = fixed and fixedWingLabels or orderedWingLabels
    for i, slot in ipairs(wingSlots) do
        csv(M, state, cfg[fieldKey], slot, labels[i], 70, nil, '##' .. fieldKey .. '.' .. slot)
    end
end

local function polarizing(M, state, cfg)
    -- 挡枪顺序是"每挡一组人"的嵌套表，key 是挡位序号；旧配置缺表时补空表，避免 csv 拿到 nil
    if type(cfg.drawWinPolarizingOrder) ~= 'table' then cfg.drawWinPolarizingOrder = {} end
    -- 一挡一行：两挡并排就是一行四元素
    for i, label in ipairs(polarizingLabels) do
        csv(M, state, cfg.drawWinPolarizingOrder, i, label, 60, nil, '##drawWinPolarizing' .. i)
    end
end

local function diagrams(M, _, cfg)
    hint('※补充一些绘制')
    -- 四个开关排 2×2，一行四个会把窗口撑宽
    cfg.drawShit = M.UITool.Checkbox('地火', cfg.drawShit)
    GUI:SameLine(0, 20)
    cfg.drawAknMorn = M.UITool.Checkbox('分摊', cfg.drawAknMorn)
    cfg.drawWinLight = M.UITool.Checkbox('左右刀&远近', cfg.drawWinLight)
    GUI:SameLine(0, 20)
    cfg.drawWinPolarizing = M.UITool.Checkbox('挡枪', cfg.drawWinPolarizing)
end

local warningLines = {
    '一, 如果你用A轴绘制',
    ' 1.如果你开启本工具[地火], 则需要关闭A轴中984.8, 1097.4, 1187.6中带有[Draw]内容',
    ' 2.如果你开启本工具[左右刀], 则需要关闭A轴中1029.9, 1033.6, 1147.4, 1150.3 中带有[Draw]内容',
    ' 3.如果你开启本工具[挡枪]且[非A+], 则需要关闭A轴中, 1051.2~1065.6, 1162.6~1177中带有[Draw]全部内容',
    '二, 如果你用NyaDraw, 地火和左右刀有重复, 请酌情关闭.',
}

local function diagramWarnings()
    GUI:TextColored(1, 0, 0, 1, '※重要提示(防瞎眼)※(悬停查看)')
    tip(table.concat(warningLines, '\n'))
end

local sections = {
    { '全局设置', { '1.一键默认', defaults }, { '2.配置文件工具', presets }, { '3.基础设置', basics } },
    { 'P1.绝命战士', { '1.八方分散&雾龙', protean }, { '2.双分组', catchTwo },
        { '3.雷火线', lightFire }, { '4.踩塔', takeTower } },
    { 'P2.希瓦·米特隆', { '1.钻石星辰', diamond }, { '2.镜中奇遇', mirrors }, { '3.光之暴走', lightRampant } },
    { 'P3.暗之巫女', { '1.时间压缩·绝', relativity }, { '2.启示录', apocalypse } },
    { 'P4.希瓦·米特隆&暗之巫女', { '1.光暗龙诗: ', darkLit }, { '2.时间结晶: ', crystallize } },
    { 'P5.潘多拉·米特隆', { '1.踩塔: ', wingTower }, { '2.挡枪: ', polarizing },
        { '3.绘图设置: ', diagrams, diagramWarnings } },
}
-- 内层小标题的标签色：取主界面底部「版本信息」那一档灰（MainUI 的 HINT_TEXT 同值），
-- 小标题和下面的正文白字就分得开。外层 CollapsingHeader 不压色，用宿主默认色。
local SUB_R, SUB_G, SUB_B = 0.62, 0.64, 0.71

-- 内层小标题（1.八方分散&雾龙 …）：不用可折叠的树节点，就是一行普通文本，
-- 右移 12px 表示它属于上面那个分组，颜色取灰档和正文区分。
local function subTitle(text)
    GUI:Dummy(12, 0)
    GUI:SameLine(0, 0)
    GUI:AlignFirstTextHeightToWidgets()
    GUI:TextColored(SUB_R, SUB_G, SUB_B, 1, text)
end

-- 手风琴：分组互斥展开，点已展开的那个就全部收起（0 = 全收起，nil = 还没初始化）。
-- 开合只认 state.section 一处，点击只记到 state.nextSection、下一帧开头才生效：
-- 这样每一帧里箭头和内容都出自同一个状态，不会出现"箭头还是旧的、内容已经是新的"
-- 那种错位帧（错位帧还会连带窗口高度二次跳变，看着就是闪）。
local function accordion(state, index, label)
    local shouldOpen = state.section == index
    GUI:SetNextTreeNodeOpened(shouldOpen, GUI.SetCond_Always)
    local nowOpen = GUI:CollapsingHeader(label)
    -- 点击时 ImGui 已把这个标题翻转，返回值与期望不一致即说明被点了；留到下一帧生效。
    -- 不再用 IsItemClicked：一次点击只认一个信号，避免和翻转重复触发。
    if type(nowOpen) == 'boolean' and nowOpen ~= shouldOpen and state.nextSection == nil then
        state.nextSection = nowOpen and index or 0
    end
    return state.section == index
end

local function drawContents(M, state)
    local main, cfg = M.Config.Main, M.Config.FruCfg
    main.AnyOneReactionOn = M.UITool.Checkbox('关闭一些本插件和Anyone重复功能', main.AnyOneReactionOn)
    tip('包含: P2 滑冰瞄准器, P3 自动背对, 引导灯画图')
    GUI:Separator()
    GUI:TextColored(1, 0, 0, 1, '※八方按 C 逆时针一周填写')
    if state.section == nil then state.section = 0 end
    -- 上一帧点下的开合在这里统一生效，之后整帧都按新状态画，避免同帧内一半旧一半新
    if state.nextSection ~= nil then
        state.section, state.nextSection = state.nextSection, nil
    end
    for index, section in ipairs(sections) do
        if accordion(state, index, section[1]) then
            for i = 2, #section do
                local tree = section[i]
                if i > 2 and tree[1] ~= '2.挡枪: ' then GUI:Separator() end
                -- 内层小标题只是一行灰字，内容始终展开，不再折叠；
                -- 内容再压一级块缩进：TreeNode 以前自带 TreePush，去掉它之后要手动补回来，
                -- 否则正文会退到小标题左边，看着像没有层级
                subTitle(tree[1])
                GUI:Indent()
                tree[2](M, state, cfg)
                if tree[3] then tree[3]() end
                GUI:Unindent()
            end
        end
    end
end

-- 独立窗口版：内容画完再按 WIN_WIDTH 收紧窗口；内嵌进页里时不能改窗口尺寸，所以拆开
local function drawContentsInWindow(M, state)
    drawContents(M, state)
    GUI:SetWindowSize(WIN_WIDTH, 0)
end

-- 内嵌用入口：把指路设置内容直接画在当前窗口（主界面正文子窗口）里
FruConfigUI.drawContents = drawContents

function FruConfigUI.draw()
    local M = MuAiGuide
    local state = M.FruConfigUI
    if not state.open then return end
    if not M.MainUI or not M.MainUI.open then
        state.open, state.preset = false, nil
        return
    end
    M.UITool.PlaceNextToMain(M)
    GUI:SetNextWindowSize(WIN_WIDTH, 0, GUI.SetCond_Appearing)
    M.UITool.WithWindow('Fru Setting', state, drawContentsInWindow, nil, M, state)
    M.SaveConfig(M.Config.FruGuidePath, M.Config.FruGuideFile, 'FruCfg')
end

return FruConfigUI
