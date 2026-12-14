--==================================================
-- LIQUID GLASS UI  |  UI อย่างเดียว (ยังไม่มีฟังก์ชันจริง)
--  - รันแล้ว UI จะยังไม่ขึ้น
--  - มือถือ: แตะ 3 นิ้วพร้อมกัน 2 ครั้ง เพื่อเปิด/ปิด
--  - คอม: กด RightControl เพื่อเปิด/ปิด
--  - ลากหน้าต่างได้ที่แถบด้านบน (ตรงชื่อ / พื้นที่ว่างข้างบน)
--==================================================

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local RunService       = game:GetService("RunService")
local CoreGui          = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

-- ชื่อที่โชว์มุมซ้ายบน (แก้ได้)
local HUB_TITLE = "My Hub"
local HUB_SUB   = "Liquid Glass UI"

local GUI_NAME = "LiquidGlassUI"

--------------------------------------------------
-- ลบของเก่าที่อาจรันค้างอยู่
--------------------------------------------------
local parentGui = (gethui and gethui()) or CoreGui
pcall(function()
    for _, n in ipairs({ GUI_NAME, "DragonHubUI", "DragonHubUI_Cursor" }) do
        local old = parentGui:FindFirstChild(n)
        if old then old:Destroy() end
    end
end)
if getgenv and getgenv().LiquidGlassCleanup then
    pcall(getgenv().LiquidGlassCleanup)
end
if getgenv and getgenv().DragonHubCleanup then
    pcall(getgenv().DragonHubCleanup)
end

local connections = {}
local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(connections, c)
    return c
end

--------------------------------------------------
-- สี / ขนาด
--------------------------------------------------
local C = {
    Glass  = Color3.fromRGB(20, 22, 27),
    Side   = Color3.fromRGB(8, 9, 12),
    Card   = Color3.fromRGB(46, 48, 55),
    Text   = Color3.fromRGB(242, 243, 247),
    Sub    = Color3.fromRGB(150, 154, 164),
    Accent = Color3.fromRGB(104, 120, 232),
    Green  = Color3.fromRGB(46, 204, 113),
    Off    = Color3.fromRGB(72, 74, 82),
}
local W, H = 806, 532
local SIDEBAR_W = 178
local WHITE = Color3.new(1, 1, 1)

local function new(class, props, children)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    for _, ch in ipairs(children or {}) do ch.Parent = o end
    return o
end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end

-- เส้นขอบกระจก (สว่างมุมซ้ายบน จางไปทางอื่น)
local function glassStroke(parent, alpha)
    alpha = alpha or 0.55
    local st = new("UIStroke", {
        Color = WHITE, Thickness = 1, Transparency = 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent,
    })
    new("UIGradient", {
        Rotation = 35,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, alpha),
            NumberSequenceKeypoint.new(0.5, 0.92),
            NumberSequenceKeypoint.new(1, math.min(alpha + 0.2, 0.97)),
        }),
        Parent = st,
    })
    return st
end

local function label(parent, txt, x, y, w, h, size, color, font, align)
    return new("TextLabel", {
        Text = txt, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundTransparency = 1, Font = font or Enum.Font.GothamMedium,
        TextSize = size, TextColor3 = color or C.Text,
        TextXAlignment = align or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center, Parent = parent,
    })
end

local function button(parent, x, y, w, h)
    return new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Parent = parent,
    })
end

local function glassCard(parent, x, y, w, h, r)
    local f = new("Frame", {
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = C.Card, BackgroundTransparency = 0.55,
        BorderSizePixel = 0, Parent = parent,
    }, { corner(r or 14) })
    glassStroke(f, 0.6)
    return f
end

--------------------------------------------------
-- ScreenGui + หน้าต่างหลัก
--------------------------------------------------
local ScreenGui = new("ScreenGui", {
    Name = GUI_NAME, ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})
if syn and syn.protect_gui then pcall(syn.protect_gui, ScreenGui) end
ScreenGui.Parent = parentGui

local Main = new("CanvasGroup", {
    Name = "Main", Size = UDim2.fromOffset(W, H),
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = C.Glass, BackgroundTransparency = 0.12, GroupTransparency = 1,
    BorderSizePixel = 0, ClipsDescendants = true,
    Visible = false,                       -- รันแล้วยังไม่ขึ้น
    Parent = ScreenGui,
}, { corner(22) })
glassStroke(Main, 0.4)

