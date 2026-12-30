class_name SanLorenzoScript
extends MissionScript

const COLUMN_OFFSET := Vector2(8.0, -5.0)
const CONVENT_GAP := 2.3
const FALL_HP_RATIO := 0.45
const RESCUE_SECONDS := 30.0
const RESCUE_DISTANCE := 1.8
const CONTACT_RADIUS := 8.5

var convent := Vector2.ZERO
var enemies: Array[Unit] = []
var san_martin: Unit = null
var cabral: Unit = null
var fall_triggered := false
var _enemies_spawn_guard := true

func build() -> void:
	convent = battle.player_base + Vector2(0.0, 2.2)
	for unit in battle.registry.units:
		if unit.team != 1:
			continue
		if unit.type_key == "sanmartin":
			san_martin = unit
		elif unit.type_key == "cabral":
			cabral = unit
	enemies = spawn_group(2, ["realista", "realistab", "realistab", "realista", "realistac", "realistac"], convent + COLUMN_OFFSET, 1.8)
	for enemy in enemies:
		enemy.order_move(convent, true)
	_enemies_spawn_guard = false
	add_step(&"wait", "Esperá el desembarco realista frente al convento.", Callable(), _column_close)
	add_step(&"charge", "Cargá por sorpresa: desbandá a la columna realista.", _order_charge, Callable(), 0.0)
	add_step(&"rescue", "¡San Martín cayó! Llevá a Cabral hasta él antes de que sea tarde.", Callable(), _cabral_arrived, RESCUE_SECONDS, _rescue_failed)
	add_step(&"pursue", "Perseguí a la escuadrilla hasta el barranco.", _order_charge, Callable())
	watch(_any_enemy_reached_convent, _on_convent_taken)
	watch(func() -> bool: return alive_units(1).is_empty(), _on_players_wiped)
	watch(_should_trigger_fall, _trigger_fall)
	watch(func() -> bool: return san_martin != null and (not is_instance_valid(san_martin) or not san_martin.alive), _on_san_martin_dead)
	watch(func() -> bool: return _enemies_alive() == 0 and not _enemies_spawn_guard, _victory)

func _enemies_alive() -> int:
	if _enemies_spawn_guard:
		return 0
	var total := 0
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.alive:
			total += 1
	return total

func _column_close() -> bool:
	if _enemies_alive() == 0:
		return true
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.alive and enemy.spot.distance_to(convent) <= CONTACT_RADIUS:
			return true
	return false

func _any_enemy_reached_convent() -> bool:
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.alive and enemy.spot.distance_to(convent) <= CONVENT_GAP:
			return true
	return false

func _on_convent_taken() -> void:
	lose("Los realistas tomaron el convento de San Carlos.")

func _on_players_wiped() -> void:
	lose("Los granaderos cayeron en San Lorenzo.")

func _on_san_martin_dead() -> void:
	lose("San Martín murió en San Lorenzo.")

func _should_trigger_fall() -> bool:
	if fall_triggered or current_step() == null:
		return false
	if current_step().id == &"pursue":
		return false
	return san_martin != null and is_instance_valid(san_martin) and san_martin.alive and san_martin.hp <= san_martin.max_hp * FALL_HP_RATIO

func _trigger_fall() -> void:
	fall_triggered = true
	say("Cabral", "¡Mi general, está herido! ¡Cubran al general!")
	go_to(&"rescue")

func _rescue_failed() -> void:
	lose("San Martín murió en San Lorenzo.")

func _cabral_arrived() -> bool:
	if step_time < 0.3:
		return false
	if cabral == null or not is_instance_valid(cabral) or not cabral.alive:
		return false
	if san_martin == null or not is_instance_valid(san_martin) or not san_martin.alive:
		return false
	if cabral.spot.distance_to(san_martin.spot) > RESCUE_DISTANCE:
		return false
	san_martin.hp = san_martin.max_hp
	san_martin.queue_redraw()
	say("San Martín", "¡Sigan adelante, granaderos! ¡La victoria es nuestra!")
	return true

func _order_charge() -> void:
	var targets: Array[Unit] = []
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.alive:
			targets.append(enemy)
	for unit in alive_units(1):
		if unit.is_worker:
			continue
		var nearest: Unit = null
		var best := 1e9
		for enemy in targets:
			var distance := unit.spot.distance_to(enemy.spot)
			if distance < best:
				best = distance
				nearest = enemy
		if nearest != null:
			unit.order_attack(nearest)

func _victory() -> void:
	win("La escuadrilla realista se repliega: San Lorenzo es de los granaderos.")
