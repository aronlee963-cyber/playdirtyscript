local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local AimLockEnabled = false
local AimLockFOV = 100
local AimLockSmoothing = 5
local SilentAimEnabled = false
local SilentAimFOV = 80
local AimKeybind = Enum.KeyCode.LeftControl
local AimKeyText = "LEFT CTRL"

local ESPEnabled = true
local SkeletonsEnabled = true
local BoxesEnabled = nil
local DistanceEnabled = true
local HealthBarEnabled = true
local TeamCheck = false

local SkeletonColor = Color3.fromRGB(255, 255, 255)
local BoxColor = Color3.fromRGB(0, 0, 0)
local DistanceColor = Color3.fromRGB(255, 255, 0)

local ESPObjects = {}
local AimLockFOVCircle = nil
local SilentAimFOVCircle = nil
local CurrentAimTarget = nil
local GuiVisible = true

local function UpdateAimKeybind(newKey)
    AimKeybind = newKey
    AimKeyText = tostring(newKey):gsub("Enum.KeyCode.", "")
end

local function CreateFOVCircles()
    if AimLockFOVCircle then
        AimLockFOVCircle:Remove()
    end
    if SilentAimFOVCircle then
        SilentAimFOVCircle:Remove()
    end
    
    AimLockFOVCircle = Drawing.new("Circle")
    AimLockFOVCircle.Color = Color3.fromRGB(255, 0, 0)
    AimLockFOVCircle.Thickness = 1
    AimLockFOVCircle.Filled = false
    AimLockFOVCircle.Transparency = 0.7
    AimLockFOVCircle.NumSides = 30
    AimLockFOVCircle.Radius = AimLockFOV
    AimLockFOVCircle.Position = UserInputService:GetMouseLocation()
    AimLockFOVCircle.Visible = false
    
    SilentAimFOVCircle = Drawing.new("Circle")
    SilentAimFOVCircle.Color = Color3.fromRGB(0, 255, 0)
    SilentAimFOVCircle.Thickness = 1
    SilentAimFOVCircle.Filled = false
    SilentAimFOVCircle.Transparency = 0.7
    SilentAimFOVCircle.NumSides = 30
    SilentAimFOVCircle.Radius = SilentAimFOV
    SilentAimFOVCircle.Position = UserInputService:GetMouseLocation()
    SilentAimFOVCircle.Visible = false
end

local awaitingAimKey = false

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if awaitingAimKey and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
        UpdateAimKeybind(input.KeyCode)
        awaitingAimKey = false
    end
end)

local function CreateDrawing(type, properties)
    local drawing = Drawing.new(type)
    for i, v in pairs(properties) do
        drawing[i] = v
    end
    return drawing
end

local function GetCharacterParts(character)
    return {
        Head = character:FindFirstChild("Head"),
        Torso = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso"),
        LeftArm = character:FindFirstChild("Left Arm") or character:FindFirstChild("LeftUpperArm"),
        RightArm = character:FindFirstChild("Right Arm") or character:FindFirstChild("RightUpperArm"),
        LeftLeg = character:FindFirstChild("Left Leg") or character:FindFirstChild("LeftUpperLeg"),
        RightLeg = character:FindFirstChild("Right Leg") or character:FindFirstChild("RightUpperLeg"),
        LeftLowerArm = character:FindFirstChild("LeftLowerArm"),
        RightLowerArm = character:FindFirstChild("RightLowerArm"),
        LeftLowerLeg = character:FindFirstChild("LeftLowerLeg"),
        RightLowerLeg = character:FindFirstChild("RightLowerLeg"),
        LeftHand = character:FindFirstChild("LeftHand"),
        RightHand = character:FindFirstChild("RightHand"),
        LeftFoot = character:FindFirstChild("LeftFoot"),
        RightFoot = character:FindFirstChild("RightFoot"),
        LowerTorso = character:FindFirstChild("LowerTorso")
    }
end

local function WorldToScreen(position)
    local screenPos, onScreen = Camera:WorldToViewportPoint(position)
    return Vector2.new(screenPos.X, screenPos.Y), onScreen, screenPos.Z
end

