
--[[
    APL GEM MODIFIER V6.9
    JOHANSCRIPTROBLOX MOBILE EDITION

    CREATOR: @johanscriptroblox
    PROFILE IMAGE: 74601554502027

    FEATURES:
    - Mobile / Tablet / PC responsive GUI
    - Custom creator profile image from the supplied asset ID
    - Touch and mouse dragging
    - Original game HUD labels
    - Automatic balance detection
    - Fast configurable counting
    - Persistent visual target display
    - Start / Pause / Reset / Close

    CLIENT-SIDE VISUAL ONLY
]]

--==================================================
-- SERVICES
--==================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local MAX_GEMS = 99999999
local APPLY_BIND = "APL_GemModifier_V69"

--==================================================
-- STOP PREVIOUS VERSION
--==================================================

if type(_G.APLVisualStop) == "function" then
    pcall(_G.APLVisualStop)
end

pcall(function()
    RunService:UnbindFromRenderStep(APPLY_BIND)
end)

local OldGUI = PlayerGui:FindFirstChild("APL_GemModifier")
if OldGUI then
    OldGUI:Destroy()
end

--==================================================
-- FIND ORIGINAL HUD
--==================================================

local HUD = PlayerGui
    :WaitForChild("RollBrawl")
    :WaitForChild("HUD")

local Gems = HUD:WaitForChild("Gems")

local Blue = Gems
    :WaitForChild("BlueGems")
    :WaitForChild("Label")

local Pink = Gems
    :WaitForChild("PaidGems")
    :WaitForChild("Label")

assert(Blue:IsA("TextLabel"), "Blue Gems label is invalid")
assert(Pink:IsA("TextLabel"), "Paid Gems label is invalid")

--==================================================
-- NUMBER PARSER
--==================================================

local function ParseNumber(text)
    if type(text) ~= "string" then
        return nil
    end

    local token = text:match("[%d][%d,]*%.?%d*[kKmM]?")

    if not token then
        return nil
    end

    local suffix = token:match("[kKmM]$")
    local cleaned = token:gsub(",", "")

    if suffix then
        cleaned = cleaned:sub(1, -2)
    end

    local number = tonumber(cleaned)

    if not number or number ~= number
        or number == math.huge
        or number == -math.huge
        or number < 0 then
        return nil
    end

    if suffix then
        if suffix:lower() == "k" then
            number = number * 1000
        elseif suffix:lower() == "m" then
            number = number * 1000000
        end
    end

    if number > MAX_GEMS then
        return nil
    end

    return math.floor(number)
end

local function FormatNumber(number)
    local result = tostring(math.floor(number))

    while true do
        local updated, count =
            result:gsub("^(-?%d+)(%d%d%d)", "%1,%2")

        result = updated

        if count == 0 then
            break
        end
    end

    return result
end

--==================================================
-- DETECT STARTING BALANCES
--==================================================

local StartingBlue = ParseNumber(Blue.Text)
local StartingPink = ParseNumber(Pink.Text)

if StartingBlue == nil or StartingPink == nil then
    warn("[APL] Gem detection failed.")
    warn("[APL] Blue:", Blue.Text)
    warn("[APL] Paid:", Pink.Text)
    return
end

local Original = {
    Blue = Blue.Text,
    Pink = Pink.Text
}

print("[APL] Blue Gems:", StartingBlue)
print("[APL] Paid Gems:", StartingPink)

--==================================================
-- STATE
--==================================================

local Values = {
    Blue = StartingBlue,
    Pink = StartingPink
}

local Targets = {
    Blue = StartingBlue,
    Pink = StartingPink
}

local CountStep = 10000
local Interval = 0.01

local Running = true
local Counting = false
local Closed = false
local Applying = false
local CountToken = 0

local Connections = {}

--==================================================
-- UI HELPERS
--==================================================

