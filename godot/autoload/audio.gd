extends Node

const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"
const CLIP_DIR := "res://generated/audio_clips/"

var music_volume := 0.5
var sfx_volume := 0.7
var _music_player: AudioStreamPlayer
var _voice_player: AudioStreamPlayer
var current_voice := ""
var _voice_owner_id := 0
var _music_cache: Dictionary = {}
var _clip_cache: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index := 0
var _current_track := ""
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(MUSIC_BUS)
	_ensure_bus(SFX_BUS)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = MUSIC_BUS
	add_child(_music_player)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = SFX_BUS
	add_child(_voice_player)
	for i in 8:
		var player := AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		_sfx_pool.append(player)
	_rng.randomize()
	apply_volumes()

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")

func apply_volumes() -> void:
	_set_bus(MUSIC_BUS, music_volume)
	_set_bus(SFX_BUS, sfx_volume)

func _set_bus(bus_name: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index >= 0:
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.0001, value)))
		AudioServer.set_bus_mute(index, value <= 0.001)

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	apply_volumes()

func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	apply_volumes()

func play_music(track: String) -> void:
	if track == _current_track and _music_player.playing:
		return
	var stream: AudioStream = _music_cache.get(track)
	if stream == null:
		var path := "res://generated/assets/audio/music/%s.mp3" % track
		if not ResourceLoader.exists(path):
			return
		stream = load(path)
		if stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
		_music_cache[track] = stream
	_current_track = track
	_music_player.stream = stream
	_music_player.play()

func stop_music() -> void:
	_current_track = ""
	_music_player.stop()

func sfx(clip: String, volume: float = 1.0, pitch: float = 1.0) -> void:
	play_clip("efectos", clip, volume, pitch)

func _clip_stream(pack: String, clip: String) -> AudioStream:
	var pack_clips: Dictionary = GameData.clips.get(pack, {})
	var entry: Variant = pack_clips.get(clip)
	if entry == null:
		return null
	var names: Array = entry if entry is Array else [entry]
	var file_name := str(names[_rng.randi() % names.size()])
	var cache_key := "%s/%s" % [pack, file_name]
	var stream: AudioStream = _clip_cache.get(cache_key)
	if stream == null:
		var path := "%s%s/%s" % [CLIP_DIR, pack, file_name]
		if not ResourceLoader.exists(path):
			return null
		stream = load(path)
		if stream == null:
			return null
		_clip_cache[cache_key] = stream
	return stream

func play_clip(pack: String, clip: String, volume: float = 1.0, pitch: float = 1.0) -> void:
	var stream := _clip_stream(pack, clip)
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_pool.size()
	player.stream = stream
	player.volume_db = linear_to_db(maxf(0.0001, volume))
	player.pitch_scale = pitch
	player.play()

func play_voice(pack: String, clip: String, volume: float = 1.0, owner: Object = null) -> void:
	stop_voice()
	var stream := _clip_stream(pack, clip)
	if stream == null:
		return
	current_voice = clip
	_voice_owner_id = owner.get_instance_id() if owner != null else 0
	_voice_player.stream = stream
	_voice_player.volume_db = linear_to_db(maxf(0.0001, volume))
	_voice_player.pitch_scale = 1.0
	_voice_player.play()

func stop_voice(owner: Object = null) -> void:
	if owner != null and _voice_owner_id != owner.get_instance_id():
		return
	current_voice = ""
	_voice_owner_id = 0
	if _voice_player == null:
		return
	_voice_player.stop()
	_voice_player.stream = null

func is_voice_playing() -> bool:
	return _voice_player != null and _voice_player.playing
