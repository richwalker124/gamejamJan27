extends Node
## Tribe state that lives between stages (no saving to disk yet).

var tribe: Array[CavemanData] = []
var leader: CavemanData = null
var total_hides: int = 0
var stage_number: int = 0
var game_over: bool = false


func new_game() -> void:
	tribe.clear()
	leader = null
	total_hides = 0
	stage_number = 0
	game_over = false
	var size: int = randi_range(Config.tribe_size_min, Config.tribe_size_max)
	# At least 2 of each gender.
	var genders: Array[int] = [CavemanData.Gender.MALE, CavemanData.Gender.MALE, CavemanData.Gender.FEMALE, CavemanData.Gender.FEMALE]
	while genders.size() < size:
		genders.append(CavemanData.Gender.MALE if randf() < 0.5 else CavemanData.Gender.FEMALE)
	genders.shuffle()
	for g in genders:
		tribe.append(CavemanData.create_random(g))


func alive_members() -> Array[CavemanData]:
	var out: Array[CavemanData] = []
	for c in tribe:
		if c.alive:
			out.append(c)
	return out


func tribe_int() -> float:
	var t: float = 0.0
	for c in alive_members():
		t += c.intel
	return t


func weapon_score() -> float:
	var n: int = alive_members().size()
	if n == 0:
		return 0.0
	return Config.weapon_score(tribe_int() / float(n), n)


func club_chance() -> float:
	return Config.weapon_chance(weapon_score(), Config.club_chance_200, Config.club_chance_300)


func spear_chance() -> float:
	return Config.weapon_chance(weapon_score(), Config.spear_chance_200, Config.spear_chance_300)


func roll_weapon() -> String:
	## "spear", "club" or "" for a caveman heading out this stage.
	if randf() < spear_chance():
		return "spear"
	if randf() < club_chance():
		return "club"
	return ""


func kill(c: CavemanData) -> void:
	c.alive = false
	tribe.erase(c)
	if leader == c:
		leader = null


func end_of_stage() -> Dictionary:
	## Aging, deaths from old age, and births. Returns a report for the results screen.
	var report := {"aged_out": [], "born": []}
	for c in alive_members():
		if c == leader:
			c.age += randi_range(mini(Config.age_gain_min, Config.age_gain_max), maxi(Config.age_gain_min, Config.age_gain_max))
		else:
			c.age += Config.npc_age_gain()
	for c in alive_members():
		if c.age >= Config.age_death:
			report["aged_out"].append(c.caveman_name)
			kill(c)
	# Births: pair up men and women at random, one roll per pair.
	var men: Array[CavemanData] = []
	var women: Array[CavemanData] = []
	for c in alive_members():
		if c.gender == CavemanData.Gender.MALE:
			men.append(c)
		else:
			women.append(c)
	men.shuffle()
	women.shuffle()
	var pairs: int = mini(men.size(), women.size())
	var tribe_now: int = men.size() + women.size()
	var babies: Array[CavemanData] = []
	for i in pairs:
		var a: CavemanData = men[i]
		var b: CavemanData = women[i]
		if randf() < Config.birth_chance(a.procreation, b.procreation, tribe_now):
			var kid := CavemanData.create_child(a, b)
			babies.append(kid)
			report["born"].append("%s (child of %s and %s)" % [kid.caveman_name, a.caveman_name, b.caveman_name])
	for kid in babies:
		tribe.append(kid)
	report["pairs"] = pairs
	return report
