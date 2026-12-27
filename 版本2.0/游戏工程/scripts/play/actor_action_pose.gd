extends Node2D
# Nine pixel poses: prepare, lower knees, hold, recover. Pieces are redrawn
# at integer pixel offsets. Nothing rotates or scales the character silhouette.
const KEYS=[0.0,0.12,0.35,0.65,1.0,1.0,0.65,0.3,0.0]
var actor
var key=0
var kind="bow"
var texture: Texture2D
var region: Rect2
var progress=0.0
var action_body: ImageTexture
var reach=Vector2.ZERO
var lift=0.0
func setup(person,mode):
	actor=person;kind=mode;texture=actor.sprite.texture;region=actor.sprite.region_rect;queue_redraw()
	if kind in ["dress_helper","comb","stow"]:
		# Remove only the resting sleeve and hand. In particular the edge
		# of the hair remains continuous through the shoulder and waist.
		var body=texture.get_image().get_region(Rect2i(region))
		var mask=PackedVector2Array([Vector2(25,40),Vector2(30,38),Vector2(33,43),Vector2(34,55),Vector2(35,60),Vector2(33,66),Vector2(28,67),Vector2(24,63),Vector2(24,52)])
		for y in range(39,68):
			for x in range(24,36):
				var point=Vector2(x+0.5,y+0.5)
				if not Geometry2D.is_point_in_polygon(point,mask):continue
				var color=body.get_pixel(x,y)
				# Keep the red locks and their darker outline at the sleeve seam.
				if color.a>0 and color.r>color.g*1.55 and color.r>color.b*1.3:continue
				body.set_pixel(x,y,Color("232328") if y<61 else Color("c9bdaa"))
		action_body=ImageTexture.create_from_image(body)
func frame_at(t):
	progress=clampf(t,0,1);key=mini(KEYS.size()-1,int(progress*KEYS.size()));queue_redraw()
func art(x,y,w,h,dx=0.0,dy=0.0):
	draw_texture_rect_region(texture,Rect2(x+roundf(dx),y+roundf(dy),w,h),Rect2(region.position+Vector2(x,y),Vector2(w,h)))
func pixel(x,y,w,h,c):draw_rect(Rect2(roundf(x),roundf(y),w,h),Color(c))
func polygon(points: Array, color: Color):
	var snapped=PackedVector2Array()
	for point in points:snapped.append(point.round())
	if Geometry2D.triangulate_polygon(snapped).size()<3:
		# A tightly folded elbow can make two contour points coincide
		# at this resolution. Keep the closed silhouette in those frames.
		snapped=Geometry2D.convex_hull(snapped)
		if snapped.size()<4:return
		snapped.remove_at(snapped.size()-1)
		if Geometry2D.triangulate_polygon(snapped).size()<3:return
	draw_colored_polygon(snapped,color)
func tailored_sleeve(shoulder: Vector2, elbow: Vector2, wrist: Vector2, cloth: Color, wide: bool, glove=false):
	var upper=(elbow-shoulder).normalized()
	var forearm=(wrist-elbow).normalized()
	var outside=upper.orthogonal()
	var cuff_edge=forearm.orthogonal()
	var bend=(outside+cuff_edge).normalized()
	var width=5.0 if wide else 3.5
	var inner=width-1.0
	polygon([shoulder-upper*2-outside*inner,shoulder-upper*3+outside*inner,
		shoulder+upper*3+outside*width,elbow+bend*inner,wrist+cuff_edge*2.7,
		wrist-cuff_edge*2.5,elbow-bend*(inner-0.5),shoulder+upper*3-outside*width],Color("30292c"))
	polygon([shoulder-upper-outside*(inner-1),shoulder-upper+outside*(inner-1),
		shoulder+upper*4+outside*(width-1),elbow+bend*(inner-1),wrist-forearm+cuff_edge*1.7,
		wrist-forearm-cuff_edge*1.7,elbow-bend*(inner-1.5),shoulder+upper*4-outside*(width-1)],cloth)
	polygon([shoulder+outside*(inner-1),shoulder+upper*5+outside*(width-1),
		elbow+bend*(inner-1),elbow-bend*0.7,shoulder+upper*3-outside],cloth.lightened(0.18))
	polygon([elbow-bend*1.4,elbow+forearm*3-bend*0.5,wrist-forearm-cuff_edge*1.6,wrist-forearm+cuff_edge*0.5],cloth.darkened(0.21))
	polygon([wrist-forearm*2+cuff_edge*2,wrist+cuff_edge*2,wrist-cuff_edge*2,wrist-forearm*2-cuff_edge*2],Color("d7b96f") if glove else Color("c7bba4"))
	var knuckle=wrist+forearm*2.6
	polygon([wrist+cuff_edge*2,knuckle+cuff_edge*2,knuckle+forearm*1.7,knuckle-cuff_edge*1.7,wrist-cuff_edge*2],Color("3d2b28"))
	polygon([wrist+cuff_edge*1.1,knuckle+cuff_edge*1.2,knuckle+forearm*0.7,knuckle-cuff_edge,wrist-cuff_edge*1.1],Color("393640") if glove else Color("edc5a5"))
	return knuckle
