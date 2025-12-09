local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Functions = ReplicatedStorage:WaitForChild("Functions")

local Knit = require(Packages:WaitForChild("knit"))
local GetClosestObject = require(Functions:WaitForChild("GetClosestObject"))
local TopBar = require(Packages:WaitForChild("topbarplus"))
TopBar.IconController.voiceChatEnabled = true

local player = Players.LocalPlayer

local MORE_BAG_ID = 3240453943
local HUNDRED_MONEY = 3240459243
local REVIVE_ID = 3240454557

local X2_MONEY = 1106952110
local X25_BOAT_SPEED = 1106922080
local BEGINNER_WEAPONS = 1105677623

local ProductController = Knit.CreateController({
    Name = "ProductController",

})

function ProductController:KnitInit()
    MobileController = Knit.GetController("MobileController")

    buyDrop = TopBar.new()
    :setRight()
    :setLabel("Buy")
    :setDropdown({
        TopBar.new()
            :setLabel("+5 Bag Capacity")
            :bindEvent("selected", function()
                MarketplaceService:PromptProductPurchase(player, MORE_BAG_ID)
            end)
            ,
        TopBar.new()
            :setLabel("Revive")
            :bindEvent("selected", function()
                MarketplaceService:PromptProductPurchase(player, REVIVE_ID)
            end)
            ,
        TopBar.new()
            :setLabel("$100 Money")
            :bindEvent("selected", function()
                MarketplaceService:PromptProductPurchase(player, HUNDRED_MONEY)
            end)
            ,
    })

    buyDrop.selected:Connect(function()
        gamepassDrop:deselect()
    end)

    gamepassDrop = TopBar.new()
    :setRight()
    :setLabel("Gamepass")
    :setDropdown({
        TopBar.new()
            :setLabel("x25% Boat Speed")
            :bindEvent("selected", function()
                MarketplaceService:PromptProductPurchase(player, X25_BOAT_SPEED)
            end)
            ,
        TopBar.new()
            :setLabel("Beginner Weapons")
            :bindEvent("selected", function()
                MarketplaceService:PromptProductPurchase(player, BEGINNER_WEAPONS)
            end)
            ,
        TopBar.new()
            :setLabel("x2 Money")
            :bindEvent("selected", function()
                MarketplaceService:PromptProductPurchase(player, X2_MONEY)
            end)
            ,
    })

    gamepassDrop.selected:connect(function()
        buyDrop:deselect()
    end)

    RunService.Stepped:Connect(function(timeGoneBy, step)
        if isTasking then
            return
        end

        isTasking = true

        local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not rootPart then
            isTasking = false

            return
        end

        local Products = {}
        for _, model in workspace:GetChildren() do
            if model:IsA("Model") and model.Name == "GearStore" or model:IsA("Model") and model.Name == "TradePost" then
                for _, folder in model:GetChildren() do
                    if folder:IsA("Folder") and folder.Name == "Products" then
                        for _, mod in folder:GetChildren() do
                            local distance = (mod:GetBoundingBox().Position - rootPart.Position).Magnitude

                            if distance > 100 then
                                mod:FindFirstChildOfClass("Highlight", true).Enabled = false
                            else
                                mod:FindFirstChildOfClass("Highlight", true).Enabled = true
                            end

                            table.insert(Products, mod)
                        end
                    end
                end
            end
        end

        local closestObject, distance = GetClosestObject(rootPart, Products)
        if not self.closestObject and closestObject or self.closestObject and closestObject and self.closestObject ~= closestObject then
            if self.closestObject then
                local ProductBillboard = closestObject:FindFirstChild("ProductBillboard")
                ProductBillboard.Enabled = false
            end

            self.closestObject = closestObject
            local productId = self.closestObject:GetAttribute("ProductId")
            local productType = self.closestObject:GetAttribute("ProductType")

            local ProductBillboard = closestObject:FindFirstChild("ProductBillboard")
            ProductBillboard.Enabled = true

            local function buyPrompt(actionName, inputState, inputObject)
                if inputState == Enum.UserInputState.Begin then
                    if productType == "DeveloperProduct" then
                        MarketplaceService:PromptProductPurchase(player, productId)
                    elseif productType == "Gamepass" then
                        MarketplaceService:PromptGamePassPurchase(player, productId)
                    end
                end
            end

            ContextActionService:BindAction(
                "BuyPrompt",
                buyPrompt,
                true,
                Enum.KeyCode.E,
                Enum.KeyCode.ButtonR2
            )
            MobileController:AddMobileButton("BuyPrompt", "Buy")
        elseif not closestObject or self.closestObject and not closestObject then
            self.closestObject = nil

            ContextActionService:UnbindAction("BuyPrompt")

            for _, model in Products do
                for _, billboard in model:GetDescendants() do
                    if billboard:IsA("BillboardGui") then
                        billboard.Enabled = false
                    end
                end
            end
        end

        isTasking = false
    end)
end

function ProductController:KnitStart()
    
end

return ProductController