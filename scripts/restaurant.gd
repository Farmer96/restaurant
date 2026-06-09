extends Control

const CUSTOMER_COUNT := 4

var customers: Array[Dictionary] = []
var current_dish: Dictionary = {}
var selected_customer_index: int = -1
var day_active: bool = false
var can_advance_day: bool = false
var log_lines: Array[String] = []
var day_start_money: int = 0
var day_start_reputation: int = 0
var day_unlocked_names: Array[String] = []
var day_relation_logs: Array[String] = []
var day_event_logs: Array[String] = []
var waiter_queue: Array[Dictionary] = []

@onready var day_label: Label = $RootMargin/MainVBox/TopBar/TopBarHBox/DayLabel
@onready var money_label: Label = $RootMargin/MainVBox/TopBar/TopBarHBox/MoneyLabel
@onready var reputation_label: Label = $RootMargin/MainVBox/TopBar/TopBarHBox/ReputationLabel
@onready var phase_label: Label = $RootMargin/MainVBox/TopBar/TopBarHBox/PhaseLabel
@onready var waiter_label: Label = $RootMargin/MainVBox/TopBar/TopBarHBox/WaiterLabel
@onready var dish_label: Label = $RootMargin/MainVBox/TopBar/TopBarHBox/DishLabel
@onready var customer_cards: VBoxContainer = $RootMargin/MainVBox/BodySplit/CustomersPanel/CustomersVBox/CustomerScroll/CustomerCards
@onready var customer_detail: RichTextLabel = $RootMargin/MainVBox/BodySplit/CustomersPanel/CustomersVBox/CustomerDetail
@onready var status_log: RichTextLabel = $RootMargin/MainVBox/BodySplit/CenterPanel/CenterVBox/StatusLog
@onready var prep_hint_label: Label = $RootMargin/MainVBox/BodySplit/RightPanel/RightVBox/PrepHintLabel
@onready var work_tabs: TabContainer = $RootMargin/MainVBox/BodySplit/RightPanel/RightVBox/WorkTabs
@onready var inventory_label: Label = $RootMargin/MainVBox/BodySplit/RightPanel/RightVBox/WorkTabs/KitchenTab/InventoryLabel
@onready var recipe_hint_label: Label = $RootMargin/MainVBox/BodySplit/RightPanel/RightVBox/WorkTabs/KitchenTab/RecipeHintLabel
@onready var recipe_buttons: VBoxContainer = $RootMargin/MainVBox/BodySplit/RightPanel/RightVBox/WorkTabs/KitchenTab/RecipeButtons
@onready var shop_info_label: RichTextLabel = $RootMargin/MainVBox/BodySplit/RightPanel/RightVBox/WorkTabs/ShopTab/ShopInfoLabel
@onready var shop_buttons: VBoxContainer = $RootMargin/MainVBox/BodySplit/RightPanel/RightVBox/WorkTabs/ShopTab/ShopButtons
@onready var menu_info_label: RichTextLabel = $RootMargin/MainVBox/BodySplit/RightPanel/RightVBox/WorkTabs/MenuTab/MenuInfoLabel
@onready var waiter_action_button: Button = $RootMargin/MainVBox/BodySplit/RightPanel/RightVBox/WorkTabs/MenuTab/WaiterActionButton
@onready var menu_buttons: VBoxContainer = $RootMargin/MainVBox/BodySplit/RightPanel/RightVBox/WorkTabs/MenuTab/MenuButtons
@onready var serve_button: Button = $RootMargin/MainVBox/BodySplit/CenterPanel/CenterVBox/ServeButton
@onready var load_button: Button = $RootMargin/MainVBox/FooterBar/LoadButton
@onready var new_game_button: Button = $RootMargin/MainVBox/FooterBar/NewGameButton
@onready var clear_save_button: Button = $RootMargin/MainVBox/FooterBar/ClearSaveButton
@onready var start_day_button: Button = $RootMargin/MainVBox/FooterBar/StartDayButton
@onready var end_day_button: Button = $RootMargin/MainVBox/FooterBar/EndDayButton
@onready var next_day_button: Button = $RootMargin/MainVBox/FooterBar/NextDayButton
@onready var summary_overlay: Control = $SummaryOverlay
@onready var summary_body: RichTextLabel = $SummaryOverlay/SummaryPanel/SummaryVBox/SummaryBody
@onready var summary_close_button: Button = $SummaryOverlay/SummaryPanel/SummaryVBox/SummaryCloseButton


