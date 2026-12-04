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
local fixedTowers = { { 'FixTowerUp', ':上塔 ' }, { 'FixTowerMid', ':中塔 ' }, { 'FixTowerDown', ':下塔 ' } }
local wingSlots = { 'Down', 'Left', 'Right' }
local fixedWingLabels = { '   正下塔：', '   左上塔：', '右上塔：' }
local orderedWingLabels = { '   正下塔：', '   安全半场：', '危险半场：' }
local polarizingLabels = { '   第1挡：', '第2挡：', '   第3挡：', '第4挡：' }

local function hint(text)
    if text then GUI:TextColored(0, 1, 1, 1, text) end
end

local function combo(M, cfg, key, label, width, offset, items, inline)
    M.UITool.AddLabel(label, inline or false, offset)
    local value, changed = M.UITool.Combo('##' .. key, cfg[key], items or options[key], width, 4)
    if changed then cfg[key] = value end
    return cfg[key]
end

local function split(text)
    return MuAiGuide.StringSplit(text, ',')
end

local function splitPositions(text)
    local values = split(text)
    if #values == 8 then return values end
    return nil, '场地标点必须填写 8 项。'
end

local function csv(M, state, cfg, key, width, label, offset, inline, id, parse)
    if label then M.UITool.AddLabel(label, inline or false, offset) end
    id = id or '##' .. key
    local text = cfg[key] and M.StringJoin(cfg[key], ',') or ''
    local value, changed = M.UITool.CsvInput(state, id, id, text, parse or split, width)
    if changed then cfg[key] = value end
end

local function posLabel(cfg, index)
    return cfg.PosInfo and cfg.PosInfo[index] or defaultPosInfo[index]
end

local function button(label, width)
    GUI:Button(label, width, 20)
    return GUI:IsItemClicked(0)
end

local function defaults(M)
    GUI:TextColored(1, 1, 0, 1, '※以下均为默认设置，有多种打法的部分仍需要设置！')
    if button('国野主流', 130) then
        M.Config.FruCfg = M.CreateFruDefaultCfg()
        M.InfoNoLog('已切换为国服野队主流配置，但是细节仍需检查<se.3>。')
    end
    GUI:SameLine(0, 30)
    if button('日基', 130) then M.FastFruJapanConfig() end
    if button('莫力/MMW', 130) then M.FastFruMgl() end
    GUI:SameLine(0, 30)
    if button('莫灵喵', 130) then M.FastFruMLM() end
    GUI:TextColored(1, 1, 0, 1, '※一键配置说明※')
    GUI:TextColored(1, 1, 0, 1, '1.国服野队为当前主流，细节自行查看和修改。')
    GUI:TextColored(1, 1, 0, 1, '2.基本上mmw仅需改动P2光爆和P3地火，默认为六芒星、')
    GUI:TextColored(1, 1, 0, 1, '车头法原版。其他均已自动调好，不需要修改设置。')
    GUI:TextColored(1, 1, 0, 1, '3.MLM攻略目前在适配中，大体上已经完成，如果有问题')
    GUI:TextColored(1, 1, 0, 1, '请反馈时候帮忙提供一个卫月回放！')
    GUI:TextColored(1, 1, 0, 1, '4.各类繁杂的设置仅供缝合攻略使用，能不动尽量别动。')
end

local function presets(M, state)
    M.UITool.DrawPresetBar(M, {
        state = state, path = M.Config.FruGuidePath, configKey = 'FruCfg',
        listKey = 'FruCustomList', indexKey = 'FruCustomListIndex',
        reserved = 'GuideConfig', default = M.CreateFruDefaultCfg, rows = 30, onInvalid = M.InfoNoLog,
    })
end

local function basics(M, state, cfg)
    csv(M, state, cfg, 'JobPos', 180, '基础八方：', 115)
    csv(M, state, cfg, 'PosInfo', 115, '场地标点：', nil, false, nil, splitPositions)
    GUI:SameLine()
    GUI:TextColored(1, 1, 0, 1, '※影响UI显示')
end

local function protean(M, state, cfg)
    combo(M, cfg, 'ProteanType', '分散方式：', 80, 118)
    csv(M, state, cfg, 'FruUtopainSkyPosInfo', 180, '雾龙站位：')
