local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Classes = ReplicatedStorage:WaitForChild("Classes")
local Animals = ReplicatedStorage:WaitForChild("Animals")
local Animations = ReplicatedStorage:WaitForChild("Animations")

local Knit = require(Packages:WaitForChild("knit"))
local BritzBezier = require(Classes:WaitForChild("BritzBezier"))
local Ragdoll = require(Classes:WaitForChild("Ragdoll"))

local player = Players.LocalPlayer

local AnimalController = Knit.CreateController({
    Name = "AnimalController",

    curves = {},
    monkeyCurves = {},
    monkeys = {},
})

local function _stopAnims(tracks)
    for _, track in tracks do
        if track.IsPlaying == true and track.Name ~= "Attack" then
            track:Stop()
        end
    end
end

local function _playAnim(tracks, name)
    if tracks[name].IsPlaying == false then
        tracks[name]:Play()
    end

    if name ~= "Attack" then
        for _, track in tracks do
            if track.Name ~= name and track.IsPlaying == true and name ~= "Attack" then
                track:Stop()
            end
        end
    end
end

function AnimalController:KnitInit()
    FishClientParts = Instance.new("Folder", workspace)
    FishClientParts.Name = "FishClientParts"
    MonkeyClientParts = Instance.new("Folder", workspace)
    MonkeyClientParts.Name = "MonkeyClientParts"

    local function fishAdded(child)
        local key = child:GetAttribute("Key")
        local tweenTime = child:GetAttribute("TweenTime")

        local tweenInfo = TweenInfo.new(
            tweenTime,
            Enum.EasingStyle.Linear,
            Enum.EasingDirection.InOut
        )

        local evilFish = Animals:FindFirstChild("EvilFish"):Clone()
        evilFish:SetAttribute("Key", key)
        evilFish.Parent = FishClientParts

        evilFish:PivotTo(child.CFrame)

        if self.curves[key] then
            local curve = BritzBezier.new(self.curves[key].startPos, self.curves[key].targetPos, self.curves[key].endPos)

            local tween1 = curve:CreateVector3Tween(
                evilFish.PrimaryPart,
                {"Position"},
                tweenInfo
            )
            local tween2 = curve:CreateCFrameTween(
                evilFish.PrimaryPart,
                {"CFrame"},
                tweenInfo
            )

            -- tween1:Play()
            tween2:Play()
        end
    end

    local function fishRemoved(child)
        local key = child:GetAttribute("Key")

        for _, model in FishClientParts:GetChildren() do
            if model:GetAttribute("Key") == key then
                model:Destroy()
            end
        end
    end

    local function monkeyAdded(child)
        local key = child:GetAttribute("Key")
        if key == nil then
            return
        end

        local foundAnimal
        for _, model in MonkeyClientParts:GetChildren() do
            if model:GetAttribute("Key") == key then
                foundAnimal = true
            end
        end
        if foundAnimal then
            return
        end

        local clone = Animals:FindFirstChild("EvilMonkey"):Clone()
        clone.Name = "EvilMonkey"
        
        clone:SetAttribute("Key", key)
        clone:SetAttribute("TweenTime", 0)
        clone:SetAttribute("Monkey", true)
        clone:SetAttribute("MonkeyKey", key)

        clone.Parent = MonkeyClientParts

        self.monkeys[key] = {}
        self.monkeys[key].dead = false
        self.monkeys[key].tracks = {}

        local monkeyHumanoid = clone:FindFirstChild("Humanoid")
        for _, anim in Animations:GetChildren() do
            local animator = monkeyHumanoid:FindFirstChild("Animator")
            if not animator then
                animator = Instance.new("Animator", monkeyHumanoid)
            end

            local track = animator:LoadAnimation(anim)
            if anim.Name == "Jump" then
                track.Ended:Connect(function()
                    self.monkeys[key].tracks["Fall"]:Play()
                end)
            end

            self.monkeys[key].tracks[anim.Name] = track
        end

        if child:GetAttribute("State") == "Run" then
            _playAnim(self.monkeys[key].tracks, child:GetAttribute("State"))
        end

        child:GetAttributeChangedSignal("State"):Connect(function()
            local state = child:GetAttribute("State")

            if not self.monkeys[key] or self.monkeys[key] and self.monkeys[key].dead == true then
                return
            end

            if state == "None" then
                _stopAnims(self.monkeys[key].tracks)
            else
                _playAnim(self.monkeys[key].tracks, state)
            end
        end)

        child:GetAttributeChangedSignal("TweenTime"):Connect(function()
            local tweenTime = child:GetAttribute("TweenTime")
            clone:SetAttribute("TweenTime", tweenTime)

            local tweenInfo = TweenInfo.new(
                tweenTime,
                Enum.EasingStyle.Linear,
                Enum.EasingDirection.InOut
            )

            if tweenTime > 0 and self.monkeyCurves[key] then
                local curve = BritzBezier.new(self.monkeyCurves[key].startPos, self.monkeyCurves[key].middlePos, self.monkeyCurves[key].finishPos)

                local tween1 = curve:CreateVector3Tween(
                    clone.PrimaryPart,
                    {"Position"},
                    tweenInfo
                )
                local tween2 = curve:CreateCFrameTween(
                    clone.PrimaryPart,
                    {"CFrame"},
                    tweenInfo
                )

                -- tween1:Play()
                -- tween2:Play()
            end
        end)
    end

    local function monkeyRemoved(child)
        local key = child:GetAttribute("Key")

        if self.monkeys[key] then
            _stopAnims(self.monkeys[key].tracks)
        end

        for _, model in MonkeyClientParts:GetChildren() do
            if model:GetAttribute("Key") == key then
                for _, part in model:GetDescendants() do
                    if part:IsA("Part") or part:IsA("BasePart") or part:IsA("MeshPart") then
                        if part.Name == "HumanoidRootPart" then
                            part.Anchored = false
                        else
                            part.CanCollide = true
                        end
                    end
                end

                model:SetAttribute("PickUp", true)
                model:SetAttribute("Dead", true)

                model:PivotTo(model:FindFirstChild("Torso").CFrame)
                -- model:Destroy()
            end
        end
    end

    Knit.OnStart():andThen(function()
        workspace:WaitForChild("FishParts").ChildAdded:Connect(fishAdded)
        workspace:WaitForChild("FishParts").ChildRemoved:Connect(fishRemoved)

        local monkeyParts = workspace:WaitForChild("MonkeyParts")
        for _, part in monkeyParts:GetChildren() do
            task.spawn(monkeyAdded, part)
        end
        monkeyParts.ChildAdded:Connect(monkeyAdded)
        workspace:WaitForChild("MonkeyParts").ChildRemoved:Connect(monkeyRemoved)
    end)

    RunService.Stepped:Connect(function(_timeGoneBy, step)
        for _, model in FishClientParts:GetChildren() do
            local key = model:GetAttribute("Key")

            -- for _, part in workspace:FindFirstChild("FishParts"):GetChildren() do
            --     if part:GetAttribute("Key") == key then
            --         model:PivotTo(part.CFrame)
            --     end
            -- end
        end

        for _, model in MonkeyClientParts:GetChildren() do
            local key = model:GetAttribute("Key")
            local tweenTime = model:GetAttribute("TweenTime")
            local isDead = model:GetAttribute("Dead")

            if isDead then
                
            else
                -- if tweenTime <= 0 then
                for _, part in workspace:FindFirstChild("MonkeyParts"):GetChildren() do
                    if part:GetAttribute("Key") == key then
                        model:PivotTo(part.CFrame)
                    end
                end
                -- end
            end
        end
    end)
end

function AnimalController:KnitStart()
    AnimalService = Knit.GetService("AnimalService")

    local function updateCurves(curves)
        self.curves = curves
    end

    local function updateMonkeyCurves(curves)
        self.monkeyCurves = curves
    end

    local function dealDamageOnClient(key, damage)
        for _, model in MonkeyClientParts:GetChildren() do
            if model:GetAttribute("Key") == key then
                local humanoid = model:FindFirstChild("Humanoid")
                if not humanoid then
                     return
                end

                humanoid.Health -= damage

                if humanoid.Health < 0 then
                    model:SetAttribute("PickUp", true)
                    Ragdoll.RagdollCharacter(model)
                end

                warn("Should have dealt damage.")
            end
        end
    end

    AnimalService.UpdateCurves:Connect(updateCurves)
    AnimalService.UpdateMonkeyCurves:Connect(updateMonkeyCurves)
    AnimalService.DealDamageOnClient:Connect(dealDamageOnClient)
end

return AnimalController