func _ready() -> void:
	_setup_tabs()
	serve_button.pressed.connect(_on_serve_pressed)
	load_button.pressed.connect(_on_load_pressed)
	new_game_button.pressed.connect(_on_new_game_pressed)
	clear_save_button.pressed.connect(_on_clear_save_pressed)
	start_day_button.pressed.connect(_on_start_day_pressed)
	end_day_button.pressed.connect(_on_end_day_pressed)
	next_day_button.pressed.connect(_on_next_day_pressed)
	waiter_action_button.pressed.connect(_on_waiter_action_pressed)
	summary_close_button.pressed.connect(_on_summary_close_pressed)
	_append_log("已加载 Godot 4.6 风格的页签式营业面板。")
	_append_log("已读取存档：第 %d 天，金币 %d。" % [GameState.day, GameState.money])
	_append_log("先在“采购”和“菜单”页签准备好今天的营业内容。")
	_enter_prep_phase("第 %d 天备货阶段。" % GameState.day)


func _process(delta: float) -> void:
	if not day_active:
		return

	_update_customer_waiting(delta)
	_update_waiter_queue(delta)
	_refresh_customer_cards()
	if selected_customer_index >= 0 and selected_customer_index < customers.size():
		customer_detail.text = _format_customer_detail(customers[selected_customer_index])
	waiter_label.text = _format_waiter_header()


func _setup_tabs() -> void:
	work_tabs.set_tab_title(0, "厨房")
	work_tabs.set_tab_title(1, "采购")
	work_tabs.set_tab_title(2, "菜单")


func _build_recipe_buttons() -> void:
	for child in recipe_buttons.get_children():
		child.queue_free()

	for recipe in GameState.get_active_menu_recipes():
		var button: Button = Button.new()
		button.text = "制作 %s" % recipe["name"]
		button.disabled = not day_active
		button.pressed.connect(_on_cook_pressed.bind(String(recipe["id"])))
		recipe_buttons.add_child(button)


func _build_shop_buttons() -> void:
	for child in shop_buttons.get_children():
		child.queue_free()

	for ingredient_id in GameState.ingredient_defs.keys():
		var button: Button = Button.new()
		var price: int = GameState.get_ingredient_price(String(ingredient_id))
		button.text = "购买 %s  (%d 金币)" % [GameState.get_ingredient_name(String(ingredient_id)), price]
		button.disabled = day_active or int(GameState.shop_stock.get(ingredient_id, 0)) <= 0 or GameState.money < price
		button.pressed.connect(_on_buy_pressed.bind(String(ingredient_id)))
		shop_buttons.add_child(button)


func _build_menu_buttons() -> void:
	for child in menu_buttons.get_children():
		child.queue_free()

	for recipe in GameState.recipes:
		var button: Button = Button.new()
		var recipe_id: String = String(recipe["id"])
		var unlocked: bool = GameState.unlocked_recipe_ids.has(recipe_id)
		var active: bool = GameState.active_menu_ids.has(recipe_id)
		if unlocked:
			button.text = "%s  [%s]" % [recipe["name"], "已上架" if active else "未上架"]
			button.disabled = day_active
			button.pressed.connect(_on_toggle_menu_pressed.bind(recipe_id))
		else:
			button.text = "%s  [未解锁]" % recipe["name"]
			button.disabled = true
		menu_buttons.add_child(button)


