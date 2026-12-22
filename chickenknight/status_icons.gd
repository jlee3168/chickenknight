extends Control

const Book:=preload("res://patron_book.gd")
const Items:=preload("res://blessings.gd")
const Birds:=preload("res://hatchlings.gd")
const GLYPHS:={
	"silver":["..***..",".*###*.","*##*##*","*##*##*","*##*##*",".*###*.","..***.."],
	"heart":[".......",".##.##.","#*#####","#######",".#####.","..###..","...#..."],
	"reach":["...#...","..###..",".#.#.#.","##.*.##",".#.#.#.","..###..","...#..."],
	"axe":["...#...","..###..","...**##","..#..##",".#....#","#......","......."],
	"ghost":["..###..",".#####.",".#.#.#.",".#####.",".#####.",".#.#.#.","......."],
	"crit":["...*...",".*.#.*.","..###..","*##*##*","..###..",".*.#.*.","...*..."],
	"blade":[".....##","....##.","...##..","#.##...",".##....",".*#....","*..#..."],
	"guard":["...#...",".#####.",".##*##.",".##*##.",".#####.","..###..","...#..."],
	"dash":[".......","#..#...",".##.##.","..**.**",".##.##.","#..#...","......."],
	"stun":["...*...","..***..","*******",".*****.","..***..",".**.**.",".*...*."],
	"push":["#..#..#","##.##.#",".##.###","..##..#",".##.###","##.##.#","#..#..#"]
}
const DARK:=Color("100f19")
var slot:=0
var test_player:Node2D

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(preload("res://set_banner.gd").new(test_player if test_player else get_parent().player, test_player!=null))

func _process(_delta:float) -> void:
	queue_redraw()

# Bright arc is time left. The gold marker travels clockwise from noon.
static func dial(canvas:CanvasItem,at:Vector2,progress:float,tint:Color,radius:=11.0) -> void:
	var angle:=TAU*clampf(progress,0,1)-PI/2
	canvas.draw_arc(at,radius,-PI/2,1.5*PI,36,DARK,4)
	if progress<1:
		canvas.draw_arc(at,radius,angle,1.5*PI,36,tint,2)
	if progress>=0:
		var hand:=Vector2.from_angle(angle)
		canvas.draw_line(at+hand*(radius-3),at+hand*(radius+1),Color("fff5b0"),2)
		canvas.draw_rect(Rect2((at+hand*radius).round()-Vector2.ONE,Vector2(3,3)),Color("ffcf55"))

static func glyph(canvas:CanvasItem,at:Vector2,key:String) -> void:
	var rows:Array=GLYPHS[key]
	for y in rows.size():
		for x in rows[y].length():
			var mark:String=rows[y][x]
			if mark!=".":
				canvas.draw_rect(Rect2(at+Vector2(x*2-7,y*2-7),Vector2(2,2)),Color("c0e2ff" if key=="silver" else "ffda65") if mark=="*" else Color("fff8e0"))

func badge(icon,_label:String,good:=true,left:=0.0,total:=0.0,pips:=0,lit:=true) -> void:
	var at:=Vector2(26+27*(slot%8),131+27*(slot/8))
	slot+=1
	var tint:=Color("82ffab") if good else Color("ff8174")
	var bg:=Color("126740") if good else Color("9a2237")
	draw_circle(at,11,bg if lit else bg.darkened(0.55))
	if icon is int:
		draw_texture_rect(Items.icon(icon),Rect2(at-Vector2(8,8),Vector2(16,16)),false)
	else:
		glyph(self,at,icon)
	if not lit:draw_circle(at,9,Color("09201988"))
	dial(self,at,1-left/total if total>0 else -1,tint if lit else tint.darkened(0.55))
	for i in pips:
		var point:=at+Vector2(4*i-2*(pips-1),9)
		draw_rect(Rect2(point-Vector2(2,2),Vector2(4,5)),DARK)
		draw_rect(Rect2(point-Vector2.ONE,Vector2(2,3)),Color("ffdf70"))