local function CreateESP(player)
    if ESPObjects[player] then
        return
    end
    
    local esp = {
        Skeleton = {},
        Box = {},
        Distance = nil,
        HealthBar = {},
        Player = player
    }
    
    for i = 1, 9 do
        esp.Skeleton[i] = CreateDrawing("Line", {
            Thickness = 2,
            Color = SkeletonColor,
            Transparency = 1,
            Visible = false
        })
    end
    
    esp.HealthBar.Background = CreateDrawing("Line", {
        Thickness = 4,
        Color = Color3.fromRGB(20, 20, 20),
        Transparency = 1,
        Visible = false
    })
    
    esp.HealthBar.Fill = CreateDrawing("Line", {
        Thickness = 2,
        Color = Color3.fromRGB(0, 255, 0),
        Transparency = 1,
        Visible = false
    })
    
    esp.Box = {
        Fill = CreateDrawing("Quad", {
            Color = BoxColor,
            Transparency = 0.5,
            Filled = true,
            Visible = false
        }),
        Outline = {}
    }
    
    for i = 1, 4 do
        esp.Box.Outline[i] = CreateDrawing("Line", {
            Thickness = 2,
            Color = Color3.fromRGB(255, 255, 255),
            Transparency = 1,
            Visible = false
        })
    end
    
    esp.Distance = CreateDrawing("Text", {
        Size = 18,
        Center = true,
        Outline = true,
        Color = DistanceColor,
        Transparency = 1,
        Visible = false,
        Font = 2
    })
    
    ESPObjects[player] = esp
end

local function RemoveESP(player)
    local esp = ESPObjects[player]
    if esp then
        for _, line in pairs(esp.Skeleton) do
            line:Remove()
        end
        if esp.Box then
            if esp.Box.Fill then
                esp.Box.Fill:Remove()
            end
            for _, line in pairs(esp.Box.Outline) do
                line:Remove()
            end
        end
        if esp.Distance then
            esp.Distance:Remove()
        end
        if esp.HealthBar then
            if esp.HealthBar.Background then
                esp.HealthBar.Background:Remove()
            end
            if esp.HealthBar.Fill then
                esp.HealthBar.Fill:Remove()
            end
        end
        ESPObjects[player] = nil
    end
end

local function UpdateSkeleton(esp, character, parts)
    if not SkeletonsEnabled or not ESPEnabled then
        for _, line in pairs(esp.Skeleton) do
            line.Visible = false
        end
        return
    end
    
    local leftArmUpper = parts.LeftArm or parts.LeftUpperArm
    local rightArmUpper = parts.RightArm or parts.RightUpperArm
    local leftArmLower = parts.LeftLowerArm or parts.LeftHand or parts.LeftArm
    local rightArmLower = parts.RightLowerArm or parts.RightHand or parts.RightArm
    
    local leftLegUpper = parts.LeftLeg or parts.LeftUpperLeg
    local rightLegUpper = parts.RightLeg or parts.RightUpperLeg
    local leftLegLower = parts.LeftLowerLeg or parts.LeftFoot or parts.LeftLeg
    local rightLegLower = parts.RightLowerLeg or parts.RightFoot or parts.RightLeg
    
    local connections = {
        {parts.Head, parts.Torso},
        {parts.Torso, leftArmUpper},
        {parts.Torso, rightArmUpper},
        {parts.Torso, leftLegUpper},
        {parts.Torso, rightLegUpper},
        {leftArmUpper, leftArmLower ~= leftArmUpper and leftArmLower or nil},
        {rightArmUpper, rightArmLower ~= rightArmUpper and rightArmLower or nil},
        {leftLegUpper, leftLegLower ~= leftLegUpper and leftLegLower or nil},
        {rightLegUpper, rightLegLower ~= rightLegUpper and rightLegLower or nil}
    }
    
    for i, connection in pairs(connections) do
        local line = esp.Skeleton[i]
        if connection[1] and connection[2] then
            local pos1, onScreen1 = WorldToScreen(connection[1].Position)
            local pos2, onScreen2 = WorldToScreen(connection[2].Position)
            
            if onScreen1 and onScreen2 then
                line.From = pos1
                line.To = pos2
                line.Color = SkeletonColor
                line.Visible = true
            else
                line.Visible = false
            end
        else
            line.Visible = false
        end
    end
end

