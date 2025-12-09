local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage:WaitForChild("Packages")

local Knit = require(Packages:WaitForChild("knit"))

local player = Players.LocalPlayer

local ImpulseController = Knit.CreateController({
    Name = "ImpulseController",


})

function ImpulseController:KnitInit()

end

function ImpulseController:KnitStart()
    local AnimalService = Knit.GetService("AnimalService")

    local isImpulse = false

    local function onImpulseCharacter(duration, direction)
        if isImpulse then
            return
        end

        isImpulse = true

        local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not rootPart then
            isImpulse = false
            return
        end

        local humanoid = player.Character and player.Character:FindFirstChild("Humanoid")
        if not humanoid then
            isImpulse = false
            return
        else
            humanoid.PlatformStand = true
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Physics, true)
        end

        local force = direction / duration + Vector3.new(0, game.Workspace.Gravity * duration * 0.5, 0)

        rootPart:ApplyImpulse(force * rootPart.AssemblyMass)

        task.delay(duration + 0.5, function()
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Physics, false)
            humanoid.PlatformStand = false

            isImpulse = false
        end)
    end

    AnimalService.ImpulseCharacter:Connect(onImpulseCharacter)
end

return ImpulseController