local DancingMadUI = {}
-- 勾选框的标签整体右移了一个框宽(CTRL_W)，窗口同步加宽，右侧留白和以前一致
local width = 380
local phases = { 'P1', 'P2', 'P3', 'P4', 'P5' }
local titles = {
    'P1 凯夫卡·众神之像', 'P2 凯夫卡·神', 'P3 艾克斯迪斯&卡奥斯',
    'P4 凯夫卡&卡奥斯&新生艾克斯迪斯', 'P5 魔法少女?凯夫卡',
}
local p3DefaultOrder = { 'MT', 'ST', 'D1', 'D2', 'D3', 'D4', 'H1', 'H2' }
local roleGroup = { MT = 'T', ST = 'T', D1 = 'D', D2 = 'D', D3 = 'D', D4 = 'D', H1 = 'H', H2 = 'H' }
local switchTitles = { '总开关', '是否画图', '是否指路' }
local orderGroupLabels = { T = 'T##p3MarkOrderGroupT', D = 'D##p3MarkOrderGroupD', H = 'H##p3MarkOrderGroupH' }
local orderDetailLabels = { T = 'T 细分', D = 'D 细分', H = 'H 细分' }
local orderRoleLabels = {}
for _, role in ipairs(p3DefaultOrder) do
    orderRoleLabels[role] = role .. '##p3MarkOrderRole' .. roleGroup[role] .. role
end
local effectTypes = { 'Anyone文字', '游戏特效' }
local choices = {
    Fire1Type = { 'TN左 / DPS右', '闲人上 / 击退下' },
    Line2Type = { 'MT组上/ST组下', 'T远上/奶近下', '八人先C再A' },
    fixType = { '职能固定', '扇左钢右', '职能固定[近U]' },
    endTower = { '去A点方向', '去两塔之间' },
    trineDrawType = { '只画当前一次', '当前和下次预览' },
    trineSafeType = { '双T逆时针/人群顺时针', '双T顺时针/人群逆时针' },
    superJump = { 'D3', 'D4' },
    kickType = { 'THHT', 'HTH', '8人一起' },
    markType = { '不标记', '标记自身(随机)', '标记全队', '标记自身(优先级)', '补位标记' },
    takeTowerType = { '关闭放圈', 'NOCCHH', '盗火' },
    towerHeading = { '脚跟方向', '脚尖方向' },
    towerGround = { '面基', '场基' },
    moveEffect = effectTypes,
    eyeEffect = effectTypes,
    disType = { 'D左TH右', 'TH左D右' },
    eyeType = { '盗火固定式', '眼进人群出', '眼动人前人后', '其他(关闭)' },
    forsakenType = { '斜点全顺', '其他(关闭)' },
    forsakenTypeStart = { '左下:4', '右下:3', '右上:2', '左上:1' },
}
local lockTip = '开启后会完全禁止可能会改变面向的事, \n\n约等于停手, 请谨慎使用'
local markTip = '标记自身(随机): 龙诗同款,自动123先到先得\n\n标记全队: 如果有人噶了导致没有BUFF会不标记\n\n标记自身(优先级): 按照设置的优先级分配123, 如果有人嘎了没BUFF可能会错\n\n  举例, 假设优先级为[MT,ST,D1,D2,D3,D4,H1,H2], \n\n  1.你是D3 buff为第2目标, 且同组点名为MT,D1,D3, 此时你标记为锁链3\n\n  2.你是H1 buff为第1目标, 且同组点名为MT,H1,H2, 此时你标记为攻击2 \n\n标记全队和标记自身(优先级)共用同一套标记优先级.\n原有优先级方案不自动修正被占用的号.\n\n补位标记: 本人先不标, 等同Buff组其余人标记齐后补唯一空号.\n攻击1和2 -> 攻击3; 锁链1和3 -> 锁链2; 禁止1 -> 禁止2.\n只补本人, 不改队友标记; 缺Buff或同组标记不齐时继续等待.'

