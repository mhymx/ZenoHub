-- [[ 1. SETUP & CORE VARIABLES ]] --
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local PlayerGui = player:WaitForChild("PlayerGui")
local SafeParent = (pcall(function() return gethui() end) and gethui()) or PlayerGui
local isUnloaded = false
local JobToken = 0
local ForceHome = false

-- Shared state is declared before the lifecycle helpers so unload/stop actions
-- update the same values used by the automation loops below.
local AutoCollectMoney = false
local AutoClaimPlaytime = false
local AutoRebirth = false
local AutoUpgradeSpeed = false
local AutoUpgradeAllBrainrot = false
local AutoUpgradeSpecificBrainrot = false
local AutoCollectEgg = false
local autoSellEnabled = false
local SpeedValue = 50
local SpeedBypassActive = false
local SpeedConnection = nil
local removeDetectors = false
local storedParts = {}
local touched = {}
local SpecificBrainrotID = 1
local lastSoldCount = 0
local RainConnection = nil
local AntiAFKEnabled = false
local AntiAFKConnection = nil
local AntiAFKToken = 0
local WindowOpacity = 100
local OpacityTargets = {}
local EventSkipEnabled = false
local EventSkipConnection = nil
local EventSkipGuiConnection = nil
local EventSkipToken = 0
local EventSkipHandled = {}
local WindowTransformConnection = nil
local WindowInputEndConnection = nil
local WindowDragging = false
local WindowResizing = false
local WindowDragStart = nil
local WindowDragOrigin = nil
local WindowResizeStart = nil
local WindowSizeOrigin = nil
local WindowResizePositionOrigin = nil
local HomeTeleportToken = 0
local ToggleStateControllers = {}
local ZoneControls = {}
local EventSkipControl = nil

local function ApplyWindowOpacity(percent)
    WindowOpacity = math.clamp(percent, 35, 100)
    local transparency = 1 - (WindowOpacity / 100)

    for index = #OpacityTargets, 1, -1 do
        local target = OpacityTargets[index]
        local object = target.Object
        if object and object.Parent then
            object.BackgroundTransparency = target.Base + ((1 - target.Base) * transparency)
        else
            table.remove(OpacityTargets, index)
        end
    end
end

local function RegisterOpacityTarget(object, baseTransparency)
    table.insert(OpacityTargets, {
        Object = object,
        Base = baseTransparency or 0
    })
    ApplyWindowOpacity(WindowOpacity)
    return object
end

if type(_G.ZENO_UNLOAD) == "function" then
    pcall(_G.ZENO_UNLOAD)
end

local function ShouldStop(zoneName)
    return ForceHome or not (_G.FarmBosses and _G.FarmBosses[zoneName])
end

local function RestoreBossDetectors()
    local folder = workspace:FindFirstChild("BossTouchDetectors")
    if folder then
        for _, obj in ipairs(storedParts) do
            if obj and obj.Parent == nil then
                obj.Parent = folder
            end
        end
    end
    table.clear(storedParts)
    removeDetectors = false
end

local function PerformAntiAFKInput()
    local pressed = pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:Button2Down(Vector2.new(0, 0))
    end)

    if pressed then
        task.wait(0.12)
        pcall(function()
            VirtualUser:Button2Up(Vector2.new(0, 0))
        end)
    else
        -- Compatibility fallback for environments that expose ClickButton2 only.
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new(0, 0))
        end)
    end
end

local function SetAntiAFK(active)
    AntiAFKEnabled = active == true
    AntiAFKToken += 1
    local token = AntiAFKToken

    if AntiAFKConnection then
        AntiAFKConnection:Disconnect()
        AntiAFKConnection = nil
    end

    if AntiAFKEnabled then
        AntiAFKConnection = player.Idled:Connect(function()
            if not AntiAFKEnabled then return end
            PerformAntiAFKInput()
        end)

        task.spawn(function()
            while AntiAFKEnabled and token == AntiAFKToken do
                task.wait(45)
                if AntiAFKEnabled and token == AntiAFKToken then
                    PerformAntiAFKInput()
                end
            end
        end)
    end
end

local function DisconnectEventSkipConnections()
    if EventSkipConnection then
        EventSkipConnection:Disconnect()
        EventSkipConnection = nil
    end

    if EventSkipGuiConnection then
        EventSkipGuiConnection:Disconnect()
        EventSkipGuiConnection = nil
    end
end

local function StopAllActivities()
    ForceHome = true
    JobToken += 1

    -- stop boss farms
    if _G.FarmBosses then
        for k in pairs(_G.FarmBosses) do
            _G.FarmBosses[k] = false
        end
    end

    -- stop autos
    AutoCollectMoney = false
    AutoClaimPlaytime = false
    AutoRebirth = false
    AutoUpgradeSpeed = false
    AutoUpgradeAllBrainrot = false
    AutoUpgradeSpecificBrainrot = false
    AutoCollectEgg = false
    autoSellEnabled = false
    SpeedBypassActive = false
    removeDetectors = false
    EventSkipEnabled = false
    EventSkipToken += 1
    DisconnectEventSkipConnections()
    table.clear(EventSkipHandled)
    if SpeedConnection then
        SpeedConnection:Disconnect()
        SpeedConnection = nil
    end
    RestoreBossDetectors()
end

-- ลบ UI เก่าทิ้ง
if SafeParent:FindFirstChild("ZENO_LUCKY_HUB") then 
    SafeParent.ZENO_LUCKY_HUB:Destroy() 
end

-- Variables สำหรับฟาร์ม
local SPAWN_POS = CFrame.new(715, 39, -2122)
local WALK_POS = Vector3.new(710, 39, -2122)
local RESPAWN_POS = CFrame.new(737, 39, -2118)
local function Teleport(hrp, pos)
    if not hrp then return end
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    hrp.CFrame = CFrame.new(pos)
end

-- [[ THEME SETUP ]] --
local Theme = {
    Background = Color3.fromRGB(5, 12, 8),
    Sidebar = Color3.fromRGB(4, 9, 6),
    Surface = Color3.fromRGB(9, 18, 12),
    SurfaceLight = Color3.fromRGB(16, 29, 19),
    Row = Color3.fromRGB(20, 31, 22),
    RowHover = Color3.fromRGB(28, 43, 29),
    Accent = Color3.fromRGB(255, 171, 45),
    AccentSoft = Color3.fromRGB(91, 61, 18),
    Text = Color3.fromRGB(242, 247, 242),
    TextDim = Color3.fromRGB(158, 174, 161),
    Success = Color3.fromRGB(79, 205, 96),
    Muted = Color3.fromRGB(72, 82, 74),
    Border = Color3.fromRGB(32, 53, 36)
}

-- [[ 2. UI CREATION ]] --
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ZENO_LUCKY_HUB"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 9999
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = SafeParent

-- [ ปุ่มเปิด/ปิด รูปโลโก้ ]
local toggleBtn = Instance.new("ImageButton", ScreenGui)
toggleBtn.Name = "OpenButton"
toggleBtn.Size = UDim2.fromOffset(46, 46)
toggleBtn.Position = UDim2.new(0, 18, 0.5, -23)
toggleBtn.BackgroundColor3 = Theme.Surface
toggleBtn.Image = "rbxthumb://type=Asset&id=117149073945265&w=150&h=150"
toggleBtn.ScaleType = Enum.ScaleType.Fit
toggleBtn.AutoButtonColor = false
toggleBtn.Active = true
toggleBtn.Draggable = true
toggleBtn.ZIndex = 50
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0.5, 0)
local btnStroke = Instance.new("UIStroke", toggleBtn)
btnStroke.Thickness = 2
btnStroke.Color = Theme.Accent

-- [ หน้าต่างหลัก ]
local Main = Instance.new("Frame", ScreenGui)
Main.Name = "Dashboard"
Main.AnchorPoint = Vector2.new(0.5, 0.5)
Main.Size = UDim2.new(0.78, 0, 0.76, 0)
Main.Position = UDim2.fromScale(0.5, 0.5)
Main.BackgroundColor3 = Theme.Background
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Active = true
Main.Draggable = false
Main.ZIndex = 1
RegisterOpacityTarget(Main, 0)
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)
local MainStroke = Instance.new("UIStroke", Main)
MainStroke.Color = Theme.Border
MainStroke.Thickness = 1
local MainConstraint = Instance.new("UISizeConstraint", Main)
MainConstraint.MinSize = Vector2.new(540, 360)
MainConstraint.MaxSize = Vector2.new(900, 620)

