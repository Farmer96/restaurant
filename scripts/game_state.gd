extends Node

const MENU_LIMIT: int = 3
const SAVE_PATH: String = "user://midnight_kitchen_save.json"
const CUSTOMER_NAMES := [
	"阿夜",
	"秋露",
	"风见",
	"铃音",
	"琥珀",
	"小满"
]

var day: int = 1
var money: int = 120
var reputation: int = 0
var waiter_hired: bool = false
var waiter_level: int = 0
var inventory: Dictionary = {}
var ingredient_defs: Dictionary = {}
var recipes: Array[Dictionary] = []
var customer_profiles: Array[Dictionary] = []
var regular_defs: Dictionary = {}
var event_guest_defs: Array[Dictionary] = []
var unlocked_recipe_ids: Array[String] = []
var active_menu_ids: Array[String] = []
var completed_event_ids: Array[String] = []
var shop_stock: Dictionary = {}
var regular_relations: Dictionary = {}
var last_day_summary: Dictionary = {}
var event_guest_spawned_today: bool = false


func _ready() -> void:
	randomize()
	_setup_ingredients()
	_setup_recipes()
	_setup_customer_profiles()
	_setup_regulars()
	_setup_event_guests()
	if not load_game():
		reset_progress()


func reset_progress() -> void:
	day = 1
	money = 120
	reputation = 0
	waiter_hired = false
	waiter_level = 0
	inventory = {
		"fish": 3,
		"mushroom": 4,
		"herb": 3,
		"rice": 4,
		"egg": 3,
		"spice": 3
	}
	unlocked_recipe_ids.clear()
	active_menu_ids.clear()
	completed_event_ids.clear()
	last_day_summary = {}
	event_guest_spawned_today = false
	_reset_regular_relations()
	refresh_recipe_unlocks()
	active_menu_ids = ["grilled_fish", "mushroom_soup"]
	refresh_shop_stock()
	save_game()


func _reset_regular_relations() -> void:
	regular_relations = {}
	for regular_name in regular_defs.keys():
		regular_relations[regular_name] = 0


func _setup_ingredients() -> void:
	ingredient_defs = {
		"fish": {"name": "河鱼", "buy_price": 8},
		"mushroom": {"name": "菌菇", "buy_price": 4},
		"herb": {"name": "香草", "buy_price": 5},
		"rice": {"name": "米饭", "buy_price": 3},
		"egg": {"name": "鸡蛋", "buy_price": 4},
		"spice": {"name": "香辛料", "buy_price": 4}
	}


func _setup_customer_profiles() -> void:
	customer_profiles = [
		{
			"id": "worker",
			"title": "赶时间的打工人",
			"liked_tags": ["饱腹", "香"],
			"disliked_tags": ["软"],
			"patience_min": 2,
			"patience_max": 4
		},
		{
			"id": "foodie",
			"title": "挑嘴食客",
			"liked_tags": ["鲜", "暖"],
			"disliked_tags": ["普通"],
			"patience_min": 3,
			"patience_max": 5
		},
		{
			"id": "sweet_tooth",
			"title": "甜品爱好者",
			"liked_tags": ["甜", "软"],
			"disliked_tags": ["辣"],
			"patience_min": 3,
			"patience_max": 5
		},
		{
			"id": "adventurer",
			"title": "重口冒险家",
			"liked_tags": ["辣", "香"],
			"disliked_tags": ["软"],
			"patience_min": 2,
			"patience_max": 4
		}
	]


func _setup_regulars() -> void:
	regular_defs = {
		"阿夜": {
			"title": "夜归常客",
			"liked_tags": ["甜", "暖"],
			"disliked_tags": ["辣"],
			"patience_min": 3,
			"patience_max": 5
		},
		"铃音": {
			"title": "街口巡夜人",
			"liked_tags": ["饱腹", "香"],
			"disliked_tags": ["软"],
			"patience_min": 3,
			"patience_max": 5
		},
		"琥珀": {
			"title": "美食评论客",
			"liked_tags": ["鲜", "高级"],
			"disliked_tags": ["普通"],
			"patience_min": 4,
			"patience_max": 5
		}
	}


