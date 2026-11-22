class_name Elite
## Elit szörnyek: a rendes szörny ritkán (Room._add_enemy, CHANCE a FROM. emelettől) elit lesz: erősebb, nagyobb,
## színes aura és felirat a feje fölött, és 1-3 tulajdonságot kap. A tulajdonságok nagy része a meglévő
## szörnyképesség (EnemyAbilities), a "swift", "brute" és "vampire" saját (Enemy._ready / on_hit_player).
## Több XP-t, aranyat és nagyobb eséllyel tárgyat dob (Enemy._on_died).

const FROM := 3
const CHANCE := 0.05
const HEALTH := 2.5
const DAMAGE := 1.25
const XP := 3.0
const SIZE := 1.2
## Elit tárgydobási esély (a rendesé 1%).
const ITEM_CHANCE := 0.3
const GOLD_BASE := 8
const GOLD_PER_DEPTH := 2
const SWIFT_SPEED := 1.35
const BRUTE_DAMAGE := 1.5
## A vámpír a sebzése ennyiszeresét gyógyítja vissza.
const VAMPIRE_HEAL := 2.0

## id -> [név, szín]
const AFFIXES := {
	"swift": ["Gyors", Color(0.45, 0.9, 1.0)],
	"brute": ["Erős", Color(1.0, 0.4, 0.3)],
	"vampire": ["Vámpír", Color(0.85, 0.1, 0.25)],
	"berserk": ["Dühöngő", Color(1.0, 0.55, 0.15)],
	"shield": ["Pajzsos", Color(0.5, 0.75, 1.0)],
	"regenerate": ["Gyógyuló", Color(0.4, 1.0, 0.45)],
	"teleport": ["Villanó", Color(0.8, 0.45, 1.0)],
	"frost": ["Fagyasztó", Color(0.7, 0.95, 1.0)],
	"poison": ["Mérgező", Color(0.55, 0.95, 0.2)],
	"death_burst": ["Robbanó", Color(1.0, 0.8, 0.2)],
}
## Ezek a meglévő képességek (EnemyAbilities); a többi saját.
const ABILITY_AFFIXES: Array[String] = ["berserk", "shield", "regenerate", "teleport", "frost", "poison", "death_burst"]


## Hány tulajdonsága legyen egy elitnek ezen az emeleten.
static func affix_count(depth: int) -> int:
	return 3 if depth >= 60 else 2 if depth >= 20 else 1


## Véletlen tulajdonságok (a típus meglévő képességei nélkül).
static func roll(type: Dictionary, depth: int) -> Array[String]:
	var owned: Array = type.get("abilities", [])
	var pool: Array[String] = []
	for id: String in AFFIXES:
		if not owned.has(id):
			pool.append(id)
	pool.shuffle()
	var result: Array[String] = []
	for i in mini(affix_count(depth), pool.size()):
		result.append(pool[i])
	return result


static func chance(depth: int) -> float:
	if depth < FROM:
		return 0.0
	var plan_mult := 4.0 if FloorPlan.kind() == "elite" else 1.0
	return CHANCE * plan_mult


## A statok az elit szerint (az Enemy._ready hívja, a dobás után).
static func boost(stats: Dictionary, affixes: Array[String]) -> void:
	stats["health"] = roundi(float(stats["health"]) * HEALTH)
	stats["damage"] = roundi(float(stats["damage"]) * DAMAGE * (BRUTE_DAMAGE if affixes.has("brute") else 1.0))
	stats["xp"] = roundi(float(stats["xp"]) * XP)
	if affixes.has("swift"):
		stats["speed"] = float(stats["speed"]) * SWIFT_SPEED


static func abilities(affixes: Array[String]) -> Array[String]:
	return affixes.filter(func(id: String) -> bool: return ABILITY_AFFIXES.has(id))


static func title(affixes: Array[String]) -> String:
	var names: Array[String] = []
	for id in affixes:
		names.append(String(AFFIXES[id][0]))
	return "Elit · " + ", ".join(names)


static func color(affixes: Array[String]) -> Color:
	return AFFIXES[affixes[0]][1] if not affixes.is_empty() else Color.WHITE


## Látvány: felirat a feje fölött, színes aura (szikrák) és enyhe színezés.
static func decorate(enemy: Node2D, visual: Node2D, sprite: CanvasItem, height: float, affixes: Array[String]) -> void:
	var tint := color(affixes)
	sprite.self_modulate = sprite.self_modulate.lerp(tint, 0.3)
	var label := UiStyle.label(title(affixes), 12, tint.lightened(0.3), true)
	label.size = Vector2(200, 16)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-100, -height - 22)
	label.z_index = 5
	enemy.add_child(label)
	var aura := CPUParticles2D.new()
	aura.amount = 12
	aura.lifetime = 1.0
	aura.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	aura.emission_sphere_radius = 14.0
	aura.direction = Vector2.UP
	aura.spread = 30.0
	aura.gravity = Vector2(0, -30)
	aura.initial_velocity_min = 8.0
	aura.initial_velocity_max = 20.0
	aura.scale_amount_min = 1.5
	aura.scale_amount_max = 2.5
	aura.color = tint
	aura.position = Vector2(0, -height * 0.4)
	aura.show_behind_parent = true
	visual.add_child(aura)
