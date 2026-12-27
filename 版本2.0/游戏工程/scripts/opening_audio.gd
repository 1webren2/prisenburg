extends Node

const RAIN = preload("res://assets/audio/opening/rain.ogg")
const HOOF = preload("res://assets/audio/opening/hooves.ogg")
const MUSIC = preload("res://assets/audio/opening/forest_theme.mp3")
var rain_players: Array[AudioStreamPlayer]=[]
var hooves: AudioStreamPlayer
var music: AudioStreamPlayer
var elapsed=0.0
var active_rain=0
var fade_clock=-1.0
var muted=false
var suspended=false
var moving=true
var rain_attenuation=1.0
var music_attenuation=1.0
var indoor_rain_target=-1.0
var levels={"rain":0.68,"hooves":0.7,"music":0.4}
const CROSSFADE=2.0

func player(stream: AudioStream) -> AudioStreamPlayer:
	var item=AudioStreamPlayer.new()
	item.stream=stream.duplicate()
	add_child(item)
	return item

func _ready():
	for i in range(2): rain_players.append(player(RAIN))
	hooves=player(HOOF)
	(hooves.stream as AudioStreamOggVorbis).loop=true
	hooves.pitch_scale=0.72
	music=player(MUSIC)
	# One complete score for the opening; never restart it per cue or loop a
	# short audition excerpt. When it ends, the rain/hoof bed continues.
	(music.stream as AudioStreamMP3).loop=false
	rain_players[0].play()
	hooves.play()
	music.play()
	update_mix()

func set_level(channel: String,value: float):
	levels[channel]=clampf(value,0,1)
	update_mix()

func pause_audio(value: bool):
	suspended=value
	for item in rain_players+[hooves,music]: item.stream_paused=value

func update_mix():
	if not is_instance_valid(hooves): return
	var fade=clampf(elapsed/2.5,0,1)
	var enabled=0.0 if muted else fade
	for i in range(2):
		var weight=1.0 if i==active_rain else 0.0
		if fade_clock>=0:
			var blend=clampf(fade_clock/CROSSFADE,0,1)
			weight=cos(blend*PI/2) if i==active_rain else sin(blend*PI/2)
		rain_players[i].volume_linear=enabled*levels.rain*0.35*weight*rain_attenuation
	hooves.volume_linear=enabled*levels.hooves*(0.40 if moving else 0.0)
	var tail=clampf((music.stream.get_length()-music.get_playback_position())/8.0,0,1) if music.playing and music.stream!=null else 0.0
	music.volume_linear=enabled*levels.music*0.16*tail*music_attenuation

func indoor_mix(rain_level: float, music_level: float):
	indoor_rain_target=rain_level
	music_attenuation=music_level

func _process(delta):
	if suspended: return
	elapsed+=delta
	if indoor_rain_target>=0:
		rain_attenuation=move_toward(rain_attenuation,indoor_rain_target,delta*0.05)
	# This rain recording is explicitly NOT seamless. Overlap the end with
	# another player rather than setting a loop flag and creating a hard cut.
	var rain=rain_players[active_rain]
	if fade_clock<0 and rain.get_playback_position()>=rain.stream.get_length()-CROSSFADE:
		rain_players[1-active_rain].play()
		fade_clock=0
	if fade_clock>=0:
		fade_clock+=delta
		if fade_clock>=CROSSFADE:
			rain_players[active_rain].stop()
			active_rain=1-active_rain
			fade_clock=-1
	update_mix()

func shutdown():
	set_process(false)
	# Release live decoders on replay/scene changes rather than leaving them
	# attached to the audio thread until process shutdown.
	for item in rain_players+[hooves,music]:
		if is_instance_valid(item):
			item.stop()
			item.stream=null

func _exit_tree(): shutdown()