func linen():
	# A complete, opaque, long-sleeved underdress, with neckline, seams,
	# cuffs and a shaded hem. Both shoes remain visible throughout dressing.
	art(0,0,64,62)
	draw_colored_polygon(PackedVector2Array([Vector2(26,60),Vector2(38,60),Vector2(42,66),Vector2(44,87),Vector2(20,87),Vector2(22,66)]),Color("9b9386"))
	draw_colored_polygon(PackedVector2Array([Vector2(27,61),Vector2(37,61),Vector2(40,67),Vector2(42,85),Vector2(22,85),Vector2(24,67)]),Color("e2dccb"))
	pixel(28,62,8,2,"b3aa96");pixel(29,62,6,1,"f6eedc")
	for x in [26,31,38]:pixel(x,69,1,15,"c5bdac")
	pixel(23,84,18,2,"f1e7d2")
	var lift=KEYS[key]*4 if kind=="dress_child" else 0
	tailored_sleeve(Vector2(25,65),Vector2(21,70),Vector2(22,76-lift),Color("e2dccb"),false)
	tailored_sleeve(Vector2(39,65),Vector2(43,70),Vector2(42,76-lift),Color("e2dccb"),false)
	art(0,86,64,10)

func dressing():
	if key>=7:
		art(0,0,64,96)
		return
	linen()
	if key<2:return
	# The dress is bunched at the hips before the hem drops. The cape
	# stays off the shoulders until the fastener is being adjusted.
	var waist: int=[77,74,70,67,65][key-2]
	polygon([Vector2(24,waist),Vector2(39,waist),Vector2(43,83),Vector2(44,87),
		Vector2(34,89),Vector2(24,88),Vector2(20,85)],Color("83766f"))
	polygon([Vector2(25,waist+1),Vector2(38,waist+1),Vector2(42,85),
		Vector2(34,88),Vector2(22,86)],Color("e8dfdb"))
	polygon([Vector2(33,waist+2),Vector2(35,waist+2),Vector2(39,87),Vector2(35,87)],Color("b8a9a6"))
	polygon([Vector2(26,waist+2),Vector2(28,waist+2),Vector2(27,85),Vector2(24,86)],Color("f5eeea"))
	if key>=5:
		polygon([Vector2(27,64),Vector2(36,64),Vector2(40,75),Vector2(31,74),Vector2(24,75)],Color("555362"))
		polygon([Vector2(28,66),Vector2(34,66),Vector2(36,71),Vector2(28,71)],Color("e9ddd8"))
		pixel(31,69,2,2,"cfaf68")
	tailored_sleeve(Vector2(39,65),Vector2(43,70),Vector2(37,waist+4),Color("e2dccb"),false)

func sleep_pose():
	# Lay the head on the pillow and close the eyes. The duvet sits
	# in front of the shoulders, and its fold follows the body's weight.
	art(0,0,64,43,0,-6)
	for eye in [Vector2(24,28),Vector2(36,28)]:
		polygon([eye+Vector2(0,-2),eye+Vector2(5,-2),eye+Vector2(6,1),
			eye+Vector2(4,4),eye+Vector2(0,3)],Color("e5ad8e"))
		pixel(eye.x,eye.y+1,2,1,"683f3d")
		pixel(eye.x+2,eye.y+2,3,1,"583535")
	polygon([Vector2(11,34),Vector2(18,33),Vector2(25,34),Vector2(36,34),
		Vector2(46,33),Vector2(53,35),Vector2(56,48),Vector2(49,56),
		Vector2(14,56),Vector2(8,49)],Color("535e64"))
	polygon([Vector2(11,36),Vector2(22,36),Vector2(29,37),Vector2(39,37),
		Vector2(49,35),Vector2(53,39),Vector2(54,50),Vector2(48,55),
		Vector2(15,55),Vector2(10,49)],Color("879899"))
	polygon([Vector2(12,37),Vector2(25,36),Vector2(38,37),Vector2(51,36),
		Vector2(49,39),Vector2(34,40),Vector2(21,39),Vector2(13,40)],Color("b3c0b9"))

