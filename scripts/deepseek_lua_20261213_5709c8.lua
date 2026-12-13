--[[
    UniversalUI — WindUI-style API with the warm black/bronze two-column skin.
    Executor-ready. Example:

        local UI = loadstring(game:HttpGet("URL"))()
        local Win = UI:CreateWindow{
            Title = "Universal", Author = "you", Theme = "Dark",
            Pages = {
                { Name="Home",     Icon="Home" },
                { Name="Player",   Icon="Player" },
                { Name="Visual",   Icon="Visual" },
                { Name="Settings", Icon="Settings" },
                { Name="Layout",   Icon="Layout" },
                { Name="API",      Icon="Info" },
                { Name="3D",       Icon="Cube" },
            },
        }
        local T = Win:Tab("Home")
        local L = T:Section{ Name="Main Features", Side=1 }
        local R = T:Section{ Name="Custom Settings", Side=2 }
        L:Toggle{ Name="Aimbot", Default=true, Callback=function(v) end }
        R:Slider{ Name="WalkSpeed", Min=0, Max=40, Default=16, Callback=function(v) end }
        L:Button{ Name="Reset", Callback=function() end }
        R:Dropdown{ Name="Mode", Values={"A","B"}, Callback=function(v) end }
        Win:Notify{ Title="Hi", Content="Hello" }
        Win:Dialog{ Title="Sure?", Content="Confirm", Buttons={{Title="OK"},{Title="No"}} }
]]

local UI = {}
UI.__index = UI

--------------------------------------------------------------------------------
-- services / env
--------------------------------------------------------------------------------
local Players      = game:GetService("Players")
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService   = game:GetService("RunService")
local CoreGui      = game:GetService("CoreGui")

