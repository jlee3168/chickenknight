extends Node2D

# Keep the masonry cached. Only draw dust and shafts in the current view.
var age:=0.0
func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE

func _process(dt:float) -> void:
	var last:=floori(age*12)
	age+=dt
	if floori(age*12)!=last:queue_redraw()

func _draw() -> void:
	var view:=get_canvas_transform().affine_inverse()*get_viewport_rect()
	var center:=view.get_center()
	for x in range(floori(view.position.x/480)-1,ceili(view.end.x/480)+1):
		var pt:=Vector2(x*480+210-fposmod(center.y*0.25,480.0),center.y)
		for w in [80,53,24]:
			var offset:=Vector2(-0.25,1)*view.size.y
			var width:Vector2=Vector2.RIGHT*w
			draw_colored_polygon([pt-offset-width,pt-offset+width,pt+offset+width,pt+offset-width],Color(0.6,0.83,1,0.008))
	for x in range(floori(view.position.x/128),ceili(view.end.x/128)):
		for y in range(floori(view.position.y/128),ceili(view.end.y/128)):
			for j in 1:
				var phase:=x*21+y*5+j*37
				var t:=fposmod(age*0.17+sin(phase)*13,1.0)
				var at:=Vector2(x*128+64+sin(phase+0.7*t)*53,y*128+114-t*104)
				draw_rect(Rect2(at.round(),Vector2(1+j%2,2)),Color(1,0.84,0.51,sin(t*PI)*0.22))
