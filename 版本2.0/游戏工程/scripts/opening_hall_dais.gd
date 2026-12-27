extends Node2D

# Logical footprint stays fixed; elevation is a separate screen-space height.
const D=preload("res://scripts/world_projection.gd").DEPTH
const HEIGHT_PX=28.0
const FOOTPRINT=Rect2(210,330,750,205)
const STAIR_WIDTH=160.0
const STEP_RUN=12.0
const STEP_RISE=7.0
const STAIRS=preload("res://assets/environment/lpc/stairs.png")
const PALACE=preload("res://assets/environment/lpc/castle.png")
const Style=preload("res://scripts/arrival_style.gd")

static func draw_strip(canvas: CanvasItem,rect: Rect2,texture: Texture2D,source: Rect2,color: Color):
	var x=rect.position.x
	while x<rect.end.x:
		var span=minf(source.size.x,rect.end.x-x)
		canvas.draw_texture_rect_region(texture,Rect2(x,rect.position.y,span,rect.size.y),Rect2(source.position,Vector2(span,source.size.y)),color)
		x+=span

static func draw_dais(canvas: CanvasItem):
	var top=Rect2(FOOTPRINT.position-Vector2(0,HEIGHT_PX/D),FOOTPRINT.size)
	var front_y=FOOTPRINT.end.y-HEIGHT_PX/D
	# Broad contact shadow belongs to the lower floor, not to the raised rug.
	canvas.draw_rect(Rect2(210,535,750,13),Color(0.04,0.06,0.07,0.26))
	canvas.draw_rect(top,Color("716854"))
	for y in range(int(top.position.y),int(top.end.y),32):
		for x in range(210,960,32):
			var size=Vector2(minf(32,960-x),minf(32,top.end.y-y))
			canvas.draw_texture_rect_region(PALACE,Rect2(Vector2(x,y),size),Rect2(96,0,size.x,size.y),Color("7d9db8"))
	Style.rug(canvas,Rect2(360,348-HEIGHT_PX/D,465,175))
	# Timber-panelled front fascia and stone stair material come from Sharm's
	# existing castle set. Caps and treads are not a stretched whole staircase.
	draw_strip(canvas,Rect2(210,front_y,750,HEIGHT_PX/D),PALACE,Rect2(0,96,96,32),Color("a2a392"))
	canvas.draw_line(Vector2(210,front_y),Vector2(960,front_y),Color("ac9b79"),2)
	canvas.draw_line(Vector2(210,535),Vector2(960,535),Color("302e2c"),2)
	# Three real treads descend from the dais; all heights are uncompressed.
	var left=640-STAIR_WIDTH/2
	canvas.draw_rect(Rect2(left-5,535,STAIR_WIDTH+10,STEP_RUN*3+8),Color(0.02,0.04,0.05,0.16))
	for i in range(3):
		var elevation=HEIGHT_PX-STEP_RISE*(i+1)
		var ground_y=535+STEP_RUN*i
		var tread_y=ground_y-elevation/D
		var riser_y=tread_y+STEP_RUN
		canvas.draw_rect(Rect2(left,tread_y,STAIR_WIDTH,STEP_RUN),Color("8f9687"))
		draw_strip(canvas,Rect2(left,riser_y,STAIR_WIDTH,STEP_RISE/D),STAIRS,Rect2(68,0,24,8),Color("889b92"))
		canvas.draw_line(Vector2(left,tread_y),Vector2(left+STAIR_WIDTH,tread_y),Color("bdc0a8"),1)
		canvas.draw_line(Vector2(left,riser_y+STEP_RISE/D),Vector2(left+STAIR_WIDTH,riser_y+STEP_RISE/D),Color("4d5b56"),1)
		canvas.draw_line(Vector2(left,riser_y),Vector2(left,riser_y+STEP_RISE/D),Color("65776d"),3)

static func step_end_y() -> float: return FOOTPRINT.end.y+STEP_RUN*3
