local DmuDpsUI = {}
-- 已经并进主窗口右侧第三栏：draw() 保留空实现，状态 open 由 MainUI 的第三栏控制
function DmuDpsUI.draw()
end
function DmuDpsUI.drawPane(M, width, height)
    if type(M.DrawDmuMitigationPane) == 'function' then
        return M.DrawDmuMitigationPane('DmuDpsUI')
    end
end
return DmuDpsUI
