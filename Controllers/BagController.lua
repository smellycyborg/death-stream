--[[

    // Note:  for item pick up, Attributes need to be set (DisplayName="", Fuel=ifany, TradeValue=1, PickUp=true)
                and primary part (if model) must be set

]]

local ContextActionService = game:GetService("ContextActionService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Config = ReplicatedStorage:WaitForChild("Config")
local Classes = ReplicatedStorage:WaitForChild("Classes")
local Billboards = ReplicatedStorage:WaitForChild("Billboards")
local Functions = ReplicatedStorage:WaitForChild("Functions")
local WorldItems = ReplicatedStorage:WaitForChild("WorldItems")
local Npcs = ReplicatedStorage:WaitForChild("Npc")
local Animals = ReplicatedStorage:WaitForChild("Animals")

local Knit = require(Packages:WaitForChild("knit"))
local Signal = require(Packages:WaitForChild("signal"))
local Roact = require(Packages:WaitForChild("roact"))
local RoactHooks = require(Packages:WaitForChild("roact-hooks"))
local RoactTemplate = require(Packages:WaitForChild("roact-template"))
local Items = require(Config:WaitForChild("Items"))
local _getClosestObject = require(Functions:WaitForChild("GetClosestObject"))
local Ragdoll = require(Classes:WaitForChild("Ragdoll"))
local Rarity = require(Config:WaitForChild("Rarity"))
local WorldItemsConfig = require(Config:WaitForChild("WorldItemsConfig"))

local Bag = RoactTemplate.fromInstance(Roact, Billboards:WaitForChild("Bag"))
local WorldItem = RoactTemplate.fromInstance(Roact, Billboards:WaitForChild("WorldItem"))
local HatchPrompt = RoactTemplate.fromInstance(Roact, Billboards:WaitForChild("HatchTips"))

local player = Players.LocalPlayer

local HOLD = true
local LET_GO = false
local MAX_HATCH_DISTANCE = 15

local BagController = Knit.CreateController({
    Name = "BagController",

    Signals = {
        SpawnWorldItemFromClient = Signal.new(),
    },

    selected = nil,
    objectHolding = nil,
    hatchObject = nil,

    hasBag = false,
    nearHatch = false,
})

function BagController:KnitInit()
    local AudioController = Knit.GetController("AudioController")
    local MobileController = Knit.GetController("MobileController")

    local playerGui = player:WaitForChild("PlayerGui")

    task.spawn(function()
        itemHighlight = Instance.new("Highlight")
        itemHighlight.Name = "ItemHighlight"
        itemHighlight.Enabled = true
        itemHighlight.FillTransparency = 1
        itemHighlight.Adornee = nil
        itemHighlight.Parent = player
    end)

    local function storeItem(actionName, inputState, inputObject)
        if self.objectHolding ~= nil then
            warn("object holding is not nil so cannot store item.")
            return
        end

        local bagAmount = player:FindFirstChild("Bag") and player:FindFirstChild("Bag").Value or 0
        local bagCapacity = player:FindFirstChild("BagCapacity") and player:FindFirstChild("BagCapacity").Value or 10

        if bagAmount >= bagCapacity then
            return
        end
        
        if inputState == Enum.UserInputState.End and self.selected and not self.processingStore then
            self.processingStore = true
            local key = self.selected:GetAttribute("Key")
            
            BagService:AddItem(self.selected.Name, key):andThen(function(success)
                if success then
                    AudioController.Signals.PlaySoundFromClient:Fire("Store", player.Character:FindFirstChild("HumanoidRootPart"))
                    if self.selected then
                        self.selected:Destroy()
                    end

                    self.processingStore = false
                end
            end)
        end
    end

    local function removeItem(actionName, inputState, inputObject)
        if inputState == Enum.UserInputState.End and not self.selected then
            local bagAmount = player:FindFirstChild("Bag") and player:FindFirstChild("Bag").Value or 0
            if bagAmount <= 0 then
                return
            end
            
            BagService:RemoveItem():andThen(function(success, bagCapacity)
                if success then
                    AudioController.Signals.PlaySoundFromClient:Fire("Drop", player.Character:FindFirstChild("HumanoidRootPart"))

                    if bagCapacity <= 0 then
                        ContextActionService:UnbindAction("RemoveItem")
                    end
                end
            end)
        end
    end

    local function pickUpItem(actionName, inputState, inputObject)
        if self.processingHold then
            return
        end

        if inputState == Enum.UserInputState.Begin and self.selected and not self.objectHolding then
            self.processingHold = true

            local name = self.selected.Name
            local key = self.selected:GetAttribute("Key")

            BagService:HoldItem(self.selected, name, HOLD, key):andThen(function(success)
                if success then
                    ContextActionService:UnbindAction("StoreItem")
                    ContextActionService:UnbindAction("RemoveItem")
                    -- ContextActionService:UnbindAction("PickUp")
                    -- ContextActionService:BindAction(
                    --     "PickUp",
                    --     pickUpItem,
                    --     true,
                    --     Enum.KeyCode.ButtonA,
                    --     Enum.UserInputType.MouseButton1
                    -- )
                    -- MobileController:AddMobileButton("PickUp", "Unhold")

                    if self.selected then
                        self.selected:Destroy()
                    end


                    if name == "Zombie" or name == "Indian" or name == "EvilGirl" then
                        self.objectHolding = Npcs:FindFirstChild(name):Clone()
                    elseif name == "EvilMonkey" then
                        self.objectHolding = Animals:FindFirstChild(name):Clone()
                    else
                        self.objectHolding = WorldItems:FindFirstChild(name):Clone()
                    end

                    if self.objectHolding:GetAttribute("Zombie") or self.objectHolding:GetAttribute("Indian") or self.objectHolding:GetAttribute("Monkey") then
                        self.objectHolding:SetAttribute("PickUp", true)
                    end

                    self.objectHolding:SetAttribute("Key", key)

                    if self.objectHolding:IsA("Model") then
                        for _, instance in self.objectHolding:GetDescendants() do
                            if instance:IsA("MeshPart") or instance:IsA("Part") then
                                if self.objectHolding.Name == "Zombie" and instance.Name ~= "Torso" or self.objectHolding.Name == "Indian" and instance.Name ~= "Torso"
                                or self.objectHolding.Name == "EvilMonkey" and instance.Name ~= "Torso" or self.objectHolding.Name == "EvilGirl" and instance.Name ~= "Torso" then
                                    continue
                                end

                                instance.Anchored = true
                            end
                        end
                    else
                        self.objectHolding.Anchored = true
                    end

                    if self.objectHolding.Name == "Zombie" or self.objectHolding.Name == "Indian" or self.objectHolding.Name == "EvilMonkey" or self.objectHolding.Name == "EvilGirl" then
                        Ragdoll.RagdollCharacter(self.objectHolding)
                        self.objectHolding.Torso.Anchored = true
                        self.objectHolding.PrimaryPart.Anchored = true
                    end

                    self.objectHolding.Parent = workspace

                    itemHighlight.Adornee = self.objectHolding
                    if WorldItemsConfig[self.objectHolding.Name] then
                        itemHighlight.OutlineColor = Rarity[WorldItemsConfig[self.objectHolding.Name].rarity]
                    else
                        itemHighlight.OutlineColor = Color3.new(255, 255, 255)
                    end

                    -- warn("BagService:HoldItem() -> Player should be carrying world item.", self.objectHolding)
                else
                    warn("Hold was unsuccessful, something fud up.")
                end

                self.processingHold = false
            end)
        elseif inputState == Enum.UserInputState.End and self.objectHolding then
            -- warn("Supposed to be dropping monkey..")
            self.processingHold = true
            local name = self.objectHolding.Name

            BagService:HoldItem(self.selected, name, LET_GO, self.objectHolding:GetAttribute("Key")):andThen(function(success)
                if success then
                    -- warn("BagService:HoldItem() -> Player should have dropped item.")
                else
                    -- warn("BagService:HoldItem() -> Could not drop item for whatever reason..")
                end

                self.processingHold = false
            end)
        end
    end

    local function characterAdded(character)
        character.ChildAdded:Connect(function(child)
            if child:IsA("Tool") and child.Name ~= "Bag" then
                if child.Name ~= "Wallet" and child.Name ~= "Compass" then
                    self.hasTool = true
                end
            end

            if child.Name == "Bag" then
                self.hasBag = true

                if self.selected and not self.objectHolding then
                    ContextActionService:BindAction(
                        "StoreItem",
                        storeItem,
                        true,
                        Enum.KeyCode.ButtonR2,
                        Enum.KeyCode.F
                    )
                    MobileController:AddMobileButton("StoreItem", "Store")
                elseif not self.objectHolding then
                    local bagAmount = player:FindFirstChild("Bag") and player:FindFirstChild("Bag").Value or 0
                    ContextActionService:BindAction(
                        "RemoveItem",
                        removeItem,
                        bagAmount > 0,
                        Enum.KeyCode.ButtonR2,
                        Enum.KeyCode.F
                    )
                    MobileController:AddMobileButton("RemoveItem", "Drop")
                end

            -- if we are holding something and we try equipping something that is not our bag
            -- then get rid of the object we are holding
            elseif self.objectHolding then
                self.processingHold = true
                local name = self.objectHolding.Name
    
                BagService:HoldItem(self.selected, name, LET_GO, self.objectHolding:GetAttribute("Key")):andThen(function(success)
                    if success then
                        -- warn("BagService:HoldItem() -> Player should have dropped item.")
                    else
                        -- warn("BagService:HoldItem() -> Could not drop item for whatever reason..")
                    end
    
                    self.processingHold = false
                end)
            end

            self.updateHandle(self.hasBag, self.selected, self.objectHolding, self.hatchObject, self.nearHatch, self.hasTool)

            BagService:UpdateBagsBro():andThen(function()
            
            end)
        end)
        character.ChildRemoved:Connect(function(child)
            if child:IsA("Tool") then
                self.hasTool = false

                ContextActionService:BindAction(
                    "PickUp",
                    pickUpItem,
                    true,
                    Enum.KeyCode.ButtonA,
                    Enum.UserInputType.MouseButton1
                )

                MobileController:AddMobileButton("PickUp", "Hold")
            end

            if child.Name == "Bag" then
                self.hasBag = false

                ContextActionService:UnbindAction("StoreItem")
                ContextActionService:UnbindAction("RemoveItem")
            end

            self.updateHandle(self.hasBag, self.selected, self.objectHolding, self.hatchObject, self.nearHatch, self.hasTool)

            BagService:UpdateBagsBro():andThen(function()
            
            end)
        end)
    end

    Knit.OnStart():andThen(function()
        if player.Character then
            task.spawn(characterAdded, player.Character)
        end
        player.CharacterAdded:Connect(characterAdded)
    end)


    local function _getPickUps()
        local pickUps = {}
        for _, object in workspace:GetDescendants() do
            if object:GetAttribute("PickUp") then
                table.insert(pickUps, object)
            end
        end
        return pickUps
    end

    local function bagRoact(props, hooks)
        local hasBag = props.hasBag
        local selected = props.selected
        local objectHolding = props.objectHolding
        local hatchObject = props.hatchObject
        local nearHatch = props.nearHatch
        local hasTool = props.hasTool

        local displayName = ""
        if selected ~= nil then
            displayName = selected:GetAttribute("DisplayName") or ""
        end

        local bags = {}
        for _, plr in Players:GetPlayers() do
            local char = plr.Character
            if not char then
                continue
            end

            local bag = char:FindFirstChild("Bag")
            local bagAmount = plr:FindFirstChild("Bag") and plr:FindFirstChild("Bag").Value or 0
            local bagCapacity = plr:FindFirstChild("BagCapacity") and plr:FindFirstChild("BagCapacity").Value or 10
            local bagAmountText = bagAmount .. "/" .. bagCapacity

            bags[#bags+1] = Roact.createElement(Bag, {
                [RoactTemplate.Root] = {
                    Enabled = bag ~= nil,
                    Adornee = bag,
                },
                BagLabel = {
                    Text = bagAmountText,
                }
            })
        end

        local selectedAdornee = selected
        if self.processingStore or self.processingHold then
            selectedAdornee = nil
        elseif selected then
            if selected.Name == "Zombie" or selected.Name == "Indian" or selected.Name == "EvilMonkey" or selected.Name == "EvilGirl" then
                selectedAdornee = selected:FindFirstChild("Torso")
                if not selectedAdornee then
                    selectedAdornee = nil
                end
            end
        end

        return Roact.createElement("ScreenGui", {
            ResetOnSpawn = false,
        }, {
            Bags = Roact.createFragment(bags),
            Hatch = Roact.createElement(HatchPrompt, {
                [RoactTemplate.Root] = {
                    Enabled = nearHatch,
                    Adornee = workspace:FindFirstChild("Boat") and workspace:FindFirstChild("Boat"):FindFirstChild("HatchPromptPart") or nil,
                },
                Warning = {
                    Visible = hatchObject ~= nil,
                }
            }),

            ClosestObject = Roact.createElement(WorldItem, {
                [RoactTemplate.Root] = {
                    Enabled = selected ~= nil and objectHolding == nil,
                    Adornee = selectedAdornee,
                },

                NameLabel = {
                    Text = "[" .. displayName .. "]",
                    Visible = selected ~= nil,
                },

                PickUpLabel = {
                    Text = not hasBag and "Take out your bag." or "Store item in bag.",
                    TextColor3 = not hasBag and Color3.fromRGB(255, 239, 58) or Color3.fromRGB(255, 255, 255),
                },

                HoldLabel = {
                    Text = not hasTool and "Hold to pick up." or "Put away your tool.",
                    TextColor3 = hasTool and Color3.fromRGB(255, 239, 58) or Color3.fromRGB(255, 255, 255),
                }
            })
        })
    end

    local BagRoact = RoactHooks.new(Roact)(bagRoact)

    local handle = Roact.mount(Roact.createElement(BagRoact, {
        hasBag = nil,
        selected = nil,
        objectHolding = nil,
        hatchObject = nil,
        nearHatch = false,
        hasTool = false,
    }), playerGui, "Bag")

    self.updateHandle = function(hasBag, selected, objectHolding, hatchObject, nearHatch, hasTool)
        Roact.update(handle, Roact.createElement(BagRoact, {
            hasBag = hasBag,
            selected = selected,
            objectHolding = objectHolding,
            hatchObject = hatchObject,
            nearHatch = nearHatch,
            hasTool = hasTool,
        }), playerGui, "Bag")
    end

    local isTasking = false
    RunService.Stepped:Connect(function(timeGoneBy)

        -- if self.processingHold then
        --     return
        -- end
        local character = player.Character
        if not character then
            return
        end

        local rootPart = character:FindFirstChild("HumanoidRootPart")
        if not rootPart then
            return
        end

        local boat = workspace:FindFirstChild("Boat")
        if not boat then
            return
        end

        local hatchPrompt = boat:FindFirstChild("HatchPromptPart")
        if not hatchPrompt then
            return
        end

        if isTasking then
            return
        end

        isTasking = true

        if not self.objectHolding and self.hasRagdoll then
            self.hasRagdoll = false
        end

        if self.objectHolding and not self.processingHold then
            local lookVector = rootPart.CFrame.LookVector
            local newPosition = rootPart.Position + (lookVector * 5)

            if self.objectHolding:IsA("Model") then
                self.objectHolding:SetPrimaryPartCFrame(CFrame.new(newPosition))
            else
                self.objectHolding.Position = newPosition
            end
        end

        local hatchDistance = (rootPart.Position - hatchPrompt.Position).Magnitude
        if hatchDistance <= MAX_HATCH_DISTANCE and self.nearHatch == false then
            self.nearHatch = true

            self.updateHandle(self.hasBag, self.selected, self.objectHolding, self.hatchObject, self.nearHatch, self.hasTool)

            self.regionTask = task.spawn(function()
                while self.nearHatch == true and task.wait() do
                    local parts = workspace:GetPartsInPart(workspace:FindFirstChild("Boat"):FindFirstChild("FuelPart"))

                    local foundCurrent
                    for _, part in parts do

                        if part:GetAttribute("Fuel") and self.hatchObject ~= part
                        or part.Parent:GetAttribute("Fuel") and self.hatchObject ~= part.Parent then
                            self.hatchObject = part

                            self.updateHandle(self.hasBag, self.selected, self.objectHolding, self.hatchObject, self.nearHatch, self.hasTool)

                            foundCurrent = true
                        elseif self.hatchObject == part then
                            foundCurrent = true
                        end
                    end

                    if not foundCurrent and self.hatchObject then
                        self.hatchObject = nil
                        self.updateHandle(self.hasBag, self.selected, self.objectHolding, self.hatchObject, self.nearHatch, self.hasTool)
                    end
                end
            end)
        elseif hatchDistance > MAX_HATCH_DISTANCE and self.nearHatch == true then
            if self.regionTask then
                task.cancel(self.regionTask)
            end

            self.nearHatch = false

            self.updateHandle(self.hasBag, self.selected, self.objectHolding, self.hatchObject, self.nearHatch, self.hasTool)
        end

        local pickUps = _getPickUps()
        local closestObject = _getClosestObject(rootPart, pickUps, 7, "Error:  Pick Ups failed")
        if closestObject and self.selected ~= closestObject then
        -- if closestObject then
            self.selected = closestObject

            itemHighlight.Adornee = closestObject
            if WorldItemsConfig[self.selected.Name] then
                itemHighlight.OutlineColor = Rarity[WorldItemsConfig[self.selected.Name].rarity]
            else
                itemHighlight.OutlineColor = Color3.new(255, 255, 255)
            end

            self.updateHandle(self.hasBag, self.selected, self.objectHolding, self.hatchObject, self.nearHatch, self.hasTool)

            if not self.hasTool then
                ContextActionService:BindAction(
                    "PickUp",
                    pickUpItem,
                    true,
                    Enum.KeyCode.ButtonA,
                    Enum.UserInputType.MouseButton1
                )
                local holdString
                if self.objectHolding then
                    holdString = "Drop"
                else
                    holdString = "Hold"
                end
                
                MobileController:AddMobileButton("PickUp", holdString)
            end
            
            local bagAmount = player:FindFirstChild("Bag") and player:FindFirstChild("Bag").Value or 0
            local bagCapacity = player:FindFirstChild("BagCapacity") and player:FindFirstChild("BagCapacity").Value or 10
            if self.hasBag and not self.objectHolding then
                ContextActionService:BindAction(
                    "StoreItem",
                    storeItem,
                    bagAmount < bagCapacity,
                    Enum.KeyCode.ButtonR2,
                    Enum.KeyCode.F
                )
                MobileController:AddMobileButton("StoreItem", "Store")
            end
        elseif closestObject == nil and self.selected ~= nil then
            self.selected = nil
            itemHighlight.Adornee = nil

            ContextActionService:UnbindAction("PickUp")
            if self.hasBag and not self.objectHolding then
                ContextActionService:UnbindAction("StoreItem")

                local bagAmount = player:FindFirstChild("Bag") and player:FindFirstChild("Bag").Value or 0
                ContextActionService:BindAction(
                    "RemoveItem",
                    removeItem,
                    bagAmount > 0,
                    Enum.KeyCode.ButtonR2,
                    Enum.KeyCode.F
                )
                MobileController:AddMobileButton("RemoveItem", "Drop")
            end

            self.updateHandle(self.hasBag, self.selected, self.objectHolding, self.hatchObject, self.nearHatch, self.hasTool)
        end

        isTasking = false
    end)

    ContextActionService.LocalToolUnequipped:Connect(function()

    end)
