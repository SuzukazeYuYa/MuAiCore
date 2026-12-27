local UIMgr = {}

-- 固定配色：控件颜色由宿主 ImGui style 决定，用户换主题时整窗外观会跟着变。
-- 这里统一压一套常量色，保证不同环境看到的主界面一致。
-- 底色一律 alpha 1.00：窗口/子窗口/弹窗都不透出游戏画面（之前 0.96 / 0.90 放大看能明显看到底图）
local basePalette = {
    windowBg      = {0.055, 0.055, 0.070, 1.00},
    -- 与 windowBg 完全同色：子窗口铺满窗口内容区，两者只要差一点，放大就能看出「框比栏亮」的色差
    childBg       = {0.055, 0.055, 0.070, 1.00},
    popupBg       = {0.070, 0.070, 0.090, 1.00},
    border        = {0.430, 0.470, 0.590, 1.00},
    text          = {0.920, 0.920, 0.940, 1.00},
    textDisabled  = {0.550, 0.560, 0.620, 1.00},
    separator     = {0.240, 0.250, 0.300, 1.00},
    button        = {0.160, 0.170, 0.210, 1.00},
    buttonHovered = {0.230, 0.250, 0.310, 1.00},
    buttonActive  = {0.310, 0.340, 0.430, 1.00},
    frameBg       = {0.120, 0.130, 0.160, 1.00},
    frameHovered  = {0.180, 0.200, 0.250, 1.00},
    frameActive   = {0.230, 0.260, 0.330, 1.00},
    checkMark     = {0.420, 0.640, 0.980, 1.00},
    header        = {0.190, 0.210, 0.270, 1.00},
    headerHovered = {0.260, 0.290, 0.370, 1.00},
    headerActive  = {0.310, 0.350, 0.450, 1.00},
    titleBg       = {0.080, 0.080, 0.100, 1.00},
    titleActive   = {0.140, 0.150, 0.190, 1.00},
    sliderGrab    = {0.340, 0.550, 0.860, 1.00},
    sliderActive  = {0.450, 0.690, 1.000, 1.00},
    scrollBg      = {0.060, 0.060, 0.075, 1.00},
    scrollGrab    = {0.280, 0.300, 0.360, 1.00},
    tableHeader   = {0.170, 0.190, 0.250, 1.00},
    rowBg         = {0.000, 0.000, 0.000, 0.00},
    rowBgAlt      = {0.140, 0.140, 0.170, 0.35},
    tooltipBg     = {0.070, 0.070, 0.090, 1.00},
    -- 全屏遮罩层：弹窗时轻轻压暗游戏画面，让提示框跳出来；同时负责挡住鼠标。
    -- 必须和窗口底色 windowBg 分开（这里只有它允许半透明），否则遮罩会变成不透明深色把画面盖死；
    -- 反过来 alpha 设成 0 就等于没有遮罩，弹窗会像浮在游戏画面上，看着就是「黑色背景没了」。
    overlayBg     = {0.000, 0.000, 0.000, 0.45},
    -- 左侧竖排导航（新版主界面外观）：未选中深灰、悬停提亮、选中深蓝底
    navItem       = {0.115, 0.120, 0.165, 1.00},
    navItemHover  = {0.170, 0.185, 0.250, 1.00},
    navSelected   = {0.160, 0.210, 0.500, 1.00},
    navText       = {0.760, 0.780, 0.840, 1.00},
    -- 第一栏（左侧导航）按钮描边：普通按钮一色，选中项用更亮的主色描边
    navBorder     = {0.330, 0.370, 0.490, 1.00},
    navSelectedBorder = {0.360, 0.500, 0.920, 1.00},
    -- 下面这些原先散落在各 UI 模块里写死（黑名单/默认优先级自己的勾选框、滚动条、次要文字色）。
    -- 收进调色板后才会跟着主题一起换色，默认主题的取值和原来写死的一模一样，观感不变。
    textDim       = {0.620, 0.640, 0.710, 1.00},
    checkOff      = {0.200, 0.220, 0.280, 1.00},
    checkOffHover = {0.270, 0.300, 0.370, 1.00},
    -- 勾选框强调色跟主题主色走（默认靛蓝；其它主题在 buildTheme 里统一按主题色相重染）
    checkOn       = {0.200, 0.340, 0.620, 1.00},
    checkOnHover  = {0.260, 0.430, 0.740, 1.00},
    checkBorderOff = {0.480, 0.520, 0.640, 1.00},
    checkBorderOn  = {0.500, 0.700, 1.000, 1.00},
    checkMarkOn    = {0.850, 0.930, 1.000, 1.00},
    listScrollBg  = {0.100, 0.110, 0.140, 1.00},
    listScrollGrab = {0.400, 0.430, 0.520, 1.00},
    scrollGrabHovered = {0.500, 0.540, 0.640, 1.00},
    scrollGrabActive  = {0.600, 0.650, 0.760, 1.00},
    -- 标题栏自绘的三处颜色（图标按钮、版本号文字、窗口顶部分割线）
    titleIcon     = {0.730, 0.760, 0.830, 1.00},
    titleLabel    = {0.690, 0.720, 0.810, 1.00},
    titleDivider  = {0.190, 0.200, 0.240, 1.00},
    -- 小队列表其它行悬浮高亮（中性冷色薄底 + 描边）
    rowHover      = {0.720, 0.760, 0.880, 0.10},
    rowHoverBorder = {0.720, 0.760, 0.880, 0.14},
}

