local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Billboards = ReplicatedStorage:WaitForChild("Billboards")
local Functions = ReplicatedStorage:WaitForChild("Functions")

local Knit = require(Packages:WaitForChild("knit"))
local Roact = require(Packages:WaitForChild("roact"))
local RoactHooks = require(Packages:WaitForChild("roact-hooks"))
local RoactTemplate = require(Packages:WaitForChild("roact-template"))
local _getClosestObject = require(Functions:WaitForChild("GetClosestObject"))

local TradeTips = RoactTemplate.fromInstance(Roact, Billboards:WaitForChild("TradeTips"))
local TradeInfo = RoactTemplate.fromInstance(Roact, Billboards:WaitForChild("TradeInfo"))

local player = Players.LocalPlayer

local TradeController = Knit.CreateController({
    Name = "TradeController",

    regionTask = nil,
    currentObject = nil,
    closestPart = nil,
})

function TradeController:KnitInit()
    local playerGui = player:WaitForChild("PlayerGui")
    TradeParts = workspace:WaitForChild("TradeParts")

    local function tradeGui(props, hooks)
        local currentObject = props.currentObject
        local closestPart = props.closestPart

        local tradeValue, displayName
        if currentObject ~= nil then
            displayName = currentObject:GetAttribute("DisplayName") and currentObject:GetAttribute("DisplayName") or currentObject.Parent:GetAttribute("DisplayName")
            tradeValue = currentObject:GetAttribute("TradeValue") and currentObject:GetAttribute("TradeValue") or currentObject.Parent:GetAttribute("TradeValue")
        end

        local tradeComponent
        if not currentObject then
            tradeComponent = Roact.createElement(TradeTips, {
                [RoactTemplate.Root] = {
                    Enabled = closestPart ~= nil,
                    Adornee = closestPart,
                    AlwaysOnTop = true,
                }
            })
        elseif currentObject then
            tradeComponent = Roact.createElement(TradeInfo, {
                [RoactTemplate.Root] = {
                    Enabled = closestPart ~= nil,
                    Adornee = closestPart,
                    AlwaysOnTop = true,
                },
                NameLabel = {
                    Text = displayName,
                },
                PriceLabel = {
                    Text = "$" .. tostring(tradeValue),
                }
            })
        end

        return Roact.createElement("ScreenGui", {
            ResetOnSpawn = false,
        }, {
            TradeComponent = tradeComponent,
        })
    end

    local Trade = RoactHooks.new(Roact)(tradeGui)

    local handle = Roact.mount(Roact.createElement(Trade, {
        currentObject = nil,
        closestPart = nil,
    }), playerGui, "Trade")

    self.updateHandle = function(currentObject, closestPart)
        Roact.update(handle, Roact.createElement(Trade, {
            currentObject = currentObject,
            closestPart = closestPart
        }), playerGui, "Trade")
    end

    RunService.Stepped:Connect(function(timeGoneBy, step)
        local character = player.Character
        if not character then
            return
        end

        local rootPart = character:FindFirstChild("HumanoidRootPart")
        if not rootPart then
            return
        end
        
        local closestItem = _getClosestObject(rootPart, workspace:WaitForChild("TradeParts"):GetChildren())
        if closestItem and closestItem ~= self.closestPart then
            self.closestPart = closestItem

            self.updateHandle(self.currentObject, self.closestPart)

            self.regionTask = task.spawn(function()
                while self.closestPart and task.wait() do
                    if not self.closestPart then
                        return
                    end

                    local parts = workspace:GetPartsInPart(self.closestPart)

                    local foundCurrent
                    for _, part in parts do

                        if part:GetAttribute("TradeValue") and self.currentObject ~= part 
                        or part.Parent:GetAttribute("TradeValue") and self.currentObject ~= part.Parent then
                            self.currentObject = part

                            self.updateHandle(self.currentObject, self.closestPart)

                            foundCurrent = true
                        elseif self.currentObject == part then
                            foundCurrent = true
                        end
                    end

                    if not foundCurrent and self.currentObject then
                        self.currentObject = nil
                        self.updateHandle(self.currentObject, self.closestPart)
                    end
                end
            end)
        elseif not closestItem and self.closestPart ~= nil then
            if self.regionTask then
                task.cancel(self.regionTask)
                self.regionTask = nil
            end
            self.currentObject = nil
            self.closestPart = nil

            self.updateHandle(self.currentObject, self.closestPart)
        end
    end)

    local function trade(part)
        part.Touched:Connect(function(otherPart)
            if otherPart:GetAttribute("TradeValue") or otherPart.Parent:GetAttribute("TradeValue") then
                local lastPlayerId = otherPart:GetAttribute("LastPlayer") or otherPart.Parent:GetAttribute("LastPlayer")
                local key = otherPart:GetAttribute("Key") or otherPart.Parent:GetAttribute("Key")
                local tradeValue = otherPart:GetAttribute("TradeValue") or otherPart.Parent:GetAttribute("TradeValue")

                TradeService:StartTrade(lastPlayerId, key, tradeValue):andThen(function(success)
                    -- print(success)
                end)
            end
        end)
    end

    for _, child in TradeParts:GetChildren() do
        task.spawn(trade, child)
    end
    TradeParts.ChildAdded:Connect(function(child)
        if child.Name == "TradePart" then
            trade(child)
        end
    end)
end

function TradeController:KnitStart()
    TradeService = Knit.GetService("TradeService") 

    TradeService.DestroyTradeItem:Connect(function(key)
        for _, item in workspace:FindFirstChild("WorldItems"):GetChildren() do
            if item:GetAttribute("Key") == key then
                item:Destroy()
            end
        end
    end)
end

return TradeController