end

local function catchTwo(M, state, cfg)
    GUI:TextColored(1, 1, 0, 1, '※含优先级设置，如高换反着写即可')
    csv(M, state, cfg, 'CatchTwoUp', 90, '上方分组：', 127)
    csv(M, state, cfg, 'CatchTwoDown', 90, '下方分组：', 127)
    csv(M, state, cfg, 'CatchTwoDownFall', 50, '需要换位时：')
    GUI:SameLine()
    GUI:Text('补位')
end

local function lightFire(M, state, cfg)
    csv(M, state, cfg, 'FruLightFirePriority', 185, '优先级：', 113)
    local direction = combo(M, cfg, 'FruLightFireDir', '处理方式：', 50)
    GUI:SameLine(0, 2)
    if direction == 1 then
        combo(M, cfg, 'FruLightFireType', '方向分组', 80, 218, nil, true)
    else
        cfg.FruLightFireType = 1
        GUI:TextColored(0, 1, 0, 1, '   ※仅支持内外互换')
    end
    if cfg.FruLightFireType == 1 then
        csv(M, state, cfg, 'FruLightFireRestPos', 70, '闲人站位：', 113)
        GUI:TextColored(0, 1, 0, 1, direction == 1 and '   ※左上、右上、左下、右下分别对应几号闲人'
                or '   ※左上、左下、右上、右下分别对应几号闲人')
    end
end

local function takeTower(M, state, cfg)
    local strategy = combo(M, cfg, 'TakeTowerType', '基本方案：', 90, 130)
    if strategy == 1 then
        csv(M, state, cfg, 'FallTowerOrder', 140, '填充优先级：')
    elseif strategy == 2 or strategy == 3 then
        GUI:BulletText('成员设置：')
        GUI:SameLine()
        GUI:TextColored(0, 1, 0, 1, strategy == 2 and '※第一个是固定，第二个是补位' or '※对应位置以及优先级')
        GUI:Dummy(10, 0)
        GUI:SameLine()
        if strategy == 2 then
            for i, row in ipairs(fixedTowers) do
                if i > 1 then GUI:SameLine() end
                csv(M, state, cfg, row[1], 45, nil, nil, nil, row[2])
            end
        else
            csv(M, state, cfg, 'JapanTowerFix', 65, nil, nil, nil, '固定  ')
            GUI:SameLine()
            csv(M, state, cfg, 'JapanTowerFall', 65, nil, nil, nil, '补位 ')
        end
    end
end

local function diamond(M, state, cfg)
    combo(M, cfg, 'DDChangeType', '点名和冰花重叠时：', 90)
    GUI:SameLine()
    GUI:Text('处理')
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
    combo(M, cfg, 'DDGroupType', '左右分组方案：', 90, 165, state.diamondGroups)
    combo(M, cfg, 'DDRunType', '逆时针跑圈方式：', 120, 165)
    combo(M, cfg, 'SkatingHit', '滑冰倒计时提示：', 50, 165)
end

local function mirrors(M, state, cfg)
    combo(M, cfg, 'MirrorSameDistanceType', '白镜子与两个红镜子等距时：', 90)
    csv(M, state, cfg, 'MirrorPosRange', nil, '远程站位：')
    GUI:SameLine()
    GUI:TextColored(1, 0, 0, 1, '※面向红镜子')
    GUI:BulletText('近战站位：')
    csv(M, state, cfg, 'MirrorPosMelee1', nil, '    第一波：', 115, true)
    GUI:SameLine()
    hint('※背对蓝镜子')
    csv(M, state, cfg, 'MirrorPosMelee2', nil, '    第二波：', 115, true)
    GUI:SameLine()
    GUI:TextColored(1, 0, 0, 1, '※面向红镜子')
end

local function lightRampant(M, state, cfg)
    if combo(M, cfg, 'FruLightRampantType', '基本方案：', 80) == 1 then
        csv(M, state, cfg, 'FruLightRampantOrder', 180, '优先级：', 112)
        combo(M, cfg, 'FruLightRampantDropType', '放圈方式：', 80)
    end