func _technique(at:Vector2,key:String,left:float,total:float,tint:Color,boon:Texture2D=null) -> void:
	var ready:=left<=0.000001
	draw_circle(at,15,DARK)
	draw_circle(at,14,Color(tint,0.23 if ready else 0.09))
	if boon:
		draw_texture_rect(boon,Rect2(at-Vector2(13,13),Vector2(26,26)),false)
	elif key=="P":
		preload("res://heirloom_catalog.gd").icon(self,(test_player if test_player else get_parent().player).relic.id,at)
	elif key=="U":glyph(self,at,"blade")
	elif key=="Dash":glyph(self,at,"dash")
	elif key=="I":
		draw_colored_polygon([at+Vector2(-11,4),at+Vector2(12,-7),at+Vector2(2,3),at+Vector2(0,1)],tint)
		draw_line(at+Vector2(-10,8),at+Vector2(0,3),Color.WHITE,2)
	else:
		draw_arc(at,10,0.2,TAU-0.8,20,tint,3)
		draw_arc(at,6,PI,TAU,10,Color.WHITE,2)
	if not ready:
		draw_circle(at,13,Color("09091999"))
		if total>=1:
			draw_string(ThemeDB.fallback_font,at+Vector2(-14,5),str(ceili(left)),HORIZONTAL_ALIGNMENT_CENTER,28,14,Color.WHITE)
	dial(self,at,-1.0 if ready else 1-left/total,tint,15)
	if KeyboardOnly.pad:key="B" if key=="Dash" else KeyboardOnly.COMBAT_KEYS.get(key,key)
	var w:=34 if key=="Dash" else 22 if key.length()>1 else 14
	draw_rect(Rect2(at+Vector2(-w/2,10),Vector2(w,14)),DARK)
	draw_string(ThemeDB.fallback_font,at+Vector2(-w/2,21),key,HORIZONTAL_ALIGNMENT_CENTER,w,12,tint)

func _techniques(p) -> void:
	var y:=int(size.y)-62 if test_player or get_parent().court.descent.visible else 85
	var dash_active:bool=p.dash_left>0
	var ready:bool=p.max_dashes>p.dashes_spent
	var dash_time:float=p.dash_left if dash_active else (0.0 if ready else p.dash_delay)
	var slots:=[
		["U",p.cooldown,p.cooldown_duration,Color("fff5da")],
		["I",p.moves.pierce_delay,p.moves.PIERCE_COOLDOWN,Color("92eaff")],
		["O",p.moves.charge_delay,p.moves.CHARGE_COOLDOWN,Color("ffce68")],
		["Dash",dash_time,p.dash_duration if dash_active else p.DASH_DELAY,Color("8defaa")]]
	for k in slots.size():
		var at:=Vector2(30+44*k,y)
		var args:Array=slots[k]
		var patron:int=p.patrons.slots[k] if p.patrons else -1
		var tint:Color=args[3]
		var boon:Texture2D
		if patron>=0:
			tint=Book.RANK_INK[Book.grade(k,p.patrons.slot(k))]
			boon=Book.symbol(patron,k)
		_technique(at,args[0],args[1],args[2],tint,boon)
		if k==0 and p.patrons:
			var x:float=at.x-3*(p.patrons.infusions.size()-1)
			for element in p.patrons.infusions:
				draw_circle(Vector2(x,at.y-17),2.5,Book.tint(element))
				x+=6
	if p.max_dashes>1:
		draw_string(ThemeDB.fallback_font,Vector2(177,y-7),str(p.max_dashes-p.dashes_spent),HORIZONTAL_ALIGNMENT_CENTER,16,11,Color.WHITE)
	if p.relic.id>=0:
		var row:Array=p.H.LIST[p.relic.id]
		_technique(Vector2(206,y),"P",p.relic.cooldown,row[2],Color(row[4]))
		var info:=""
		if p.relic.id==p.H.LANTERN:info=str(p.relic.souls)
		elif p.relic.bolts>0:info=str(p.relic.bolts)
		elif p.relic.active>0:info="Recall" if is_inf(p.relic.active) else "%.1fs"%p.relic.active
		if info!="":draw_string(ThemeDB.fallback_font,Vector2(224,y+5),info,HORIZONTAL_ALIGNMENT_CENTER,52,12,Color("fff3cd"))

