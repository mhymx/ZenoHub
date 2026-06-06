-- [[ 1. SETUP & CORE VARIABLES ]] --
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local PlayerGui = player:WaitForChild("PlayerGui")
local SafeParent = (pcall(function() return gethui() end) and gethui()) or PlayerGui
local isUnloaded = false
local JobToken = 0
local function ShouldStop(zoneName)
    return ForceHome or not (_G.FarmBosses and _G.FarmBosses[zoneName])
end

local function StopAllActivities()
    ForceHome = true
    JobToken += 1

    -- stop boss farms
    for k in pairs(_G.FarmBosses) do
        _G.FarmBosses[k] = false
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
    Background = Color3.fromRGB(5, 5, 8),
    Surface = Color3.fromRGB(15, 15, 20),
    SurfaceLight = Color3.fromRGB(25, 25, 35),
    Accent = Color3.fromRGB(4, 203, 41),
    Text = Color3.fromRGB(255, 255, 255),
    TextDim = Color3.fromRGB(150, 150, 150),
    Success = Color3.fromRGB(4, 203, 41)
}

-- [[ 2. UI CREATION ]] --
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ZENO_LUCKY_HUB"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 9999
ScreenGui.Parent = SafeParent

-- [ ปุ่มเปิด/ปิด รูปโลโก้ ]
local toggleBtn = Instance.new("ImageButton", ScreenGui)
toggleBtn.Size = UDim2.new(0, 50, 0, 50)
toggleBtn.Position = UDim2.new(0, 15, 0, 150)
toggleBtn.BackgroundColor3 = Theme.Surface
toggleBtn.Image = "rbxthumb://type=Asset&id=117149073945265&w=150&h=150"
toggleBtn.Draggable = true
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0.5, 0)
local btnStroke = Instance.new("UIStroke", toggleBtn)
btnStroke.Thickness = 2
btnStroke.Color = Theme.Accent

-- [ หน้าต่างหลัก ]
local Main = Instance.new("Frame", ScreenGui)
Main.Size = UDim2.new(0, 340, 0, 380)
Main.Position = UDim2.new(0.5, -170, 0.5, -190)
Main.BackgroundColor3 = Theme.Background
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Active = true
Main.Draggable = true
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)

local BgImage = Instance.new("ImageLabel", Main)
BgImage.Size = UDim2.new(1, 0, 1, 0)
BgImage.BackgroundTransparency = 1
BgImage.Image = "rbxassetid://10734950059"
BgImage.ImageColor3 = Color3.fromRGB(50, 40, 10)
BgImage.ImageTransparency = 0.85
BgImage.ScaleType = Enum.ScaleType.Crop

-- [ เอฟเฟกต์ฝนตก ]
local RainContainer = Instance.new("Frame", Main)
RainContainer.Size = UDim2.new(1, 0, 1, 0)
RainContainer.BackgroundTransparency = 1
RainContainer.ZIndex = 1
local RainDrops = {}
for i = 1, 20 do
    local drop = Instance.new("Frame", RainContainer)
    drop.Size = UDim2.new(0, 1, 0, math.random(10, 25))
    drop.Position = UDim2.new(math.random(), 0, -0.1, 0)
    drop.BackgroundColor3 = Theme.Accent 
    drop.BackgroundTransparency = 0.7
    drop.BorderSizePixel = 0
    drop.ZIndex = 2
    table.insert(RainDrops, {Object = drop, Speed = math.random(15, 35) / 100})
end
RunService.RenderStepped:Connect(function()
    for _, drop in pairs(RainDrops) do
        local cp = drop.Object.Position
        drop.Object.Position = UDim2.new(cp.X.Scale, 0, cp.Y.Scale + drop.Speed, 0)
        if drop.Object.Position.Y.Scale > 1.1 then
            drop.Object.Position = UDim2.new(math.random(), 0, -0.1, 0)
        end
    end
end)

