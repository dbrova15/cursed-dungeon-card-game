extends Control

@export var draw_top: TextureRect
@export var discard_top: TextureRect
@export_range(0.1, 1.0) var deal_seconds := 0.24
@export_range(0.04, 0.3) var flip_seconds := 0.08
@export_range(0.1, 1.0) var discard_seconds := 0.26
@export_range(0.01, 0.3) var interval := 0.055

func deal(cards: Array[Node], available: int) -> void:
	if cards.is_empty():
		return
	for card in cards:
		card.modulate.a = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	var flight := create_tween().set_parallel()
	var origin := draw_top.get_global_rect()
	if available < cards.size():
		recycle(flight, origin, available * interval)
	for i in cards.size():
		var card := cards[i] as Control
		var destination := to_local_position(card.global_position)
		var back := make_back(card.size)
		back.position = centered_position(origin, card.size)
		back.scale = origin.size / card.size
		back.modulate.a = 0.0
		var delay := i * interval + (deal_seconds if i >= available else 0.0)
		flight.tween_callback(reveal_card.bind(back)).set_delay(delay)
		var flip_start := delay + deal_seconds
		var reveal := flip_start + flip_seconds
		flight.tween_property(back, "position", destination, deal_seconds).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		flight.tween_property(back, "scale", Vector2.ONE, deal_seconds).set_delay(delay)
		flight.tween_property(back, "scale:x", 0.02, flip_seconds).set_delay(flip_start)
		flight.tween_callback(back.queue_free).set_delay(reveal)
		card.pivot_offset = card.size / 2.0
		card.scale.x = 0.02
		flight.tween_callback(reveal_card.bind(card)).set_delay(reveal)
		flight.tween_property(card, "scale:x", 1.0, flip_seconds).set_delay(reveal)
	await flight.finished
	for card in cards:
		card.pivot_offset = Vector2.ZERO

func recycle(flight: Tween, target: Rect2, delay: float) -> void:
	var back := make_back(target.size)
	back.position = centered_position(discard_top.get_global_rect(), target.size)
	back.modulate.a = 0.0
	flight.tween_callback(reveal_card.bind(back)).set_delay(delay)
	flight.tween_property(back, "position", to_local_position(target.position), deal_seconds).set_delay(delay)
	flight.tween_callback(back.queue_free).set_delay(delay + deal_seconds)

func discard(cards: Array[Node]) -> Tween:
	if cards.is_empty():
		return null
	var flight := create_tween().set_parallel()
	var target := discard_top.get_global_rect()
	for i in cards.size():
		var card := cards[i] as Control
		var proxy := card.duplicate(0) as Control
		add_child(proxy)
		proxy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		proxy.focus_mode = Control.FOCUS_NONE
		proxy.modulate = Color.WHITE
		proxy.size = card.size
		proxy.position = to_local_position(card.global_position)
		proxy.pivot_offset = card.size / 2.0
		card.modulate.a = 0.0
		var delay := i * interval * 0.55
		flight.tween_property(proxy, "position", centered_position(target, card.size), discard_seconds).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		flight.tween_property(proxy, "scale", target.size / card.size, discard_seconds).set_delay(delay)
		flight.tween_property(proxy, "modulate:a", 0.0, discard_seconds / 3.0).set_delay(delay + discard_seconds * 2.0 / 3.0)
		flight.tween_callback(proxy.queue_free).set_delay(delay + discard_seconds)
	return flight

func make_back(dimensions: Vector2) -> TextureRect:
	var back := TextureRect.new()
	back.texture = draw_top.texture
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.size = dimensions
	back.pivot_offset = dimensions / 2.0
	add_child(back)
	return back

func reveal_card(card: Control) -> void:
	card.modulate.a = 1.0

func centered_position(target: Rect2, dimensions: Vector2) -> Vector2:
	return to_local_position(target.get_center() - dimensions / 2.0)

func to_local_position(screen_pos: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * screen_pos
