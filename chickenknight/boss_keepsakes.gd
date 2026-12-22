extends Node2D
# Trophy ranks live in the profile, independent of heirlooms and run inventory.
enum Rank { EMPTY, SILVER, GOLD }
const SECTION:="boss_keepsakes"
const TITLES:=["","Cloak Shred","Magpie's Coin","Spear Hilt","Plume Feather","Owlknight's Helmet"]
# Odd-numbered wall bays between the existing torch pillars.
const BAYS:=[0,-7,-5,3,5,7]
const SILVER:=Color("ceeaff")
const GOLD:=Color("ffc34f")
const INK:=Color("100e1c")
const TRIM:=Color("b78449")
const FALL:=0.38
const TAKEN:=0.52
const Ground:=preload("res://floor_metric.gd")
var boss:=0
var rank:=Rank.EMPTY
var age:=0.0
var collected_at:=-1.0
var requested:=false
var source:=Vector2.ZERO
var landing:=Vector2.ZERO
var clock:=0.0
var near:=0
var above:=false
var icons:Array[Texture2D]=[]
var hint:=Control.new()
@onready var court=get_parent()
@onready var player=court.get_node("Player")

func _ready():
	icons.append(null)
	for sprite in ART:icons.append(pixel_art(sprite))
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	court.get_node("HUD").add_child(hint)
	hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint.draw.connect(draw_hint)
	reset()

func owned(id:int)->int:
	return clampi(int(player.evolutions.profile.get_value(SECTION,court.FOE_KEYS[id],0)),Rank.EMPTY,Rank.GOLD)

func reset():
	boss=0
	near=0
	above=false
	age=0.0
	requested=false
	collected_at=-1.0
	z_index=0
	hint.queue_redraw()
	queue_redraw()

func drop(id:int,at:Vector2):
	show()
	boss=id
	rank=Rank.SILVER if court.gauntlet else Rank.GOLD
	source=at
	landing=player._bounded(player.position+(at-player.position).limit_length(136.0))
	z_index=4
	player.set_physics_process(true)
	player.clear_combat_input()
	court.get_node("HUD").show()
	queue_redraw()
	hint.queue_redraw()

func pick_up():
	collected_at=age
	if rank>owned(boss):
		player.evolutions.profile.set_value(SECTION,court.FOE_KEYS[boss],rank)
		player.evolutions.save()
	hint.queue_redraw()

# The caller resumes the original stage-clear path only after the pickup finishes.
func advance(dt:float)->bool:
	age+=dt
	if collected_at<0 and age>=FALL:
		var duplicate:=owned(boss)>=rank
		if requested or Ground.distance(player.position,landing)<=38 or (duplicate and age>=1.0):
			pick_up()
	if collected_at>=0 and age-collected_at>=TAKEN:
		reset()
		return true
	return false

func bay(i:int)->Vector2:
	var x:int=BAYS[i]
	return Vector2(0,-court.HUB_SIZE*48)+court.FLOOR*Vector2(maxi(0,x),maxi(0,-x))

func _process(dt:float):
	var lobby:bool=court.room==court.Room.LOBBY and not court.get_node("Priest").departing
	if not lobby and not boss:
		if visible:
			hide()
			near=0
			hint.queue_redraw()
		return
	show()
	var frame:=floori(clock*20)
	clock+=dt
	if frame==floori(clock*20):return
	var old:=near
	near=0
	if lobby and player.is_physics_processing() and court.gallery.near<0 and not court.gallery.selecting:
		for i in range(1,BAYS.size()):
			if Ground.distance(bay(i)+Vector2(-signi(BAYS[i])*32,16),player.position)<=66:
				near=i
				break
	var at_table:bool=near!=0 and court.house.near
	if near!=old or above!=at_table or boss:hint.queue_redraw()
	above=at_table
	queue_redraw()

func draw_hint():
	var id:=boss if boss else near
	if not id or not court.get_node("HUD").visible:return
	var tier:=rank if boss else owned(id)
	var tint:=GOLD if tier==Rank.GOLD else SILVER if tier==Rank.SILVER else Color("c6c3d0")
	var title:String=court.STAGES[id]+"   ·   "+TITLES[id]
	var note:=""
	if boss:
		if collected_at>=0:
			note="Collected   ·   "+("Gold" if owned(id)==Rank.GOLD else "Silver")+" aura"
		else:
			note="Walk over it or press "+KeyboardOnly.hint("[ E ]","[ Y ]")+" to collect"
	elif tier==Rank.EMPTY:note="Empty   ·   Defeat the boss and collect its keepsake"
	elif tier==Rank.SILVER:note="Silver   ·   Collect it in Roguelike for gold"
	else:note="Gold   ·   Roguelike"
	var font:=ThemeDB.fallback_font
	var w:=maxf(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x,font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x)+40
	var box:=Rect2((hint.size.x-w)*0.5,49 if above else hint.size.y-68,w,52)
	hint.draw_rect(box.grow(2),INK)
	hint.draw_rect(box,Color("161325f2"))
	hint.draw_rect(box,tint.darkened(0.28),false,1)
	hint.draw_string(font,box.position+Vector2(0,21),title,HORIZONTAL_ALIGNMENT_CENTER,w,15,tint)
	hint.draw_string(font,box.position+Vector2(0,40),note,HORIZONTAL_ALIGNMENT_CENTER,w,13,Color("eee4d7"))