local ResizeHandle = Instance.new("TextButton", Main)
ResizeHandle.Name = "ResizeHandle"
ResizeHandle.Size = UDim2.fromOffset(18, 18)
ResizeHandle.AnchorPoint = Vector2.new(1, 1)
ResizeHandle.Position = UDim2.fromScale(1, 1)
ResizeHandle.BackgroundColor3 = Theme.SurfaceLight
ResizeHandle.Text = "+"
ResizeHandle.TextColor3 = Theme.Accent
ResizeHandle.TextSize = 11
ResizeHandle.Font = Enum.Font.GothamBold
ResizeHandle.AutoButtonColor = false
ResizeHandle.Active = true
ResizeHandle.ZIndex = 20
RegisterOpacityTarget(ResizeHandle, 0)
Instance.new("UICorner", ResizeHandle).CornerRadius = UDim.new(0, 5)

local BgImage = Instance.new("ImageLabel", Main)
BgImage.Size = UDim2.new(1, 0, 1, 0)
BgImage.BackgroundTransparency = 1
BgImage.Image = "rbxassetid://10734950059"
BgImage.ImageColor3 = Color3.fromRGB(24, 65, 34)
BgImage.ImageTransparency = 0.94
BgImage.ScaleType = Enum.ScaleType.Crop
BgImage.ZIndex = 0

-- [ TopBar ]
local Sidebar = Instance.new("Frame", Main)
Sidebar.Size = UDim2.new(0, 150, 1, 0)
Sidebar.BackgroundColor3 = Theme.Sidebar
Sidebar.BorderSizePixel = 0
Sidebar.ZIndex = 3
RegisterOpacityTarget(Sidebar, 0)
Instance.new("UICorner", Sidebar).CornerRadius = UDim.new(0, 12)

local SidebarMask = Instance.new("Frame", Sidebar)
SidebarMask.Size = UDim2.new(0, 12, 1, 0)
SidebarMask.Position = UDim2.new(1, -12, 0, 0)
SidebarMask.BackgroundColor3 = Theme.Sidebar
SidebarMask.BorderSizePixel = 0
RegisterOpacityTarget(SidebarMask, 0)

local BrandLogo = Instance.new("ImageLabel", Sidebar)
BrandLogo.Size = UDim2.fromOffset(34, 34)
BrandLogo.Position = UDim2.fromOffset(14, 16)
BrandLogo.BackgroundTransparency = 1
BrandLogo.Image = "rbxthumb://type=Asset&id=117149073945265&w=150&h=150"
BrandLogo.ScaleType = Enum.ScaleType.Fit
Instance.new("UICorner", BrandLogo).CornerRadius = UDim.new(0.25, 0)

local BrandTitle = Instance.new("TextLabel", Sidebar)
BrandTitle.Size = UDim2.new(1, -60, 0, 20)
BrandTitle.Position = UDim2.fromOffset(56, 15)
BrandTitle.BackgroundTransparency = 1
BrandTitle.Text = "ZENO"
BrandTitle.TextColor3 = Theme.Text
BrandTitle.TextSize = 16
BrandTitle.Font = Enum.Font.GothamBold
BrandTitle.TextXAlignment = Enum.TextXAlignment.Left

local BrandSubtitle = Instance.new("TextLabel", Sidebar)
BrandSubtitle.Size = UDim2.new(1, -60, 0, 18)
BrandSubtitle.Position = UDim2.fromOffset(56, 34)
BrandSubtitle.BackgroundTransparency = 1
BrandSubtitle.Text = "Lucky Block Rush"
BrandSubtitle.TextColor3 = Theme.Accent
BrandSubtitle.TextSize = 9
BrandSubtitle.Font = Enum.Font.GothamSemibold
BrandSubtitle.TextXAlignment = Enum.TextXAlignment.Left

local NavContainer = Instance.new("ScrollingFrame", Sidebar)
NavContainer.Size = UDim2.new(1, -12, 1, -116)
NavContainer.Position = UDim2.fromOffset(6, 82)
NavContainer.BackgroundTransparency = 1
NavContainer.BorderSizePixel = 0
NavContainer.ScrollBarThickness = 0
NavContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
NavContainer.CanvasSize = UDim2.new(0, 0, 0, 0)
NavContainer.ScrollingDirection = Enum.ScrollingDirection.Y
local NavLayout = Instance.new("UIListLayout", NavContainer)
NavLayout.Padding = UDim.new(0, 5)
NavLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

local SidebarFooter = Instance.new("TextLabel", Sidebar)
SidebarFooter.Size = UDim2.new(1, -24, 0, 18)
SidebarFooter.Position = UDim2.new(0, 12, 1, -30)
SidebarFooter.BackgroundTransparency = 1
SidebarFooter.Text = "●  Script ready"
SidebarFooter.TextColor3 = Theme.TextDim
SidebarFooter.TextSize = 9
SidebarFooter.Font = Enum.Font.GothamSemibold
SidebarFooter.TextXAlignment = Enum.TextXAlignment.Left

local Header = Instance.new("Frame", Main)
Header.Size = UDim2.new(1, -174, 0, 70)
Header.Position = UDim2.fromOffset(164, 0)
Header.BackgroundTransparency = 1
Header.ZIndex = 5

local Title = Instance.new("TextLabel", Header)
Title.Size = UDim2.new(1, -120, 0, 25)
Title.Position = UDim2.fromOffset(0, 13)
Title.BackgroundTransparency = 1
Title.Text = "Farming"
Title.TextColor3 = Theme.Text
Title.TextSize = 19
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left

local Subtitle = Instance.new("TextLabel", Header)
Subtitle.Size = UDim2.new(1, -120, 0, 18)
Subtitle.Position = UDim2.fromOffset(0, 38)
Subtitle.BackgroundTransparency = 1
Subtitle.Text = "Movement and farming controls"
Subtitle.TextColor3 = Theme.TextDim
Subtitle.TextSize = 10
Subtitle.Font = Enum.Font.Gotham
Subtitle.TextXAlignment = Enum.TextXAlignment.Left

local StatusDot = Instance.new("Frame", Header)
StatusDot.Size = UDim2.fromOffset(7, 7)
StatusDot.Position = UDim2.new(1, -92, 0, 20)
StatusDot.BackgroundColor3 = Theme.Success
StatusDot.BorderSizePixel = 0
Instance.new("UICorner", StatusDot).CornerRadius = UDim.new(1, 0)

local StatusLabel = Instance.new("TextLabel", Header)
StatusLabel.Size = UDim2.fromOffset(78, 18)
StatusLabel.Position = UDim2.new(1, -82, 0, 15)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = "READY"
StatusLabel.TextColor3 = Theme.Success
StatusLabel.TextSize = 9
StatusLabel.Font = Enum.Font.GothamBold
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left

local HideButton = Instance.new("TextButton", Header)
HideButton.Size = UDim2.fromOffset(28, 28)
HideButton.Position = UDim2.new(1, -32, 0, 10)
HideButton.BackgroundColor3 = Theme.SurfaceLight
HideButton.Text = "-"
HideButton.TextColor3 = Theme.TextDim
HideButton.TextSize = 18
HideButton.Font = Enum.Font.GothamBold
HideButton.AutoButtonColor = false
RegisterOpacityTarget(HideButton, 0)
Instance.new("UICorner", HideButton).CornerRadius = UDim.new(0, 7)

Header.Active = true

local function IsPointInside(object, point)
    local position = object.AbsolutePosition
    local size = object.AbsoluteSize
    return point.X >= position.X
        and point.X <= position.X + size.X
        and point.Y >= position.Y
        and point.Y <= position.Y + size.Y
end

Header.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1
        and input.UserInputType ~= Enum.UserInputType.Touch then
        return
    end

    if IsPointInside(HideButton, input.Position) then return end

    WindowDragging = true
    WindowDragStart = input.Position
    WindowDragOrigin = Main.Position
end)

ResizeHandle.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        WindowResizing = true
        WindowResizeStart = input.Position
        WindowSizeOrigin = Main.AbsoluteSize
        WindowResizePositionOrigin = Main.Position
    end
end)

WindowTransformConnection = UserInputService.InputChanged:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseMovement
        and input.UserInputType ~= Enum.UserInputType.Touch then
        return
    end

    if WindowDragging and WindowDragStart and WindowDragOrigin then
        local delta = input.Position - WindowDragStart
        Main.Position = UDim2.new(
            WindowDragOrigin.X.Scale,
            WindowDragOrigin.X.Offset + delta.X,
            WindowDragOrigin.Y.Scale,
            WindowDragOrigin.Y.Offset + delta.Y
        )
    elseif WindowResizing and WindowResizeStart and WindowSizeOrigin then
        local delta = input.Position - WindowResizeStart
        local width = math.clamp(WindowSizeOrigin.X + delta.X, MainConstraint.MinSize.X, MainConstraint.MaxSize.X)
        local height = math.clamp(WindowSizeOrigin.Y + delta.Y, MainConstraint.MinSize.Y, MainConstraint.MaxSize.Y)
        Main.Size = UDim2.fromOffset(width, height)
        local positionOrigin = WindowResizePositionOrigin
        if positionOrigin then
            Main.Position = UDim2.new(
                positionOrigin.X.Scale,
                positionOrigin.X.Offset + ((width - WindowSizeOrigin.X) / 2),
                positionOrigin.Y.Scale,
                positionOrigin.Y.Offset + ((height - WindowSizeOrigin.Y) / 2)
            )
        end
    end
