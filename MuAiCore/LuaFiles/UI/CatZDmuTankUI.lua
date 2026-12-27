local CatZDmuTankUI = {}
-- 已经并进主窗口右侧第三栏：draw() 保留空实现，状态 open 由 MainUI 的第三栏控制
function CatZDmuTankUI.draw()
end
function CatZDmuTankUI.drawPane(M, width, height)
    if type(M.DrawDmuMitigationPane) == 'function' then
        return M.DrawDmuMitigationPane('CatZDmuTankUI')
    end
end
return CatZDmuTankUI