local function Corner(object, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = object
    return c
end

local function Stroke(object, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thickness or 1
    s.Parent = object
    return s
end

local function MakeLabel(parent, name, text, position, size, textSize, color)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Position = position
    label.Size = size
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = color or Color3.fromRGB(230, 235, 245)
    label.Font = Enum.Font.Gotham
    label.TextSize = textSize or 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = parent
    return label
end

local function MakeInput(parent, name, position, value)
    local input = Instance.new("TextBox")
    input.Name = name
    input.Position = position
    input.Size = UDim2.fromOffset(125, 32)
    input.BackgroundColor3 = Color3.fromRGB(31, 39, 56)
    input.TextColor3 = Color3.new(1, 1, 1)
    input.PlaceholderColor3 = Color3.fromRGB(140, 150, 170)
    input.Font = Enum.Font.GothamMedium
    input.TextSize = 13
    input.Text = tostring(value)
    input.ClearTextOnFocus = false
    input.Parent = parent

    Corner(input, 7)
    Stroke(input, Color3.fromRGB(64, 77, 105), 1)

    return input
end

local function MakeButton(parent, name, text, position, size, color)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Position = position
    button.Size = size
    button.BackgroundColor3 = color
    button.Text = text
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 12
    button.AutoButtonColor = true
    button.Parent = parent

    Corner(button, 8)

    return button
end

--==================================================
-- SCREEN GUI
--==================================================

local Screen = Instance.new("ScreenGui")
Screen.Name = "APL_GemModifier"
Screen.ResetOnSpawn = false
Screen.IgnoreGuiInset = true
Screen.DisplayOrder = 100
Screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Screen.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.AnchorPoint = Vector2.new(0.5, 0.5)
Main.Size = UDim2.fromOffset(350, 510)
Main.Position = UDim2.new(0.5, 0, 0.5, 0)
Main.BackgroundColor3 = Color3.fromRGB(16, 20, 31)
Main.BorderSizePixel = 0
Main.Active = true
Main.Parent = Screen

Corner(Main, 14)
Stroke(Main, Color3.fromRGB(75, 100, 155), 1.5)

local MainScale = Instance.new("UIScale")
MainScale.Parent = Main

--==================================================
-- RESPONSIVE MOBILE SCALING
--==================================================

local Camera = workspace.CurrentCamera
local ViewportConnection

local function UpdateScale()
    Camera = workspace.CurrentCamera

    if not Camera then
        return
    end

    local viewport = Camera.ViewportSize

    local widthScale = (viewport.X - 24) / 350
    local heightScale = (viewport.Y - 24) / 510

    MainScale.Scale = math.max(
        0.35,
        math.min(1, widthScale, heightScale)
    )
end

local function ConnectViewport()
    if ViewportConnection then
        ViewportConnection:Disconnect()
    end

    Camera = workspace.CurrentCamera

    if Camera then
        ViewportConnection =
            Camera:GetPropertyChangedSignal("ViewportSize"):Connect(
                UpdateScale
            )
    end
end

ConnectViewport()

Connections[#Connections + 1] =
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        ConnectViewport()
        UpdateScale()
    end)

UpdateScale()

--==================================================
-- HEADER
--==================================================

local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 105)
Header.BackgroundColor3 = Color3.fromRGB(27, 35, 56)
Header.BorderSizePixel = 0
Header.Active = true
Header.Parent = Main

Corner(Header, 14)

local Gradient = Instance.new("UIGradient")
Gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(39, 57, 91)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 27, 43))
})
Gradient.Rotation = 20
Gradient.Parent = Header

--==================================================
-- CREATOR PROFILE
--==================================================

local Profile = Instance.new("ImageLabel")
Profile.Name = "CreatorProfile"
Profile.Size = UDim2.fromOffset(68, 68)
Profile.Position = UDim2.fromOffset(17, 18)
Profile.BackgroundColor3 = Color3.fromRGB(40, 48, 68)
Profile.BackgroundTransparency = 0
Profile.Image = "rbxassetid://74601554502027"
Profile.ScaleType = Enum.ScaleType.Crop
Profile.Parent = Header

Corner(Profile, 100)
Stroke(Profile, Color3.fromRGB(105, 155, 255), 2)

-- Use the supplied image asset directly.
-- Do not replace it with the Roblox account avatar lookup.
local CreatorName = "johanscriptroblox"
local ProfileImageAssetId = "74601554502027"


