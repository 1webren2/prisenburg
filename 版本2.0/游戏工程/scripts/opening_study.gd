extends "res://scripts/opening_bedroom.gd"
const StudyStage=preload("res://scripts/opening_study_stage.gd")
const AUBREY_PORTRAIT=preload("res://assets/portraits/opening/aubrey_cutout.png")

func _ready():
	episode_story="res://data/opening_study.json"
	episode_stage=StudyStage;episode_name="第一夜 · 书房里的吩咐"
	next_heading="写下第一篇手记";replay_heading="重播书房段"
	auto_continue_study=false
	super._ready()

func refresh_portrait():
	if story.lines[line_index].speaker!="奥布里":
		super.refresh_portrait();return
	var offscreen=stage.location=="corridor"
	speaker_label.text="奥布里〔门内〕" if offscreen else "奥布里"
	portrait_frame.visible=portraits_enabled and not completed and not offscreen
	var crop=AtlasTexture.new();crop.atlas=AUBREY_PORTRAIT
	crop.region=Rect2(0,0,AUBREY_PORTRAIT.get_width(),minf(AUBREY_PORTRAIT.get_height(),AUBREY_PORTRAIT.get_width()*1.35))
	portrait.texture=crop

func step(delta: float):
	super.step(delta)
	if is_instance_valid(stage): stage.update_action_art()
	if is_instance_valid(stage) and stage.transition_alpha>0:
		fade.color.a=stage.transition_alpha