func _setup_event_guests() -> void:
	event_guest_defs = [
		{
			"id": "aye_sweet_memory",
			"name": "阿夜",
			"archetype": "回忆中的夜宵委托",
			"relation_key": "阿夜",
			"required_relation": 2,
			"day_required": 2,
			"order_id": "sweet_dumpling",
			"description": "她想吃一份甜团子，聊聊以前的深夜故事。",
			"reward_money": 10,
			"reward_reputation": 2,
			"liked_tags": ["甜", "软"],
			"disliked_tags": ["辣"]
		},
		{
			"id": "amber_hotpot_review",
			"name": "琥珀",
			"archetype": "限定点评委托",
			"relation_key": "琥珀",
			"required_relation": 3,
			"day_required": 3,
			"order_id": "herbal_hotpot",
			"description": "她专程来试你的招牌锅物，可能带来大曝光。",
			"reward_money": 16,
			"reward_reputation": 3,
			"liked_tags": ["暖", "鲜", "高级"],
			"disliked_tags": ["普通"]
		}
	]


func _setup_recipes() -> void:
	recipes = [
		{
			"id": "grilled_fish",
			"name": "烤鱼",
			"ingredients": {"fish": 1, "spice": 1},
			"price": 24,
			"tags": ["鲜", "香"],
			"unlock_day": 1,
			"unlock_reputation": 0
		},
		{
			"id": "mushroom_soup",
			"name": "菌菇汤",
			"ingredients": {"mushroom": 2, "herb": 1},
			"price": 18,
			"tags": ["暖", "鲜"],
			"unlock_day": 1,
			"unlock_reputation": 0
		},
		{
			"id": "egg_rice",
			"name": "蛋炒饭",
			"ingredients": {"rice": 1, "egg": 1, "spice": 1},
			"price": 20,
			"tags": ["饱腹", "香"],
			"unlock_day": 1,
			"unlock_reputation": 2
		},
		{
			"id": "sweet_dumpling",
			"name": "甜团子",
			"ingredients": {"rice": 1, "herb": 1},
			"price": 16,
			"tags": ["甜", "软"],
			"unlock_day": 2,
			"unlock_reputation": 0
		},
		{
			"id": "spicy_skewer",
			"name": "香辣串烧",
			"ingredients": {"fish": 1, "spice": 2},
			"price": 28,
			"tags": ["辣", "香"],
			"unlock_day": 2,
			"unlock_reputation": 4
		},
		{
			"id": "herbal_hotpot",
			"name": "药膳小锅",
			"ingredients": {"mushroom": 2, "herb": 2, "fish": 1},
			"price": 34,
			"tags": ["暖", "鲜", "高级"],
			"unlock_day": 3,
			"unlock_reputation": 7
		}
	]


func refresh_shop_stock() -> void:
	shop_stock = {}
	for ingredient_id in ingredient_defs.keys():
		shop_stock[ingredient_id] = 2 + day + randi_range(0, 2)


func save_game() -> void:
	var save_data: Dictionary = {
		"day": day,
		"money": money,
		"reputation": reputation,
		"waiter_hired": waiter_hired,
		"waiter_level": waiter_level,
		"inventory": inventory,
		"unlocked_recipe_ids": unlocked_recipe_ids,
		"active_menu_ids": active_menu_ids,
		"shop_stock": shop_stock,
		"regular_relations": regular_relations,
		"completed_event_ids": completed_event_ids,
		"last_day_summary": last_day_summary
	}
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(save_data))
	file.flush()


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false

	var data: Dictionary = parsed
	day = int(data.get("day", 1))
	money = int(data.get("money", 120))
	reputation = int(data.get("reputation", 0))
	waiter_hired = bool(data.get("waiter_hired", true))
	waiter_level = int(data.get("waiter_level", 1 if waiter_hired else 0))
	inventory = Dictionary(data.get("inventory", {})).duplicate(true)
	shop_stock = Dictionary(data.get("shop_stock", {})).duplicate(true)
	regular_relations = Dictionary(data.get("regular_relations", {})).duplicate(true)
	last_day_summary = Dictionary(data.get("last_day_summary", {})).duplicate(true)
	completed_event_ids = _to_string_array(data.get("completed_event_ids", []))
	unlocked_recipe_ids = _to_string_array(data.get("unlocked_recipe_ids", []))
	active_menu_ids = _to_string_array(data.get("active_menu_ids", []))
	event_guest_spawned_today = false

	if inventory.is_empty():
		inventory = {
			"fish": 3,
			"mushroom": 4,
			"herb": 3,
			"rice": 4,
			"egg": 3,
			"spice": 3
		}
	if regular_relations.is_empty():
		_reset_regular_relations()
	if shop_stock.is_empty():
		refresh_shop_stock()
	if unlocked_recipe_ids.is_empty():
		refresh_recipe_unlocks()
	if active_menu_ids.is_empty():
		active_menu_ids = ["grilled_fish", "mushroom_soup"]
	if waiter_level <= 0:
		waiter_hired = false
		waiter_level = 0

	_filter_menu_against_unlocks()
	return true