func _draw():
	if boss:
		var t:=clampf(age/FALL,0,1)
		var base:=source.lerp(landing,t)
		var center:=base+Vector2.UP*(24+42*sin(PI*t)+2*sin(age*5))
		if collected_at>=0:
			var u:=smoothstep(0,0.32,age-collected_at)
			center=center.lerp(player.position+Vector2.UP*62,u)
		draw_set_transform(base,0,Ground.SCALE)
		draw_circle(Vector2.ZERO,20,Color("090718a0"))
		draw_arc(Vector2.ZERO,21,0,TAU,32,GOLD if rank==Rank.GOLD else SILVER,2)
		draw_set_transform(Vector2.ZERO)
		show_piece(center.round(),boss,rank)
	elif court.room==court.Room.LOBBY and not court.get_node("Priest").departing:
		for id in range(1,BAYS.size()):mantel(id)

func mantel(id:int):
	var foot:=bay(id)
	var side:=signi(BAYS[id])
	var focus:=id==near
	var tier:=owned(id)
	var edge:=GOLD if tier==Rank.GOLD else SILVER if tier==Rank.SILVER else TRIM
	# Cut a velvet niche into the wall, resting on a projecting stepped stone shelf.
	var along:=Vector2(side,0.5)
	var out:=Vector2(-side,0.5)
	draw_set_transform_matrix(Transform2D(along,Vector2.DOWN,foot))
	for j in 4:
		var inset:int=[0,3,5,8][j]
		var w:=33-inset
		var top:=-114+inset
		var points:=PackedVector2Array([Vector2(-w,-18),Vector2(-w,top+16),Vector2(-w+14,top),Vector2(w-14,top),Vector2(w,top+16),Vector2(w,-18)])
		draw_colored_polygon(points,[INK,edge,Color("454056"),Color("1a1a31")][j])
	for s in [-1,1]:
		draw_rect(Rect2(27*s-1,-91,2,55),Color("827383"))
		draw_rect(Rect2(27*s-2,-92,4,4),edge)
	draw_set_transform(Vector2.ZERO)
	var a:=foot+Vector2.UP*28
	for x in [-21,21]:
		var q:Vector2=a+along*x
		draw_colored_polygon(PackedVector2Array([q,q+out*25,q+Vector2.DOWN*25]),INK)
		draw_line(q+out*16,q+Vector2.DOWN*21,TRIM,3)
	var left:=a-along*34
	var right:=a+along*34
	var front:=out*26
	var down:=Vector2.DOWN*9
	draw_colored_polygon(PackedVector2Array([left,left+front,left+front+down,left+down]),Color("302a41"))
	draw_colored_polygon(PackedVector2Array([left+front,right+front,right+front+down,left+front+down]),Color("413c55"))
	draw_polyline(PackedVector2Array([left+down,left+front+down,right+front+down]),INK,3)
	draw_polyline(PackedVector2Array([left+down*0.6,left+front+down*0.6,right+front+down*0.6]),edge.darkened(0.21),2)
	var top:=PackedVector2Array([left,right,right+front,left+front])
	draw_colored_polygon(top,Color("747084") if focus else Color("555166"))
	draw_polyline(PackedVector2Array([top[0],top[3],top[2]]),edge.lightened(0.32),2)
	var anchor:=a+out*13
	draw_set_transform(anchor,0,Ground.SCALE)
	draw_circle(Vector2.ZERO,17,INK)
	draw_circle(Vector2.ZERO,15,edge.darkened(0.36))
	draw_circle(Vector2.ZERO,13,Color("2c2236"))
	draw_set_transform(Vector2.ZERO)
	if tier:show_piece((anchor+Vector2.UP*(27+roundf(2*sin(clock*2+id)))).round(),id,tier)