end)

WindowInputEndConnection = UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        WindowDragging = false
        WindowResizing = false
        WindowResizePositionOrigin = nil
    end
end)

local Content = Instance.new("Frame", Main)
Content.Size = UDim2.new(1, -174, 1, -82)
Content.Position = UDim2.fromOffset(164, 74)
Content.BackgroundColor3 = Theme.Surface
Content.BorderSizePixel = 0
Content.ClipsDescendants = true
Content.ZIndex = 2
RegisterOpacityTarget(Content, 0)
Instance.new("UICorner", Content).CornerRadius = UDim.new(0, 10)
local ContentStroke = Instance.new("UIStroke", Content)
ContentStroke.Color = Theme.Border
ContentStroke.Thickness = 1

local Tabs = {}
local TabMeta = {
    Main = {Label = "Farming", Subtitle = "Movement and farming controls", Icon = "◇"},
    Zone = {Label = "Boss Zones", Subtitle = "Choose an automatic farming zone", Icon = "◎"},
    Collect = {Label = "Collect", Subtitle = "Rewards, upgrades, and progression", Icon = "✦"},
    Details = {Label = "Config", Subtitle = "Script information and controls", Icon = "⚙"},
    Sell = {Label = "Sell", Subtitle = "Inventory selling tools", Icon = "□"}
}

local function CreateTab(name)
    local meta = TabMeta[name] or {Label = name, Subtitle = "", Icon = "•"}

    local Btn = Instance.new("TextButton", NavContainer)
    Btn.Size = UDim2.new(1, -10, 0, 38)
    Btn.BackgroundColor3 = Theme.Sidebar
    Btn.Text = ""
    Btn.TextColor3 = Theme.TextDim
    Btn.Font = Enum.Font.GothamSemibold
    Btn.AutoButtonColor = false
    Btn.ZIndex = 4
    RegisterOpacityTarget(Btn, 0)
    Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 7)

    local Icon = Instance.new("TextLabel", Btn)
    Icon.Size = UDim2.fromOffset(24, 38)
    Icon.Position = UDim2.fromOffset(8, 0)
    Icon.BackgroundTransparency = 1
    Icon.Text = meta.Icon
    Icon.TextColor3 = Theme.TextDim
    Icon.TextSize = 13
    Icon.Font = Enum.Font.GothamBold
    Icon.ZIndex = 5

    local Label = Instance.new("TextLabel", Btn)
    Label.Size = UDim2.new(1, -38, 1, 0)
    Label.Position = UDim2.fromOffset(34, 0)
    Label.BackgroundTransparency = 1
    Label.Text = meta.Label
    Label.TextColor3 = Theme.TextDim
    Label.TextSize = 11
    Label.Font = Enum.Font.GothamSemibold
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.ZIndex = 5

    local Page = Instance.new("ScrollingFrame", Content)
    Page.Name = name .. "Page"
    Page.Size = UDim2.new(1, 0, 1, 0)
    Page.BackgroundTransparency = 1
    Page.BorderSizePixel = 0
    Page.ScrollBarThickness = 3
    Page.ScrollBarImageColor3 = Theme.Accent
    Page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    Page.CanvasSize = UDim2.new(0, 0, 0, 0)
    Page.ScrollingDirection = Enum.ScrollingDirection.Y
    Page.Visible = false
    Page.ZIndex = 3
    local PL = Instance.new("UIListLayout", Page)
    PL.Padding = UDim.new(0, 8)
    PL.HorizontalAlignment = Enum.HorizontalAlignment.Center
    local PP = Instance.new("UIPadding", Page)
    PP.PaddingTop = UDim.new(0, 10)
    PP.PaddingBottom = UDim.new(0, 10)
    PP.PaddingLeft = UDim.new(0, 8)
    PP.PaddingRight = UDim.new(0, 8)

    local entry = {Btn = Btn, Page = Page, Label = Label, Icon = Icon, Meta = meta}
    table.insert(Tabs, entry)

    Btn.MouseButton1Click:Connect(function()
        for _, t in ipairs(Tabs) do
            t.Page.Visible = false
            TweenService:Create(t.Btn, TweenInfo.new(0.16), {BackgroundColor3 = Theme.Sidebar}):Play()
            t.Label.TextColor3 = Theme.TextDim
            t.Icon.TextColor3 = Theme.TextDim
        end

        Page.Visible = true
        Title.Text = meta.Label
        Subtitle.Text = meta.Subtitle
        TweenService:Create(Btn, TweenInfo.new(0.16), {BackgroundColor3 = Theme.AccentSoft}):Play()
        Label.TextColor3 = Theme.Text
        Icon.TextColor3 = Theme.Accent
    end)

    return Page
end

-- ================= [ UI HELPER FUNCTIONS ] ================= --

local function SetToggleFrameState(frame, state, invokeCallback)
    local controller = ToggleStateControllers[frame]
    if controller then
        controller(state == true, invokeCallback == true)
    end
end

local function CreateToggleUI(parent, text, callback, initialActive)
    local ToggleFrame = Instance.new("Frame", parent)
    ToggleFrame.Size = UDim2.new(1, -12, 0, 38)
    ToggleFrame.BackgroundColor3 = Theme.Row
    ToggleFrame.BorderSizePixel = 0
    ToggleFrame.Active = true
    RegisterOpacityTarget(ToggleFrame, 0)
    Instance.new("UICorner", ToggleFrame).CornerRadius = UDim.new(0, 6)
    local RowStroke = Instance.new("UIStroke", ToggleFrame)
    RowStroke.Color = Theme.Border
    RowStroke.Thickness = 1

    local TLabel = Instance.new("TextLabel", ToggleFrame)
    TLabel.Size = UDim2.new(1, -76, 1, 0)
    TLabel.Position = UDim2.fromOffset(12, 0)
    TLabel.BackgroundTransparency = 1
    TLabel.Text = text
    TLabel.TextColor3 = Theme.TextDim
    TLabel.Font = Enum.Font.GothamSemibold
    TLabel.TextSize = 11
    TLabel.TextXAlignment = Enum.TextXAlignment.Left
    TLabel.TextTruncate = Enum.TextTruncate.AtEnd

    local TButton = Instance.new("TextButton", ToggleFrame)
    TButton.Size = UDim2.fromOffset(42, 22)
    TButton.Position = UDim2.new(1, -54, 0.5, -11)
    TButton.BackgroundColor3 = Theme.Muted
    TButton.Text = ""
    TButton.AutoButtonColor = false
    RegisterOpacityTarget(TButton, 0)
    Instance.new("UICorner", TButton).CornerRadius = UDim.new(0, 10)

    local TCircle = Instance.new("Frame", TButton)
    TCircle.Size = UDim2.fromOffset(16, 16)
    TCircle.Position = UDim2.new(0, 3, 0.5, -8)
    TCircle.BackgroundColor3 = Theme.Text
    Instance.new("UICorner", TCircle).CornerRadius = UDim.new(1, 0)

    local active = initialActive == true
    if active then
        TLabel.TextColor3 = Theme.Text
        TCircle.Position = UDim2.new(1, -19, 0.5, -8)
        TButton.BackgroundColor3 = Theme.Accent
    end

    local function setActive(nextActive, invokeCallback)
        active = nextActive == true
        if active then
            TLabel.TextColor3 = Theme.Text
            TweenService:Create(TCircle, TweenInfo.new(0.16), {Position = UDim2.new(1, -19, 0.5, -8)}):Play()
            TweenService:Create(TButton, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Accent}):Play()
        else
            TLabel.TextColor3 = Theme.TextDim
            TweenService:Create(TCircle, TweenInfo.new(0.16), {Position = UDim2.new(0, 3, 0.5, -8)}):Play()
            TweenService:Create(TButton, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Muted}):Play()
        end

        if invokeCallback then
            callback(active)
        end
    end

    TButton.MouseButton1Click:Connect(function()
        setActive(not active, true)
    end)

    ToggleStateControllers[ToggleFrame] = setActive
    ToggleFrame.AncestryChanged:Connect(function(_, parentObject)
        if not parentObject then
            ToggleStateControllers[ToggleFrame] = nil
        end
    end)

    return ToggleFrame
end