func clear_save() -> void:
	reset_progress()


func start_new_game() -> void:
	reset_progress()


func get_waiter_hire_cost() -> int:
	return 60


func get_waiter_upgrade_cost() -> int:
	if not waiter_hired:
		return get_waiter_hire_cost()
	return 40 + waiter_level * 35


func get_waiter_delivery_time() -> float:
	if not waiter_hired:
		return 999.0
	return max(0.8, 3.2 - float(waiter_level - 1) * 0.8)


func get_waiter_mistake_rate() -> float:
	if not waiter_hired:
		return 1.0
	return max(0.02, 0.18 - float(waiter_level - 1) * 0.06)


func get_waiter_status_text() -> String:
	if not waiter_hired:
		return "未雇佣"
	return "Lv.%d  送菜 %.1fs  失误率 %.0f%%" % [
		waiter_level,
		get_waiter_delivery_time(),
		get_waiter_mistake_rate() * 100.0
	]


func hire_or_upgrade_waiter() -> Dictionary:
	var cost: int = get_waiter_upgrade_cost()
	if money < cost:
		return {"ok": false, "message": "金币不足，无法安排服务员。"}

	money -= cost
	if not waiter_hired:
		waiter_hired = true
		waiter_level = 1
		save_game()
		return {"ok": true, "message": "已雇佣服务员，今后会自动传菜。"}

	waiter_level += 1
	save_game()
	return {"ok": true, "message": "服务员升级到 Lv.%d，送菜更快也更稳了。" % waiter_level}


func _filter_menu_against_unlocks() -> void:
	var filtered: Array[String] = []
	for recipe_id in active_menu_ids:
		if unlocked_recipe_ids.has(recipe_id):
			filtered.append(recipe_id)
	if filtered.is_empty():
		for recipe in get_unlocked_recipes():
			if filtered.size() >= MENU_LIMIT:
				break
			filtered.append(String(recipe["id"]))
	active_menu_ids = filtered


