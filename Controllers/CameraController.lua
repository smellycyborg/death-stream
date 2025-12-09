local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Packages = ReplicatedStorage:WaitForChild("Packages")

local Knit = require(Packages:WaitForChild("knit"))

local player = Players.LocalPlayer

local CameraController = Knit.CreateController({
    Name = "CameraController",
    isDriving = false,
    isMouseUnlocked = false,
})

function CameraController:KnitInit()
    local playerGui = player:WaitForChild("PlayerGui")
    
    local ScreenGui = Instance.new("ScreenGui", playerGui)
    ScreenGui.ResetOnSpawn = false

    TextButton = Instance.new("TextButton")
    TextButton.BackgroundTransparency = 1
    TextButton.Size = UDim2.new(0, 0, 0, 0)
    TextButton.Text = " "
    TextButton.Parent = ScreenGui

    Knit.OnStart():andThen(function()
        UserInputService.MouseIconEnabled = false
    end)

    local function handleMouse(actionName, inputState, inputObject)
        if inputState == Enum.UserInputState.End then
            if self.isMouseUnlocked then
                TextButton.Modal = false
                self.isMouseUnlocked = false

                UserInputService.MouseIconEnabled = false
            else
                TextButton.Modal = true
                self.isMouseUnlocked = true

                UserInputService.MouseIconEnabled = true
            end
        end
    end

    local function lockFirstPerson()
        local character = player.Character or player.CharacterAdded:Wait()
        local humanoid = character:WaitForChild("Humanoid")
        humanoid.Died:Connect(function()
            TextButton.Modal = true
            self.isMouseUnlocked = true
            UserInputService.MouseIconEnabled = true
        end)

        TextButton.Modal = false
        self.isMouseUnlocked = false

        player.CameraMode = Enum.CameraMode.LockFirstPerson
        player.CameraMaxZoomDistance = 0
    end

    if player.Character then
        lockFirstPerson()
    end
    player.CharacterAdded:Connect(lockFirstPerson)

    UserInputService.InputBegan:Connect(function(input)
        if input.KeyCode == Enum.KeyCode.RightShift then
            return true
        end
    end)

    ContextActionService:BindAction(
        "HandleMouse",
        handleMouse,
        false,
        Enum.KeyCode.V
    )

    RunService.RenderStepped:Connect(function(step)
        if self.isDriving then
            local camera = workspace.CurrentCamera

            local character = player.Character
            if not character then
                return
            end

            local head = character:FindFirstChild("Head")
            if not head then
                return
            end

            camera.CFrame = head.CFrame

            -- self.isDriving = false
        end
    end)
end

function CameraController:KnitStart()
    DeathService = Knit.GetService("DeathService")

    DeathService.UnlockMouseForPlayer:Connect(function(shouldUnlock)
        TextButton.Modal = shouldUnlock
        self.isMouseUnlocked = shouldUnlock
    end)
end

return CameraController