local function UpdateBox(esp, character)
    if not BoxesEnabled or not ESPEnabled then
        esp.Box.Fill.Visible = false
        for _, line in pairs(esp.Box.Outline) do
            line.Visible = false
        end
        return
    end
    
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then
        esp.Box.Fill.Visible = false
        for _, line in pairs(esp.Box.Outline) do
            line.Visible = false
        end
        return
    end
    
    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge
    local anyOnScreen = false
    
    for _, part in pairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            local screenPos, onScreen = WorldToScreen(part.Position)
            if onScreen then
                anyOnScreen = true
                minX = math.min(minX, screenPos.X)
                minY = math.min(minY, screenPos.Y)
                maxX = math.max(maxX, screenPos.X)
                maxY = math.max(maxY, screenPos.Y)
            end
        end
    end
    
    if anyOnScreen and minX ~= math.huge then
        local padding = 5
        minX = minX - padding
        minY = minY - padding
        maxX = maxX + padding
        maxY = maxY + padding
        
        local topLeft = Vector2.new(minX, minY)
        local topRight = Vector2.new(maxX, minY)
        local bottomRight = Vector2.new(maxX, maxY)
        local bottomLeft = Vector2.new(minX, maxY)
        
        esp.Box.Fill.PointA = topLeft
        esp.Box.Fill.PointB = topRight
        esp.Box.Fill.PointC = bottomRight
        esp.Box.Fill.PointD = bottomLeft
        esp.Box.Fill.Color = BoxColor
        esp.Box.Fill.Visible = true
        
        esp.Box.Outline[1].From = topLeft
        esp.Box.Outline[1].To = topRight
        esp.Box.Outline[2].From = topRight
        esp.Box.Outline[2].To = bottomRight
        esp.Box.Outline[3].From = bottomRight
        esp.Box.Outline[3].To = bottomLeft
        esp.Box.Outline[4].From = bottomLeft
        esp.Box.Outline[4].To = topLeft
        
        for _, line in pairs(esp.Box.Outline) do
            line.Visible = true
        end
    else
        esp.Box.Fill.Visible = false
        for _, line in pairs(esp.Box.Outline) do
            line.Visible = false
        end
    end
end

local function UpdateDistance(esp, character)
    if not DistanceEnabled or not ESPEnabled then
        esp.Distance.Visible = false
        return
    end
    
    local hrp = character:FindFirstChild("HumanoidRootPart")
    local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    
    if hrp and myHRP then
        local distance = (hrp.Position - myHRP.Position).Magnitude
        local screenPos, onScreen = WorldToScreen(hrp.Position + Vector3.new(0, character:GetExtentsSize().Y/2 + 1, 0))
        
        if onScreen then
            esp.Distance.Position = screenPos
            esp.Distance.Text = string.format("%.1f studs", distance)
            esp.Distance.Color = DistanceColor
            esp.Distance.Visible = true
        else
            esp.Distance.Visible = false
        end
    else
        esp.Distance.Visible = false
    end
end

local function UpdateHealthBar(esp, character)
    if not HealthBarEnabled or not ESPEnabled or not BoxesEnabled then
        esp.HealthBar.Background.Visible = false
        esp.HealthBar.Fill.Visible = false
        return
    end
    
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        esp.HealthBar.Background.Visible = false
        esp.HealthBar.Fill.Visible = false
        return
    end
    
    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge
    local anyOnScreen = false
    
    for _, part in pairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            local screenPos, onScreen = WorldToScreen(part.Position)
            if onScreen then
                anyOnScreen = true
                minX = math.min(minX, screenPos.X)
                minY = math.min(minY, screenPos.Y)
                maxX = math.max(maxX, screenPos.X)
                maxY = math.max(maxY, screenPos.Y)
            end
        end
    end
    
    if anyOnScreen and minX ~= math.huge then
        local padding = 5
        local barHeight = maxY - minY
        local healthPercent = humanoid.Health / humanoid.MaxHealth
        local barWidth = 3
        local offset = 7
        
        local leftX = minX - padding - offset
        local topY = minY - padding
        local bottomY = topY + barHeight
        local healthBarTop = bottomY - (barHeight * healthPercent)
        
        esp.HealthBar.Background.From = Vector2.new(leftX, topY)
        esp.HealthBar.Background.To = Vector2.new(leftX, bottomY)
        esp.HealthBar.Background.Visible = true
        
        esp.HealthBar.Fill.From = Vector2.new(leftX, healthBarTop)
        esp.HealthBar.Fill.To = Vector2.new(leftX, bottomY)
        
        local r = math.floor((1 - healthPercent) * 255)
        local g = math.floor(healthPercent * 255)
        esp.HealthBar.Fill.Color = Color3.fromRGB(r, g, 0)
        esp.HealthBar.Fill.Visible = true
    else
        esp.HealthBar.Background.Visible = false
        esp.HealthBar.Fill.Visible = false
    end