MakeLabel(
    Header,
    "Title",
    "APL GEM MODIFIER",
    UDim2.fromOffset(99, 20),
    UDim2.fromOffset(235, 24),
    17,
    Color3.fromRGB(255, 255, 255)
).Font = Enum.Font.GothamBold

MakeLabel(
    Header,
    "Edition",
    "MOBILE + PC CREATOR EDITION",
    UDim2.fromOffset(100, 47),
    UDim2.fromOffset(230, 18),
    9,
    Color3.fromRGB(140, 180, 255)
).Font = Enum.Font.GothamBold

MakeLabel(
    Header,
    "Creator",
    "@johanscriptroblox",
    UDim2.fromOffset(100, 69),
    UDim2.fromOffset(230, 20),
    12,
    Color3.fromRGB(225, 230, 245)
)

--==================================================
-- STATUS
--==================================================

local StatusPanel = Instance.new("Frame")
StatusPanel.Position = UDim2.fromOffset(15, 118)
StatusPanel.Size = UDim2.new(1, -30, 0, 36)
StatusPanel.BackgroundColor3 = Color3.fromRGB(27, 36, 51)
StatusPanel.Parent = Main

Corner(StatusPanel, 8)

local Status = MakeLabel(
    StatusPanel,
    "Status",
    "● READY",
    UDim2.fromOffset(12, 0),
    UDim2.new(1, -24, 1, 0),
    12,
    Color3.fromRGB(100, 225, 155)
)

local function SetStatus(message, color)
    Status.Text = "● " .. message
    Status.TextColor3 = color or Color3.fromRGB(100, 225, 155)
end

--==================================================
-- GEM PANELS
--==================================================

local function MakeGemPanel(name, title, y, color, starting)
    local panel = Instance.new("Frame")
    panel.Name = name
    panel.Position = UDim2.fromOffset(15, y)
    panel.Size = UDim2.new(1, -30, 0, 76)
    panel.BackgroundColor3 = Color3.fromRGB(25, 32, 46)
    panel.Parent = Main

    Corner(panel, 9)
    Stroke(panel, color, 1)

    MakeLabel(
        panel,
        "Title",
        title,
        UDim2.fromOffset(12, 8),
        UDim2.fromOffset(280, 18),
        12,
        color
    ).Font = Enum.Font.GothamBold

    return MakeLabel(
        panel,
        "Current",
        "CURRENT: " .. FormatNumber(starting),
        UDim2.fromOffset(12, 35),
        UDim2.fromOffset(290, 25),
        13,
        Color3.fromRGB(245, 245, 250)
    )
end

local BlueCurrent = MakeGemPanel(
    "BluePanel",
    "BLUE GEMS",
    167,
    Color3.fromRGB(80, 165, 255),
    StartingBlue
)

local PinkCurrent = MakeGemPanel(
    "PaidPanel",
    "PAID GEMS",
    252,
    Color3.fromRGB(255, 115, 190),
    StartingPink
)

--==================================================
-- TARGET INPUTS
--==================================================

MakeLabel(
    Main,
    "BlueTargetLabel",
    "BLUE TARGET",
    UDim2.fromOffset(17, 338),
    UDim2.fromOffset(150, 20),
    11,
    Color3.fromRGB(100, 175, 255)
)

local BlueInput = MakeInput(
    Main,
    "BlueTarget",
    UDim2.fromOffset(190, 332),
    StartingBlue
)

MakeLabel(
    Main,
    "PaidTargetLabel",
    "PAID TARGET",
    UDim2.fromOffset(17, 375),
    UDim2.fromOffset(150, 20),
    11,
    Color3.fromRGB(255, 130, 195)
)

local PinkInput = MakeInput(
    Main,
    "PaidTarget",
    UDim2.fromOffset(190, 369),
    StartingPink
)

MakeLabel(
    Main,
    "IncrementLabel",
    "INCREMENT",
    UDim2.fromOffset(17, 413),
    UDim2.fromOffset(85, 20),
    10
)