-- [ TopBar ]
local TopBar = Instance.new("Frame", Main)
TopBar.Size = UDim2.new(1, 0, 0, 50)
TopBar.BackgroundColor3 = Theme.Surface
TopBar.BorderSizePixel = 0
TopBar.ZIndex = 10

local Logo = Instance.new("ImageLabel", TopBar)
Logo.Size = UDim2.new(0, 36, 0, 36)
Logo.Position = UDim2.new(0, 10, 0.5, -18)
Logo.BackgroundTransparency = 1
Logo.Image = "rbxthumb://type=Asset&id=117149073945265&w=150&h=150"
Logo.ScaleType = Enum.ScaleType.Fit
Logo.ZIndex = 11
Instance.new("UICorner", Logo).CornerRadius = UDim.new(0.2, 0)

local Title = Instance.new("TextLabel", TopBar) 
Title.Size = UDim2.new(0, 160, 0, 22) 
Title.Position = UDim2.new(0, 52, 0, 5) 
Title.BackgroundTransparency = 1 
Title.Text = "ZENO HUB" 
Title.TextColor3 = Theme.Text 
Title.TextSize = 18 
Title.Font = Enum.Font.GothamBold 
Title.TextXAlignment = Enum.TextXAlignment.Left 
Title.ZIndex = 11 

local Subtitle = Instance.new("TextLabel", TopBar) 
Subtitle.Size = UDim2.new(0, 160, 0, 16) 
Subtitle.Position = UDim2.new(0, 52, 0, 26) 
Subtitle.BackgroundTransparency = 1 
Subtitle.Text = "Be a Lucky Block" 
Subtitle.TextColor3 = Theme.Accent 
Subtitle.TextSize = 10 
Subtitle.Font = Enum.Font.GothamSemibold 
Subtitle.TextXAlignment = Enum.TextXAlignment.Left 
Subtitle.ZIndex = 11 

-- [ Tabs ]
local TabContainer = Instance.new("Frame", Main)
TabContainer.Size = UDim2.new(1, -16, 0, 36)
TabContainer.Position = UDim2.new(0, 8, 0, 56)
TabContainer.BackgroundColor3 = Theme.Surface
Instance.new("UICorner", TabContainer).CornerRadius = UDim.new(0, 8)
local TabLayout = Instance.new("UIListLayout", TabContainer)
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
TabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
TabLayout.Padding = UDim.new(0, 4)

local Content = Instance.new("Frame", Main)
Content.Size = UDim2.new(1, -16, 1, -110)
Content.Position = UDim2.new(0, 8, 0, 98)
Content.BackgroundColor3 = Theme.Surface
Content.ClipsDescendants = true
Instance.new("UICorner", Content).CornerRadius = UDim.new(0, 10)

local Tabs = {}
local function CreateTab(name)
    local Btn = Instance.new("TextButton", TabContainer)
    Btn.Size = UDim2.new(0, 75, 0, 28) 
    Btn.BackgroundColor3 = Theme.SurfaceLight
    Btn.Text = name
    Btn.TextColor3 = Theme.TextDim
    Btn.TextSize = 10 
    Btn.Font = Enum.Font.GothamBold
    Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 6)
    local Page = Instance.new("ScrollingFrame", Content)
    Page.Name = name .. "Page"
    Page.Size = UDim2.new(1, 0, 1, 0)
    Page.BackgroundTransparency = 1
    Page.ScrollBarThickness = 2
    Page.ScrollBarImageColor3 = Theme.Accent
    Page.Visible = false
    local PL = Instance.new("UIListLayout", Page)
    PL.Padding = UDim.new(0, 6)
    PL.HorizontalAlignment = Enum.HorizontalAlignment.Center
    local PP = Instance.new("UIPadding", Page)
    PP.PaddingTop = UDim.new(0, 8)
    PP.PaddingBottom = UDim.new(0, 8)
    table.insert(Tabs, {Btn = Btn, Page = Page})
    Btn.MouseButton1Click:Connect(function()
        for _, t in pairs(Tabs) do
            t.Page.Visible = false
            TweenService:Create(t.Btn, TweenInfo.new(0.2), {BackgroundColor3 = Theme.SurfaceLight, TextColor3 = Theme.TextDim}):Play()
        end
        Page.Visible = true
        TweenService:Create(Btn, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Accent, TextColor3 = Color3.new(0,0,0)}):Play()
    end)
    return Page
