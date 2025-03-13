local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Sounds = ReplicatedStorage:WaitForChild("Sounds")
local Music = ReplicatedStorage:WaitForChild("Music")

local Knit = require(Packages:WaitForChild("knit"))
local Signal = require(Packages:WaitForChild("signal"))

local player = Players.LocalPlayer

local AudioController = Knit.CreateController({
    Name = "AudioController",
    Signals = {
        PlaySoundFromClient = Signal.new(),
        DestroySoundFromClient = Signal.new(),
    }
})

function AudioController:KnitInit()
    AudioService = Knit.GetService("AudioService")
end

function AudioController:KnitStart()
    local function _playSoundEffect(soundName, rootPart)
        local sound = Sounds:FindFirstChild(soundName)
        if not sound then
            return
        end

        local soundClone = sound:Clone()
        soundClone.Ended:Connect(function()
            soundClone:Destroy()
        end)
        soundClone.Parent = rootPart or workspace

        soundClone:Play()
    end
    AudioController.Signals.PlaySoundFromClient:Connect(function(soundName, rootPart)
        rootPart = rootPart or player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        _playSoundEffect(soundName, rootPart)
    end)
    
    AudioService.PlaySoundEffectOnClient:Connect(function(soundName, rootPart)
        _playSoundEffect(soundName, rootPart)
    end)

    AudioController.Signals.DestroySoundFromClient:Connect(function(soundName)
        if workspace.Boat:FindFirstChild("Boat") then
            workspace.Boat:FindFirstChild("Boat"):Destroy()
        end
    end)

    AudioService.PlaySong:Connect(function(songName, timeLength)
        local foundSong = workspace:FindFirstChild("Song")
        if foundSong then
            foundSong:Destroy()
        end

        local songClone = Music:FindFirstChild(songName):Clone()
        songClone.Name = "Song"
        songClone.Volume = 0.2
        songClone.TimePosition = timeLength
        songClone.Parent = workspace

        songClone:Play()
    end)

    AudioService.StopMusic:Connect(function()
        local foundSong = workspace:FindFirstChild("Song")
        if foundSong then
            foundSong:Destroy()
        end
    end)
end

return AudioController