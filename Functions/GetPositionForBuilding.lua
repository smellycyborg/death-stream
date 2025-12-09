return function(landX, landZ, landSizeX, landSizeZ, i, numBuildings, buildingSizeX, buildingSizeZ, buffer)
    local gridSizeX = math.floor(math.sqrt(numBuildings))
    local gridSizeZ = math.ceil(numBuildings / gridSizeX)
    
    local totalGridSizeX = gridSizeX * (buildingSizeX + buffer) - buffer
    local totalGridSizeZ = gridSizeZ * (buildingSizeZ + buffer) - buffer
    
    local startX = math.max(150, math.min(200 - totalGridSizeX, landX - (totalGridSizeX / 2) + (buildingSizeX / 2)))
    local startZ = landZ - (totalGridSizeZ / 2) + (buildingSizeZ / 2)
    
    local row = (i - 1) % gridSizeX
    local col = math.floor((i - 1) / gridSizeX)
    
    local posX = startX + row * (buildingSizeX + buffer)
    local posZ = startZ + col * (buildingSizeZ + buffer)
    
    return posX, posZ
end