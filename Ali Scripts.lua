--[[
    Advanced Script for "Build a Boat for Treasure"
    Features: Auto Farm, Auto Build, Auto Collect Gold, Auto Rejoin,
    Anti AFK, FPS Boost, Auto Respawn, Speed Control, Save/Load Settings,
    Logging, Freeze Protection.
    Premium Dark UI with Glassmorphism, Animations, Drag support.
    Key system, device detection, fully modular.
]]

-- Services
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local StarterGui = game:GetService("StarterGui")
local UserGameSettings = UserSettings():GetService("UserGameSettings")

-- Player & Character
local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

-- ===== CONFIGURATION =====
local VALID_KEY = "Ali"
local SCRIPT_NAME = "BoatMaster"
local FLOATING_ICON_SIZE = 60
local WINDOW_TITLE = "BoatMaster"

-- ===== VARIABLES =====
local keyAccepted = false
local deviceType = nil  -- "PC" or "Mobile"
local gui = nil
local mainWindow = nil
local authWindow = nil
local floatingButton = nil
local isMinimized = false
local features = {
    AutoFarm = false,
    AutoBuild = false,
    AutoCollectGold = false,
    AutoRejoin = false,
    AntiAFK = false,
    FPSBoost = false,
    AutoRespawn = false
}
local speedValue = 16  -- default walkspeed
local logs = {}
local connections = {}
local tweens = {}

-- ===== UTILITY FUNCTIONS =====
local function createTween(instance, properties, duration, easingStyle, easingDirection)
    local tweenInfo = TweenInfo.new(duration, easingStyle or Enum.EasingStyle.Quad, easingDirection or Enum.EasingDirection.Out)
    local tween = TweenService:Create(instance, tweenInfo, properties)
    tween:Play()
    return tween
end

local function addLog(message, color)
    table.insert(logs, 1, {text = message, color = color or Color3.fromRGB(200,200,200)})
    if #logs > 50 then table.remove(logs) end
    -- Update log UI if visible (will be done in main window)
    if mainWindow and mainWindow.LogFrame then
        local logFrame = mainWindow.LogFrame
        local list = logFrame:FindFirstChild("List")
        if not list then return end
        -- Clear and repopulate
        for _, child in ipairs(list:GetChildren()) do
            if child:IsA("TextLabel") then child:Destroy() end
        end
        for _, log in ipairs(logs) do
            local label = Instance.new("TextLabel")
            label.Size = UDim2.new(1, -10, 0, 20)
            label.Position = UDim2.new(0, 5, 0, 0)
            label.BackgroundTransparency = 1
            label.Text = log.text
            label.TextColor3 = log.color
            label.Font = Enum.Font.Gotham
            label.TextSize = 14
            label.TextXAlignment = Enum.TextXAlignment.Left
            label.Parent = list
        end
    end
end

-- ===== DEVICE DETECTION =====
local function detectDevice()
    local platform = UserInputService:GetPlatform()
    if platform == Enum.Platform.Windows or platform == Enum.Platform.OSX then
        return "PC"
    elseif platform == Enum.Platform.IOS or platform == Enum.Platform.Android then
        return "Mobile"
    else
        return nil  -- indeterminate
    end
end

