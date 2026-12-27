extends Node

const MUD=preload("res://assets/audio/gate/foot_mud.ogg")
const STONE=preload("res://assets/audio/gate/foot_stone.ogg")
const WOOD=[preload("res://assets/audio/gate/foot_wood_1.ogg"),preload("res://assets/audio/gate/foot_wood_2.ogg"),preload("res://assets/audio/gate/foot_wood_3.ogg")]
const CLOTH=[preload("res://assets/audio/gate/cloth_1.ogg"),preload("res://assets/audio/gate/cloth_2.ogg")]
const CREAK=preload("res://assets/audio/gate/carriage_creak.ogg")
var chain: AudioStreamPlayer
var landing: AudioStreamPlayer
var cloth: AudioStreamPlayer
var feet: Array[AudioStreamPlayer]=[]
var cursor=0
var last_positions=[]
var travel=[0.0,0.0,0.0]
var muted=false
var level=0.7
var suspended=false
var steps=0
var mud_steps=0
var wood_steps=0
var stone_steps=0
var cloth_count=0
var chain_starts=0

func player(stream=null) -> AudioStreamPlayer:
	var item=AudioStreamPlayer.new();item.stream=stream;add_child(item);return item

func _ready():
	chain=player(preload("res://assets/audio/gate/chain_lower.wav"))
	landing=player(preload("res://assets/audio/gate/bridge_land.ogg"))
	cloth=player()
	for i in range(5): feet.append(player())
	set_mix(false,level)

func set_mix(mute: bool,value: float):
	muted=mute;level=value
	var gain=0.0 if mute else value
	chain.volume_linear=gain*0.24
	landing.volume_linear=gain*0.5
	cloth.volume_linear=gain*0.16
	for item in feet: item.volume_linear=gain*0.25*float(item.get_meta("source_gain",1.0))

func on_cue(event: String):
	if event=="lower_bridge": chain_starts+=1;chain.play()
	elif event in ["disembark","offer_handkerchief","return_handkerchief","stow_handkerchief","umbrella_tilt"]:
		cloth.stream=CREAK if event=="disembark" else CLOTH[cloth_count%2]
		cloth.pitch_scale=0.90 if event=="disembark" else 1.0
		cloth_count+=1;cloth.play()

func track(stage):
	var actors=[stage.brown,stage.sibylla,stage.haier]
	if last_positions.is_empty():
		for actor in actors: last_positions.append(actor.position)
	for i in range(actors.size()):
		var actor=actors[i]
		var distance=actor.position.distance_to(last_positions[i]);last_positions[i]=actor.position
		if not actor.visible or distance<0.001: continue
		travel[i]+=distance
		var stride=actor.cycle_distance()/2.0
		if travel[i]<stride: continue
		travel[i]=fmod(travel[i],stride)
		var on_stone=stage.foot_surface(actor.position)=="stone" if stage.has_method("foot_surface") else actor.position.y<400
		var on_wood=not on_stone and actor.position.y<=640
		var variant=steps%3
		var item=feet[cursor];cursor=(cursor+1)%feet.size()
		item.stop();item.stream=STONE if on_stone else (WOOD[variant] if on_wood else MUD)
		item.pitch_scale=[0.90,1.02,1.12][i]+[0.0,0.025,-0.02][steps%3]
		# Match quiet source peaks without raising the full environment bed.
		var source_gain=1.5 if on_stone else ([2.5,4.0,1.0][variant] if on_wood else 4.0)
		item.set_meta("source_gain",source_gain*(0.65 if i==2 else 1.0))
		item.volume_linear=(0.0 if muted else level)*0.25*source_gain*(0.65 if i==2 else 1.0)
		item.play();steps+=1
		if on_stone: stone_steps+=1
		elif on_wood: wood_steps+=1
		else: mud_steps+=1
	if stage.bridge.fraction>=1.0: chain.stop()

func set_paused(value: bool):
	suspended=value
	for item in feet+[chain,landing,cloth]: item.stream_paused=value

func shutdown():
	for item in feet+[chain,landing,cloth]:
		if is_instance_valid(item): item.stop();item.stream=null

func _exit_tree(): shutdown()