local StepInput = MakeInput(
    Main,
    "Increment",
    UDim2.fromOffset(105, 407),
    CountStep
)

MakeLabel(
    Main,
    "IntervalLabel",
    "INTERVAL",
    UDim2.fromOffset(17, 452),
    UDim2.fromOffset(85, 20),
    10
)

local SpeedInput = MakeInput(
    Main,
    "Interval",
    UDim2.fromOffset(105, 446),
    Interval
)

--==================================================
-- BUTTONS
--==================================================

local StartButton = MakeButton(
    Main,
    "StartButton",
    "START",
    UDim2.fromOffset(245, 407),
    UDim2.fromOffset(90, 34),
    Color3.fromRGB(43, 135, 91)
)

local PauseButton = MakeButton(
    Main,
    "PauseButton",
    "PAUSE",
    UDim2.fromOffset(245, 446),
    UDim2.fromOffset(90, 34),
    Color3.fromRGB(165, 111, 49)
)

local ResetButton = MakeButton(
    Main,
    "ResetButton",
    "RESET",
    UDim2.fromOffset(17, 483),
    UDim2.fromOffset(145, 20),
    Color3.fromRGB(66, 91, 140)
)

local CloseButton = MakeButton(
    Main,
    "CloseButton",
    "CLOSE",
    UDim2.fromOffset(188, 483),
    UDim2.fromOffset(145, 20),
    Color3.fromRGB(155, 61, 75)
)

--==================================================
-- DISPLAY UPDATE
--==================================================

local function UpdateDisplay()
    BlueCurrent.Text = "CURRENT: " .. FormatNumber(Values.Blue)
    PinkCurrent.Text = "CURRENT: " .. FormatNumber(Values.Pink)
end

--==================================================
-- ORIGINAL HUD APPLY
--==================================================

local function Apply()
    if not Running or Closed or Applying then
        return
    end

    Applying = true

    if Blue.Parent then
        local text = FormatNumber(Values.Blue)

        if Blue.Text ~= text then
            Blue.Text = text
        end
    end

    if Pink.Parent then
        local text = FormatNumber(Values.Pink)

        if Pink.Text ~= text then
            Pink.Text = text
        end
    end

    Applying = false
    UpdateDisplay()
end

--==================================================
-- DETECT HUD TEXT CHANGES
--==================================================

