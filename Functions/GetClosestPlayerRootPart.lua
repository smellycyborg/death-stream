local Players = game:GetService("Players")
local MAX_ITEM_DISTANCE = 10

return function(part, maxDistance)
    local objectPosition = part.Position
    local closestDotProduct = -math.huge

    local closestObject, distanceBetweenCharacter, player

    maxDistance = maxDistance or MAX_ITEM_DISTANCE

    for _, plr in Players:GetPlayers() do
        local character = plr.Character
        if not character then
            continue
        end

        local rootPart = character:FindFirstChild("HumanoidRootPart")
        if not rootPart then
            continue
        end

        local humanoid = character:FindFirstChild("Humanoid")
        if not humanoid then
            continue
        end
        if humanoid.Health <= 0 then
            continue
        end

        if not objectPosition then
            -- if errorMessage then
            --     warn(errorMessage, 2)
            -- end
            continue
        end

        distanceBetweenCharacter = (rootPart.Position - objectPosition).Magnitude
        if distanceBetweenCharacter > maxDistance then
            -- if errorMessage then
            --     warn(errorMessage, 3)
            -- end
            continue
        end
        local characterLookDirection = rootPart.CFrame.LookVector.Unit
        local otherCharacterDirection = (rootPart.Position - objectPosition).Unit
        local dotProduct = characterLookDirection:Dot(otherCharacterDirection)
        if dotProduct > closestDotProduct then
            closestObject = rootPart
            closestDotProduct = dotProduct
            player = plr
        end
    end

    return closestObject, distanceBetweenCharacter, player
end