func _ensure_customer_cards() -> void:
	while customer_cards.get_child_count() < customers.size():
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(240, 86)
		var card_vbox: VBoxContainer = VBoxContainer.new()
		card_vbox.add_theme_constant_override("separation", 4)
		card.add_child(card_vbox)

		var select_button: Button = Button.new()
		select_button.name = "SelectButton"
		card_vbox.add_child(select_button)

		var progress_bar: ProgressBar = ProgressBar.new()
		progress_bar.name = "WaitBar"
		progress_bar.show_percentage = false
		progress_bar.max_value = 60.0
		card_vbox.add_child(progress_bar)

		var eat_bar: ProgressBar = ProgressBar.new()
		eat_bar.name = "EatBar"
		eat_bar.show_percentage = false
		eat_bar.max_value = 18.0
		card_vbox.add_child(eat_bar)

		var info_label: Label = Label.new()
		info_label.name = "InfoLabel"
		card_vbox.add_child(info_label)

		customer_cards.add_child(card)

	while customer_cards.get_child_count() > customers.size():
		var child: Node = customer_cards.get_child(customer_cards.get_child_count() - 1)
		customer_cards.remove_child(child)
		child.queue_free()


func _refresh_customer_cards() -> void:
	_ensure_customer_cards()

	for index in customers.size():
		var customer: Dictionary = customers[index]
		var card: PanelContainer = customer_cards.get_child(index)
		var card_vbox: VBoxContainer = card.get_child(0)
		var select_button: Button = card_vbox.get_node("SelectButton")
		var wait_bar: ProgressBar = card_vbox.get_node("WaitBar")
		var eat_bar: ProgressBar = card_vbox.get_node("EatBar")
		var info_label: Label = card_vbox.get_node("InfoLabel")

		if not select_button.pressed.is_connected(_on_customer_card_pressed.bind(index)):
			select_button.pressed.connect(_on_customer_card_pressed.bind(index))

		var prefix: String = ""
		if customer.get("is_event", false):
			prefix = "[事件] "
		elif customer.get("is_regular", false):
			prefix = "[常客] "
		select_button.text = "%s%s  点 %s" % [prefix, customer["name"], customer["order_name"]]
		if selected_customer_index == index:
			select_button.text += "  [已选中]"
		select_button.disabled = bool(customer["finished"]) or bool(customer["left"])

		var max_wait_time: float = float(customer.get("max_wait_time", 10.0))
		var wait_time_left: float = float(customer.get("wait_time_left", 0.0))
		var max_eat_time: float = float(customer.get("max_eat_time", 12.0))
		var eat_time_left: float = float(customer.get("eat_time_left", 0.0))
		wait_bar.max_value = max_wait_time
		wait_bar.value = wait_time_left
		wait_bar.modulate = Color(0.85, 1.0, 0.85) if wait_time_left > 4.0 else Color(1.0, 0.85, 0.6)
		if wait_time_left <= 2.0:
			wait_bar.modulate = Color(1.0, 0.55, 0.55)
		eat_bar.max_value = max_eat_time
		eat_bar.value = eat_time_left
		eat_bar.modulate = Color(0.55, 0.85, 1.0)
		wait_bar.visible = not bool(customer["served"]) and not bool(customer["finished"]) and not bool(customer["left"])
		eat_bar.visible = bool(customer["served"]) and not bool(customer["finished"]) and not bool(customer["left"])

		var status_text: String = "等待中 %.1fs" % wait_time_left
		if customer["served"] and not customer["finished"]:
			status_text = "用餐中 %.1fs" % eat_time_left
		elif customer["finished"]:
			status_text = "已完成"
		elif customer["left"]:
			status_text = "已离店"
		info_label.text = "%s | %s" % [customer["archetype"], status_text]


func _enter_prep_phase(message: String) -> void:
	day_active = false
	can_advance_day = false
	current_dish = {}
	waiter_queue.clear()
	selected_customer_index = -1
	customers.clear()
	_append_log(message)
	_refresh_ui()