end

local function UpdateESP()
    for player, esp in pairs(ESPObjects) do
        if player and player.Character then
            local character = player.Character
            
            if TeamCheck and player.Team == LocalPlayer.Team then
                for _, line in pairs(esp.Skeleton) do
                    line.Visible = false
                end
                esp.Box.Fill.Visible = false
                for _, line in pairs(esp.Box.Outline) do
                    line.Visible = false
                end
                esp.Distance.Visible = false
                esp.HealthBar.Background.Visible = false
                esp.HealthBar.Fill.Visible = false
            else
                local parts = GetCharacterParts(character)
                UpdateSkeleton(esp, character, parts)
                UpdateBox(esp, character)
                UpdateDistance(esp, character)
                UpdateHealthBar(esp, character)
            end
        else
            for _, line in pairs(esp.Skeleton) do
                line.Visible = false
            end
            esp.Box.Fill.Visible = false
            for _, line in pairs(esp.Box.Outline) do
                line.Visible = false
            end
            esp.Distance.Visible = false
            esp.HealthBar.Background.Visible = false
            esp.HealthBar.Fill.Visible = false
        end
    end
end

local function GetClosestPlayerToCursor()
    local closestPlayer = nil
    local shortestDistance = AimLockEnabled and AimLockFOV or SilentAimFOV
    
    local mousePos = UserInputService:GetMouseLocation()
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local character = player.Character
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            local head = character:FindFirstChild("Head")
            
            if humanoid and humanoid.Health > 0 and head then
                if TeamCheck and player.Team == LocalPlayer.Team then
                    continue
                end
                
                local screenPos, onScreen = WorldToScreen(head.Position)
                
                if onScreen then
                    local distance = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
                    
                    if distance < shortestDistance then
                        shortestDistance = distance
                        closestPlayer = player
                    end
                end
            end
        end
    end
    
    return closestPlayer
end

local function AimAt(targetPlayer)
    if not targetPlayer or not targetPlayer.Character then
        return
    end
    
    local head = targetPlayer.Character:FindFirstChild("Head")
    if not head then
        return
    end
    
    local targetPos = head.Position
    local currentCFrame = Camera.CFrame
    local targetCFrame = CFrame.new(Camera.CFrame.Position, targetPos)
    
    Camera.CFrame = currentCFrame:Lerp(targetCFrame, 1 / AimLockSmoothing)
end

