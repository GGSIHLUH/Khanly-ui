-- AstaUI V2 • menu roda, wipe diagonal, drawer pilihan, pencarian, kartu event
local Players, UIS, TS, RS, Stats = game:GetService("Players"), game:GetService("UserInputService"),
    game:GetService("TweenService"), game:GetService("RunService"), game:GetService("Stats")
local LP = Players.LocalPlayer

local Library = {}
Library.__index = Library

local function thumb(id) return "rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420" end
local ICON, BACK, AD = thumb(87697428137107), thumb(129396294138527), thumb(137143649537671)

local IDS = {
    home=10723407389, settings=10734950309, search=10734943674, minus=10734896206,
    ["maximize-2"]=10734886496, x=10747384394, list=10723433811, ["layout-grid"]=10723424838,
    terminal=10734982144, ["sliders-horizontal"]=10734963191, check=10709790644, info=10723415903,
    user=10747373176, palette=10734910430, bell=10709775704, swords=10734975692, eye=10723346959,
    ["gamepad-2"]=10723395215, ["message-circle"]=10734888000, star=10734966248, link=10723426722,
}
local loaded
local function icon(v)
    if not v then return "" end
    if type(v) == "number" then return thumb(v) end
    if v:find("rbx") == 1 then return v end
    if not IDS[v] and not loaded then
        loaded = true
        pcall(function()
            local src = game:HttpGet("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/src/Icons.lua")
            for k, id in pairs(loadstring(src)().assets) do IDS[k:gsub("^lucide%-", "")] = id:match("%d+") end
        end)
    end
    return "rbxassetid://" .. (IDS[v] or IDS.star)
end

local hex, WHITE, BLACK = Color3.fromHex, Color3.new(1,1,1), Color3.new(0,0,0)
local THEMES = {
    Asta   = {hex("#0F1722"), hex("#A8D8FF")}, Pink = {hex("#12111B"), hex("#FF92B8")},
    Purple = {hex("#171329"), hex("#BF97FF")}, Blue = {hex("#0C1727"), hex("#77BEFF")},
    Jade   = {hex("#0C1A18"), hex("#5FE3C0")}, Orange = {hex("#201613"), hex("#FFAF7D")},
}
local ORDER = {"Asta","Pink","Purple","Blue","Jade","Orange"}
local function palette(t)
    return {bg=t[1], accent=t[2], card=t[1]:Lerp(t[2], 0.08), sel=t[1]:Lerp(t[2], 0.28),
        text=WHITE, sub=hex("#B9B8C6")}
end

local function new(class, props, kids)
    local o = Instance.new(class)
    if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
    if o:IsA("GuiButton") then o.AutoButtonColor = false end
    for k, v in pairs(props or {}) do if k ~= "Parent" then o[k] = v end end
    for _, c in ipairs(kids or {}) do c.Parent = o end
    if props and props.Parent then o.Parent = props.Parent end
    return o
end
local function round(r) return new("UICorner", {CornerRadius=UDim.new(0, r)}) end
local function list(g, dir)
    return new("UIListLayout", {Padding=UDim.new(0,g), SortOrder=Enum.SortOrder.LayoutOrder,
        FillDirection=dir or Enum.FillDirection.Vertical})
