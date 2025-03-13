local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Packages = ReplicatedStorage.Packages

local Knit = require(Packages.knit)

local DeathService = Knit.CreateService({
	Name = "DeathService",
    Client = {
        UpdateDeathGuis = Knit.CreateSignal(),
        UpdateSecondsLeft = Knit.CreateSignal(),
        UnlockMouseForPlayer = Knit.CreateSignal(),
        ActivateIsDead = Knit.CreateSignal(),
    },

    AmmoPerPlayer = {},
    hasRevive = {},
    PositionPerPlayer = {},
    SecondsLeftPerPlayer = {},
})

function DeathService:KnitInit()
    local timeElapsed = 0
    local timeGoneBy = 0

    DeathParts = Instance.new("Folder")
    DeathParts.Name = "DeathParts"
    DeathParts.Parent = workspace

    local function playerAdded(player)
        local invincible = Instance.new("BoolValue")
        invincible.Name = "Invincible"
        invincible.Value = true
        invincible.Parent = player

        player.CharacterAdded:Connect(function(character)
            invincible.Value = true
            
            task.delay(4, function()
                invincible.Value = false
            end)

            local humanoid = character:WaitForChild("Humanoid")
            local rootPart = character:WaitForChild("HumanoidRootPart")
            humanoid.BreakJointsOnDeath = false

            self.Client.ActivateIsDead:Fire(player, false)

            humanoid.Died:Connect(function()
                rootPart.Anchored = true
                humanoid.Health = 0

                self.SecondsLeftPerPlayer[player] = 8
                
                local deathPart = Instance.new("Part")
                deathPart.Transparency = 1
                deathPart.Anchored = true
                deathPart.CFrame = CFrame.new(self.PositionPerPlayer[player.UserId])

                deathPart:SetAttribute("Id", player.UserId)

                deathPart.Parent = DeathParts

                self.Client.UnlockMouseForPlayer:Fire(player, true)
                self.Client.ActivateIsDead:Fire(player, true)
            end)

            if table.find(self.hasRevive, player) then
                table.remove(self.hasRevive, table.find(self.hasRevive, player))

                local position = self.PositionPerPlayer[player.UserId]
                character:SetPrimaryPartCFrame(CFrame.new(position))

                for _, part in DeathParts:GetChildren() do
                    if part:GetAttribute("Id") == player.UserId then
                        part:Destroy()
                    end
                end

                self.Client.UnlockMouseForPlayer:Fire(player, false)
            end
        end)
    end

    local function playerRemoving(player)
        
    end

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Players.PlayerRemoving:Connect(playerRemoving)

    RunService.Heartbeat:Connect(function(step)
        timeElapsed += step
        timeGoneBy += step

        if timeElapsed >= 0.2 then
            timeElapsed = 0

            for _, player in Players:GetPlayers() do
                local character = player.Character
                if not character then
                    continue
                end

                local rootPart = character:FindFirstChild("HumanoidRootPart")
                if not rootPart then
                    continue
                end

                self.PositionPerPlayer[player.UserId] = rootPart.Position
            end
        end

        if timeGoneBy >= 1 then
            timeGoneBy = 0

            for _, player in Players:GetChildren() do
                if self.SecondsLeftPerPlayer[player] then
                    if self.SecondsLeftPerPlayer[player] <= 0 then
                        self.SecondsLeftPerPlayer[player] = nil
                    else
                        self.SecondsLeftPerPlayer[player] -= 1
                        self.Client.UpdateSecondsLeft:Fire(player, self.SecondsLeftPerPlayer[player])
                    end
                end
            end
        end
    end)
end

function DeathService:KnitStart()

end

function DeathService:AddRevive(player)
    table.insert(self.hasRevive, player)

    self:Revive(player)
end

function DeathService:Revive(player)
    player:LoadCharacter()
end

function DeathService:TeleportBack(player)
    local success, result = pcall(function()
        return TeleportService:TeleportPartyAsync(140029035639770, {player})
    end)
    
    if success then
        local jobId = result
        print("Players teleported to", jobId)
    else
        warn(result)
    end
end

function DeathService.Client:TeleportBack(player)
    return self.Server:TeleportBack(player)
end

return DeathService