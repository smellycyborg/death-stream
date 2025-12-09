return function(colors)
    local keys = {}
    for key in pairs(colors) do
        table.insert(keys, key)
    end
    return colors[keys[math.random(#keys)]]
end