end

function BagController:KnitStart()
    BagService = Knit.GetService("BagService")

    self.spawnWorldItem = function(name, userId, uniqueKey, pos)
        for _, obj in workspace.WorldItems:GetChildren() do
            if obj:GetAttribute("Key") == uniqueKey then
                obj:Destroy()
            end
        end

        itemHighlight.Adornee = nil

        if self.objectHolding then
            self.objectHolding:Destroy()
        end

        local plr, character, rootPart, lookVector
        if userId then
            plr = Players:GetPlayerByUserId(userId)
            character = plr.Character
            if not character then
                return
            end

            rootPart = character:FindFirstChild("HumanoidRootPart")
            if not rootPart then
                return
            end

            lookVector = rootPart.CFrame.LookVector
        end

        local clone
        if name == "Zombie" or name == "Indian" or name == "EvilGirl" then
            clone = Npcs:FindFirstChild(name):Clone()
        elseif name == "EvilMonkey" then
            clone = Animals:FindFirstChild(name):Clone()
        else
            clone = WorldItems:FindFirstChild(name):Clone()
        end

        local newPosition = pos or rootPart.Position + (lookVector * 5)

        if userId then
            clone:SetAttribute("LastPlayer", plr.UserId)
        end

        clone:SetAttribute("FuelReady", true)
        clone:SetAttribute("Key", uniqueKey)
        clone:SetAttribute("PickUp", true)

        clone.Parent = workspace:FindFirstChild("WorldItems")
        if clone:IsA("Model") then
            if name == "Zombie" or name == "Indian" or name == "EvilMonkey" or name == "EvilGirl" then
                for _, part in clone:GetDescendants() do
                    if part:IsA("Model") and part.Name == "Bow" then
                        part:Destroy()
                    end

                    if part:IsA("Part") or part:IsA("BasePart") or part:IsA("MeshPart") then
                        -- if part.Name ~= "HumanoidRootPart" then
                            part.CanCollide = true
                        -- end

                        part.Anchored = false
                    end
                end

                Ragdoll.RagdollCharacter(clone)
            end

            clone:MoveTo(newPosition)
        else
            clone.Position = newPosition
        end

        if userId == player.UserId then
            self.objectHolding = nil
            self.processingHold = false
        end
    end

    BagService.UpdateBags:Connect(function(uniqueKey)
        for _, obj in workspace.WorldItems:GetChildren() do
            if obj:GetAttribute("Key") == uniqueKey then
                obj:Destroy()
            end
        end

        self.updateHandle(self.hasBag, self.selected, self.objectHolding, self.hatchObject, self.nearHatch, self.hasTool)
    end)

    BagService.SpawnWorldItem:Connect(self.spawnWorldItem)
    self.Signals.SpawnWorldItemFromClient:Connect(self.spawnWorldItem)

    BagService.DestroyItem:Connect(function(key)
        for _, obj in workspace:GetDescendants() do
            if self.objectHolding ~= obj and obj:GetAttribute("Key") == key then
                obj:Destroy()
            end
        end
    end)
end

return BagController