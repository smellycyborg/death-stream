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
        AdjustSoundSpeed = Signal.new(),
    },
    
    sounds = {},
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

        self.sounds[soundName] = soundClone

        soundClone.Parent = rootPart or workspace
        soundClone:Play()
    end
    AudioController.Signals.AdjustSoundSpeed:Connect(function(soundName, soundSpeed)
        if self.sounds[soundName] then
            self.sounds[soundName].PlaybackSpeed = soundSpeed
        end
    end)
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

        if self.sounds[soundName] then
            self.sounds[soundName] = nil
        end
    end)

    AudioService.PlaySong:Connect(function(songName, timeLength)
        local foundSong = ReplicatedStorage:FindFirstChild("Song")
        if foundSong then
            foundSong:Destroy()
        end

        local songClone = Music:FindFirstChild(songName):Clone()
        songClone.Name = "Song"
        songClone.Volume = 0.2

        if timeLength then
            songClone.TimePosition = timeLength
        end
        
        songClone.Parent = ReplicatedStorage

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