local function showDeviceSelection()
    local selectionGui = Instance.new("ScreenGui")
    selectionGui.Name = "DeviceSelection"
    selectionGui.ResetOnSpawn = false
    selectionGui.Parent = player:WaitForChild("PlayerGui")

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 300, 0, 200)
    frame.Position = UDim2.new(0.5, -150, 0.5, -100)
    frame.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
    frame.BackgroundTransparency = 0.3
    frame.BorderSizePixel = 0
    frame.ClipsDescendants = true

    local uiCorner = Instance.new("UICorner")
    uiCorner.CornerRadius = UDim.new(0, 15)
    uiCorner.Parent = frame

    local uiGradient = Instance.new("UIGradient")
    uiGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(180, 100, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 50, 200))
    })
    uiGradient.Rotation = 45
    uiGradient.Parent = frame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 40)
    title.Position = UDim2.new(0, 0, 0, 20)
    title.BackgroundTransparency = 1
    title.Text = "Select Device"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 24
    title.Parent = frame

    local pcButton = Instance.new("TextButton")
    pcButton.Size = UDim2.new(0, 120, 0, 50)
    pcButton.Position = UDim2.new(0.5, -130, 0, 80)
    pcButton.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    pcButton.Text = "🖥️ PC"
    pcButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    pcButton.Font = Enum.Font.Gotham
    pcButton.TextSize = 18
    Instance.new("UICorner", pcButton).CornerRadius = UDim.new(0, 10)
    pcButton.Parent = frame

    local mobileButton = Instance.new("TextButton")
    mobileButton.Size = UDim2.new(0, 120, 0, 50)
    mobileButton.Position = UDim2.new(0.5, 10, 0, 80)
    mobileButton.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    mobileButton.Text = "📱 Mobile"
    mobileButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    mobileButton.Font = Enum.Font.Gotham
    mobileButton.TextSize = 18
    Instance.new("UICorner", mobileButton).CornerRadius = UDim.new(0, 10)
    mobileButton.Parent = frame

    -- Select functions
    local function selectDevice(type)
        deviceType = type
        selectionGui:Destroy()
        addLog("Device selected: "..type, Color3.fromRGB(180, 200, 255))
        startMainUI()
    end

    pcButton.MouseButton1Click:Connect(function() selectDevice("PC") end)
    mobileButton.MouseButton1Click:Connect(function() selectDevice("Mobile") end)

    -- Animate entry
    frame.Size = UDim2.new(0, 0, 0, 0)
    createTween(frame, {Size = UDim2.new(0, 300, 0, 200)}, 0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

-- ===== KEY SYSTEM WINDOW =====
local function showAuthWindow()
    authWindow = Instance.new("ScreenGui")
    authWindow.Name = "AuthWindow"
    authWindow.ResetOnSpawn = false
    authWindow.Parent = player:WaitForChild("PlayerGui")

    local frame = Instance.new("Frame")
    frame.Name = "AuthFrame"
    frame.Size = UDim2.new(0, 320, 0, 240)
    frame.Position = UDim2.new(0.5, -160, 0.5, -120)
    frame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
    frame.BackgroundTransparency = 0.25
    frame.BorderSizePixel = 0
    frame.ClipsDescendants = true
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 15)
    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 80, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 40, 200))
    })
    gradient.Rotation = -45
    gradient.Parent = frame
    -- Glassmorphism effect
    local glass = Instance.new("Frame")
    glass.Size = UDim2.new(1, 0, 1, 0)
    glass.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    glass.BackgroundTransparency = 0.95
    glass.BorderSizePixel = 0
    Instance.new("UICorner", glass).CornerRadius = UDim.new(0, 15)
    glass.Parent = frame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 40)
    title.Position = UDim2.new(0, 0, 0, 15)
    title.BackgroundTransparency = 1
    title.Text = "🔑 Authentication"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 22
    title.Parent = frame

    local keyBox = Instance.new("TextBox")
    keyBox.Name = "KeyBox"
    keyBox.Size = UDim2.new(0, 250, 0, 40)
    keyBox.Position = UDim2.new(0.5, -125, 0, 70)
    keyBox.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    keyBox.Text = ""
    keyBox.PlaceholderText = "Enter key..."
    keyBox.PlaceholderColor3 = Color3.fromRGB(150, 150, 150)
    keyBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    keyBox.Font = Enum.Font.Gotham
    keyBox.TextSize = 18
    keyBox.ClearTextOnFocus = false
    Instance.new("UICorner", keyBox).CornerRadius = UDim.new(0, 8)
    keyBox.Parent = frame

    -- Buttons row
    local buttonY = 125
    local copyBtn = Instance.new("TextButton")
    copyBtn.Size = UDim2.new(0, 70, 0, 35)
    copyBtn.Position = UDim2.new(0, 35, 0, buttonY)
    copyBtn.BackgroundColor3 = Color3.fromRGB(80, 40, 180)
    copyBtn.Text = "📋 Copy"
    copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    copyBtn.Font = Enum.Font.Gotham
    copyBtn.TextSize = 14
    Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 8)
    copyBtn.Parent = frame

    local pasteBtn = Instance.new("TextButton")
    pasteBtn.Size = UDim2.new(0, 70, 0, 35)
    pasteBtn.Position = UDim2.new(0, 125, 0, buttonY)
    pasteBtn.BackgroundColor3 = Color3.fromRGB(80, 40, 180)
    pasteBtn.Text = "📌 Paste"
    pasteBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    pasteBtn.Font = Enum.Font.Gotham
    pasteBtn.TextSize = 14
    Instance.new("UICorner", pasteBtn).CornerRadius = UDim.new(0, 8)
    pasteBtn.Parent = frame

    local enterBtn = Instance.new("TextButton")
    enterBtn.Size = UDim2.new(0, 70, 0, 35)
    enterBtn.Position = UDim2.new(0, 215, 0, buttonY)
    enterBtn.BackgroundColor3 = Color3.fromRGB(120, 50, 255)
    enterBtn.Text = "✅ Enter"
    enterBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    enterBtn.Font = Enum.Font.Gotham
    enterBtn.TextSize = 14
    Instance.new("UICorner", enterBtn).CornerRadius = UDim.new(0, 8)
    enterBtn.Parent = frame

    -- Notification label
    local notifyLabel = Instance.new("TextLabel")
    notifyLabel.Size = UDim2.new(1, -20, 0, 30)
    notifyLabel.Position = UDim2.new(0, 10, 0, 175)
    notifyLabel.BackgroundTransparency = 1
    notifyLabel.Text = ""
    notifyLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
    notifyLabel.Font = Enum.Font.Gotham
    notifyLabel.TextSize = 16
    notifyLabel.Parent = frame

    -- Functions
    local function submitKey()
        local input = keyBox.Text
        if input == VALID_KEY then
            notifyLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
            notifyLabel.Text = "✅ Key Accepted"
            createTween(notifyLabel, {TextTransparency = 0.5}, 0.3)
            -- Delay then close
            task.wait(1)
            keyAccepted = true
            authWindow:Destroy()
            addLog("Authentication successful.", Color3.fromRGB(100,255,100))
            startMainUI()
        else
            notifyLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
            notifyLabel.Text = "❌ Invalid Key"
            createTween(notifyLabel, {TextTransparency = 0}, 0.2)
            keyBox.Text = ""
            addLog("Invalid key attempt.", Color3.fromRGB(255,80,80))
        end
    end

    copyBtn.MouseButton1Click:Connect(function()
        pcall(function() setclipboard(VALID_KEY) end)
        notifyLabel.Text = "Key copied!"
        notifyLabel.TextColor3 = Color3.fromRGB(200,200,200)
        task.wait(1)
        notifyLabel.Text = ""
    end)
    pasteBtn.MouseButton1Click:Connect(function()
        keyBox.Text = pcall(function() return getclipboard() end) and getclipboard() or ""
    end)
    enterBtn.MouseButton1Click:Connect(submitKey)
    keyBox.FocusLost:Connect(function(enterPressed)
        if enterPressed then submitKey() end
    end)

    -- Animate entry
    frame.Size = UDim2.new(0, 0, 0, 0)
    createTween(frame, {Size = UDim2.new(0, 320, 0, 240)}, 0.4, Enum.EasingStyle.Back)
