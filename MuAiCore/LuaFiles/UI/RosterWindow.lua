-- 独立「小队列表」窗口：快捷键和进本自动弹出的都是它。
-- 内容是主界面第一页（drawJobTab）那一套，只是不显示「默认顺序设置」（那是主界面第三栏），
-- 底部补一个「打开设置窗口」进主界面；主界面一开，本窗口自己关掉。
local RosterWindow = {}

-- 内容内边距在 Begin 期被压成 0（见 UITool.WindowBeginStyle），窗口不再自动给两侧留白，
-- 宽度必须按内容自己算，否则整块内容会往左偏、右边空出一大条：
-- 内容右缘 324 = 缩进 WIN_PAD(8) + 6 + 页面里那排 310 宽的控件（列表、「重新加载小队列表」），
-- 窗口宽再把左边同样的距离补到右边，左右留白才对称。
local WIN_PAD = 8
local TABLE_W = 310
local TABLE_X = WIN_PAD + 6
local CONTENT_RIGHT = TABLE_X + TABLE_W
local WINDOW_W = CONTENT_RIGHT + TABLE_X
-- 标题栏下那条线到正文的距离
local TITLE_GAP = 6

function RosterWindow.draw()
    local M = MuAiGuide
    local state = M.RosterWindow
    if not state.open then return end
    -- 主界面打开后这个窗口就让位（两边都有 3D 场景里的拖动列表，同时开着容易互相抢输入）
    if M.MainUI and M.MainUI.open then
        state.open = false
        return
    end
    local main = M.UIMap and M.UIMap.MainUI
    local tool = M.UITool
    -- 位置一律不设：交给 Minion 自己记（拖动后的位置下次打开还在），这里只管宽度
    GUI:SetNextWindowSize(WINDOW_W, 0, GUI.SetCond_Appearing)
    -- 外观跟主设置窗口一致：厚标题栏 + 紧贴标题栏、从窗口左缘拉满的压暗分割线
    -- （Begin 期临时把 FramePadding 加厚、内容内边距压 0，见 UITool.WindowBeginStyle）
    tool.WithWindow('MuAiCore 小队列表', state, function()
        tool.WindowTitleSeparator(WIN_PAD, TITLE_GAP)
        if main and main.drawJobTab then
            main.drawJobTab(M, { hideDefaultOrder = true })
        else
            GUI:Text('主界面模块未加载')
        end
        GUI:Separator()
        -- 查到新版本就在按钮上方提示一句：更新按钮和版本详情都在主界面底部，这里只指个路
        if type(M.IsMainUpdateAvailable) == 'function' and M.IsMainUpdateAvailable() then
            GUI:Dummy(6, 0)
            GUI:SameLine(0, 0)
            GUI:TextColored(1, 1, 0, 1, ' 有新的版本, 请打开设置窗口查看!')
            GUI:Dummy(0, 2)
        end
        -- 「打开设置窗口」靠右下角：按钮宽按文字实测 + 内边距（跟着字体走，不写死），高度 27。
        -- 右缘落在内容右缘，和上面那排 310 宽的列表、重新加载按钮同一条线。
        -- 不用 GetContentRegionAvailWidth：内边距被压成 0 之后它返回的是整窗宽，会多出 8px
        local btnLabel = '打开设置窗口'
        local textW = tonumber(GUI:CalcTextSize(btnLabel)) or 84
        local btnW = math.max(92, math.floor(textW + 22))
        GUI:Dummy(0, 2)   -- 按钮上方 2px 空白，别贴着分隔线
        GUI:Dummy(math.max(0, CONTENT_RIGHT - WIN_PAD - btnW), 0)
        GUI:SameLine(0, 0)
        if GUI:Button(btnLabel, btnW, 27) then
            M.MainUI.open = true
            state.open = false
        end
        -- 底部空白：内边距被压成 0 之后原本自动的 8px 没了，这里补回来，按钮才不会贴着窗底
        GUI:Dummy(0, WIN_PAD + 3)
        -- 宽度固定、高度每帧按内容自适应：队伍 4 人/8 人、有没有职能行都会变，
        -- 只在出现那帧 SetNextWindowSize 的话高度会被锁死在当次内容上。
        GUI:SetWindowSize(WINDOW_W, 0)
    end, { beginStyle = tool.WindowBeginStyle() })
end

return RosterWindow
