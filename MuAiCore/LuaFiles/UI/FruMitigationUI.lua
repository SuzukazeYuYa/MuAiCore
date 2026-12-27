local FruMitigationUI = {}
local titles = { '绝命战士', '希瓦·米特隆', '暗之巫女', '希瓦·米特隆&暗之巫女', '潘多拉希瓦·米特隆' }
local mitigateInvuln = { '自己减伤', '自己无敌' }
local tankBoth = { '自己减伤', '自己无敌', '搭档减伤', '搭档无敌' }
local invulnBoth = { '自己无敌', '搭档无敌' }
local dance = { '自己减伤', '自己无敌', '搭档无敌' }
local akhMorn = { '自己减伤', '搭档减伤', '不单吃' }
local tankRows = {
    { { 'P1_Death1', '第一次死刑:', tankBoth }, { 'P1_Death2', '第二次死刑:', tankBoth } },
    { { 'P2_Open', '开场死刑:', invulnBoth } },
    { { 'P3_BlackRing', '黑色光环:', tankBoth }, { 'P3_DarkestDance', '暗夜舞蹈:', tankBoth } },
    { { 'P4_DarkestDance', '暗夜舞蹈:', dance }, { 'P4_AkhMorn1', '死亡轮回1:', akhMorn },
        { 'P4_AkhMorn2', '死亡轮回2:', akhMorn } },
    { { 'P5_Death1', '第一波死刑:', mitigateInvuln }, { 'P5_Death2', '第二波死刑:', mitigateInvuln } },
}
local defaults = {
    tank = { { '读取MT默认', 'tank_mt_default.lua' }, { '读取ST默认', 'tank_st_default.lua' } },
    melee = { { '读取D1默认', 'melee_d1_default.lua' }, { '读取D2默认', 'melee_d2_default.lua' } },
    magic = { { '读取D2默认', 'magic_d2_default.lua' }, { '读取D4默认', 'magic_d4_default.lua' } },
    [31] = { { '读取默认', 'rdps_default_mch.lua' } },
    [23] = { { '读取默认', 'rdps_default_brd.lua' } },
    [38] = { { '读取默认', 'rdps_default_dnc.lua' } },
}
local extras = { [20] = 'melee_monkEx.lua', [39] = 'melee_reaperEx.lua', [35] = 'magic_redmEx.lua', [42] = 'magic_pcmEx.lua' }
local timelines = {
    [19] = ' 请继承时间轴: \n   1.Jackpot\\fru-Tank-Self-Pld\n   2.Jackpot\\fru-Tank-Team',
    [32] = ' 请继承时间轴: \n   1.Jackpot\\fru-Tank-Self-Drk\n   2.Jackpot\\fru-Tank-Team',
    tank = ' 请继承时间轴: \n   暂不支持, 有能力请自行开发',
    melee = ' 请继承时间轴: MuAi\\MuAiMitigationMeleeFru',
    range = ' 请继承时间轴: MuAi\\MuAiMitigationRangeFru',
    magic = ' 请继承时间轴: MuAi\\MuAiMitigationMagicFru',
}
local credits = {
    { '构思&方案: ', 'Jackpot, CatZ' }, { 'UI: ', 'MuAi' },
    { '坦克减伤: ', 'Jackpot' }, { 'DPS减伤: ', 'MuAi' },
}

local function jobRole(M, job)
    if M.IsTank(job) then return 'tank' end
    if M.IsMelee(job) then return 'melee' end
    if M.IsRange(job) then return 'range' end
    if M.IsMagic(job) then return 'magic' end
end

local function alignedText(text, indent, bullet)
    GUI:Dummy(indent, 10)
    GUI:SameLine(0, 0)
    GUI:AlignFirstTextHeightToWidgets()
    if bullet then GUI:BulletText(text) else GUI:Text(text) end
end

local function drawTeamRows(aoes, first, last, cfg, skills, tool)
    for i = first, last do
        local aoe = aoes[i]
        local row = cfg[aoe.key]
        local target = row and row.Target ~= nil and skills[1]
        local field = row and row.Field ~= nil and skills[2]
        if target or field then
            alignedText(aoe.name, 2, false)
            GUI:NextColumn()
            if target then
                alignedText(target, 25)
                GUI:SameLine(0, 10)
                row.Target = tool.Checkbox('##Target' .. aoe.key, row.Target)
            end
            GUI:NextColumn()
            if field then
                alignedText(field, 15)
                GUI:SameLine(0, 10)
                row.Field = tool.Checkbox('##Field' .. aoe.key, row.Field)
            end
            GUI:NextColumn()
        end
    end
end

