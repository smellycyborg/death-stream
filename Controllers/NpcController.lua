local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Npc = ReplicatedStorage:WaitForChild("Npc")
local Animations = ReplicatedStorage:WaitForChild("Animations")
local WaterParts = workspace:WaitForChild("WaterParts")

local Knit = require(Packages:WaitForChild("knit"))

local player = Players.LocalPlayer

local FOLLOW_DISTANCE = 25
local ATTACK_DISTANCE = 7

local NpcController = Knit.CreateController({
    Name = "NpcController",

    Npcs = {},
})

local function _stopAnims(tracks)
    for _, track in tracks do
        if track.IsPlaying == true then
            track:Stop()
        end
    end
end

local function _playAnim(tracks, name)
    if tracks[name].IsPlaying == false then
        tracks[name]:Play()
    end

    for _, track in tracks do
        if track.Name ~= name and track.IsPlaying == true then
            track:Stop()
        end
    end
end

function NpcController:KnitInit()
    local AudioController = Knit.GetController("AudioController")

    local NpcParts = workspace:WaitForChild("NpcParts")

    NpcFolder = Instance.new("Folder")
    NpcFolder.Name = "NpcFolder"
    NpcFolder.Parent = workspace

    self._getNpcPartByKey = function(key)
        local npcParts = workspace:FindFirstChild("NpcParts")
        if not npcParts then
            return
        end
        for _, part in npcParts:GetChildren() do
            if part:GetAttribute("Key") == key then
                return part
            end
        end
    end

    self.SpawnNpc = function(child)
        local key = child:GetAttribute("Key")
        local cFrame = child.CFrame
        local npcType = child:GetAttribute("NpcType")

        local clone = Npc:FindFirstChild(npcType):Clone()
        clone.PrimaryPart.CFrame = cFrame
        clone.PrimaryPart.Anchored = true

        clone:SetAttribute("ZombieKey", key)
        clone.Destroying:Connect(function()
            -- self.Npcs[uniqueKey] = nil
        end)

        for _, part in clone:GetDescendants() do
            if part:IsA("Part") or part:IsA("BasePart") or part:IsA("MeshPart") then
                part.CollisionGroup = "NpcGroup"
            end
        end

        clone.Parent = NpcFolder

        local npcData = {
            status = "NOT_ACTIVE",
            dead = false,
            model = clone,
            tracks = {},
            soundTimeStamp = 0,
            soundBreak = math.random(4,12),
        }
        local npcHumanoid = clone:FindFirstChild("Humanoid")
        for _, anim in Animations:GetChildren() do
            local animator = npcHumanoid:FindFirstChild("Animator")
            if not animator then
                animator = Instance.new("Animator", npcHumanoid)
            end

            local track = animator:LoadAnimation(anim)
            npcData.tracks[anim.Name] = track
        end

        self.Npcs[key] = npcData
    end

    RunService.Stepped:Connect(function(timeGoneBy, step)
        for uniqueKey, info in self.Npcs do
            -- task.spawn(function()
                local model = info.model
                local rootPart = model:FindFirstChild("HumanoidRootPart")
                if not rootPart then
                    return
                end

                local npcPart = self._getNpcPartByKey(uniqueKey)
                if not npcPart then
                    -- self.Npcs[uniqueKey].model:Destroy()
                    self.Npcs[uniqueKey] = nil
                    return -- warn("No part to match npc key. ")
                end

                if info.status == "ACTIVE" and not info.dead then
                    self.Npcs[uniqueKey].soundTimeStamp += step

                    if self.Npcs[uniqueKey].soundTimeStamp >= self.Npcs[uniqueKey].soundBreak then
                        self.Npcs[uniqueKey].soundTimeStamp = 0
                        self.Npcs[uniqueKey].soundBreak = math.random(12,46)

                        AudioController.Signals.PlaySoundFromClient:Fire("ZombieNutral", info.model.HumanoidRootPart)
                    end

                    local newDistance = (npcPart.Position - model.PrimaryPart.Position).Magnitude

                    if newDistance > 0 and newDistance ~= math.huge then
                        local raycastParams = RaycastParams.new()
                        raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
                        raycastParams.FilterDescendantsInstances = {
                            model,
                            workspace:FindFirstChild("NpcParts"):GetChildren(),
                            workspace:FindFirstChild("NpcFolder"):GetDescendants(),
                        }
    
                        local downCastResult = workspace:Raycast(model.PrimaryPart.Position, Vector3.new(0, -1 * 3  , 0), raycastParams)
                        if downCastResult and downCastResult.Instance.Name == "Water" then
                            _playAnim(info.tracks, "Swim")
                        elseif downCastResult and downCastResult.Instance:FindFirstAncestorOfClass("Model")
                        and downCastResult.Instance:FindFirstAncestorOfClass("Model").Name == "Boat" then
                            _playAnim(info.tracks, "Run")
                        else
                            _playAnim(info.tracks, "Run")
                        end

                        model.PrimaryPart.CFrame = npcPart.CFrame
                    end
                elseif info.status == "NOT_ACTIVE" then
                    model.PrimaryPart.CFrame = model.PrimaryPart.CFrame
                    _stopAnims(info.tracks)
                end
            -- end)
        end
    end)

    workspace:WaitForChild("NpcParts").ChildRemoved:Connect(function(child)
        -- local key = child:GetAttribute("Key")
        -- if key and self.Npcs[key] then
        --     self.Npcs[key].model:Destroy()

        --     self.Npcs[key] = nil
        -- end
    end)

    for _, part in NpcParts:GetChildren() do
        self.SpawnNpc(part)
    end
    NpcParts.ChildAdded:Connect(function(child)
        self.SpawnNpc(child)
    end)
end

function NpcController:KnitStart()
    NpcService = Knit.GetService("NpcService")

    workspace:WaitForChild("NpcParts").ChildRemoved:Connect(function(child)
        -- local key = child:GetAttribute("Key")
        -- if key and self.Npcs[key] then
        --     self.Npcs[key].model:Destroy()

        --     self.Npcs[key] = nil
        -- end
    end)

    NpcService.DealDamageOnClient:Connect(function(uniqueKey, damage)
        if not self.Npcs[uniqueKey] then
            return
        end

        if self.Npcs[uniqueKey] and self.Npcs[uniqueKey].dead then
            return
        end

        local model = self.Npcs[uniqueKey].model
        local zombieHumanoid = model:FindFirstChild("Humanoid")
        if not zombieHumanoid then
            return
        end

        zombieHumanoid.Health -= damage

        if zombieHumanoid.Health <= 0 and not self.Npcs[uniqueKey].dead then
            self.Npcs[uniqueKey].dead = true

            model:SetAttribute("Fuel", 4)
            model:SetAttribute("PickUp", true)
            model:SetAttribute("DisplayName", "Zombie")
            model:SetAttribute("TradeValue", 1)

            _stopAnims(self.Npcs[uniqueKey].tracks)
        end
    end)

    NpcService.UpdateNpcStatus:Connect(function(key, status)
        if not self.Npcs[key] then
            return warn("This npc per key does not exist.")
        end
        self.Npcs[key].status = status
    end)
end

return NpcController