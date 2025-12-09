local MarketplaceService = game:GetService("MarketplaceService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Npc = ReplicatedStorage:WaitForChild("Npc")
local Animations = ReplicatedStorage:WaitForChild("Animations")
local Classes = ReplicatedStorage:WaitForChild("Classes")
local Npcs = ReplicatedStorage:WaitForChild("Npc")

local Knit = require(Packages:WaitForChild("knit"))
local Promise = require(Packages:WaitForChild("promise"))
local Ragdoll = require(Classes:WaitForChild("Ragdoll"))

local player = Players.LocalPlayer

local FOLLOW_DISTANCE = 25
local ATTACK_DISTANCE = 7

local NpcController = Knit.CreateController({
    Name = "NpcController",

    Npcs = {},
    IndianNpcs = {},
    weldCache = {},
})

local function _stopAnims(tracks)
    for _, track in tracks do
        if track.IsPlaying == true and track.Name ~= "Attack" then
            track:Stop()
        end
    end
end

local function _playAnim(tracks, name)
    if tracks["Attack"].IsPlaying == true then
        repeat
            task.wait()
        until tracks["Attack"].IsPlaying == false
    end

    for trackName, track in tracks do
        if trackName ~= name and track.IsPlaying then
            track:Stop()
        end
    end

    if tracks[name].IsPlaying == false then
        tracks[name]:Play()
    end
end

function NpcController:KnitInit()
    local AudioController = Knit.GetController("AudioController")

    ArrowParts = Instance.new("Folder", workspace)
    ArrowParts.Name = "ArrowParts"

    Knit.OnStart():andThen(function()
        NpcParts = workspace:WaitForChild("NpcParts")
        IndianParts = workspace:WaitForChild("IndianParts")
        Arrows = workspace:WaitForChild("Arrows")

        for _, part in IndianParts:GetChildren() do
            self.spawnIndian(part)
        end

        for _, part in NpcParts:GetChildren() do
            self.SpawnNpc(part)
        end

        IndianParts.ChildAdded:Connect(function(child)
            self.spawnIndian(child)
        end)
        IndianParts.ChildRemoved:Connect(function(child)
            
        end)

        NpcParts.ChildAdded:Connect(function(child)
            self.SpawnNpc(child)
        end)
        NpcParts.ChildRemoved:Connect(function(child)
            local key = child:GetAttribute("Key")
            if key and self.Npcs[key] then
                if not self.Npcs[key].dead then
                    -- self.Npcs[key].model:Destroy()
        
                    -- self.Npcs[key] = nil
                end
            end
        end)

        Arrows.ChildAdded:Connect(function(child)
            local key = child:GetAttribute("Key")

            local function weld(p1, p2)
                local weld = Instance.new("WeldConstraint")
                weld.Part0 = p1
                weld.Part1 = p2
                weld.Parent = p1

                p1.Parent = p2
            end

            local arrow = ReplicatedStorage:FindFirstChild("Projectiles"):FindFirstChild("Arrow"):Clone()
            arrow.CFrame = child.CFrame
            arrow.CanCollide = false
            arrow.Massless = true
            arrow.Anchored = true

            arrow:SetAttribute("Key", key)

            weld(arrow, child)

            arrow.Parent = ArrowParts
            weld(arrow, child)
            arrow.Anchored = false
        end)

        ArrowParts.ChildRemoved:Connect(function(child)
            local key = child:GetAttribute("Key")

            for _, part in ArrowParts:GetChildren() do
                if part:GetAttribute("Key") == key then
                    part:Destroy()
                end
            end
        end)
    end)

    NpcFolder = Instance.new("Folder")
    NpcFolder.Name = "NpcFolder"
    NpcFolder.Parent = workspace

    IndianNpc = Instance.new("Folder", workspace)
    IndianNpc.Name = "IndianNpc"

    self._getNpcPartByKey = function(key)
        local npcParts = NpcParts
        if not npcParts then
            return
        end
        for _, part in npcParts:GetChildren() do
            if part:GetAttribute("Key") == key then
                return part
            end
        end
    end

    self.spawnIndian = function(child)
        local key = child:GetAttribute("Key")

        local indian = Npcs:FindFirstChild("Indian")
        
        local clone = indian:Clone()
        clone:SetAttribute("Key", key)
        clone:SetAttribute("IndianKey", key)
        clone:SetAttribute("Indian", true)
        clone.Parent = IndianNpc

        clone.PrimaryPart.CFrame = child.CFrame
        clone.PrimaryPart.Anchored = true

        local npcData = {
            dead = false,
            tracks = {},
        }

        local npcHumanoid = clone:FindFirstChild("Humanoid")
        for _, anim in Animations:GetChildren() do
            local animator = npcHumanoid:FindFirstChild("Animator")
            if not animator then
                animator = Instance.new("Animator", npcHumanoid)
            end

            local track = animator:LoadAnimation(anim)
            npcData.tracks[anim.Name] = track

            if anim.Name == "Attack" then
                track.Priority = Enum.AnimationPriority.Core
            else
                track.Priority = Enum.AnimationPriority.Action
            end
        end

        self.IndianNpcs[key] = npcData

        child:GetAttributeChangedSignal("State"):Connect(function()
            if self.IndianNpcs[key] and self.IndianNpcs[key].dead then
                return
            end
            if child:GetAttribute("State") == "None" then
                _stopAnims(self.IndianNpcs[key].tracks)
            else
                _playAnim(self.IndianNpcs[key].tracks, child:GetAttribute("State"))
            end
        end)
    end

    self.SpawnNpc = function(child)
        local bodyParts = {
            "Right Arm", "Left Arm", "Head"
        }
        local key = child:GetAttribute("Key")
        local name = child:GetAttribute("Name")

        local cFrame = child.CFrame
        local npcType = child:GetAttribute("NpcType")
        
        if name == "EvilGirl" then
            npcType = name
        end

        local npcData = {
            status = "NOT_ACTIVE",
            dead = false,
            tracks = {},
            soundTimeStamp = 0,
            soundBreak = math.random(4,12),
            sound = name,
        }

        self.Npcs[key] = npcData

        local clone = Npc:FindFirstChild(npcType):Clone()

        self.Npcs[key].model = clone

        clone.PrimaryPart.CFrame = cFrame
        clone.PrimaryPart.Anchored = true

        clone:SetAttribute("Key", key)
        clone:SetAttribute("ZombieKey", key)
        clone.Destroying:Connect(function()
            self.Npcs[key] = nil
        end)

        for _, part in clone:GetDescendants() do
            if part:IsA("Part") or part:IsA("BasePart") or part:IsA("MeshPart") then
                part.CollisionGroup = "NpcGroup"

                if name == "Zombie" then
                    if child:GetAttribute("IsNightTime") == true and table.find(bodyParts, part.Name) then
                        part.Color = Color3.fromRGB(95, 61, 139)
                    end
                end
            end
        end

        clone.Parent = NpcFolder

        local npcHumanoid = clone:FindFirstChild("Humanoid")
        for _, anim in Animations:GetChildren() do
            local animator = npcHumanoid:FindFirstChild("Animator")
            if not animator then
                animator = Instance.new("Animator", npcHumanoid)
            end

            local track = animator:LoadAnimation(anim)
            if anim.Name == "Attack" then
                track.Ended:Connect(function()
                    _playAnim(self.Npcs[key].tracks, child:GetAttribute("State"))
                end)
            end
            npcData.tracks[anim.Name] = track
        end

        child:GetAttributeChangedSignal("State"):Connect(function()
            if not self.Npcs[key] or self.Npcs[key] and self.Npcs[key].dead then
                return
            end
            if child:GetAttribute("State") == "None" then
                _stopAnims(self.Npcs[key].tracks)
            else
                _playAnim(self.Npcs[key].tracks, child:GetAttribute("State"))
            end
        end)
    end

    RunService.Stepped:Connect(function(timeGoneBy, step)
        for _, part in ArrowParts:GetChildren() do
            local key = part:GetAttribute("Key")

            local arrows = workspace:FindFirstChild("Arrows")
            if not arrows then
                continue
            end

            for _, serverPart in arrows:GetChildren() do
                if serverPart:GetAttribute("Key") == key and not part:GetAttribute("HasHit") then
                    part.CFrame = serverPart.CFrame
                end
            end
        end

        for _, model in IndianNpc:GetChildren() do
            if not model:GetAttribute("Dead") then
                for _, part in IndianParts:GetChildren() do
                    if part:GetAttribute("Key") == model:GetAttribute("Key") then
                        model.PrimaryPart.CFrame = part.CFrame
                    end
                end
            end
        end

        for _, model in NpcFolder:GetChildren() do
            local key = model:GetAttribute("Key")

            if not self.Npcs[key] then
                continue
            end

            local npcExists = false
            for _, part in NpcParts:GetChildren() do
                if part:GetAttribute("Key") == key then
                    npcExists = true

                    break
                else
                    npcExists = false
                end
            end

            if not npcExists and not self.Npcs[key].dead then
                model:Destroy()
            end
        end

        for uniqueKey, info in self.Npcs do
            local model = info.model
            local rootPart = model:FindFirstChild("HumanoidRootPart")
            if not rootPart then
                continue
            end

            local npcPart = self._getNpcPartByKey(uniqueKey)
            if not npcPart then
                -- self.Npcs[uniqueKey].model:Destroy()
                self.Npcs[uniqueKey] = nil
                -- warn("No part to match npc key. ")
                continue
            end

            if info.status == "ACTIVE" and not info.dead then
                self.Npcs[uniqueKey].soundTimeStamp += step

                if self.Npcs[uniqueKey].soundTimeStamp >= self.Npcs[uniqueKey].soundBreak then
                    self.Npcs[uniqueKey].soundTimeStamp = 0
                    self.Npcs[uniqueKey].soundBreak = math.random(12,46)

                    AudioController.Signals.PlaySoundFromClient:Fire(self.Npcs[uniqueKey].sound, info.model.HumanoidRootPart)
                end

                local newDistance = (npcPart.Position - model.PrimaryPart.Position).Magnitude
                if newDistance > 0 and newDistance ~= math.huge then
                    model.PrimaryPart.CFrame = npcPart.CFrame
                end
            elseif info.status == "NOT_ACTIVE" then
                model.PrimaryPart.CFrame = model.PrimaryPart.CFrame
                _stopAnims(info.tracks)
            end
        end
    end)
end

function NpcController:KnitStart()
    NpcService = Knit.GetService("NpcService")

    NpcService.DealDamageOnClient:Connect(function(uniqueKey, damage)
        if not self.Npcs[uniqueKey] or  self.Npcs[uniqueKey] and self.Npcs[uniqueKey].dead then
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

            model:SetAttribute("Dead", true)
            model:SetAttribute("Fuel", 4)
            model:SetAttribute("PickUp", true)
            model:SetAttribute("DisplayName", "Unalive Zombie")
            model:SetAttribute("TradeValue", 1)

            for _, part in model:GetDescendants() do
                if part:IsA("Part") or part:IsA("BasePart") or part:IsA("MeshPart") then
                    part.CollisionGroup = "None"
                    part.Anchored = false
                    part.CanCollide = true
                end
            end

            Ragdoll.RagdollCharacter(model)

            _stopAnims(self.Npcs[uniqueKey].tracks)
        end
    end)

    NpcService.DamageIndian:Connect(function(key, damage)
        for _, model in IndianNpc:GetChildren() do
            if model:GetAttribute("Key") == key then
                local humanoid = model:FindFirstChild("Humanoid")
                if not humanoid then
                    return
                end

                humanoid.Health -= damage

                if humanoid.Health <= 0 then
                    model:SetAttribute("Dead", true)
                    model:SetAttribute("Fuel", 2)
                    model:SetAttribute("PickUp", true)
                    model:SetAttribute("DisplayName", "Unalive Indian")
                    model:SetAttribute("TradeValue", 3)

                    for _, part in model:GetDescendants() do
                        if part:IsA("Model") and part.Name == "Bow" then
                            part:Destroy()
                        end

                        if part:IsA("Part") or part:IsA("BasePart") or part:IsA("MeshPart") then
                            part.CollisionGroup = "None"
                            part.Anchored = false
                            part.CanCollide = true
                        end
                    end

                    Ragdoll.RagdollCharacter(model)
                end
            end
        end
    end)

    NpcService.UpdateNpcStatus:Connect(function(key, status)
        local function updateStatus()
            return Promise.new(function(resolve, reject)
                if not self.Npcs[key] then
                    reject()
                else
                    resolve()
                end
            end)
        end

        updateStatus():andThen(function(_)
            self.Npcs[key].status = status
        end):catch(function(err)
            warn(err)
        end)
    end)

    NpcService.PlayAnimation:Connect(function(key, name)
        if not self.Npcs[key] then
            return
        end
        _playAnim(self.Npcs[key].tracks, name)
    end)

    NpcService.StopAnimations:Connect(function(key)
        if not self.Npcs[key] then
            return
        end

        _stopAnims(self.Npcs[key].tracks)
    end)
end

return NpcController