local function sendSkill(aoes, cfg, skill, key, space, channel)
    if skill == nil then return end
    local text, phase, started
    for _, aoe in ipairs(aoes) do
        local row = cfg[aoe.key]
        if row and row[key] then
            if not started then SendTextCommand(channel .. skill); started = true end
            if text and aoe.p ~= phase then SendTextCommand(channel .. text); text = nil end
            text = text and (text .. aoe.macroInfo .. space) or ('P' .. aoe.p .. ': ' .. aoe.macroInfo .. '  ')
            phase = aoe.p
        end
    end
    if text then SendTextCommand(channel .. text) end
end

local function drawTeam(M, state, cfg, role, skills)
    local tool, aoes = M.UITool, M.FruMitigation.AoeNames
    local first = 1
    while first <= #aoes do
        local phase = aoes[first].p
        local last = first
        while last < #aoes and aoes[last + 1].p == phase do last = last + 1 end
        GUI:Separator()
        GUI:BulletText('P' .. phase .. '. ' .. titles[phase])
        GUI:Separator()
        tool.WithColumns(3, 'TableExample', false, drawTeamRows, aoes, first, last, cfg, skills, tool)
        first = last + 1
    end
    if role == 'melee' then
        GUI:Separator()
        GUI:BulletText('自动极限技')
        GUI:Dummy(20, 10)
        GUI:SameLine()
        tool.AddLabel('自动P3极限技', true, 130)
        cfg.AutoLB1 = tool.Checkbox('##AutoLB1', cfg.AutoLB1)
        GUI:SameLine(0, 50)
        tool.AddLabel('自动P5极限技', true, 293)
        cfg.AutoLB2 = tool.Checkbox('##AutoLB2', cfg.AutoLB2)
    end
    GUI:Separator()
    GUI:PushTextWrapPos(0)
    GUI:TextColored(1, 0, 0, 1, '※请谨慎使用, 慎防挂友认亲!')
    GUI:TextColored(1, 0, 0, 1, '※默语默认打钩, 此状态下发送到默语, 可以复制出去做宏.')
    GUI:TextColored(1, 0, 0, 1, '※默语取消打钩, 则直接发送到小队频道!(慎用)')
    GUI:PopTextWrapPos()
    GUI:Button('发送团队减伤', 270, 20)
    local send = GUI:IsItemClicked(0)
    GUI:SameLine()
    state.sendEcho = tool.Checkbox('默语', state.sendEcho ~= false)
    if send then
        local channel = state.sendEcho and '/e ' or '/p '
        sendSkill(aoes, cfg, skills[1], 'Target', '  ', channel)
        sendSkill(aoes, cfg, skills[2], 'Field', ' ', channel)
    end
end

local function drawTankRows(rows, tank, tool, popupRows)
    for _, row in ipairs(rows) do
        alignedText(row[2], 10, true)
        GUI:NextColumn()
        local key = row[1]
        local value, changed = tool.Combo('##' .. key, tank[key] or 1, row[3], 100, popupRows)
        if changed then tank[key] = value end
        GUI:NextColumn()
    end
end

local function drawTank(tank, tool)
    for phase, rows in ipairs(tankRows) do
        if phase > 1 then GUI:Separator() end
        GUI:BulletText('P' .. phase .. '.' .. titles[phase])
        GUI:Separator()
        tool.WithColumns(2, '##Tank' .. phase, false, drawTankRows, rows, tank, tool, phase == 5 and 2 or 4)
    end
end

local function drawDefaults(M, job, role)
    GUI:Separator()
    -- 普通文本（不带圆点）：和上面三个小节里的条目区分开，不再看起来像某一节的子项
    GUI:Text('使用默认配置: ')
    GUI:Dummy(0, 20)
    GUI:SameLine()
    GUI:Button('清空选择', 90, 20)
    if GUI:IsItemClicked(0) then M.Config.FruMitigation = M.FruMitigation.LoadDefault(job) end
    for index, row in ipairs(defaults[job] or defaults[role] or {}) do
        GUI:SameLine(0, 10)
        GUI:Button(row[1], 90, 20)
        if GUI:IsItemClicked(0) then
            M.FruMitigation.LoadDefaultByName(row[2])
            if extras[job] and (role ~= 'magic' or index == 1) then
                M.FruMitigation.LoadDefaultByNameEx(extras[job], false)
            end
        end
    end
end

-- 内部小节互斥：同组标题只能开一个，点已展开的那个收起（0 = 全收起）。
-- 和主界面同一套写法：点击只记待生效的 index，下一帧开头才生效，避免箭头与内容出自不同状态而闪。
local function flushAccordion(state)
    if state.nextSection ~= nil then
        state.section, state.nextSection = state.nextSection, nil
    end
    state.section = state.section or 0
end

local function accordion(state, index, label)
    local shouldOpen = state.section == index
    GUI:SetNextTreeNodeOpened(shouldOpen, GUI.SetCond_Always)
    local nowOpen = GUI:CollapsingHeader(label)
    if type(nowOpen) == 'boolean' and nowOpen ~= shouldOpen and state.nextSection == nil then
        state.nextSection = nowOpen and index or 0
    end
    return state.section == index