func _start_day() -> void:
	if GameState.active_menu_ids.is_empty():
		_append_log("当前菜单为空，至少上架 1 道菜才能开店。")
		return

	day_active = true
	can_advance_day = false
	current_dish = {}
	waiter_queue.clear()
	selected_customer_index = -1
	customers.clear()
	day_start_money = GameState.money
	day_start_reputation = GameState.reputation
	day_unlocked_names.clear()
	day_relation_logs.clear()
	day_event_logs.clear()
	GameState.begin_business_day()
	_hide_summary()

	for _i in CUSTOMER_COUNT:
		customers.append(GameState.create_customer_order())

	_append_log("第 %d 天开店，今晚来了 %d 位客人。" % [GameState.day, CUSTOMER_COUNT])
	if GameState.waiter_hired:
		_append_log("服务员已就位：你专心做菜，传菜会自动完成。")
	else:
		_append_log("当前没有服务员，需要你手动把菜送给顾客。")
	_refresh_ui()


func _on_customer_card_pressed(index: int) -> void:
	selected_customer_index = index
	_refresh_ui()


func _on_cook_pressed(recipe_id: String) -> void:
	if not day_active:
		return

	if not GameState.can_cook_recipe(recipe_id):
		_append_log("食材不足，无法制作这道菜。")
		_refresh_ui()
		return

	var cooked_dish: Dictionary = GameState.cook_recipe(recipe_id)
	_append_log("厨房完成了 %s。" % cooked_dish["name"])
	if GameState.waiter_hired:
		_enqueue_waiter_delivery(cooked_dish)
		current_dish = {}
	else:
		current_dish = cooked_dish
	_refresh_ui()


func _on_serve_pressed() -> void:
	if GameState.waiter_hired:
		_append_log("服务员在自动传菜，你继续做菜就行。")
		return
	if not day_active:
		return
	if current_dish.is_empty():
		_append_log("手里没有完成的菜。")
		return
	if selected_customer_index < 0 or selected_customer_index >= customers.size():
		_append_log("还没有选中顾客。")
		return

	var customer: Dictionary = customers[selected_customer_index]
	if customer["served"] or customer["left"]:
		_append_log("这位顾客的订单已经结束。")
		return

	if _serve_to_customer(selected_customer_index, current_dish, false):
		current_dish = {}
	_refresh_ui()


func _update_customer_waiting(delta: float) -> void:
	var changed: bool = false
	for index in customers.size():
		var customer: Dictionary = customers[index]
		if customer["finished"] or customer["left"]:
			continue

		if customer["served"]:
			customer["eat_time_left"] = max(0.0, float(customer.get("eat_time_left", 0.0)) - delta)
			if float(customer["eat_time_left"]) <= 0.0:
				customer["finished"] = true
				_append_log("%s 用餐完毕，满意地离店了。" % customer["name"])
				changed = true
		else:
			customer["wait_time_left"] = max(0.0, float(customer.get("wait_time_left", 0.0)) - delta)
			if float(customer["wait_time_left"]) <= 0.0:
				customer["left"] = true
				_append_log("%s 等得太久，失望地离开了。" % customer["name"])
				var departure_result: Dictionary = GameState.apply_customer_departure(customer, "等待超时")
				_record_departure_messages(departure_result)
				if customer.get("is_event", false):
					day_event_logs.append("%s 的事件委托失败了。" % customer["name"])
				changed = true
		customers[index] = customer

	if changed:
		_check_day_complete()


func _enqueue_waiter_delivery(dish: Dictionary) -> void:
	var delivery_time: float = GameState.get_waiter_delivery_time()
	waiter_queue.append({
		"dish": dish.duplicate(true),
		"time_left": delivery_time,
		"duration": delivery_time
	})
	_append_log("服务员接过了 %s，预计 %.1f 秒送达。" % [dish["name"], delivery_time])


func _update_waiter_queue(delta: float) -> void:
	if waiter_queue.is_empty():
		return

	var task: Dictionary = waiter_queue[0]
	task["time_left"] = max(0.0, float(task["time_left"]) - delta)
	waiter_queue[0] = task
	if float(task["time_left"]) > 0.0:
		return

	waiter_queue.pop_front()
	_complete_waiter_delivery(task)


