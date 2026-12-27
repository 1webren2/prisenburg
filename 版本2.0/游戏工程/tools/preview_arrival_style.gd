extends SceneTree
const Style=preload("res://scripts/arrival_style.gd")
const Piece=preload("res://scripts/opening_arrival_piece_polished.gd")
const Furnishing=preload("res://scripts/opening_arrival_furnishing.gd")

class Board extends Node2D:
	func _draw():
		draw_rect(Rect2(0,0,1152,720),Color("182124"))
		for rect in [Rect2(28,96,350,210),Rect2(400,96,350,210),Rect2(28,330,722,280),Rect2(772,96,352,514)]: draw_rect(rect,Color("263135"))
		Style.wall(self,Rect2(42,135,322,150),1.0)
		draw_set_transform(Vector2(414,135),0,Vector2(1,0.65));Style.floor_tiles(self,Rect2(0,0,322,230),true);draw_set_transform(Vector2.ZERO)
		for i in range(4):
			draw_rect(Rect2(40+i*64,650,56,26),Style.STONE[i])
		for i in range(3): draw_rect(Rect2(350+i*64,650,56,26),[Style.WOOD,Style.WOOD_LIGHT,Style.WOOD_DARK][i])
		draw_rect(Rect2(600,650,56,26),Style.CLOTH);draw_rect(Rect2(675,650,56,26),Style.GOLD)

func label(board,text: String,at: Vector2,size=18):
	var item=Label.new();item.text=text;item.position=at
	var font=SystemFont.new();font.font_names=PackedStringArray(["Microsoft YaHei","sans-serif"])
	item.add_theme_font_override("font",font);item.add_theme_font_size_override("font_size",size);item.modulate=Color("d8d6c5");board.add_child(item)

func _initialize(): run.call_deferred()
func run():
	root.size=Vector2i(1152,720)
	var board=Board.new();board.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;root.add_child(board)
	label(board,"普里森堡 · 材质样板 v1",Vector2(32,25),28)
	label(board,"01 石墙 / 原生纹理密度",Vector2(42,105))
	label(board,"02 石地 / 0.65地面投影",Vector2(414,105))
	label(board,"03 分段长桌 / 人物同屏参照",Vector2(42,342))
	label(board,"04 石柱 / 收敛高光",Vector2(786,105))
	label(board,"石材                         木材                    织物 / 金属",Vector2(40,620),16)
	var world=Node2D.new();world.scale=Vector2(1,0.65);board.add_child(world)
	var table=Piece.new();table.kind="table";table.width=360;table.height=74;table.solid=false;table.position=Vector2(400,820);world.add_child(table)
	var column=Furnishing.new();column.kind="column";column.position=Vector2(950,830);world.add_child(column)
	for row in [["res://assets/characters/aubrey/model_v3.png",Vector2(100,420)],["res://assets/characters/sibylla/walk_everyday_v7.png",Vector2(610,420)]]:
		var sprite=Sprite2D.new();sprite.texture=load(row[0]);sprite.region_enabled=true;sprite.region_rect=Rect2(128,0,64,96)
		sprite.centered=false;sprite.position=row[1];board.add_child(sprite)
	await process_frame;await process_frame;RenderingServer.force_draw()
	var result=root.get_texture().get_image().save_png("res://artifacts/polish_style_board.png")
	print("STYLE BOARD: ",result);quit(0 if result==OK else 1)
