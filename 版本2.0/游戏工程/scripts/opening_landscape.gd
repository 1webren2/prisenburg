extends Node2D

const Piece = preload("res://scripts/arrival_piece.gd")
const FOREST = preload("res://assets/environment/arrival/forest.png")
const DIRT = preload("res://assets/environment/arrival/dirt.png")
const Castle=preload("res://scripts/opening_castle.gd")
const D = preload("res://scripts/world_projection.gd").DEPTH
var forest_depth=0.0
var clock=0.0
var frozen=false
var castle: Node2D
var castle_started=false
var reveal_time=0.0
var reveal_duration=4.0
var trees=[]

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	y_sort_enabled=true
	# A single continuous projected road; no side-scroller or camera-angle swap.
	for i in range(36):
		if i%2==0 and -260+i*78>1850: continue
		var tree=Piece.new()
		tree.kind="tree"
		tree.width=104+(i%3)*16
		tree.height=150+(i%3)*18
		tree.solid=false
		tree.position=Vector2(-260+i*78,930+(i*19)%40 if i%2 else 375-(i*13)%60)
		tree.variant=i%2
		add_child(tree)
		trees.append(tree)
	castle=Castle.new();castle.position=Vector2(2285,500);castle.visible=false;castle.modulate.a=0
	add_child(castle)
	queue_redraw()

func begin_castle_reveal(anchor_x: float,duration: float):
	if castle_started: return
	castle_started=true;reveal_time=0;reveal_duration=duration
	castle.position.x=anchor_x;castle.visible=true;castle.modulate.a=0

func advance_reveal(delta: float):
	if not castle_started or frozen: return
	reveal_time=minf(reveal_duration,reveal_time+delta)
	var alpha=smoothstep(0,1,reveal_time/reveal_duration)
	castle.modulate.a=alpha
	# This is a staged exterior shot: reveal a clearing together with the gate.
	for tree in trees:
		if tree.position.y<500 and absf(tree.position.x-castle.position.x)<390: tree.modulate.a=1-alpha

func tile(rect: Rect2,texture: Texture2D,source: Rect2,color: Color):
	for y in range(int(rect.position.y),int(rect.end.y),64):
		for x in range(int(rect.position.x),int(rect.end.x),64):
			var size=Vector2(minf(64,rect.end.x-x),minf(64,rect.end.y-y))
			draw_texture_rect_region(texture,Rect2(Vector2(x,y),size),Rect2(source.position,source.size*size/64),color)

func _draw():
	tile(Rect2(-640,-400,3904,1664),FOREST,Rect2(0,0,32,32),Color("a6aaa0"))
	# The muddy lane has ragged margins and shallow rain-darkened ruts.
	for y in [480,544,608]:
		tile(Rect2(-640,y,3904,64),DIRT,Rect2(32,96,32,32),Color("888476"))
	for i in range(57):
		var x=-640+i*64
		draw_texture_rect_region(DIRT,Rect2(x,448,64,64),Rect2(32,64,32,32),Color("888476"))
		draw_texture_rect_region(DIRT,Rect2(x,640,64,64),Rect2(32,128,32,32),Color("888476"))
	for y in [552,622]: draw_line(Vector2(-640,y),Vector2(3260,y),Color(0.18,0.22,0.23,0.24),9)
	for i in range(65):
		var x=-500+(i*173)%3600
		var y=492+(i*37)%155
		var points=PackedVector2Array([Vector2(x-16,y),Vector2(x-7,y-5),Vector2(x+18,y-2),Vector2(x+24,y+4),Vector2(x+2,y+8),Vector2(x-19,y+5)])
		draw_colored_polygon(points,Color(0.29,0.37,0.39,0.45))
		draw_line(Vector2(x-8,y+2),Vector2(x+10,y+1),Color(0.59,0.65,0.64,0.28),1)

func _process(delta):
	# Blue family banners remain readable through the overcast light.
	if not frozen: clock+=delta
	castle.clock=clock;castle.queue_redraw()