local function CreateInputToggleUI(parent, text, defaultVal, callbackToggle, callbackInput)
    local Frame = Instance.new("Frame", parent)
    Frame.Size = UDim2.new(1, -12, 0, 38)
    Frame.BackgroundColor3 = Theme.Row
    Frame.BorderSizePixel = 0
    RegisterOpacityTarget(Frame, 0)
    Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 6)
    local RowStroke = Instance.new("UIStroke", Frame)
    RowStroke.Color = Theme.Border
    RowStroke.Thickness = 1

    local TLabel = Instance.new("TextLabel", Frame)
    TLabel.Size = UDim2.new(1, -174, 1, 0)
    TLabel.Position = UDim2.fromOffset(12, 0)
    TLabel.BackgroundTransparency = 1
    TLabel.Text = text
    TLabel.TextColor3 = Theme.TextDim
    TLabel.Font = Enum.Font.GothamSemibold
    TLabel.TextSize = 11
    TLabel.TextXAlignment = Enum.TextXAlignment.Left
    TLabel.TextTruncate = Enum.TextTruncate.AtEnd

    local TextBox = Instance.new("TextBox", Frame)
    TextBox.Size = UDim2.fromOffset(48, 24)
    TextBox.Position = UDim2.new(1, -112, 0.5, -12)
    TextBox.BackgroundColor3 = Theme.Surface
    TextBox.BorderSizePixel = 0
    TextBox.ClearTextOnFocus = false
    RegisterOpacityTarget(TextBox, 0)
    TextBox.TextColor3 = Theme.Accent
    TextBox.Font = Enum.Font.GothamBold
    TextBox.TextSize = 11
    TextBox.Text = tostring(defaultVal)
    TextBox.TextXAlignment = Enum.TextXAlignment.Center
    Instance.new("UICorner", TextBox).CornerRadius = UDim.new(0, 4)
    local InputValue = defaultVal

    TextBox.FocusLost:Connect(function()
        local num = tonumber(TextBox.Text)
        if num then
            num = math.clamp(num, 1, 1000)
            TextBox.Text = tostring(num)
            InputValue = num
            callbackInput(num)
        else
            TextBox.Text = tostring(InputValue)
        end
    end)

    local TButton = Instance.new("TextButton", Frame)
    TButton.Size = UDim2.fromOffset(42, 22)
    TButton.Position = UDim2.new(1, -54, 0.5, -11)
    TButton.BackgroundColor3 = Theme.Muted
    TButton.Text = ""
    TButton.AutoButtonColor = false
    RegisterOpacityTarget(TButton, 0)
    Instance.new("UICorner", TButton).CornerRadius = UDim.new(0, 10)

    local TCircle = Instance.new("Frame", TButton)
    TCircle.Size = UDim2.fromOffset(16, 16)
    TCircle.Position = UDim2.new(0, 3, 0.5, -8)
    TCircle.BackgroundColor3 = Theme.Text
    Instance.new("UICorner", TCircle).CornerRadius = UDim.new(1, 0)

    local active = false
    TButton.MouseButton1Click:Connect(function()
        active = not active
        if active then
            TLabel.TextColor3 = Theme.Text
            TweenService:Create(TCircle, TweenInfo.new(0.16), {Position = UDim2.new(1, -19, 0.5, -8)}):Play()
            TweenService:Create(TButton, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Accent}):Play()
        else
            TLabel.TextColor3 = Theme.TextDim
            TweenService:Create(TCircle, TweenInfo.new(0.16), {Position = UDim2.new(0, 3, 0.5, -8)}):Play()
            TweenService:Create(TButton, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Muted}):Play()
        end
        callbackToggle(active)
    end)
end

local function CreateStepperToggleUI(parent, text, defaultVal, minVal, maxVal, callbackToggle, callbackInput)
    local Frame = Instance.new("Frame", parent)
    Frame.Size = UDim2.new(1, -12, 0, 38)
    Frame.BackgroundColor3 = Theme.Row
    Frame.BorderSizePixel = 0
    RegisterOpacityTarget(Frame, 0)
    Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 6)
    local RowStroke = Instance.new("UIStroke", Frame)
    RowStroke.Color = Theme.Border
    RowStroke.Thickness = 1

    local TLabel = Instance.new("TextLabel", Frame)
    TLabel.Size = UDim2.new(1, -210, 1, 0)
    TLabel.Position = UDim2.fromOffset(12, 0)
    TLabel.BackgroundTransparency = 1
    TLabel.Text = text
    TLabel.TextColor3 = Theme.TextDim
    TLabel.Font = Enum.Font.GothamSemibold
    TLabel.TextSize = 11
    TLabel.TextXAlignment = Enum.TextXAlignment.Left
    TLabel.TextTruncate = Enum.TextTruncate.AtEnd

    local MinusBtn = Instance.new("TextButton", Frame)
    MinusBtn.Size = UDim2.fromOffset(20, 24)
    MinusBtn.Position = UDim2.new(1, -151, 0.5, -12)
    MinusBtn.BackgroundColor3 = Theme.SurfaceLight
    MinusBtn.Text = "-"
    MinusBtn.TextColor3 = Theme.Text
    MinusBtn.Font = Enum.Font.GothamBold
    MinusBtn.AutoButtonColor = false
    RegisterOpacityTarget(MinusBtn, 0)
    Instance.new("UICorner", MinusBtn).CornerRadius = UDim.new(0, 4)

    local TextBox = Instance.new("TextBox", Frame)
    TextBox.Size = UDim2.fromOffset(34, 24)
    TextBox.Position = UDim2.new(1, -126, 0.5, -12)
    TextBox.BackgroundColor3 = Theme.Surface
    TextBox.BorderSizePixel = 0
    TextBox.ClearTextOnFocus = false
    RegisterOpacityTarget(TextBox, 0)
    TextBox.TextColor3 = Theme.Accent
    TextBox.Font = Enum.Font.GothamBold
    TextBox.TextSize = 11
    TextBox.Text = tostring(defaultVal)
    TextBox.TextXAlignment = Enum.TextXAlignment.Center
    Instance.new("UICorner", TextBox).CornerRadius = UDim.new(0, 4)

    local PlusBtn = Instance.new("TextButton", Frame)
    PlusBtn.Size = UDim2.fromOffset(20, 24)
    PlusBtn.Position = UDim2.new(1, -102, 0.5, -12)
    PlusBtn.BackgroundColor3 = Theme.SurfaceLight
    PlusBtn.Text = "+"
    PlusBtn.TextColor3 = Theme.Text
    PlusBtn.Font = Enum.Font.GothamBold
    PlusBtn.AutoButtonColor = false
    RegisterOpacityTarget(PlusBtn, 0)
    Instance.new("UICorner", PlusBtn).CornerRadius = UDim.new(0, 4)

    local currentValue = defaultVal

    local function updateValue(newVal)
        currentValue = math.clamp(newVal, minVal, maxVal)
        TextBox.Text = tostring(currentValue)
        callbackInput(currentValue)
    end

    MinusBtn.MouseButton1Click:Connect(function() updateValue(currentValue - 1) end)
    PlusBtn.MouseButton1Click:Connect(function() updateValue(currentValue + 1) end)
    
    TextBox.FocusLost:Connect(function()
        local num = tonumber(TextBox.Text)
        if num then updateValue(num) else updateValue(currentValue) end
    end)

    local TButton = Instance.new("TextButton", Frame)
    TButton.Size = UDim2.fromOffset(42, 22)
    TButton.Position = UDim2.new(1, -54, 0.5, -11)
    TButton.BackgroundColor3 = Theme.Muted
    TButton.Text = ""
    TButton.AutoButtonColor = false
    RegisterOpacityTarget(TButton, 0)
    Instance.new("UICorner", TButton).CornerRadius = UDim.new(0, 10)

    local TCircle = Instance.new("Frame", TButton)
    TCircle.Size = UDim2.fromOffset(16, 16)
    TCircle.Position = UDim2.new(0, 3, 0.5, -8)
    TCircle.BackgroundColor3 = Theme.Text
    Instance.new("UICorner", TCircle).CornerRadius = UDim.new(1, 0)

    local active = false
    TButton.MouseButton1Click:Connect(function()
        active = not active
        if active then
            TLabel.TextColor3 = Theme.Text
            TweenService:Create(TCircle, TweenInfo.new(0.16), {Position = UDim2.new(1, -19, 0.5, -8)}):Play()
            TweenService:Create(TButton, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Accent}):Play()
        else
            TLabel.TextColor3 = Theme.TextDim
            TweenService:Create(TCircle, TweenInfo.new(0.16), {Position = UDim2.new(0, 3, 0.5, -8)}):Play()
            TweenService:Create(TButton, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Muted}):Play()
        end
        callbackToggle(active)
    end)
end