-- ============================ 主题 ============================
-- 默认主题「暗夜靛蓝」就是上面这套原始配色；其余主题不单独维护几十个色值，
-- 而是在原始配色上按色相/饱和度整体染色：明暗层次（背景深、控件浅、文字亮）全部保留，
-- 只是整窗换一种主色调。这样以后调默认配色，其它主题会自动跟着走。
local themeList = {
    { key = 'default', name = '暗夜靛蓝' },
    { key = 'red',     name = '烈焰红',   hue = 2,   sat = 1.00, bgSat = 2.8 },
    { key = 'orange',  name = '落日橙',   hue = 26,  sat = 1.00, bgSat = 2.8 },
    { key = 'yellow',  name = '琥珀黄',   hue = 46,  sat = 1.00, bgSat = 2.8 },
    { key = 'green',   name = '翡翠绿',   hue = 138, sat = 1.00, bgSat = 2.8 },
    { key = 'cyan',    name = '青空青',   hue = 184, sat = 1.00, bgSat = 2.8 },
    { key = 'blue',    name = '深海蓝',   hue = 216, sat = 1.10, bgSat = 2.8 },
    { key = 'purple',  name = '幽影紫',   hue = 272, sat = 1.00, bgSat = 2.8 },
    { key = 'pink',    name = '樱花粉',   hue = 330, sat = 0.95, bgSat = 2.8 },
    { key = 'gray',    name = '冷岩灰',   hue = 220, sat = 0.10, bgSat = 0,   lift = 1.85 },
    { key = 'black',   name = '曜石黑',   hue = 220, sat = 0.00, bgSat = 0,   dim = 0.72 },
    -- 白底主题：明度整体翻转（底变浅、字变深），另外手调选中/勾选框这类需要保持辨识度的控件色
    { key = 'white',   name = '初雪白',   light = true, over = {
        overlayBg     = {0.00, 0.00, 0.00, 0.45},   -- 弹窗遮罩仍要压暗游戏画面，不能翻成白色
        rowBgAlt      = {0.00, 0.00, 0.00, 0.04},
        -- 初雪白要真的白：窗口底纯白，控件底只带极淡冷灰；左侧按钮保持中性浅灰（不泛浅蓝）
        windowBg      = {1.00, 1.00, 1.00, 1.00},
        childBg       = {1.00, 1.00, 1.00, 1.00},
        popupBg       = {1.00, 1.00, 1.00, 1.00},
        tooltipBg     = {1.00, 1.00, 1.00, 1.00},
        titleBg       = {0.975, 0.98, 0.99, 1.00},
        titleActive   = {1.00, 1.00, 1.00, 1.00},
        scrollBg      = {0.96, 0.97, 0.98, 1.00},
        frameBg       = {0.94, 0.95, 0.97, 1.00},
        frameHovered  = {0.89, 0.91, 0.94, 1.00},
        frameActive   = {0.83, 0.85, 0.90, 1.00},
        button        = {0.94, 0.95, 0.97, 1.00},
        buttonHovered = {0.88, 0.90, 0.94, 1.00},
        buttonActive  = {0.82, 0.84, 0.90, 1.00},
        header        = {0.92, 0.93, 0.95, 1.00},
        headerHovered = {0.86, 0.88, 0.92, 1.00},
        headerActive  = {0.80, 0.82, 0.88, 1.00},
        navItem       = {0.95, 0.95, 0.96, 1.00},
        navItemHover  = {0.88, 0.88, 0.91, 1.00},
        navSelected   = {0.70, 0.84, 0.98, 1.00},   -- 选中高亮改浅蓝底，配深色字/深色图标
        navText       = {0.13, 0.15, 0.22, 1.00},
        navBorder     = {0.72, 0.74, 0.78, 1.00},
        navSelectedBorder = {0.42, 0.66, 0.94, 1.00},
        -- 白底主题的勾选强调色跟白底主色（蓝）走，不再保留绿色勾选框
        checkMark     = {0.24, 0.46, 0.84, 1.00},
        checkOn       = {0.64, 0.79, 0.97, 1.00},
        checkOnHover  = {0.54, 0.73, 0.95, 1.00},
        checkBorderOn = {0.22, 0.48, 0.86, 1.00},
        checkMarkOn   = {0.06, 0.18, 0.42, 1.00},
        -- 白底上淡色高亮看不见，改成偏深的蓝灰底 + 更实的描边
        rowHover      = {0.22, 0.30, 0.50, 0.16},
        rowHoverBorder = {0.22, 0.30, 0.50, 0.32},
    } },
    -- 以下为 10 个彩色浅色主题：light=true 走明度翻转（浅底深字），hue 给底/边/强调色统一染色，
    -- lightBgSat 控制底色染色强度（越大底色越有颜色，1 基本等于中性灰白）；导航/勾选框等强调色在 buildTheme 里按色相自动生成
    -- 底色给足主题色感（之前 2.8~3.3 偏白，现在提到 4.4~5.2，仍是浅底深字但一眼能看出粉/红/蓝/绿）
    { key = 'light_peach',  name = '桃雾粉', light = true, hue = 338, lightBgSat = 5.2 },
    { key = 'light_berry',  name = '鲜莓红', light = true, hue = 354, lightBgSat = 4.8 },
    { key = 'light_coral',  name = '珊瑚橘', light = true, hue = 12,  lightBgSat = 5.0 },
    { key = 'light_apricot', name = '暖杏奶', light = true, hue = 30,  lightBgSat = 5.0 },
    { key = 'light_gold',   name = '香槟金', light = true, hue = 45,  lightBgSat = 4.5 },
    { key = 'light_lime',   name = '青提绿', light = true, hue = 105, lightBgSat = 4.8 },
    { key = 'light_mint',   name = '薄荷青', light = true, hue = 162, lightBgSat = 4.8 },
    { key = 'light_mist',   name = '海盐蓝', light = true, hue = 200, lightBgSat = 5.0 },
    { key = 'light_indigo', name = '靛青蓝', light = true, hue = 232, lightBgSat = 5.2 },
    { key = 'light_iris',   name = '鸢尾紫', light = true, hue = 270, lightBgSat = 5.2 },
}

local function rgbToHsv(r, g, b)
    local max, min = math.max(r, g, b), math.min(r, g, b)
    local d = max - min
    local h = 0
    if d > 0 then
        if max == r then h = ((g - b) / d) % 6
        elseif max == g then h = (b - r) / d + 2
        else h = (r - g) / d + 4 end
        h = h / 6
    end
    local s = max > 0 and d / max or 0
    return h, s, max
end

local function hsvToRgb(h, s, v)
    local i = math.floor(h * 6) % 6
    local f = h * 6 - math.floor(h * 6)
    local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
    if i == 0 then return v, t, p
    elseif i == 1 then return q, v, p
    elseif i == 2 then return p, v, t
    elseif i == 3 then return p, q, v
    elseif i == 4 then return t, p, v
    else return v, p, q end
end