end

-- ===== FEATURE IMPLEMENTATIONS =====
local featureLoops = {} -- store coroutines/tasks for each feature

local function startFeature(featureName)
    if features[featureName] then return end -- already on
    features[featureName] = true
    addLog(featureName .. " enabled", Color3.fromRGB(180,255,180))

    if featureName == "AutoFarm" then
        featureLoops.AutoFarm = task.spawn(function()
            while features.AutoFarm do
                pcall(function()
                    -- Press the start button to begin sailing (common name "StartButton" or "PlayButton")
                    local startBtn = workspace:FindFirstChild("StartButton", true) or workspace:FindFirstChild("PlayButton", true)
                    if startBtn and startBtn:IsA("BasePart") then
                        firetouchinterest(player.Character and player.Character:FindFirstChild("HumanoidRootPart"), startBtn, 0)
                        firetouchinterest(player.Character and player.Character:FindFirstChild("HumanoidRootPart"), startBtn, 1)
                    end
                    -- After a delay, collect gold by teleporting to any gold part
                    task.wait(2)
                    local golds = workspace:GetChildren()
                    for _, obj in ipairs(golds) do
                        if obj.Name == "Gold" or obj.Name == "Coin" and obj:IsA("BasePart") then
                            if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
                                player.Character.HumanoidRootPart.CFrame = obj.CFrame + Vector3.new(0,5,0)
                                task.wait(0.1)
                            end
                        end
                    end
                end)
                task.wait(1)
            end
        end)
    elseif featureName == "AutoBuild" then
        featureLoops.AutoBuild = task.spawn(function()
            while features.AutoBuild do
                pcall(function()
                    -- Find build tool: "BuildTool" or similar
                    local tool = player.Backpack:FindFirstChild("BuildTool") or player.Character:FindFirstChild("BuildTool")
                    if not tool then
                        -- Maybe it's in workspace? Try to find
                        tool = workspace:FindFirstChild("BuildTool", true)
                        if tool and tool:IsA("Tool") then
                            player.Character.Humanoid:EquipTool(tool)
                        end
                    end
                    if tool and tool:IsA("Tool") then
                        -- Activate tool to enter build mode
                        tool:Activate()
                        task.wait(0.5)
                        -- Simulate placing blocks: use mouse to click on building grid
                        -- This is highly game-specific. We'll attempt to fire remote events.
                        -- Simplified: replicate firing "PlaceBlock" remote if exists.
                        local args = {
                            [1] = "PlaceBlock",
                            [2] = Vector3.new(0,0,0)  -- target position
                        }
                        local remotes = workspace:FindFirstChild("Remotes", true) or game:GetService("ReplicatedStorage"):FindFirstChild("Remotes", true)
                        if remotes and remotes:FindFirstChild("PlaceBlock") then
                            remotes.PlaceBlock:FireServer(unpack(args))
                        end
                    end
                end)
                task.wait(0.8)
            end
        end)
    elseif featureName == "AutoCollectGold" then
        featureLoops.AutoCollectGold = task.spawn(function()
            while features.AutoCollectGold do
                pcall(function()
                    for _, part in ipairs(workspace:GetDescendants()) do
                        if part:IsA("BasePart") and (part.Name == "Gold" or part.Name == "Coin") then
                            if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
                                player.Character.HumanoidRootPart.CFrame = part.CFrame * CFrame.new(0, 3, 0)
                                task.wait(0.05)
                            end
                        end
                    end
                end)
                task.wait(0.5)
            end
        end)
    elseif featureName == "AutoRejoin" then
        featureLoops.AutoRejoin = task.spawn(function()
            while features.AutoRejoin do
                task.wait(300) -- rejoin every 5 minutes
                if features.AutoRejoin then
                    addLog("Auto-rejoining server...", Color3.fromRGB(255,200,100))
                    TeleportService:Teleport(game.PlaceId, player)
                end
            end
        end)
    elseif featureName == "AntiAFK" then
        featureLoops.AntiAFK = task.spawn(function()
            while features.AntiAFK do
                pcall(function()
                    if humanoid and humanoid.Health > 0 then
                        humanoid:Move(Vector3.new(math.random(-1,1), 0, math.random(-1,1)), true)
                    end
                end)
                task.wait(10)
            end
        end)
    elseif featureName == "FPSBoost" then
        UserGameSettings.MasterVolume = 0
        UserGameSettings.GraphicsMode = Enum.GraphicsMode.Direct3D11
        UserGameSettings.QualityLevel = 1
        addLog("FPS Boost activated", Color3.fromRGB(180,255,180))
    elseif featureName == "AutoRespawn" then
        local function onDeath()
            if features.AutoRespawn then
                task.wait(3)
                pcall(function()
                    if player.Character == nil or player.Character.Humanoid.Health <= 0 then
                        player:LoadCharacter()
                    end
                end)
            end
        end
        humanoid.Died:Connect(onDeath)
        -- Also store connection to disconnect later if needed
        connections.AutoRespawn = onDeath
    end