local function CreateSection(parent, title, subtitle, bodyHeight)
    bodyHeight = bodyHeight or 130

    local Card = Instance.new("Frame", parent)
    Card.Size = UDim2.new(1, -16, 0, bodyHeight + 46)
    Card.BackgroundColor3 = Theme.Surface
    Card.BorderSizePixel = 0
    Card.ZIndex = 3
    RegisterOpacityTarget(Card, 0)
    Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 8)
    local CardStroke = Instance.new("UIStroke", Card)
    CardStroke.Color = Theme.Border
    CardStroke.Thickness = 1

    local CardHeader = Instance.new("Frame", Card)
    CardHeader.Size = UDim2.new(1, 0, 0, 38)
    CardHeader.BackgroundTransparency = 1
    CardHeader.ZIndex = 4

    local CardTitle = Instance.new("TextLabel", CardHeader)
    CardTitle.Size = UDim2.new(1, -20, 0, 18)
    CardTitle.Position = UDim2.fromOffset(10, 6)
    CardTitle.BackgroundTransparency = 1
    CardTitle.Text = title
    CardTitle.TextColor3 = Theme.Text
    CardTitle.TextSize = 12
    CardTitle.Font = Enum.Font.GothamBold
    CardTitle.TextXAlignment = Enum.TextXAlignment.Left

    local CardSubtitle = Instance.new("TextLabel", CardHeader)
    CardSubtitle.Size = UDim2.new(1, -20, 0, 14)
    CardSubtitle.Position = UDim2.fromOffset(10, 22)
    CardSubtitle.BackgroundTransparency = 1
    CardSubtitle.Text = subtitle or ""
    CardSubtitle.TextColor3 = Theme.TextDim
    CardSubtitle.TextSize = 8
    CardSubtitle.Font = Enum.Font.Gotham
    CardSubtitle.TextXAlignment = Enum.TextXAlignment.Left
    CardSubtitle.TextTruncate = Enum.TextTruncate.AtEnd

    local Body = Instance.new("ScrollingFrame", Card)
    Body.Size = UDim2.new(1, -10, 0, bodyHeight)
    Body.Position = UDim2.fromOffset(5, 40)
    Body.BackgroundTransparency = 1
    Body.BorderSizePixel = 0
    Body.ScrollBarThickness = 2
    Body.ScrollBarImageColor3 = Theme.Accent
    Body.AutomaticCanvasSize = Enum.AutomaticSize.Y
    Body.CanvasSize = UDim2.new(0, 0, 0, 0)
    Body.ScrollingDirection = Enum.ScrollingDirection.Y
    Body.ZIndex = 4

    local BodyLayout = Instance.new("UIListLayout", Body)
    BodyLayout.Padding = UDim.new(0, 5)
    BodyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    local BodyPadding = Instance.new("UIPadding", Body)
    BodyPadding.PaddingTop = UDim.new(0, 3)
    BodyPadding.PaddingBottom = UDim.new(0, 3)
    BodyPadding.PaddingLeft = UDim.new(0, 2)
    BodyPadding.PaddingRight = UDim.new(0, 2)

    return Body
end

local function CreateSliderUI(parent, text, defaultVal, minVal, maxVal, callback)
    local Frame = Instance.new("Frame", parent)
    Frame.Size = UDim2.new(1, -12, 0, 46)
    Frame.BackgroundColor3 = Theme.Row
    Frame.BorderSizePixel = 0
    RegisterOpacityTarget(Frame, 0)
    Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 6)

    local Label = Instance.new("TextLabel", Frame)
    Label.Size = UDim2.new(1, -72, 0, 18)
    Label.Position = UDim2.fromOffset(12, 5)
    Label.BackgroundTransparency = 1
    Label.Text = text
    Label.TextColor3 = Theme.TextDim
    Label.TextSize = 10
    Label.Font = Enum.Font.GothamSemibold
    Label.TextXAlignment = Enum.TextXAlignment.Left

    local ValueLabel = Instance.new("TextLabel", Frame)
    ValueLabel.Size = UDim2.fromOffset(50, 18)
    ValueLabel.Position = UDim2.new(1, -62, 0, 5)
    ValueLabel.BackgroundTransparency = 1
    ValueLabel.TextColor3 = Theme.Accent
    ValueLabel.TextSize = 10
    ValueLabel.Font = Enum.Font.GothamBold
    ValueLabel.TextXAlignment = Enum.TextXAlignment.Right

    local Track = Instance.new("Frame", Frame)
    Track.Size = UDim2.new(1, -24, 0, 5)
    Track.Position = UDim2.fromOffset(12, 32)
    Track.BackgroundColor3 = Theme.Muted
    Track.BorderSizePixel = 0
    Track.Active = true
    RegisterOpacityTarget(Track, 0)
    Instance.new("UICorner", Track).CornerRadius = UDim.new(1, 0)

    local Fill = Instance.new("Frame", Track)
    Fill.Size = UDim2.new(0, 0, 1, 0)
    Fill.BackgroundColor3 = Theme.Accent
    Fill.BorderSizePixel = 0
    RegisterOpacityTarget(Fill, 0)
    Instance.new("UICorner", Fill).CornerRadius = UDim.new(1, 0)

    local Knob = Instance.new("Frame", Track)
    Knob.Size = UDim2.fromOffset(12, 12)
    Knob.AnchorPoint = Vector2.new(0.5, 0.5)
    Knob.Position = UDim2.new(0, 0, 0.5, 0)
    Knob.BackgroundColor3 = Theme.Text
    Knob.BorderSizePixel = 0
    Instance.new("UICorner", Knob).CornerRadius = UDim.new(1, 0)

    local dragging = false
    local function setValue(value)
        local current = math.clamp(value, minVal, maxVal)
        local alpha = (current - minVal) / (maxVal - minVal)
        Fill.Size = UDim2.new(alpha, 0, 1, 0)
        Knob.Position = UDim2.new(alpha, 0, 0.5, 0)
        ValueLabel.Text = string.format("%d%%", math.floor(current + 0.5))
        callback(current)
    end

    local function updateFromInput(input)
        if Track.AbsoluteSize.X <= 0 then return end
        local alpha = (input.Position.X - Track.AbsolutePosition.X) / Track.AbsoluteSize.X
        setValue(minVal + (math.clamp(alpha, 0, 1) * (maxVal - minVal)))
    end

    Track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            updateFromInput(input)
        end
    end)

    Track.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    local changedConnection = UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromInput(input)
        end
    end)

    local endedConnection = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    Frame.AncestryChanged:Connect(function(_, parentObject)
        if not parentObject then
            changedConnection:Disconnect()
            endedConnection:Disconnect()
        end
    end)

    task.defer(function()
        setValue(defaultVal)
    end)

    return Frame
end

local function UnloadUI()
    if isUnloaded then return end
    isUnloaded = true

    -- stop ALL toggles safely
    AutoCollectMoney = false
    AutoClaimPlaytime = false
    AutoRebirth = false
    AutoUpgradeSpeed = false
    AutoUpgradeAllBrainrot = false
    AutoUpgradeSpecificBrainrot = false
    SpeedBypassActive = false
    AutoCollectEgg = false
    autoSellEnabled = false
    AntiAFKEnabled = false
    AntiAFKToken += 1
    if AntiAFKConnection then
        AntiAFKConnection:Disconnect()
        AntiAFKConnection = nil
    end
    HomeTeleportToken += 1
    EventSkipEnabled = false
    EventSkipToken += 1
    DisconnectEventSkipConnections()
    table.clear(EventSkipHandled)
    table.clear(OpacityTargets)
    table.clear(ToggleStateControllers)

    WindowDragging = false
    WindowResizing = false
    WindowResizePositionOrigin = nil
    if WindowTransformConnection then
        WindowTransformConnection:Disconnect()
        WindowTransformConnection = nil
    end
    if WindowInputEndConnection then
        WindowInputEndConnection:Disconnect()
        WindowInputEndConnection = nil
    end

    if _G.FarmBosses then
        for k in pairs(_G.FarmBosses) do
            _G.FarmBosses[k] = false
        end
    end

    -- stop render loop
    if SpeedConnection then
        SpeedConnection:Disconnect()
        SpeedConnection = nil
    end

    -- clear cached tables
    if touched then
        table.clear(touched)
    end

    RestoreBossDetectors()

    if RainConnection then
        RainConnection:Disconnect()
        RainConnection = nil
    end

    -- destroy UI safely
    if ScreenGui and ScreenGui.Parent then
        ScreenGui:Destroy()
    end

    if _G.ZENO_UNLOAD == UnloadUI then
        _G.ZENO_UNLOAD = nil
    end

    print("UI Unloaded Successfully")
end

_G.ZENO_UNLOAD = UnloadUI

-- ================= [ SERVICES / REMOTES ] ================= --
local KnitRF = ReplicatedStorage:WaitForChild("Packages", 5)
if KnitRF then
    KnitRF = KnitRF:WaitForChild("_Index", 5)
    if KnitRF then KnitRF = KnitRF:WaitForChild("sleitnick_knit@1.7.0", 5) end
    if KnitRF then KnitRF = KnitRF:WaitForChild("knit", 5) end
    if KnitRF then KnitRF = KnitRF:WaitForChild("Services", 5) end
end