end

-- ================= [ UI HELPER FUNCTIONS ] ================= --

local function CreateToggleUI(parent, text, callback)
    local ToggleFrame = Instance.new("Frame", parent)
    ToggleFrame.Size = UDim2.new(1, -20, 0, 40)
    ToggleFrame.BackgroundColor3 = Theme.SurfaceLight
    Instance.new("UICorner", ToggleFrame).CornerRadius = UDim.new(0, 6)

    local TLabel = Instance.new("TextLabel", ToggleFrame)
    TLabel.Size = UDim2.new(1, -60, 1, 0)
    TLabel.Position = UDim2.new(0, 10, 0, 0)
    TLabel.BackgroundTransparency = 1
    TLabel.Text = text
    TLabel.TextColor3 = Theme.Text
    TLabel.Font = Enum.Font.GothamSemibold
    TLabel.TextSize = 12
    TLabel.TextXAlignment = Enum.TextXAlignment.Left

    local TButton = Instance.new("TextButton", ToggleFrame)
    TButton.Size = UDim2.new(0, 40, 0, 20)
    TButton.Position = UDim2.new(1, -50, 0.5, -10)
    TButton.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    TButton.Text = ""
    Instance.new("UICorner", TButton).CornerRadius = UDim.new(0, 10)

    local TCircle = Instance.new("Frame", TButton)
    TCircle.Size = UDim2.new(0, 16, 0, 16)
    TCircle.Position = UDim2.new(0, 2, 0.5, -8)
    TCircle.BackgroundColor3 = Theme.Text
    Instance.new("UICorner", TCircle).CornerRadius = UDim.new(1, 0)

    local active = false
    TButton.MouseButton1Click:Connect(function()
        active = not active
        if active then
            TweenService:Create(TCircle, TweenInfo.new(0.2), {Position = UDim2.new(1, -18, 0.5, -8)}):Play()
            TweenService:Create(TButton, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Accent}):Play()
        else
            TweenService:Create(TCircle, TweenInfo.new(0.2), {Position = UDim2.new(0, 2, 0.5, -8)}):Play()
            TweenService:Create(TButton, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(50, 50, 50)}):Play()
        end
        callback(active)
    end)
end

local function CreateInputToggleUI(parent, text, defaultVal, callbackToggle, callbackInput)
    local Frame = Instance.new("Frame", parent)
    Frame.Size = UDim2.new(1, -20, 0, 40)
    Frame.BackgroundColor3 = Theme.SurfaceLight
    Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 6)

    local TLabel = Instance.new("TextLabel", Frame)
    TLabel.Size = UDim2.new(0.4, 0, 1, 0)
    TLabel.Position = UDim2.new(0, 10, 0, 0)
    TLabel.BackgroundTransparency = 1
    TLabel.Text = text
    TLabel.TextColor3 = Theme.Text
    TLabel.Font = Enum.Font.GothamSemibold
    TLabel.TextSize = 12
    TLabel.TextXAlignment = Enum.TextXAlignment.Left

    local TextBox = Instance.new("TextBox", Frame)
    TextBox.Size = UDim2.new(0, 50, 0, 24)
    TextBox.Position = UDim2.new(1, -110, 0.5, -12)
    TextBox.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
    TextBox.TextColor3 = Theme.Success
    TextBox.Font = Enum.Font.GothamBold
    TextBox.TextSize = 12
    TextBox.Text = tostring(defaultVal)
    Instance.new("UICorner", TextBox).CornerRadius = UDim.new(0, 4)

    TextBox.FocusLost:Connect(function()
        local num = tonumber(TextBox.Text)
        if num then
            num = math.clamp(num, 1, 1000)
            TextBox.Text = tostring(num)
            callbackInput(num)
        else
            TextBox.Text = tostring(defaultVal)
        end
    end)

    local TButton = Instance.new("TextButton", Frame)
    TButton.Size = UDim2.new(0, 40, 0, 20)
    TButton.Position = UDim2.new(1, -50, 0.5, -10)
    TButton.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    TButton.Text = ""
    Instance.new("UICorner", TButton).CornerRadius = UDim.new(0, 10)

    local TCircle = Instance.new("Frame", TButton)
    TCircle.Size = UDim2.new(0, 16, 0, 16)
    TCircle.Position = UDim2.new(0, 2, 0.5, -8)
    TCircle.BackgroundColor3 = Theme.Text
    Instance.new("UICorner", TCircle).CornerRadius = UDim.new(1, 0)

    local active = false
    TButton.MouseButton1Click:Connect(function()
        active = not active
        if active then
            TweenService:Create(TCircle, TweenInfo.new(0.2), {Position = UDim2.new(1, -18, 0.5, -8)}):Play()
            TweenService:Create(TButton, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Accent}):Play()
        else
            TweenService:Create(TCircle, TweenInfo.new(0.2), {Position = UDim2.new(0, 2, 0.5, -8)}):Play()
            TweenService:Create(TButton, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(50, 50, 50)}):Play()
        end
        callbackToggle(active)
    end)
