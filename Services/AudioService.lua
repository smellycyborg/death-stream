local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage.Packages
local Music = ReplicatedStorage.Music

local Knit = require(Packages.knit)
local Sift = require(Packages.sift)

local AudioService = Knit.CreateService({
	Name = "AudioService",
    Client = {
        PlaySoundEffectOnClient = Knit.CreateSignal(),
        PlaySong = Knit.CreateSignal(),
        StopMusic = Knit.CreateSignal(),
    },

    PlayersMutedMusic = {},
    PlayersMutedPlayers = {},
    PlayersMutedWeather = {},

    PlayingSong = false,

    TimePlaying = 0,
    
    CurrentSong = nil,
})

function AudioService:KnitInit()

    local function _playSongForPlayer()
        for _, player in Players:GetPlayers() do
            task.spawn(function()
                if not Sift.Array.find(self.PlayersMutedMusic, player) then
                    self.Client.PlaySong:Fire(player, self.CurrentSong.Name, self.TimePlaying)
                end
            end)
        end
    end

    self._setSong = function(name)
        local song = Music:FindFirstChild(name)
        if not song then
            error("That song does not exist.")
        end

        self.CurrentSong = song
        self.TimePlaying = 0
        self.PlayingSong = true

        _playSongForPlayer()
    end

    local function playerAdded(player)
        if self.CurrentSong then
            self.Client.PlaySong:Fire(player, self.CurrentSong.Name, self.TimePlaying)
        end
    end
    local function playerRemoving(player)
        if Sift.Array.find(self.PlayersMutedMusic, player) then
            self.PlayersMutedMusic = Sift.Array.removeIndex(self.PlayersMutedMusic, Sift.Array.find(self.PlayersMutedMusic, player))
        end
    end

    local function onHeartbeat(step)
        if not self.CurrentSong then
            self._setSong("Intro")
        end

        if self.PlayingSong then
            self.TimePlaying += step

            if self.TimePlaying >= self.CurrentSong.TimeLength then
                if self.CurrentSong.Name == "StartedBoat" then
                    self._setSong("Default")
                end
            end

            if self.TimePlaying >= self.CurrentSong.TimeLength then
                -- self.TimePlaying = 0

                -- self.CurrentSong = nil
                -- self.PlayingSong = false
            end
        end
    end

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Players.PlayerRemoving:Connect(playerRemoving)
    RunService.Heartbeat:Connect(onHeartbeat)
end

function AudioService:KnitStart()

end

function AudioService:SetCurrentSong(name)
    self._setSong(name)
end

function AudioService:ResumeMusic()
    if self.CurrentSong then
        for _, player in Players:GetPlayers() do
            self.Client.PlaySong:Fire(player, self.CurrentSong.Name, self.TimePlaying)
        end
    end
end

function AudioService:StopMusic()
    for _, player in Players:GetPlayers() do
        self.Client.StopMusic:Fire(player)
    end
end

function AudioService:MuteMusic(player)
    if not Sift.Array.find(self.PlayersMutedMusic, player) then
        self.PlayersMutedMusic = Sift.Array.push(self.PlayersMutedMusic, player)

        self.Client.StopMusic:Fire(player)
    elseif Sift.Array.find(self.PlayersMutedMusic, player) then
        local playerIndex = Sift.Array.find(self.PlayersMutedMusic, player)
        self.PlayersMutedMusic = Sift.Array.removeIndex(self.PlayersMutedMusic, playerIndex)

        self.Client.PlaySong:Fire(player, self.CurrentSong.Name, self.TimePlaying)
    end

    return Sift.Array.find(self.PlayersMutedMusic, player) ~= nil
end

function AudioService:MutePlayers(player)
    if not Sift.Array.find(self.PlayersMutedPlayers, player) then
        self.PlayersMutedPlayers = Sift.Array.push(self.PlayersMutedPlayers, player)
    elseif Sift.Array.find(self.PlayersMutedPlayers, player) then
        local playerIndex = Sift.Array.find(self.PlayersMutedPlayers, player)
        self.PlayersMutedPlayers = Sift.Array.removeIndex(self.PlayersMutedPlayers, playerIndex)
    end

    return Sift.Array.find(self.PlayersMutedPlayers, player) ~= nil
end

function AudioService:MuteWeather(player)
    if not Sift.Array.find(self.PlayersMutedWeather, player) then
        self.PlayersMutedWeather = Sift.Array.push(self.PlayersMutedWeather, player)
    elseif Sift.Array.find(self.PlayersMutedWeather, player) then
        local playerIndex = Sift.Array.find(self.PlayersMutedWeather, player)
        self.PlayersMutedWeather = Sift.Array.removeIndex(self.PlayersMutedWeather, playerIndex)
    end

    return Sift.Array.find(self.PlayersMutedWeather, player) ~= nil
end

function AudioService:PlayMusicForAll(songName)
    self.Client.PlaySong:FireAll(songName)
end

function AudioService:PlaySoundEffectForPlayer(player, soundName)
    self.Client.PlaySoundEffectOnClient:Fire(player, soundName)
end

function AudioService:PlaySoundEffect(player, soundName, otherPlayer)
    local character, rootPart
    if player then
        character = player.Character
        if not character then
            return
        end
        rootPart = character:FindFirstChild("HumanoidRootPart")
        if not rootPart then
            return
        end
    end

    if otherPlayer ~= player then
        rootPart = otherPlayer.Character and otherPlayer.Character:FindFirstChild("HumanoidRootPart")
    end

    for _, plr in Players:GetPlayers() do
        task.spawn(function()
            if not Sift.Array.find(self.PlayersMutedPlayers, plr) then
                self.Client.PlaySoundEffectOnClient:Fire(plr, soundName, rootPart)
            end
        end)
    end
end

function AudioService:PlaySoundEffectForAll(soundName, part)
    for _, plr in Players:GetPlayers() do
        task.spawn(function()
            if not Sift.Array.find(self.PlayersMutedPlayers, plr) then
                self.Client.PlaySoundEffectOnClient:Fire(plr, soundName, part)
            end
        end)
    end
end

function AudioService.Client:PlaySoundEffect(soundName, rootPart)
    return self.Server:PlaySoundEffect(soundName, rootPart)
end

function AudioService.Client:MuteMusic(player)
    return self.Server:MuteMusic(player)
end

function AudioService.Client:MutePlayers(player)
    return self.Server:MutePlayers(player)
end

function AudioService.Client:MuteWeather(player)
    return self.Server:MutePlayers(player)
end

return AudioService