local function GetRemote(serviceName, remoteName)
    if KnitRF then
        local service = KnitRF:FindFirstChild(serviceName)
        if service then
            local rf = service:FindFirstChild("RF")
            if rf then return rf:FindFirstChild(remoteName) end
        end
    end
    return nil
end

local claimGift = GetRemote("PlaytimeRewardService", "ClaimGift")
local rebirth = GetRemote("RebirthService", "Rebirth")
local upgrade = GetRemote("UpgradesService", "Upgrade")
local redeem = GetRemote("CodesService", "RedeemCode")
local collectEggRemote = GetRemote("EventService", "CollectEgg")


local MainTab = CreateTab("Main")
local function CreateButtonUI(parent, text, callback)
    local Button = Instance.new("TextButton", parent)
    Button.Size = UDim2.new(1, -12, 0, 38)
    Button.BackgroundColor3 = Theme.Row
    Button.BorderSizePixel = 0
    RegisterOpacityTarget(Button, 0)
    Button.Text = text
    Button.TextColor3 = Theme.TextDim
    Button.Font = Enum.Font.GothamBold
    Button.TextSize = 11
    Button.AutoButtonColor = false
    Button.TextTruncate = Enum.TextTruncate.AtEnd

    Instance.new("UICorner", Button).CornerRadius = UDim.new(0, 6)
    local ButtonStroke = Instance.new("UIStroke", Button)
    ButtonStroke.Color = Theme.Border
    ButtonStroke.Thickness = 1

    Button.MouseButton1Click:Connect(function()
        TweenService:Create(Button, TweenInfo.new(0.1), {BackgroundColor3 = Theme.AccentSoft}):Play()
        pcall(callback)
        task.delay(0.18, function()
            if Button and Button.Parent then
                TweenService:Create(Button, TweenInfo.new(0.15), {BackgroundColor3 = Theme.Row}):Play()
            end
        end)
    end)

    return Button
end

local ZoneTab = CreateTab("Zone")
local CollectTab = CreateTab("Collect")
local DetailsTab = CreateTab("Details")
local SellTab = CreateTab("Sell")

local MainMovement = CreateSection(MainTab, "Movement", "Speed and movement helpers", 88)
local MainSafety = CreateSection(MainTab, "Safety", "Stop, prevent, and return controls", 88)
local MainUtility = CreateSection(MainTab, "Utility", "Quick collection actions", 176)
local ZoneBody = CreateSection(ZoneTab, "Boss farming", "Enable one or more available zones", 260)
local CollectBody = CreateSection(CollectTab, "Rewards", "Automatic collection and progression", 126)
local UpgradeBody = CreateSection(CollectTab, "Upgrades", "Movement and brainrot upgrades", 166)
local ActionBody = CreateSection(CollectTab, "Actions", "One-click account actions", 88)
local ConfigBody = CreateSection(DetailsTab, "Configuration", "Script lifecycle controls", 104)
local InfoBody = CreateSection(DetailsTab, "About Zeno", "Current script information", 190)
local SellBody = CreateSection(SellTab, "Inventory", "Sell safely or inspect your tools", 130)

CreateButtonUI(ConfigBody, "UNLOAD SCRIPT", function()
    UnloadUI()
end)

CreateSliderUI(ConfigBody, "Window opacity", 100, 35, 100, ApplyWindowOpacity)

local SellRemote = GetRemote("InventoryService", "SellBrainrot")

local function normalize(str)
    return string.lower(string.gsub(str, "%s+", ""))
end

local ADMIN_BRAINROTS = {
    ["i2perfectini_foxinini"] = true,
    ["dojonini_assassini"] = true,
    ["magiani_tankiani"] = true,
    ["glitchy"] = true,
    ["ulito_bandito"] = true
}

