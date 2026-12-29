class_name Economy
extends RefCounted

const RESOURCE_KINDS: Array[String] = ["c", "m", "p", "l"]

var wallets: Dictionary = {}
var total_gathered := 0.0

func set_wallet(team_id: int, resources: Dictionary) -> void:
	var wallet: Dictionary = {}
	for kind in RESOURCE_KINDS:
		wallet[kind] = float(resources.get(kind, 0.0))
	wallets[team_id] = wallet

func wallet(team_id: int) -> Dictionary:
	if not wallets.has(team_id):
		wallets[team_id] = {"c": 0.0, "m": 0.0, "p": 0.0, "l": 0.0}
	return wallets[team_id]

func amount(team_id: int, kind: String) -> float:
	return float(wallet(team_id).get(kind, 0.0))

func can_afford(team_id: int, cost: Dictionary) -> bool:
	var funds: Dictionary = wallet(team_id)
	for kind in cost.keys():
		if float(funds.get(kind, 0.0)) < float(cost[kind]):
			return false
	return true

func pay(team_id: int, cost: Dictionary) -> void:
	var funds: Dictionary = wallet(team_id)
	for kind in cost.keys():
		funds[kind] = float(funds.get(kind, 0.0)) - float(cost[kind])

func add(team_id: int, kind: String, value: float, counted_team: int = 1) -> void:
	if not wallets.has(team_id):
		wallet(team_id)
	if not wallets[team_id].has(kind):
		wallets[team_id][kind] = 0.0
	wallets[team_id][kind] = float(wallets[team_id][kind]) + value
	if team_id == counted_team:
		total_gathered += value
