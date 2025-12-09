return function(pos)
    local offset = math.random(70, 200)
    local direction = pos.X >= 0 and 1 or -1
    local newX = (direction * offset)
    return Vector3.new(newX, pos.Y, pos.Z)
end