func _complete_waiter_delivery(task: Dictionary) -> void:
	var dish: Dictionary = task.get("dish", {})
	if dish.is_empty():
		return

	var correct_index: int = _get_matching_customer_index(String(dish["id"]))
	if correct_index == -1:
		_append_log("服务员端着 %s 转了一圈，但这单已经结束了。" % dish["name"])
		return

	var deliver_index: int = correct_index
	var wrong_indices: Array[int] = _get_active_customer_indices(correct_index)
	if not wrong_indices.is_empty() and randf() < GameState.get_waiter_mistake_rate():
		deliver_index = wrong_indices[randi() % wrong_indices.size()]
		_append_log("服务员有点手忙脚乱，把 %s 送错桌了。" % dish["name"])
	else:
		_append_log("服务员把 %s 送到了 %s 的桌前。" % [dish["name"], customers[correct_index]["name"]])

	_serve_to_customer(deliver_index, dish, true)


func _get_matching_customer_index(recipe_id: String) -> int:
	for index in customers.size():
		var customer: Dictionary = customers[index]
		if customer["served"] or customer["finished"] or customer["left"]:
			continue
		if String(customer["order_id"]) == recipe_id:
			return index
	return -1


func _get_active_customer_indices(exclude_index: int = -1) -> Array[int]:
	var indices: Array[int] = []
	for index in customers.size():
		var customer: Dictionary = customers[index]
		if customer["served"] or customer["finished"] or customer["left"] or index == exclude_index:
			continue
		indices.append(index)
	return indices


func _check_day_complete() -> void:
	for customer in customers:
		if not customer["finished"] and not customer["left"]:
			return
	if waiter_queue.is_empty():
		_finish_day()


func _finish_day() -> void:
	if not day_active:
		return

	day_active = false
	can_advance_day = true
	current_dish = {}
	waiter_queue.clear()
	var served_count: int = 0
	var lost_count: int = 0
	for customer in customers:
		if customer["finished"]:
			served_count += 1
		elif customer["left"]:
			lost_count += 1

	_append_log("营业结束：完成 %d 单，流失 %d 单。" % [served_count, lost_count])
	_append_log("现在可以点击“进入下一天”，先采购备货再开始新一天。")
	var summary: Dictionary = {
		"day": GameState.day,
		"income": GameState.money - day_start_money,
		"reputation_delta": GameState.reputation - day_start_reputation,
		"served_count": served_count,
		"lost_count": lost_count,
		"unlocks": day_unlocked_names.duplicate(),
		"relations": day_relation_logs.duplicate(),
		"events": day_event_logs.duplicate(),
		"waiter_enabled": GameState.waiter_hired,
		"waiter_level": GameState.waiter_level
	}
	GameState.set_last_day_summary(summary)
	_show_summary(summary)
	_refresh_ui()


func _on_start_day_pressed() -> void:
	if day_active:
		return
	if can_advance_day:
		_append_log("今天已经打烊了，先进入下一天备货。")
		return
	_start_day()


func _on_end_day_pressed() -> void:
	_finish_day()


func _on_next_day_pressed() -> void:
	if day_active:
		_append_log("当前还在营业中，不能直接跳到下一天。")
		return
	if not can_advance_day:
		_append_log("还没有完成今天的营业结算。")
		return

	var unlocked_names: Array[String] = GameState.advance_day()
	_append_log("进入第 %d 天备货阶段。" % GameState.day)
	for recipe_name in unlocked_names:
		_append_log("新解锁：%s，现在可以在菜单页签上架。" % recipe_name)
	current_dish = {}
	selected_customer_index = -1
	customers.clear()
	can_advance_day = false
	_refresh_ui()


func _on_load_pressed() -> void:
	if day_active:
		_append_log("营业中不能直接读档。")
		return
	if not GameState.load_game():
		_append_log("没有找到可读取的存档。")
		return
	log_lines.clear()
	_hide_summary()
	_enter_prep_phase("已读取存档：第 %d 天备货阶段。" % GameState.day)


func _on_new_game_pressed() -> void:
	if day_active:
		_append_log("营业中不能重开新游戏。")
		return
	GameState.start_new_game()
	log_lines.clear()
	_hide_summary()
	_enter_prep_phase("已开始新游戏。第 1 天备货阶段。")