-- 行首对齐：勾选框、圆点这些"行首部件"都排在正文列左侧，文字统一落在 TEXT_X。
-- 字号由用户系统决定，所以这些宽度都按当前字体实测，不写死像素。
local BULLET_W, CTRL_W, PAD, TEXT_X, CHIP_X
-- 这套排版全部是按「窗口左边 + 绝对 x」写的，内嵌进主界面正文栏并加了 Indent 之后，
-- 绝对 x 不会跟着 Indent 走（SameLine 的绝对偏移不认 Indent），整块会歪回左边。
-- 所以块内所有绝对 x 统一加一个 BLOCK_X：内嵌时等于当前缩进量，独立窗口时为 0。
local BLOCK_X = 0
local GAP = 8                                   -- 标签文字与右侧控件的间隙
local function measure()
    if TEXT_X then return end
    local style = GUI:GetStyle() or {}
    local function styleOf(name)
        local value = style[name]
        return value and value.x
    end
    local lineH = tonumber(GUI:GetTextLineHeight()) or 0
    if lineH <= 0 then lineH = 18 end
    local frameH = tonumber(GUI:GetFrameHeight()) or 0
    if frameH <= 0 then frameH = lineH + 8 end
    local inner = styleOf('iteminnerspacing') or 4
    BULLET_W = lineH + inner                    -- BulletText 圆点占的宽度
    CTRL_W = frameH + inner                     -- 勾选框占的宽度
    PAD = styleOf('windowpadding') or 8
    TEXT_X = PAD + CTRL_W                       -- 正文文字列
    CHIP_X = TEXT_X + math.floor(lineH * 5.4 + 0.5) -- 标签后面接拖拽标签的固定列
end

local function indent(x)
    GUI:Dummy(0, 0)
    GUI:SameLine(BLOCK_X + (x or TEXT_X), 0)
end

-- 小标题：黑点探到正文列之外，标题文字用绝对偏移钉死在 TEXT_X。
-- BulletText 内部的前进量按字体自己算，和实测值差几像素，所以拆成 Bullet + SameLine。
local function section(text)
    indent(TEXT_X - BULLET_W)
    GUI:Bullet()
    GUI:SameLine(BLOCK_X + TEXT_X, 0)
    GUI:Text(text)
end

-- 标签行：文字统一从 TEXT_X 起，右侧控件默认紧跟文字（间隙 GAP），不写死像素偏移
local function label(tool, text, at)
    indent()
    text = (text:gsub('^ +', ''):gsub(' +$', ''))
    tool.AddLabel(text, true, BLOCK_X + (at or (TEXT_X + GUI:CalcTextSize(text) + GAP)))
end

-- 一组"文本+下拉"共用的控件列：按组里最长的标签实测，标签列和下拉列因此各自对齐
local function textColumn(names)
    local maxW = 0
    for _, name in ipairs(names) do
        maxW = math.max(maxW, GUI:CalcTextSize((name:gsub('^ +', ''):gsub(' +$', ''))))
    end
    return TEXT_X + maxW + GAP
end

local function advice(text)
    indent()
    GUI:TextColored(1, 0, 0, 1, (text:gsub('^ +', '')))
end

local function checkbox(tool, cfg, field, title, tooltip)
    indent(TEXT_X)                  -- 框和上一行的文字左对齐，标签排在框后面
    cfg[field] = tool.Checkbox(title, cfg[field])
    if tooltip then tool.Tooltip(tooltip) end
    return cfg[field]
end