end
local function press(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function run(f, ...) if f then task.spawn(f, ...) end end

function Library.new()
    local self = setmetatable({bind={}, conns={}, theme="Asta", pal=palette(THEMES.Asta),
        wipeOn=true, notifs=true, corner="Kanan atas"}, Library)
    local parent = gethui and gethui()
    if not parent then
        local ok, core = pcall(function() return game:GetService("CoreGui") end)
        parent = ok and core or LP:WaitForChild("PlayerGui")
    end
    local old = parent:FindFirstChild("AstaUI2")
    if old then old:Destroy() end
    self.gui = new("ScreenGui", {Name="AstaUI2", ResetOnSpawn=false, IgnoreGuiInset=true,
        DisplayOrder=999, ZIndexBehavior=Enum.ZIndexBehavior.Sibling, Parent=parent})
    self.toasts = new("Frame", {BackgroundTransparency=1, Size=UDim2.new(0,250,1,-100), ZIndex=60,
        Parent=self.gui}, {list(8)})
    self:SetNotifyPosition(self.corner)
    table.insert(self.conns, UIS.InputChanged:Connect(function(i)
        local d = self.drag
        if d and (i == d.input or i.UserInputType == Enum.UserInputType.MouseMovement) then
            d.move(i.Position - d.start, i.Position)
        end
    end))
    table.insert(self.conns, UIS.InputEnded:Connect(function(i)
        local d = self.drag
        if d and (i == d.input or i.UserInputType == d.input.UserInputType) then
            self.drag = nil
            if d.stop then d.stop(i.Position - d.start) end
        end
    end))
    return self
end

function Library:startDrag(i, move, stop) self.drag = {input=i, start=i.Position, move=move, stop=stop} end
function Library:tween(o, p, t, s, d)
    local tw = TS:Create(o, TweenInfo.new(t or 0.3, s or Enum.EasingStyle.Quint, d or Enum.EasingDirection.Out), p)
    tw:Play()
    return tw
end
function Library:paint(o, prop, key)
    if not self.bind[o] then
        self.bind[o] = {}
        o.Destroying:Connect(function() self.bind[o] = nil end)
    end
    self.bind[o][prop] = key
    o[prop] = self.pal[key]
    return o
end
function Library:SetColors(bg, accent)
    self.pal = palette({bg, accent})
    for o, props in pairs(self.bind) do
        local goal = {}
        for p, k in pairs(props) do goal[p] = self.pal[k] end
        self:tween(o, goal, 0.45)
    end
end
function Library:SetTheme(name)
    if not THEMES[name] then return end
    self.theme = name
    self:SetColors(THEMES[name][1], THEMES[name][2])
end
function Library:Unload()
    for _, c in ipairs(self.conns) do c:Disconnect() end
    self.gui:Destroy()
end

function Library:text(parent, str, size, key, props)
    local l = new("TextLabel", {BackgroundTransparency=1, Text=str or "", TextSize=size,
        Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd, Size=UDim2.new(1,0,0,size+5), Parent=parent})
    for k, v in pairs(props or {}) do l[k] = v end
    return self:paint(l, "TextColor3", key or "text")
end
function Library:image(parent, name, size, key, props)
    local i = new("ImageLabel", {BackgroundTransparency=1, Image=icon(name),
        Size=UDim2.fromOffset(size,size), Parent=parent})
    for k, v in pairs(props or {}) do i[k] = v end
    if key then self:paint(i, "ImageColor3", key) end
    return i
end
-- permukaan kaca
function Library:glass(o, radius, key, alpha)
    round(radius).Parent = o
    self:paint(o, "BackgroundColor3", key or "card")
    o.BackgroundTransparency = alpha or 0.2
    new("UIStroke", {Color=WHITE, Transparency=0.88, ApplyStrokeMode=Enum.ApplyStrokeMode.Border, Parent=o})
    return o
end
function Library:circle(parent, name, size, fn, props)
    local b = new("TextButton", {Text="", Size=UDim2.fromOffset(size,size), Parent=parent})
    for k, v in pairs(props or {}) do b[k] = v end
    self:glass(b, size//2)
    self:image(b, name, size//2, "text", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromScale(.5,.5)})
    b.Activated:Connect(function() run(fn) end)
    return b
end

function Library:SetNotifyPosition(p)
    self.corner = p
    local right, top = p:find("Kanan") ~= nil, p:find("atas") ~= nil
    self.toasts.AnchorPoint = Vector2.new(right and 1 or 0, top and 0 or 1)
    self.toasts.Position = UDim2.new(right and 1 or 0, right and -12 or 12, top and 0 or 1, top and 60 or -12)
    self.toasts.UIListLayout.VerticalAlignment = top and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
end
function Library:Notify(c)
    if not self.notifs then return end
    local wrap = new("Frame", {BackgroundTransparency=1, Size=UDim2.new(1,0,0,52), Parent=self.toasts})
    local side = self.corner:find("Kanan") and 1 or -1
    local box = new("Frame", {Size=UDim2.fromScale(1,1), Position=UDim2.fromScale(side*1.2,0), Parent=wrap})
    self:glass(box, 14, "bg", 0.08)
    self:image(box, "bell", 18, "accent", {Position=UDim2.fromOffset(14,17)})
    self:text(box, c.Title or "Info", 13, "text", {Position=UDim2.fromOffset(42,8), Size=UDim2.new(1,-50,0,18)})
    self:text(box, c.Description or "", 11, "sub", {Position=UDim2.fromOffset(42,27), Size=UDim2.new(1,-50,0,16)})
    self:tween(box, {Position=UDim2.new()}, 0.45, Enum.EasingStyle.Back)
    task.delay(c.Duration or 4, function()
        if not wrap.Parent then return end
        self:tween(box, {Position=UDim2.fromScale(side*1.3,0)}, 0.3)
        task.delay(0.32, function() wrap:Destroy() end)
    end)
end

local function viewport()
    local cam = workspace.CurrentCamera
    return cam and cam.ViewportSize or Vector2.new(1280,720)
end
local function fit(w, h)
    local v = viewport()
    return math.min(1, (v.X-24)/w, (v.Y-60)/h)
end

---------------------------------------------------------------- KEY SYSTEM
function Library:CreateKeySystem(cfg)
    local lib = self
    lib:SetTheme(cfg.Theme or "Asta")
    local f = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromScale(.5,.5),
        Size=UDim2.fromOffset(330,210), Parent=lib.gui})
    lib:glass(f, 20, "bg", 0.05)
    local sc = new("UIScale", {Scale=0.6, Parent=f})
    lib:tween(sc, {Scale=fit(330,210)}, 0.5, Enum.EasingStyle.Back)
    lib:image(f, ICON, 44, nil, {Position=UDim2.fromOffset(18,16)})
    lib:text(f, cfg.Title or "Key System", 17, "text", {Position=UDim2.fromOffset(72,20), Size=UDim2.new(1,-84,0,20)})
    lib:text(f, "Masukkan key kamu", 11, "sub", {Position=UDim2.fromOffset(72,42), Size=UDim2.new(1,-84,0,16)})
    local box = new("TextBox", {Position=UDim2.fromOffset(18,74), Size=UDim2.new(1,-36,0,36), Text="",
        PlaceholderText="Key...", ClearTextOnFocus=false, TextSize=13, Font=Enum.Font.GothamMedium, Parent=f})
    lib:glass(box, 12)
    lib:paint(box, "TextColor3", "text")
    local row = new("Frame", {BackgroundTransparency=1, Position=UDim2.fromOffset(18,118),
        Size=UDim2.new(1,-36,0,30), Parent=f}, {list(8, Enum.FillDirection.Horizontal)})
    local KS = {}
    local function pill(parent, label, size, key, alpha, fn)
        local b = new("TextButton", {Text=label, Size=size, TextSize=12, Font=Enum.Font.GothamBold, Parent=parent})
        lib:glass(b, 12, key, alpha)
        lib:paint(b, "TextColor3", key == "accent" and "bg" or "text")
        b.Activated:Connect(function() run(fn) end)
        return b
    end
    function KS:CreateSocialButton(c)
        local b = pill(row, c.Type or "Link", UDim2.fromOffset(94,30), "card", 0.2, function()
            if setclipboard then setclipboard(c.Link or "") end
            lib:Notify({Title="Link "..(c.Type or ""), Description=c.Link})
        end)
        b.LayoutOrder = c.Order or 1
    end
    function KS:CreateButton(c)
        pill(f, c.Description or "Verify", UDim2.new(1,-36,0,38), "accent", 0, c.Callback).Position = UDim2.fromOffset(18,158)
    end
    function KS:GetText() return (box.Text:gsub("%s", "")) end
    function KS:Notify(c) lib:Notify(c) end
    function KS:Destroy() f:Destroy() end
    return KS
end

---------------------------------------------------------------- WINDOW
function Library:CreateWindow(cfg)
    local lib = self
    lib:SetTheme(cfg.Theme or "Asta")
    local W, H = cfg.Size and cfg.Size.X or 600, cfg.Size and cfg.Size.Y or 350
    local Window, tabs = {}, {}
    local current, pos, maxed, open = nil, 1, false, true

    local shell = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromScale(.5,.5),
        Size=UDim2.fromOffset(W,H), ClipsDescendants=true, Active=true, Parent=lib.gui})
    lib:glass(shell, 18, "bg", 0.04)
    shell.UIStroke.Transparency = 0.6
    lib:paint(shell.UIStroke, "Color", "accent")
    local scale = new("UIScale", {Scale=0, Parent=shell})
    local art = new("ImageLabel", {BackgroundTransparency=1, Size=UDim2.fromScale(1,1), ScaleType=Enum.ScaleType.Crop,
        Image=cfg.Background and icon(cfg.Background) or BACK, ImageTransparency=0.45, Parent=shell}, {round(18)})

    local function layer(z, parent)
        return new("Frame", {BackgroundTransparency=1, Size=UDim2.fromScale(1,1), ZIndex=z, Parent=parent or shell})
    end
    local home, pageRoot, head, over = layer(2), layer(3), layer(5), layer(10)
    pageRoot.Visible = false

    ------------------------------------------------ HOME
    local marquee = lib:text(home, "", 34, "accent", {Position=UDim2.fromOffset(0,70), Size=UDim2.fromOffset(2400,40),
        TextTransparency=0.82, TextTruncate=Enum.TextTruncate.None, Font=Enum.Font.GothamBlack})
    local brand = new("Frame", {BackgroundTransparency=1, Position=UDim2.fromOffset(14,10),
        Size=UDim2.fromOffset(220,60), Parent=home})
    lib:image(brand, ICON, 26, nil, {}).Parent = brand
    lib:text(brand, cfg.Title or "AstaRaids", 13, "text", {Position=UDim2.fromOffset(34,4), Size=UDim2.fromOffset(180,18)})
    lib:text(brand, LP.DisplayName, 11, "text", {Position=UDim2.fromOffset(2,32), Size=UDim2.fromOffset(200,14)})
    lib:text(brand, "@"..LP.Name, 9, "sub", {Position=UDim2.fromOffset(2,46), Size=UDim2.fromOffset(200,12)})
    lib:text(home, cfg.GameTitle or "AstaRaids Hub", 18, "text", {Position=UDim2.new(0,16,1,-90), Size=UDim2.new(.5,0,0,22)})
    lib:text(home, cfg.Description or cfg.Subtitle or "", 10, "sub", {Position=UDim2.new(0,16,1,-66), Size=UDim2.new(.5,0,0,14)})
    local links = new("Frame", {BackgroundTransparency=1, Position=UDim2.new(0,16,1,-44), Size=UDim2.new(.55,0,0,28),
        Parent=home}, {list(8, Enum.FillDirection.Horizontal)})
    for _, l in ipairs(cfg.Links or {{Name="Discord", Url="https://discord.gg/example"}}) do
        local b = new("TextButton", {Text=l.Name, Size=UDim2.fromOffset(78,28), TextSize=11,
            Font=Enum.Font.GothamBold, Parent=links})
        lib:glass(b, 14, "bg", 0.25)
        lib:paint(b, "TextColor3", "text")
        b.Activated:Connect(function()
            if setclipboard then setclipboard(l.Url) end
            lib:Notify({Title=l.Name.." disalin", Description=l.Url})
        end)
    end

    -- roda menu
    local wheel = new("TextButton", {Text="", BackgroundTransparency=1, Position=UDim2.new(1,-270,0,46),
        Size=UDim2.new(0,270,1,-46), ClipsDescendants=true, Parent=home})
    for i = -10, 10 do -- garis busur
        local tick = new("Frame", {BackgroundTransparency=0.75, AnchorPoint=Vector2.new(0,.5), Rotation=-i*3,
            Position=UDim2.new(0, 30 + i*i*0.8, .5, i*16), Size=UDim2.fromOffset(i%5 == 0 and 12 or 7, 1), Parent=wheel})
        lib:paint(tick, "BackgroundColor3", "text")
    end
    local dot = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.new(0,30,.5,0),
        Size=UDim2.fromOffset(9,9), Parent=wheel}, {round(9)})
    lib:paint(dot, "BackgroundColor3", "accent")

    local openPage
    local function drawWheel(t)
        for i, tab in ipairs(tabs) do
            local d = i - pos
            local a = math.abs(d)
            local near = math.max(0, 1 - a)
            tab.wheel.Visible = a < 3.2
            lib:tween(tab.wheel, {Position=UDim2.new(0, 46 + d*d*9, .5, d*52),
                Size=UDim2.fromOffset(150 + near*45, 36 + near*10)}, t or 0.35)
            lib:tween(tab.wheel, {BackgroundTransparency = near > .5 and 0.25 or 0.7}, t or 0.35)
            local fade = math.clamp(a*0.3, 0, 0.85)
            tab.wTitle.TextTransparency, tab.wIcon.ImageTransparency = fade, fade
            tab.wSub.Visible = near > .5
            tab.wTitle.Position = UDim2.fromOffset(52, near > .5 and 7 or 9)
        end
        local cur = tabs[math.clamp(math.floor(pos+.5), 1, math.max(#tabs,1))]
        if cur then marquee.Text = string.rep(cur.title:upper().."   ", 8) end
    end
    local function snap() pos = math.clamp(math.floor(pos+.5), 1, #tabs) drawWheel() end
    local moved = 0
    local function wheelDrag(i)
        if not press(i) then return end
        local start = pos
        moved = 0
        lib:startDrag(i, function(d)
            moved = math.max(moved, math.abs(d.Y))
            pos = math.clamp(start - d.Y/(52*scale.Scale), 0.7, #tabs+0.3)
            drawWheel(0.08)
        end, snap)
    end
    wheel.InputBegan:Connect(wheelDrag)
    table.insert(lib.conns, UIS.InputChanged:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseWheel or not home.Visible or not open then return end
        local m, a, s = i.Position, wheel.AbsolutePosition, wheel.AbsoluteSize
        if m.X >= a.X and m.X <= a.X+s.X and m.Y >= a.Y and m.Y <= a.Y+s.Y then
            pos = math.clamp(math.floor(pos+.5) - i.Position.Z, 1, #tabs)
            drawWheel()
        end
    end))
    table.insert(lib.conns, RS.RenderStepped:Connect(function()
        if home.Visible then marquee.Position = UDim2.fromOffset(-(os.clock()*28 % 300), 70) end
    end))

    ------------------------------------------------ WIPE DIAGONAL
    local wipeF = new("Frame", {Size=UDim2.fromScale(1,1), ZIndex=8, Visible=false, Parent=shell}, {round(18)})
    lib:paint(wipeF, "BackgroundColor3", "accent")
    local K = NumberSequenceKeypoint.new
    local grad = new("UIGradient", {Rotation=18, Transparency=NumberSequence.new({
        K(0,1), K(0.1,1), K(0.101,0), K(0.9,0), K(0.901,1), K(1,1)}), Parent=wipeF})
    local busy
    local function transition(change)
        if not lib.wipeOn then change() return end
        if busy then return end
        busy = true
        wipeF.Visible, grad.Offset = true, Vector2.new(-1,0)
        lib:tween(grad, {Offset=Vector2.new(0,0)}, 0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
        task.delay(0.22, function()
            change()
            lib:tween(grad, {Offset=Vector2.new(1,0)}, 0.28, Enum.EasingStyle.Sine)
            task.delay(0.3, function() wipeF.Visible, busy = false, false end)
        end)
    end

    ------------------------------------------------ HEADER
    local right = new("Frame", {BackgroundTransparency=1, AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-10,0,8),
        Size=UDim2.fromOffset(140,30), Parent=head})
    local back, menu, drawer, search
    openPage = function(tab)
        transition(function()
            current, pos = tab, tab.index
            home.Visible, pageRoot.Visible, back.Visible, menu.Visible = false, true, true, true
            for _, t in ipairs(tabs) do t.root.Visible = t == tab end
            tab.root.Position = UDim2.fromOffset(0,18)
            lib:tween(tab.root, {Position=UDim2.new()}, 0.4)
        end)
    end
    local function goHome()
        transition(function()
            current = nil
            home.Visible, pageRoot.Visible, back.Visible, menu.Visible = true, false, false, false
            drawWheel(0)
        end)
    end

    ------------------------------------------------ DRAWER PILIHAN
    function drawer(title, options, chosen, pick)
        over:ClearAllChildren()
        local scrim = new("TextButton", {Text="", BackgroundColor3=BLACK, BackgroundTransparency=1,
            Size=UDim2.fromScale(1,1), Parent=over}, {round(18)})
        lib:tween(scrim, {BackgroundTransparency=0.45}, 0.25)
        local p = new("Frame", {Position=UDim2.new(1,8,0,8), Size=UDim2.new(0,230,1,-16), Active=true, Parent=over})
        lib:glass(p, 16, "bg", 0.03)
        lib:tween(p, {Position=UDim2.new(1,-238,0,8)}, 0.4)
        local function close()
            lib:tween(scrim, {BackgroundTransparency=1}, 0.2)
            lib:tween(p, {Position=UDim2.new(1,8,0,8)}, 0.25)
            task.delay(0.26, function() if p.Parent then p:Destroy() scrim:Destroy() end end)
        end
        scrim.Activated:Connect(close)
        lib:text(p, title, 13, "text", {Position=UDim2.fromOffset(14,12), Size=UDim2.new(1,-50,0,18)})
        lib:circle(p, "x", 24, close, {Position=UDim2.new(1,-34,0,9)})
        local q = new("TextBox", {Position=UDim2.fromOffset(10,42), Size=UDim2.new(1,-20,0,32), Text="",
            PlaceholderText="Cari pilihan...", TextSize=11, Font=Enum.Font.GothamMedium,
            ClearTextOnFocus=false, Parent=p})
        lib:glass(q, 12)
        lib:paint(q, "TextColor3", "text")
        local sc = new("ScrollingFrame", {BackgroundTransparency=1, Position=UDim2.fromOffset(10,82),
            Size=UDim2.new(1,-20,1,-110), CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
            ScrollBarThickness=2, Parent=p}, {list(5)})
        lib:text(p, "Ketuk di luar untuk menutup", 9, "sub", {Position=UDim2.new(0,14,1,-22), Size=UDim2.new(1,-28,0,14)})
        local rows = {}
        for n, o in ipairs(options) do
            local b = new("TextButton", {Text="", LayoutOrder=n, Size=UDim2.new(1,-4,0,32), Parent=sc})
            lib:glass(b, 10, chosen(o) and "sel" or "card")
            lib:text(b, tostring(o), 11, "text", {Position=UDim2.fromOffset(12,0), Size=UDim2.new(1,-40,1,0)})
            local ck = lib:image(b, "check", 14, "accent", {Position=UDim2.new(1,-24,.5,-7), Visible=chosen(o)})
            b.Activated:Connect(function()
                local keep = pick(o)
                for _, r in ipairs(rows) do
                    r.check.Visible = chosen(r.value)
                    lib:paint(r.button, "BackgroundColor3", chosen(r.value) and "sel" or "card")
                end
                if not keep then close() end
            end)
            rows[n] = {button=b, check=ck, value=o}
        end
        q:GetPropertyChangedSignal("Text"):Connect(function()
            for _, r in ipairs(rows) do r.button.Visible = tostring(r.value):lower():find(q.Text:lower(),1,true) ~= nil end
        end)
    end

    ------------------------------------------------ PENCARIAN
    function search()
        over:ClearAllChildren()
        local scrim = new("TextButton", {Text="", BackgroundTransparency=1, Size=UDim2.fromScale(1,1), Parent=over})
        local bar = new("Frame", {AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-112,0,8),
            Size=UDim2.fromOffset(30,30), ClipsDescendants=true, Parent=over})
        lib:glass(bar, 15, "bg", 0.05)
        lib:tween(bar, {Size=UDim2.fromOffset(260,30)}, 0.35, Enum.EasingStyle.Back)
        local q = new("TextBox", {BackgroundTransparency=1, Position=UDim2.fromOffset(12,0), Size=UDim2.new(1,-44,1,0),
            Text="", PlaceholderText="Cari tab...", TextSize=11, Font=Enum.Font.GothamMedium,
            TextXAlignment=Enum.TextXAlignment.Left, ClearTextOnFocus=false, Parent=bar})
        lib:paint(q, "TextColor3", "text")
        local res = new("ScrollingFrame", {AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-112,0,44),
            Size=UDim2.fromOffset(260,0), CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
            ScrollBarThickness=2, Parent=over}, {list(3)})
        lib:glass(res, 14, "bg", 0.04)
        lib:tween(res, {Size=UDim2.fromOffset(260,190)}, 0.35)
        local function close() over:ClearAllChildren() end
        scrim.Activated:Connect(close)
        lib:circle(bar, "x", 24, close, {Position=UDim2.new(1,-27,0,3)})
        local rows = {}
        for n, t in ipairs(tabs) do
            local b = new("TextButton", {Text="", LayoutOrder=n, Size=UDim2.new(1,-4,0,34), Parent=res})
            lib:glass(b, 10, "card", 0.35)
            lib:image(b, t.iconName, 15, "accent", {Position=UDim2.fromOffset(12,10)})
            lib:text(b, t.title, 11, "text", {Position=UDim2.fromOffset(38,0), Size=UDim2.new(1,-70,1,0)})
            lib:text(b, "Tab", 9, "sub", {Position=UDim2.new(1,-30,0,0), Size=UDim2.new(0,24,1,0)})
            b.Activated:Connect(function() close() openPage(t) end)
            rows[n] = {b, t.title:lower()}
        end
        q:GetPropertyChangedSignal("Text"):Connect(function()
            for _, r in ipairs(rows) do r[1].Visible = r[2]:find(q.Text:lower(),1,true) ~= nil end
        end)
    end

    back = lib:circle(head, "x", 30, goHome, {Position=UDim2.fromOffset(10,8), Visible=false})
    back:FindFirstChildOfClass("ImageLabel"):Destroy()
    lib:text(back, "←", 18, "text", {Size=UDim2.fromScale(1,1), TextXAlignment=Enum.TextXAlignment.Center})
    menu = lib:circle(head, "list", 30, function()
        local names = {}
        for i, t in ipairs(tabs) do names[i] = t.title end
        drawer("Menu", names, function(n) return current and current.title == n end, function(n)
            for _, t in ipairs(tabs) do if t.title == n then openPage(t) end end
        end)
    end, {Position=UDim2.fromOffset(46,8), Visible=false})

    local float = new("ImageButton", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.new(0,46,.5,0),
        Size=UDim2.fromOffset(52,52), Visible=false, Image=ICON, Parent=lib.gui})
    lib:glass(float, 26, "bg", 0)
    lib:paint(float.UIStroke, "Color", "accent")
    float.UIStroke.Transparency, float.UIStroke.Thickness = 0, 2
    function Window:Toggle()
        open = not open
        if open then
            float.Visible, shell.Visible = false, true
            lib:tween(scale, {Scale=fit(W,H)}, 0.45, Enum.EasingStyle.Back)
        else
            lib:tween(scale, {Scale=0}, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In)
            task.delay(0.3, function() if not open then shell.Visible, float.Visible = false, true end end)
        end
    end
    float.InputBegan:Connect(function(i)
        if not press(i) then return end
        local p = float.Position
        lib:startDrag(i, function(d)
            float.Position = UDim2.new(p.X.Scale, p.X.Offset+d.X, p.Y.Scale, p.Y.Offset+d.Y)
        end, function(d) if d.Magnitude < 8 then Window:Toggle() end end)
    end)
    local function resize(w, h)
        W, H = w, h
        lib:tween(shell, {Size=UDim2.fromOffset(w,h)}, 0.35)
        lib:tween(scale, {Scale=fit(w,h)}, 0.35)
    end
    local normal
    lib:circle(right, "search", 30, function() search() end, {Position=UDim2.fromOffset(0,0)})
    lib:circle(right, "minus", 30, function() Window:Toggle() end, {Position=UDim2.fromOffset(36,0)})
    lib:circle(right, "maximize-2", 30, function()
        maxed = not maxed
        if maxed then
            normal = Vector2.new(W,H)
            local v = viewport()
            resize(math.max(W, v.X-40), math.max(H, v.Y-80))
            shell.Position = UDim2.fromScale(.5,.5)
        else
            resize(normal.X, normal.Y)
        end
    end, {Position=UDim2.fromOffset(72,0)})
    lib:circle(right, "x", 30, function()
        drawer("Tutup UI?", {"Ya, tutup", "Batal"}, function() return false end, function(o)
            if o == "Ya, tutup" then lib:Unload() end
        end)
    end, {Position=UDim2.fromOffset(108,0)})

    local drag = new("Frame", {BackgroundTransparency=1, Position=UDim2.fromOffset(84,0),
        Size=UDim2.new(1,-240,0,42), Active=true, Parent=head})
    drag.InputBegan:Connect(function(i)
        if not press(i) then return end
        local p = shell.Position
        lib:startDrag(i, function(d)
            shell.Position = UDim2.new(p.X.Scale, p.X.Offset+d.X, p.Y.Scale, p.Y.Offset+d.Y)
        end)
    end)
    local grip = new("TextButton", {Text="//", TextSize=14, Font=Enum.Font.GothamBold, BackgroundTransparency=1,
        AnchorPoint=Vector2.new(1,1), Position=UDim2.new(1,-2,1,-2), Size=UDim2.fromOffset(24,24), ZIndex=9, Parent=shell})
    lib:paint(grip, "TextColor3", "accent")
    grip.InputBegan:Connect(function(i)
        if not press(i) then return end
        local w, h, s, p = W, H, scale.Scale, shell.Position
        lib:startDrag(i, function(d)
            W = math.clamp(w + d.X/s, 500, 900)
            H = math.clamp(h + d.Y/s, 300, 560)
            shell.Size = UDim2.fromOffset(W,H)
            shell.Position = UDim2.new(p.X.Scale, p.X.Offset+(W-w)*s/2, p.Y.Scale, p.Y.Offset+(H-h)*s/2)
        end)
    end)
    table.insert(lib.conns, UIS.InputBegan:Connect(function(i)
        if i.KeyCode == (cfg.ToggleKey or Enum.KeyCode.RightControl) then Window:Toggle() end
    end))

    ------------------------------------------------ STATISTIK
    local statLabels, clockStart, frames, last = {}, os.clock(), 0, os.clock()
    table.insert(lib.conns, RS.RenderStepped:Connect(function()
        frames += 1
        local now = os.clock()
        if now - last < 1 then return end
        local ok, ping = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
        local ok2, mem = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
        local t = math.floor(now - clockStart)
        local values = {string.format("%02d:%02d:%02d", t//3600, t//60%60, t%60),
            tostring(math.floor(frames/(now-last))),
            (ok and math.floor(ping) or "-") .. " ms", (ok2 and math.floor(mem) or "-") .. " MB"}
        for _, set in ipairs(statLabels) do
            for n, l in ipairs(set) do l.Text = values[n] end
        end
        frames, last = 0, now
    end))

    function Window:CreateSeparator() end
    function Window:Notify(c) lib:Notify(c) end
    function Window:SetTheme(n) lib:SetTheme(n) end
    function Window:Destroy() lib:Unload() end

    ------------------------------------------------ TAB
    function Window:CreateTab(c)
        local Tab = {index=#tabs+1, title=c.Title or "Tab", iconName=c.Icon or "star"}
        local sub = c.Subtitle or "AstaRaids"
        tabs[Tab.index] = Tab

        local item = new("TextButton", {Text="", AnchorPoint=Vector2.new(0,.5), Parent=wheel})
        lib:glass(item, 24, "bg", 0.7)
        local ring = new("Frame", {Position=UDim2.new(0,6,.5,-16), Size=UDim2.fromOffset(32,32), Parent=item}, {round(16)})
        lib:paint(ring, "BackgroundColor3", "sel")
        Tab.wheel = item
        Tab.wIcon = lib:image(ring, Tab.iconName, 17, "accent", {Position=UDim2.fromOffset(8,8)})
        Tab.wTitle = lib:text(item, Tab.title, 12, "text", {Size=UDim2.new(1,-58,0,17)})
        Tab.wSub = lib:text(item, sub, 9, "sub", {Position=UDim2.fromOffset(52,25), Size=UDim2.new(1,-58,0,12)})
        item.InputBegan:Connect(wheelDrag)
        item.Activated:Connect(function()
            if moved > 8 then return end
            if math.abs(pos - Tab.index) < .5 then openPage(Tab) else pos = Tab.index drawWheel() end
        end)

        local root = layer(1, pageRoot)
        root.Visible = false
        Tab.root = root
        local badge = new("Frame", {Position=UDim2.fromOffset(14,48), Size=UDim2.fromOffset(36,36), Parent=root}, {round(18)})
        lib:paint(badge, "BackgroundColor3", "accent")
        lib:image(badge, Tab.iconName, 20, "bg", {Position=UDim2.fromOffset(8,8)})
        lib:text(root, Tab.title, 17, "text", {Position=UDim2.fromOffset(60,48), Size=UDim2.new(1,-160,0,20)})
        lib:text(root, sub, 9, "sub", {Position=UDim2.fromOffset(60,70), Size=UDim2.new(1,-160,0,12)})
        for n, a in ipairs({{"‹",-1},{"›",1}}) do
            local b = new("TextButton", {Text=a[1], TextSize=18, Font=Enum.Font.GothamBold,
                Position=UDim2.new(1,-74+(n-1)*34,0,52), Size=UDim2.fromOffset(28,28), Parent=root})
            lib:glass(b, 14)
            lib:paint(b, "TextColor3", "text")
            b.Activated:Connect(function() openPage(tabs[(Tab.index-1+a[2]) % #tabs + 1]) end)
        end

        local stats = not c.Wide
        local body = new("ScrollingFrame", {BackgroundTransparency=1, Position=UDim2.fromOffset(12,94),
            Size=UDim2.new(1, stats and -176 or -24, 1, stats and -102 or -124), CanvasSize=UDim2.new(),
            AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollBarThickness=2, Parent=root}, {list(7)})
        if stats then
            local s = new("Frame", {Position=UDim2.new(1,-156,0,94), Size=UDim2.fromOffset(144,180), Parent=root})
            lib:glass(s, 14)
            new("ImageLabel", {Position=UDim2.fromOffset(10,10), Size=UDim2.fromOffset(30,30), Parent=s,
                Image="rbxthumb://type=AvatarHeadShot&id="..LP.UserId.."&w=150&h=150"}, {round(15)})
            lib:text(s, LP.DisplayName, 11, "text", {Position=UDim2.fromOffset(46,11), Size=UDim2.new(1,-52,0,15)})
            lib:text(s, "@"..LP.Name, 9, "sub", {Position=UDim2.fromOffset(46,26), Size=UDim2.new(1,-52,0,12)})
            local set = {}
            for n, name in ipairs({"Waktu","FPS","Ping","RAM"}) do
                local y = 48 + (n-1)*32
                lib:text(s, name, 9, "sub", {Position=UDim2.fromOffset(12,y+8), Size=UDim2.fromOffset(50,14)})
                set[n] = lib:text(s, "-", 10, "text", {Position=UDim2.new(0,56,0,y+8), Size=UDim2.new(1,-68,0,14),
                    TextXAlignment=Enum.TextXAlignment.Right})
            end
            table.insert(statLabels, set)
        else
            local foot = new("Frame", {Position=UDim2.new(0,12,1,-26), Size=UDim2.new(1,-44,0,20), Parent=root})
            lib:glass(foot, 8, "bg", 0.2)
            local set = {}
            for n = 1, 4 do
                set[n] = lib:text(foot, "-", 9, "sub", {Position=UDim2.fromOffset(10+(n-1)*66,0), Size=UDim2.fromOffset(62,20)})
            end
            table.insert(statLabels, set)
        end

        local order = 0
        local function add(o) order += 1 o.LayoutOrder = order return o end
        local function row(title, desc, class)
            local r = add(new(class or "Frame", {Size=UDim2.new(1,-6,0,46), Parent=body}))
            if class then r.Text = "" end
            lib:glass(r, 12)
            lib:text(r, title, 11, "text", {Position=UDim2.fromOffset(12, desc and 7 or 14), Size=UDim2.new(1,-70,0,17)})
            local d = desc and lib:text(r, desc, 9, "sub", {Position=UDim2.fromOffset(12,26), Size=UDim2.new(1,-70,0,13)})
            return r, d
        end

        function Tab:CreateSection(s)
            add(lib:text(body, s.Text, 11, "accent", {Size=UDim2.new(1,0,0,18)}))
        end
        function Tab:CreateParagraph(p)
            local _, d = row(p.Title, p.Description or "")
            return {Set=function(_, t) d.Text = t end}
        end
        function Tab:CreateButton(b)
            local r = row(b.Title or b.Description, nil, "TextButton")
            lib:text(r, "›", 18, "accent", {Position=UDim2.new(1,-24,0,11), Size=UDim2.fromOffset(16,22)})
            r.Activated:Connect(function() run(b.Callback) end)
        end
        function Tab:CreateToggle(t)
            local r = row(t.Title, t.Description, "TextButton")
            local sw = new("Frame", {Position=UDim2.new(1,-48,.5,-9), Size=UDim2.fromOffset(36,18), Parent=r}, {round(9)})
            local knob = new("Frame", {BackgroundColor3=WHITE, Size=UDim2.fromOffset(14,14), Parent=sw}, {round(7)})
            local v = t.Default and true or false
            local function draw()
                lib:paint(sw, "BackgroundColor3", v and "accent" or "sel")
                lib:tween(knob, {Position=UDim2.fromOffset(v and 20 or 2, 2)}, 0.3, Enum.EasingStyle.Back)
            end
            draw()
            local api = {Set=function(_, n) v = n and true or false draw() run(t.Callback, v) end,
                Get=function() return v end}
            r.Activated:Connect(function() api:Set(not v) end)
            return api
        end
        function Tab:CreateSlider(s)
            local min, max = s.Min or 0, s.Max or 100
            local r = row(s.Title, nil)
            r.Size = UDim2.new(1,-6,0,52)
            r:FindFirstChildOfClass("TextLabel").Position = UDim2.fromOffset(12,7)
            local val = lib:text(r, "", 10, "accent", {Position=UDim2.new(1,-62,0,8), Size=UDim2.fromOffset(50,15),
                TextXAlignment=Enum.TextXAlignment.Right})
            local hit = new("TextButton", {Text="", BackgroundTransparency=1, Position=UDim2.fromOffset(12,28),
                Size=UDim2.new(1,-24,0,20), Parent=r})
            local track = new("Frame", {Position=UDim2.new(0,0,.5,-3), Size=UDim2.new(1,0,0,6), Parent=hit}, {round(3)})
            lib:paint(track, "BackgroundColor3", "sel")
            local fill = new("Frame", {Size=UDim2.new(), Parent=track}, {round(3)})
            lib:paint(fill, "BackgroundColor3", "accent")
            local value
            local function set(n, fire)
                n = math.clamp(math.floor(n+.5), min, max)
                if n == value then return end
                value, val.Text = n, tostring(n)
                lib:tween(fill, {Size=UDim2.fromScale((n-min)/math.max(max-min,1),1)}, 0.15)
                if fire then run(s.Callback, n) end
            end
            hit.InputBegan:Connect(function(i)
                if not press(i) then return end
                local function at(p)
                    set(min + (max-min)*math.clamp((p.X-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1), true)
                end
                body.ScrollingEnabled = false
                at(i.Position)
                lib:startDrag(i, function(_, p) at(p) end, function() body.ScrollingEnabled = true end)
            end)
            set(s.Default or min)
            return {Set=function(_, n) set(n, true) end}
        end
        function Tab:CreateDropdown(d)
            local picked = {}
            if d.Default then picked[d.Default] = true end
            local r, label = row(d.Title, tostring(d.Default or "Pilih..."), "TextButton")
            lib:paint(label, "TextColor3", "accent")
            lib:text(r, "›", 18, "text", {Position=UDim2.new(1,-24,0,11), Size=UDim2.fromOffset(16,22)})
            r.Activated:Connect(function()
                drawer(d.Title, d.Options, function(o) return picked[o] == true end, function(o)
                    if d.Multi then picked[o] = not picked[o] or nil else picked = {[o]=true} end
                    local out = {}
                    for _, v in ipairs(d.Options) do if picked[v] then table.insert(out, v) end end
                    label.Text = #out > 0 and table.concat(out, ", ") or "Pilih..."
                    run(d.Callback, d.Multi and out or o)
                    return d.Multi
                end)
            end)
        end
        -- kartu event, 2 kolom
        local grid
        function Tab:CreateCard(k)
            if not grid then
                grid = add(new("Frame", {BackgroundTransparency=1, Size=UDim2.new(1,-6,0,0),
                    AutomaticSize=Enum.AutomaticSize.Y, Parent=body},
                    {new("UIGridLayout", {CellSize=UDim2.new(.5,-4,0,78), CellPadding=UDim2.fromOffset(8,8)})}))
            end
            local color = k.Color or lib.pal.accent
            local b = new("TextButton", {Text="", Parent=grid})
            lib:glass(b, 12)
            b.UIStroke.Color, b.UIStroke.Transparency = color, 0.55
            lib:text(b, "☆ "..(k.Tag or "EVENT"), 8, "text", {Position=UDim2.fromOffset(10,8), Size=UDim2.new(1,-80,0,12)}).TextColor3 = color
            lib:text(b, k.Title, 11, "text", {Position=UDim2.fromOffset(10,27), Size=UDim2.new(1,-80,0,16)})
            lib:text(b, k.Description or "", 9, "sub", {Position=UDim2.fromOffset(10,50), Size=UDim2.new(1,-80,0,14)})
            local tile = new("Frame", {BackgroundColor3=color, Position=UDim2.new(1,-66,.5,-29),
                Size=UDim2.fromOffset(58,58), Parent=b}, {round(12),
                new("UIGradient", {Rotation=60, Color=ColorSequence.new(WHITE, hex("#8A8A9A"))})})
            lib:image(tile, k.Icon or "star", 32, nil, {Position=UDim2.fromOffset(13,13)})
            b.Activated:Connect(function() run(k.Callback) end)
        end
        function Tab:CreateItemGrid(g)
            for _, it in ipairs(g.Items) do
                Tab:CreateCard({Tag="ITEM", Title=it.Name, Icon=it.Icon,
                    Callback=function() run(g.Callback, it.Name) end})
            end
        end
        function Tab:CreateBanner(b)
            b = b or {}
            local img = add(new("ImageButton", {Size=UDim2.new(1,-6,0,b.Height or 100), ScaleType=Enum.ScaleType.Crop,
                Image=b.Image and icon(b.Image) or AD, Parent=body}, {round(12)}))
            img.Activated:Connect(function() run(b.Callback) end)
        end
        function Tab:CreateConsole()
            local f = add(new("ScrollingFrame", {BackgroundColor3=hex("#08080E"), BackgroundTransparency=0.15,
                Size=UDim2.new(1,-6,0,150), CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
                ScrollBarThickness=2, Parent=body}, {round(12), list(2)}))
            local n = 0
            return {Log=function(_, m)
                n += 1
                lib:text(f, "  "..os.date("%H:%M:%S").."  "..tostring(m), 11, "text", {LayoutOrder=n, Font=Enum.Font.Code})
            end}
        end
        drawWheel(0)
        return Tab
    end

    ------------------------------------------------ SETTINGS OTOMATIS
    if cfg.ConfigPanel == nil or cfg.ConfigPanel.Enabled then
        task.defer(function()
            local T = Window:CreateTab({Title="Settings", Subtitle="Tampilan & gerakan", Icon="sliders-horizontal", Wide=true})
            T:CreateDropdown({Title="Warna tema", Options=ORDER, Default=lib.theme, Callback=function(n) lib:SetTheme(n) end})
            T:CreateDropdown({Title="Warna aksen", Options={"#A8D8FF","#FF92B8","#BF97FF","#77BEFF","#5FE3C0","#FFAF7D"},
                Callback=function(v) lib:SetColors(lib.pal.bg, hex(v)) end})
            T:CreateToggle({Title="Efek transisi", Description="Bidang warna menyapu layar", Default=true,
                Callback=function(v) lib.wipeOn = v end})
            T:CreateToggle({Title="Notifikasi", Default=true, Callback=function(v) lib.notifs = v end})
            T:CreateDropdown({Title="Posisi notifikasi", Default=lib.corner,
                Options={"Kanan atas","Kanan bawah","Kiri atas","Kiri bawah"},
                Callback=function(v) lib:SetNotifyPosition(v) lib:Notify({Title="Posisi diubah"}) end})
            T:CreateToggle({Title="Gambar latar", Default=true, Callback=function(v) art.Visible = v end})
            T:CreateButton({Title="Reset posisi tombol OPEN", Callback=function() float.Position = UDim2.new(0,46,.5,0) end})
        end)
    end

    lib:tween(scale, {Scale=fit(W,H)}, 0.55, Enum.EasingStyle.Back)
    return Window
end

return Library