end

local function drawContents(M, state, job, role, skills, jobName, path)
    local tool, cfg = M.UITool, M.Config.FruMitigation
    -- 内嵌进主界面正文栏后可用宽度只有三百多，长提示按窗口右边缘折行，不再被裁掉半句
    GUI:PushTextWrapPos(0)
    GUI:TextColored(1, 0, 0, 1, '※请勿盲目勾选, 需要根据技能CD情况合理设置.')
    GUI:TextColored(1, 0, 0, 1, '※如果你使用A轴且需要本工具, 那么不要继承A轴的减伤!')
    GUI:TextColored(1, 0, 0, 1, '※需要对应的时间轴, 请确认好继承自己职业的时间轴.')
    GUI:PopTextWrapPos()
    GUI:TextColored(1, 1, 0, 1, ' 当前职业: ' .. jobName)
    GUI:TextColored(1, 1, 0, 1, timelines[job] or timelines[role])
    local hasTank = role == 'tank' and type(cfg.Tank) == 'table'
    if not hasTank and state.section == 2 then state.section = 0 end
    flushAccordion(state)
    -- 默认配置与配置文件工具放在三个小节之上：选/读一套配置是「先进这页先做的事」，
    -- 原来压在页面最底部，长表格展开后要滚到很下面才找得到
    drawDefaults(M, job, role)
    GUI:Separator()
    GUI:Text('配置文件工具: ')
    tool.DrawPresetBar(M, {
        state = state, path = path, configKey = 'FruMitigation', job = job,
        listKey = 'FruMitigationCustomList', indexKey = 'FruMitigationCustomListIndex',
        reserved = 'FruMitigation', default = function() return M.FruMitigation.LoadDefault(job) end,
        rows = 4, indent = 10, onInvalid = M.InfoNoLog,
    })
    GUI:Separator()
    if accordion(state, 1, '团队减伤') then drawTeam(M, state, cfg, role, skills) end
    if hasTank and accordion(state, 2, '坦克死刑') then drawTank(cfg.Tank, tool) end
    if accordion(state, 3, '开发人员') then
        for _, credit in ipairs(credits) do
            GUI:BulletText(credit[1])
            GUI:SameLine()
            GUI:Text(credit[2])
        end
    end
    M.SaveConfig(path, M.Config.FruMitigationFile, 'FruMitigation')
end

-- 独立窗口版：内容画完再把窗口收到 410 宽（内嵌进页里时不能改窗口尺寸）
local function drawContentsInWindow(M, state, job, role, skills, jobName, path)
    drawContents(M, state, job, role, skills, jobName, path)
    GUI:SetWindowSize(410, 0)
end

function FruMitigationUI.draw()
    local M = MuAiGuide
    local state = M.FruMitigationUI
    if not state.open then return end
    local player = M.MainUI and M.MainUI.open and (TensorCore and TensorCore.mGetPlayer and TensorCore.mGetPlayer() or Player)
    local job = player and player.job
    local skills = job and M.FruMitigation.JobMap[job]
    local role = skills and jobRole(M, job)
    local jobName = role and M.GetJobNameById(job)
    if not jobName or type(M.Config.FruMitigation) ~= 'table' then
        state.open = false
        return
    end
    M.UITool.PlaceNextToMain(M)
    GUI:SetNextWindowSize(300, 0, GUI.SetCond_Appearing)
    local path = M.Config.FruMitigationPath .. '\\' .. jobName
    M.UITool.WithWindow('Fru Mitigation Setting', state, drawContentsInWindow, nil, M, state, job, role, skills, jobName, path)
end

-- 内嵌用入口：不开独立窗口，把减伤设置内容直接画在当前窗口（主界面正文子窗口）里
function FruMitigationUI.drawInline(M)
    local state = M.FruMitigationUI
    local player = M.MainUI and M.MainUI.open and (TensorCore and TensorCore.mGetPlayer and TensorCore.mGetPlayer() or Player)
    local job = player and player.job
    if not job then
        GUI:Text('当前玩家尚未就绪.')
        return
    end
    if M.IsHealer(job) then
        GUI:Text('不支持治疗职业')
        return
    end
    local skills = M.FruMitigation.JobMap[job]
    local role = skills and jobRole(M, job)
    local jobName = role and M.GetJobNameById(job)
    if not jobName or type(M.Config.FruMitigation) ~= 'table' then
        GUI:Text('当前职业没有对应的减伤配置.')
        return
    end
    local path = M.Config.FruMitigationPath .. '\\' .. jobName
    drawContents(M, state, job, role, skills, jobName, path)
end

return FruMitigationUI
