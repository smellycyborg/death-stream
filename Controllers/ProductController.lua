local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage:WaitForChild("Packages")

local Knit = require(Packages:WaitForChild("knit"))
local TopBar = require(Packages:WaitForChild("topbarplus"))
TopBar.IconController.voiceChatEnabled = true

local player = Players.LocalPlayer

local MORE_BAG_ID = 3228638808

local ProductController = Knit.CreateController({
    Name = "ProductController",

})

function ProductController:KnitInit()
    local bagIcon = TopBar.new()
    :setLabel("+5 Bag")
    :setRight()

    bagIcon.selected:Connect(function()
        MarketplaceService:PromptProductPurchase(player, MORE_BAG_ID)
    end)
end

function ProductController:KnitStart()
    
end

return ProductController