func guide_pose():
	art(0,0,64,96)
	if kind=="mirror_guide":
		var shoulder=Vector2(27,47)
		tailored_sleeve(shoulder,Vector2(shoulder.x-6,56),reach+Vector2(2,0),Color("eee5d5"),false)
	elif kind=="mirror_guided":
		var shoulder=Vector2(38,63)
		tailored_sleeve(shoulder,Vector2(42,62),reach-Vector2(2,0),Color("3b435b"),false)
	elif kind=="guide":
		tailored_sleeve(Vector2(36,43),Vector2(43,55),reach,Color("374764"),true,true)
	else:
		tailored_sleeve(Vector2(28,63),Vector2(23,66),reach,Color("e1d8cc"),false)

func teaching_pose():
	art(0,0,64,96)
	var sleeve=Color("e9e0d2")
	if kind=="write_notes":
		var nib=reach+Vector2(key%3-8,key%2)
		var hand: Vector2=tailored_sleeve(Vector2(48,51),Vector2(51,44),nib+Vector2(2,3),sleeve,false)
		polygon([hand+Vector2(1,0),hand+Vector2(2,0),nib+Vector2(-2,-1),nib+Vector2(-3,-1)],Color("cdb288"))
		return
	if key in [0,8]:return
	if kind=="pack":
		var extension=sin(progress*PI)
		var grip=Vector2(46,61).lerp(reach,extension)
		tailored_sleeve(Vector2(47,52),Vector2(53,42),grip,sleeve,true)
		tailored_sleeve(Vector2(18,52),Vector2(22,43),grip-Vector2(17,1),sleeve,true)
	else:
		tailored_sleeve(Vector2(49,51),Vector2(55,44),reach+Vector2(0,key%2),sleeve,true)
		pixel(reach.x-2,reach.y-4+key%2,2,4,"e8c5a6")

func water_pose():
	art(0,0,64,96)
	var lower=roundf(sin(progress*PI)*3.0)
	var pouring=kind=="pour"
	var side=-1 if pouring else 1
	var grip=Vector2(32+side*19,(48 if pouring else 51)+lower)
	var elbow=Vector2(32+side*9,56)
	var glove=actor.custom_atlas.contains("everyday")
	tailored_sleeve(Vector2(32,43),elbow,grip,Color("374764" if glove else "eee5d5"),true,glove)
	var grip_center=grip+Vector2(side*2,2)
	draw_set_transform(Vector2(-32,-92/actor.perspective)+grip_center/Vector2(1,actor.perspective),0,Vector2(-side,1/actor.perspective))
	var tilt=roundf(sin(progress*PI)*4.0) if pouring else 0.0
	# The can has a curved handle, an open rim, and a tapered spout.
	polygon([Vector2(-8,-2),Vector2(8,-2),Vector2(11,3),Vector2(10,14),
		Vector2(6,17),Vector2(-8,16),Vector2(-12,12),Vector2(-12,3)],Color("393c3a"))
	polygon([Vector2(-8,0),Vector2(8,0),Vector2(9,4),Vector2(8,13),
		Vector2(5,15),Vector2(-7,14),Vector2(-10,11),Vector2(-10,4)],Color("818c81"))
	polygon([Vector2(-9,3),Vector2(-6,5),Vector2(-6,13),Vector2(-8,12)],Color("b7bdae"))
	polygon([Vector2(-9,-1),Vector2(-5,-3),Vector2(5,-3),Vector2(9,-1),Vector2(5,1),Vector2(-5,1)],Color("3c4d49"))
	polygon([Vector2(-9,6),Vector2(-20,tilt+1),Vector2(-25,tilt),Vector2(-26,tilt-3),
		Vector2(-22,tilt-5),Vector2(-17,tilt-2),Vector2(-8,4)],Color("a1aa9b"))
	polygon([Vector2(9,2),Vector2(14,1),Vector2(17,4),Vector2(17,9),Vector2(14,12),
		Vector2(9,13),Vector2(9,10),Vector2(14,9),Vector2(14,5),Vector2(9,5)],Color("575f56"))
	if progress>0.18 and progress<0.87:
		for drop in range(5):
			var descend=fmod(progress*3.6+drop*0.2,1.0)
			if pouring:pixel(-24+descend*7,tilt+descend*17,2,2,"abc8d1")
			else:pixel(-5+drop*2,-17+descend*15,1,2,"97b7c3")
func curtsy():
	var child=actor.custom_atlas.contains("child")
	var split=63 if child else 51
	var waist=75 if child else 67
	var hem=87 if child else 88
	var bend=KEYS[key];var forward=1 if actor.facing==2 else -1
	var drop=roundf(bend*(4 if child else 6));var lean=roundf(bend*2)*forward
	# Head and bodice stay joined; the skirt is redrawn row by row over
	# bent knees. Shoes are separately anchored to the same ground pixels.
	art(0,hem,64,96-hem)
	for y in range(waist,hem):
		var ratio=float(y-waist)/float(hem-waist)
		art(0,y,64,1,roundf(lean*(1-ratio)),roundf(drop*(1-ratio)))
	art(0,split,64,waist-split,lean,drop)
	art(0,0,64,split,lean,drop)
	if not child and bend>0:
		var hand=Vector2(32+forward*13+lean,70+drop/2)
		tailored_sleeve(Vector2(32+forward*6+lean,55+drop),Vector2(32+forward*13+lean,63+drop),hand,Color("ded6c2" if actor.custom_atlas.contains("vest") else "293a4c"),false)