local function stripMutation(name)
    name = normalize(name)

    local mutations = {
        "candy_",
        "gold_",
        "diamond_",
        "void_"
    }

    for _, m in ipairs(mutations) do
        if string.sub(name, 1, #m) == m then
            return string.sub(name, #m + 1)
        end
    end

    return name
end

 local function isAdminBrainrot(tool)
    if tool:GetAttribute("Protected") == true then
        return true
    end

    local baseName = stripMutation(tool.Name)
    return ADMIN_BRAINROTS[baseName] == true
end

local function isValidEntityId(id)
    return id ~= nil and (typeof(id) == "string" or typeof(id) == "number")
end

local function getAllTools()
    local tools = {}

    local character = player.Character
    local backpack = player:FindFirstChild("Backpack")

    if character then
        for _, v in ipairs(character:GetChildren()) do
            table.insert(tools, v)
        end
    end

    if backpack then
        for _, v in ipairs(backpack:GetChildren()) do
            table.insert(tools, v)
        end
    end

    return tools
end

local function SellOnce()
    if not SellRemote then
        warn("SellRemote missing")
        return 0
    end

    local sold = 0

    for _, tool in ipairs(getAllTools()) do
        if tool and tool:IsA("Tool") then
            local protected = tool:GetAttribute("Protected")

            if protected == true or isAdminBrainrot(tool) then
                warn("SKIPPING PROTECTED:", tool.Name)
                continue
            end

            local entityId = tool:GetAttribute("EntityId")

            if isValidEntityId(entityId) then
                local success = pcall(function()
                    SellRemote:InvokeServer(entityId)
                end)

                if success then
                    sold += 1
                end
            end
        end
    end

    return sold
end


CreateToggleUI(SellBody, "💰 Auto Sell Brainrots", function(state)
    autoSellEnabled = state

    if state then
        task.spawn(function()
            while autoSellEnabled do
                local soldThisCycle = SellOnce()

                if soldThisCycle > 0 then
                    lastSoldCount += soldThisCycle
                    print("Cycle Sold:", soldThisCycle, "Total:", lastSoldCount)
                end

                task.wait(1.5)
            end
        end)
    end
end)

CreateButtonUI(SellBody, "💰 Sell Once (Manual)", function()
    local sold = SellOnce()
    print("Manual Sold:", sold or 0)
end)

CreateButtonUI(SellBody, "Debug Tools", function()
    local tools = getAllTools()

    for _, tool in ipairs(tools) do
        print("TOOL FOUND:", tool.Name)
    end
end)

-- ================= [ LOGIC & INTEGRATION ] ================= --

-- [ MAIN TAB ] --

-- 1. Bypass Speed

CreateInputToggleUI(MainMovement, "🔴 Bypass Speed ⚡", 50, 
    function(active)
        SpeedBypassActive = active
        if active then
            task.spawn(function()
                while SpeedBypassActive do
                    pcall(function()
                        local RF = game:GetService("ReplicatedStorage").Packages._Index:FindFirstChild("sleitnick_knit@1.7.0").knit.Services.RunningService.RF
                        RF.StartMove:InvokeServer()
                    end)
                    task.wait(1)
                end
            end)

            SpeedConnection = RunService.RenderStepped:Connect(function(deltaTime)
                pcall(function()
                    local char = player.Character
                    if char then
                        local hrp = char:FindFirstChild("HumanoidRootPart")
                        local hum = char:FindFirstChild("Humanoid")
                        if hrp and hum and hum.MoveDirection.Magnitude > 0 then
                            local boost = (SpeedValue / 10) * (deltaTime * 60)
                            hrp.CFrame = hrp.CFrame + (hum.MoveDirection * boost)
                        end
                    end
                end)
            end)
        else
            if SpeedConnection then
                SpeedConnection:Disconnect()
                SpeedConnection = nil
            end
        end
    end,
    function(value)
        SpeedValue = value
    end
)

-- 2. Prevent Boss (ซ่อนบอส)
CreateToggleUI(MainSafety, "🟢 Prevent Boss  🤖 ", function(active)
    removeDetectors = active
    local folder = workspace:WaitForChild("BossTouchDetectors", 5)
    if folder then
        if removeDetectors then
            storedParts = {}
            for _, obj in ipairs(folder:GetChildren()) do
                table.insert(storedParts, obj)
                obj.Parent = nil
            end
        else
            for _, obj in ipairs(storedParts) do
                if obj then obj.Parent = folder end
            end
            storedParts = {}
        end
    end
end)

-- 3. TP Home
CreateButtonUI(MainSafety, "Teleport Home", function()
    HomeTeleportToken += 1
    local teleportToken = HomeTeleportToken

    -- Hard-stop boss farming, event skipping, and other movement loops first.
    StopAllActivities()

    -- Also update the switches so the UI reflects the hard stop.
    for _, control in ipairs(ZoneControls) do
        SetToggleFrameState(control, false, true)
    end
    SetToggleFrameState(EventSkipControl, false, true)

    local function ReturnToStart()
        if isUnloaded or teleportToken ~= HomeTeleportToken then return end

        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if root then
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            root.CFrame = SPAWN_POS
        end
    end

    -- Retry briefly in case the race/collection teleport overwrites the first move.
    ReturnToStart()
    for _, delayTime in ipairs({0.15, 0.4, 0.8, 1.2}) do
        task.delay(delayTime, ReturnToStart)
    end
end)

-- 4. Auto Collect Egg & Hat 🥚🎩
CreateToggleUI(MainUtility, "🟢 Auto Collect Egg & Hat 🥚🎩 (Fast)", function(active)
    AutoCollectEgg = active
    if active then
        task.spawn(function()
            while AutoCollectEgg do
                task.spawn(function()
                    pcall(function()
                        if collectEggRemote then
                            collectEggRemote:InvokeServer()
                        else
                            game:GetService("ReplicatedStorage").Packages._Index:FindFirstChild("sleitnick_knit@1.7.0").knit.Services.EventService.RF.CollectEgg:InvokeServer()
                        end
                    end)
                    
                    pcall(function()
                        game:GetService("ReplicatedStorage").Packages._Index:FindFirstChild("sleitnick_knit@1.7.0").knit.Services.EventService.RF.CollectHat:InvokeServer()
                    end)
                end)
                task.wait()
            end
        end)
    end
end)

CreateToggleUI(MainUtility, "Anti-AFK (soft input every 45s)", function(active)
    SetAntiAFK(active)
end)

-- [ ZONE TAB ] --

_G.FarmBosses = {}

local function StartBossFarm(zoneName)
    task.spawn(function()

        local modelsFolder = workspace:WaitForChild("RunningModels")
        local zonesFolder = workspace:WaitForChild("CollectZones")
        local target = zonesFolder:FindFirstChild(zoneName)
        if not target then return end

        while not ShouldStop(zoneName) do
            pcall(function()

                if not _G.FarmBosses[zoneName] then return end

                local char = player.Character or player.CharacterAdded:Wait()
                local root = char:WaitForChild("HumanoidRootPart", 5)
                local humanoid = char:WaitForChild("Humanoid", 5)

                if not root or not humanoid then return end

                -- STEP 1: base setup
                root.CFrame = CFrame.new(715, 39, -2122)
                task.wait(0.2)

                humanoid:MoveTo(Vector3.new(710, 39, -2122))

                -- STEP 2: replication buffer scan (IMPORTANT RESTORE)
                local ownedModel = nil
                local t = 0

                while t < 6 and not ownedModel do
                    for _, obj in ipairs(modelsFolder:GetChildren()) do
                        if obj:IsA("Model") and obj:GetAttribute("OwnerId") == player.UserId then
                            ownedModel = obj
                            break
                        end
                    end

                    task.wait(0.25)
                    t += 0.25
                end

                if not ownedModel then return end

                if not _G.FarmBosses[zoneName] then return end

                -- STEP 3: main action
                if ownedModel.PrimaryPart then
                    ownedModel:SetPrimaryPartCFrame(target.CFrame)
                else
                    local part = ownedModel:FindFirstChildWhichIsA("BasePart")
                    if part then part.CFrame = target.CFrame end
                end

                task.wait(0.5)

                -- STEP 4: finish drop
                if ownedModel.Parent == modelsFolder then
                    local cf = target.CFrame * CFrame.new(0, -5, 0)

                    if ownedModel.PrimaryPart then
                        ownedModel:SetPrimaryPartCFrame(cf)
                    else
                        local part = ownedModel:FindFirstChildWhichIsA("BasePart")
                        if part then part.CFrame = cf end
                    end
                end

                -- STEP 5: wait until cleared (safe sync)
                while ownedModel
                    and ownedModel.Parent == modelsFolder
                    and _G.FarmBosses[zoneName] do
                    task.wait(0.1)
                end

                -- STEP 6: character sync (KEEP THIS STABILITY POINT)
                local oldChar = player.Character
                repeat task.wait(0.2)
                until not _G.FarmBosses[zoneName]
                    or player.Character ~= oldChar

                task.wait(0.3)

                -- STEP 7: return
                local newRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                if newRoot then
                    newRoot.CFrame = CFrame.new(737, 39, -2118)
                end

                -- small cooldown (NOT 2.1s anymore)
                task.wait(0.8)

            end)
        end
    end)
end

local function GetBossZones()
    local zonesFolder = workspace:FindFirstChild("CollectZones")
    if not zonesFolder then return {} end

    local zones = {}

    for _, z in ipairs(zonesFolder:GetChildren()) do
        if z:IsA("BasePart") or z:IsA("Model") then
            table.insert(zones, z.Name)
        end
    end

    table.sort(zones)
    return zones
end

local function UnregisterOpacityTree(root)
    for index = #OpacityTargets, 1, -1 do
        local object = OpacityTargets[index].Object
        if object == root or (object and object:IsDescendantOf(root)) then
            table.remove(OpacityTargets, index)
        end
    end
end

local function CreateBossUI()
    for _, control in ipairs(ZoneControls) do
        if control and control.Parent then
            UnregisterOpacityTree(control)
            control:Destroy()
        end
    end
    table.clear(ZoneControls)

    local zones = GetBossZones()
    local availableZones = {}
    for _, zoneName in ipairs(zones) do
        availableZones[zoneName] = true
    end

    if _G.FarmBosses then
        for zoneName in pairs(_G.FarmBosses) do
            if not availableZones[zoneName] then
                _G.FarmBosses[zoneName] = false
            end
        end
    end

    for _, zoneName in ipairs(zones) do
        local control = CreateToggleUI(ZoneBody, "🟢 Auto Boss " .. zoneName, function(active)
            _G.FarmBosses[zoneName] = active

            if active then
                -- A deliberate zone toggle is the manual way to leave the home safety lock.
                ForceHome = false
                StartBossFarm(zoneName)
            end
        end, _G.FarmBosses[zoneName] == true)
        table.insert(ZoneControls, control)
    end
end

CreateButtonUI(ZoneBody, "REFRESH ZONES", function()
    CreateBossUI()
end)

CreateBossUI()

-- ================= [ EVENT SKIPPER ] ================= --
local EVENT_SKIP_TOKENS = {
    "brainrotfrenzy",
    "worldcup",
    "robot",
    "sewerbase",
    "devilsbase",
    "alienevent",
    "luckybird",
    "clawmachine",
    "clawmachines",
    "basketball",
    "zeusbase",
    "miner",
    "1x1x1x1",
    "prevatic",
    "prevalic"
}

local function NormalizeEventText(value)
    local text = string.lower(tostring(value or ""))
    return (text:gsub("[^%w]", ""))
end

local function MatchesSkippedEvent(value)
    local normalized = NormalizeEventText(value)
    if normalized == "" then return false end

    for _, token in ipairs(EVENT_SKIP_TOKENS) do
        if normalized == token or string.find(normalized, token, 1, true) then
            return true
        end
    end

    return false
end

local function IsVisibleGuiObject(object)
    local current = object
    while current and current ~= workspace do
        if current:IsA("GuiObject") and not current.Visible then
            return false
        end
        current = current.Parent
    end
    return true
end

local function IsSkippedEventObject(object)
    if not object or not object.Parent then return false end
    if MatchesSkippedEvent(object.Name) then
        return not object:IsA("GuiObject") or IsVisibleGuiObject(object)
    end

    local eventName = object:GetAttribute("EventName")
    if eventName and MatchesSkippedEvent(eventName) then
        return not object:IsA("GuiObject") or IsVisibleGuiObject(object)
    end

    if object:IsA("TextLabel") or object:IsA("TextButton") then
        return MatchesSkippedEvent(object.Text) and IsVisibleGuiObject(object)
    end

    return false
end

local function GetEventKey(object)
    return object:FindFirstAncestorOfClass("Model") or object
end

local function GetZoneCFrame(zone)
    if zone:IsA("BasePart") then
        return zone.CFrame
    elseif zone:IsA("Model") then
        return zone:GetPivot()
    end
    return nil
end

local function GetPreferredZoneName()
    local zones = GetBossZones()

    if _G.FarmBosses then
        for _, zoneName in ipairs(zones) do
            if _G.FarmBosses[zoneName] then
                return zoneName
            end
        end
    end

    return zones[1]
end

local function TeleportToPreferredZone()
    local zoneName = GetPreferredZoneName()
    local zonesFolder = workspace:FindFirstChild("CollectZones")
    local zone = zonesFolder and zoneName and zonesFolder:FindFirstChild(zoneName)
    local zoneCFrame = zone and GetZoneCFrame(zone)

    if not zoneCFrame then return nil end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if root then
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        root.CFrame = zoneCFrame * CFrame.new(0, 3, 0)
    end

    return zoneName
end

local function SkipDetectedEvent(eventObject)
    if not EventSkipEnabled or not eventObject then return end

    EventSkipHandled[eventObject] = true
    local zoneName = GetPreferredZoneName()

    -- If no boss zone is running, start the first available zone automatically.
    if zoneName and _G.FarmBosses and not _G.FarmBosses[zoneName] then
        _G.FarmBosses[zoneName] = true
        StartBossFarm(zoneName)
    end

    -- Ignore the event by returning to the active/first collection zone.
    TeleportToPreferredZone()
end

local function IsEventCandidate(object)
    return object:IsA("Model")
        or object:IsA("Folder")
        or object:IsA("BasePart")
        or object:IsA("GuiObject")
        or object:IsA("ValueBase")
end

local function QueueSkippedEvent(object, token)
    if not EventSkipEnabled or token ~= EventSkipToken then return end
    if not object or not object.Parent or not IsEventCandidate(object) then return end
    if not IsSkippedEventObject(object) then return end

    local key = GetEventKey(object)
    if EventSkipHandled[key] then return end

    task.defer(function()
        if EventSkipEnabled
            and token == EventSkipToken
            and key
            and key.Parent
            and not EventSkipHandled[key] then
            SkipDetectedEvent(key)
        end
    end)
end

local function ScanExistingEvents(root, token)
    local pending = root:GetChildren()
    local checked = 0

    while #pending > 0 and EventSkipEnabled and token == EventSkipToken do
        local object = pending[#pending]
        pending[#pending] = nil

        if IsEventCandidate(object) and IsSkippedEventObject(object) then
            local key = GetEventKey(object)
            if not EventSkipHandled[key] then
                SkipDetectedEvent(key)
                return
            end
        end

        for _, child in ipairs(object:GetChildren()) do
            table.insert(pending, child)
        end

        checked += 1
        if checked % 100 == 0 then
            task.wait()
        end
    end
end

local function StartEventSkipper()
    EventSkipToken += 1
    local token = EventSkipToken

    DisconnectEventSkipConnections()

    EventSkipConnection = workspace.DescendantAdded:Connect(function(object)
        QueueSkippedEvent(object, token)
    end)

    EventSkipGuiConnection = PlayerGui.DescendantAdded:Connect(function(object)
        QueueSkippedEvent(object, token)
    end)

    -- Check objects that already exist once, yielding between chunks. After
    -- this, new events are handled by DescendantAdded instead of rescanning
    -- the entire workspace every half second.
    task.spawn(function()
        ScanExistingEvents(workspace, token)
        if EventSkipEnabled and token == EventSkipToken then
            ScanExistingEvents(PlayerGui, token)
        end
    end)
end

EventSkipControl = CreateToggleUI(MainUtility, "Event Skipper / Zone Lock", function(active)
    EventSkipEnabled = active
    EventSkipToken += 1
    table.clear(EventSkipHandled)

    DisconnectEventSkipConnections()

    if active then
        ForceHome = false
        StartEventSkipper()
    end
end)

-- [ COLLECT TAB ] --

local function GetMyPlot()
    local plots = workspace:FindFirstChild("Plots")
    if not plots then return nil end
    for _, plot in ipairs(plots:GetChildren()) do
        if plot:GetAttribute("OwnerId") == player.UserId then return plot end
        if plot:FindFirstChild(player.Name .. "_FloatingPlotSign", true) then return plot end
    end
    return nil
end


CreateToggleUI(CollectBody, "🟢 Auto Collect Money 💸", function(active)
    AutoCollectMoney = active

    if active then
        task.spawn(function()

            local function getHRP()
                local char = player.Character
                return char and char:FindFirstChild("HumanoidRootPart")
            end

            while AutoCollectMoney do
                local hrp = getHRP()
                local searchArea = GetMyPlot() or workspace:FindFirstChild("Plots")

                if hrp and searchArea then

                    for _, obj in ipairs(searchArea:GetDescendants()) do
                        if not AutoCollectMoney then break end

                        -- reset cache slowly (prevents memory buildup)
                        if math.random(1, 200) == 1 then
                            touched = {}
                        end

                        if obj:IsA("TextLabel") or obj:IsA("TextButton") then
                            if obj.Text and obj.Text:find("%$") then

                                local gui =
                                    obj:FindFirstAncestorWhichIsA("SurfaceGui")
                                    or obj:FindFirstAncestorWhichIsA("BillboardGui")

                                local part = gui and gui.Parent
                                if part and part:IsA("BasePart") and not touched[part] then
                                    touched[part] = true

                                    if firetouchinterest then
                                        firetouchinterest(hrp, part, 0)
                                        task.wait()
                                        firetouchinterest(hrp, part, 1)
                                    else
                                        hrp.CFrame = part.CFrame * CFrame.new(0, 2, 0)
                                    end
                                end
                            end
                        end
                    end
                end

                task.wait(1.2)
            end
        end)
    end
end)

CreateToggleUI(CollectBody, "🟢 Auto Ready 🎁", function(active)
    AutoClaimPlaytime = active
    if active and claimGift then
        local myToken = JobToken
        task.spawn(function()
            while AutoClaimPlaytime do
                for i = 1, 12 do
                    if not AutoClaimPlaytime then break end
                    pcall(function() claimGift:InvokeServer(i) end)
                    if JobToken ~= myToken then return end
                    task.wait(0.05)
                end
                task.wait(5)
            end
        end)
    end
end)

CreateToggleUI(CollectBody, "🟢 Auto Rebirth ♻️", function(active)
    AutoRebirth = active
    if active and rebirth then
        task.spawn(function()
            while AutoRebirth do
                pcall(function() rebirth:InvokeServer() end)
                task.wait(1)
            end
        end)
    end
end)

CreateToggleUI(UpgradeBody, "🟢 Auto Upgrade Speed  👟", function(active)
    AutoUpgradeSpeed = active
    if active and upgrade then
        task.spawn(function()
            while AutoUpgradeSpeed do
                pcall(function() upgrade:InvokeServer("MovementSpeed", 1) end)
                task.wait(1)
            end
        end)
    end
end)

local function FireUpgradeBrainrot(id)
    pcall(function()
        local args = { [1] = tostring(id) }
        game:GetService("ReplicatedStorage").Packages._Index:FindFirstChild("sleitnick_knit@1.7.0").knit.Services.ContainerService.RF.UpgradeBrainrot:InvokeServer(unpack(args))
    end)
end

CreateToggleUI(UpgradeBody, "🟢 Auto Upgrade All Brainrot 🧠", function(active)
    AutoUpgradeAllBrainrot = active
    if active then
        task.spawn(function()
            while AutoUpgradeAllBrainrot do
                for i = 1, 30 do
                    if not AutoUpgradeAllBrainrot then break end
                    FireUpgradeBrainrot(i)
                    task.wait(0.1) 
                end
                task.wait(0.5)
            end
        end)
    end
end)


CreateStepperToggleUI(UpgradeBody, "🟢 Auto Upgrade Specific 🧠", 1, 1, 30,
function(active)
AutoUpgradeSpecificBrainrot = active
if active then
task.spawn(function()
while AutoUpgradeSpecificBrainrot do
FireUpgradeBrainrot(SpecificBrainrotID)
task.wait(0.01)
end
end)
end
end,
function(value)
SpecificBrainrotID = value
    end
)

CreateButtonUI(ActionBody, "🟢 Redeem All Code 🎁 ", function()
    if redeem then
        local codes = {"release", "lucky", "block", "free", "update", "gems"}
        task.spawn(function()
            for _, code in ipairs(codes) do
                pcall(function() redeem:InvokeServer(code) end)
                task.wait(0.3)
            end
        end)
    end
end)

-- ================= [ DETAILS TAB ] ================= --
local function CreateDetailText(txt, parent)
    local l = Instance.new("TextLabel", parent)
    l.Size = UDim2.new(1, -12, 0, 24)
    l.BackgroundTransparency = 1
    l.Text = txt
    l.TextColor3 = Theme.TextDim
    l.TextSize = 10
    l.Font = Enum.Font.GothamSemibold
    l.TextXAlignment = Enum.TextXAlignment.Left
end

CreateDetailText("Be a Lucky Block", InfoBody)
CreateDetailText("🌿 by Zephyr", InfoBody)
CreateDetailText("👍 Like and follow", InfoBody)
CreateDetailText("▶️ YouTube Arkin", InfoBody)
CreateDetailText("🟢 It works", InfoBody)
CreateDetailText("🟠 Waiting for update.", InfoBody)
CreateDetailText("🔴 It doesn't work.", InfoBody)

-- เปิดหน้าแรกเริ่มต้น
Tabs[1].Page.Visible = true
Tabs[1].Btn.BackgroundColor3 = Theme.AccentSoft
Tabs[1].Label.TextColor3 = Theme.Text
Tabs[1].Icon.TextColor3 = Theme.Accent

local function ToggleDashboard()
    Main.Visible = not Main.Visible
end

HideButton.MouseButton1Click:Connect(function()
    ToggleDashboard()
end)

toggleBtn.MouseButton1Click:Connect(function()
    ToggleDashboard()
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.Insert then
        ToggleDashboard()
    end
end)