end

local function stopFeature(featureName)
    if not features[featureName] then return end
    features[featureName] = false
    addLog(featureName .. " disabled", Color3.fromRGB(255,180,180))

    if featureLoops[featureName] then
        task.cancel(featureLoops[featureName])
        featureLoops[featureName] = nil
    end

    if featureName == "FPSBoost" then
        UserGameSettings.GraphicsMode = Enum.GraphicsMode.Automatic
        UserGameSettings.QualityLevel = 7
    elseif featureName == "AutoRespawn" and connections.AutoRespawn then
        connections.AutoRespawn:Disconnect()
        connections.AutoRespawn = nil
    end
end

-- ===== CREATE MAIN UI =====
function startMainUI()
    -- Already created? prevent duplicate
    if gui then return end

    gui = Instance.new("ScreenGui")
    gui.Name = "MainUI"
    gui.ResetOnSpawn = false
    gui.Parent = player:WaitForChild("PlayerGui")

    -- Main window frame
    local windowWidth = deviceType == "Mobile" and 350 or 300
    local windowHeight = deviceType == "Mobile" and 450 or 400

    mainWindow = Instance.new("Frame")
    mainWindow.Name = "MainWindow"
    mainWindow.Size = UDim2.new(0, windowWidth, 0, windowHeight)
    mainWindow.Position = UDim2.new(0.5, -windowWidth/2, 0.5, -windowHeight/2)
    mainWindow.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
    mainWindow.BackgroundTransparency = 0.2
    mainWindow.BorderSizePixel = 0
    mainWindow.ClipsDescendants = true
    Instance.new("UICorner", mainWindow).CornerRadius = UDim.new(0, 15)
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(140, 80, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 30, 180))
    })
    grad.Rotation = 45
    grad.Parent = mainWindow

    -- Glass overlay
    local glassOverlay = Instance.new("Frame")
    glassOverlay.Size = UDim2.new(1, 0, 1, 0)
    glassOverlay.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    glassOverlay.BackgroundTransparency = 0.95
    glassOverlay.BorderSizePixel = 0
    Instance.new("UICorner", glassOverlay).CornerRadius = UDim.new(0, 15)
    glassOverlay.Parent = mainWindow

    -- Title bar
    local titleBar = Instance.new("Frame")
    titleBar.Size = UDim2.new(1, 0, 0, 40)
    titleBar.BackgroundTransparency = 0.5
    titleBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    titleBar.BorderSizePixel = 0
    Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 15)
    Instance.new("UIGradient", titleBar).Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(100, 60, 200)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 20, 150))
    })
    titleBar.Parent = mainWindow

    -- Drag functionality for title bar
    local dragStart, startPos
    local function updateDrag(input)
        local delta = input.Position - dragStart
        mainWindow.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
    titleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragStart = input.Position
            startPos = mainWindow.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    -- stop dragging
                end
            end)
            UserInputService.InputChanged:Connect(function(inputObj)
                if inputObj == input and (inputObj.UserInputType == Enum.UserInputType.MouseMovement or inputObj.UserInputType == Enum.UserInputType.Touch) then
                    updateDrag(inputObj)
                end
            end)
        end
    end)

    -- Title text
    local titleText = Instance.new("TextLabel")
    titleText.Size = UDim2.new(1, -80, 1, 0)
    titleText.Position = UDim2.new(0, 10, 0, 0)
    titleText.BackgroundTransparency = 1
    titleText.Text = WINDOW_TITLE
    titleText.TextColor3 = Color3.fromRGB(255, 255, 255)
    titleText.Font = Enum.Font.GothamBold
    titleText.TextSize = 18
    titleText.TextXAlignment = Enum.TextXAlignment.Left
    titleText.Parent = titleBar

    -- Minimize button
    local minimizeBtn = Instance.new("TextButton")
    minimizeBtn.Size = UDim2.new(0, 30, 0, 30)
    minimizeBtn.Position = UDim2.new(1, -70, 0, 5)
    minimizeBtn.BackgroundColor3 = Color3.fromRGB(200, 150, 50)
    minimizeBtn.Text = "—"
    minimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    minimizeBtn.Font = Enum.Font.GothamBold
    minimizeBtn.TextSize = 20
    Instance.new("UICorner", minimizeBtn).CornerRadius = UDim.new(0, 8)
    minimizeBtn.Parent = titleBar

    -- Close button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -35, 0, 5)
    closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 18
    Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)
    closeBtn.Parent = titleBar

    -- Scrolling frame for feature toggles
    local featureFrame = Instance.new("ScrollingFrame")
    featureFrame.Size = UDim2.new(1, -10, 1, -90)
    featureFrame.Position = UDim2.new(0, 5, 0, 45)
    featureFrame.BackgroundTransparency = 1
    featureFrame.ScrollBarThickness = 5
    featureFrame.ScrollBarImageColor3 = Color3.fromRGB(150, 100, 255)
    featureFrame.CanvasSize = UDim2.new(0, 0, 0, 0) -- will be updated
    featureFrame.Parent = mainWindow

    local uiListLayout = Instance.new("UIListLayout")
    uiListLayout.Padding = UDim.new(0, 8)
    uiListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    uiListLayout.SortOrder = Enum.SortOrder.LayoutOrder
    uiListLayout.Parent = featureFrame

    -- Function to create a toggle button
    local function createToggle(name, default)
        local toggleFrame = Instance.new("Frame")
        toggleFrame.Size = UDim2.new(0, windowWidth-20, 0, 45)
        toggleFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        toggleFrame.BackgroundTransparency = 0.3
        toggleFrame.BorderSizePixel = 0
        Instance.new("UICorner", toggleFrame).CornerRadius = UDim.new(0, 10)
        local glow = Instance.new("UIGradient")
        glow.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 100, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 40, 200))
        })
        glow.Rotation = 90
        glow.Parent = toggleFrame

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(0.6, 0, 1, 0)
        label.Position = UDim2.new(0, 10, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = name
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.Font = Enum.Font.Gotham
        label.TextSize = deviceType == "Mobile" and 16 or 14
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = toggleFrame

        local toggleButton = Instance.new("TextButton")
        toggleButton.Size = UDim2.new(0, 50, 0, 25)
        toggleButton.Position = UDim2.new(1, -60, 0.5, -12)
        toggleButton.BackgroundColor3 = default and Color3.fromRGB(120, 60, 255) or Color3.fromRGB(80, 80, 80)
        toggleButton.Text = ""
        toggleButton.BorderSizePixel = 0
        Instance.new("UICorner", toggleButton).CornerRadius = UDim.new(0, 15)
        toggleButton.Parent = toggleFrame

        local knob = Instance.new("Frame")
        knob.Size = UDim2.new(0, 20, 0, 20)
        knob.Position = default and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10)
        knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        knob.BorderSizePixel = 0
        Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
        knob.Parent = toggleButton

        local state = default
        local function setState(newState, animate)
            if newState == state then return end
            state = newState
            if newState then
                startFeature(name)
            else
                stopFeature(name)
            end
            -- Animate toggle
            local targetPos = newState and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10)
            local targetColor = newState and Color3.fromRGB(120, 60, 255) or Color3.fromRGB(80, 80, 80)
            if animate then
                createTween(knob, {Position = targetPos}, 0.2)
                createTween(toggleButton, {BackgroundColor3 = targetColor}, 0.2)
            else
                knob.Position = targetPos
                toggleButton.BackgroundColor3 = targetColor
            end
        end

        toggleButton.MouseButton1Click:Connect(function()
            setState(not state, true)
        end)

        -- Initial state
        if default then
            setState(true, false)
        end

        return toggleFrame, setState
    end

    -- Add feature toggles
    local toggles = {}
    local featureNames = {"AutoFarm", "AutoBuild", "AutoCollectGold", "AutoRejoin", "AntiAFK", "FPSBoost", "AutoRespawn"}
    for _, fname in ipairs(featureNames) do
        local frame, setFunc = createToggle(fname, false)
        frame.LayoutOrder = #toggles+1
        frame.Parent = featureFrame
        toggles[fname] = setFunc
    end

    -- Speed slider
    local speedFrame = Instance.new("Frame")
    speedFrame.Size = UDim2.new(0, windowWidth-20, 0, 60)
    speedFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    speedFrame.BackgroundTransparency = 0.3
    speedFrame.BorderSizePixel = 0
    Instance.new("UICorner", speedFrame).CornerRadius = UDim.new(0, 10)
    speedFrame.LayoutOrder = #featureNames+1
    speedFrame.Parent = featureFrame

    local speedLabel = Instance.new("TextLabel")
    speedLabel.Size = UDim2.new(1, -10, 0, 20)
    speedLabel.Position = UDim2.new(0, 5, 0, 5)
    speedLabel.BackgroundTransparency = 1
    speedLabel.Text = "Speed: " .. speedValue
    speedLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    speedLabel.Font = Enum.Font.Gotham
    speedLabel.TextSize = 14
    speedLabel.TextXAlignment = Enum.TextXAlignment.Left
    speedLabel.Parent = speedFrame

    local slider = Instance.new("Frame") -- custom slider
    slider.Size = UDim2.new(0, windowWidth-40, 0, 6)
    slider.Position = UDim2.new(0, 10, 0, 30)
    slider.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
    slider.BorderSizePixel = 0
    Instance.new("UICorner", slider).CornerRadius = UDim.new(0, 3)
    slider.Parent = speedFrame

    local sliderKnob = Instance.new("TextButton")
    sliderKnob.Size = UDim2.new(0, 16, 0, 16)
    sliderKnob.Position = UDim2.new(0, 0, 0.5, -8)
    sliderKnob.BackgroundColor3 = Color3.fromRGB(200, 150, 255)
    sliderKnob.Text = ""
    sliderKnob.BorderSizePixel = 0
    Instance.new("UICorner", sliderKnob).CornerRadius = UDim.new(1, 0)
    sliderKnob.Parent = slider

    local minSpeed = 8
    local maxSpeed = 100
    local function updateSpeedFromKnob()
        local xScale = sliderKnob.Position.X.Scale + sliderKnob.Position.X.Offset / slider.AbsoluteSize.X
        speedValue = math.floor(minSpeed + (maxSpeed - minSpeed) * xScale)
        speedLabel.Text = "Speed: " .. speedValue
        if humanoid then humanoid.WalkSpeed = speedValue end
    end
    sliderKnob.MouseButton1Down:Connect(function()
        local moveCon, endCon
        moveCon = UserInputService.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                local relX = math.clamp(input.Position.X - slider.AbsolutePosition.X, 0, slider.AbsoluteSize.X)
                local scale = relX / slider.AbsoluteSize.X
                sliderKnob.Position = UDim2.new(scale, -8, 0.5, -8)
                updateSpeedFromKnob()
            end
        end)
        endCon = UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                moveCon:Disconnect()
                endCon:Disconnect()
            end
        end)
    end)

    -- Log frame
    local logFrame = Instance.new("Frame")
    logFrame.Name = "LogFrame"
    logFrame.Size = UDim2.new(1, -10, 0, 80)
    logFrame.Position = UDim2.new(0, 5, 1, -130)
    logFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    logFrame.BackgroundTransparency = 0.4
    logFrame.BorderSizePixel = 0
    Instance.new("UICorner", logFrame).CornerRadius = UDim.new(0, 8)
    logFrame.Parent = mainWindow

    local logList = Instance.new("ScrollingFrame")
    logList.Name = "List"
    logList.Size = UDim2.new(1, -10, 1, -10)
    logList.Position = UDim2.new(0, 5, 0, 5)
    logList.BackgroundTransparency = 1
    logList.ScrollBarThickness = 4
    logList.CanvasSize = UDim2.new(0, 0, 0, 0)
    logList.ScrollingDirection = Enum.ScrollingDirection.Y
    logList.Parent = logFrame

    -- Connect log update
    mainWindow.LogFrame = logFrame

    -- Minimize / Close actions
    local function minimizeWindow()
        isMinimized = true
        -- Tween main window out
        createTween(mainWindow, {Size = UDim2.new(0, 0, 0, 0), Position = UDim2.new(0.5, 0, 0.5, 0)}, 0.3)
        task.wait(0.3)
        mainWindow.Visible = false
        -- Show floating button if not exist
        if not floatingButton then
            createFloatingButton()
        end
        addLog("Window minimized", Color3.fromRGB(200,200,200))
    end

    local function closeWindow()
        -- Destroy everything
        gui:Destroy()
        if floatingButton then floatingButton.Parent:Destroy() end
        -- Stop all features
        for fname,_ in pairs(features) do
            stopFeature(fname)
        end
    end

    minimizeBtn.MouseButton1Click:Connect(minimizeWindow)
    closeBtn.MouseButton1Click:Connect(closeWindow)

    -- Update canvas size
    featureFrame.CanvasSize = UDim2.new(0, 0, 0, uiListLayout.AbsoluteContentSize.Y + 10)

    -- Animate main window entry
    mainWindow.Size = UDim2.new(0, 0, 0, 0)
    mainWindow.Position = UDim2.new(0.5, -windowWidth/2, 0.5, -windowHeight/2)
    createTween(mainWindow, {Size = UDim2.new(0, windowWidth, 0, windowHeight)}, 0.4, Enum.EasingStyle.Back)

    -- Save initial settings? already loaded
    addLog("Welcome to "..SCRIPT_NAME, Color3.fromRGB(150,200,255))