func _draw() -> void:
	if test_player:
		_techniques(test_player)
		return
	var hud=get_parent()
	if hud.cinematic or hud.grab_bars:return
	var p=hud.player
	var w=hud.court.waves
	if hud.court.room==hud.court.Room.LOBBY:
		draw_set_transform(Vector2(0,size.y-170))
	_techniques(p)
	slot=0
	if w.active and w.pickups.silver_left>0:
		badge("silver","Silver Shower · Guaranteed silver",true,w.pickups.silver_left,w.pickups.silver_duration)
	var dealer=hud.court.get_node("Route/Crow").magpie
	if dealer:
		for id in p.locked_blessings:
			badge(id,Items.NAMES[id]+" · Held until Bankruptcy",false)
		if dealer.wager_time>0:badge("blade",dealer.result,p.wager>1,dealer.wager_time,9)
	match p.bird:
		Birds.CHICK:
			badge("heart",p.passive_status(),true,0,0,p.underdog_bonus(),p.underdog_bonus()>0)
		Birds.GOSLING:
			badge("reach",p.passive_status(),true,p.chain_time,p.CHAIN_DURATION if p.chain_time>0 else 0.0,p.chain_steps,p.chain_time>0)
		Birds.OWLET:
			badge("axe",p.passive_status())
		Birds.SPARROW:
			badge("ghost","Afterimage" if p.echo_timer>0 else p.passive_status(),true,p.echo_timer,p.ECHO_DELAY+p.SLASH_TIME if p.echo_timer>0 else 0.0,0,p.echo_ready or p.echo_timer>0)
	if p.stack_count(Items.SNIPER)>0:
		badge(Items.SNIPER,"Sunpiercer",true,1.0-p.orbit.sniper_charge,1.0)
	if p.perfect_ready:badge("crit","Next attack is a guaranteed critical")
	if p.resolve>0 and p.health<p.max_health*0.5:badge(16,Items.NAMES[16])
	if p.xp_time>0:
		for id in [Items.BOOTS,Items.FANG,Items.SHELL]:
			if p.stack_count(id)>0:badge(id,Items.NAMES[id],true,p.xp_time,p.XP_DURATION)
	if w.active and w.immunity>0:badge("guard","Damage immunity",true,w.immunity,w.PROTECTION)
	if p.push_cooldown>0:badge("push","Knockback immunity",true,p.push_cooldown,p.push_duration)
	if p.stun_left>0:badge("stun","Stunned",false,p.stun_left,p.CONTACT_STUN)
	if p.shield_delay>0 and p.shield<p.max_shield:badge(Items.WARD,"Shield delay",false,p.shield_delay,p.shield_recovery_delay)
	if p.combo>0:_combo(p)
# Sample the shake without consuming the run's random number stream.
func _combo(p) -> void:
	var age:float=p.combo_age
	var intensity:=minf(1.0,p.combo/16.0)
	var pop:=1-smoothstep(0,0.35,age)
	var beat:=floorf(age*24)
	var shake:=Vector2(sin(beat*2.46),cos(beat*4.26))*(0.5+7*intensity)*(0.25+0.75*pop)
	var at:=(Vector2(16,176+27*maxi(0,(slot-1)/8))+shake).round()
	var hot:=Color("ffdc74").lerp(Color("ff6840"),intensity).lerp(Color.WHITE,pop)
	var font:=ThemeDB.fallback_font
	var count:="×%d"%p.combo
	var px:=roundi(29+intensity*8+pop*7)
	var width:=font.get_string_size(count,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string_outline(font,at,count,HORIZONTAL_ALIGNMENT_LEFT,-1,px,6,DARK)
	draw_string(font,at,count,HORIZONTAL_ALIGNMENT_LEFT,-1,px,hot)
	var tag:=at+Vector2(width+5,-3)
	draw_string_outline(font,tag,"COMBO",HORIZONTAL_ALIGNMENT_LEFT,-1,13,4,DARK)
	draw_string(font,tag,"COMBO",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("ffe8b3"))
	if p.combo>=5:
		var bonus:="×%.1f"%p.combo_scale
		draw_string_outline(font,tag+Vector2(61,0),bonus,HORIZONTAL_ALIGNMENT_LEFT,-1,14,4,DARK)
		draw_string(font,tag+Vector2(61,0),bonus,HORIZONTAL_ALIGNMENT_LEFT,-1,14,hot)
	if age<0.95:
		var ink:=Color("86faff") if p.combo_action=="PERFECT" else Color("ffbb66")
		ink.a=1-smoothstep(0.55,0.95,age)
		draw_string_outline(font,at+Vector2(2,17),p.combo_action,HORIZONTAL_ALIGNMENT_LEFT,-1,12,4,Color(DARK,ink.a))
		draw_string(font,at+Vector2(2,17),p.combo_action,HORIZONTAL_ALIGNMENT_LEFT,-1,12,ink)
