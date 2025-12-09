return function(startPosition, finishPosition, yFactor)
    local midX = (startPosition.X + finishPosition.X) / 2
    local midZ = (startPosition.Z + finishPosition.Z) / 2
    return Vector3.new(midX, yFactor, midZ)
end