end

local relativityHints = { '   ※看小队列表获取优先级', '   ※日基自动摇号，根据摇到的号确定优先级' }
local apocalypseGroupHints = {
    '   ※左右预站位，低优先级交换，包含车头法等', '   ※莫灵喵标记攻击左非攻击右',
    '   ※上下预站位，高优先级交换', '   ※双分组固定站位',
}
local apocalypseHints = {
    '   ※车头固定，其他人去车头顺/逆下一个点',
    '   ※人群固定，车头去人群顺/逆上一个点',
    '   ※地火起点固定，人群去自己起点最近的一个点',
}

local function relativity(M, _, cfg)
    hint(relativityHints[combo(M, cfg, 'UltimateRelativityType', '处理方案：', 80)])
end

local function danceTaker(M, cfg, key)
    combo(M, cfg, key, '暗夜舞蹈引导：', 40, nil, options.DanceTaker)
    GUI:SameLine()
    GUI:TextColored(1, 0, 0, 1, '※T玩家必填，其他人随意！')
end

local function apocalypse(M, _, cfg)
    local strategy = combo(M, cfg, 'ApocalypseGroupType', '处理方案：', 80)
    hint(apocalypseGroupHints[strategy])
    if strategy <= 2 then
        if strategy == 1 and combo(M, cfg, 'ApocalypseChangePos', '换位后：', 100, 113) == 2 then
            hint('   ※根据第1次分摊时相对位置处理分散')
        end
        hint(apocalypseHints[combo(M, cfg, 'ApocalypseType', '分散方案：', 80, 113)])
    elseif strategy == 3 then
        if cfg.ApocalypseType > 2 then cfg.ApocalypseType = 1 end
        combo(M, cfg, 'ApocalypseType', '分散方案：', 80, 113, options.ApocalypseJapan)
    end
    danceTaker(M, cfg, 'P3DarkestDanceTaker')
end

local function darkLit(M, state, cfg)
    csv(M, state, cfg, 'DarkLitOrder', 180, '优先级：')
    combo(M, cfg, 'DarkLitChangeType', '翻花绳四边形时换位人：', 80, 204)
    danceTaker(M, cfg, 'P4DarkestDanceTaker')
end

