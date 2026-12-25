local QRCodeUI = {}
local imageFiles = {'WeChatPayCode.png', 'AliPayCode.png'}
local imageRoot
-- 原图 400x600（2:3）。第三栏按原尺寸画：栏宽不够时才等比缩小，不裁切也不拉伸
local IMAGE_W, IMAGE_H = 400, 600

-- 主窗口右侧第三栏用：窗口本身、栏宽栏高都由 MainUI 决定，这里只画二维码，并回报图占的高度
-- （MainUI 拿它把整窗撑到刚好放下 400x600 的原图）。
QRCodeUI.drawPane = function(M, paneWidth)
    local state = M.QRCodeUI
    local file = imageFiles[state.type]
    if not file then
        state.open = false
        return 0
    end
    if not imageRoot then imageRoot = GetLuaModsPath() .. 'MuAiCore\\Image\\' end
    local avail = tonumber(paneWidth) or IMAGE_W
    local w = avail < IMAGE_W and avail or IMAGE_W
    if w < 40 then return 0 end
    local h = math.floor(w * IMAGE_H / IMAGE_W + 0.5)
    local top = GUI:GetCursorPosY()
    GUI:Image(imageRoot .. file, w, h)
    local bottom = GUI:GetCursorPosY()
    if type(top) == 'number' and type(bottom) == 'number' and bottom > top then
        return bottom - top
    end
    return h
end

QRCodeUI.draw = function()
    -- 已经并进主窗口第三栏（见 MainUI 的 drawMainWindow），这里不再单独开窗；
    -- open 状态仍由页面上的两个打赏图按钮切换，所以留一个空实现避免重复绘制
end
return QRCodeUI
