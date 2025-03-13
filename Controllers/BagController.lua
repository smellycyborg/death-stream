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
local Billboards = ReplicatedStorage:WaitForChild("Billboards")
local Functions = ReplicatedStorage:WaitForChild("Functions")
local WorldItems = ReplicatedStorage:WaitForChild("WorldItems")
local Npcs = ReplicatedStorage:WaitForChild("Npc")

local Knit = require(Packages:WaitForChild("knit"))
local Signal = require(Packages:WaitForChild("signal"))
local Roact = require(Packages:WaitForChild("roact"))
local RoactHooks = require(Packages:WaitForChild("roact-hooks"))
local RoactTemplate = require(Packages:WaitForChild("roact-template"))
local Items = require(Config:WaitForChild("Items"))
local _getClosestObject = require(Functions:WaitForChild("GetClosestObject"))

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
    buttonProcessing = false,

    buttons = {},
})

function BagController:KnitInit()
    local AudioController = Knit.GetController("AudioController")

    local playerGui = player:WaitForChild("PlayerGui")

    self._createMobileButton = function(action, title)
        if self.buttonProcessing then
            repeat
                task.wait()
            until not self.buttonProcessing
        end

        self.buttonProcessing = true

        if not table.find(self.buttons, action) then
            table.insert(self.buttons, action)
        end

        local TouchGui = playerGui:FindFirstChild("TouchGui")
        if not TouchGui then
            table.clear(self.buttons)
            self.buttonProcessing = false
            return
        end
        local TouchControlFrame = TouchGui:WaitForChild("TouchControlFrame")
        local JumpButton = TouchControlFrame:WaitForChild("JumpButton")

        local absSizeX, absSizeY = JumpButton.AbsoluteSize.X, JumpButton.AbsoluteSize.Y
        local absPositionX, absPositionY = JumpButton.AbsolutePosition.X, JumpButton.AbsolutePosition.Y

        if #self.buttons > 0 then
            local spacing = absSizeY * 1.7  -- Adjust spacing as needed
            local startOffset = -200  -- Base position
            local totalHeight = (#self.buttons - 1) * spacing  -- Total height occupied by all buttons
            local baseY = startOffset - (totalHeight / 2)  -- Center the buttons

            ContextActionService:SetImage(action, "rbxassetid://5713982324")
            ContextActionService:SetTitle(action, title)
            ContextActionService:SetPosition(action, UDim2.new(1, -75, 1, baseY + (totalHeight / #self.buttons) * (#self.buttons - 1)))
        end

        local button = ContextActionService:GetButton(action)
        if button then
            button.Size = UDim2.new(0, absSizeX * 0.6, 0, absSizeY * 0.6)
        end

        task.wait(0.25)
        
        self.buttonProcessing = false
    end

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
            return
        end
        
        if inputState == Enum.UserInputState.End and self.selected then
            local key = self.selected:GetAttribute("Key")
            
            BagService:AddItem(self.selected.Name, key):andThen(function(success)
                if success then
                    AudioController.Signals.PlaySoundFromClient:Fire("Store", player.Character:FindFirstChild("HumanoidRootPart"))
                    if self.selected then
                        self.selected:Destroy()
                    end
                end
            end)
        end
    end



    local function removeItem(actionName, inputState, inputObject)
        if inputState == Enum.UserInputState.End and not self.selected then
            BagService:RemoveItem():andThen(function(success)
                if success then
                    AudioController.Signals.PlaySoundFromClient:Fire("Drop", player.Character:FindFirstChild("HumanoidRootPart"))
                end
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
                    self._createMobileButton("StoreItem", "Store")
                elseif not self.objectHolding then
                    local bagAmount = player:FindFirstChild("Bag") and player:FindFirstChild("Bag").Value or 0
                    ContextActionService:BindAction(
                        "RemoveItem",
                        removeItem,
                        bagAmount > 0,
                        Enum.KeyCode.ButtonR2,
                        Enum.KeyCode.F
                    )
                    self._createMobileButton("RemoveItem", "Drop")
                end
            end

            self.updateHandle(self.hasBag, self.selected, self.objectHolding, self.hatchObject, self.nearHatch, self.hasTool)

            BagService:UpdateBagsBro():andThen(function()
            
            end)
        end)
        character.ChildRemoved:Connect(function(child)
            if child:IsA("Tool") then
                self.hasTool = false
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
                    Adornee = selected,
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
                    if self.selected then
                        self.selected:Destroy()
                    end

                    self.objectHolding = name ~= "Zombie" and WorldItems:FindFirstChild(name):Clone() or Npcs:FindFirstChild(name):Clone()

                    if self.objectHolding:GetAttribute("Zombie") then
                        self.objectHolding:SetAttribute("PickUp", true)
                    end

                    self.objectHolding:SetAttribute("Key", key)

                    if self.objectHolding:IsA("Model") then
                        for _, instance in self.objectHolding:GetDescendants() do
                            if instance:IsA("MeshPart") or instance:IsA("Part") then
                                instance.Anchored = true
                            end
                        end
                    else
                        self.objectHolding.Anchored = true
                    end

                    self.objectHolding.Parent = workspace

                    itemHighlight.Adornee = self.objectHolding

                    -- warn("BagService:HoldItem() -> Player should be carrying world item.")
                end

                self.processingHold = false
            end)
        elseif inputState == Enum.UserInputState.End and self.objectHolding then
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

    RunService.Stepped:Connect(function(timeGoneBy)
        task.spawn(function()
            for index, action in self.buttons do
                local boundInfo = ContextActionService:GetBoundActionInfo(action)
                if boundInfo and boundInfo.inputTypes == nil then
                    table.remove(self.buttons, index)
                end
            end
        end)

        if self.processingHold then
            return
        end
        local character = player.Character
        if not character then
            return
        end

        local rootPart = character:FindFirstChild("HumanoidRootPart")
        if not rootPart then
            return
        end

        if self.objectHolding then
            local lookVector = rootPart.CFrame.LookVector
            local newPosition = rootPart.Position + (lookVector * 5)

            if self.objectHolding:IsA("Model") then
                self.objectHolding:SetPrimaryPartCFrame(CFrame.new(newPosition))
            else
                self.objectHolding.Position = newPosition
            end
        end

        local hatchDistance = (rootPart.Position - workspace:FindFirstChild("Boat"):FindFirstChild("HatchPromptPart").Position).Magnitude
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

            self.updateHandle(self.hasBag, self.selected, self.objectHolding, self.hatchObject, self.nearHatch, self.hasTool)

            if not self.hasTool then
                ContextActionService:BindAction(
                    "PickUp",
                    pickUpItem,
                    true,
                    Enum.KeyCode.ButtonA,
                    Enum.UserInputType.MouseButton1
                )
                self._createMobileButton("PickUp", "Hold")
            end
            
            if self.hasBag and not self.objectHolding then
                ContextActionService:BindAction(
                    "StoreItem",
                    storeItem,
                    true,
                    Enum.KeyCode.ButtonR2,
                    Enum.KeyCode.F
                )
                self._createMobileButton("StoreItem", "Store")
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
                self._createMobileButton("RemoveItem", "Drop")
            end

            self.updateHandle(self.hasBag, self.selected, self.objectHolding, self.hatchObject, self.nearHatch, self.hasTool)
        end
    end)

    ContextActionService.LocalToolUnequipped:Connect(function()

    end)
end

function BagController:KnitStart()
    BagService = Knit.GetService("BagService")

    local function spawnWorldItem(name, userId, uniqueKey, pos)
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

        local clone = name ~= "Zombie" and WorldItems:FindFirstChild(name):Clone() or Npcs:FindFirstChild(name):Clone()

        local newPosition = pos or rootPart.Position + (lookVector * 5)

        if clone:IsA("Model") then
            clone.PrimaryPart.Position = newPosition
        else
            clone.Position = newPosition
        end

        if userId then
            clone:SetAttribute("LastPlayer", plr.UserId)
        end

        clone:SetAttribute("FuelReady", true)
        clone:SetAttribute("Key", uniqueKey)
        clone:SetAttribute("PickUp", true)

        clone.Parent = workspace:FindFirstChild("WorldItems")

        self.objectHolding = nil
    end

    BagService.UpdateBags:Connect(function(uniqueKey)
        for _, obj in workspace.WorldItems:GetChildren() do
            if obj:GetAttribute("Key") == uniqueKey then
                obj:Destroy()
            end
        end

        self.updateHandle(self.hasBag, self.selected, self.objectHolding, self.hatchObject, self.nearHatch, self.hasTool)
    end)

    BagService.SpawnWorldItem:Connect(spawnWorldItem)
    self.Signals.SpawnWorldItemFromClient:Connect(spawnWorldItem)

    BagService.DestroyItem:Connect(function(key)
        for _, obj in workspace.WorldItems:GetChildren() do
            if obj:GetAttribute("Key") == key then
                obj:Destroy()
            end
        end
    end)
end

return BagController