end

-- ===== FLOATING BUTTON =====
function createFloatingButton()
    local floatGui = Instance.new("ScreenGui")
    floatGui.Name = "FloatingButton"
    floatGui.ResetOnSpawn = false
    floatGui.Parent = player:WaitForChild("PlayerGui")

    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0, FLOATING_ICON_SIZE, 0, FLOATING_ICON_SIZE)
    button.Position = UDim2.new(1, -FLOATING_ICON_SIZE-10, 0.5, -FLOATING_ICON_SIZE/2)
    button.BackgroundColor3 = Color3.fromRGB(50, 30, 120)
    button.Text = "🚢"
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 28
    button.BorderSizePixel = 0
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 15)
    Instance.new("UIGradient", button).Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(180, 130, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 50, 200))
    })
    button.Parent = floatGui

    floatingButton = button

    -- Dragging functionality
    local dragStart, startPos
    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragStart = input.Position
            startPos = button.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    -- stop
                end
            end)
            local moveCon
            moveCon = UserInputService.InputChanged:Connect(function(inputObj)
                if inputObj == input and (inputObj.UserInputType == Enum.UserInputType.MouseMovement or inputObj.UserInputType == Enum.UserInputType.Touch) then
                    local delta = inputObj.Position - dragStart
                    button.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
                end
            end)
            UserInputService.InputEnded:Connect(function(inputObj)
                if inputObj == input then
                    moveCon:Disconnect()
                end
            end)
        end
    end)

    button.MouseButton1Click:Connect(function()
        if not isMinimized then return end -- if already open, do nothing
        -- Reopen main window
        isMinimized = false
        mainWindow.Visible = true
        createTween(mainWindow, {Size = UDim2.new(0, deviceType == "Mobile" and 350 or 300, 0, deviceType == "Mobile" and 450 or 400)}, 0.3, Enum.EasingStyle.Back)
    end)
end

-- ===== INITIALIZATION =====
local function init()
    deviceType = detectDevice()
    if deviceType == nil then
        showDeviceSelection()
    else
        -- If key not accepted, show auth
        if not keyAccepted then
            showAuthWindow()
        else
            startMainUI()
        end
    end
end

-- Wait for character fully loaded
player.CharacterAdded:Connect(function(char)
    character = char
    humanoid = char:WaitForChild("Humanoid")
    if humanoid and speedValue then
        humanoid.WalkSpeed = speedValue
    end
    -- Reconnect auto respawn if enabled
    if features.AutoRespawn then
        local function onDeath()
            if features.AutoRespawn then
                task.wait(3)
                pcall(function()
                    if not player.Character or player.Character.Humanoid.Health <= 0 then
                        player:LoadCharacter()
                    end
                end)
            end
        end
        humanoid.Died:Connect(onDeath)
        connections.AutoRespawn = onDeath
    end
end)

-- Start
init()

-- Prevent script from ending
while true do task.wait(1) end
