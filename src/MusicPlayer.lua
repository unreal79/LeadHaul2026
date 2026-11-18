-- Background music controller: play, stop, switch songs, and set volume.
local file = {priority = 0}

MusicPlayer = {}

local song2Sound = la.newSource("assets/audio/music/Song2.mp3", "stream")


--- Creates the MusicPlayer singleton and loads the default song.
function MusicPlayer:new()
    local inst = Class:init(MusicPlayer)
    inst.volume = 1
    inst:setSong(song2Sound)
    return inst
end


--- Starts playback of the current song.
function MusicPlayer.play(self)
    self.song:play()
end


--- Starts playback only if the song is not already playing.
function MusicPlayer.resume(self, song)
    if not self.song:isPlaying() then
        if song then
            self:setSong(song)
        end

        self:play()
    end
end


--- Stops playback of the current song.
function MusicPlayer.stop(self)
    self.song:stop()
end


--- Switches to a new song, stopping the old one if requested.
function MusicPlayer.setSong(self, song, stop)
    if song ~= self.song then
        if stop then
            self:stop()
        end

        self.song = song
        self.song:setVolume(self.volume)
        self.song:setLooping(true)

        if self.song:getChannelCount() == 1 then
            self.song:setRelative(true)
        end
    end
end


--- Sets the music volume and applies it immediately to the active song.
function MusicPlayer.setVolume(self, value)
    self.volume = value
    self.song:setVolume(self.volume)
end


--- Initializes the MusicPlayer singleton.
function file:init()
    MusicPlayer = MusicPlayer:new()
end


return file
