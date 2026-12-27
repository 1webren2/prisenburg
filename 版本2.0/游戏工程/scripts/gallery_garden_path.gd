extends RefCounted
# A maintained flagstone walk, built as fitted courses with separate kerbs.
const HALF_WIDTH=39.0
const KERB=10.0
const COLORS=[Color("939180"),Color("a09c89"),Color("898c7b"),Color("999989")]

static func center(y: float) -> float: return 964+sin((y-250)/550.0)*25
static func points(y: float,run: float,left: float,right: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(center(y)+left,y),Vector2(center(y)+right,y),Vector2(center(y+run)+right,y+run),Vector2(center(y+run)+left,y+run)])

static func draw_path(c: CanvasItem):
	for row in range(-12,92):
		var y=row*22.0
		# Dark bed and a short cast/contact edge tie the stones to the soil.
		c.draw_colored_polygon(points(y,22,-HALF_WIDTH-KERB-2,HALF_WIDTH+KERB+4),Color("414e40"))
		c.draw_colored_polygon(points(y,22,-HALF_WIDTH,HALF_WIDTH),Color("697064"))
		for side in [-1,1]:
			var left=-HALF_WIDTH-KERB if side<0 else HALF_WIDTH
			var q=points(y+1,20,left,left+KERB-1)
			c.draw_colored_polygon(q,Color("aca794") if row%3 else Color("999b86"))
			c.draw_line(q[0]+Vector2(1,1),q[1]+Vector2(-1,1),Color("c1bca6"),1)
			c.draw_line(q[2],q[3],Color("727c68"),1)
		var cursor=-HALF_WIDTH+1.0
		var col=0
		while cursor<HALF_WIDTH-1:
			var span=17+posmod(row*7+col*11,14)
			var right=minf(HALF_WIDTH-1,cursor+span-1)
			var q=points(y+1,20,cursor,right)
			var shade=COLORS[posmod(row*13+col*7,4)]
			c.draw_colored_polygon(q,shade)
			c.draw_line(q[0]+Vector2(2,1),q[1]-Vector2(2,-1),shade.lightened(0.08),1)
			if col%2==row%2: c.draw_line(q[0]+Vector2(5,9),q[0]+Vector2(10,11),shade.darkened(0.08),1)
			cursor+=span;col+=1