-- 深色主题整体提亮一档：原来的 windowBg 只有 0.055，黑得发死；向白色方向整体抬一点，
-- 让窗口底/控件底从纯黑变成有层次的深灰（不会影响浅色主题）
local DARK_BG_LIFT = 0.06
local function buildTheme(def)
    local out = {}
    for key, base in pairs(basePalette) do
        local c = { base[1], base[2], base[3], base[4] }
        if def.light then
            local h, s, v = rgbToHsv(c[1], c[2], c[3])
            -- 明度翻转：原本的深底变浅底、亮字变深字。原本很深的那批（底/控件）只保留极少量色相，
            -- 不然白底会整片泛紫；亮色文字的色相全部保留，只是压暗
            local ns = s * (v <= 0.22 and 0.12 or 0.80)
            if def.hue then
                -- 彩色浅色主题：统一染成主题色相；深底翻转成的浅色底/控件按 lightBgSat 提高一点饱和度才看得出粉/蓝/绿
                h = (def.hue % 360) / 360
                if v <= 0.22 then
                    ns = math.min(1, ns * (def.lightBgSat or 3.0))
                end
            end
            c[1], c[2], c[3] = hsvToRgb(h, math.min(1, ns), 1 - v)
        elseif def.hue then
            local _, s, v = rgbToHsv(c[1], c[2], c[3])
            s = s * (def.sat or 1)
            -- 只有深色的底/控件（v 很小）才额外拉高饱和度，底色才看得出偏色；
            -- 文字、边框这类亮色只按原饱和度走，免得整窗看着一片荧光
            if v <= 0.22 then
                s = s * (def.bgSat or 1)
                if def.lift then v = math.min(1, v * def.lift) end
                if def.dim then v = v * def.dim end
                -- 彩色深色主题的底/控件底再往白色抬一档：只提饱和会变成更深的暗红/暗蓝，还是黑乎乎一片；
                -- 冷岩灰(bgSat=0)和曜石黑都不走这里，保持中性灰/纯黑
                if (def.bgSat or 0) > 0 then
                    v = v + (1 - v) * 0.075
                end
            end
            c[1], c[2], c[3] = hsvToRgb(def.hue / 360, math.min(1, s), v)
        end
        -- 曜石黑保持纯黑，不参与深色提亮
        if not def.light and def.key ~= 'black' and key ~= 'overlayBg' and key ~= 'rowBg' then
            c[1] = c[1] + (1 - c[1]) * DARK_BG_LIFT
            c[2] = c[2] + (1 - c[2]) * DARK_BG_LIFT
            c[3] = c[3] + (1 - c[3]) * DARK_BG_LIFT
        end
        out[key] = c
    end
    if def.light and def.hue then
        -- 彩色浅色主题的强调色/控件色：统一用主题色相重新生成，保证深色底白字、浅色框深勾有足够对比度
        local h = (def.hue % 360) / 360
        local function tone(s, v, a)
            local r, g, b = hsvToRgb(h, s, v)
            return { r, g, b, a or 1 }
        end
        out.overlayBg         = { 0, 0, 0, 0.45 }
        out.rowBgAlt          = { 0, 0, 0, 0.06 }
        -- 左侧导航/快捷按钮组：浅色主题也带明显的主题色倾向，不再接近纯白
        out.navItem           = tone(0.12, 0.94)
        out.navItemHover      = tone(0.22, 0.89)
        out.navSelected       = tone(0.72, 0.54)   -- 深主题色底 + 选中项白字
        out.navSelectedBorder = tone(0.44, 0.95)
        out.navText           = tone(0.12, 0.22)
        out.navBorder         = tone(0.32, 0.74)
        out.checkMark         = tone(0.66, 0.64)
        out.checkOn           = tone(0.34, 0.95)
        out.checkOnHover      = tone(0.46, 0.88)
        out.checkBorderOn     = tone(0.64, 0.74)
        out.checkMarkOn       = tone(0.75, 0.34)
        local hover = tone(0.40, 0.45)
        out.rowHover          = { hover[1], hover[2], hover[3], 0.16 }
        out.rowHoverBorder    = { hover[1], hover[2], hover[3], 0.32 }
    end
    -- 曜石黑保持纯粹的黑 + 黑白灰层次：底纯黑、控件和按钮用很暗的灰区分，
    -- 选中高亮不再是一大片中灰，改成深灰底 + 亮白描边；不跟任何主题色染色
    if def.key == 'black' then
        out.windowBg          = { 0, 0, 0, 1 }
        out.childBg           = { 0, 0, 0, 1 }
        out.popupBg           = { 0.04, 0.04, 0.04, 1 }
        out.tooltipBg         = { 0.04, 0.04, 0.04, 1 }
        out.titleBg           = { 0, 0, 0, 1 }
        out.titleActive       = { 0.075, 0.075, 0.075, 1 }
        out.scrollBg          = { 0, 0, 0, 1 }
        -- 按钮/控件比纯黑底浅一档（之前 0.06~0.08 几乎和底融在一起，看不出是按钮）
        out.button            = { 0.125, 0.125, 0.125, 1 }
        out.buttonHovered     = { 0.19, 0.19, 0.19, 1 }
        out.buttonActive      = { 0.26, 0.26, 0.26, 1 }
        out.frameBg           = { 0.115, 0.115, 0.115, 1 }
        out.frameHovered      = { 0.17, 0.17, 0.17, 1 }
        out.frameActive       = { 0.23, 0.23, 0.23, 1 }
        out.header            = { 0.095, 0.095, 0.095, 1 }
        out.headerHovered     = { 0.15, 0.15, 0.15, 1 }
        out.headerActive      = { 0.21, 0.21, 0.21, 1 }
        out.tableHeader       = { 0.085, 0.085, 0.085, 1 }
        out.separator         = { 0.27, 0.27, 0.27, 1 }
        out.border            = { 0.45, 0.45, 0.45, 1 }
        out.navItem           = { 0.075, 0.075, 0.075, 1 }
        out.navItemHover      = { 0.155, 0.155, 0.155, 1 }
        out.navSelected       = { 0.27, 0.27, 0.27, 1 }
        out.navBorder         = { 0.38, 0.38, 0.38, 1 }
        out.navSelectedBorder = { 0.90, 0.90, 0.90, 1 }
        out.navText           = { 0.90, 0.90, 0.90, 1 }
        out.checkMark         = { 0.88, 0.88, 0.88, 1 }
        out.checkOn           = { 0.32, 0.32, 0.32, 1 }
        out.checkOnHover      = { 0.42, 0.42, 0.42, 1 }
        out.checkBorderOn     = { 0.82, 0.82, 0.82, 1 }
        out.checkMarkOn       = { 0.96, 0.96, 0.96, 1 }
    end
    -- 深色主题（默认靛蓝 + 彩色深色主题）的左侧按钮组单独按主题色相给足饱和度：
    -- 基础调色板里 navItem 饱和度太低，默认主题像灰黑、彩色主题容易糊成黑褐；
    -- 冷岩灰/曜石黑维持中性/纯黑，不在此列
    if not def.light and (def.key == 'default' or (def.bgSat or 0) > 0) then
        local h = (((def.key == 'default' and 225) or def.hue) % 360) / 360
        local function navTone(s, v)
            local r, g, b = hsvToRgb(h, s, v)
            return { r, g, b, 1 }
        end
        out.navItem           = navTone(0.58, 0.24)
        out.navItemHover      = navTone(0.66, 0.33)
        out.navBorder         = navTone(0.52, 0.48)
        out.navSelected       = navTone(0.72, 0.54)   -- 选中高亮也按主题色走
        out.navSelectedBorder = navTone(0.62, 0.88)
    end
    if def.over then
        for key, color in pairs(def.over) do
            out[key] = { color[1], color[2], color[3], color[4] or 1 }
        end
    end
    return out