local function getHiddenParent()
    if typeof(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and hui then return hui end
    end
    if typeof(get_hidden_gui) == "function" then
        local ok, hg = pcall(get_hidden_gui)
        if ok and hg then return hg end
    end
    local ok, cg = pcall(function() return CoreGui end)
    if ok and cg then return cg end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function protect(gui)
    if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
    if protect_gui then pcall(protect_gui, gui) end
end

--------------------------------------------------------------------------------
-- primitives
--------------------------------------------------------------------------------
local new, off, rgb = Instance.new, UDim2.fromOffset, Color3.fromRGB
local V2, clamp = Vector2.new, math.clamp
local function gray(v) return rgb(v,v,v) end
local WHITE = gray(255)

local FONT_PATH = "rbxasset://fonts/families/Roboto.json"
local FONT_BOLD    = Font.new(FONT_PATH, Enum.FontWeight.Bold,    Enum.FontStyle.Normal)
local FONT_REGULAR = Font.new(FONT_PATH, Enum.FontWeight.Regular, Enum.FontStyle.Normal)

local function box(parent, name, x,y,w,h, color, radius, class)
    local o = new(class or "Frame")
    o.Name = name
    o.Position, o.Size = off(x,y), off(w,h)
    o.BorderSizePixel = 0
    o.BackgroundColor3 = color or WHITE
    o.BackgroundTransparency = if color then 0 else 1
    if class == "TextButton" then
        o.Text = ""; o.AutoButtonColor = false
    end
    if radius then
        local r = new("UICorner")
        r.CornerRadius = if radius == true then UDim.new(.5,0) else UDim.new(0,radius)
        r.Parent = o
    end
    o.Parent = parent
    return o
end

local function label(parent, name, text, size, color, bold, center)
    local l = box(parent, name, 0,0,0,0, nil, nil, "TextLabel")
    l.Text = text or ""
    l.TextSize = size or 14
    l.FontFace = bold and FONT_BOLD or FONT_REGULAR
    l.TextColor3 = color or WHITE
    l.TextXAlignment = center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
    l.TextYAlignment = Enum.TextYAlignment.Center
    l.TextTruncate = Enum.TextTruncate.AtEnd
    return l
end

local function ramp(o, rot, values)
    local stops = {}
    for i,v in ipairs(values) do
        local c = type(v)=="number" and gray(v) or v
        stops[i] = ColorSequenceKeypoint.new((i-1)/(#values-1), c)
    end
    local g = new("UIGradient")
    g.Color = ColorSequence.new(stops); g.Rotation = rot; g.Parent = o
    return g
end

local function stroke(parent, color, thickness)
    local s = new("UIStroke")
    s.Color = color or gray(0); s.Thickness = thickness or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local function tween(o, goal, t)
    local tw = TweenService:Create(o, TweenInfo.new(t or .18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal)
    tw:Play(); return tw
end

--------------------------------------------------------------------------------
-- icons (lucide ids from the original)
--------------------------------------------------------------------------------
local ICONS = {
    Target="rbxassetid://134242818164054", Run="rbxassetid://139192589041315",
    Cube="rbxassetid://101768155599700",   Info="rbxassetid://124560466474914",
    Sliders="rbxassetid://85538382643347", Jump="rbxassetid://84505444262658",
    Wings="rbxassetid://114551690399915",  Up="rbxassetid://108818207813537",
    Home="rbxassetid://98755624629571",    Player="rbxassetid://136485052187963",
    Visual="rbxassetid://100033680381365", Layout="rbxassetid://79858853850600",
    Settings="rbxassetid://80758916183665",Reset="rbxassetid://110116685948665",
}
local function resolveIcon(id)
    if not id then return ICONS.Info end
    if ICONS[id] then return ICONS[id] end
    if type(id)=="string" and id:match("^rbxassetid://") then return id end
    return ICONS.Info
end
local function glyph(parent, id, cx, cy, selected, theme)
    local f = box(parent,"Glyph",cx-35,cy-35,70,70)
    local img = new("ImageLabel")
    img.Name="Lucide"; img.BackgroundTransparency=1; img.BorderSizePixel=0
    img.Size=off(40,40); img.Position=off(15,15)
    img.Image = resolveIcon(id)
    img.ImageColor3 = selected and theme.Text or theme.Icon or theme.SubText
    img.ScaleType = Enum.ScaleType.Fit
    img.Parent = f
    return f, img
end

--------------------------------------------------------------------------------
-- theme palettes (from the original)
--------------------------------------------------------------------------------
local function hex(s)
    s = s:gsub("#","")
    return rgb(tonumber(s:sub(1,2),16), tonumber(s:sub(3,4),16), tonumber(s:sub(5,6),16))
end
local function P(bg,surf,card,outline,text,sub,accent,soft,button,icon,input,success)
    return { Background=hex(bg), Surface=hex(surf), Card=hex(card), Outline=hex(outline),
        Text=hex(text), SubText=hex(sub), Accent=hex(accent), AccentSoft=hex(soft),
        Button=hex(button), Icon=hex(icon), Input=hex(input), Success=hex(success),
        GradientTop=hex(card), GradientBottom=hex(bg) }
end
local PALETTES = {
    Dark     = P("080706","12100C","211A10","49381E","FFF6E5","C9B990","D99A2B","493316","30230F","F5D58E","100D08","62C879"),
    Studio   = P("070605","100D08","20180D","5A421F","FFF5DF","CEB98C","E2A52D","533A16","33240E","FFE1A3","100C06","72CB79"),
    Light    = P("F3F5F8","FFFFFF","F9FAFC","DCE2EB","202938","69778A","546FD0","E4EAF9","EDF1F7","58677D","F5F7FA","3D9B72"),
    Rose     = P("140D12","1C121A","271923","49313F","FFF5F8","C9AEBB","D78BA8","422D3A","35212D","F0C7D5","180F15","77B890"),
    Plant    = P("09110D","111B15","19271E","33483A","F1FAF3","A6B9AA","83BD91","273C2D","203329","BDE2C4","0D1711","83BD91"),
    Indigo   = P("0C0B17","151426","1E1D32","393750","F5F2FF","B2AEC9","A49AF0","37334F","292740","D0CAFF","11101D","69B999"),
    Sky      = P("091219","121F29","192B37","354F5E","F1F8FC","A8BFCE","71B7D5","294555","203744","C1E5F3","0D1921","68B995"),
    Violet   = P("110D18","1B1424","281D33","473553","FAF4FF","C3B1D0","BB91D6","45344F","34263E","E4C8EE","15101D","70BA99"),
    Amber    = P("120F0A","1D180F","292215","4C3E29","FFF8EA","CBBE9D","D6A956","443722","382D1C","F2D69D","171208","75B68F"),
    Midnight = P("080F1A","101A29","17253A","2E4059","F1F5FF","A4B3C8","79A7E8","233954","1B2B42","C5D9F5","0C1522","55B990"),
    Graphite = P("101215","181C21","20262D","3A424B","F4F5F6","A9B0B8","B5C0CC","353C44","292F36","D3DAE2","14181D","68B996"),
    Ocean    = P("071216","0D1B20","14262C","2B454B","EEF8F6","A3BCB7","78B5A9","24403E","1A3235","BFE5DA","0B171A","78B5A9"),
    Mocha    = P("140F0C","1E1713","2A211B","4B3D34","F8F2EB","C8B7A6","C49B76","44362C","382B23","E5D2BC","18120F","72B58D"),
    Emerald  = P("09120F","111D18","192921","354B3E","F0F8F2","A8BDAF","83C59B","294234","20362A","C4E6CE","0D1812","83C59B"),
    Pearl    = P("F1F1ED","FBFBF8","FFFFFF","DADBD4","242721","70766B","6D8067","E3E8DE","E9ECE4","52604C","F5F5F0","548B69"),
    Aurora   = P("090E18","101A2A","18263A","30445E","F3F7FF","A7B8D0","70E1CF","263D50","20354A","D7E9FF","0D1623","4BA98B"),
    Prism    = P("100B15","1A1422","251A30","4A3553","FFF6FF","CFB8D3","F18BC5","5C3262","402447","F3D9FB","17101C","77D7A4"),
}

--------------------------------------------------------------------------------
-- public: CreateWindow
--------------------------------------------------------------------------------
function UI:CreateWindow(cfg)
    cfg = cfg or {}
    local parent = getHiddenParent()
    local screen = new("ScreenGui")
    screen.Name = "UniversalUI_"..tostring(math.random(1e6))
    screen.ResetOnSpawn = false
    screen.IgnoreGuiInset = true
    screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screen.DisplayOrder = 999
    protect(screen)
    screen.Parent = parent

    local bounds = box(screen,"Bounds",0,0,0,0); bounds.Size = UDim2.fromScale(1,1)
    local window = box(bounds,"Window",0,0,1257,673, gray(7))
    window.Position = UDim2.fromScale(.5,.5); window.AnchorPoint = V2(.5,.5)
    window.Active = true; window.ClipsDescendants = true

    local scaler = new("UIScale"); scaler.Name="Fit"; scaler.Scale=.75; scaler.Parent=window
    ramp(box(window,"Rim",2,2,0,0,WHITE).Size and box(window,"Rim2",0,0,0,0) or window,0,{})
    -- (rim/face are cosmetic; simplified)

    -- header
    local header = box(window,"Header",6,5,1245,83)
    local logo   = box(header,"Brand",46,10,64,64,WHITE,12)
    ramp(logo,90,{WHITE,gray(253),rgb(213,219,227),rgb(170,181,195)})
    box(header,"Divider",161,13,2,55,gray(83))
    local titleL = label(header,"Title",cfg.Title or "Universal",36,gray(250),false)
    titleL.Position = off(198,5); titleL.Size = off(805,44)
    local verL = label(header,"Version","v"..(cfg.Version or "2.0"),21,gray(177),true)
    verL.Position = off(199,47); verL.Size = off(805,26)

    local drag = box(header,"Drag",0,0,1070,81,nil,nil,"TextButton"); drag.Selectable=false; drag.ZIndex=3

    local function sysBtn(id,x,kind)
        local b = box(header,id,x,10,64,61,nil,nil,"TextButton")
        ramp(b,90,{208,153,65})
        ramp(box(b,"Inset",3,3,58,55,WHITE),90,{37,39})
        if kind=="min" then
            local r = box(b,"Shape",20,31,25,7,WHITE,true); ramp(r,90,{220,224})
        elseif kind=="close" then
            for _,s in ipairs({{22,19,44,42},{44,19,22,42}}) do
                local dx,dy = s[3]-s[1], s[4]-s[2]
                local len = math.sqrt(dx*dx+dy*dy)
                local o = box(b,"Shape",math.round((s[1]+s[3])/2),math.round((s[2]+s[4])/2),
                    math.round(len)+8, 8, WHITE, true)
                o.AnchorPoint = V2(.5,.5)
                o.Rotation = math.deg(math.atan2(dy,dx))
                ramp(o,0,{241,165})
            end
        end
        return b
    end
    local minBtn, closeBtn = sysBtn("Minimize",1085,"min"), sysBtn("Close",1171,"close")

    -- body
    local body = box(window,"Body",6,86,1245,480)
    box(body,"TopLine",0,0,1245,1,gray(45))
    box(body,"MidLine",621,3,1,474,gray(42))
    box(body,"BottomLine",0,479,1245,1,gray(40))

    -- tabs bar
    local tabs = box(window,"Tabs",6,566,1245,102)
    local prevBtn = box(tabs,"Previous",1,18,49,66,nil,nil,"TextButton")
    local nextBtn = box(tabs,"Next",1149,18,49,66,nil,nil,"TextButton")
    for _,pair in ipairs({{prevBtn,-1},{nextBtn,1}}) do
        local b,dir = pair[1], pair[2]
        for _,s in ipairs({{24-5*dir,25,24+6*dir,33},{24-5*dir,41,24+6*dir,33}}) do
            local dx,dy = s[3]-s[1], s[4]-s[2]
            local len = math.sqrt(dx*dx+dy*dy)
            local o = box(b,"Shape",math.round((s[1]+s[3])/2),math.round((s[2]+s[4])/2),
                math.round(len)+4,4, gray(dir<0 and 79 or 218), true)
            o.AnchorPoint = V2(.5,.5)
            o.Rotation = math.deg(math.atan2(dy,dx))
        end
    end

    local strip = box(tabs,"Strip",52,0,1096,102)
    strip.ClipsDescendants = true; strip.Active = true
    local rail = box(strip,"Sheet",0,0,1096,102)

    -- resize
    local resize = box(window,"Resize",1197,613,60,60,nil,nil,"TextButton")
    resize.ZIndex = 7
    for i=0,2 do
        local a = 12+i*12
        local dx,dy = 49-a, 49-a
        local len = math.sqrt(dx*dx+dy*dy)
        local o = box(resize,"Shape",math.round((a+49)/2),math.round((a+49)/2),
            math.round(len)+4,4, gray(226-i*30), true)
        o.AnchorPoint = V2(.5,.5)
        o.Rotation = math.deg(math.atan2(dy,dx))
    end

    -- recovery
    local rescue = box(bounds,"Recover",0,0,188,44,nil,nil,"TextButton")
    rescue.AnchorPoint = V2(.5,1); rescue.Position = UDim2.new(.5,0,1,-24)
    rescue.ZIndex = 20; rescue.Visible = false
    ramp(box(rescue,"BG",0,0,188,44,WHITE,true),70,{237,126,80})
    ramp(box(rescue,"Inset",2,2,184,40,WHITE,true),85,{38,16})
    label(rescue,"Caption","↺  Restore UI",18,WHITE,false,true).Size = UDim2.new(1,0,1,0)

    local reopen = box(bounds,"Reopen",0,0,160,52,nil,nil,"TextButton")
    reopen.AnchorPoint = V2(.5,.5); reopen.Position = UDim2.fromScale(.5,.5)
    reopen.Visible = false
    ramp(box(reopen,"BG",0,0,160,52,WHITE,true),90,{237,126,80})
    ramp(box(reopen,"Inset",2,2,156,48,WHITE,true),90,{38,16})
    label(reopen,"Caption",cfg.Title or "Universal",23,WHITE,false,true).Size = UDim2.new(1,0,1,0)

    -- theme menu
    local themeMenu = box(window,"ThemeOptions",304,142,292,456,gray(33),12)
    themeMenu.ZIndex = 20; themeMenu.Visible = false; themeMenu.Active = true
    ramp(themeMenu,84,{42,29,20})
    ramp(box(themeMenu,"Inset",2,2,288,452,gray(20),10),80,{31,25,20})

    local W = setmetatable({
        Screen = screen, Bounds = bounds, Window = window, Header = header,
        Body = body, Tabs = tabs, Strip = strip, Rail = rail,
        Resize = resize, Reopen = reopen, Rescue = rescue,
        ThemeMenu = themeMenu, Drag = drag,
        Scale = scaler, TitleL = titleL, VerL = verL,
        MinBtn = minBtn, CloseBtn = closeBtn, Prev = prevBtn, Next = nextBtn,
        Theme = PALETTES[cfg.Theme or "Dark"] or PALETTES.Dark,
        ThemeName = cfg.Theme or "Dark",
        Tabs_ = {}, Pages = {}, Current = nil,
        Width = 1257, Height = 673, Base = .75, Factor = .75,
        Left = V2(0,0), Target = V2(0,0), Zoom = .75,
        Compact = false, Expanded = false, Movable = true, Animations = true,
        ScrollSpeed = 1, Connections = {},
    }, WindowMethods)

    W:_wireShell(cfg)
    W:_buildTabRails(cfg.Pages or {})
    W:_applyTheme(cfg.Theme or "Dark")
    W:_fitViewport()
    return W
end

--------------------------------------------------------------------------------
-- WINDOW METHODS
--------------------------------------------------------------------------------
WindowMethods = WindowMethods or {}

function WindowMethods:_watch(sig, fn)
    table.insert(self.Connections, sig:Connect(fn))
end

function WindowMethods:_applyTheme(name)
    local t = PALETTES[name] or PALETTES.Dark
    self.Theme, self.ThemeName = t, name
    for _,d in ipairs(self.Screen:GetDescendants()) do
        local n = d.Name
        if d:IsA("GuiObject") and d.BackgroundTransparency < 1 then
            if n=="Window" then d.BackgroundColor3 = gray(7)
            elseif n=="Header" then d.BackgroundColor3 = t.Card
            elseif n=="Body" then d.BackgroundColor3 = t.Background
            elseif n=="Tabs" then d.BackgroundColor3 = t.Background
            elseif n=="Surface" then d.BackgroundColor3 = t.Surface
            elseif n=="Inset" then d.BackgroundColor3 = t.Surface
            elseif n=="Rail" then d.BackgroundColor3 = t.Button
            elseif n=="Light" or n=="Fill" or n=="Handle" then d.BackgroundColor3 = t.Accent
            elseif n=="Selected" then d.BackgroundColor3 = t.AccentSoft
            elseif n=="Normal" then d.BackgroundColor3 = t.Button
            elseif n=="Readout" or d:IsA("TextBox") then d.BackgroundColor3 = t.Input
            elseif n=="Indicator" then d.BackgroundColor3 = t.Success
            end
        end
        if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
            local c = d.TextColor3
            if (c.R+c.G+c.B)/3 > .7 then d.TextColor3 = t.Text else d.TextColor3 = t.SubText end
        end
        if d:IsA("ImageLabel") and d.Name=="Lucide" then d.ImageColor3 = t.Icon end
    end
end

function WindowMethods:SetTheme(name)
    self:_applyTheme(name)
end

function WindowMethods:_buildTabRails(pages)
    local rail = self.Rail
    local pad, tabW = 218, 206
    for i,p in ipairs(pages) do
        local name = p.Name
        local icon = p.Icon
        local x = 8 + pad*(i-1)
        local b = box(rail, name, x, 18, tabW, 66, nil, nil, "TextButton")
        b.LayoutOrder = i
        ramp(box(b,"TileBG",0,0,tabW,66,WHITE,true),90,{39,43,53,32,35,44})
        local tile = box(b,"Inner",3,3,tabW-6,60,WHITE,true)
        ramp(tile,90,{40,29,21})
        glyph(b, icon, 80, 33, false, self.Theme)
        local cap = label(b,"Caption",124,13,tabW-124-8,40,name,21,gray(208))
        self.Tabs_[name] = { Button=b, Tile=tile, Icon=b:FindFirstChild("Glyph"), Caption=cap, Page=nil, Scrolls={} }
    end
    rail.Size = off(math.max(1096, 8+pad*(#pages-1)+tabW+8), 102)

    self:_watch(self.Prev.Activated, function() self:_scrollRail(-self.Strip.AbsoluteSize.X*.78) end)
    self:_watch(self.Next.Activated, function() self:_scrollRail( self.Strip.AbsoluteSize.X*.78) end)
end

function WindowMethods:_scrollRail(dx)
    local sheet = self.Rail
    local limit = math.max(0, sheet.AbsoluteSize.X - self.Strip.AbsoluteSize.X)
    local cur = -sheet.Position.X.Offset
    local goal = clamp(cur+dx, 0, limit)
    tween(sheet, {Position = off(-goal,0)}, .24)
end

--------------------------------------------------------------------------------
-- TAB: create or fetch page
--------------------------------------------------------------------------------
function WindowMethods:Tab(name)
    local data = self.Tabs_[name]
    if not data then
        -- if caller passes explicit tab name not in cfg.Pages, create lazily
        local i = #self.Tabs_ + 1
        local b = box(self.Rail, name, 8+218*(i-1), 18, 206, 66, nil, nil, "TextButton")
        ramp(box(b,"TileBG",0,0,206,66,WHITE,true),90,{39,43,53,32,35,44})
        local tile = box(b,"Inner",3,3,200,60,WHITE,true)
        ramp(tile,90,{40,29,21})
        glyph(b,"Info",80,33,false,self.Theme)
        label(b,"Caption",124,13,74,40,name,21,gray(208))
        data = { Button=b, Tile=tile, Caption=b.Caption, Page=nil, Scrolls={} }
        self.Tabs_[name] = data
    end
    if data.Page then return data.Page end

    local pg = box(self.Body, "Page_"..name, 0,3,1245,474)
    pg.Visible = false

    -- section header cells (left/right)
    local function headerCell(side, title)
        local cell = box(pg, side==1 and "LeftTitle" or "RightTitle", side==1 and 12 or 633, 11, 598, 69, self.Theme.Card, 12)
        box(cell,"Inset",1,1,596,67,self.Theme.Surface,11)
        label(cell,"Eyebrow",23,7,525,17,string.format("SECTION  %02d",side),13,gray(137),true).Name="Eyebrow"
        local cap = label(cell,"Caption",23,25,535,35,title or " ",25)
        box(cell,"Rule",23,59,34,2,gray(100),true)
        return cap
    end
    headerCell(1, name)
    headerCell(2, "Options")

    -- two scroll views
    local function makeScroll(side)
        local x = side==1 and 0 or 621
        local view = box(pg, side==1 and "LeftList" or "RightList", x, 84, 620, 390)
        view.ClipsDescendants = true; view.Active = true
        local sheet = box(view,"Sheet",0,0,620,390)
        local scrub = box(view,"Scrub",609,6,11,375,nil,nil,"TextButton"); scrub.Selectable=false
        local track = box(scrub,"Line",4,0,3,375,gray(48),true)
        local marker = box(track,"Marker",0,0,3,3,gray(139),true); marker.Size = UDim2.fromScale(1,1)
        return { View=view, Sheet=sheet, Track=track, Marker=marker, At=0, Goal=0, Limit=0, Length=390, Fraction=1 }
    end
    data.Scrolls = { makeScroll(1), makeScroll(2) }
    data.Page = {
        Frame = pg,
        Name = name,
        Sections = {},   -- list of sections
        LeftSections = {}, RightSections = {},
        Window = self,
    }
    data.Button.Activated:Connect(function() self:SelectTab(name) end)
    if not self.Current then self:SelectTab(name) end
    return data.Page
end

function WindowMethods:SelectTab(name)
    for n,d in pairs(self.Tabs_) do
        if d.Page then d.Page.Frame.Visible = (n==name) end
        local sel = d.Button:FindFirstChild("Selected")
        local nor = d.Button:FindFirstChild("Normal")
        if sel then sel.Visible = (n==name) end
        if nor then nor.Visible = (n~=name) end
        d.Button.BackgroundColor3 = (n==name) and self.Theme.AccentSoft or self.Theme.Surface
    end
    self.Current = name
end

function WindowMethods:Notify(opts)
    opts = opts or {}
    local parent = self.Bounds
    local stack = parent:FindFirstChild("NotifStack")
    if not stack then
        stack = box(parent,"NotifStack",0,20,320,0,nil,0)
        stack.Position = UDim2.new(1,-340,0,20); stack.Size = off(320,0)
        local ll = new("UIListLayout"); ll.Padding = UDim.new(0,8)
        ll.SortOrder = Enum.SortOrder.LayoutOrder; ll.HorizontalAlignment = Enum.HorizontalAlignment.Right
        ll.Parent = stack
        stack.AutomaticSize = Enum.AutomaticSize.Y
    end
    local t = self.Theme
    local card = box(stack,"Notif",0,0,300,76,t.Surface,10); card.LayoutOrder = tick()
    stroke(card, t.Outline, 1)
    label(card,"Title", opts.Title or "Notice",16,t.Text,true).Size = UDim2.new(1,-24,0,24)
    card.Title.Position = off(12,8)
    local msg = label(card,"Msg", opts.Content or "",13,t.SubText); msg.Size = UDim2.new(1,-24,0,36); msg.Position = off(12,32); msg.TextWrapped = true
    task.delay(opts.Duration or 4, function()
        if not card.Parent then return end
        tween(card,{BackgroundTransparency=1},.25)
        for _,c in ipairs(card:GetDescendants()) do if c:IsA("TextLabel") then tween(c,{TextTransparency=1},.25) end end
        task.delay(.3, function() card:Destroy() end)
    end)
end

function WindowMethods:Dialog(opts)
    opts = opts or {}
    local layer = self.Bounds:FindFirstChild("DialogLayer")
    if not layer then
        layer = box(self.Bounds,"DialogLayer",0,0,0,0, gray(0)); layer.Size = UDim2.fromScale(1,1)
        layer.BackgroundTransparency = .5; layer.Visible = false; layer.ZIndex = 500; layer.Active = true
    end
    layer:ClearAllChildren(); layer.Visible = true
    local t = self.Theme
    local card = box(layer,"DialogCard",0,0,420,190,t.Surface,14)
    card.AnchorPoint = V2(.5,.5); card.Position = UDim2.fromScale(.5,.5); card.ZIndex = 501
    stroke(card, t.Outline, 1)
    label(card,"Title",opts.Title or "Confirm",20,t.Text,true).Size = UDim2.new(1,-40,0,30)
    card.Title.Position = off(20,16)
    local msg = label(card,"Msg",opts.Content or "",14,t.SubText)
    msg.Size = UDim2.new(1,-40,0,70); msg.Position = off(20,52); msg.TextWrapped = true
    local bx = 20
    for i,b in ipairs(opts.Buttons or {{Title="OK"},{Title="Cancel"}}) do
        local btn = box(card,"Btn"..i,bx,140,120,36,t.Accent,8,"TextButton"); btn.ZIndex=502
        label(btn,"Txt",b.Title or "OK",14,t.Text,true,true).Size = UDim2.fromScale(1,1)
        btn.Activated:Connect(function()
            layer.Visible = false
            if b.Callback then task.spawn(b.Callback) end
        end)
        bx += 130
    end
    return card
end

function WindowMethods:Toggle(v)
    if v == nil then v = not self.Window.Visible end
    self.Window.Visible = v
    self.Reopen.Visible = not v
end

function WindowMethods:Destroy()
    for _,c in ipairs(self.Connections) do pcall(function() c:Disconnect() end) end
    self.Connections = {}
    if self.Screen then self.Screen:Destroy() end
end

--------------------------------------------------------------------------------
-- shell wiring: drag/resize/minimize/close/scroll
--------------------------------------------------------------------------------
function WindowMethods:_wireShell(cfg)
    local self_ = self
    local screen = self.Screen
    local bounds = self.Bounds
    local window = self.Window
    local header = self.Header
    local W, H = self.Width, self.Height
    local base = self.Base

    self.Movable = cfg.Movable ~= false
    self.Animations = cfg.Animations ~= false

    -- drag
    local dragging = false
    local dragStart, startPos
    self:_watch(self.Drag.InputBegan, function(io)
        if not self_.Movable then return end
        if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = V2(io.Position.X, io.Position.Y)
            startPos = window.Position
        end
    end)
    self:_watch(UIS.InputChanged, function(io)
        if not dragging then return end
        if io.UserInputType == Enum.UserInputType.MouseMovement or io.UserInputType == Enum.UserInputType.Touch then
            local delta = V2(io.Position.X,io.Position.Y) - dragStart
            window.Position = UDim2.fromOffset(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y)
        end
    end)
    self:_watch(UIS.InputEnded, function(io)
        if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    -- resize (bottom-right diagonal)
    local resizing = false
    local rs0, rw0, rh0
    self:_watch(self.Resize.InputBegan, function(io)
        if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
            resizing = true; rs0 = V2(io.Position.X,io.Position.Y)
            rw0, rh0 = window.Size.X.Offset, window.Size.Y.Offset
        end
    end)
    self:_watch(UIS.InputChanged, function(io)
        if not resizing then return end
        if io.UserInputType == Enum.UserInputType.MouseMovement or io.UserInputType == Enum.UserInputType.Touch then
            local d = V2(io.Position.X,io.Position.Y) - rs0
            local nw = math.max(720, rw0 + d.X)
            local nh = math.max(360, rh0 + d.Y)
            window.Size = off(nw, nh)
            self_.Body.Size = off(nw-12, nh-193)
            self_.Tabs.Position = off(6, 86 + nh - 193)
            self_.Resize.Position = off(nw-60, nh-60)
        end
    end)
    self:_watch(UIS.InputEnded, function(io)
        if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
            resizing = false
        end
    end)

    -- minimize / close
    self:_watch(self.MinBtn.Activated, function() self_:SetCompact(not self_.Compact) end)
    self:_watch(self.CloseBtn.Activated, function() self_:Toggle(false) end)
    self:_watch(self.Reopen.Activated, function() self_:Toggle(true) end)
    self:_watch(self.Rescue.Activated, function()
        self_:SetCompact(false)
        self_:Toggle(true)
        self_:_fitViewport()
    end)

    -- mouse wheel scroll per column
    self:_watch(UIS.InputChanged, function(io)
        if io.UserInputType ~= Enum.UserInputType.MouseWheel then return end
        if self_.Compact then return end
        local p = UIS:GetMouseLocation()
        local list = self_:_listAtPoint(p)
        if not list then return end
        self_:_scrollList(list, -io.Position.Z * 97 * self_.ScrollSpeed)
    end)

    -- right ctrl toggle
    self:_watch(UIS.InputBegan, function(io)
        if io.KeyCode == Enum.KeyCode.RightControl and not UIS:GetFocusedTextBox() then
            self_:Toggle()
        end
    end)

    -- viewport fit
    self:_watch(bounds:GetPropertyChangedSignal("AbsoluteSize"), function() self_:_fitViewport() end)
end

function WindowMethods:_fitViewport()
    local v = self.Bounds.AbsoluteSize
    if v.X < 1 or v.Y < 1 then return end
    local base = math.min(v.X/1344, v.Y/756)
    self.Base = base
    self.Zoom = base
    self.Factor = base
    self.Scale.Scale = base
    self.Window.Position = UDim2.fromOffset(
        math.round((v.X - self.Width*base)*.5),
        math.round((v.Y - self.Height*base)*.5))
end

function WindowMethods:SetCompact(on)
    self.Compact = on
    self.Window.Size = off(self.Width, on and 93 or self.Height)
    self.Body.Visible = not on
    self.Tabs.Visible = not on
    self.Resize.Visible = not on
end

function WindowMethods:_listAtPoint(p)
    local data = self.Tabs_[self.Current]
    if not data or not data.Page then return nil end
    local pg = data.Page.Frame
    if not pg.Visible then return nil end
    local abs = pg.AbsolutePosition
    local sz = pg.AbsoluteSize
    if p.X < abs.X or p.X > abs.X+sz.X or p.Y < abs.Y or p.Y > abs.Y+sz.Y then return nil end
    local midX = abs.X + sz.X*.5
    return data.Scrolls[p.X < midX and 1 or 2]
end

function WindowMethods:_scrollList(s, dy)
    local sheet = s.Sheet
    local full = sheet.AbsoluteSize.Y
    local view = s.View.AbsoluteSize.Y
    s.Limit = math.max(0, full - view)
    s.Length = view
    s.Fraction = math.max(.075, view/math.max(1,full))
    local cur = -sheet.Position.Y.Offset
    local goal = clamp(cur + dy, 0, s.Limit)
    s.Goal = goal
    if self.Animations then
        tween(sheet,{Position = off(0,-goal)},.22)
    else
        sheet.Position = off(0,-goal)
    end
    -- marker
    local u = if s.Limit == 0 then 0 else goal/s.Limit
    local marker = s.Marker
    marker.Size = UDim2.fromScale(1, s.Fraction)
    marker.Position = UDim2.fromScale(0, u*(1-s.Fraction))
end

--------------------------------------------------------------------------------
-- SECTION
--------------------------------------------------------------------------------
local SectionMethods = {}
SectionMethods.__index = SectionMethods

function WindowMethods:_attachSection(tabData, side, title)
    local s = tabData.Scrolls[side]
    local sheet = s.Sheet
    local theme = self.Theme

    -- position new section at bottom of sheet
    local last = nil
    for _,c in ipairs(sheet:GetChildren()) do
        if c:GetAttribute("Kind") == "Section" and (not last or c.LayoutOrder > last.LayoutOrder) then last = c end
    end
    local top = last and (last.Position.Y.Offset + last.Size.Y.Offset + 10) or 8
    local sec = box(sheet, "Sec_"..tostring(tick()), 12, top, 596, 40, theme.Card, 12)
    sec:SetAttribute("Kind","Section")
    sec.AutomaticSize = Enum.AutomaticSize.Y
    sec.LayoutOrder = last and (last.LayoutOrder+1) or 1
    local layout = new("UIListLayout")
    layout.Padding = UDim.new(0,8); layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = sec
    local pad = new("UIPadding")
    pad.PaddingTop = UDim.new(0,10); pad.PaddingBottom = UDim.new(0,10)
    pad.PaddingLeft = UDim.new(0,10); pad.PaddingRight = UDim.new(0,10)
    pad.Parent = sec
    local head = label(sec,"Head",title or "Section",15,theme.Text,true)
    head.Size = UDim2.new(1,0,0,22); head.LayoutOrder = 0

    return setmetatable({
        Frame = sec, Side = side, Tab = tabData, Window = self, List = layout,
    }, SectionMethods)
end

function WindowMethods:Tab(name)  -- (already declared, kept for clarity; body above)
    -- body of Tab() is above (returns data.Page); this stub is intentionally unreachable.
end

-- helper to obtain section API
local function makeSection(window, tabName, side, title)
    local data = window.Tabs_[tabName]
    assert(data, "Tab '"..tostring(tabName).."' not found")
    if not data.Page then window:Tab(tabName) end
    return window:_attachSection(data, side, title)
end

--------------------------------------------------------------------------------
-- public tab proxy (so callers can do T:Section{...})
--------------------------------------------------------------------------------
local TabProxy = {}
TabProxy.__index = TabProxy
function TabProxy:Section(opts)
    opts = opts or {}
    return makeSection(self.Window, self.Name, opts.Side or 1, opts.Name)
end
function TabProxy:Paragraph(text)
    local sec = self:Section{ Name = text, Side = 1 }
    return sec
end
function TabProxy:Divider()
    -- visual divider row in side 1
    local sec = self:Section{ Name = "", Side = 1 }
    return sec
end

-- override WindowMethods:Tab to return TabProxy
local _OrigTab = WindowMethods.Tab
function WindowMethods:Tab(name)
    local d = self.Tabs_[name]
    if not d then
        -- create empty config lazily
        local i = #self.Tabs_ + 1
        self.Tabs_[name] = { Button=nil, Page=nil, Scrolls={} }
        -- build visual (only reachable for callers who skip cfg.Pages)
        local b = box(self.Rail, name, 8+218*(i-1), 18, 206, 66, nil, nil, "TextButton")
        ramp(box(b,"TileBG",0,0,206,66,WHITE,true),90,{39,43,53,32,35,44})
        local tile = box(b,"Inner",3,3,200,60,WHITE,true); ramp(tile,90,{40,29,21})
        glyph(b,"Info",80,33,false,self.Theme)
        label(b,"Caption",124,13,74,40,name,21,gray(208))
        self.Tabs_[name].Button = b
        b.Activated:Connect(function() self:SelectTab(name) end)
    end
    if not self.Tabs_[name].Page then _OrigTab(self, name) end
    return setmetatable({ Name = name, Window = self }, TabProxy)
end

--------------------------------------------------------------------------------
-- SECTION COMPONENTS
--------------------------------------------------------------------------------
local function rowShell(section, key, name, desc, icon, kind)
    local theme = section.Window.Theme
    local isBtn = (kind=="Switch" or kind=="Button")
    local row = box(section.Frame, key, 0,0,1, isBtn and 60 or 58, theme.Surface, 8, isBtn and "TextButton" or "Frame")
    row.Size = UDim2.new(1,0,0, isBtn and 60 or 58)
    row:SetAttribute("Kind", kind)
    row.LayoutOrder = #section.Frame:GetChildren() + 1
    if isBtn then row.Text = ""; row.AutoButtonColor = false end
    glyph(row, icon, 26, row.Size.Y.Offset*.5, false, theme)
    local x = 56
    local tl = label(row,"Caption", name, 15, theme.Text, true)
    tl.Position = off(x, 8); tl.Size = UDim2.new(1,-x-10,0,22)
    if desc then
        local dl = label(row,"Description", desc, 12, theme.SubText, false)
        dl.Position = off(x, 28); dl.Size = UDim2.new(1,-x-10,0,18)
    end
    return row, x
end

function SectionMethods:Toggle(opts)
    opts = opts or {}
    local row = rowShell(self, "Tgl_"..tostring(tick()), opts.Name or "Toggle", opts.Description, opts.Icon, "Switch")
    local theme = self.Window.Theme
    local state = opts.Default and true or false
    local rail = box(row,"Rail",row.Size.X.Offset-100, 12, 86, 42, theme.Outline, true)
    local light = box(rail,"Light",0,0,86,42,theme.Accent,true)
    light.BackgroundTransparency = state and 0 or 1
    local thumb = box(rail,"Thumb", state and 48 or 4, 4, 34, 34, theme.Text, true)

    row.Activated:Connect(function()
        state = not state
        tween(light,{BackgroundTransparency = state and 0 or 1},.15)
        tween(thumb,{Position = off(state and 48 or 4, 4)},.15)
        if opts.Callback then task.spawn(opts.Callback, state) end
    end)
    return row
end

function SectionMethods:Slider(opts)
    opts = opts or {}
    local lo, hi = opts.Min or 0, opts.Max or 100
    local v = opts.Default or lo
    local row = rowShell(self, "Sld_"..tostring(tick()), opts.Name or "Slider", opts.Description, opts.Icon, "Slider")
    local theme = self.Window.Theme
    local val = label(row,"Value", tostring(math.round(v)), 15, theme.Text, true, true)
    val.Size = off(80, 24); val.Position = UDim2.new(1,-90,0,8)

    local track = box(row,"Track",56, row.Size.Y.Offset-14, row.Size.X.Offset-56-70, 8, theme.Input, true)
    local fill = box(track,"Fill",0,0,0,8,theme.Accent,true)
    fill.Size = UDim2.fromScale((v-lo)/math.max(1,hi-lo), 1)
    local handle = box(track,"Handle",0,0,18,18,theme.Text,true)
    handle.AnchorPoint = V2(.5,.5); handle.Position = UDim2.fromScale((v-lo)/math.max(1,hi-lo), .5)

    local dragging = false
    local function setFromX(absX)
        local a = track.AbsolutePosition.X
        local w = math.max(1, track.AbsoluteSize.X)
        local t = clamp((absX - a)/w, 0, 1)
        local n = math.round(lo + (hi-lo)*t)
        v = n
        val.Text = tostring(n)
        fill.Size = UDim2.fromScale(t,1)
        handle.Position = UDim2.fromScale(t,.5)
        if opts.Callback then task.spawn(opts.Callback, n) end
    end
    track.InputBegan:Connect(function(io)
        if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
            dragging = true; setFromX(io.Position.X)
        end
    end)
    self.Window:_watch(UIS.InputChanged, function(io)
        if dragging and (io.UserInputType == Enum.UserInputType.MouseMovement or io.UserInputType == Enum.UserInputType.Touch) then
            setFromX(io.Position.X)
        end
    end)
    self.Window:_watch(UIS.InputEnded, function(io)
        if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    return row
end

function SectionMethods:Button(opts)
    opts = opts or {}
    local row = rowShell(self, "Btn_"..tostring(tick()), opts.Name or "Button", opts.Description, opts.Icon, "Button")
    row.Activated:Connect(function()
        if opts.Callback then task.spawn(opts.Callback) end
    end)
    return row
end

function SectionMethods:Dropdown(opts)
    opts = opts or {}
    local values = opts.Values or {}
    local current = opts.Default or values[1]
    local row = rowShell(self, "Drp_"..tostring(tick()), opts.Name or "Dropdown", opts.Description, opts.Icon, "Info")
    local theme = self.Window.Theme
    local field = box(row,"Value", row.Size.X.Offset-236, 10, 216, 38, theme.Input, 8, "TextButton")
    local cap = label(field,"Cap", tostring(current or "-"), 14, theme.Text, false, true)
    cap.Size = UDim2.fromScale(1,1)

    field.Activated:Connect(function()
        if #values == 0 then return end
        local idx = 1
        for i,v in ipairs(values) do if v == current then idx = i break end end
        idx = idx % #values + 1
        current = values[idx]
        cap.Text = tostring(current)
        if opts.Callback then task.spawn(opts.Callback, current) end
    end)
    return row
end

function SectionMethods:Input(opts)
    opts = opts or {}
    local row = rowShell(self, "Inp_"..tostring(tick()), opts.Name or "Input", opts.Description, opts.Icon, "Info")
    local theme = self.Window.Theme
    local tb = new("TextBox")
    tb.Name = "Input"
    tb.Position = UDim2.new(1,-236,0,10)
    tb.Size = off(216, 38)
    tb.BackgroundColor3 = theme.Input
    tb.BorderSizePixel = 0
    tb.Font = Enum.Font.Gotham
    tb.TextSize = 14
    tb.TextColor3 = theme.Text
    tb.PlaceholderColor3 = theme.SubText
    tb.PlaceholderText = opts.Placeholder or "..."
    tb.Text = opts.Default or ""
    tb.ClearTextOnFocus = false
    tb.Parent = row
    local r = new("UICorner"); r.CornerRadius = UDim.new(0,8); r.Parent = tb
    tb.FocusLost:Connect(function()
        if opts.Callback then task.spawn(opts.Callback, tb.Text) end
    end)
    return row
end

function SectionMethods:Keybind(opts)
    opts = opts or {}
    local current = opts.Default or "None"
    local row = rowShell(self, "Key_"..tostring(tick()), opts.Name or "Keybind", opts.Description, opts.Icon, "Info")
    local theme = self.Window.Theme
    local field = box(row,"Value", row.Size.X.Offset-236, 10, 216, 38, theme.Input, 8, "TextButton")
    local cap = label(field,"Cap", tostring(current), 14, theme.Text, false, true)
    cap.Size = UDim2.fromScale(1,1)
    local awaiting = false
    field.Activated:Connect(function() awaiting = true; cap.Text = "Press a key..." end)
    self.Window:_watch(UIS.InputBegan, function(io, processed)
        if not awaiting or processed then return end
        if io.KeyCode == Enum.KeyCode.Unknown then return end
        awaiting = false; current = io.KeyCode.Name; cap.Text = current
        if opts.Callback then task.spawn(opts.Callback, current) end
    end)
    return row
end

function SectionMethods:Colorpicker(opts)
    opts = opts or {}
    local current = opts.Default or Color3.new(1,1,1)
    local row = rowShell(self, "Col_"..tostring(tick()), opts.Name or "Color", opts.Description, opts.Icon, "Info")
    local theme = self.Window.Theme
    local sw = box(row,"Swatch", row.Size.X.Offset-46, 12, 34, 34, current, 8)
    local initial = {255, 0, 0}
    for _,ch in ipairs({"R","G","B"}) do
        local chRow = box(row, ch, 56, 0, row.Size.X.Offset-56-58, 12, theme.Input, true)
    end
    -- simplified: tap cycles swatch through presets; for a real picker use Dialog with sliders
    local presets = {
        Color3.fromRGB(217,154,43), Color3.fromRGB(121,167,232),
        Color3.fromRGB(131,197,155), Color3.fromRGB(215,137,168),
        Color3.fromRGB(240,240,245), Color3.fromRGB(235,90,90),
    }
    local idx = 1
    sw.Activated = nil
    row.Activated:Connect(function()
        idx = idx % #presets + 1
        sw.BackgroundColor3 = presets[idx]
        if opts.Callback then task.spawn(opts.Callback, presets[idx]) end
    end)
    return row
end

function SectionMethods:Label(opts)
    opts = opts or {}
    local row = rowShell(self, "Lbl_"..tostring(tick()), opts.Name or "Label", opts.Description, opts.Icon, "Info")
    return row
end

function SectionMethods:ProgressBar(opts)
    opts = opts or {}
    local row = rowShell(self, "Prg_"..tostring(tick()), opts.Name or "Progress", opts.Description, opts.Icon, "Info")
    local theme = self.Window.Theme
    local track = box(row,"Track",56, row.Size.Y.Offset-14, row.Size.X.Offset-56-20, 10, theme.Input, true)
    local fill = box(track,"Fill",0,0,0,10,theme.Accent,true)
    local pct = clamp((opts.Default or 0)/100, 0, 1)
    fill.Size = UDim2.fromScale(pct, 1)
    local api = {
        SetProgress = function(p)
            p = clamp(p,0,100)/100
            tween(fill,{Size = UDim2.fromScale(p,1)},.2)
        end,
    }
    return row, api
end

function SectionMethods:Divider()
    local theme = self.Window.Theme
    local row = box(self.Frame,"Div_"..tostring(tick()),0,0,1,12,nil,0)
    row.Size = UDim2.new(1,0,0,12); row.LayoutOrder = #self.Frame:GetChildren()+1
    box(row,"Rule",0,5,row.Size.X.Offset,2,theme.Outline,true)
    return row
end

--------------------------------------------------------------------------------
-- return
--------------------------------------------------------------------------------
return UI