class_name CavemanData
extends RefCounted
## One member of the tribe. Lives on between stages until it dies.

enum Gender { MALE, FEMALE }

var caveman_name: String = "Grug"
var gender: int = Gender.MALE
var color: Color = Color(0.6, 0.42, 0.3)

var intel: float = 100.0
var lung: float = 100.0
var strength: float = 10.0
var speed: float = 100.0
var procreation: float = 100.0
var hp_max: float = 100.0
var sleep_max: float = 200.0
var age: int = 20

var alive: bool = true
var hides_brought: int = 0

const NAME_START: Array = ["Gr", "Ug", "Th", "Kr", "Bl", "Dr", "Og", "Zu", "M", "R", "Gn", "Br", "Kl", "Sn", "Tr", "B", "Rr", "Hm", "Ak", "Um"]
const NAME_MID: Array = ["u", "o", "a", "ug", "og", "ar", "oo", "ul", "ak", "u", "o"]
const NAME_END_M: Array = ["g", "k", "ok", "uk", "rr", "nk", "mm", "b", "d", "th", "gg", "rk"]
const NAME_END_F: Array = ["a", "ga", "la", "ka", "mma", "na", "ra", "lu", "ba", "sha", "g", "k"]


static func spread(base: float, s: float = -1.0) -> float:
	## Bell curve around base, never more than the spread either way (20% for the starting tribe,
	## 10% for newborns). Extremes are rare.
	if s < 0.0:
		s = Config.stat_spread
	var r: float = clampf(randfn(0.0, s / 2.5), -s, s)
	return base * (1.0 + r)


static func random_name(g: int) -> String:
	var n: String = str(NAME_START[randi() % NAME_START.size()]) + str(NAME_MID[randi() % NAME_MID.size()])
	if g == Gender.FEMALE:
		n += str(NAME_END_F[randi() % NAME_END_F.size()])
	else:
		n += str(NAME_END_M[randi() % NAME_END_M.size()])
	return n.capitalize()


static func random_color() -> Color:
	var h: float = randf_range(0.03, 0.11)
	var s: float = randf_range(0.35, 0.7)
	var v: float = randf_range(0.4, 0.85)
	return Color.from_hsv(h, s, v)


static func create_random(g: int) -> CavemanData:
	var c := CavemanData.new()
	c.gender = g
	c.caveman_name = random_name(g)
	c.color = random_color()
	c.intel = spread(Config.base_int)
	c.lung = spread(Config.base_lung)
	c.strength = spread(Config.base_str)
	c.speed = spread(Config.base_speed)
	c.procreation = spread(Config.base_procreation)
	c.hp_max = spread(Config.base_hp)
	c.sleep_max = spread(Config.sleep_base)
	c.age = randi_range(Config.age_min_start, Config.age_max_start)
	return c


static func create_child(a: CavemanData, b: CavemanData) -> CavemanData:
	## Average the two parents, then apply the newborn spread (10% either way).
	var c := CavemanData.new()
	c.gender = Gender.MALE if randf() < 0.5 else Gender.FEMALE
	c.caveman_name = random_name(c.gender)
	c.color = a.color.lerp(b.color, 0.5).lerp(random_color(), 0.25)
	c.intel = spread((a.intel + b.intel) * 0.5, Config.child_stat_spread)
	c.lung = spread((a.lung + b.lung) * 0.5, Config.child_stat_spread)
	c.strength = spread((a.strength + b.strength) * 0.5, Config.child_stat_spread)
	c.speed = spread((a.speed + b.speed) * 0.5, Config.child_stat_spread)
	c.procreation = spread((a.procreation + b.procreation) * 0.5, Config.child_stat_spread)
	c.hp_max = spread((a.hp_max + b.hp_max) * 0.5, Config.child_stat_spread)
	c.sleep_max = spread((a.sleep_max + b.sleep_max) * 0.5, Config.child_stat_spread)
	c.age = randi_range(mini(Config.newborn_age_min, Config.newborn_age_max), maxi(Config.newborn_age_min, Config.newborn_age_max))
	return c


func gender_text() -> String:
	return "Male" if gender == Gender.MALE else "Female"


func air_seconds() -> float:
	return lung * Config.air_per_lung


func follower_count() -> int:
	## Leadership: one follower per 20 Int over 100, max 5.
	var n: int = int(floor(maxf(intel - 100.0, 0.0) / Config.follower_int_step))
	return clampi(n, 0, Config.max_followers)


func stat_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append("%s (%s), age %d" % [caveman_name, gender_text(), age])
	lines.append("HP: %d" % roundi(hp_max))
	lines.append("Int: %.0f  (followers: %d)" % [intel, follower_count()])
	lines.append("Str: %.1f" % strength)
	lines.append("Speed/Jump: %.0f" % speed)
	lines.append("Lung: %.0f  (%.1f s air)" % [lung, air_seconds()])
	lines.append("Procreation: %.0f" % procreation)
	lines.append("Sleep: %.0f" % sleep_max)
	return lines