func _on_clear_save_pressed() -> void:
	if day_active:
		_append_log("营业中不能清空存档。")
		return
	GameState.clear_save()
	log_lines.clear()
	_hide_summary()
	_enter_prep_phase("存档已清空，并重置为默认进度。")


func _on_waiter_action_pressed() -> void:
	if day_active:
		_append_log("营业中不能调整服务员配置。")
		return
	var result: Dictionary = GameState.hire_or_upgrade_waiter()
	_append_log(String(result["message"]))
	_refresh_ui()


func _refresh_ui() -> void:
	day_label.text = "第 %d 天" % GameState.day
	money_label.text = "金币：%d" % GameState.money
	reputation_label.text = "声望：%d" % GameState.reputation
	phase_label.text = "状态：%s" % _get_phase_text()
	waiter_label.text = _format_waiter_header()
	dish_label.text = "当前菜品：%s" % ("无" if current_dish.is_empty() else current_dish["name"])
	serve_button.text = "服务员自动传菜中" if GameState.waiter_hired else "给选中顾客上菜"

	_refresh_customer_cards()
	if selected_customer_index >= 0 and selected_customer_index < customers.size():
		customer_detail.text = _format_customer_detail(customers[selected_customer_index])
	else:
		customer_detail.text = "选中左侧顾客后查看详细订单。"

	status_log.text = "\n".join(log_lines)
	prep_hint_label.text = _format_prep_hint()
	inventory_label.text = _format_inventory()
	recipe_hint_label.text = _format_recipe_hint()
	shop_info_label.text = _format_shop_info()
	menu_info_label.text = _format_menu_info()
	waiter_action_button.text = _format_waiter_action_text()
	_build_recipe_buttons()
	_build_shop_buttons()
	_build_menu_buttons()
	serve_button.disabled = GameState.waiter_hired or current_dish.is_empty() or selected_customer_index < 0 or not day_active
	load_button.disabled = day_active
	new_game_button.disabled = day_active
	clear_save_button.disabled = day_active
	waiter_action_button.disabled = day_active or (GameState.waiter_hired and GameState.waiter_level >= 4)
	start_day_button.disabled = day_active or can_advance_day or GameState.active_menu_ids.is_empty()
	end_day_button.disabled = not day_active
	next_day_button.disabled = day_active or not can_advance_day


func _get_phase_text() -> String:
	if day_active:
		return "营业中"
	if can_advance_day:
		return "已打烊"
	return "备货中"


func _format_waiter_header() -> String:
	var queue_text: String = ""
	if GameState.waiter_hired and day_active:
		queue_text = "  队列:%d" % waiter_queue.size()
	return "服务员：%s%s" % [GameState.get_waiter_status_text(), queue_text]


func _format_customer_detail(customer: Dictionary) -> String:
	var status: String = "等待中"
	if customer["served"] and not customer["finished"]:
		status = "用餐中"
	elif customer["finished"]:
		status = "已满意离店"
	elif customer["left"]:
		status = "等待失败"

	var detail_text: String = "顾客：%s\n订单：%s\n剩余时间：%.1f / %.1f 秒\n状态：%s" % [
		"%s（%s）" % [customer["name"], customer["archetype"]],
		customer["order_name"],
		float(customer.get("wait_time_left", 0.0)) if not bool(customer["served"]) else float(customer.get("eat_time_left", 0.0)),
		float(customer.get("max_wait_time", 60.0)) if not bool(customer["served"]) else float(customer.get("max_eat_time", 12.0)),
		status
	] + "\n偏好：%s\n忌口：%s" % [
		"、".join(customer["liked_tags"]),
		"、".join(customer["disliked_tags"])
	]
	if customer.get("is_regular", false):
		var relation_key: String = String(customer.get("regular_key", ""))
		detail_text += "\n好感：%d" % GameState.get_regular_relation(relation_key)
	if customer.get("is_event", false):
		detail_text += "\n事件：%s" % String(customer.get("event_description", ""))
	return detail_text


