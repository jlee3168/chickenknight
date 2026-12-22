extends Node2D

const DARK:=Color("55374c")
const STONE:=Color("bf9aa0")
const IVORY:=Color("ffe6cd")
const WHITE:=Color("fffae1")
const BRASS:=Color("ab5927")
const GOLD:=Color("ffbd42")
const WINE:=Color("66132b")
const RUBY:=Color("bf2636")

func block(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func _draw():
	# Steps with a two-to-one tread and a carved lip.
	for i in 3:
		var w:=63-i*7
		var y:=12-i*6
		for j in 12:
			block(-w+22-j*2,y-11+j,2*(w-22+j*2),2,IVORY)
		block(-w,y,2*w,7,DARK)
		block(-w+1,y,2*w-2,5,STONE)
		block(-w,y,2*w,2,WHITE)
		block(-23,y-5,46,10,BRASS)
		block(-21,y-5,42,10,WINE)
		block(-17,y-5,34,6,RUBY)
	block(-35,-78,70,76,DARK)
	block(-33,-76,66,72,IVORY)
	block(-26,-72,52,63,BRASS)
	block(-24,-70,48,59,GOLD)
	block(-23,-69,46,55,WINE)
	block(-20,-66,40,46,RUBY)
	for i in range(-2,3):
		for j in 6:block(i*8+4*(j%2)-1,-65+j*8,2,2,BRASS)
	for i in 18:
		var w:=39-i*2
		block(-w,-78-i,w*2,1,DARK if i<2 else WHITE if i<5 else GOLD if i<7 else BRASS if i<9 else IVORY)
	for side in [-1,1]:
		draw_set_transform(Vector2.ZERO,0,Vector2(side,1))
		for j in 5:
			block(7+j*4,-83+j,7,2,BRASS)
		for x in [26,34]:
			block(x,-75,3,50,STONE)
			block(x,-75,1,50,WHITE)
		for y in [-76,-69,-34]:
			block(24,y,15,5,DARK)
			block(24,y,15,3,GOLD)
			block(25,y,13,1,WHITE)
		block(23,-29,19,29,DARK)
		block(24,-28,17,26,STONE)
		block(25,-27,12,25,IVORY)
		block(27,-19,8,14,STONE)
		block(29,-18,4,12,WHITE)
		block(21,-29,22,8,DARK)
		block(22,-28,20,5,GOLD)
		block(23,-28,18,2,WHITE)
		block(22,-5,20,4,BRASS)
		block(22,-5,20,2,GOLD)
		for j in 4:
			block(28-j,-80-j,5+j*2,1,GOLD)
			block(27+j,-84-j,7-j*2,1,WHITE)
	draw_set_transform(Vector2.ZERO)
	for j in 9:
		var w:=5-absi(j-4)
		block(-w,-92+j,w*2,1,BRASS)
		if w>1:block(1-w,-92+j,w*2-2,1,RUBY)
	block(-1,-91,2,3,WHITE)