end

-- palette 是「当前生效」的调色板，始终是同一张表：其它模块早就拿到了 ui.Theme 这个引用，
-- 切换主题时就地改值，不需要到处重新取引用
local palette = {}
local themeByKey, activeTheme
for _, def in ipairs(themeList) do
    themeByKey = themeByKey or {}
    themeByKey[def.key] = def
end

local function applyTheme(key)
    local def = themeByKey[key or ''] or themeList[1]
    local built = buildTheme(def)
    for k, v in pairs(built) do palette[k] = v end
    -- 标记当前是不是白底主题：模块里判断要不要换深色图标 / 压暗写死的亮色文字
    palette.light = def.light == true
    activeTheme = def.key
    return activeTheme
end
applyTheme('default')

-- 各模块里写死的亮色文字（红/绿/黄/青/白…）在白底上看不清，白底主题下统一压成深色：
-- 明度翻转，带色相的保留住色相（红还是红、绿还是绿），只是把亮度压暗到白底上看得清。
-- 因为挂钩只在画我们自己窗口时临时生效、每帧都重新取 palette.light，所以切回暗色主题立刻恢复原色
local function lightTextRGB(r, g, b)
    if not palette.light then return r, g, b end
    if type(r) ~= 'number' or type(g) ~= 'number' or type(b) ~= 'number' then return r, g, b end
    local h, s, v = rgbToHsv(r, g, b)
    if v <= 0.55 then return r, g, b end
    -- 灰白/低饱和文字（含说明灰）仍按明度翻转到深色，保证白底可读
    if s <= 0.18 then return hsvToRgb(h, s, 1 - v) end
    -- 彩色文字（红/绿/黄/青…）：之前统一压到 0.26 明度、饱和度还往下掉，白底上发黑发闷。
    -- 改成保留/略提饱和度，并把明度按饱和度映射到 0.56~0.78 区间：越鲜艳的颜色越亮，柔和色也不至于糊掉
    local ns = math.min(1, s * 1.12 + 0.06)
    local nv = 0.56 + 0.22 * s
    return hsvToRgb(h, ns, nv)
end
-- 给用 GetColorU32 + AddText 自绘文字的地方（绕开 TextColored）用
--
-- 注意：绝不能把 GUI.TextColored / GUI.Separator 永久替换掉——GUI 是宿主各 LuaMod 共用的全局对象，
-- 永久挂钩既会波及其它插件/窗口，插件重载时旧闭包还会残留（它闭包里的 palette 永远停在旧主题）。
-- 所以只在「我们自己画窗的这段时间」临时挂上，画完立刻还原；原函数在首次 setup 时就存下来。
local hostTextColored, hostSeparator
local textHooksInstalled, separatorHooksInstalled = false, false

local function isOurLuaFunc(fn)
    if type(fn) ~= 'function' or not (debug and debug.getinfo) then return false end
    local ok, info = pcall(debug.getinfo, fn, 'S')
    return ok and type(info) == 'table' and type(info.source) == 'string'
            and info.source:find('MuAiGuide', 1, true) ~= nil
end

-- 清掉旧版本残留的永久挂钩（从闭包里把宿主原函数解出来）
local function unwrapLegacyHook(name)
    if not GUI then return end
    local fn = GUI[name]
    for _ = 1, 8 do
        if not isOurLuaFunc(fn) then break end
        local nextFn
        if debug and debug.getupvalue then
            for i = 1, 12 do
                local key, value = debug.getupvalue(fn, i)
                if not key then break end
                if type(value) == 'function' and value ~= fn and not isOurLuaFunc(value) then
                    nextFn = value
                    break
                end
            end
        end
        if not nextFn then break end
        fn = nextFn
    end
    if fn ~= nil and fn ~= GUI[name] then pcall(function() GUI[name] = fn end) end
end

local function installDrawHooks()
    local saved = { TextColored = GUI.TextColored, Separator = GUI.Separator, Columns = GUI.Columns }
    -- 记住进入多列布局前的整行起点与可用宽度，并记录多列期间待补的分割线。
    -- 根因：老式 Columns 会给每一列挂独立裁剪区，直接在列内 AddLine 即使坐标是整行宽，也会被裁成半截；
    -- 所以多列期间先暂存，等 Columns(1) 结束列裁剪后再画到同一子窗口的整宽区域上。
    local columnSpan, inColumns
    local pendingLines = {}
    local function flushPendingLines()
        if #pendingLines == 0 then return end
        local lines = pendingLines
        pendingLines = {}
        for _, line in ipairs(lines) do
            GUI:AddLine(line.x0, line.y, line.x1, line.y, line.color, 1)
        end
    end
    saved.flush = flushPendingLines
    if type(saved.Columns) == 'function' then
        GUI.Columns = function(self, count, ...)
            if type(count) == 'number' and count > 1 then
                local cx = GUI:GetCursorScreenPos()
                local cw = tonumber(GUI:GetContentRegionAvailWidth()) or 0
                columnSpan = (type(cx) == 'number' and cw > 0) and { x = cx, w = cw } or nil
                inColumns = true
                return saved.Columns(self, count, ...)
            end
            local result = saved.Columns(self, count, ...)
            if type(count) == 'number' then
                inColumns = false
                columnSpan = nil
                flushPendingLines()
            end
            return result
        end
    end
    if not textHooksInstalled and type(hostTextColored) == 'function' then
        GUI.TextColored = function(self, r, g, b, a, ...)
            r, g, b = lightTextRGB(r, g, b)
            return hostTextColored(self, r, g, b, a, ...)
        end
        textHooksInstalled = true
    end
    if not separatorHooksInstalled and type(hostSeparator) == 'function' then
        -- 宿主 Separator 画出来的线不认推给它的 Col_Separator（白底主题下几乎和背景同色）。
        -- 保留原调用管布局，再按当前调色板的 separator 自己补一条线
        GUI.Separator = function(self, ...)
            local sx, sy = GUI:GetCursorScreenPos()
            local w = tonumber(GUI:GetContentRegionAvailWidth()) or 0
            local result = hostSeparator(self, ...)
            local c = palette.separator
            if c and type(sx) == 'number' and type(sy) == 'number' and w > 0 then
                local x0, x1 = sx, sx + w
                if columnSpan then
                    x0, x1 = columnSpan.x, columnSpan.x + columnSpan.w
                else
                    -- 兜底：非 Columns 场景若拿到的宽度仍小于整窗宽度（缩进/换列），按宿主整窗跨度补线
                    local winX = GUI:GetWindowPos()
                    local winW = GUI:GetWindowSize()
                    if type(winX) == 'number' and type(winW) == 'number' and winW > w + 1 then
                        x0, x1 = winX, winX + winW
                    end
                end
                local packed = GUI:GetColorU32(c[1], c[2], c[3], c[4] or 1)
                if inColumns then
                    pendingLines[#pendingLines + 1] = {
                        x0 = math.floor(x0), x1 = math.floor(x1), y = math.floor(sy), color = packed,
                    }
                else
                    GUI:AddLine(math.floor(x0), math.floor(sy), math.floor(x1), math.floor(sy), packed, 1)
                end
            end
            return result
        end
        separatorHooksInstalled = true
    end
    return saved