func _format_prep_hint() -> String:
	if day_active:
		if GameState.waiter_hired:
			return "营业中：顾客等待时间约 10 秒，服务员会按等级自动传菜。"
		return "营业中：顾客等待时间约 10 秒，需要你手动上菜。"
	if can_advance_day:
		return "今天已经结束。点击“进入下一天”后再继续备货。"
	return "备货中：可以采购、配置菜单、读档重开，也可以雇佣或升级服务员。"


func _format_inventory() -> String:
	var lines: Array[String] = ["库存"]
	for ingredient in GameState.inventory.keys():
		lines.append("%s: %d" % [GameState.get_ingredient_name(String(ingredient)), GameState.inventory[ingredient]])
	return "\n".join(lines)


func _format_recipe_hint() -> String:
	var lines: Array[String] = ["当前菜单"]
	for recipe in GameState.get_active_menu_recipes():
		var cost_parts: Array[String] = []
		for ingredient in recipe["ingredients"].keys():
			cost_parts.append("%s x%d" % [GameState.get_ingredient_name(String(ingredient)), recipe["ingredients"][ingredient]])
		lines.append("%s: %s" % [recipe["name"], ", ".join(cost_parts)])
	return "\n".join(lines)


func _format_shop_info() -> String:
	var lines: Array[String] = ["今日采购"]
	for ingredient_id in GameState.ingredient_defs.keys():
		lines.append("%s: 库存 %d  单价 %d" % [
			GameState.get_ingredient_name(String(ingredient_id)),
			int(GameState.shop_stock.get(ingredient_id, 0)),
			GameState.get_ingredient_price(String(ingredient_id))
		])
	return "\n".join(lines)


func _format_menu_info() -> String:
	var lines: Array[String] = [
		"菜单上限：%d" % GameState.MENU_LIMIT,
		"已上架：%d" % GameState.active_menu_ids.size(),
		"已解锁：%d" % GameState.unlocked_recipe_ids.size(),
		"服务员：%s" % GameState.get_waiter_status_text()
	]
	lines.append("常客关系")
	for regular_name in GameState.regular_defs.keys():
		lines.append("%s：%d" % [regular_name, GameState.get_regular_relation(String(regular_name))])
	var pending_events: Array[String] = GameState.get_pending_event_descriptions()
	if not pending_events.is_empty():
		lines.append("事件顾客")
		for event_text in pending_events:
			lines.append(String(event_text))
	for recipe in GameState.recipes:
		if GameState.unlocked_recipe_ids.has(String(recipe["id"])):
			continue
		lines.append("%s 解锁条件：第 %d 天 / 声望 %d" % [
			recipe["name"],
			int(recipe["unlock_day"]),
			int(recipe["unlock_reputation"])
		])
	return "\n".join(lines)


func _format_waiter_action_text() -> String:
	if not GameState.waiter_hired:
		return "雇佣服务员  (%d 金币)" % GameState.get_waiter_hire_cost()
	if GameState.waiter_level >= 4:
		return "服务员已满级"
	return "升级服务员  (%d 金币)" % GameState.get_waiter_upgrade_cost()


func _on_buy_pressed(ingredient_id: String) -> void:
	if day_active:
		_append_log("营业中不能采购。")
		return
	var result: Dictionary = GameState.buy_ingredient(ingredient_id)
	_append_log(String(result["message"]))
	_refresh_ui()


func _on_toggle_menu_pressed(recipe_id: String) -> void:
	if day_active:
		_append_log("营业中不能调整菜单。")
		return
	var result: Dictionary = GameState.toggle_menu_recipe(recipe_id)
	_append_log(String(result["message"]))
	_refresh_ui()