Connections[#Connections + 1] =
    Blue:GetPropertyChangedSignal("Text"):Connect(function()
        if Running and not Closed and not Applying then
            Apply()
        end
    end)

Connections[#Connections + 1] =
    Pink:GetPropertyChangedSignal("Text"):Connect(function()
        if Running and not Closed and not Applying then
            Apply()
        end
    end)

--==================================================
-- INPUT VALIDATION
--==================================================

local function ReadInteger(input, minimum, maximum)
    local number = tonumber(input.Text)

    if not number or number ~= number
        or number == math.huge or number == -math.huge then
        return nil
    end

    number = math.floor(number)

    if number < minimum or number > maximum then
        return nil
    end

    return number
end

--==================================================
-- START COUNTING
--==================================================

local function StartCounting()
    if not Running or Closed then
        return
    end

    if Counting then
        SetStatus("ALREADY COUNTING", Color3.fromRGB(255, 195, 90))
        return
    end

    local blueTarget = ReadInteger(
        BlueInput,
        Values.Blue,
        MAX_GEMS
    )

    local pinkTarget = ReadInteger(
        PinkInput,
        Values.Pink,
        MAX_GEMS
    )

    local step = ReadInteger(
        StepInput,
        1,
        MAX_GEMS
    )

    local speed = tonumber(SpeedInput.Text)

    if not blueTarget or not pinkTarget or not step then
        SetStatus("CHECK INPUT VALUES", Color3.fromRGB(255, 90, 90))
        return
    end

    if not speed or speed ~= speed
        or speed == math.huge or speed == -math.huge
        or speed <= 0 then
        SetStatus("INVALID INTERVAL", Color3.fromRGB(255, 90, 90))
        return
    end

    Targets.Blue = blueTarget
    Targets.Pink = pinkTarget

    CountStep = step
    Interval = math.clamp(speed, 0.001, 5)

    if Values.Blue >= Targets.Blue
        and Values.Pink >= Targets.Pink then
        Apply()
        SetStatus("TARGET ALREADY REACHED")
        return
    end

    CountToken += 1
    local token = CountToken

    Counting = true
    SetStatus("COUNTING...")

    task.spawn(function()
        while Running and Counting and token == CountToken do
            local blueDone = Values.Blue >= Targets.Blue
            local pinkDone = Values.Pink >= Targets.Pink

            if blueDone and pinkDone then
                Counting = false
                Apply()
                SetStatus("TARGET REACHED!")
                break
            end

            if not blueDone then
                Values.Blue = math.min(
                    Values.Blue + CountStep,
                    Targets.Blue
                )
            end

            if not pinkDone then
                Values.Pink = math.min(
                    Values.Pink + CountStep,
                    Targets.Pink
                )
            end

            Apply()
            task.wait(Interval)
        end
    end)
end

--==================================================
-- PAUSE
--==================================================

local function PauseCounting()
    Counting = false
    CountToken += 1

    Apply()
    SetStatus("PAUSED", Color3.fromRGB(255, 195, 90))
end

--==================================================
-- RESET
--==================================================

local function ResetCounting()
    Counting = false
    CountToken += 1

    Values.Blue = StartingBlue
    Values.Pink = StartingPink

    Targets.Blue = StartingBlue
    Targets.Pink = StartingPink

    BlueInput.Text = tostring(StartingBlue)
    PinkInput.Text = tostring(StartingPink)

    Apply()
    SetStatus("ORIGINAL BALANCES RESTORED")
end

--==================================================
-- CLOSE
--==================================================

local function Shutdown()
    if Closed then
        return
    end

    Closed = true
    Running = false
    Counting = false
    CountToken += 1

    pcall(function()
        RunService:UnbindFromRenderStep(APPLY_BIND)
    end)

    for _, connection in ipairs(Connections) do
        connection:Disconnect()
    end

    for _, connection in ipairs(dragConnections) do
        connection:Disconnect()
    end

    if ViewportConnection then
        ViewportConnection:Disconnect()
    end

    if Blue.Parent then
        Blue.Text = Original.Blue
    end

    if Pink.Parent then
        Pink.Text = Original.Pink
    end

    Screen:Destroy()
    _G.APLVisualStop = nil

    print("[APL] V6.9 closed.")
end

--==================================================
-- CONNECT BUTTONS
--==================================================

StartButton.Activated:Connect(StartCounting)
PauseButton.Activated:Connect(PauseCounting)
ResetButton.Activated:Connect(ResetCounting)
CloseButton.Activated:Connect(Shutdown)

--==================================================
-- MOBILE + PC DRAGGING
--==================================================

local dragging = false
local dragStart
local startPosition

local dragConnections = {}

dragConnections[#dragConnections + 1] =
    Header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true
            dragStart = input.Position
            startPosition = Main.Position
        end
    end)

dragConnections[#dragConnections + 1] =
    UIS.InputChanged:Connect(function(input)
        if not dragging then
            return
        end

        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then

            local delta = input.Position - dragStart
            local scale = MainScale.Scale

            Main.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X / scale,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y / scale
            )
        end
    end)

dragConnections[#dragConnections + 1] =
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            dragging = false
        end
    end)

--==================================================
-- PERSISTENT ORIGINAL HUD REFRESH
--==================================================

RunService:BindToRenderStep(
    APPLY_BIND,
    Enum.RenderPriority.Last.Value,
    function()
        if Running and not Closed then
            Apply()
        end
    end
)

--==================================================
-- INITIALIZE
--==================================================

_G.APLVisualStop = Shutdown

Apply()
SetStatus("READY")

print("================================")
print("[APL] GEM MODIFIER V6.9 LOADED")
print("[APL] CREATOR: @johanscriptroblox")
print("[APL] PROFILE IMAGE: 74601554502027")
print("[APL] MOBILE + PC SUPPORT")
print("[APL] ORIGINAL HUD LABELS")
print("================================")
