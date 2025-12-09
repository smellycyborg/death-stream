local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local BadgeServiceRoblox = game:GetService("BadgeService")

local Packages = ReplicatedStorage.Packages

local Knit = require(Packages.knit)

local VISITOR_ID = 1678821768419114
local PLAYER_ID = 460794639894627

local BadgesService = Knit.CreateService({
	Name = "BadgesService",
	Client = {
        UpdateVisitors = Knit.CreateSignal(),
    },
    TimePerPlayer = {},
    playersWithVisitor = {},
})

local function rewardBadge(player, badgeId)
	local success, hasBadge = pcall(BadgeServiceRoblox.UserHasBadgeAsync, BadgeServiceRoblox, player.UserId, badgeId)

    if not success then
        return warn("Error trying to process if a player then badge")
    else
        if not hasBadge then
			local awarded, errorMessage = pcall(BadgeServiceRoblox.AwardBadge, BadgeServiceRoblox, player.UserId, badgeId)
            if not awarded then
                warn(errorMessage)
            else
                print("Successfully gave ", player.Name, " the 'Visitor' badge.")
            end
        else
            table.insert(BadgesService.playersWithVisitor, player.UserId)
        end
    end
end

function BadgesService:KnitInit()
    local function characterAppearanceLoaded(character)
		local player = Players:GetPlayerFromCharacter(character)

		rewardBadge(player, VISITOR_ID)
	end

	local function playerAdded(player)
		player.CharacterAppearanceLoaded:Connect(characterAppearanceLoaded)

        self.TimePerPlayer[player] = tick()

        self.Client.UpdateVisitors:Fire(player, self.playersWithVisitor)
	end

    local function playerRemoving(player)
        self.TimePerPlayer[player] = nil
    end

    task.spawn(function()
        while task.wait(10) do
            for player, timePlayed in self.TimePerPlayer do
                local hasPlayedTwentyMinutes = (tick() - timePlayed) > (20 * 60)
                if hasPlayedTwentyMinutes then
                    rewardBadge(player, PLAYER_ID)

                    self.TimePerPlayer[player] = nil
                end
            end
        end
    end)

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Players.PlayerRemoving:Connect(playerRemoving)

	-- print("BadgeService initialized.")
end

function BadgesService:KnitStart()

    
	
	-- print("BadgeService started.")
end

function BadgesService:addBadge(player, badgeType)
    local badgeId = 0
    if badgeType == "" then
    end
    rewardBadge(player, badgeId)
end

return BadgesService