local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Config = ReplicatedStorage:WaitForChild("Config")
local Billboards = ReplicatedStorage:WaitForChild("Billboards")

local Knit = require(Packages:WaitForChild("knit"))
local Roact = require(Packages:WaitForChild("roact"))
local RoactHooks = require(Packages:WaitForChild("roact-hooks"))
local RoactTemplate = require(Packages:WaitForChild("roact-template"))
local Items = require(Config:WaitForChild("Items"))

local AmmoAmount = RoactTemplate.fromInstance(Roact, Billboards:WaitForChild("Ammo"))

local player = Players.LocalPlayer

local AmmoController = Knit.CreateController({
    Name = "AmmoController",

    ammoPerKey = {},

    equipped = nil,
})

function AmmoController:KnitInit()
    local playerGui = player:WaitForChild("PlayerGui")

    local function characterAdded(character)
        character.ChildAdded:Connect(function(child)
            if child.Name == "SawedOffShotgun" or child.Name == "HandRifle" then
                self.equipped = child.Name
                -- self.updateHandle(self.ammoPerKey, self.equipped)
            end
        end)
        character.ChildRemoved:Connect(function(child)
            if child.Name == "SawedOffShotgun" or child.Name == "HandRifle" then
                self.equipped = nil
                -- self.updateHandle(self.ammoPerKey, self.equipped)
            end
        end)
    end

    if player.Character then
        task.spawn(characterAdded, player.Character)
    end
    player.CharacterAdded:Connect(characterAdded)

    local function _getMaxAmountByKey(name)
        for key, tab in Items do
            for _, info in tab do
                if info.name == name then
                    return info.maxAmmo
                end
            end
        end
    end

    local function ammoGui(props, hooks)
        local ammoPerKey = props.ammoPerKey
        local equipped = props.equipped
        if not equipped then
            return
        end

        local character = player.Character
        if not character then
            return
        end
        
        local weapon = character:FindFirstChild(equipped)
        local amount = ammoPerKey[equipped] or 0
        local maxAmount = _getMaxAmountByKey(equipped) or 0

        return Roact.createElement("ScreenGui", {
            ResetOnSpawn = false,
            Enabled = false,
        }, {
            AmmoPerEquiopped = Roact.createElement(AmmoAmount, {
                [RoactTemplate.Root] = {
                    Enabled = equipped ~= nil,
                    Adornee = nil,
                },
                AmmoLabel = {
                    Text = amount
                }
            })
        })
    end

    local Ammo = RoactHooks.new(Roact)(ammoGui)

    -- local handle = Roact.mount(Roact.createElement(Ammo, {
    --     ammoPerKey = {},
    --     equipped = nil,
    -- }), playerGui, "Ammo")

    -- self.updateHandle = function(ammoPerKey, equipped)
    --     Roact.update(handle, Roact.createElement(Ammo, {
    --         ammoPerKey = ammoPerKey,
    --         equipped  = equipped,
    --     }), playerGui, "Ammo")
    -- end
end

function AmmoController:KnitStart()
    AmmoService = Knit.GetService("AmmoService")

    AmmoService.UpdateAmmo:Connect(function(ammo)
        self.ammoPerKey = ammo
        -- self.updateHandle(self.ammoPerKey, self.equipped)
    end)
end

return AmmoController