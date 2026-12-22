extends RefCounted

const Birds := preload("res://hatchlings.gd")
const Items := preload("res://blessings.gd")
const SAVE := "user://evolutions.cfg"
var profile := ConfigFile.new()
var transient := false
var dirty := false
var save_after := 0

var notices: Array[String] = []
var notice_time := 0.0

func _init() -> void:
	if FileAccess.file_exists(SAVE) and profile.load(SAVE)!=OK:
		push_warning("Could not load evolution progress.")

func flush() -> void:
	if dirty:
		save()

func save() -> void:
	if transient:return
	var err:=profile.save(SAVE)
	dirty=err!=OK
	save_after=Time.get_ticks_msec()+1000
	if err!=OK:
		push_warning("Could not save evolution progress: "+error_string(err))

func reset_progress() -> Error:
	var error:=OK
	if FileAccess.file_exists(SAVE):
		error=DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
		if error!=OK:return error
	# The outgoing player flushes pending records when the scene reloads.
	dirty=false
	return OK

# Collection flags are separate from guide sightings and legacy kill records.
func unlocked(id:int) -> bool:
	return Items.RARITY[id]<Items.Tier.LEGENDARY or profile.get_value("casino_unlocks",str(id),false)

func enabled(id:int) -> bool:
	return unlocked(id) and profile.get_value("casino_enabled",str(id),true)

func toggle(id:int) -> void:
	if unlocked(id):
		profile.set_value("casino_enabled",str(id),not enabled(id))
		save()

func unlock_prize(id:int) -> void:
	if unlocked(id):return
	profile.set_value("casino_unlocks",str(id),true)
	profile.set_value("guide_items",_guide_key("items",str(id)),true)
	dirty=true

func drop_pools(player=null) -> Array:
	var pools:=[[],[],[],[],[],[]]
	for id in Items.ordered_ids():
		if enabled(id) and (not player or player.can_receive(id)):pools[Items.RARITY[id]].append(id)
	return pools

func begin_run() -> void:
	flush()
	notices.clear()

func lifetime_kills() -> int:
	return profile.get_value("meta","lifetime_kills",0)

func character_unlocked(id: int) -> bool:
	return id>=0 and id<Birds.KILL_GOALS.size() and (
		lifetime_kills()>=Birds.KILL_GOALS[id] or profile.get_value("meta","all_characters",false))

func record_kill(player) -> void:
	player.records.add("Enemies slain")
	player.records.best("Best run kills",player.records.current.get("Enemies slain",0))
	var total:=lifetime_kills()+1
	var bird:=Birds.KILL_GOALS.find(total)
	var completed:=bird>0 and not character_unlocked(bird)
	profile.set_value("meta","lifetime_kills",total)
	dirty=true
	if completed:
		if notices.is_empty():
			notice_time=3.5
		notices.append(Birds.NAMES[bird])
	# Batch swarm kills, but persist a character unlock immediately.
	if completed or Time.get_ticks_msec()>=save_after:
		flush()

# Reused inventory slots need their own discovery flags.
func _guide_key(section:String,key:String) -> String:
	if section=="items":
		if key==str(Items.AXE):return "owlet_axe"
		if key==str(Items.SNIPER):return "sunpiercer"
		if key==str(Items.RAZER):return "razer_blade"
	return key

func known(section:String,key:String) -> bool:
	return profile.get_value("guide_"+section,_guide_key(section,key),false)

func discover(section:String,key:String) -> void:
	if known(section,key):return
	profile.set_value("guide_"+section,_guide_key(section,key),true)
	save()

func unlock_all() -> void:
	for i in 9:profile.set_value("patron_seals",str(i),true)
	for id in preload("res://heirloom_catalog.gd").LIST.size():
		profile.set_value("heirlooms",str(id),true)
	profile.set_value("meta","all_characters",true)
	for id in Items.ordered_ids():
		unlock_prize(id)
		profile.set_value("casino_enabled",str(id),true)
		profile.set_value("guide_items",_guide_key("items",str(id)),true)
	for id in preload("res://event_catalog.gd").NAMES.size():profile.set_value("guide_events",str(id),true)
	for row in preload("res://field_entries.gd").FOES:profile.set_value("guide_foes",row[0],true)
	notices.append("All items, characters and guide entries")
	notice_time=3.5
	save()
