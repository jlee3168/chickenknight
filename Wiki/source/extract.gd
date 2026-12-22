extends SceneTree
# Export public game definitions and field guide artwork. No player profile is loaded.
const I=preload("res://blessings.gd")
const S=preload("res://item_sets.gd")
const P=preload("res://patron_book.gd")
const H=preload("res://heirloom_catalog.gd")
const B=preload("res://hatchlings.gd")
const F=preload("res://field_entries.gd")
const E=preload("res://event_catalog.gd")
const R=preload("res://descent_rooms.gd")
const M=preload("res://descent_mutations.gd")
const A=preload("res://pilgrimage_attacks.gd")
const W=preload("res://pilgrimage_arms.gd")
const PATH="res://../Wiki/source/"
func icon(t:Texture2D)->String:
	return "data:image/png;base64,"+Marshalls.raw_to_base64(t.get_image().save_png_to_buffer())

func _initialize():
	extract.call_deferred()

func extract():
	var T=load("res://field_guide.gd")
	var data:={"items":[],"sets":[],"birds":[],"patrons":[],"duos":P.PAIRS,"events":[],"heirlooms":[],"rooms":[],"mutations":[],"weapons":[],"foes":F.FOES,"roster":F.ROSTER,"moves":F.MOVES,"notes":F.NOTES,"lessons":T.LESSONS,"pad":T.PAD_KEYS,"tiers":I.TIERS,"chests":I.CHEST_COUNTS,"costs":I.CHEST_COSTS,"media":{}}
	for i in I.NAMES.size():
		if not I.available(i):continue
		data.items.append({"id":i,"name":I.NAMES[i],"tier":I.TIERS[I.RARITY[i]],"color":I.COLORS[I.RARITY[i]].to_html(false),"description":I.description(i),"set":S.group(i),"icon":icon(I.icon(i)),"stats":S.EXTRA[i-40][4] if i>=40 else {},"value":I.bonus(i)})
	for i in S.NAMES.size():
		var effects:=[]
		for n in range(3,S.maximum(i)+1):effects.append(S.effect(i,n))
		data.sets.append({"name":S.NAMES[i],"color":S.tint(i).to_html(false),"bonuses":S.BONUSES[i],"effects":effects})
	for i in B.NAMES.size():
		data.birds.append({"name":B.NAMES[i],"passive":B.PASSIVES[i],"description":B.DESCRIPTIONS[i],"kills":B.KILL_GOALS[i],"weapon":B.WEAPONS[i],"damage":B.DAMAGE[i]*10,"reach":B.REACH[i],"haste":B.HASTE[i],"icon":icon(B.sheet(i,0))})
	for i in P.NAMES.size():
		var gifts:=[]
		for k in 7:gifts.append([P.gift(i,k),P.GIFTS[i][k],icon(P.symbol(i,k))])
		data.patrons.append({"name":P.NAMES[i],"title":P.TITLES[i],"color":P.COLORS[i],"icon":icon(P.symbol(i)),"gifts":gifts,"goal":P.GOALS[i]})
	for i in E.NAMES.size():
		data.events.append([E.NAMES[i],E.DETAILS[i],E.LENGTH[i],E.RARITY[E.tier(i)],E.INKS[i],E.SIGNS[i]])
	for i in H.LIST.size():data.heirlooms.append(H.LIST[i]+[H.requirement(i,{}).split("   ·")[0]])
	for i in R.NAMES.size():data.rooms.append([R.NAMES[i],R.NOTES[i],R.TYPES[R.category(i)],R.HUES[R.category(i)]])
	for i in M.LIST.size():data.mutations.append(M.LIST[i]+[M.GROUPS[M.slot(i)],M.COLORS[M.slot(i)]])
	var pilgrimage=load("res://pilgrimage.gd")
	for i in pilgrimage.Gear.size():data.weapons.append([pilgrimage.Gear[i],A.MOVES[i],icon(W.sprite(i))])
	for row in F.FOES:
		for key in [row[1]]+row[3]:
			if data.media.has(key):continue
			var tex=load("res://guide_media/"+key+".res")
			var im=tex.get_image()
			if im.is_compressed():im.decompress()
			var encoded=im.save_webp_to_buffer(true,0.83)
			data.media[key]=[int(tex.resource_name),"data:image/webp;base64,"+Marshalls.raw_to_base64(encoded)]
	var file=FileAccess.open(PATH+"catalog.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	print("Extracted ",data.items.size()," items and ",data.media.size()," sheets.")
	quit()