end

local function restoreDrawHooks(saved)
    if not saved then return end
    if saved.TextColored ~= nil then GUI.TextColored = saved.TextColored end
    if saved.Separator ~= nil then GUI.Separator = saved.Separator end
    if saved.Columns ~= nil then GUI.Columns = saved.Columns end
    textHooksInstalled, separatorHooksInstalled = false, false
end

-- 名称在前、索引在后：宿主缺少某个 Col_ 常量时索引为 nil，跳过即可，不报错。
-- 首次绘制时才读 GUI.Col_*，避免本文件被加载时宿主 GUI 尚未就绪。
local styleSlots

local function paletteSlots()
    if styleSlots ~= nil then return styleSlots end
    styleSlots = {
        {'windowBg', GUI.Col_WindowBg},
        {'childBg', GUI.Col_ChildWindowBg},
        {'popupBg', GUI.Col_PopupBg},
        {'border', GUI.Col_Border},
        {'text', GUI.Col_Text},
        {'textDisabled', GUI.Col_TextDisabled},
        {'separator', GUI.Col_Separator},
        {'button', GUI.Col_Button},
        {'buttonHovered', GUI.Col_ButtonHovered},
        {'buttonActive', GUI.Col_ButtonActive},
        {'frameBg', GUI.Col_FrameBg},
        {'frameHovered', GUI.Col_FrameBgHovered},
        {'frameActive', GUI.Col_FrameBgActive},
        {'checkMark', GUI.Col_CheckMark},
        {'header', GUI.Col_Header},
        {'headerHovered', GUI.Col_HeaderHovered},
        {'headerActive', GUI.Col_HeaderActive},
        {'titleBg', GUI.Col_TitleBg},
        {'titleActive', GUI.Col_TitleBgActive},
        {'sliderGrab', GUI.Col_SliderGrab},
        {'sliderActive', GUI.Col_SliderGrabActive},
        {'scrollBg', GUI.Col_ScrollbarBg},
        {'scrollGrab', GUI.Col_ScrollbarGrab},
        {'tableHeader', GUI.Col_TableHeaderBg},
        {'rowBg', GUI.Col_TableRowBg},
        {'rowBgAlt', GUI.Col_TableRowBgAlt},
        {'tooltipBg', GUI.Col_TooltipBg},
    }
    return styleSlots
end

local function pushPalette(overrides)
    local pushed = 0
    for _, slot in ipairs(paletteSlots()) do
        local key = slot[1]
        local index = slot[2]
        local color = (overrides and overrides[key]) or palette[key]
        if index ~= nil and color ~= nil then
            GUI:PushStyleColor(index, color[1], color[2], color[3], color[4])
            pushed = pushed + 1
        end
    end
    return pushed
end

local function popPalette(pushed)
    -- 逐个弹出，不依赖宿主对 PopStyleColor(count) 多参的支持。
    for _ = 1, pushed do GUI:PopStyleColor() end
end

local function finishScope(close, fn, ...)
    local ok, a, b, c, d = pcall(fn, ...)
    close()
    if not ok then error(a, 0) end
    return a, b, c, d
end

local function popWidth() GUI:PopItemWidth() end
local function popTree() GUI:TreePop() end
local function resetColumns() GUI:Columns(1) end
local function endWindow() GUI:End() end
local function endList() GUI:ListBoxFooter() end

local function positionReady(pos)
    return type(pos) == 'table' and type(pos.x) == 'number' and type(pos.y) == 'number'
            and math.abs(pos.x) < math.huge and math.abs(pos.y) < math.huge
end

local function clicked(label, width, height)
    GUI:Button(label, width, height)
    return GUI:IsItemClicked(0)
end

local function indent(width)
    if width and width > 0 then
        GUI:Dummy(width, 0)
        GUI:SameLine(0, 0)
    end
end

local function findPreset(list, name)
    if not name then return end
    name = name:lower()
    for i, entry in ipairs(list) do
        if entry:lower() == name then return i end
    end
end

local function openFolder(M, path)
    if not FolderExists(path) then FolderCreate(path) end
    local handle, err = io.popen('explorer "' .. path .. '"')
    if handle then
        local ok
        ok, err = handle:close()
        if ok then return end
    end
    if M.LogError then M.LogError('UI', '无法打开存档位置', { path = path, error = err }) end
end

local presetError = '已存在该名称文件或者名称不合法,无法创建!'

local function validPreset(M, name, reserved, list)
    return type(name) == 'string' and M.IsValidConfigName(name)
            and name:lower() ~= reserved:lower() and not findPreset(list, name)
end

