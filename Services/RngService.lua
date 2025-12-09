local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = ReplicatedStorage.Packages
local Config = ReplicatedStorage.Config

local Knit = require(Packages.knit)
local Sift = require(Packages.sift)
local RngNumbers = require(Config.RngNumbers)
local WorldItemsConfig = require(Config.WorldItemsConfig)
local WorldStructuresConfig = require(Config.WorldStructuresConfig)

local RngService = Knit.CreateService({
	Name = "RngService",

})

function RngService:KnitInit()
    local function _adjustRangeForLuck(baseRangeStart, baseRangeEnd, luckFactor)
        local rangeSize = baseRangeEnd - baseRangeStart + 1
        local additionalRange = math.floor(rangeSize * luckFactor)
        return baseRangeStart, math.min(baseRangeEnd + additionalRange, 1000)
    end

    self.getItemWithLuck = function(luckFactor, itemsType)
        if itemsType == "WorldItems" then
            itemsType = WorldItemsConfig
        elseif itemsType == "WorldStructures" then
            itemsType = WorldStructuresConfig
        end

        if itemsType == nil then
            error("itemType=nil ", itemsType)
        end

        local adjustedItems = {}
        for name, info in itemsType do
            local rarity = info.rarity
            local rngNumbers = RngNumbers[rarity]

            local newStart, newEnd = _adjustRangeForLuck(rngNumbers[1], rngNumbers[2], luckFactor)
            table.insert(adjustedItems, {
                name = name,
                rngNumbers = {newStart, newEnd}
            })
        end
        local rng = math.random(1, 1000)
        local rngItems = {}
        for _, itemInfo in adjustedItems do
            if rng >= itemInfo.rngNumbers[1] and rng <= itemInfo.rngNumbers[2] then
                rngItems[#rngItems+1] = itemInfo
            end
        end

        local randomItem = #rngItems > 1 and rngItems[math.random(1, #rngItems)] or rngItems[1]

        if not randomItem then
            warn(luckFactor)
        end

        return randomItem
    end
end

function RngService:KnitStart()

end

function RngService:GetItemWithLuck(luckFactor, itemType)
    return self.getItemWithLuck(luckFactor, itemType)
end

return RngService