-- แสงสะท้อนบนกระจก
new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0,
    Parent = Main,
}, {
    new("UIGradient", {
        Rotation = 35,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.92),
            NumberSequenceKeypoint.new(0.45, 1),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }),
})

-- ปรับขนาดให้พอดีจอ (มือถือ)
local Scale = new("UIScale", { Parent = Main })
local function updateScale()
    local vp = workspace.CurrentCamera.ViewportSize
    Scale.Scale = math.clamp(math.min((vp.X - 30) / W, (vp.Y - 30) / H), 0.4, 1.3)
end
updateScale()
connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), updateScale)

-- พื้นที่สำหรับลาก (ด้านบน)
local DragBar = new("Frame", {
    Size = UDim2.fromOffset(W, 92), BackgroundTransparency = 1, Parent = Main,
})

--------------------------------------------------
-- แถบซ้าย
--------------------------------------------------
local Sidebar = new("Frame", {
    Size = UDim2.fromOffset(SIDEBAR_W, H), BackgroundColor3 = C.Side,
    BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = Main,
})
new("Frame", {
    Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0),
    BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0, Parent = Sidebar,
})
label(Sidebar, HUB_TITLE, 20, 18, 150, 36, 28, C.Text, Enum.Font.GothamBold)
label(Sidebar, HUB_SUB, 20, 54, 150, 20, 14, C.Sub, Enum.Font.Gotham)

local NAV = {
    { key = "home",      name = "Home",        icon = "🏠" },
    { key = "music",     name = "Music",       icon = "🎶" },
    { key = "admin",     name = "Admin Track", icon = "🎧" },
    { key = "community", name = "Community",   icon = "👥" },
    { key = "music2",    name = "Music",       icon = "🎵" },
    { key = "settings",  name = "Settings",    icon = "⚙️" },
}
local navItems = {}

-- ส่วนล่างของแถบซ้าย: รูปโปรไฟล์ + Settings
local footerAvatar = new("ImageLabel", {
    Position = UDim2.fromOffset(18, 485), Size = UDim2.fromOffset(30, 30),
    BackgroundColor3 = C.Card, BorderSizePixel = 0, Image = "", Parent = Sidebar,
}, { corner(15) })
label(Sidebar, "Settings", 58, 485, 90, 30, 14, C.Text)
label(Sidebar, "›", 148, 483, 20, 30, 24, C.Sub, Enum.Font.Gotham, Enum.TextXAlignment.Center)

--------------------------------------------------
-- ส่วนหัวด้านขวา: ปุ่มหน้าต่าง / ค้นหา / กระดิ่ง / โปรไฟล์
--------------------------------------------------
-- เปิด/ปิดแบบนุ่ม ๆ: เฟด + ไถลขึ้นเล็กน้อย
local shown = false
local openTween
local function setShown(v)
    if v == shown then return end
    shown = v
    if openTween then openTween:Cancel() end
    if v then
        local target = Main.Position
        Main.Position = target + UDim2.fromOffset(0, 22)
        Main.GroupTransparency = 1
        Main.Visible = true
        openTween = TweenService:Create(Main,
            TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
            { GroupTransparency = 0, Position = target })
        openTween:Play()
    else
        local target = Main.Position
        openTween = TweenService:Create(Main,
            TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            { GroupTransparency = 1, Position = target + UDim2.fromOffset(0, 16) })
        local tw = openTween
        tw.Completed:Connect(function(state)
            if state == Enum.PlaybackState.Completed and not shown then
                Main.Visible = false
                Main.Position = target
            end
        end)
        tw:Play()
    end
end
local function hide() setShown(false) end

local function winBtn(txt, cx, onClick)
    local b = new("TextButton", {
        Text = txt, Font = Enum.Font.GothamMedium, TextSize = 15, TextColor3 = C.Sub,
        BackgroundTransparency = 1, AutoButtonColor = false,
        Position = UDim2.fromOffset(cx - 14, 8), Size = UDim2.fromOffset(28, 24), Parent = Main,
    })
    if onClick then connect(b.MouseButton1Click, onClick) end
    return b
end
winBtn("?", 695)
winBtn("–", 725, hide)
winBtn("□", 755)
winBtn("×", 785, hide)