end

local function CreateStepperToggleUI(parent, text, defaultVal, minVal, maxVal, callbackToggle, callbackInput)
    local Frame = Instance.new("Frame", parent)
    Frame.Size = UDim2.new(1, -20, 0, 40)
    Frame.BackgroundColor3 = Theme.SurfaceLight
    Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 6)

    local TLabel = Instance.new("TextLabel", Frame)
    TLabel.Size = UDim2.new(0.4, 0, 1, 0)
    TLabel.Position = UDim2.new(0, 10, 0, 0)
    TLabel.BackgroundTransparency = 1
    TLabel.Text = text
    TLabel.TextColor3 = Theme.Text
    TLabel.Font = Enum.Font.GothamSemibold
    TLabel.TextSize = 12
    TLabel.TextXAlignment = Enum.TextXAlignment.Left

    local MinusBtn = Instance.new("TextButton", Frame)
    MinusBtn.Size = UDim2.new(0, 20, 0, 24)
    MinusBtn.Position = UDim2.new(1, -135, 0.5, -12)
    MinusBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    MinusBtn.Text = "-"
    MinusBtn.TextColor3 = Theme.Text
    MinusBtn.Font = Enum.Font.GothamBold
    Instance.new("UICorner", MinusBtn).CornerRadius = UDim.new(0, 4)

    local TextBox = Instance.new("TextBox", Frame)
    TextBox.Size = UDim2.new(0, 30, 0, 24)
    TextBox.Position = UDim2.new(1, -110, 0.5, -12)
    TextBox.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
    TextBox.TextColor3 = Theme.Success
    TextBox.Font = Enum.Font.GothamBold
    TextBox.TextSize = 12
    TextBox.Text = tostring(defaultVal)
    Instance.new("UICorner", TextBox).CornerRadius = UDim.new(0, 4)

    local PlusBtn = Instance.new("TextButton", Frame)
    PlusBtn.Size = UDim2.new(0, 20, 0, 24)
    PlusBtn.Position = UDim2.new(1, -75, 0.5, -12)
    PlusBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    PlusBtn.Text = "+"
    PlusBtn.TextColor3 = Theme.Text
    PlusBtn.Font = Enum.Font.GothamBold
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
    TButton.Size = UDim2.new(0, 40, 0, 20)
    TButton.Position = UDim2.new(1, -50, 0.5, -10)
    TButton.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    TButton.Text = ""
    Instance.new("UICorner", TButton).CornerRadius = UDim.new(0, 10)

    local TCircle = Instance.new("Frame", TButton)
    TCircle.Size = UDim2.new(0, 16, 0, 16)
    TCircle.Position = UDim2.new(0, 2, 0.5, -8)
    TCircle.BackgroundColor3 = Theme.Text
    Instance.new("UICorner", TCircle).CornerRadius = UDim.new(1, 0)

    local active = false
    TButton.MouseButton1Click:Connect(function()
        active = not active
        if active then
            TweenService:Create(TCircle, TweenInfo.new(0.2), {Position = UDim2.new(1, -18, 0.5, -8)}):Play()
            TweenService:Create(TButton, TweenInfo.new(0.2), {BackgroundColor3 = Theme.Accent}):Play()
        else
            TweenService:Create(TCircle, TweenInfo.new(0.2), {Position = UDim2.new(0, 2, 0.5, -8)}):Play()
            TweenService:Create(TButton, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(50, 50, 50)}):Play()
        end
        callbackToggle(active)
    end)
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
    removeDetectors = false
    AutoCollectEgg = false
    autoSellEnabled = false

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

    if RainConnection then
        RainConnection:Disconnect()
        RainConnection = nil
    end

    -- destroy UI safely
    if ScreenGui and ScreenGui.Parent then
        ScreenGui:Destroy()
    end

    print("UI Unloaded Successfully")
