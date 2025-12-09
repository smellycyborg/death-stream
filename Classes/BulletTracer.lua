local TweenService = game:GetService("TweenService")

local defaultSettings = {
    TextureSpeed = 0,
    TextureLength = 1,
    Texture = "rbxassetid://10822615828",

    Color = ColorSequence.new(Color3.fromRGB(255, 170, 0)),
    Width0 = 0.4,
    Width1 = 0.4,

    Transparency = NumberSequence.new(0),
    LightEmission = 1,
    FaceCamera = true,
}

return function(origin, target, extraSettings)
    local direction = (target - origin).Unit
    local distance = (target - origin).Magnitude

    local part = Instance.new("Part")
    part.Anchored = true
    part.CanCollide = false
    part.Size = Vector3.new(0.5, 0.5, 0.5)
    part.Transparency = 1
    part.Parent = workspace

    local attZero, attOne = Instance.new("Attachment"), Instance.new("Attachment")

    attZero.Position = origin
    attZero.Parent = part

    attOne.Position = target
    attOne.Parent = part

    local beam = Instance.new("Beam")
    for property, value in defaultSettings do
        beam[property] = value
    end
    if extraSettings then
        for property, value in extraSettings do
            beam[property] = value
        end
    end

    beam.Attachment0 = attZero
    beam.Attachment1 = attOne
    beam.Parent = part

    local tween = TweenService:Create(attZero, TweenInfo.new(
        0.2 * (distance / 25),
        Enum.EasingStyle.Linear
    ), { Position = attOne.Position })
    tween:Play()
    tween.Completed:Connect(function()
        part:Destroy()
    end)
end