local function CreateUI()
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "ESPGui"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    
    local MainFrame = Instance.new("Frame")
    MainFrame.Name = "MainFrame"
    MainFrame.Parent = ScreenGui
    MainFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    MainFrame.BorderSizePixel = 0
    MainFrame.Position = UDim2.new(0.02, 0, 0.25, 0)
    MainFrame.Size = UDim2.new(0, 340, 0, 450)
    MainFrame.Active = true
    MainFrame.Draggable = true
    
    local MainCorner = Instance.new("UICorner")
    MainCorner.CornerRadius = UDim.new(0, 8)
    MainCorner.Parent = MainFrame
    
    local MainStroke = Instance.new("UIStroke")
    MainStroke.Color = Color3.fromRGB(45, 45, 45)
    MainStroke.Thickness = 1
    MainStroke.Parent = MainFrame
    
    local Title = Instance.new("TextLabel")
    Title.Name = "Title"
    Title.Parent = MainFrame
    Title.BackgroundTransparency = 1
    Title.Position = UDim2.new(0, 15, 0, 12)
    Title.Size = UDim2.new(1, -30, 0, 22)
    Title.Font = Enum.Font.GothamBold
    Title.Text = ".gg/playdirty"
    Title.TextColor3 = Color3.fromRGB(0, 0, 139)
    Title.TextSize = 15
    Title.TextXAlignment = Enum.TextXAlignment.Left
    
    local TabBar = Instance.new("Frame")
    TabBar.Name = "TabBar"
    TabBar.Parent = MainFrame
    TabBar.BackgroundTransparency = 1
    TabBar.Position = UDim2.new(0, 15, 0, 42)
    TabBar.Size = UDim2.new(1, -30, 0, 28)
    
    local AimbotContent = Instance.new("Frame")
    AimbotContent.Name = "AimbotContent"
    AimbotContent.Parent = MainFrame
    AimbotContent.BackgroundTransparency = 1
    AimbotContent.Position = UDim2.new(0, 0, 0, 78)
    AimbotContent.Size = UDim2.new(1, 0, 1, -78)
    AimbotContent.Visible = true
    
    local ESPContent = Instance.new("Frame")
    ESPContent.Name = "ESPContent"
    ESPContent.Parent = MainFrame
    ESPContent.BackgroundTransparency = 1
    ESPContent.Position = UDim2.new(0, 0, 0, 78)
    ESPContent.Size = UDim2.new(1, 0, 1, -78)
    ESPContent.Visible = false
    
    local function CreateTabButton(name, position, content, isDefault)
        local Button = Instance.new("TextButton")
        Button.Name = name .. "Tab"
        Button.Parent = TabBar
        Button.BackgroundColor3 = isDefault and Color3.fromRGB(0, 0, 139) or Color3.fromRGB(28, 28, 28)
        Button.BorderSizePixel = 0
        Button.Position = UDim2.new(0, position * 85, 0, 0)
        Button.Size = UDim2.new(0, 80, 0, 28)
        Button.Font = Enum.Font.GothamBold
        Button.Text = name
        Button.TextColor3 = isDefault and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(140, 140, 140)
        Button.TextSize = 12
        
        local Corner = Instance.new("UICorner")
        Corner.CornerRadius = UDim.new(0, 5)
        Corner.Parent = Button
        
        Button.MouseButton1Click:Connect(function()
            AimbotContent.Visible = false
            ESPContent.Visible = false
            
            content.Visible = true
            
            for _, child in pairs(TabBar:GetChildren()) do
                if child:IsA("TextButton") then
                    child.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
                    child.TextColor3 = Color3.fromRGB(140, 140, 140)
                end
            end
            
            Button.BackgroundColor3 = Color3.fromRGB(0, 0, 139)
            Button.TextColor3 = Color3.fromRGB(255, 255, 255)
        end)
        
        return Button
    end
    
    local function CreateSlider(parent, name, position, minVal, maxVal, defaultVal, callback)
        local Container = Instance.new("Frame")
        Container.Name = name .. "Slider"
        Container.Parent = parent
        Container.BackgroundTransparency = 1
        Container.Position = UDim2.new(0, 15, 0, position)
        Container.Size = UDim2.new(1, -30, 0, 50)
        
        local Label = Instance.new("TextLabel")
        Label.Name = "Label"
        Label.Parent = Container
        Label.BackgroundTransparency = 1
        Label.Position = UDim2.new(0, 0, 0, 0)
        Label.Size = UDim2.new(0.6, 0, 0, 18)
        Label.Font = Enum.Font.Gotham
        Label.Text = name
        Label.TextColor3 = Color3.fromRGB(180, 180, 180)
        Label.TextSize = 13
        Label.TextXAlignment = Enum.TextXAlignment.Left
        
        local ValueLabel = Instance.new("TextLabel")
        ValueLabel.Name = "Value"
        ValueLabel.Parent = Container
        ValueLabel.BackgroundTransparency = 1
        ValueLabel.Position = UDim2.new(0.6, 0, 0, 0)
        ValueLabel.Size = UDim2.new(0.4, 0, 0, 18)
        ValueLabel.Font = Enum.Font.GothamBold
        ValueLabel.Text = tostring(defaultVal)
        ValueLabel.TextColor3 = Color3.fromRGB(0, 0, 139)
        ValueLabel.TextSize = 13
        ValueLabel.TextXAlignment = Enum.TextXAlignment.Right
        
        local Track = Instance.new("Frame")
        Track.Name = "Track"
        Track.Parent = Container
        Track.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
        Track.BorderSizePixel = 0
        Track.Position = UDim2.new(0, 0, 0, 25)
        Track.Size = UDim2.new(1, 0, 0, 6)
        
        local TrackCorner = Instance.new("UICorner")
        TrackCorner.CornerRadius = UDim.new(1, 0)
        TrackCorner.Parent = Track
        
        local Fill = Instance.new("Frame")
        Fill.Name = "Fill"
        Fill.Parent = Track
        Fill.BackgroundColor3 = Color3.fromRGB(0, 0, 139)
        Fill.BorderSizePixel = 0
        Fill.Size = UDim2.new((defaultVal - minVal) / (maxVal - minVal), 0, 1, 0)
        
        local FillCorner = Instance.new("UICorner")
        FillCorner.CornerRadius = UDim.new(1, 0)
        FillCorner.Parent = Fill
        
        local Knob = Instance.new("Frame")
        Knob.Name = "Knob"
        Knob.Parent = Track
        Knob.BackgroundColor3 = Color3.fromRGB(220, 220, 220)
        Knob.BorderSizePixel = 0
        Knob.Position = UDim2.new((defaultVal - minVal) / (maxVal - minVal), -6, 0.5, -6)
        Knob.Size = UDim2.new(0, 12, 0, 12)
        
        local KnobCorner = Instance.new("UICorner")
        KnobCorner.CornerRadius = UDim.new(1, 0)
        KnobCorner.Parent = Knob
        
        local dragging = false
        local currentValue = defaultVal
        
        Knob.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                MainFrame.Draggable = false
            end
        end)
        
        Knob.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
                MainFrame.Draggable = true
            end
        end)
        
        UserInputService.InputChanged:Connect(function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                local mousePos = input.Position.X
                local trackPos = Track.AbsolutePosition.X
                local trackSize = Track.AbsoluteSize.X
                local relative = math.clamp((mousePos - trackPos) / trackSize, 0, 1)
                
                currentValue = math.floor(minVal + (relative * (maxVal - minVal)))
                ValueLabel.Text = tostring(currentValue)
                
                Fill.Size = UDim2.new(relative, 0, 1, 0)
                Knob.Position = UDim2.new(relative, -6, 0.5, -6)
                
                callback(currentValue)
            end
        end)
        
        return Container
    end
    
    local function CreateToggleButton(parent, name, position, defaultState, callback)
        local Container = Instance.new("Frame")
        Container.Name = name .. "Container"
        Container.Parent = parent
        Container.BackgroundTransparency = 1
        Container.Position = UDim2.new(0, 15, 0, position)
        Container.Size = UDim2.new(1, -30, 0, 22)
        
        local Checkbox = Instance.new("TextButton")
        Checkbox.Name = name
        Checkbox.Parent = Container
        Checkbox.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
        Checkbox.BorderSizePixel = 0
        Checkbox.Size = UDim2.new(0, 16, 0, 16)
        Checkbox.Position = UDim2.new(0, 0, 0, 3)
        Checkbox.Text = ""
        
        local CheckboxCorner = Instance.new("UICorner")
        CheckboxCorner.CornerRadius = UDim.new(0, 3)
        CheckboxCorner.Parent = Checkbox
        
        local CheckboxStroke = Instance.new("UIStroke")
        CheckboxStroke.Color = defaultState and Color3.fromRGB(0, 0, 139) or Color3.fromRGB(0, 0, 139)
        CheckboxStroke.Thickness = 1
        CheckboxStroke.Parent = Checkbox
        
        local Checkmark = Instance.new("TextLabel")
        Checkmark.Name = "Checkmark"
        Checkmark.Parent = Checkbox
        Checkmark.BackgroundTransparency = 1
        Checkmark.Size = UDim2.new(1, 0, 1, 0)
        Checkmark.Font = Enum.Font.GothamBold
        Checkmark.Text = defaultState and "✓" or ""
        Checkmark.TextColor3 = Color3.fromRGB(0, 0, 139)
        Checkmark.TextSize = 12
        
        local Label = Instance.new("TextLabel")
        Label.Name = "Label"
        Label.Parent = Container
        Label.BackgroundTransparency = 1
        Label.Position = UDim2.new(0, 25, 0, 0)
        Label.Size = UDim2.new(1, -25, 1, 0)
        Label.Font = Enum.Font.Gotham
        Label.Text = name
        Label.TextColor3 = Color3.fromRGB(180, 180, 180)
        Label.TextSize = 13
        Label.TextXAlignment = Enum.TextXAlignment.Left
        
        local state = defaultState
        Checkbox.MouseButton1Click:Connect(function()
            state = not state
            Checkmark.Text = state and "✓" or ""
            CheckboxStroke.Color = state and Color3.fromRGB(0, 0, 139) or Color3.fromRGB(0, 0, 139)
            callback(state)
        end)
        
        return Checkbox
    end
    
    CreateTabButton("Aimbot", 0, AimbotContent, true)
    CreateTabButton("ESP", 1, ESPContent, false)
    
    CreateToggleButton(AimbotContent, "Aim Lock", 15, AimLockEnabled, function(state)
        AimLockEnabled = state
    end)
    
    CreateSlider(AimbotContent, "Aim Lock FOV", 47, 20, 300, AimLockFOV, function(value)
        AimLockFOV = value
        if AimLockFOVCircle then
            AimLockFOVCircle.Radius = value
        end
    end)
    
    CreateSlider(AimbotContent, "Aim Lock Smoothing", 107, 1, 20, AimLockSmoothing, function(value)
        AimLockSmoothing = value
    end)
    
    CreateToggleButton(AimbotContent, "Silent Aim", 167, SilentAimEnabled, function(state)
        SilentAimEnabled = state
    end)
    
    CreateSlider(AimbotContent, "Silent Aim FOV", 199, 20, 300, SilentAimFOV, function(value)
        SilentAimFOV = value
        if SilentAimFOVCircle then
            SilentAimFOVCircle.Radius = value
        end
    end)
    
    local AimKeyContainer = Instance.new("Frame")
    AimKeyContainer.Name = "AimKeyContainer"
    AimKeyContainer.Parent = AimbotContent
    AimKeyContainer.BackgroundTransparency = 1
    AimKeyContainer.Position = UDim2.new(0, 15, 0, 250)
    AimKeyContainer.Size = UDim2.new(1, -30, 0, 22)

    local AimKeyLabel = Instance.new("TextLabel")
    AimKeyLabel.Name = "Label"
    AimKeyLabel.Parent = AimKeyContainer
    AimKeyLabel.BackgroundTransparency = 1
    AimKeyLabel.Position = UDim2.new(0, 0, 0, 0)
    AimKeyLabel.Size = UDim2.new(0.6, 0, 1, 0)
    AimKeyLabel.Font = Enum.Font.Gotham
    AimKeyLabel.Text = "Aim Keybind"
    AimKeyLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
    AimKeyLabel.TextSize = 13
    AimKeyLabel.TextXAlignment = Enum.TextXAlignment.Left

    local AimKeyValue = Instance.new("TextButton")
    AimKeyValue.Name = "AimKeyValue"
    AimKeyValue.Parent = AimKeyContainer
    AimKeyValue.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
    AimKeyValue.BorderSizePixel = 0
    AimKeyValue.Position = UDim2.new(1, -80, 0, 0)
    AimKeyValue.Size = UDim2.new(0, 80, 1, 0)
    AimKeyValue.Font = Enum.Font.Gotham
    AimKeyValue.Text = AimKeyText
    AimKeyValue.TextColor3 = Color3.fromRGB(0, 0, 139)
    AimKeyValue.TextSize = 13

    local AimKeyCorner = Instance.new("UICorner")
    AimKeyCorner.CornerRadius = UDim.new(0, 3)
    AimKeyCorner.Parent = AimKeyValue

    AimKeyValue.MouseButton1Click:Connect(function()
        awaitingAimKey = true
        AimKeyValue.Text = "Press a key..."
    end)

    local keybindUpdateConnection
    keybindUpdateConnection = RunService.RenderStepped:Connect(function()
        if not awaitingAimKey and AimKeyValue.Text == "Press a key..." then
            AimKeyValue.Text = AimKeyText
        end
    end)
    
    CreateToggleButton(ESPContent, "ESP", 15, ESPEnabled, function(state)
        ESPEnabled = state
        if not state then
            for player, esp in pairs(ESPObjects) do
                for _, line in pairs(esp.Skeleton) do
                    line.Visible = false
                end
                if esp.Box then
                    esp.Box.Fill.Visible = false
                    for _, line in pairs(esp.Box.Outline) do
                        line.Visible = false
                    end
                end
                esp.Distance.Visible = false
                esp.HealthBar.Background.Visible = false
                esp.HealthBar.Fill.Visible = false
            end
        end
    end)
    
    CreateToggleButton(ESPContent, "Skeletons", 47, SkeletonsEnabled, function(state)
        SkeletonsEnabled = state
        if not state then
            for player, esp in pairs(ESPObjects) do
                for _, line in pairs(esp.Skeleton) do
                    line.Visible = false
                end
            end
        end
    end)
    
    CreateToggleButton(ESPContent, "Boxes", 79, BoxesEnabled, function(state)
        BoxesEnabled = state
        if not state then
            for player, esp in pairs(ESPObjects) do
                if esp.Box then
                    esp.Box.Fill.Visible = false
                    for _, line in pairs(esp.Box.Outline) do
                        line.Visible = false
                    end
                end
                if esp.HealthBar then
                    esp.HealthBar.Background.Visible = false
                    esp.HealthBar.Fill.Visible = false
                end
            end
        end
    end)
    
    CreateToggleButton(ESPContent, "Health Bars", 111, HealthBarEnabled, function(state)
        HealthBarEnabled = state
        if not state then
            for player, esp in pairs(ESPObjects) do
                if esp.HealthBar then
                    esp.HealthBar.Background.Visible = false
                    esp.HealthBar.Fill.Visible = false
                end
            end
        end
    end)
    
    CreateToggleButton(ESPContent, "Distance", 143, DistanceEnabled, function(state)
        DistanceEnabled = state
        if not state then
            for player, esp in pairs(ESPObjects) do
                esp.Distance.Visible = false
            end
        end
    end)
    
    CreateToggleButton(ESPContent, "Team Check", 175, TeamCheck, function(state)
        TeamCheck = state
    end)
    
    local Divider = Instance.new("Frame")
    Divider.Name = "Divider"
    Divider.Parent = MainFrame
    Divider.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
    Divider.BorderSizePixel = 0
    Divider.Position = UDim2.new(0, 15, 1, -38)
    Divider.Size = UDim2.new(1, -30, 0, 1)
    
    local CloseButton = Instance.new("TextButton")
    CloseButton.Name = "CloseButton"
    CloseButton.Parent = MainFrame
    CloseButton.BackgroundTransparency = 1
    CloseButton.Position = UDim2.new(0, 15, 1, -28)
    CloseButton.Size = UDim2.new(1, -30, 0, 20)
    CloseButton.Font = Enum.Font.Gotham
    CloseButton.Text = "Hide"
    CloseButton.TextColor3 = Color3.fromRGB(120, 120, 120)
    CloseButton.TextSize = 12
    
    CloseButton.MouseButton1Click:Connect(function()
        GuiVisible = not GuiVisible
        MainFrame.Visible = GuiVisible
        CloseButton.Text = GuiVisible and "Hide" or "Show"
    end)
    
    ScreenGui.Parent = game:GetService("CoreGui")
    
    return ScreenGui
end

for _, player in pairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        CreateESP(player)
    end
end

Players.PlayerAdded:Connect(function(player)
    if player ~= LocalPlayer then
        CreateESP(player)
    end
end)

Players.PlayerRemoving:Connect(function(player)
    RemoveESP(player)
end)

RunService.RenderStepped:Connect(UpdateESP)

RunService.RenderStepped:Connect(function()
    local mousePos = UserInputService:GetMouseLocation()
    if AimLockFOVCircle then
        AimLockFOVCircle.Position = mousePos
        AimLockFOVCircle.Visible = AimLockEnabled and GuiVisible
    end
    if SilentAimFOVCircle then
        SilentAimFOVCircle.Position = mousePos
        SilentAimFOVCircle.Visible = SilentAimEnabled and GuiVisible
    end
    
    local isPressed = UserInputService:IsKeyDown(AimKeybind)
    if AimLockEnabled and isPressed and not awaitingAimKey then
        local target = GetClosestPlayerToCursor()
        if target then
            CurrentAimTarget = target
            AimAt(target)
        end
    end
end)

CreateUI()
CreateFOVCircles()

print("ESP + Aimbot Script Loaded Successfully!")
print("Toggle the menu using the UI on the left side of your screen")
