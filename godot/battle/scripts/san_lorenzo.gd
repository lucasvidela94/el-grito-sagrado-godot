class_name SanLorenzoScript
extends MissionScript

const COLUMN: Array[String] = ["realista", "realistab", "realistab", "realista", "realistac", "realistac"]
const COLUMN_OFFSET := Vector2(16.0, -10.0)
const CONVENT_GAP := 2.3
const CONTACT_RADIUS := 8.5
const FALL_AFTER := 2.5
const RESCUE_SECONDS := 30.0
const RESCUE_DISTANCE := 1.8
const CONVENT_HOLD_SECONDS := 3.0
const CONVENT_OFFSET := Vector2(0.0, 2.2)

var convent := Vector2.ZERO
var enemies: Array[Unit] = []
var san_martin: Unit = null
var cabral: Unit = null
var fall_triggered := false
var rescue_pending := false
var convent_pressure := 0.0

func build() -> void:
	victory_text = "La escuadrilla realista se repliega: San Lorenzo es de los granaderos."
	convent = battle.player_base + CONVENT_OFFSET
	battle.add_beacon(convent + Vector2(0.0, 0.6), Style.GOLD)
	for unit in battle.registry.units:
		if unit.team != 1:
			continue
		if unit.type_key == "sanmartin":
			san_martin = unit
		elif unit.type_key == "cabral":
			cabral = unit
	enemies = spawn_group(2, COLUMN, convent + COLUMN_OFFSET, 1.8)
	for enemy in enemies:
		enemy.order_move(convent, true)
	add_step(&"wait", "Esperá el desembarco realista frente al convento.", Callable(), _wait_done)
	add_step(&"charge", "Cargá por sorpresa: ordená atacar a la columna realista.", _say_charge, _charge_done)
	add_step(&"fight", "Desbandá a la columna realista.", Callable(), _all_enemies_down)
	add_step(&"rescue", "¡San Martín cayó! Llevá a Cabral hasta él antes de que sea tarde.", Callable(), _cabral_arrived, RESCUE_SECONDS, _rescue_failed, _on_rescued)
	add_step(&"pursue", "Perseguí a la escuadrilla hasta el barranco.", _order_charge, _all_enemies_down)
	watch(func() -> bool: return current_step() != null and current_step().id == &"fight" and step_time >= FALL_AFTER and not fall_triggered, _trigger_fall)
	watch(func() -> bool: return rescue_pending and cabral != null and (not is_instance_valid(cabral) or not cabral.alive), _on_cabral_dead)
	watch(players_wiped, _on_players_wiped)
	watch(func() -> bool: return san_martin != null and (not is_instance_valid(san_martin) or not san_martin.alive), _on_san_martin_dead)

func tick(delta: float) -> void:
	super.tick(delta)
	if finished or not started:
		return
	var step := current_step()
	if step != null and (step.id == &"wait" or step.id == &"charge"):
		_hold_fire()
	if _enemy_holds_convent():
		convent_pressure += delta
		if convent_pressure >= CONVENT_HOLD_SECONDS:
			lose("Los realistas tomaron el convento de San Carlos.")
	else:
		convent_pressure = 0.0

func enemy_roster() -> Array[String]:
	return COLUMN.duplicate()

func _say_charge() -> void:
	say("San Martín", "¡Granaderos, a degüello! ¡Por la patria!")

func _enemies_alive() -> int:
	var total := 0
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.alive:
			total += 1
	return total

func _all_enemies_down() -> bool:
	return _enemies_alive() == 0

func _column_close() -> bool:
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.alive and enemy.spot.distance_to(convent) <= CONTACT_RADIUS:
			return true
	return false

func _wait_done() -> bool:
	return _column_close() or _player_engaged() or _all_enemies_down()

func _charge_done() -> bool:
	return _player_engaged() or _all_enemies_down()

func _hold_fire() -> void:
	for unit in alive_units(1):
		unit.think_timer = maxf(unit.think_timer, 1.0)

func _player_engaged() -> bool:
	for unit in alive_units(1):
		if unit.order == Unit.Order.ATTACK and not unit.order_auto:
			return true
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.alive and enemy.hp < enemy.max_hp:
			return true
	return false

func _enemy_holds_convent() -> bool:
	var enemy_near := false
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.alive and enemy.spot.distance_to(convent) <= CONVENT_GAP:
			enemy_near = true
			break
	if not enemy_near:
		return false
	for unit in alive_units(1):
		if unit.spot.distance_to(convent) <= CONVENT_GAP + 1.2:
			return false
	return true

func _trigger_fall() -> void:
	fall_triggered = true
	rescue_pending = true
	if san_martin != null and is_instance_valid(san_martin):
		san_martin.stunned = true
	say("Cabral", "¡Mi general, está herido! ¡Cubran al general!")
	go_to(&"rescue")

func _rescue_failed() -> void:
	lose("San Martín murió en San Lorenzo.")

func _on_cabral_dead() -> void:
	lose("Cabral cayó antes de llegar a San Martín.")

func _cabral_arrived() -> bool:
	if cabral == null or not is_instance_valid(cabral) or not cabral.alive:
		return false
	if san_martin == null or not is_instance_valid(san_martin) or not san_martin.alive:
		return false
	return cabral.spot.distance_to(san_martin.spot) <= RESCUE_DISTANCE

func _on_rescued() -> void:
	rescue_pending = false
	if san_martin != null and is_instance_valid(san_martin):
		san_martin.stunned = false
		san_martin.hp = san_martin.max_hp
		san_martin.queue_redraw()
	say("San Martín", "¡Sigan adelante, granaderos! ¡La victoria es nuestra!")
	say("Cabral", "Muero contento, hemos batido al enemigo.")
	if is_alive(cabral):
		cabral.take_damage(cabral.max_hp + 1000.0)

func _on_san_martin_dead() -> void:
	lose("San Martín murió en San Lorenzo.")

func _on_players_wiped() -> void:
	lose("Los granaderos cayeron en San Lorenzo.")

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