end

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
    Button.Size = UDim2.new(1, -20, 0, 40)
    Button.BackgroundColor3 = Theme.SurfaceLight
    Button.Text = text
    Button.TextColor3 = Theme.Text
    Button.Font = Enum.Font.GothamBold
    Button.TextSize = 12

    Instance.new("UICorner", Button).CornerRadius = UDim.new(0, 6)

    Button.MouseButton1Click:Connect(function()
        pcall(callback)
    end)

    return Button
end

CreateButtonUI(MainTab, "🛑 UNLOAD SCRIPT", function()
    UnloadUI()
end)
local ZoneTab = CreateTab("Zone")
local CollectTab = CreateTab("Collect")
local DetailsTab = CreateTab("Details")
local SellTab = CreateTab("Sell")

local player = Players.LocalPlayer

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

local autoSellEnabled = false
local lastSoldCount = 0

CreateToggleUI(SellTab, "💰 Auto Sell Brainrots", function(state)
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

CreateButtonUI(SellTab, "💰 Sell Once (Manual)", function()
    local sold = SellOnce()
    print("Manual Sold:", sold or 0)
end)

CreateButtonUI(SellTab, "Debug Tools", function()
    local tools = getAllTools()

    for _, tool in ipairs(tools) do
        print("TOOL FOUND:", tool.Name)
    end
end)

-- ================= [ LOGIC & INTEGRATION ] ================= --

-- [ MAIN TAB ] --

-- 1. Bypass Speed
local SpeedValue = 50
local SpeedBypassActive = false
local SpeedConnection

CreateInputToggleUI(MainTab, "🔴 Bypass Speed ⚡", 50, 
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
local removeDetectors = false
local storedParts = {}
CreateToggleUI(MainTab, "🟢 Prevent Boss  🤖 ", function(active)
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
CreateButtonUI(MainTab, "Teleport Home", function()
    -- HARD CANCEL EVERYTHING
    StopAllActivities()

    -- increment token AGAIN to invalidate any mid-loop execution
    JobToken += 1
    local myToken = JobToken

    task.wait(0.1)

    -- teleport
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        hrp.CFrame = SPAWN_POS
    end

    -- DO NOT reset ForceHome
    -- DO NOT restart systems automatically

    -- safety watcher (optional but recommended)
    task.spawn(function()
        task.wait(1)

        -- if something restarted, kill it again
        if myToken ~= JobToken then return end
        StopAllActivities()
    end)
end)

-- 4. Auto Collect Egg & Hat 🥚🎩
local AutoCollectEgg = false
CreateToggleUI(MainTab, "🟢 Auto Collect Egg & Hat 🥚🎩 (Fast)", function(active)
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

-- [ ZONE TAB ] --

_G.FarmBosses = {}

local function StartBossFarm(zoneName)
    task.spawn(function()

        local modelsFolder = workspace:WaitForChild("RunningModels")
        local zonesFolder = workspace:WaitForChild("CollectZones")
        local target = zonesFolder:WaitForChild(zoneName)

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

local function CreateBossUI()
    local zones = GetBossZones()

    for _, zoneName in ipairs(zones) do
        CreateToggleUI(ZoneTab, "🟢 Auto Boss " .. zoneName, function(active)
            _G.FarmBosses[zoneName] = active

            if active then
                StartBossFarm(zoneName)
            end
        end)
    end
end

CreateBossUI()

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

local function CreateBossUI()

    local zones = GetBossZones()

    for _, zoneName in ipairs(zones) do
        CreateToggleUI(ZoneTab, "🟢 Auto Boss " .. zoneName, function(active)
            _G.FarmBosses[zoneName] = active

            if active then
                StartBossFarm(zoneName)
            end
        end)
    end
end

CreateBossUI()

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

local function CreateBossUI()
    local zones = GetBossZones()

    for _, zoneName in ipairs(zones) do
        CreateToggleUI(ZoneTab, "🟢 Auto Boss " .. zoneName, function(active)
            _G.FarmBosses[zoneName] = active

            if active then
                StartBossFarm(zoneName)
            end
        end)
    end
end

CreateBossUI()

-- ================= UI (OUTSIDE FUNCTION) =================

local function GetBossZones()
    local folder = workspace:FindFirstChild("CollectZones")
    if not folder then return {} end

    local zones = {}

    for _, z in ipairs(folder:GetChildren()) do
        table.insert(zones, z.Name)
    end

    table.sort(zones)
    return zones
end

local function CreateBossUI()
    local zones = GetBossZones()

    for _, zoneName in ipairs(zones) do
        CreateToggleUI(ZoneTab, "🟢 Auto Boss " .. zoneName, function(active)
            _G.FarmBosses[zoneName] = active
            if active then
                StartBossFarm(zoneName)
            end
        end)
    end
end

CreateBossUI()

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

local AutoCollectMoney = false
local touched = {}

CreateToggleUI(CollectTab, "🟢 Auto Collect Money 💸", function(active)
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

local AutoClaimPlaytime = false
CreateToggleUI(CollectTab, "🟢 Auto Ready 🎁", function(active)
    AutoClaimPlaytime = active
    if active and claimGift then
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

local AutoRebirth = false
CreateToggleUI(CollectTab, "🟢 Auto Rebirth ♻️", function(active)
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

local AutoUpgradeSpeed = false
CreateToggleUI(CollectTab, "🟢 Auto Upgrade Speed  👟", function(active)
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

local AutoUpgradeAllBrainrot = false
CreateToggleUI(CollectTab, "🟢 Auto Upgrade All Brainrot 🧠", function(active)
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

local AutoUpgradeSpecificBrainrot = false
local SpecificBrainrotID = 1

CreateStepperToggleUI(CollectTab, "🟢 Auto Upgrade Specific 🧠", 1, 1, 30,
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

CreateButtonUI(CollectTab, "🟢 Redeem All Code 🎁 ", function()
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
    l.Size = UDim2.new(1, 0, 0, 25)
    l.BackgroundTransparency = 1
    l.Text = txt
    l.TextColor3 = Theme.Success
    l.TextSize = 13
    l.Font = Enum.Font.GothamSemibold
end

CreateDetailText("Be a Lucky Block", DetailsTab)
CreateDetailText("🌿 by Zephyr", DetailsTab)
CreateDetailText("👍 Like and follow", DetailsTab)
CreateDetailText("▶️ YouTube Arkin", DetailsTab)
CreateDetailText("🟢 It works", DetailsTab)
CreateDetailText("🟠 Waiting for update.", DetailsTab)
CreateDetailText("🔴 It doesn't work.", DetailsTab)

-- เปิดหน้าแรกเริ่มต้น
Tabs[1].Page.Visible = true
Tabs[1].Btn.BackgroundColor3 = Theme.Accent
Tabs[1].Btn.TextColor3 = Color3.new(0,0,0)

toggleBtn.MouseButton1Click:Connect(function()
    Main.Visible = not Main.Visible
end)
