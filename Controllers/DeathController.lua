local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Guis = ReplicatedStorage:WaitForChild("Guis")
local Elements = ReplicatedStorage:WaitForChild("Elements")
local Billboards = ReplicatedStorage:WaitForChild("Billboards")
local Projectiles = ReplicatedStorage:WaitForChild("Projectiles")

local Knit = require(Packages:WaitForChild("knit"))
local Roact = require(Packages:WaitForChild("roact"))
local RoactHooks = require(Packages:WaitForChild("roact-hooks"))
local RoactTemplate = require(Packages:WaitForChild("roact-template"))

local Revive = RoactTemplate.fromInstance(Roact, Elements:WaitForChild("Revive"))
local DamageGui = RoactTemplate.fromInstance(Roact, Elements:WaitForChild("Damage"))
local DeathGui = RoactTemplate.fromInstance(Roact, Billboards:WaitForChild("DeathGui"))

local FleshChunk = Projectiles:WaitForChild("FleshChunk")

local player = Players.LocalPlayer

local REVIVE_ID = 3240454557

local DeathController = Knit.CreateController({
    Name = "DeathController",
    damageTask = nil,

    isDead = false,
    damageEnabled = false,

    secondsLeft = 1,

    chunks = {},
})

function DeathController:KnitInit()
    AudioController = Knit.GetController("AudioController")

    local playerGui = player:WaitForChild("PlayerGui")

    local oldHealth = nil

    local function _getRandomDirection(startPos)
        -- Todo go through script from sumo ball for random diamonds
    end

    self._deployFleshChunks = function(rootPart)
        local startPos = rootPart.Position

        for i = 1, math.random(2, 4), 1 do
            task.spawn(function()
                local chunkData = {}
                chunkData.model = FleshChunk:Clone()
                chunkData.startPos = startPos
                chunkData.y = 0
                chunkData.direction = _getRandomDirection(startPos)

                local uniqueKey = HttpService:GenerateGUID()
                self.chunks[uniqueKey] = chunkData
            end)
        end
    end

    local function characterAdded(character)
        local humanoid = character:WaitForChild("Humanoid")

        humanoid:GetPropertyChangedSignal("Health"):Connect(function()
            local currentHealth = humanoid.Health
            local rootPart = character:FindFirstChild("HumanoidRootPart")

            if not oldHealth then
                oldHealth = currentHealth
            elseif oldHealth and oldHealth < currentHealth or self.damageTask then
                return
            end

            if self.damageTask ~= nil then
                task.cancel(self.damageTask)
            end

            self.damageEnabled = true
            self.updateHandle(self.seconedsLeft, self.isDead, self.damageEnabled)

            -- self._deployFleshChunks(rootPart)

            oldHealth = currentHealth

            AudioController.Signals.PlaySoundFromClient:Fire("Flesh")

            self.damageTask = task.delay(1, function()
                self.damageEnabled = false
                self.updateHandle(self.seconedsLeft, self.isDead, self.damageEnabled)
                self.damageTask = nil
            end)
        end)
    end

    if player.Character then
        task.spawn(characterAdded, player.Character)
    end
    player.CharacterAdded:Connect(characterAdded)

    DeathParts = workspace:WaitForChild("DeathParts")
    DeathParts.ChildAdded:Connect(function(child)
        self.updateHandle(self.secondsLeft, self.isDead, self.damageEnabled)
    end)
    DeathParts.ChildRemoved:Connect(function(child)
        self.updateHandle(self.secondsLeft, self.isDead, self.damageEnabled)
    end)

    local function deathGui(props, hooks)
        local secondsLeft = props.secondsLeft or 1
        local isDead = props.isDead or false
        local damageEnabled = props.damageEnabled or false

        local deathGuis = {}
        for _, part in DeathParts:GetChildren() do
            local userId = part:GetAttribute("Id")
            local plr = Players:GetPlayerByUserId(userId)
            if not plr or plr == player then
                continue
            end

            local displayName = plr.DisplayName

            deathGuis[#deathGuis+1] = Roact.createElement(DeathGui, {
                [RoactTemplate.Root] = {
                    Enabled = true,
                    Adornee = part,
                },
                TextLabel = {
                    Text = displayName,
                },
            })
        end

        return Roact.createElement("ScreenGui", {
            ResetOnSpawn = false,
        }, {
            DeathGuis = Roact.createFragment(deathGuis),
            Damage = Roact.createElement(DamageGui, {
                [RoactTemplate.Root] = {
                    Visible = damageEnabled,
                }
            }),
            Revive = Roact.createElement(Revive, {
                [RoactTemplate.Root] = {
                    Visible = isDead,
                },
                SecondsLeftLabel = {
                    Text = "Offer expires in 00:0" .. secondsLeft
                },
                YesButton = {
                    [Roact.Event.Activated] = function()
                        MarketplaceService:PromptProductPurchase(player, REVIVE_ID)
                    end,
                },
                BackToLobbyButton = {
                    [Roact.Event.Activated] = function()
                        DeathService:TeleportBack():andThen(function(success)
                        
                        end)
                    end,
                    Visible = secondsLeft <= 0,
                }
            })
        })
    end

    local Death = RoactHooks.new(Roact)(deathGui)

    local handle = Roact.mount(Roact.createElement(Death, {
        secondsLeft = 1,
        isDead = false,
        damageEnabled = false,
    }), playerGui, "Death")

    self.updateHandle = function(secondsLeft, isDead, damageEnabled)
        Roact.update(handle, Roact.createElement(Death, {
            secondsLeft = secondsLeft,
            isDead = isDead,
            damageEnabled = damageEnabled,
        }), playerGui, "Death")
    end

    RunService.Stepped:Connect(function(timeGoneBy, step)
        for _, data in self.chunks do
            
        end
    end)
end

function DeathController:KnitStart()
    DeathService = Knit.GetService("DeathService")

    DeathService.UpdateSecondsLeft:Connect(function(secondsleft)
        self.secondsLeft = secondsleft
        self.updateHandle(self.secondsLeft, self.isDead, self.damageEnabled)
    end)

    DeathService.ActivateIsDead:Connect(function(isDead)
        if isDead then
            StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

            self.isDead = true
            self.updateHandle(self.seconedsLeft, self.isDead, self.damageEnabled)

            Lighting:FindFirstChild("ColorCorrection").Saturation = 0.7
        else
            self.isDead = false
            self.updateHandle(self.seconedsLeft, self.isDead, self.damageEnabled)
    
            StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)

            Lighting:FindFirstChild("ColorCorrection").Saturation = 0
        end
    end)

    DeathService.DamageActive:Connect(function(userId)
        if player.UserId == userId then
            return
        end

        local otherPlayer = Players:GetPlayerByUserId(userId)
        local otherCharacter = otherPlayer.Character
        if not otherCharacter then
            return
        end
        local otherRootPart = otherCharacter:FindFirstChild("HumanoidRootPart")
        if not otherRootPart then
            return
        end

        self._deployFleshChunks(otherRootPart)
    end)
end

return DeathController