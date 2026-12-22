extends Node2D

# Draw at half resolution. The menu displays this viewport with nearest filtering.
const DARK:=Color("2b1023")
const BRONZE:=Color("8b422e")
const GOLD:=Color("ed963b")
const LIGHT:=Color("fff0a1")
# Hand-lettered 7 x 9 capitals. Each bit is one solid pixel.
const LETTERS:={
	"C":[31,51,97,96,96,96,97,51,30],
	"H":[119,99,99,99,127,99,99,99,119],
	"I":[31,14,14,14,14,14,14,14,31],
	"K":[119,99,102,108,120,108,102,99,119],
	"E":[127,99,97,100,124,100,97,99,127],
	"N":[103,115,123,123,111,111,103,99,115],
	"G":[31,51,97,96,111,99,99,51,31],
	"T":[127,107,73,8,8,8,8,8,28]
}

static func word(canvas:CanvasItem,center:int,top:int,wording:String,sx:int,sy:int,cream:bool):
	var width:=wording.length()*8-3
	var left:=center-floori(width*sx*0.5)
	for letter in wording:
		var rows:Array=LETTERS[letter]
		var cols:=5 if letter=="I" else 7
		for y in 9:
			var color:=Color("fff8dc") if cream else Color("ffda65")
			if y>=5:color=Color("ebd6a9") if cream else Color("f6a538")
			for x in cols:
				var bit:=1<<(cols-x-1)
				if not rows[y]&bit:continue
				var rect:=Rect2(left+x*sx,top+y*sy,sx,sy)
				canvas.draw_rect(Rect2(rect.position+Vector2(0,sy),rect.size),Color("673327"))
				canvas.draw_rect(rect,color)
				if y==0 or not rows[y-1]&bit:
					canvas.draw_rect(Rect2(rect.position,Vector2(sx,1)),Color.WHITE if cream else LIGHT)
		left+=(cols+1)*sx

static func lettering(canvas:CanvasItem):
	word(canvas,170,29,"CHICKEN",4,4,true)
	word(canvas,170,74,"KNIGHT",5,4,false)

func gem(x:int,y:int,r:int) -> void:
	var p:=Vector2(x,y)
	draw_circle(p,r+1,DARK)
	draw_circle(p,r,BRONZE)
	draw_circle(p+Vector2(0,-1),r-1,GOLD)
	draw_circle(p+Vector2(-1,-2),r-3,LIGHT)

func sword() -> void:
	draw_set_transform(Vector2(43,26),0.155)
	draw_colored_polygon([Vector2(0,-7),Vector2(242,-7),Vector2(263,0),Vector2(242,8),Vector2(0,8)],DARK)
	draw_colored_polygon([Vector2(0,-6),Vector2(242,-6),Vector2(261,0),Vector2(242,7),Vector2(0,7)],Color("89808c"))
	draw_colored_polygon([Vector2(0,-6),Vector2(242,-6),Vector2(261,0),Vector2(0,0)],Color("fff9e4"))
	draw_colored_polygon([Vector2(0,0),Vector2(261,0),Vector2(241,4),Vector2(0,4)],Color("bdb4ba"))
	draw_rect(Rect2(-43,-4,45,9),DARK)
	draw_rect(Rect2(-43,-3,45,6),BRONZE)
	for i in 8:
		var x: int=-42+i*5
		draw_line(Vector2(x,2),Vector2(x+3,-3),GOLD,2)
	draw_line(Vector2(-9,19),Vector2(3,-17),BRONZE,8)
	draw_line(Vector2(-9,19),Vector2(3,-17),GOLD,5)
	draw_line(Vector2(-11,19),Vector2(1,-17),LIGHT,2)
	gem(-9,19,7)
	gem(3,-17,7)
	gem(-3,0,9)
	draw_circle(Vector2(-3,0),5,Color("871633"))
	draw_circle(Vector2(-4,-1),3,Color("ed3e36"))
	draw_rect(Rect2(-6,-3,2,2),Color.WHITE)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	sword()
	word(self,165,25,"CHICKEN",2,2,true)
	word(self,165,46,"KNIGHT",3,2,false)
