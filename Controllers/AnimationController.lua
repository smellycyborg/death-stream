local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Classes = ReplicatedStorage:WaitForChild("Classes")

local AnimationClass = require(Classes:WaitForChild("AnimationClass"))
local Knit = require(Packages:WaitForChild("knit"))
local Signal = require(Packages:WaitForChild("signal"))

local ATTACK_ANIM_ID = 125184230490742

local NOT_URL = false

local player = Players.LocalPlayer

local animations = {
    SamuraiAttack = AnimationClass.new(ATTACK_ANIM_ID, NOT_URL, 0, 1, 1),
}

local AnimationController = Knit.CreateController({
    Name = "AnimationController",
    Signals = {
        PlayAnimation = Signal.new(),
        StopAnimation = Signal.new(),
        StopAnimations = Signal.new(),
    },
})

function AnimationController:KnitInit()
    local function characterAdded(character)
        for animationName, animationTrack in animations do
            task.spawn(function()
                animationTrack:setTrack(player, Enum.AnimationPriority.Action)
            end)
        end
    end

    if player.Character then
        characterAdded(player.Character)
    else
        player.CharacterAdded:Wait()
        characterAdded(player.Character)
    end

    player.CharacterAdded:Connect(characterAdded)
    self.Signals.PlayAnimation:Connect(function(animationName)
        local animation = animations[animationName]

        animation:play()
    end)

    self.Signals.StopAnimation:Connect(function(animationName)
        local animation = animations[animationName]
        animation:stop()
    end)

    self.Signals.StopAnimations:Connect(function()
        for animationName, animation in animations do
            animation:stop()
        end
    end)
end

function AnimationController:KnitStart()
    AnimationService = Knit.GetService("AnimationService")

    AnimationService.PlayAnimationOnClient:Connect(function(animationName)
        local animation = animations[animationName]
        animation:play()
    end)

    AnimationService.StopAnimationsOnClient:Connect(function(stopHoldingRng)
        for animationName, animation in animations do
            animation:stop()
        end
    end)
end

return AnimationController