func helper():
	if key==0 or key==8:
		art(0,0,64,96)
		return
	draw_texture(action_body,Vector2.ZERO)
	var shoulder=Vector2(28,43)
	var glove=actor.custom_atlas.contains("everyday")
	var cloth=Color("374764") if glove else Color("eee5d5")
	if kind=="comb":
		var offsets=[Vector2(13,13),Vector2(12,5),Vector2(9,-2),Vector2(9,5),Vector2(10,12),Vector2(9,0),Vector2(9,8),Vector2(14,14)]
		var wrist: Vector2=reach+offsets[key]
		var hand: Vector2=tailored_sleeve(shoulder,Vector2(19,54),wrist,cloth,true,glove)
		polygon([hand+Vector2(-5,-3),hand+Vector2(2,-5),hand+Vector2(4,-3),hand+Vector2(-4,0)],Color("593e30"))
		polygon([hand+Vector2(-5,-3),hand+Vector2(2,-5),hand+Vector2(3,-4),hand+Vector2(-4,-1)],Color("bd915e"))
		for tooth in range(3):pixel(hand.x-4+tooth*2,hand.y-1-tooth,1,2,"a47748")
	elif kind=="dress_helper":
		var wrists=[Vector2(23,59),Vector2(20,59),Vector2(16,57),Vector2(13,54),Vector2(14,55),Vector2(15,57),Vector2(17,59),Vector2(21,61)]
		tailored_sleeve(shoulder,Vector2(22,55),wrists[key],cloth,true,glove)
	else:
		var wrists=[Vector2(23,62),Vector2(16,57),Vector2(13,50),Vector2(11,47),Vector2(15,49),Vector2(18,52),Vector2(20,55),Vector2(22,60)]
		var hand: Vector2=tailored_sleeve(shoulder,Vector2(22,55),wrists[key],cloth,true,glove)
		if key in [3,4,5,6]:
			polygon([hand+Vector2(-10,-3),hand+Vector2(-2,-6),hand+Vector2(3,-2),hand+Vector2(0,4),hand+Vector2(-8,4)],Color("3f4b60"))
			polygon([hand+Vector2(-9,-3),hand+Vector2(-2,-5),hand+Vector2(1,-2),hand+Vector2(-6,1)],Color("8190a0"))
			polygon([hand+Vector2(-8,2),hand+Vector2(0,-1),hand+Vector2(0,1),hand+Vector2(-8,4)],Color("566780"))
func _draw():
	if actor==null:return
	var d=actor.perspective
	# Local art uses upright pixels; compensate only for map projection.
	draw_set_transform(Vector2(-32,(-92-lift)/d),0,Vector2(1,1/d))
	if kind=="nightgown":linen()
	elif kind=="dress_child":dressing()
	elif kind=="bed_edge":
		var straighten=clampf(progress*1.6,0.0,1.0)
		art(0,0,64,77,roundf((1-straighten)*-2),roundf((1-straighten)*4))
		art(0,77,64,11,0,roundf((1-straighten)*-2))
		art(0,88,64,8,roundf((1-straighten)*5),roundf((1-straighten)*-4))
		if reach!=Vector2.ZERO:
			tailored_sleeve(Vector2(38,65),Vector2(43,65),reach-Vector2(2,0),Color("3b435b"),false)
	elif kind=="sleep":
		sleep_pose()
	elif kind=="write":
		for x in [20,42]:pixel(x,74,4,20,"674d35")
		pixel(18,64,30,10,"4c3829");pixel(19,65,28,6,"a17b50")
		art(0,0,64,65,0,2)
		pixel(24,67,17,6,"d8cfba");pixel(27,73,5,12,"26313a");pixel(36,73,5,12,"26313a")
		pixel(25,85,8,4,"191c22");pixel(35,85,8,4,"191c22")
		tailored_sleeve(Vector2(43,53),Vector2(46,48),Vector2(45+key%2,43),Color("e3dac4"),false)
		pixel(46+key%2,39,1,7,"9e875a")
	elif kind in ["dress_helper","comb","stow"]:helper()
	elif kind in ["guide","guided","mirror_guide","mirror_guided"]:guide_pose()
	elif kind in ["point","pack","write_notes"]:teaching_pose()
	elif kind in ["fill","pour"]:water_pose()
	else:
		curtsy()