func _serve_to_customer(index: int, dish: Dictionary, by_waiter: bool) -> bool:
	if dish.is_empty():
		return false
	if index < 0 or index >= customers.size():
		return false

	var customer: Dictionary = customers[index]
	if customer["finished"] or customer["left"]:
		return false

	if String(customer["order_id"]) == String(dish["id"]):
		customer["served"] = true
		customer["eat_time_left"] = float(customer.get("max_eat_time", 12.0))
		customers[index] = customer
		var result: Dictionary = GameState.resolve_successful_service(customer, dish)
		var note_text: String = "，".join(Array(result["notes"]))
		var subject: String = "服务员成功上菜" if by_waiter else "%s 吃得很满意" % customer["name"]
		if note_text.is_empty():
			_append_log("%s，开始用餐，收入 %d 金币。" % [subject, int(result["income"])])
		else:
			_append_log("%s，开始用餐，收入 %d 金币，评价：%s。" % [subject, int(result["income"]), note_text])
		_collect_unique_strings(day_relation_logs, Array(result["relation_changes"]))
		for relation_log in Array(result["relation_changes"]):
			_append_log(String(relation_log))
		_collect_unique_strings(day_unlocked_names, Array(result["unlocked_names"]))
		for recipe_name in Array(result["unlocked_names"]):
			_append_log("解锁新菜谱：%s，可在下一次备货时上架。" % String(recipe_name))
		if customer.get("is_event", false):
			day_event_logs.append("%s 的事件委托已完成。" % customer["name"])
	else:
		customer["left"] = true
		customers[index] = customer
		var departure_result: Dictionary = GameState.apply_customer_departure(customer, "上错菜")
		_append_log("%s 点的是 %s，你上成了 %s，对方生气离开了。" % [customer["name"], customer["order_name"], dish["name"]])
		_record_departure_messages(departure_result)
		if customer.get("is_event", false):
			day_event_logs.append("%s 的事件委托失败了。" % customer["name"])

	_check_day_complete()
	return true


func _record_departure_messages(departure_result: Dictionary) -> void:
	var messages: Array = departure_result.get("messages", [])
	for message in messages:
		var message_text: String = String(message)
		_append_log(message_text)
		if message_text.contains("好感") and not day_relation_logs.has(message_text):
			day_relation_logs.append(message_text)
		elif message_text.contains("事件") and not day_event_logs.has(message_text):
			day_event_logs.append(message_text)


func _collect_unique_strings(target: Array[String], incoming: Array) -> void:
	for item in incoming:
		var item_text: String = String(item)
		if not target.has(item_text):
			target.append(item_text)


func _show_summary(summary: Dictionary) -> void:
	summary_body.text = _format_summary(summary)
	summary_overlay.visible = true


func _hide_summary() -> void:
	summary_overlay.visible = false


func _on_summary_close_pressed() -> void:
	_hide_summary()


func _format_summary(summary: Dictionary) -> String:
	var lines: Array[String] = [
		"第 %d 天结算" % int(summary.get("day", GameState.day)),
		"",
		"营业收入：%d 金币" % int(summary.get("income", 0)),
		"声望变化：%+d" % int(summary.get("reputation_delta", 0)),
		"完成订单：%d" % int(summary.get("served_count", 0)),
		"流失顾客：%d" % int(summary.get("lost_count", 0)),
		"服务员：%s" % ("Lv.%d" % int(summary.get("waiter_level", 0)) if bool(summary.get("waiter_enabled", false)) else "未雇佣")
	]
	var unlocks: Array = summary.get("unlocks", [])
	var relations: Array = summary.get("relations", [])
	var events: Array = summary.get("events", [])
	lines.append("")
	lines.append("解锁内容")
	if unlocks.is_empty():
		lines.append("无")
	else:
		for item in unlocks:
			lines.append(" - %s" % String(item))
	lines.append("")
	lines.append("常客关系")
	if relations.is_empty():
		lines.append("无变化")
	else:
		for item in relations:
			lines.append(" - %s" % String(item))
	lines.append("")
	lines.append("事件顾客")
	if events.is_empty():
		lines.append("本日无事件进展")
	else:
		for item in events:
			lines.append(" - %s" % String(item))
	return "\n".join(lines)


func _append_log(message: String) -> void:
	log_lines.append(message)
	if log_lines.size() > 20:
		log_lines.pop_front()
