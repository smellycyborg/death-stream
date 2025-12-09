local ContextActionService = game:GetService("ContextActionService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Config = ReplicatedStorage:WaitForChild("Config")
local Functions = ReplicatedStorage:WaitForChild("Functions")
local Billboards = ReplicatedStorage:WaitForChild("Billboards")

local Knit = require(Packages:WaitForChild("knit"))
local Signal = require(Packages:WaitForChild("signal"))
local Roact = require(Packages:WaitForChild("roact"))
local RoactHooks = require(Packages:WaitForChild("roact-hooks"))
local RoactTemplate = require(Packages:WaitForChild("roact-template"))
local Items = require(Config:WaitForChild("Items"))
local _getClosestObject = require(Functions:WaitForChild("GetClosestObject"))

local StoreItem = RoactTemplate.fromInstance(Roact, Billboards:WaitForChild("StoreItem"))
local TakeOutYourWallet = RoactTemplate.fromInstance(Roact, Billboards:WaitForChild("TakeOutYourWallet"))
local Money = RoactTemplate.fromInstance(Roact, Billboards:WaitForChild("Money"))

local player = Players.LocalPlayer

local StoreController = Knit.CreateController({
    Name = "StoreController",

    selected = nil,

    hasWallet = false,
    buttonProcessing = false,

    buttons = {},
})

function StoreController:KnitInit()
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

    local function characterAdded(character)
        character.ChildAdded:Connect(function(child)
            if child.Name == "Wallet" then
                self.hasWallet = true
                self.updateHandle(self.selected, self.hasWallet)

                StoreService:UpdateWalletsBro():andThen(function()
                end)
            end
        end)
        character.ChildRemoved:Connect(function(child)
            if child.Name == "Wallet" then
                self.hasWallet = false
                self.updateHandle(self.selected, self.hasWallet)

                StoreService:UpdateWalletsBro():andThen(function()
                end)
            end
        end)
    end

    if player.Character then
        task.spawn(characterAdded, player.Character)
    end
    player.CharacterAdded:Connect(characterAdded)

    local itemHighlight = Instance.new("Highlight")
    itemHighlight.Name = "RngObjecthighlight"
    itemHighlight.Enabled = true
    itemHighlight.FillTransparency = 1
    itemHighlight.Parent = player

    local function _getItemInfo(name)
        for _key, tab in Items do
            for _index, info in tab do
                if info.name == name then
                    return info
                end
            end
        end
    end

    local function storeItems(props, hooks)
        local selected = props.selected -- a model or nil
        local hasWallet = props.hasWallet

        local itemInfo, displayName, price = {}, "", ""
        if selected then
            itemInfo = _getItemInfo(selected.Name)
            if itemInfo then
                displayName = itemInfo.displayName
                price = itemInfo.price
            end
        end

        local priceText = "$" .. tostring(price)

        local wallets = {}
        for _, plr in Players:GetPlayers() do
            local char = plr.Character
            if not char then
                continue
            end

            local wallet = char:FindFirstChild("Wallet")
            local currency = plr:FindFirstChild("Currency") and plr:FindFirstChild("Currency").Value or 0
            local currencyText = "$" .. math.ceil(currency)

            wallets[#wallets+1] = Roact.createElement(Money, {
                [RoactTemplate.Root] = {
                    Enabled = wallet ~= nil,
                    Adornee = wallet,
                },
                MoneyLabel = {
                    Text = currencyText,
                }
            })
        end

        local component
        if selected ~= nil and hasWallet then
            component = Roact.createElement(StoreItem, {
                [RoactTemplate.Root] = {
                    Enabled = selected ~= nil,
                    Adornee = selected and selected:FindFirstChild("PromptPart") or nil,
                },
                NameLabel = {
                    Text = displayName,
                },
                PriceLabel = {
                    Text = priceText,
                }
            })
        elseif not hasWallet then
            component = Roact.createElement(TakeOutYourWallet, {
                [RoactTemplate.Root] = {
                    Enabled = selected ~= nil,
                    Adornee = selected and selected:FindFirstChild("PromptPart") or nil,
                },
            })
        end

        return Roact.createElement("ScreenGui", {
            ResetOnSpawn = false,
        }, {
            StoreItemBillboard = component,
            Wallets = Roact.createFragment(wallets)
        })
    end

    local StoreItemsRoact = RoactHooks.new(Roact)(storeItems)

    local handle = Roact.mount(Roact.createElement(StoreItemsRoact, {
        selected = nil,
        hasWallet = nil,
    }), playerGui, "StoreItems")

    self.updateHandle = function(selected, hasWallet)
        Roact.update(handle, Roact.createElement(StoreItemsRoact, {
            selected = selected,
            hasWallet = hasWallet
        }), playerGui, "StoreItems")
    end

    local function buyItem(actionName, inputState, inputObject)
        if inputState == Enum.UserInputState.End and self.selected and self.hasWallet then
            local itemInfo = _getItemInfo(self.selected.Name)

            StoreService:BuyItem(self.selected.Name):andThen(function(hasPurchased)
                if hasPurchased then
                    -- print("Player has purchased store item.")
                end
            end)
        end
    end

    local function onStepped(timeGoneBy, step)
        task.spawn(function()
            for index, action in self.buttons do
                local boundInfo = ContextActionService:GetBoundActionInfo(action)
                if boundInfo and boundInfo.inputTypes == nil then
                    table.remove(self.buttons, index)
                end
            end
        end)

        local character = player.Character
        if not character then
            return
        end

        local rootPart = character:FindFirstChild("HumanoidRootPart")
        if not rootPart then
            return
        end

        local closestItem = _getClosestObject(rootPart, workspace:WaitForChild("StoreItems"):GetChildren())
        if closestItem and closestItem ~= self.selected and not self.isTasking then
            self.isTasking = true
            self.selected = closestItem

            itemHighlight.Parent = closestItem

            self.updateHandle(self.selected, self.hasWallet)

            ContextActionService:BindAction(
                "BuyStoreItem", 
                buyItem, 
                true, 
                Enum.KeyCode.ButtonA,
                Enum.KeyCode.E
            )
            self._createMobileButton("BuyStoreItem", "Buy")
            self.isTasking = false
        elseif closestItem == nil and self.selected ~= nil and not self.isTasking then
            self.isTasking = true
            self.selected = nil

            ContextActionService:UnbindAction("BuyStoreItem")

            itemHighlight.Parent = player

            self.updateHandle(self.selected, self.hasWallet)
            self.isTasking = false
        end
    end

    RunService.Stepped:Connect(onStepped)
end

function StoreController:KnitStart()
    StoreService = Knit.GetService("StoreService")

    StoreService.UpdateWallets:Connect(function()
        self.updateHandle(self.selected, self.hasWallet)
    end)
end

return StoreController