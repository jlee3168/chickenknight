extends RefCounted
const G:=preload("res://floor_metric.gd")
const Chick:=preload("res://chick_sprites.gd")
const Sheet:=preload("res://roll.png")
const COLORS:={
	"7ea7f2":"y","6c8fcf":"a","1b2042":"o","323b7b":"f","696a6a":"g",
	"595652":"s","000000":"#","df7126":"f","ac3232":"r"
}
static var texture:Texture2D

static func travel(u:float)->float:
	# Push off early and coast into a planted landing.
	var t:=clampf(u,0,1)
	return t*t*(3-2*t)+1.8*t*t*(1-t)*(1-t)

# Keep the original ten hand-drawn tuck poses and the normal chick palette.
static func sheet()->Image:
	var source:=Sheet.get_image()
	var result:=Image.create(400,40,false,Image.FORMAT_RGBA8)
	for y in 40:
		for x in 400:
			var pixel:=source.get_pixel(x,y)
			if pixel.a==0:continue
			var key:String=COLORS.get(pixel.to_html(false),"#")
			if y==0 or source.get_pixel(x,y-1).a==0:
				if key=="s":key="h"
				elif key=="r":key="p"
			result.set_pixel(x,y,Chick.COLORS[key])
	# Keep the folded wing visible as the helmet moves around the body.
	var wings:=[Vector2i(10,26),Vector2i(10,23),Vector2i(12,21),Vector2i(15,21),Vector2i(18,19),
		Vector2i(20,19),Vector2i(21,22),Vector2i(20,25),Vector2i(13,26),Vector2i(10,26)]
	for frame in 10:
		var origin:=Vector2i(frame*40,0)
		for y in Chick.WING.size():
			for x in Chick.WING[y].length():
				var mark:String=Chick.WING[y][x]
				if mark==".":continue
				var q:Vector2i=origin+wings[frame]+Vector2i(x,y)
				if result.get_pixelv(q).a>0:result.set_pixelv(q,Chick.COLORS[mark])
	return result

static func draw(c:Node2D,at:Vector2,dir:Vector2,t:float,distance:float):
	if not texture:texture=ImageTexture.create_from_image(sheet())
	var axis:=dir*G.SCALE
	c.draw_set_transform(at)
	for j in 4:
		var age:=t-j*0.068
		if age<=0 or age>0.38:continue
		var dust:=-axis*distance*(travel(t)-travel(t-age))
		dust+=dir.orthogonal()*G.SCALE*(4+age*20)*(1 if j%2 else -1)
		dust.y-=age*12
		c.draw_rect(Rect2(dust.round(),Vector2(4,2)),Color(0.95,0.8,0.53,0.64-age*1.6))
	var frame:=clampi(floori(t*10),0,9)
	c.draw_set_transform(at.round(),0,Vector2(-1 if dir.x<0 else 1,1))
	c.draw_texture_rect_region(texture,Rect2(-20,-40,40,40),Rect2(40*frame,0,40,40))
	c.draw_set_transform(Vector2.ZERO)