local function crystallizeBuffs(M, cfg)
    GUI:Dummy(10, 0)
    GUI:SameLine()
    local assignments = cfg.CrystallizeTimeByBuff
    for i, index in ipairs(buffOrder) do
        local buff = tonumber(assignments[index])
        M.UITool.AddLabel('[' .. posLabel(cfg, buffPositions[index]) .. ']', true)
        local choice, changed = M.UITool.Combo('##POS' .. index, math.max(1, M.IndexOf(buffIds, buff) or 0), buffNames, 50, 4)
        if changed and buffIds[choice] then
            for oldIndex = 1, 4 do
                if tonumber(assignments[oldIndex]) == buffIds[choice] then
                    assignments[index], assignments[oldIndex] = assignments[oldIndex], buff
                    break
                end
            end
        end
        if i == 2 then
            GUI:Dummy(35, 0)
            GUI:SameLine()
        elseif i < 4 then
            GUI:SameLine(0, i == 1 and 100 or 50)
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
    GUI:SameLine()
    GUI:TextColored(0, 1, 0, 1, '※攻击1到4标记位置')
    for index, key in ipairs(markKeys) do
        if index % 2 == 1 then
            GUI:Dummy(index == 1 and 10 or 45, 0)
            GUI:SameLine()
        else
            GUI:SameLine(0, index == 2 and 160 or 90)
        end
        M.UITool.AddLabel('[' .. posLabel(cfg, markPositions[index]) .. ']', true)
        local text, edited = M.UITool.WithWidth(20, GUI.InputText, GUI, '##CrystallizeMark' .. key,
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
    if not state.MarkInputRight then GUI:TextColored(1, 0, 0, 1, '错误，请检查填写的内容!') end
end

local function crystallize(M, state, cfg)
    csv(M, state, cfg, 'CrystallizeTimePriority', 180, '优先级：')
    if combo(M, cfg, 'CrystallizeTimeBuffType', '红冰不分摊人：', 100, 162) == 2 then
        hint('  ※赤暴走含自动疾跑')
    end
    local pickup = combo(M, cfg, 'CrystallizeTimeType', '贡品拾取方式：', 110, 162)
    if pickup == 2 then
        GUI:TextColored(1, 1, 0, 1, '※科技算法已更新，兼容所有科技，无需额外设置。')
        GUI:TextColored(1, 1, 0, 1, '1.仅攻击1-4，仍需保证优先级正确。')
        GUI:TextColored(1, 1, 0, 1, '2.三种标记，会先看BUFF，再1左2右，不必优先级正确。')
    elseif pickup == 3 then
        GUI:TextColored(1, 1, 0, 1, '※蓝BUFF自动给自己标攻击1~4，根据标记指路。')
        GUI:TextColored(1, 1, 0, 1, '※红BUFF根据优先级分左右，请保证优先级正确！')
    end
    GUI:Text('--------------------------------------')
    GUI:BulletText('贡品拾取位置：')
    if pickup == 1 then crystallizeBuffs(M, cfg) else crystallizeMarks(M, state, cfg) end
    GUI:Text('--------------------------------------')
    local knockBack = combo(M, cfg, 'CrystallizeTimeKnockBack', '击退方案：', 80, 140)
    if knockBack == 1 then
        hint('   ※Y字击退自动开启防击退')
    elseif knockBack == 2 then
        combo(M, cfg, 'CrystallizeTimeKnockCType', '回返位置：', 80, 140)
    end
end

local function wingTower(M, state, cfg)
    if combo(M, cfg, 'DarkLightWingsType', '基本方案：', 80) == 1 then
        hint('  ※MT无脑去1塔对面，人群看左右刀')
        combo(M, cfg, 'DarkLightWingsTakeTowerType', '踩塔方案：', 80)
    else
        hint('  ※人群无脑下塔左边，坦克拉左右刀使下半场安全')
        cfg.DarkLightWingsTakeTowerType = 1
    end
    GUI:BulletText('踩塔位置： ')
    local fixed = cfg.DarkLightWingsTakeTowerType == 1
    if fixed then
        hint('   ※点击下面按钮快速设置： ')
        GUI:Dummy(10, 20)
        GUI:SameLine()
        if button('近战踩下塔', 115) then
            cfg.DarkLightWings = { Down = { 'D1', 'D2' }, Left = { 'H1', 'H2' }, Right = { 'D3', 'D4' } }
            M.InfoNoLog('近战踩1塔。')
        end
        GUI:SameLine()
        if button('治疗踩下塔', 115) then
            cfg.DarkLightWings = { Down = { 'H1', 'H2' }, Left = { 'D1', 'D2' }, Right = { 'D3', 'D4' } }
            M.InfoNoLog('治疗踩1塔。')
        end
        GUI:Text('   ----------------------------------')
    end
    local field = fixed and 'DarkLightWings' or 'DarkLightWings2'
    local labels = fixed and fixedWingLabels or orderedWingLabels
    for i, slot in ipairs(wingSlots) do
        if i == 3 then GUI:SameLine(0, fixed and 52 or 35) end
        csv(M, state, cfg[field], slot, 45, labels[i], not fixed and i == 1 and 113 or nil,
                true, '##' .. field .. '.' .. slot)
    end
end

local function polarizing(M, state, cfg)
    for i, label in ipairs(polarizingLabels) do
        if i % 2 == 0 then GUI:SameLine(0, 50) end
        csv(M, state, cfg.drawWinPolarizingOrder, i, 50, label, nil, true, '##drawWinPolarizing' .. i)
    end
end

local function diagrams(M, _, cfg)
    hint('※补充一些绘制')
    cfg.drawShit = M.UITool.Checkbox('地火', cfg.drawShit)
    GUI:SameLine(0, 120)
    cfg.drawAknMorn = M.UITool.Checkbox('分摊', cfg.drawAknMorn)
    cfg.drawWinLight = M.UITool.Checkbox('左右刀&远近', cfg.drawWinLight)
    GUI:SameLine(0, 75)
    cfg.drawWinPolarizing = M.UITool.Checkbox('挡枪', cfg.drawWinPolarizing)
end

local warningLines = {
    '一、如果你用A轴绘制',
    ' 1.如果你开启本工具[地火]，则需要关闭A轴中984.8、',
    ' 1097.4、1187.6中带有[Draw]内容',
    ' 2.如果你开启本工具[左右刀]，则需要关闭A轴中1029.9、',
    ' 1033.6、1147.4、 1150.3 中带有[Draw]内容',
    ' 3.如果你开启本工具[挡枪]且[非A+]，则需要关闭A轴中、',
    ' 1051.2~1065.6、1162.6~1177中带有[Draw]全部内容',
}
local function diagramWarnings()
    GUI:TextColored(1, 0, 0, 1, '※重要提示(防瞎眼)※')
    for _, line in ipairs(warningLines) do GUI:TextColored(1, 1, 0, 1, line) end
    hint('二、如果你用NyaDraw, 地火和左右刀有重复，请酌情关闭。')
end

local sections = {
    { '全局设置', { '1.一键默认', defaults }, { '2.配置文件工具', presets }, { '3.基础设置', basics } },
    { 'P1.绝命战士', { '1.八方分散&雾龙', protean }, { '2.双分组', catchTwo },
        { '3.雷火线', lightFire }, { '4.踩塔', takeTower } },
    { 'P2.希瓦·米特隆', { '1.钻石星辰', diamond }, { '2.镜中奇遇', mirrors }, { '3.光之暴走', lightRampant } },
    { 'P3.暗之巫女', { '1.时间压缩·绝', relativity }, { '2.启示录', apocalypse } },
    { 'P4.希瓦·米特隆&暗之巫女', { '1.光暗龙诗：', darkLit }, { '2.时间结晶：', crystallize } },
    { 'P5.潘多拉·米特隆', { '1.踩塔：', wingTower }, { '2.挡枪：', polarizing },
        { '3.绘图设置：', diagrams, diagramWarnings } },
}
local acknowledgements = {
    'megaminx、ppu、Shippo、kaze', 'Master Lee、String、SEA_Ai、倦、andraword', '各大挂群群友、DC群友',
}

local function drawTree(renderer, M, state, cfg)
    renderer(M, state, cfg)
    return true
end

local function drawContents(M, state)
    local main = M.Config.Main
    main.AnyOneReactionOn = M.UITool.Checkbox('关闭一些本插件和Anyone重复功能', main.AnyOneReactionOn)
    GUI:TextColored(0, 1, 0, 1, '※包含：P2滑冰瞄准器，P3自动背对，引导灯画图')
    GUI:Separator()
    GUI:TextColored(1, 0, 0, 1, '※所有非优先级八方均按照C开始逆时针一周填写')
    for _, section in ipairs(sections) do
        if GUI:CollapsingHeader(section[1]) then
            for i = 2, #section do
                local tree = section[i]
                if i > 2 and tree[1] ~= '2.挡枪：' then GUI:Separator() end
                GUI:SetNextTreeNodeOpened(true, GUI.SetCond_Appearing)
                local opened = M.UITool.WithTree(tree[1], nil, drawTree, tree[2], M, state, M.Config.FruCfg)
                if opened and tree[3] then tree[3]() end
            end
        end
    end
    if GUI:CollapsingHeader('特别鸣谢') then
        hint('※顺序不代表排名')
        for _, name in ipairs(acknowledgements) do
            GUI:Dummy(20, 3)
            GUI:SameLine()
            GUI:Text(name)
        end
    end
    GUI:SetWindowSize(410, 0)
end

function FruConfigUI.draw()
    local M = MuAiGuide
    local state = M.FruConfigUI
    if not state.open then return end
    if not M.MainUI or not M.MainUI.open then
        state.open, state.preset = false, nil
        return
    end
    M.UITool.PlaceNextToMain(M)
    GUI:SetNextWindowSize(300, 0, GUI.SetCond_Appearing)
    M.UITool.WithWindow('Fru Setting', state, drawContents, nil, M, state)
    M.SaveConfig(M.Config.FruGuidePath, M.Config.FruGuideFile, 'FruCfg')
end

return FruConfigUI