function UIMgr.setupTools(M)
    local ui = {}
    M.UITool = ui
    -- 启动时按存档里的主题恢复配色（老存档没有这个字段时 SyncNestedFields 会补成 default）
    if M.Config and M.Config.Main then applyTheme(M.Config.Main.Theme) end
    ui.Theme = palette
    ui.Themes = themeList
    -- 切换主题：只改 palette 里的值（引用不变），并同步回配置
    function ui.SetTheme(key)
        local applied = applyTheme(key)
        if M.Config and M.Config.Main then M.Config.Main.Theme = applied end
        return applied
    end
    -- 当前配置里的主题在下拉里的序号（配置值失效/没填时回默认主题）
    function ui.ThemeIndex(key)
        local want = key or activeTheme
        for i, def in ipairs(themeList) do
            if def.key == want then return i end
        end
        return 1
    end
    -- 自绘文字取色前过一遍（白底主题下把写死的亮色文字压暗，切回暗色立即恢复）
    ui.TextRGB = lightTextRGB
    -- 首次 setup：清掉旧版永久挂钩，记下宿主原函数（此后只在画我们自己的窗口时临时挂钩）
    if GUI then
        if not hostTextColored then
            unwrapLegacyHook('TextColored')
            hostTextColored = GUI.TextColored
        end
        if not hostSeparator then
            unwrapLegacyHook('Separator')
            hostSeparator = GUI.Separator
        end
    end

    function ui.WithWidth(width, fn, ...)
        GUI:PushItemWidth(width)
        return finishScope(popWidth, fn, ...)
    end

    function ui.WithTree(label, opened, fn, ...)
        if opened ~= nil then GUI:SetNextTreeNodeOpened(opened, GUI.SetCond_Always) end
        if GUI:TreeNode(label) then return finishScope(popTree, fn, ...) end
    end

    function ui.WithColumns(count, id, border, fn, ...)
        GUI:Columns(count, id, border)
        return finishScope(resetColumns, fn, ...)
    end

    -- flags 传 table 时可带 colors 覆盖本次窗口的调色板项，border=false 关掉描边，
    -- 用于全屏遮罩、离屏测量这类不需要边框的窗口。
    -- beginStyle 只在 Begin 时生效，不改变正文里按钮和输入框的内边距。
    function ui.WithWindow(name, state, fn, flags, ...)
        local visible, open, drawWhenClipped, colors, border, beginStyle
        if type(flags) == 'table' then
            local opts = flags
            drawWhenClipped, flags, colors = opts.drawWhenClipped, opts.flags, opts.colors
            border = opts.border ~= false
            beginStyle = opts.beginStyle
        else
            border = true
        end
        local pushed = pushPalette(colors)
        -- 新版外观：窗口描边 + 圆角。宿主默认 WindowBorderSize 为 0，只压边框颜色画不出线来，
        -- 必须显式给宽度；遮罩、离屏测量这类窗口传 border=false，这些样式一并跳过。
        local stylePushes = 0
        if border then
            if GUI.StyleVar_WindowBorderSize then
                GUI:PushStyleVar(GUI.StyleVar_WindowBorderSize, 1)
                stylePushes = stylePushes + 1
            else
                -- 老版本 ImGui 不认上面那条样式变量，退回 ShowBorders 标志
                flags = (flags or 0) + (GUI.WindowFlags_ShowBorders or 0)
            end
            if GUI.StyleVar_FrameRounding then
                GUI:PushStyleVar(GUI.StyleVar_FrameRounding, 6)
                stylePushes = stylePushes + 1
            end
            if GUI.StyleVar_WindowRounding then
                GUI:PushStyleVar(GUI.StyleVar_WindowRounding, 14)
                stylePushes = stylePushes + 1
            end
        end
        local beginPushed = 0
        if beginStyle then
            for _, item in ipairs(beginStyle) do
                if item[1] ~= nil and pcall(GUI.PushStyleVar, GUI, item[1], item[2], item[3]) then
                    beginPushed = beginPushed + 1
                end
            end
        end
        if flags == nil then visible, open = GUI:Begin(name, state.open)
        else visible, open = GUI:Begin(name, state.open, flags) end
        -- Begin 期样式只用来定窗口几何（标题栏高度、内容内边距），拿到结果立刻弹掉：
        -- 否则同一份 FramePadding 会把窗里的按钮、输入框一起撑高
        for _ = 1, beginPushed do pcall(GUI.PopStyleVar, GUI) end
        state.visible = visible
        if open ~= nil then state.open = open end
        local drawHooks
        local function closeScoped()
            if drawHooks and drawHooks.flush then drawHooks.flush() end
            endWindow()
            for _ = 1, stylePushes do GUI:PopStyleVar() end
            popPalette(pushed)
            restoreDrawHooks(drawHooks)
            drawHooks = nil
        end
        if visible or drawWhenClipped then
            drawHooks = installDrawHooks()
            return finishScope(closeScoped, fn, ...)
        end
        closeScoped()
    end

    -- 标题用原窗口的坐标和 ID，主窗口和小队列表仍由宿主记住各自的拖动位置。
    local titleOptions
    function ui.TitleOptions()
        if not titleOptions then
            titleOptions = {
                flags = GUI.WindowFlags_NoTitleBar + GUI.WindowFlags_NoCollapse + GUI.WindowFlags_NoResize,
                beginStyle = {{ GUI.StyleVar_WindowPadding, 0, 0 }},
                drawWhenClipped = true,
            }
        end
        return titleOptions
    end

    local brandPaths = {}
    local function findImage(name)
        if brandPaths[name] == nil then
            -- 路径统一用正斜杠（宿主 FileExists/AddImage 对分隔符宽容度不一样，
            -- 赞助页头像那一套用的就是 '/'），并且拿不到就重试，别把「第一次没装上图」
            -- 这个结果永久缓存下来，补装图片后重载插件还得重启一次
            local path = (GetLuaModsPath() .. 'MuAiCore/Image/' .. name):gsub('\\', '/')
            brandPaths[name] = FileExists(path) and path or false
        end
        return brandPaths[name] or nil
    end
    local function drawBrand(x, y)
        -- 白底主题用深色版品牌图（白字压成深色），没装深色版时退回原图
        local path = (palette.light and findImage('WindowBrandDark.png')) or findImage('WindowBrand.png')
        if path then
            GUI:AddImage(path, x + 13, y + 9, x + 141, y + 35)
            return x + 150
        end
        -- 单独更新 Lua 时即使漏装了图片，窗口仍能打开。
        local tc = palette.text
        GUI:AddText(x + 13, y + 15, GUI:GetColorU32(tc[1], tc[2], tc[3], 1), 'MuAiCore')
        return x + 22 + GUI:CalcTextSize('MuAiCore')
    end

    local function titleButton(id, left, x, y, close, folded)
        GUI:SetCursorPos(left, 6)
        local hit = GUI:InvisibleButton(id, 32, 32)
        local mid = x + left + 16
        local hovered = GUI:IsItemHovered()
        if hovered then
            local bg = close and GUI:GetColorU32(0.75, 0.22, 0.24, 1) or GUI:GetColorU32(0.20, 0.22, 0.30, 1)
            GUI:AddRectFilled(mid - 14, y + 8, mid + 14, y + 36, bg, 7, 15)
        end
        local glyph = palette.titleIcon
        local color
        if hovered then
            color = GUI:GetColorU32(1, 1, 1, 1)
        else
            color = GUI:GetColorU32(glyph[1], glyph[2], glyph[3], 1)
        end
        if close then
            GUI:AddLine(mid - 5, y + 17, mid + 5, y + 27, color, 1.7)
            GUI:AddLine(mid + 5, y + 17, mid - 5, y + 27, color, 1.7)
        else
            GUI:AddLine(mid - 6, y + 22, mid + 6, y + 22, color, 1.7)
            if folded then GUI:AddLine(mid, y + 16, mid, y + 28, color, 1.7) end
        end
        return hit
    end

    function ui.WindowTitle(state, padX, padY, subtitle)
        local x, y = GUI:GetWindowPos()
        local width = GUI:GetWindowSize()
        local labelX = drawBrand(x, y)
        local label = subtitle or (M.GetVersionLabel and M.GetVersionLabel()) or tostring(M.VERSION or '')
        local lc = palette.titleLabel
        GUI:AddText(labelX, y + (subtitle and 15 or 18), GUI:GetColorU32(lc[1], lc[2], lc[3], 1), label)
        if titleButton('##closeWindow', width - 40, x, y, true) then
            state.open, state.titleFolded = false, nil
            return false
        end
        -- 只有独立小队列表能收起。主设置始终展开，保留作者原有的操作方式。
        if subtitle then
            local toggle = titleButton('##foldWindow', width - 76, x, y, false, state.titleFolded)
            if toggle or (GUI:IsWindowHovered() and GUI:IsMouseDoubleClicked(0)
                    and GUI:IsMouseHoveringRect(x, y, x + width - 78, y + 43, true)) then
                state.titleFolded = not state.titleFolded
            end
            if state.titleFolded then GUI:SetWindowSize(width, 44); return false end
        end
        local dc = palette.titleDivider
        GUI:AddLine(x + 1, y + 43, x + width - 1, y + 43, GUI:GetColorU32(dc[1], dc[2], dc[3], 1), 1)
        GUI:SetCursorPos(padX, 44 + padY)
        return true
    end

    function ui.WithList(label, width, height, fn, ...)
        if GUI:ListBoxHeader(label, width, height) then return finishScope(endList, fn, ...) end
    end

    -- 只在窗口「刚出现」时贴到主界面旁边。宿主 SetNextWindowPos 的 condition 默认是 Always，
    -- 不传条件会每帧强行复位，窗口就拖不动了（主界面开过一次、uiPos 有值之后必现）。
    function ui.PlaceNextToMain(guide)
        local pos = guide.MainUI and guide.MainUI.uiPos
        if positionReady(pos) then
            GUI:SetNextWindowPos(pos.x, pos.y, GUI.SetCond_Appearing)
        end
    end

    function ui.AddLabel(label, normal, space)
        GUI:AlignFirstTextHeightToWidgets()
        if normal then GUI:Text(label) else GUI:BulletText(label) end
        GUI:SameLine(space or 0, 0)
    end

    function ui.Combo(label, value, items, width, ...)
        if width then return ui.WithWidth(width, GUI.Combo, GUI, label, value, items, ...) end
        return GUI:Combo(label, value, items, ...)
    end

    function ui.Checkbox(label, value)
        return GUI:Checkbox(label, value == true)
    end

    function ui.Tooltip(text)
        if GUI:IsItemHovered() then GUI:SetTooltip(text) end
    end

    local function editColor(label, color)
        color.r, color.g, color.b, color.a = GUI:ColorEdit4(label, color.r, color.g, color.b, color.a,
                GUI.ColorEditMode_NoInputs)
    end

    function ui.ColorRow(label, color, width)
        if width then return ui.WithWidth(width, editColor, label, color) end
        return editColor(label, color)
    end

    -- 输入草稿和校验提示保留至输入修正，配置只接收成功解析的值。
    function ui.CsvInput(state, key, label, value, parse, width)
        local edit = state[key]
        if not edit or edit.source ~= value then
            edit = { source = value, text = value or '' }
            state[key] = edit
        end
        local text, changed
        if width then
            text, changed = ui.WithWidth(width, GUI.InputText, GUI, label, edit.text, GUI.InputTextFlags_CharsNoBlank)
        else
            text, changed = GUI:InputText(label, edit.text, GUI.InputTextFlags_CharsNoBlank)
        end
        local result
        if changed then
            edit.text = text
            local reason
            result, reason = parse(text)
            if result ~= nil then edit.error = nil else edit.error = reason or '输入格式不正确' end
        end
        if edit.error then GUI:TextColored(1, 0, 0, 1, edit.error) end
        return result, changed and result ~= nil
    end

    function ui.DrawPresetBar(guide, opts)
        local config = guide.Config
        local state = opts.state.preset
        if not state then state = {}; opts.state.preset = state end
        local indexOwner, indexKey = state, 'index'
        if opts.indexKey then indexOwner, indexKey = config, opts.indexKey end
        local modeOwner, modeKey = state, 'creating'
        if opts.newModeKey then modeOwner, modeKey = config, opts.newModeKey end
        if state.job ~= nil and state.job ~= opts.job then
            indexOwner[indexKey], modeOwner[modeKey] = 1, false
            state.draft, state.list, state.error = nil, nil, nil
        end
        state.job = opts.job

        local list = config[opts.listKey]
        if type(list) ~= 'table' or list[1] == nil then
            list = { 'None' }
            config[opts.listKey] = list
        end
        local index = indexOwner[indexKey] or 1
        if state.list and state.list ~= list then index = findPreset(list, state.list[index]) or 1 end
        if not list[index] then index = 1 end
        indexOwner[indexKey], state.list = index, list

        if opts.explorer then
            GUI:AlignFirstTextHeightToWidgets()
            GUI:BulletText('配置文件工具')
            GUI:SameLine(0, 60)
            if clicked('打开存档位置', 150, 22) then openFolder(guide, opts.path) end
        end
        indent(opts.indent)
        if modeOwner[modeKey] then
            ui.AddLabel('新配置名: ', false)
            local text, changed = ui.WithWidth(200, GUI.InputText, GUI, '##NewFileName', state.draft or '',
                    GUI.InputTextFlags_CharsNoBlank)
            if changed then
                state.draft = text
                state.error = not validPreset(guide, text, opts.reserved, list)
            end
            indent(opts.indent)
            if clicked('确认', 100, 20) then
                local name = state.draft
                state.error = not validPreset(guide, name, opts.reserved, list)
                if state.error then
                    if opts.onInvalid then opts.onInvalid(presetError) else guide.ShowMsgUI(3, { presetError }) end
                elseif guide.SaveFileConfig(opts.path, name, config[opts.configKey]) then
                    list[#list + 1] = name
                    indexOwner[indexKey], modeOwner[modeKey] = #list, false
                    state.draft, state.error = nil, nil
                end
            end
            GUI:SameLine()
            if clicked('取消', 100, 20) then
                modeOwner[modeKey], state.draft, state.error = false, nil, nil
            end
            if state.error then GUI:TextColored(1, 0, 0, 1, presetError) end
            return
        end

        -- presetWidth 供窄窗口的界面收窄下拉，不传仍按 300
        local selection, changed = ui.Combo('##configIndex', index, list, opts.presetWidth or 300, opts.rows or 30)
        if changed and list[selection] then index, indexOwner[indexKey] = selection, selection end
        local name = index > 1 and list[index] or nil
        indent(opts.indent)
        if name then
            if clicked('加载此配置', 90, 20) then
                local loaded = guide.LoadFileConfig(opts.path, name, opts.default())
                config[opts.configKey] = loaded
                if opts.afterLoad then opts.afterLoad(loaded) end
            end
            GUI:SameLine()
        end
        if clicked('新建配置', 90, 20) then
            modeOwner[modeKey], state.draft, state.error = true, nil, nil
        end
        if name then
            GUI:SameLine()
            if clicked('保存到此配置', 100, 20) then
                if name:lower() == opts.reserved:lower() then
                    guide.ShowMsgUI(3, { presetError })
                else
                    guide.SaveFileConfig(opts.path, name, config[opts.configKey])
                end
            end
        end
    end
end

function UIMgr.init(M)
    UIMgr.setupTools(M)
    M.UIMap, M.UINames = {}, {}
    function M.LoadUI(isReload)
        if isReload and M.UpdateFilesBusy and M.UpdateFilesBusy() then return false end
        local path = MuAiGuideRoot .. 'UI'
        local fileNames = FolderList(path)
        if type(fileNames) ~= 'table' then
            if M.LogError then M.LogError('UI', '无法读取界面目录', { path = path }) end
            return false
        end
        local map, names = {}, {}
        -- 宿主的 FileLoad 是把整段源码当 chunk source 调用的，个别文件它会把源码行当成返回值交回来
        -- （表现为返回 table 但没有 draw）。这里先 FileLoad，不认再退回标准 loadfile 重试一次。
        local function loadWindowFile(fullPath)
            local ok, module = pcall(FileLoad, fullPath)
            if ok and type(module) == 'table' and type(module.draw) == 'function' then
                return module
            end
            local failure = {
                error = not ok and tostring(module) or nil,
                result = ok and tostring(module) or nil,
            }
            if type(loadfile) == 'function' then
                local chunk
                chunk, failure.loadfileError = loadfile(fullPath)
                if chunk then
                    local ok2, reloaded = pcall(chunk)
                    if not ok2 then
                        failure.loadfileError = tostring(reloaded)
                    elseif type(reloaded) == 'table' and type(reloaded.draw) == 'function' then
                        return reloaded
                    else
                        failure.loadfileError = '返回值不是带 draw 的表：' .. tostring(reloaded)
                    end
                end
            end
            return nil, failure
        end
        for _, fileName in pairs(fileNames) do
            local name = type(fileName) == 'string' and fileName:match('^([^/\\]+)%.lua$')
            if name then
                local module, failure = loadWindowFile(path .. '\\' .. fileName)
                if module then
                    M[name] = M[name] or { open = false, visible = false }
                    map[name], names[#names + 1] = module, name
                elseif M.LogError then
                    M.LogError('UI', '加载界面失败', {
                        window = name,
                        error = failure and failure.error or nil,
                        result = failure and failure.result or nil,
                        loadfileError = failure and failure.loadfileError or nil,
                    })
                end
            end
        end
        M.UIMap, M.UINames = map, names
        if M.MainUI and not positionReady(M.MainUI.uiPos) then M.MainUI.uiPos = {} end
        return true
    end

    M.LoadUI()
    local lastRefresh
    function M.DrawUIs()
        if M.Develop.UIRefresh then
            local now = Now()
            if not lastRefresh or now < lastRefresh or now - lastRefresh >= 500 then
                lastRefresh = now
                M.LoadUI(true)
            end
        else
            lastRefresh = nil
        end
        local allClosed = true
        local modules = M.UIMap
        for _, name in ipairs(M.UINames) do
            local state = M[name]
            allClosed = allClosed and state ~= nil and state.open == false
            if state and state.open then
                local ok, err = pcall(modules[name].draw)
                if not ok then
                    state.open, state.visible = false, false
                    if M.LogError then M.LogError('UI', '绘制界面失败：' .. tostring(err), { window = name }) end
                end
            end
        end
        -- 小队列表窗口和 MsgUI 一样是独立窗口：主界面没开时它要能单独留着
        if not allClosed and M.MainUI and not M.MainUI.open then M.CloseAllUI({ 'MsgUI', 'RosterWindow' }) end
    end

    --- 弹窗类型 1 为确认/取消，2 为更新，3 为单确认。
    function M.ShowMsgUI(kind, lines, onOKClick, onCancelClick, okText, cancelText)
        local state = M.MsgUI
        state.Type, state.MsgTable, state.open = kind, lines, true
        state.OnOkClick, state.OnCancelClick = onOKClick, onCancelClick
        state.OkText, state.CancelText = okText, cancelText
    end

    function M.ShowQRCodeUI(showType)
        M.QRCodeUI.type = showType
        M.OpenUI('QRCodeUI')
    end

    function M.OpenUI(name) M[name].open = true end
    function M.CloseUI(name) M[name].open = false end

    function M.CloseAllUI(except)
        for _, name in ipairs(M.UINames) do
            if not except or not table.contains(except, name) then M[name].open = false end
        end
    end
end

return UIMgr