func show_piece(at:Vector2,id:int,tier:int):
	var aura:=GOLD if tier==Rank.GOLD else SILVER
	var phase:=clock*2+id*1.72
	for j in 9:
		draw_circle(at,32-j*2+sin(phase),Color(aura,0.05+j*0.01))
	for i in 9:
		var t:=fposmod(phase*0.23+i*0.618,1)
		var pos:Vector2=(at+Vector2(sin(i*32.1+id)*23,24-55*t)).round()
		draw_rect(Rect2(pos,Vector2(2,2)),Color(aura,sin(PI*t)))
	draw_texture_rect(icons[id],Rect2(at-Vector2(18,18),Vector2(36,36)),false)
	var spark:=at+Vector2(15,-11)
	var glow:=Color(aura.lightened(0.4),0.64+0.35*sin(phase*1.5))
	draw_line(spark+Vector2.LEFT*3,spark+Vector2.RIGHT*3,glow,1)
	draw_line(spark+Vector2.UP*4,spark+Vector2.DOWN*4,glow,1)

const PALETTE:={
	"x":"120e22","s":"44445e","m":"838aa3","l":"bbcbe4","w":"f3f7ff",
	"b":"743428","o":"c16627","g":"f0a738","y":"ffdc6d","h":"fff3b4",
	"q":"311b49","p":"613788","v":"a472cf","a":"dda9ff",
	"d":"691932","r":"c83043","f":"ff6556","t":"229588","j":"84f6be"
}
const ART:=[
	[
		"..................",
		"......xxxxxx......",
		".....xslwwlsx.....",
		"....xlxvaaxmlx....",
		"...xmxpvavpxlmx...",
		"...xqpxvvpxqqpx...",
		"..xopvpxxxpvpgx...",
		"..xgpvppqpvppoyx..",
		".xgvppqppvppqqgx..",
		".xppqpppvqpqpxox..",
		".xqpqpvvppqxxqx...",
		"xgpqqvpqqppx.xx...",
		"xogypqqxqpx.......",
		"xgxqgox.xqx.......",
		"xx.xoqx..xx.......",
		"...xqx............",
		"....x.............",
		".................."
	],[
		"..................",
		"......xxxxxx......",
		"....xxhyyggoxx....",
		"...xhyggoooggox...",
		"..xhygoyyygooyox..",
		"..xygohhhygyogbx..",
		".xhgoyhobyhyyogbx.",
		".xygohhgyggygoogx.",
		".xygoyhhygooogobx.",
		".xggoogyhgogyyobx.",
		".xogogoyyyyyooobx.",
		".xbogoooggggogbbx.",
		"..xbyhgggoggyobx..",
		"..xbooyyyyygoobx..",
		"...xbbooggoobxx...",
		"....xxbbbbbbxx....",
		"......xxxxxx......",
		".................."
	],[
		"..................",
		"............xx....",
		"..........xxwlx...",
		".........xswllxx..",
		"......x...xwllmsx.",
		"......xmxxygmmxx..",
		"......xlgyybox....",
		".......xgjjtgx....",
		".......xotjgogx...",
		"......xybxgogmlx..",
		".....xbsbx.xxsxx..",
		"....xmbbx....x....",
		"...xbsbx..........",
		"..xybbx...........",
		"..xygx............",
		"...xx.............",
		"..................",
		".................."
	],[
		"..................",
		"..........xxxxxx..",
		"........xxffffrx..",
		"......xxffrrrdx...",
		".....xffrfrrdxx...",
		"....xfrfrrdxxx....",
		"....xrfrrgorrx....",
		"...xfrffgrddx.....",
		"...xrrfgddxx......",
		"...xdrgrrdx.......",
		"...xrgrddx........",
		"....xgrdx.........",
		"....xyxx..........",
		"...xyx............",
		"..xyx.............",
		"..xx..............",
		"..................",
		".................."
	],[
		"..................",
		"..x............x..",
		"..xlx..xxxx..xlx..",
		".xwlxxmwwlmmxxlmx.",
		".xwsllyygogllmsmx.",
		".xlmgylwwllmyomxx.",
		"..xylllwglmmmgyx..",
		"..xwmxsgyogsxmmx..",
		"..xslwxxgoxxlmsx..",
		"..xmlxyxgoxygsmx..",
		"..xslxxxgoxxxmsx..",
		"..xsmmssyossmssx..",
		".xmsmssmxoxmssmsx.",
		".xmmsssx.x.xsssxx.",
		"..xxmsx.....xsxx..",
		"....xx.......xx...",
		"..................",
		".................."
	]
]

func pixel_art(rows:Array)->ImageTexture:
	var img:=Image.create(18,18,false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var key:String=rows[y][x]
			if key!=".":img.set_pixel(x,y,Color(PALETTE[key]))
	return ImageTexture.create_from_image(img)