local function combo(tool, cfg, key, id, name, itemWidth, tooltip, offset)
    label(tool, name, offset)
    local items = choices[key]
    local value, changed = tool.Combo(id, cfg[key], items, itemWidth, #items)
    cfg[key] = value
    if tooltip then tool.Tooltip(tooltip) end
    return changed
end

local function split(text)
    return MuAiGuide.StringSplit(text, ',')
end

local function csv(M, state, cfg, key, id, name, tooltip)
    local tool = M.UITool
    label(tool, name)
    local value, changed = tool.CsvInput(state, id, id, M.StringJoin(cfg[key], ','), split, 175)
    if changed then cfg[key] = value end
    if tooltip then tool.Tooltip(tooltip) end
end

local function addOrderRole(cache, seen, role)
    local group = roleGroup[role]
    if not group or seen[role] then return end
    seen[role] = true
    local roles = cache.roles[group]
    if not roles then
        roles = {}
        cache.roles[group] = roles
        cache.groups[#cache.groups + 1] = group
    end
    roles[#roles + 1] = role
end

local function groupedOrder(groups, roles)
    local order = {}
    for _, group in ipairs(groups) do
        for _, role in ipairs(roles[group]) do order[#order + 1] = role end
    end
    return order
end

local function orderState(state, source)
    local count = 0
    if type(source) == 'table' then
        while source[count + 1] ~= nil do count = count + 1 end
    end
    local cache = state.orderCache
    if cache and #cache.source == count then
        local i = 1
        while i <= count and cache.source[i] == source[i] do i = i + 1 end
        if i > count then return cache end
    end
    cache = { source = {}, roles = {}, groups = {}, groupTips = {}, roleTips = {} }
    local seen = {}
    for i = 1, count do
        cache.source[i] = source[i]
        addOrderRole(cache, seen, source[i])
    end
    for _, role in ipairs(p3DefaultOrder) do addOrderRole(cache, seen, role) end
    for _, group in ipairs(cache.groups) do
        cache.groupTips[group] = '按住拖动调整优先级; 点击编辑 ' .. group .. ' 组内部顺序: '
                .. table.concat(cache.roles[group], '/')
        cache.roleTips[group] = '按住拖动调整 ' .. group .. ' 组内部优先级'
    end
    cache.summary = table.concat(groupedOrder(cache.groups, cache.roles), '/')
    state.orderCache = cache
    return cache
end

local function saveOrder(cfg, groups, roles)
    cfg.markOrder = groupedOrder(groups, roles)
    cfg.markOrderSelf = groupedOrder(groups, roles)
end

local function moveOrder(list, from, to)
    if from == to then return end
    local copy = { unpack(list) }
    table.insert(copy, to, table.remove(copy, from))
    return copy
end

local function drawChips(tool, state, items, scope, tips)
    local moved
    local group = scope == 'group'
    local labels = group and orderGroupLabels or orderRoleLabels
    for index, item in ipairs(items) do
        if index > 1 then
            GUI:SameLine(0, 4)
            GUI:Text('>')
            GUI:SameLine(0, 4)
        end
        local clicked = GUI:Button(labels[item], group and 30 or 34, 22)
        local hovered = GUI:IsItemHovered(GUI.HoveredFlags_AllowWhenBlockedByPopup
                + GUI.HoveredFlags_AllowWhenBlockedByActiveItem + GUI.HoveredFlags_AllowWhenOverlapped)
        tool.Tooltip(group and tips[item] or tips)
        local drag = state.orderDrag
        if group and clicked and not (drag and drag.moved) then
            if state.orderGroup == item then state.orderGroup = nil else state.orderGroup = item end
        end
        if hovered and GUI:IsMouseDown(0) then
            if not drag or drag.scope ~= scope then
                state.orderDrag = { scope = scope, item = item, index = index, moved = false }
            elseif drag.item ~= item then
                local updated = moveOrder(moved or items, drag.index, index)
                if updated then drag.index, drag.moved, moved = index, true, updated end
            end
        end
    end
    if state.orderDrag and not GUI:IsMouseDown(0) then state.orderDrag = nil end
    return moved
end

local function drawMarkOrder(tool, state, cfg, order)
    local cache = orderState(state, order)
    label(tool, ' 目标优先级', CHIP_X)
    GUI:TextColored(0.75, 0.75, 0.75, 1, '左侧优先, 拖 H/D/T 调整, 点开细分')
    label(tool, ' 标记目标 ', CHIP_X)
    local groups = drawChips(tool, state, cache.groups, 'group', cache.groupTips)
    if groups then
        saveOrder(cfg, groups, cache.roles)
        cache = orderState(state, cfg.markOrder)
    end
    indent(CHIP_X)
    GUI:TextColored(0.75, 0.75, 0.75, 1, cache.summary)
    local group = state.orderGroup
    if group then
        label(tool, orderDetailLabels[group], CHIP_X)
        local moved = drawChips(tool, state, cache.roles[group], group, cache.roleTips[group])
        if moved then
            local roles = { T = cache.roles.T, D = cache.roles.D, H = cache.roles.H }
            roles[group] = moved
            saveOrder(cfg, cache.groups, roles)
        end
    end
end

-- 开关表：不用 Columns（它按等分排，表头和框对不上），改成自己算位置。
-- 阶段名在 TEXT_X，四个元素（阶段名 + 三个框）之间等间距。
-- 宽度取窗口实际宽度，不取 width 常量：窗口被 ImGui 撑宽时整块才不会偏到左边。
local function drawSwitches(tool, cfg)
    local labelW = GUI:CalcTextSize('P1')
    local innerW = tonumber(GUI:GetWindowWidth()) or width
    local left = BLOCK_X + TEXT_X
    local right = innerW - TEXT_X
    -- 内嵌进正文栏后可用宽度只有三百多，按原来的左右留白算会把框挤出去，窄的时候右侧只留内边距
    if right - left < labelW + CTRL_W * #switchTitles + 8 * #switchTitles then
        right = innerW - PAD
    end
    local span = math.max(right - left, labelW + CTRL_W * #switchTitles)
    local gap = math.floor((span - labelW - CTRL_W * #switchTitles) / #switchTitles)
    if gap < 2 then gap = 2 end
    local function boxX(index)                          -- 第 index 个框的左边缘
        return left + labelW + gap * index + CTRL_W * (index - 1)
    end
    for index, title in ipairs(switchTitles) do
        -- 表头压在各自框上方居中
        local tx = boxX(index) + math.floor((CTRL_W - GUI:CalcTextSize(title)) / 2)
        if index == 1 then
            GUI:Dummy(0, 0)          -- 表头另起一行
        end
        GUI:SameLine(tx, 0)
        GUI:TextColored(0.7, 0.7, 0.7, 1, title)
    end
    GUI:Separator()
    for _, phase in ipairs(phases) do
        local part = cfg[phase]
        GUI:Dummy(0, 0)
        GUI:SameLine(left, 0)
        GUI:Text(phase)
        GUI:SameLine(boxX(1), 0)
        part.enable = tool.Checkbox('##' .. phase .. 'enable', part.enable)
        GUI:SameLine(boxX(2), 0)
        part.draw = tool.Checkbox('##' .. phase .. 'draw', part.draw)
        GUI:SameLine(boxX(3), 0)
        part.guide = tool.Checkbox('##' .. phase .. 'guide', part.guide)
    end
    GUI:Separator()
end

local function drawGlobal(M, state)
    local tool = M.UITool
    tool.DrawPresetBar(M, {
        state = state, path = M.Config.DmuGuidePath, configKey = 'DmuCfg', explorer = true,
        listKey = 'DmuCustomList', indexKey = 'DmuCustomListIndex', reserved = 'GuideConfig',
        default = M.CreateDmuDefaultCfg, rows = 30, indent = TEXT_X,
    })
    local cfg = M.Config.DmuCfg
    GUI:Separator()
    drawSwitches(tool, cfg)
    section('真假冰和雷')
    checkbox(tool, cfg, 'BindEffect', '屏蔽真假AOE特效##effectBind',
            '勾选后屏蔽特效, 并且采用A+画紫色危险区\n\n未勾选使用ImGui画图显示黄色危险区')
end

local function drawP1(M, state, cfg)
    local tool = M.UITool
    section('一神')
    cfg.Fire1Type = cfg.Fire1Type or 1
    combo(tool, cfg, 'Fire1Type', '##P1Fire1Type', ' 站位方案: ', 175,
            '上为场地北侧安全区, 下为南侧安全区.\n按击退连线分组, 分摊和分散均适用.\n击退前先去接击退位置, 击退后去下方安全区.\n请在开战前选择.')
    csv(M, state, cfg, 'BeamOrder', '##BeamOrder', ' 激光站位顺序  ')
    section('二神')
    label(tool, ' 站位方案: ')
    local current = cfg.blackMudType == 2 and 3 or cfg.Line2Type
    local selected = tool.Combo('##P1Line2Type', current, choices.Line2Type, 165, #choices.Line2Type)
    if selected == 3 then cfg.blackMudType = 2 else cfg.Line2Type, cfg.blackMudType = selected, 1 end
    tool.Tooltip('八人先C再A: 两轮在离场中12米的C, A侧放泥.\n放泥后重力组回中, 石头组面向Boss左MT组, 右ST组分散, 第二轮整体旋转半圈.\n默认预站位TN上, DPS下; 实际已组成的四人组优先.\n三名受击退者去对面踩泥, 原击退源留在原侧, 和对面过来的三人一起踩泥.\n八层全消后结束本段指路.请在开战前选择.')
    section('唰啦啦传送')
    advice(' 攻略: 回转寿司, 相同buff优先正点放  ')
    checkbox(tool, cfg, 'transUnOpt', '开启近战负优化[寿司优化]##P1transUnOpt',
            '启动后混乱在外, 睡眠在内 \n\n纯粹是特么的负优化!')
    section('最后雷火')
    advice(' 攻略: 固定式')
    if checkbox(tool, cfg, 'autoLookAt', '自动调整面向##P1autoLookAt') then
        GUI:SameLine(0, 13)
        cfg.hardLock = tool.Checkbox('使用更严格的硬锁定##P1HardLockFace', cfg.hardLock)
        tool.Tooltip(lockTip)
    end
end

local function drawP2(M, _, cfg)
    local tool = M.UITool
    if cfg.fixType == 4 then cfg.fixType, cfg.completeConeLeft = 1, true end
    section('8次踩塔')
    advice(cfg.completeConeLeft and ' 攻略: 完全扇左钢右, 闲人随点名' or ' 攻略: 混合优化, 闲人固定')
    combo(tool, cfg, 'fixType', '##T8fixType', ' 固定方式: ', 165)
    checkbox(tool, cfg, 'completeConeLeft', '完全扇左钢右##P2CompleteConeLeft',
            '可与职能固定或职能固定[近U]组合, 保留对应的普通或近U站位.\n踩塔扇形在左, 钢铁在右, 闲人按最近点名分侧.\n第八轮闲人沿用第七轮左右塔分组, 不等待不存在的新点名.\n优先于偶数塔上扇下钢, 左右以面向Boss为准.请在开战前选择.')
    checkbox(tool, cfg, 'useBbyPos', 'BBY站位##P2UseBbyPos', '勾选后使用宝宝椅站位')
    if not cfg.completeConeLeft then
        checkbox(tool, cfg, 'evenConeCircle', '偶数塔上扇下钢##P2EvenConeCircle',
                '偶数塔两边都是靠Boss扇形, 靠外钢铁, 不需要队伍编号标记.\n第2/6轮: 同塔新点名不同留边, 相同则后位换边.\n第4/8轮: 同类点名按T, H, 近战, 远程优先分左右.\n闲人两侧接扇, 对面引导分身; 优先于BBY偶数站位.\n奇数塔仍按上方设置.请在开战前选择.')
    end
    combo(tool, cfg, 'endTower', '##endTower', ' 最后一脚: ', 120)
    section('异三角')
    combo(tool, cfg, 'trineDrawType', '##trineDrawType', ' 画图方案: ', 140)
    cfg.trineSafeType = cfg.trineSafeType or 1
    combo(tool, cfg, 'trineSafeType', '##trineSafeType', ' 安全区方案: ', 176,
            '双T安全区以A点(12点)为基准且包含A方向，人群安全区不含A方向：\n' ..
            '方案1：双T逆时针第一个第一轮小三角，人群顺时针第一个。\n' ..
            '方案2：双T顺时针第一个第一轮小三角，人群逆时针第一个。\n' ..
            '左右刀结束后指路到死刑判定，并避开后续轮次钢铁危险区。')
end

local function drawP3(M, state, cfg)
    local tool = M.UITool
    section('一运')
    advice(' 攻略: 逃课, 夜音式')
    csv(M, state, cfg, 'fireBuffOrder', '##fireBuffOrder', ' 火BUFF左右优先级 ')
    combo(tool, cfg, 'superJump', '##superJump', ' 谁引导超级跳:   ', 40)
    combo(tool, cfg, 'kickType', '##P3kickType', ' 击退站位方案:   ', 100)
    if checkbox(tool, cfg, 'LockFace', '自动调整面向##p3LockFace') then
        GUI:SameLine(0, 13)
        cfg.HardLockFace = tool.Checkbox('使用更严格的硬锁定##HardLockFace', cfg.HardLockFace)
        tool.Tooltip(lockTip)
    end
    checkbox(tool, cfg, 'autoTargetEx', '击退前自动切换到EX防止出现锁面向问题##autoTargetEx',
            'BUFF剩余10秒锁定, BUFF消失停止, 检查\n\n到目标不对会一直tab小艾, 谨慎使用!')
    section('二运')
    advice(' 攻略: 盗火, 按标记顺序')
    advice(' 以巨大凯夫卡为12点顺时针找线')
    checkbox(tool, cfg, 'slapHappyDraw', '响亮亮耳光-范围画图##slapHappyDraw', '分摊/分散60度扇形画图开关.')
    checkbox(tool, cfg, 'slapHappyDir', '响亮亮耳光-站位箭头##slapHappyDir', '根据当前职能画一个你该去的地方的箭头')
    checkbox(tool, cfg, 'takeLineAttack12', '攻击1接两根##takeLineAttack12',
            '在第1波中, 先由攻击2接第一根, 然后由攻击1同时接后面两根')
    GUI:SameLine(0, 18)
    cfg.takeLineStop22 = tool.Checkbox('禁止2接两根##autoLookAt', cfg.takeLineStop22)
    tool.Tooltip('在第4波中, 先由禁止2接两根, 然后由禁止1接最后一根')
    combo(tool, cfg, 'markType', '##P3markType', ' 标记类型:  ', 150, markTip)
    checkbox(tool, cfg, 'markHit', '播报当前标记类型##p3markHit', '勾选后会在进入到P3阶段提示当前标记类型.')
    if cfg.markType == 2 or cfg.markType == 4 then
        checkbox(tool, cfg, 'delayMark', '延迟标记##p3delayMark',
                '勾选后会自动检查队友标记情况, 有标记才会标记自己; 否则Buff出来就标.')
    end
    if cfg.markType == 3 then drawMarkOrder(tool, state, cfg, cfg.markOrder) end
    if cfg.markType == 4 then drawMarkOrder(tool, state, cfg, cfg.markOrderSelf) end
    section('放圈踩塔')
    advice(' 攻略: 盗火orCCHH, 其他请选择关闭')
    -- 这四行共用一列，标签和下拉各自对齐
    local col = textColumn({ ' 方案设置:  ', ' 踩塔12点:  ', ' 踩塔左右:  ', ' 冰封提示方式:' })
    local changed = combo(tool, cfg, 'takeTowerType', '##takeTowerType', ' 方案设置:  ', 100,
            '修改这里选项为CCHH或者盗火时, 下面两个选项\n\n会自动修改, 如果你打的是标准的CCHH或者\n\n盗火, 请勿手动修改下方的两个设置', col)
    if changed and cfg.takeTowerType >= 2 then
        cfg.towerGround, cfg.towerHeading = cfg.takeTowerType == 2 and 2 or 1, 1
    end
    combo(tool, cfg, 'towerHeading', '##towerHeading', ' 踩塔12点:  ', 100, nil, col)
    combo(tool, cfg, 'towerGround', '##P3towerGround', ' 踩塔左右:  ', 100,
            '面基:以当前自身面向BOSS时的左右分组踩塔\n\n场基:以当前12点为基准进行左右分组踩塔', col)
    combo(tool, cfg, 'moveEffect', '##P3moveEffect', ' 冰封提示方式:', 110, nil, col)
end

local function drawP4(M, _, cfg)
    local tool = M.UITool
    advice(' 攻略: 盗火, MWW, 不同的地方做了选项')
    if checkbox(tool, cfg, 'sendMacro', '发宏##p4sendMacro',
            '在第三次大十字读条判定在小队频道发宏, \n\n发的是最终解法, 不是绿玩宏, 请谨慎使用!') then
        checkbox(tool, cfg, 'useEcho', '不发小队而是发默语##p4useEcho', nil)
    end
    -- 这四行共用一列，标签和下拉各自对齐
    local col = textColumn({ ' 动静提示方式:', ' 石化眼提示方式:', ' 雷/水BUFF分散: ', ' 石化眼站位:  ' })
    combo(tool, cfg, 'moveEffect', '##P4moveEffect', ' 动静提示方式:', 120, nil, col)
    combo(tool, cfg, 'eyeEffect', '##P4eyeEffect', ' 石化眼提示方式:', 120, nil, col)
    combo(tool, cfg, 'disType', '##P4disType', ' 雷/水BUFF分散: ', 120, nil, col)
    combo(tool, cfg, 'eyeType', '##P4eyeType', ' 石化眼站位:  ', 120,
            '盗火固定式: 全员根据自己职能站位, 甚至不需要调整面向\n\n眼进人群出: 眼进圈, 其他人出去, 大家根据真假调整面向(只有眼睛有指路)\n\n眼动人前人后: 人群不动根据雷安全区站在AC方向目标圈上, 眼根据真假进圈或者人群背后(仅支持标准AC站位)', col)
    if cfg.eyeType == 3 then
        checkbox(tool, cfg, 'baseOnDanger', '石化眼以危险直条为12点##p4baseOnDanger',
                '勾选: 以危险直条为12点\n\n不勾: 原版AC固定站位')
    end
    if checkbox(tool, cfg, 'autoLook', '自动调整面向##p4LockFace',
            '看向/背对点名2人连线中点, 如果2人离得很远, \n\n且解法为非共线站位, 还是可能吃!') then
        -- 硬锁定是"自动调整面向"的进阶项，跟同一行，别拆成两行
        GUI:SameLine(0, 13)
        cfg.harkLock = tool.Checkbox('使用更严格的硬锁定##P4HardLockFace', cfg.harkLock)
        tool.Tooltip(lockTip)
    end
end

local function drawP5(M, state, cfg)
    local tool = M.UITool
    section('疯狂交响曲')
    checkbox(tool, cfg, 'isLeaning', '斜米站位##p5isLeaning', '不勾选就是常规八方')
    csv(M, state, cfg, 'jobOrder', '##P5MaddeningOrchestraOrder', ' 站位顺序:  ', '顺序: C(下)开始逆时针一周')
    section('混沌末世(地火)')
    checkbox(tool, cfg, 'groundFireGuide', '两步法指路##P5groundFireGuide',
            '单独控制混沌末世的两步法动态指路; 同时需要开启P5"是否指路"\n\nPS: 本功能由String佬开发, 感谢!~')
    label(tool, ' 预警次数:  ')
    local count, changed = tool.WithWidth(100, GUI.InputInt, GUI, '##P5groundCnt', cfg.groundCnt, 1, 1)
    tool.Tooltip('预警颜色: 第1~5个圈颜色分别为红, 橙, 黄, 靛蓝, 绿, 超过5个固定为绿色\n\n请根据自身情况调整数量, 建议3~4, 数量过多可能会花!\n\nPS: 设置为0表示关闭')
    if changed then cfg.groundCnt = math.max(0, math.min(7, count)) end
    section('遗弃末世(软狂暴)')
    advice(' 攻略: 斜点出发, 全顺, 其他方案请选择关闭!')
    checkbox(tool, cfg, 'showBlackHole', '显示黑洞范围##P5showBlackHole')
    combo(tool, cfg, 'forsakenType', '##P4ForsakenType', ' 跑位方案:  ', 100)
    if cfg.forsakenType == 1 then
        combo(tool, cfg, 'forsakenTypeStart', '##P5forsakenTypeStart', ' 跑位起点:  ', 100)
    end
end

local renderers = { drawP1, drawP2, drawP3, drawP4, drawP5 }

-- 手风琴：分组互斥展开，点已展开的那个就全部收起（0 = 全收起，nil = 还没初始化）。
-- 开合只认 state.section 一处，点击只记到 state.nextSection、下一帧开头才生效，
-- 这样每一帧里箭头和内容都出自同一个状态，不会出现错位的那一帧闪烁。
local function accordion(state, index, text)
    local shouldOpen = state.section == index
    GUI:SetNextTreeNodeOpened(shouldOpen, GUI.SetCond_Always)
    local nowOpen = GUI:CollapsingHeader(text)
    -- 点击时 ImGui 已把这个标题翻转，返回值与期望不一致即说明被点了；留到下一帧生效
    if type(nowOpen) == 'boolean' and nowOpen ~= shouldOpen and state.nextSection == nil then
        state.nextSection = nowOpen and index or 0
    end
    return state.section == index
end

local function drawInline(M, state)
    measure()
    -- 内嵌进页里时块要跟着 Indent 一起右移：绝对 x 的基准取当前行首位置
    local startX = tonumber(GUI:GetCursorPosX()) or PAD
    BLOCK_X = startX > PAD and startX - PAD or 0
    if state.section == nil then state.section = 1 end
    -- 上一帧点下的开合在这里统一生效，之后整帧都按新状态画
    if state.nextSection ~= nil then
        state.section, state.nextSection = state.nextSection, nil
    end
    if accordion(state, 1, '全局设置') then drawGlobal(M, state) end
    for index, key in ipairs(phases) do
        local cfg = M.Config.DmuCfg[key]
        if cfg.enable and accordion(state, index + 1, titles[index]) then
            renderers[index](M, state, cfg)
        end
    end
end

-- 独立窗口版：内容画完再把窗口收到固定宽（内嵌进页里时不能改窗口尺寸）
local function drawContentsInWindow(M, state)
    drawInline(M, state)
    GUI:SetWindowSize(width, 0)
end

-- 内嵌进页里用这个：内容只画正文，不改窗口尺寸；BLOCK_X 由 drawInline 按当前缩进取
function DancingMadUI.drawContents(M, state)
    drawInline(M, state)
end

function DancingMadUI.draw()
    local M = MuAiGuide
    local state = M.DancingMadUI
    if not state.open then return end
    local tool = M.UITool
    tool.PlaceNextToMain(M)
    GUI:SetNextWindowSize(width, 0, GUI.SetCond_Appearing)
    tool.WithWindow('Dmu Setting', state, drawContentsInWindow, nil, M, state)
    M.SaveConfig(M.Config.DmuGuidePath, M.Config.DmuGuideFile, 'DmuCfg')
end

return DancingMadUI