func _to_string_array(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for item in value:
		result.append(String(item))
	return result


func get_recipe_by_id(recipe_id: String) -> Dictionary:
	for recipe in recipes:
		if recipe["id"] == recipe_id:
			return recipe
	return {}


func get_regular_relation(regular_name: String) -> int:
	return int(regular_relations.get(regular_name, 0))


func get_random_customer_name() -> String:
	return CUSTOMER_NAMES[randi() % CUSTOMER_NAMES.size()]


func get_ingredient_name(ingredient_id: String) -> String:
	var ingredient: Dictionary = ingredient_defs.get(ingredient_id, {})
	if ingredient.is_empty():
		return ingredient_id
	return String(ingredient["name"])


func get_ingredient_price(ingredient_id: String) -> int:
	var ingredient: Dictionary = ingredient_defs.get(ingredient_id, {})
	if ingredient.is_empty():
		return 0
	return int(ingredient["buy_price"])


func get_unlocked_recipes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for recipe_id in unlocked_recipe_ids:
		var recipe: Dictionary = get_recipe_by_id(recipe_id)
		if not recipe.is_empty():
			result.append(recipe)
	return result


func get_active_menu_recipes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for recipe_id in active_menu_ids:
		var recipe: Dictionary = get_recipe_by_id(recipe_id)
		if not recipe.is_empty():
			result.append(recipe)
	return result


func get_pending_event_descriptions() -> Array[String]:
	var descriptions: Array[String] = []
	for event_guest in event_guest_defs:
		var event_id: String = String(event_guest["id"])
		if completed_event_ids.has(event_id):
			continue
		var relation_key: String = String(event_guest["relation_key"])
		var relation_required: int = int(event_guest["required_relation"])
		var day_required: int = int(event_guest["day_required"])
		descriptions.append("%s：第 %d 天 / %s 好感 %d" % [
			String(event_guest["archetype"]),
			day_required,
			relation_key,
			relation_required
		])
	return descriptions


func refresh_recipe_unlocks() -> Array[String]:
	var unlocked_names: Array[String] = []
	for recipe in recipes:
		var recipe_id: String = String(recipe["id"])
		if unlocked_recipe_ids.has(recipe_id):
			continue
		if day >= int(recipe["unlock_day"]) and reputation >= int(recipe["unlock_reputation"]):
			unlocked_recipe_ids.append(recipe_id)
			unlocked_names.append(String(recipe["name"]))
	_filter_menu_against_unlocks()
	if not unlocked_names.is_empty():
		save_game()
	return unlocked_names


func toggle_menu_recipe(recipe_id: String) -> Dictionary:
	var recipe: Dictionary = get_recipe_by_id(recipe_id)
	if recipe.is_empty():
		return {"ok": false, "message": "菜谱不存在。"}
	if not unlocked_recipe_ids.has(recipe_id):
		return {"ok": false, "message": "这道菜还没有解锁。"}

	if active_menu_ids.has(recipe_id):
		if active_menu_ids.size() <= 1:
			return {"ok": false, "message": "菜单里至少要保留 1 道菜。"}
		active_menu_ids.erase(recipe_id)
		save_game()
		return {"ok": true, "message": "%s 已下架。" % recipe["name"]}

	if active_menu_ids.size() >= MENU_LIMIT:
		return {"ok": false, "message": "当前菜单最多上架 %d 道菜。" % MENU_LIMIT}

	active_menu_ids.append(recipe_id)
	save_game()
	return {"ok": true, "message": "%s 已上架。" % recipe["name"]}


func buy_ingredient(ingredient_id: String) -> Dictionary:
	if not ingredient_defs.has(ingredient_id):
		return {"ok": false, "message": "没有这个食材。"}
	if int(shop_stock.get(ingredient_id, 0)) <= 0:
		return {"ok": false, "message": "今天这份食材已经卖完。"}

	var price: int = get_ingredient_price(ingredient_id)
	if money < price:
		return {"ok": false, "message": "金币不足。"}

	money -= price
	inventory[ingredient_id] = int(inventory.get(ingredient_id, 0)) + 1
	shop_stock[ingredient_id] = int(shop_stock.get(ingredient_id, 0)) - 1
	save_game()
	return {"ok": true, "message": "购入 %s，花费 %d 金币。" % [get_ingredient_name(ingredient_id), price]}


func _choose_event_guest() -> Dictionary:
	if event_guest_spawned_today:
		return {}

	for event_guest in event_guest_defs:
		var event_id: String = String(event_guest["id"])
		var relation_key: String = String(event_guest["relation_key"])
		if completed_event_ids.has(event_id):
			continue
		if day < int(event_guest["day_required"]):
			continue
		if get_regular_relation(relation_key) < int(event_guest["required_relation"]):
			continue
		event_guest_spawned_today = true
		return event_guest

	return {}


func _create_regular_customer() -> Dictionary:
	var regular_names: Array = regular_defs.keys()
	if regular_names.is_empty():
		return {}

	var regular_name: String = String(regular_names[randi() % regular_names.size()])
	var regular_def: Dictionary = regular_defs.get(regular_name, {})
	var recipe_candidates: Array[Dictionary] = get_active_menu_recipes()
	var chosen_recipe: Dictionary = _choose_recipe_for_preferences(
		recipe_candidates,
		Array(regular_def.get("liked_tags", [])),
		Array(regular_def.get("disliked_tags", []))
	)
	var max_wait_time: float = 60.0 + float(randi_range(int(regular_def["patience_min"]), int(regular_def["patience_max"])) - 3) * 4.0
	var eat_time: float = 14.0

	return {
		"name": regular_name,
		"archetype": regular_def["title"],
		"liked_tags": Array(regular_def.get("liked_tags", [])).duplicate(),
		"disliked_tags": Array(regular_def.get("disliked_tags", [])).duplicate(),
		"order_id": chosen_recipe["id"],
		"order_name": chosen_recipe["name"],
		"wait_time_left": max_wait_time,
		"max_wait_time": max_wait_time,
		"eat_time_left": eat_time,
		"max_eat_time": eat_time,
		"served": false,
		"finished": false,
		"left": false,
		"is_regular": true,
		"regular_key": regular_name,
		"is_event": false,
		"event_id": ""
	}


func _choose_recipe_for_preferences(available_recipes: Array[Dictionary], liked_tags: Array, disliked_tags: Array) -> Dictionary:
	var best_score: int = -99999
	var candidates: Array[Dictionary] = []

	for recipe in available_recipes:
		var score: int = 0
		var recipe_tags: Array = recipe.get("tags", [])
		for tag in recipe_tags:
			if liked_tags.has(tag):
				score += 2
			if disliked_tags.has(tag):
				score -= 2

		if score > best_score:
			best_score = score
			candidates.clear()
			candidates.append(recipe)
		elif score == best_score:
			candidates.append(recipe)

	return candidates[randi() % candidates.size()]


func create_customer_order() -> Dictionary:
	var available_recipes: Array[Dictionary] = get_active_menu_recipes()
	if available_recipes.is_empty():
		available_recipes = get_unlocked_recipes()

	var event_guest: Dictionary = _choose_event_guest()
	if not event_guest.is_empty():
		var event_recipe: Dictionary = get_recipe_by_id(String(event_guest["order_id"]))
		var max_wait_event: float = 68.0
		var eat_time_event: float = 18.0
		return {
			"name": String(event_guest["name"]),
			"archetype": String(event_guest["archetype"]),
			"liked_tags": Array(event_guest.get("liked_tags", [])).duplicate(),
			"disliked_tags": Array(event_guest.get("disliked_tags", [])).duplicate(),
			"order_id": String(event_recipe["id"]),
			"order_name": String(event_recipe["name"]),
			"wait_time_left": max_wait_event,
			"max_wait_time": max_wait_event,
			"eat_time_left": eat_time_event,
			"max_eat_time": eat_time_event,
			"served": false,
			"finished": false,
			"left": false,
			"is_regular": true,
			"regular_key": String(event_guest["relation_key"]),
			"is_event": true,
			"event_id": String(event_guest["id"]),
			"event_description": String(event_guest["description"])
		}

	if randf() < 0.45:
		var regular_customer: Dictionary = _create_regular_customer()
		if not regular_customer.is_empty():
			return regular_customer

	var profile: Dictionary = customer_profiles[randi() % customer_profiles.size()]
	var liked_tags: Array = Array(profile.get("liked_tags", []))
	var disliked_tags: Array = Array(profile.get("disliked_tags", []))
	var chosen_recipe: Dictionary = _choose_recipe_for_preferences(available_recipes, liked_tags, disliked_tags)
	var patience_min: int = int(profile["patience_min"])
	var patience_max: int = int(profile["patience_max"])
	var max_wait_time: float = 60.0 + float(randi_range(patience_min, patience_max) - 3) * 4.0
	var eat_time: float = 12.0 + float(randi_range(0, 4))

	return {
		"name": get_random_customer_name(),
		"archetype": profile["title"],
		"liked_tags": liked_tags.duplicate(),
		"disliked_tags": disliked_tags.duplicate(),
		"order_id": chosen_recipe["id"],
		"order_name": chosen_recipe["name"],
		"wait_time_left": max_wait_time,
		"max_wait_time": max_wait_time,
		"eat_time_left": eat_time,
		"max_eat_time": eat_time,
		"served": false,
		"finished": false,
		"left": false,
		"is_regular": false,
		"regular_key": "",
		"is_event": false,
		"event_id": ""
	}


func evaluate_customer_bonus(customer: Dictionary, dish: Dictionary) -> Dictionary:
	var bonus: int = 0
	var reputation_delta: int = 0
	var notes: Array[String] = []
	var liked_tags: Array = customer.get("liked_tags", [])
	var disliked_tags: Array = customer.get("disliked_tags", [])
	var dish_tags: Array = dish.get("tags", [])

	for tag in dish_tags:
		if liked_tags.has(tag):
			bonus += 2
			reputation_delta += 1
			notes.append("偏好 %s" % String(tag))
		if disliked_tags.has(tag):
			bonus -= 2
			reputation_delta -= 1
			notes.append("踩雷 %s" % String(tag))

	return {
		"bonus": bonus,
		"reputation_delta": reputation_delta,
		"summary": "，".join(notes)
	}


func resolve_successful_service(customer: Dictionary, dish: Dictionary) -> Dictionary:
	var max_wait_time: float = float(customer.get("max_wait_time", 10.0))
	var wait_time_left: float = float(customer.get("wait_time_left", max_wait_time))
	var patience_bonus: int = int(round(clamp(wait_time_left / max_wait_time, 0.0, 1.0) * 5.0))
	var taste_result: Dictionary = evaluate_customer_bonus(customer, dish)
	var extra_bonus: int = patience_bonus + int(taste_result["bonus"])
	var extra_reputation: int = int(taste_result["reputation_delta"])
	var notes: Array[String] = []
	var relation_changes: Array[String] = []

	if customer.get("is_regular", false):
		var relation_key: String = String(customer.get("regular_key", ""))
		if not relation_key.is_empty():
			var relation_gain: int = 1
			if int(taste_result["bonus"]) > 0:
				relation_gain += 1
			regular_relations[relation_key] = get_regular_relation(relation_key) + relation_gain
			relation_changes.append("%s 好感 +%d（当前 %d）" % [
				relation_key,
				relation_gain,
				get_regular_relation(relation_key)
			])

	if customer.get("is_event", false):
		var event_id: String = String(customer.get("event_id", ""))
		var event_def: Dictionary = get_event_guest_by_id(event_id)
		if not event_def.is_empty() and not completed_event_ids.has(event_id):
			completed_event_ids.append(event_id)
			extra_bonus += int(event_def.get("reward_money", 0))
			extra_reputation += int(event_def.get("reward_reputation", 0))
			notes.append("完成事件委托")

	if not String(taste_result["summary"]).is_empty():
		notes.append(String(taste_result["summary"]))

	var income: int = reward_order(String(customer["order_id"]), extra_bonus)
	reputation = max(0, reputation + extra_reputation)
	var unlocked_names: Array[String] = refresh_recipe_unlocks()
	save_game()
	return {
		"income": income,
		"notes": notes,
		"relation_changes": relation_changes,
		"unlocked_names": unlocked_names
	}


func apply_customer_departure(customer: Dictionary, left_reason: String) -> Dictionary:
	var messages: Array[String] = []
	reputation = max(0, reputation - 1)
	if customer.get("is_regular", false):
		var relation_key: String = String(customer.get("regular_key", ""))
		if not relation_key.is_empty():
			regular_relations[relation_key] = max(0, get_regular_relation(relation_key) - 1)
			messages.append("%s 好感 -1（当前 %d）" % [relation_key, get_regular_relation(relation_key)])
	if customer.get("is_event", false):
		messages.append("事件委托失败：%s" % left_reason)
	save_game()
	return {"messages": messages}


func get_event_guest_by_id(event_id: String) -> Dictionary:
	for event_guest in event_guest_defs:
		if String(event_guest["id"]) == event_id:
			return event_guest
	return {}


func set_last_day_summary(summary: Dictionary) -> void:
	last_day_summary = summary.duplicate(true)
	save_game()


func can_cook_recipe(recipe_id: String) -> bool:
	var recipe: Dictionary = get_recipe_by_id(recipe_id)
	if recipe.is_empty():
		return false

	for ingredient in recipe["ingredients"].keys():
		if inventory.get(ingredient, 0) < recipe["ingredients"][ingredient]:
			return false

	return true


func cook_recipe(recipe_id: String) -> Dictionary:
	if not can_cook_recipe(recipe_id):
		return {}

	var recipe: Dictionary = get_recipe_by_id(recipe_id)
	for ingredient in recipe["ingredients"].keys():
		inventory[ingredient] -= recipe["ingredients"][ingredient]

	save_game()
	return {
		"id": recipe["id"],
		"name": recipe["name"],
		"price": recipe["price"],
		"tags": recipe["tags"].duplicate()
	}


func reward_order(recipe_id: String, bonus: int = 0) -> int:
	var recipe: Dictionary = get_recipe_by_id(recipe_id)
	if recipe.is_empty():
		return 0

	var income: int = max(1, int(recipe["price"]) + bonus)
	money += income
	reputation += 1
	return income


func begin_business_day() -> void:
	event_guest_spawned_today = false


func advance_day() -> Array[String]:
	day += 1
	event_guest_spawned_today = false
	refresh_shop_stock()
	var unlocked_names: Array[String] = refresh_recipe_unlocks()
	save_game()
	return unlocked_names