local search = new("Frame", {
    Position = UDim2.fromOffset(505, 48), Size = UDim2.fromOffset(193, 33),
    BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0, Parent = Main,
}, { corner(16) })
glassStroke(search, 0.6)
label(search, "🔍", 12, 0, 22, 33, 13, C.Sub, Enum.Font.Gotham, Enum.TextXAlignment.Center)
label(search, "Search", 40, 0, 140, 33, 14, C.Sub, Enum.Font.Gotham)

label(Main, "🔔", 709, 50, 28, 30, 18, C.Sub, Enum.Font.Gotham, Enum.TextXAlignment.Center)
new("Frame", {
    Position = UDim2.fromOffset(729, 49), Size = UDim2.fromOffset(11, 11),
    BackgroundColor3 = Color3.fromRGB(60, 140, 255), BorderSizePixel = 0, Parent = Main,
}, { corner(6) })

local topAvatar = new("ImageLabel", {
    Position = UDim2.fromOffset(748, 49), Size = UDim2.fromOffset(32, 32),
    BackgroundColor3 = C.Card, BorderSizePixel = 0, Image = "", Parent = Main,
}, { corner(16) })

task.spawn(function()
    local ok, img = pcall(Players.GetUserThumbnailAsync, Players, LocalPlayer.UserId,
        Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
    if ok then
        footerAvatar.Image = img
        topAvatar.Image = img
    end
end)

--------------------------------------------------
-- ชิ้นส่วนที่ใช้ซ้ำ: สวิตช์ / สไลเดอร์
--------------------------------------------------
local function makeToggle(parent, x, y, default, cb)
    local t = new("TextButton", {
        Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(40, 22),
        BackgroundColor3 = default and C.Accent or C.Off, Parent = parent,
    }, { corner(11) })
    local k = new("Frame", {
        Size = UDim2.fromOffset(16, 16), BorderSizePixel = 0, BackgroundColor3 = WHITE,
        Position = default and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3), Parent = t,
    }, { corner(8) })
    local v = default
    local function set(nv)
        v = nv
        local ti = TweenInfo.new(0.15)
        TweenService:Create(t, ti, { BackgroundColor3 = v and C.Accent or C.Off }):Play()
        TweenService:Create(k, ti, {
            Position = v and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3),
        }):Play()
        if cb then cb(v) end
    end
    connect(t.MouseButton1Click, function() set(not v) end)
    return { Button = t, Set = set, Get = function() return v end }
end

local function makeSlider(parent, x, y, w, init, onChange)
    local track = new("Frame", {
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 6),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = parent,
    }, { corner(3) })
    local fill = new("Frame", {
        Size = UDim2.fromScale(init, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = track,
    }, {
        corner(3),
        new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(92, 108, 226), Color3.fromRGB(150, 166, 246)) }),
    })
    local knob = new("Frame", {
        Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(init, 0.5), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = track,
    }, { corner(8) })
    local hit = new("TextButton", {
        Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 16, 0, 28),
        Position = UDim2.fromOffset(-8, -11), Parent = track,
    })
    local active
    local function setA(a)
        a = math.clamp(a, 0, 1)
        fill.Size = UDim2.fromScale(a, 1)
        knob.Position = UDim2.fromScale(a, 0.5)
        if onChange then onChange(a) end
    end
    local function fromX(px)
        setA((px - track.AbsolutePosition.X) / track.AbsoluteSize.X)
    end
    connect(hit.InputBegan, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1
            and i.UserInputType ~= Enum.UserInputType.Touch then return end
        active = i
        fromX(i.Position.X)
    end)
    connect(UserInputService.InputChanged, function(i)
        if not active then return end
        if active.UserInputType == Enum.UserInputType.Touch then
            if i ~= active then return end
        elseif i.UserInputType ~= Enum.UserInputType.MouseMovement then
            return
        end
        fromX(i.Position.X)
    end)
    connect(UserInputService.InputEnded, function(i)
        if active and (i == active or i.UserInputType == Enum.UserInputType.MouseButton1) then
            active = nil
        end
    end)
    return setA
end

