local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage.Packages

local Knit = require(Packages.knit)

local AnimationService = Knit.CreateService({
	Name = "AnimationService",
    Client = {
        PlayAnimationOnClient = Knit.CreateSignal(),
        StopAnimationsOnClient = Knit.CreateSignal(),
    },
})

function AnimationService:KnitInit()

end

function AnimationService:KnitStart()

end

function AnimationService:PlayAnimation(player, animationName)
    self.Client.PlayAnimationOnClient:Fire(player, animationName)
end

function AnimationService:StopAnimations(player, isHoldingRng)
    self.Client.StopAnimationsOnClient:Fire(player, isHoldingRng)
end

function AnimationService.Client:PlayAnimation(player, animationName)
    return self.Server.PlayAnimationOnClient:Fire(player, animationName)
end

function AnimationService.Client:StopAnimations(player, isHoldingRng)
    return self.Server:StopAnimations(player, isHoldingRng)
end

return AnimationService