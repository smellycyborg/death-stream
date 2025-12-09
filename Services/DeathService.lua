local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Packages = ReplicatedStorage.Packages
local Classes = ReplicatedStorage.Classes

local Knit = require(Packages.knit)
local Ragdoll = require(Classes.Ragdoll)

local GAME_ID = 129542564936352

local DeathService = Knit.CreateService({
	Name = "DeathService",
    Client = {
        UpdateDeathGuis = Knit.CreateSignal(),
        UpdateSecondsLeft = Knit.CreateSignal(),
        UnlockMouseForPlayer = Knit.CreateSignal(),
        ActivateIsDead = Knit.CreateSignal(),
        DamageActive = Knit.CreateSignal(),
    },

    AmmoPerPlayer = {},
    hasRevive = {},
    PositionPerPlayer = {},
    SecondsLeftPerPlayer = {},
    HealthPerPlayer ={},
    beingDamaged = {},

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

        local revives = Instance.new("IntValue")
        revives.Name = "Revives"
        revives.Value = 0
        revives.Parent = player

        local isDead = Instance.new("BoolValue")
        isDead.Name = "IsDead"
        isDead.Value = false
        isDead.Parent = player

        player.CharacterAdded:Connect(function(character)
            invincible.Value = true
            
            task.delay(4, function()
                invincible.Value = false
            end)

            local humanoid = character:WaitForChild("Humanoid")
            local rootPart = character:WaitForChild("HumanoidRootPart")
            humanoid.BreakJointsOnDeath = false

            self.Client.ActivateIsDead:Fire(player, false)

            humanoid.Changed:Connect(function(proeprty)
                if proeprty == "Health" then
                    if table.find(self.beingDamaged, player) then
                        self.HealthPerPlayer[player] = humanoid.Health
                        return
                    else
                        table.insert(self.beingDamaged, player)
                    end

                    if not self.HealthPerPlayer[player] then
                        self.HealthPerPlayer[player] = humanoid.Health
                    end

                    if humanoid.Health >= self.HealthPerPlayer[player] then
                        table.remove(self.beingDamaged, table.find(self.beingDamaged, player))
                        self.HealthPerPlayer[player] = humanoid.Health
                        return
                    end

                    local updatedRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                    if not updatedRoot then
                        table.remove(self.beingDamaged, table.find(self.beingDamaged, player))
                        self.HealthPerPlayer[player] = humanoid.Health
                        return
                    end

                    FleshService:DeployFlesh(player.UserId)

                    self.Client.DamageActive:FireAll(player.UserId)

                    self.HealthPerPlayer[player] = humanoid.Health

                    table.remove(self.beingDamaged, table.find(self.beingDamaged, player))
                end
            end)

            humanoid.Died:Connect(function()
                isDead.Value = true

                local hasRevive = self:Revive(player)
                if hasRevive then
                    return
                end
                
                Ragdoll.RagdollCharacter(character)
                -- rootPart.Anchored = true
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
    FleshService = Knit.GetService("FleshService")
end

function DeathService:AddRevive(player)
    player:FindFirstChild("Revives").Value += 1

    if player:FindFirstChild("IsDead").Value == true then
        table.insert(self.hasRevive, player)
        self:Revive(player)
    end
end

function DeathService:Revive(player)
    if player:FindFirstChild("Revives").Value >= 1 then
        player:FindFirstChild("Revives").Value -= 1
        player:LoadCharacter()

        return true
    end

    return false
end

function DeathService:TeleportBack(player)
    local success, result = pcall(function()
        return TeleportService:TeleportPartyAsync(GAME_ID, {player})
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