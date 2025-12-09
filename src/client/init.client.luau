local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Controllers = ReplicatedStorage:WaitForChild("Controllers")
local Packages = ReplicatedStorage:WaitForChild("Packages")

local Knit = require(Packages:WaitForChild("knit"))

Knit.AddControllers(Controllers)

Knit.Start():andThen(function()
    -- print("Knit has started on the client.")
end)

if RunService:IsStudio() then
    local fpsLabel = Instance.new("TextLabel")
    fpsLabel.Size = UDim2.new(0, 200, 0, 50)
    fpsLabel.Position = UDim2.new(0, 10, 0, 10)
    fpsLabel.BackgroundTransparency = 0.5
    fpsLabel.TextScaled = true
    fpsLabel.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")

    RunService.RenderStepped:Connect(function()
        fpsLabel.Text = "FPS: " .. math.floor(1 / RunService.RenderStepped:Wait())
    end)
end

RunService.Stepped:Connect(function()
    local player = game.Players.LocalPlayer
    local playerGui = player:WaitForChild("PlayerGui")
    local TouchGui = playerGui:FindFirstChild("TouchGui")
    if not TouchGui then
        return
    end

    local TouchControlFrame = TouchGui:WaitForChild("TouchControlFrame")
    local JumpButton = TouchControlFrame:WaitForChild("JumpButton")
    JumpButton.Visible = true
end)