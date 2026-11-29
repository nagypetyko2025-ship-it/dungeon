class_name MonsterTeams
## Szörnycsapatok: egy szoba szörnyeinek egy része (sosem mind) a meglévő fajtákból összeállított csapat, a többi
## továbbra is véletlen (Room._begin_fight). Fajták: "pack" (Falka: sok egyforma közelharcos), "archers"
## (Íjászfedezet: elöl szívós közelharcosok, mögöttük távolsági lövők), "leader" (Vezérrel: egy gyógyító / harci
## kiáltó / pajzsos / idéző szörny és a kísérete). A csapat neve a harc elején felirat.

const CHANCE := 0.3
const ORGANIZED_CHANCE := 0.8
const MIN_ENEMIES := 3
## A csapat legfeljebb a szoba szörnyeinek ennyied része.
const MAX_SHARE := 0.7
const LEADER_ABILITIES: Array[String] = ["heal", "war_cry", "shield", "summon"]
const NAMES := {"pack": "Falka", "archers": "Íjászfedezet", "leader": "Vezérrel"}


## [csapatnév (üres = nincs csapat), típusok (count db)]
static func compose(depth: int, count: int) -> Array:
	var types: Array[Dictionary] = []
	var name := ""
	var chance := ORGANIZED_CHANCE if FloorPlan.kind() == "organized" else CHANCE
	# A temetőben és a Rajzásban a család szörnyei jönnek, csapat nélkül.
	var family_floor := FloorPlan.kind() in ["graveyard", "swarm"]
	if count >= MIN_ENEMIES and depth >= 2 and not family_floor and randf() < chance:
		var team := _team(depth, count)
		if not team.is_empty():
			name = String(team[0])
			types.assign(team[1])
	while types.size() < count:
		types.append(EnemyTypes.pick(depth))
	return [name, types]


static func _available(depth: int) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for type in EnemyTypes.TYPES:
		if int(type["min_depth"]) <= depth and int(type.get("max_depth", 9999)) >= depth \
				and not type.get("mimic", false) and not (type.get("abilities", []) as Array).has("explode"):
			list.append(type)
	return list


static func _team(depth: int, count: int) -> Array:
	var size := maxi(2, floori(count * MAX_SHARE))
	var available := _available(depth)
	var melee := available.filter(func(t: Dictionary) -> bool: return not t.get("ranged", false))
	var ranged := available.filter(func(t: Dictionary) -> bool: return t.get("ranged", false))
	var leaders := available.filter(func(t: Dictionary) -> bool:
		for ability: String in t.get("abilities", []):
			if LEADER_ABILITIES.has(ability):
				return true
		return false)
	var kinds: Array[String] = []
	if not melee.is_empty():
		kinds.append("pack")
	if not melee.is_empty() and not ranged.is_empty():
		kinds.append("archers")
	if not leaders.is_empty():
		kinds.append("leader")
	if kinds.is_empty():
		return []
	var kind: String = kinds.pick_random()
	var members: Array[Dictionary] = []
	match kind:
		"pack":
			var type: Dictionary = melee.pick_random()
			for i in size:
				members.append(type)
			return ["%s (%s)" % [NAMES[kind], Bestiary.display_name(String(type["name"]))], members]
		"archers":
			# Elöl a legszívósabb közelharcosok közül egy fajta, mögötte lövők.
			melee.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["health"][1] > b["health"][1])
			var front: Dictionary = melee[randi_range(0, mini(2, melee.size() - 1))]
			var front_count := maxi(1, size / 3)
			for i in front_count:
				members.append(front)
			for i in size - front_count:
				members.append(ranged.pick_random())
		"leader":
			var leader: Dictionary = leaders.pick_random()
			members.append(leader)
			var follower: Dictionary = (melee if not melee.is_empty() else available).pick_random()
			for i in size - 1:
				members.append(follower)
			return ["%s (%s)" % [NAMES[kind], Bestiary.display_name(String(leader["name"]))], members]
	return [NAMES[kind], members]
