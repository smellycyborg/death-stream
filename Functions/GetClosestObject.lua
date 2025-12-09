local MAX_ITEM_DISTANCE = 10

return function(rootPart, objects, maxDistance, errorMessage)
    local closestObject, distanceBetweenCharacter
    local closestDotProduct = -math.huge

    maxDistance = maxDistance or MAX_ITEM_DISTANCE

    for _, object in objects do
        local objectPosition
        if not rootPart.Position then
            if errorMessage then
                -- warn(errorMessage, 1)
            end
            continue
        end

        if object:IsA("Model") and object.PrimaryPart then
            if object.Name == "Zombie" or object.Name == "Indian" or object.Name == "EvilMonkey" or object.Name == "EvilGirl" then
                objectPosition = object.Torso.Position
            else
                objectPosition = object.PrimaryPart.Position
            end
        elseif object:IsA("MeshPart") or object:IsA("Part") or object:IsA("BasePart") then
            objectPosition = object.Position
        end

        if not objectPosition then
            if errorMessage then
                -- warn(errorMessage, 2)
            end
            continue
        end

        distanceBetweenCharacter = (objectPosition - rootPart.Position).Magnitude
        if distanceBetweenCharacter > maxDistance then
            if errorMessage then
                -- warn(errorMessage, 3)
            end
            continue
        end
        local characterLookDirection = rootPart.CFrame.LookVector.Unit
        local otherCharacterDirection = (objectPosition - rootPart.Position).Unit
        local dotProduct = characterLookDirection:Dot(otherCharacterDirection)
        if dotProduct > closestDotProduct then
            closestObject = object
            closestDotProduct = dotProduct
        end
    end

    return closestObject, distanceBetweenCharacter
end