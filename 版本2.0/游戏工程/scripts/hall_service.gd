extends RefCounted

static var View := preload("res://scripts/great_hall_view.gd").new()
const Mat=preload("res://scripts/great_hall_material.gd")

# Cross sections on the table plane, with vertical relief in screen pixels.
static func disk(c:CanvasItem,p:Vector2,r:float,t:Color):
	c.draw_circle(p,r,t,true,-1,false)

static func vessel(c:CanvasItem,p:Vector2,profile:Array,metal:bool=false):
	disk(c,p+Vector2(2,2),profile[0][0]+2,Color(0.06,0.03,0.01,0.47))
	for j in range(1,profile.size()):
		var a=profile[j-1]
		var b=profile[j]
		var bottom:=View.at_height(p,a[1])
		var top:=View.at_height(p,b[1])
		for i in range(16):
			var u:=Vector2.from_angle(-0.55+i*PI/16)
			var v:=Vector2.from_angle(-0.55+(i+1)*PI/16)
			var tint:=Color(b[2]).darkened(0.45*absf(i-10)/10.0)
			if i==11 or (metal and i==3):tint=tint.lightened(0.23)
			c.draw_colored_polygon(PackedVector2Array([bottom+u*a[0],bottom+v*a[0],top+v*b[0],top+u*b[0]]),tint)
		disk(c,top,b[0],Color(b[2]))

static func dish(c:CanvasItem,p:Vector2):
	vessel(c,p,[[8,0,""],[11,2,"686354"],[11,3,"b7aa8e"]],true)
	var rim:=View.at_height(p,3)
	disk(c,rim,9.7,Color("756f60"))
	disk(c,rim,8,Color("a49b83"))
	disk(c,rim,7,Color("cec2a2"))

static func setting(c:CanvasItem,kind:String,high:bool):
	if kind=="jugs":
		for x in [-10,10]:
			var jug:=Vector2(x,0)
			vessel(c,jug,[[6,0,""],[9,7,"885437"],[9,12,"ad7545"],[4,17,"8c502d"],[4,22,"965735"],[5,23,"ce9960"]])
			disk(c,View.at_height(jug,23),3.5,Color("402619"))
		return
	if kind=="candle":
		vessel(c,Vector2.ZERO,[[7,0,""],[7,2,"ac8242"],[3,5,"d2a95b"],[1.6,7,"805322"],[1.6,17,"c09042"],[4,20,"93682e"],[7,22,"e1b969"],[7,23,"95652d"],[2.6,24,"524023"],[2.6,35,"f1dba1"]],true)
		var wick:=View.at_height(Vector2.ZERO,37)
		Mat.pool(c,wick,Vector2(26,36),Color(1,0.65,0.2,0.36))
		disk(c,wick,2.5,Color("e88b32"))
		disk(c,wick,1.5,Color("fff3be"))
		c.draw_line(wick,View.at_height(Vector2.ZERO,42),Color("ffd890"),1.5)
		return
	for side in ([-1] if high else [-1,1]):
		var p:=Vector2(0,0) if high else Vector2(32*side,0)
		dish(c,p)
		var cup:=p+Vector2(18,-6) if high else p+Vector2(-10*side,17*side)
		vessel(c,cup,[[4,0,""],[4,2,"725038"],[5.4,9,"a36a41"],[5,11,"925431"],[5.4,12,"d59457"]])
		disk(c,View.at_height(cup,12),4,Color("482c1d"))
		var handle:=p+Vector2(0,15) if high else p+Vector2(9*side,-20*side)
		var tip:=handle+Vector2(-13,0) if high else handle-Vector2(14*side,0)
		c.draw_line(handle,tip,Color("b79860"),1.6)
		disk(c,tip,2.7,Color("c7ae7c"))
		disk(c,tip,1.8,Color("856a46"))

static func lunch(c:CanvasItem):
	var tray:=Rect2(-26,-16,52,32)
	Mat.pool(c,Vector2(2,2),Vector2(37,25),Color(0.05,0.02,0.01,0.7))
	View.block(c,tray,0,3,Mat.OAK,Color("e1bd89"))
	c.draw_rect(Rect2(View.at_height(tray.position,3),tray.size).grow(-1),Color("c39560"),false,1.4)
	var bowl:=View.at_height(Vector2(12,0),3)
	vessel(c,bowl,[[6,0,""],[8,2,"6b5341"],[10,7,"b69a6a"],[10.5,8,"e3c993"]])
	var soup:=View.at_height(bowl,8)
	disk(c,soup,9,Color("735035"))
	disk(c,soup,8,Color("c58e4a"))
	for i in range(12):
		disk(c,soup+Vector2.from_angle(i*2.4)*(2+i%5),0.9,Color("f3d396") if i%3 else Color("80633a"))
	var loaf:=View.at_height(Vector2(-11,1),3)
	vessel(c,loaf,[[10,0,""],[11,3,"764021"],[9,6,"ac6029"],[6,8,"d08c44"]])
	for x in [-5,0,5]:
		var at:=View.at_height(loaf+Vector2(x,0),8)
		c.draw_line(at+Vector2(-2,4),at+Vector2(2,-4),Color("f4bf72"),1.5)


static func fixture(c:CanvasItem,kind:String):
	match kind:
		"column":
			for tier in [[32,0,6],[28,6,12],[23,12,82],[26,82,87],[30,87,92],[34,92,97]]:
				var w:float=tier[0]
				View.block(c,Rect2(-w/2,-w,w,w),tier[1],tier[2],Mat.SANDSTONE,Color("d9c8ad") if w!=23 else Color("bbb198"))
		"sideboard":
			var base:=Rect2(-24,-32,48,32)
			Mat.pool(c,Vector2(3,-4),Vector2(39,30),Color(0.03,0.02,0.01,0.6))
			View.block(c,base,0,5,Mat.OAK,Color("a78c6e"))
			View.block(c,base.grow(-2),5,44,Mat.OAK,Color("a5866d"))
			for x in [-20,1]:
				View.block(c,Rect2(x,-2,19,2),8,41,Mat.OAK,Color("ddbb94"))
				View.block(c,Rect2(x+2,0,15,1),10,39,Mat.OAK,Color("9f8065"))
				disk(c,View.at_height(Vector2(x+10,1),26),1.8,Color("dab672"))
			View.block(c,base,44,49,Mat.OAK,Color("d4b698"))
		"flowers":
			Mat.pool(c,Vector2(3,2),Vector2(21,18),Color(0.05,0.03,0.02,0.65))
			vessel(c,Vector2.ZERO,[[8,0,""],[9,2,"985b3d"],[12,16,"b56d45"],[14,17,"7d442e"],[14,20,"c58958"]])
			var soil:=View.at_height(Vector2.ZERO,20)
			disk(c,soil,12,Color("392d22"))
			disk(c,View.at_height(soil,3),11,Color("38462a"))
			for i in range(26):
				var dir:=Vector2.from_angle(i*2.4)
				var p:=View.at_height(soil,2+i%7)
				var leaf:=dir*(11+i%8)
				var side:=dir.orthogonal()*4
				c.draw_colored_polygon(PackedVector2Array([p,p+leaf*0.56+side,p+leaf,p+leaf*0.56-side]),Color("465832") if i%2 else Color("617036"))
			for i in range(7):
				var bloom:=View.at_height(soil+Vector2.from_angle(i*2.4)*sqrt(i)*5,8+i%3)
				disk(c,bloom,3.8,Color("7f3126"))
				disk(c,bloom-Vector2(1,1),2.5,Color("b35432"))
				disk(c,bloom,1.2,Color("e9b863"))