-- การ์ดฝั่งขวา (Discord / YouTube / TikTok) ใช้ซ้ำหลายหน้า
local function buildCards(page)
    -- Discord
    local d = new("Frame", {
        Position = UDim2.fromOffset(490, 154), Size = UDim2.fromOffset(278, 86),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = page,
    }, {
        corner(16),
        new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(78, 112, 238), Color3.fromRGB(160, 100, 236)) }),
    })
    glassStroke(d, 0.5)
    local logo = new("Frame", {
        Position = UDim2.fromOffset(22, 24), Size = UDim2.fromOffset(52, 38),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = d,
    }, { corner(16) })
    for _, ex in ipairs({ 13, 31 }) do
        new("Frame", {
            Position = UDim2.fromOffset(ex, 13), Size = UDim2.fromOffset(8, 11),
            BackgroundColor3 = Color3.fromRGB(88, 101, 242), BorderSizePixel = 0, Parent = logo,
        }, { corner(4) })
    end
    label(d, "1500", 92, 12, 170, 38, 31, WHITE, Enum.Font.GothamBold)
    label(d, "Members", 92, 48, 170, 22, 17, WHITE, Enum.Font.GothamMedium)
    local wm = label(d, "♫", 208, 10, 64, 64, 58, WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    wm.TextTransparency = 0.85

    -- YouTube
    local y = glassCard(page, 490, 248, 134, 114, 16)
    local yi = new("Frame", {
        Position = UDim2.fromOffset(41, 12), Size = UDim2.fromOffset(52, 36),
        BackgroundColor3 = Color3.fromRGB(232, 36, 36), BorderSizePixel = 0, Parent = y,
    }, { corner(10) })
    label(yi, "▶", 0, 0, 52, 36, 18, WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    label(y, "10K", 0, 52, 134, 32, 27, C.Text, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    label(y, "Subscribers", 0, 84, 134, 20, 13, C.Sub, Enum.Font.GothamMedium, Enum.TextXAlignment.Center)

    -- TikTok
    local t = glassCard(page, 634, 248, 134, 114, 16)
    local ti = new("Frame", {
        Position = UDim2.fromOffset(45, 8), Size = UDim2.fromOffset(44, 44),
        BackgroundColor3 = Color3.fromRGB(8, 8, 10), BorderSizePixel = 0, Parent = t,
    }, { corner(10) })
    label(ti, "♪", 0, 0, 44, 44, 26, WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    label(t, "25K", 0, 52, 134, 32, 27, C.Text, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    label(t, "Followers", 0, 84, 134, 20, 13, C.Sub, Enum.Font.GothamMedium, Enum.TextXAlignment.Center)
end

--------------------------------------------------
-- หน้าต่าง ๆ (Pages)
--------------------------------------------------
local pages = {}
for _, item in ipairs(NAV) do
    pages[item.key] = new("CanvasGroup", {
        Name = item.key, Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1,
        Visible = false, Parent = Main,
    })
end

---------- Home ----------
do
    local p = pages.home
    local tabNames = { "Info", "Community", "Teams", "Reference" }
    local tabX     = { 214, 322, 428, 509 }
    local tabLabels = {}
    local underline = new("Frame", {
        Position = UDim2.fromOffset(tabX[1] - 18, 128), Size = UDim2.fromOffset(36, 2),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = p,
    }, { corner(1) })
    for i, name in ipairs(tabNames) do
        local b = button(p, tabX[i] - 55, 102, 110, 28)
        local lb = label(b, name, 0, 0, 110, 28, 15, i == 1 and C.Text or C.Sub,
            i == 1 and Enum.Font.GothamBold or Enum.Font.GothamMedium, Enum.TextXAlignment.Center)
        tabLabels[i] = lb
        connect(b.MouseButton1Click, function()
            for j, l in ipairs(tabLabels) do
                l.TextColor3 = (j == i) and C.Text or C.Sub
                l.Font = (j == i) and Enum.Font.GothamBold or Enum.Font.GothamMedium
            end
            TweenService:Create(underline, TweenInfo.new(0.18), {
                Position = UDim2.fromOffset(tabX[i] - 18, 128),
            }):Play()
        end)
    end
    new("Frame", {
        Position = UDim2.fromOffset(196, 135), Size = UDim2.fromOffset(582, 1),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0, Parent = p,
    })

    label(p, "About", 209, 152, 200, 32, 23, C.Text, Enum.Font.GothamBold)
    local para = label(p,
        "Custom ipsum dolor sit amet, consectetur adipiscing elit. Sed do eiusmod tempor "
        .. "incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud "
        .. "exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat.",
        209, 190, 262, 120, 13, C.Text, Enum.Font.Gotham)
    para.TextWrapped = true
    para.TextYAlignment = Enum.TextYAlignment.Top

    local follow = new("TextButton", {
        Text = "Follow", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = WHITE,
        AutoButtonColor = false, BackgroundColor3 = C.Green, BorderSizePixel = 0,
        Position = UDim2.fromOffset(209, 326), Size = UDim2.fromOffset(90, 28), Parent = p,
    }, { corner(14) })
    local dl = new("TextButton", {
        Text = "Download More", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = C.Text,
        AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(309, 326), Size = UDim2.fromOffset(122, 28), Parent = p,
    }, { corner(14) })
    new("UIStroke", { Color = C.Green, Thickness = 1.5, Parent = dl })

    buildCards(p)
    label(p, "Powered by Liquid Glass UI", 190, 408, 588, 20, 11, C.Sub, Enum.Font.Gotham,
        Enum.TextXAlignment.Center)
end

---------- Music ("Your Music") ----------
do
    local p = pages.music
    local tabs = { { "Music", 232 }, { "Tab", 292 }, { "Sports", 362 } }
    for i, t in ipairs(tabs) do
        label(p, t[1], t[2] - 40, 100, 80, 26, 14, i == 1 and C.Text or C.Sub,
            i == 1 and Enum.Font.GothamBold or Enum.Font.GothamMedium, Enum.TextXAlignment.Center)
    end
    new("Frame", {
        Position = UDim2.fromOffset(203, 124), Size = UDim2.fromOffset(58, 2),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = p,
    }, { corner(1) })
    label(p, "🔔", 408, 100, 26, 26, 15, C.Sub, Enum.Font.Gotham, Enum.TextXAlignment.Center)
    new("Frame", {
        Position = UDim2.fromOffset(424, 100), Size = UDim2.fromOffset(9, 9),
        BackgroundColor3 = Color3.fromRGB(235, 70, 70), BorderSizePixel = 0, Parent = p,
    }, { corner(5) })

    local card = glassCard(p, 200, 134, 272, 290, 16)
    label(card, "Your Music", 16, 12, 200, 28, 19, C.Text, Enum.Font.GothamBold)
    label(card, "×", 236, 10, 24, 28, 20, C.Sub, Enum.Font.GothamMedium, Enum.TextXAlignment.Center)

    local function volumeRow(y, icon, init, valueText)
        label(card, "Music Volume", 16, y, 200, 20, 13, C.Text, Enum.Font.GothamMedium)
        label(card, icon, 14, y + 26, 22, 22, 14, C.Sub, Enum.Font.Gotham, Enum.TextXAlignment.Center)
        local val = label(card, valueText, 218, y + 24, 40, 24, 13, C.Text, Enum.Font.GothamMedium,
            Enum.TextXAlignment.Right)
        makeSlider(card, 42, y + 34, 166, init, function(a)
            local n = math.floor(a * 100 + 0.5)
            val.Text = (n <= 0) and "Off" or tostring(n)
        end)
    end
    volumeRow(52, "🔈", 0.8, "80")
    volumeRow(110, "🔇", 1.0, "Off")

    label(card, "Loop", 16, 176, 60, 24, 14, C.Text, Enum.Font.GothamMedium)
    local info = new("Frame", {
        Position = UDim2.fromOffset(56, 180), Size = UDim2.fromOffset(16, 16),
        BackgroundTransparency = 1, BorderSizePixel = 0, Parent = card,
    }, { corner(8) })
    new("UIStroke", { Color = C.Sub, Thickness = 1.2, Parent = info })
    label(info, "i", 0, 0, 16, 16, 11, C.Sub, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    local loopLb = label(card, "Off", 150, 176, 56, 24, 13, C.Text, Enum.Font.GothamMedium,
        Enum.TextXAlignment.Right)
    makeToggle(card, 214, 177, false, function(v) loopLb.Text = v and "On" or "Off" end)

    new("Frame", {
        Position = UDim2.fromOffset(0, 220), Size = UDim2.fromOffset(272, 1),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0, Parent = card,
    })
    -- แถวปุ่มควบคุมเพลง
    local note = new("Frame", {
        Position = UDim2.fromOffset(14, 232), Size = UDim2.fromOffset(40, 40),
        BackgroundColor3 = Color3.fromRGB(8, 8, 10), BorderSizePixel = 0, Parent = card,
    }, { corner(8) })
    label(note, "♫", 0, 0, 40, 40, 22, WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    label(card, "⇄", 66, 238, 28, 28, 17, C.Text, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    label(card, "|◀", 100, 238, 28, 28, 14, C.Text, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    local pc = new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, BackgroundTransparency = 0.85,
        BorderSizePixel = 0, Position = UDim2.fromOffset(134, 232), Size = UDim2.fromOffset(40, 40), Parent = card,
    }, { corner(20) })
    local playTxt = label(pc, "▶", 0, 0, 40, 40, 16, C.Text, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    local playing = false
    connect(pc.MouseButton1Click, function()
        playing = not playing
        playTxt.Text = playing and "II" or "▶"
    end)
    label(card, "▶|", 182, 238, 28, 28, 14, C.Text, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    label(card, "♥", 212, 238, 26, 28, 18, Color3.fromRGB(240, 80, 80), Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    label(card, "↻", 238, 238, 28, 28, 18, C.Text, Enum.Font.GothamBold, Enum.TextXAlignment.Center)

    buildCards(p)
end

---------- Admin Track ----------
local adminBars, adminPlaying = {}, true
do
    local p = pages.admin

    -- เครื่องเล่น + กราฟเสียง
    local player = glassCard(p, 200, 100, 274, 122, 16)
    local N = 30
    for i = 1, N do
        local base = 0.3 + 0.7 * math.abs(math.sin(i * 1.7) * math.cos(i * 0.6))
        local bar = new("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.fromOffset(17 + (i - 1) * 8, 66), Size = UDim2.fromOffset(5, math.max(6, base * 52)),
            BackgroundColor3 = Color3.fromHSV(0.52 + 0.28 * (i / N), 0.5, 0.95),
            BorderSizePixel = 0, Parent = player,
        }, { corner(2) })
        adminBars[i] = { Frame = bar, Base = base }
    end
    local ctrl = {
        { "⇄", 30 }, { "■", 62 }, { "|◀", 94 }, { "▶|", 180 }, { "↻", 212 }, { "▤", 244 },
    }
    for _, c in ipairs(ctrl) do
        label(player, c[1], c[2] - 14, 80, 28, 28, 15, C.Text, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    end
    local pb = new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(118, 132, 244),
        BorderSizePixel = 0, Position = UDim2.fromOffset(121, 76), Size = UDim2.fromOffset(32, 32), Parent = player,
    }, { corner(16) })
    local pauseTxt = label(pb, "II", 0, 0, 32, 32, 13, WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    connect(pb.MouseButton1Click, function()
        adminPlaying = not adminPlaying
        pauseTxt.Text = adminPlaying and "II" or "▶"
    end)

    -- Dropdown
    local dd = glassCard(p, 200, 230, 274, 34, 10)
    label(dd, "Admin Track", 14, 0, 200, 34, 14, C.Text, Enum.Font.GothamMedium)
    label(dd, "▾", 240, 0, 22, 34, 14, C.Text, Enum.Font.GothamBold, Enum.TextXAlignment.Center)

    -- รายการเพลง
    local list = glassCard(p, 200, 272, 274, 250, 14)
    local playRow = new("Frame", {
        Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(262, 32),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.92, BorderSizePixel = 0, Parent = list,
    }, { corner(8) })
    local pi = new("Frame", {
        Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(20, 20),
        BackgroundColor3 = Color3.fromRGB(118, 132, 244), BorderSizePixel = 0, Parent = playRow,
    }, { corner(10) })
    label(pi, "▶", 1, 0, 20, 20, 9, WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    label(playRow, "Play Admin Music", 36, 0, 150, 32, 14, C.Text, Enum.Font.GothamMedium)
    makeToggle(playRow, 214, 5, true)

    local scroll = new("ScrollingFrame", {
        Position = UDim2.fromOffset(6, 44), Size = UDim2.fromOffset(262, 200),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageColor3 = Color3.fromRGB(190, 190, 200),
        CanvasSize = UDim2.fromOffset(0, 12 * 34), Parent = list,
    })
    local names = { "Track 1", "Track 2", "Track 3", "Track 5", "Track 6", "Track 7", "Track 8",
        "Track 9", "Track 10", "Track 11", "Track 12", "Track 13" }
    local rows, selected = {}, 1
    local function refresh()
        for i, r in ipairs(rows) do
            local on = (i == selected)
            r.Bg.BackgroundTransparency = on and 0.9 or 1
            r.TgTrack.Visible = on
            r.Radio.Visible = not on
        end
    end
    for i, nm in ipairs(names) do
        local b = new("TextButton", {
            Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, BackgroundTransparency = 1,
            BorderSizePixel = 0, Position = UDim2.fromOffset(0, (i - 1) * 34), Size = UDim2.fromOffset(250, 32),
            Parent = scroll,
        }, { corner(8) })
        label(b, nm, 10, 0, 150, 32, 14, C.Text, Enum.Font.GothamMedium)
        local trk = new("Frame", {
            Position = UDim2.fromOffset(198, 5), Size = UDim2.fromOffset(40, 22),
            BackgroundColor3 = C.Accent, BorderSizePixel = 0, Parent = b,
        }, { corner(11) })
        new("Frame", {
            Position = UDim2.fromOffset(21, 3), Size = UDim2.fromOffset(16, 16),
            BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = trk,
        }, { corner(8) })
        local radio = new("Frame", {
            Position = UDim2.fromOffset(218, 9), Size = UDim2.fromOffset(14, 14),
            BackgroundTransparency = 1, BorderSizePixel = 0, Parent = b,
        }, { corner(7) })
        new("UIStroke", { Color = C.Sub, Thickness = 1.5, Parent = radio })
        rows[i] = { Bg = b, TgTrack = trk, Radio = radio }
        connect(b.MouseButton1Click, function() selected = i refresh() end)
    end
    refresh()

    buildCards(p)
end

-- กราฟเสียงขยับเบา ๆ ตอนกดเล่น (แค่ลูกเล่นของ UI)
connect(RunService.RenderStepped, function()
    if not (Main.Visible and pages.admin.Visible and adminPlaying) then return end
    local t = os.clock()
    for i, b in ipairs(adminBars) do
        local k = 0.45 + 0.55 * math.abs(math.sin(t * 3 + i * 0.7))
        b.Frame.Size = UDim2.fromOffset(5, math.max(6, b.Base * 52 * k))
    end
end)

--------------------------------------------------
-- เมนูซ้าย + สลับหน้า
--------------------------------------------------
local currentKey
local function showPage(key)
    local changed = (currentKey ~= key)
    currentKey = key
    for k, pg in pairs(pages) do
        if k == key then
            pg.Visible = true
            if changed and Main.Visible then
                pg.GroupTransparency = 1
                pg.Position = UDim2.fromOffset(0, 14)
                TweenService:Create(pg, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                    { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }):Play()
            else
                pg.GroupTransparency = 0
                pg.Position = UDim2.fromOffset(0, 0)
            end
        else
            pg.Visible = false
        end
    end
    for _, it in ipairs(navItems) do
        local on = (it.Key == key)
        TweenService:Create(it.Button, TweenInfo.new(0.15), { BackgroundTransparency = on and 0.9 or 1 }):Play()
        it.Bar.Visible = on
        it.Label.TextColor3 = on and C.Text or Color3.fromRGB(205, 207, 214)
    end
end

for i, item in ipairs(NAV) do
    local y = 106 + (i - 1) * 41
    local b = new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, BackgroundTransparency = 1,
        BorderSizePixel = 0, Position = UDim2.fromOffset(12, y), Size = UDim2.fromOffset(154, 36),
        Parent = Sidebar,
    }, { corner(10) })
    local bar = new("Frame", {
        Position = UDim2.fromOffset(2, 8), Size = UDim2.fromOffset(3, 20),
        BackgroundColor3 = Color3.fromRGB(96, 130, 255), BorderSizePixel = 0, Visible = false, Parent = b,
    }, { corner(2) })
    label(b, item.icon, 12, 0, 24, 36, 16, C.Text, Enum.Font.Gotham, Enum.TextXAlignment.Center)
    local lb = label(b, item.name, 42, 0, 108, 36, 14, C.Text, Enum.Font.GothamMedium)
    navItems[i] = { Key = item.key, Button = b, Bar = bar, Label = lb }
    connect(b.MouseButton1Click, function() showPage(item.key) end)
    connect(b.MouseEnter, function()
        if currentKey ~= item.key then
            TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.95 }):Play()
        end
    end)
    connect(b.MouseLeave, function()
        if currentKey ~= item.key then
            TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 1 }):Play()
        end
    end)
end
showPage("home")

--------------------------------------------------
-- เปิด/ปิด UI
--------------------------------------------------
local function toggleUI() setShown(not shown) end

connect(UserInputService.InputBegan, function(i, gp)
    if not gp and i.KeyCode == Enum.KeyCode.RightControl then toggleUI() end
end)

--------------------------------------------------
-- ลากหน้าต่าง
--------------------------------------------------
do
    local dragging, dragInput, startPos, startMouse

    local function clampPos(x, y)
        local vp = ScreenGui.AbsoluteSize
        local sz = Main.AbsoluteSize
        x = math.clamp(x, sz.X / 2, math.max(sz.X / 2, vp.X - sz.X / 2))
        y = math.clamp(y, sz.Y / 2, math.max(sz.Y / 2, vp.Y - sz.Y / 2))
        return x, y
    end

    connect(DragBar.InputBegan, function(i)
        if dragging then return end
        if i.UserInputType ~= Enum.UserInputType.MouseButton1
            and i.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging, dragInput = true, i
        startPos = Main.AbsolutePosition - ScreenGui.AbsolutePosition + Main.AbsoluteSize / 2
        startMouse = Vector2.new(i.Position.X, i.Position.Y)
    end)

    connect(UserInputService.InputChanged, function(i)
        if not dragging then return end
        if dragInput.UserInputType == Enum.UserInputType.Touch then
            if i ~= dragInput then return end
        elseif i.UserInputType ~= Enum.UserInputType.MouseMovement then
            return
        end
        local d = Vector2.new(i.Position.X, i.Position.Y) - startMouse
        local x, y = clampPos(startPos.X + d.X, startPos.Y + d.Y)
        Main.Position = UDim2.fromOffset(x, y)
    end)

    connect(UserInputService.InputEnded, function(i)
        if dragging and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseButton1) then
            dragging = false
        end
    end)
end

--------------------------------------------------
-- แตะ 3 นิ้ว "พร้อมกัน" 2 ครั้ง เพื่อเปิด/ปิด (มือถือ)
--------------------------------------------------
do
    local REQUIRED_FINGERS = 3
    local REQUIRED_TAPS    = 2
    local SIMUL_WINDOW     = 0.2   -- 3 นิ้วต้องลงจอห่างกันไม่เกินกี่วินาที
    local MAX_HOLD         = 0.5   -- แตะค้างได้นานสุดกี่วินาที
    local TAP_GAP          = 1.0   -- แตะครั้งที่ 2 ต้องตามมาภายในกี่วินาที

    local touches, session = {}, nil
    local tapCount, lastTap = 0, 0

    local function count()
        local n = 0
        for input in pairs(touches) do
            if input.UserInputState == Enum.UserInputState.End
                or input.UserInputState == Enum.UserInputState.Cancel then
                touches[input] = nil
            else
                n += 1
            end
        end
        return n
    end

    connect(UserInputService.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch then return end
        local now = os.clock()
        if count() == 0 or not session then
            session = { start = now, maxFingers = 0, valid = true }
        end
        touches[input] = true
        if now - session.start > SIMUL_WINDOW then session.valid = false end
        session.maxFingers = math.max(session.maxFingers, count())
    end)

    connect(UserInputService.InputEnded, function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch then return end
        touches[input] = nil
        if count() > 0 or not session then return end

        local s, now = session, os.clock()
        session = nil
        if not (s.valid and s.maxFingers == REQUIRED_FINGERS and now - s.start <= MAX_HOLD) then
            tapCount = 0
            return
        end
        if now - lastTap > TAP_GAP then tapCount = 0 end
        lastTap = now
        tapCount += 1
        if tapCount >= REQUIRED_TAPS then
            tapCount = 0
            toggleUI()
        end
    end)
end

--------------------------------------------------
-- เก็บกวาดเมื่อรันซ้ำ
--------------------------------------------------
local function cleanup()
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    pcall(function() ScreenGui:Destroy() end)
end
if getgenv then getgenv().LiquidGlassCleanup = cleanup end

return { Window = Main, Pages = pages, Toggle = toggleUI, ShowPage = showPage }
