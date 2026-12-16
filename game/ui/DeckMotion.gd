extends Control

signal returns_finished

class ReturnFlight:
	var index: int
	var proxy: Control
	var target: Control
	var destination: Vector2
	var progress := 0.0
	var mouse_filter_before := Control.MOUSE_FILTER_STOP
	var focus_before := Control.FOCUS_ALL

@export var draw_top: TextureRect
@export var discard_top: Control
@export_range(0.3, 3.0) var deal_seconds := 1.0
@export_range(0.04, 0.3) var flip_seconds := 0.15
@export_range(0.1, 3.0) var discard_seconds := 1.0
@export_range(0.1, 3.0) var return_seconds := 1.0
@export_range(0.01, 0.3) var interval := 0.055
@export_range(0.0, 0.3, 0.01, "suffix:s") var draw_sound_interval := 0.10
@export var card_draw: AudioStreamPlayer
@export var card_flip: AudioStreamPlayer
@export var deck_shuffle: AudioStreamPlayer

var active_returns: Array[ReturnFlight] = []

func deal(cards: Array[Node], available: int) -> void:
	if cards.is_empty():
		return
	for card in cards:
		card.modulate.a = 0.0
	var tree := get_tree()
	await tree.process_frame
	await tree.process_frame
	while is_inside_tree() and tree.paused:
		await tree.process_frame
	if not is_inside_tree():
		return
	var flight := create_tween().set_parallel()
	var origin := draw_top.get_global_rect()
	var flip := minf(flip_seconds, deal_seconds * 0.25)
	var travel := deal_seconds - 2.0 * flip
	if available < cards.size():
		recycle(flight, origin, available * interval)
	var last_draw_sound_at := -INF
	for i in cards.size():
		var card := cards[i] as Control
		var destination := to_local_position(card.global_position)
		var target_scale := card.scale
		var pivot := card.size / 2.0
		destination -= pivot * (Vector2.ONE - target_scale)
		var back := make_back(card.size)
		back.position = centered_position(origin, card.size)
		var scale_to_origin := origin.size / card.size
		back.scale = Vector2.ONE * minf(scale_to_origin.x, scale_to_origin.y)
		back.modulate.a = 0.0
		var delay := i * interval + (deal_seconds if i >= available else 0.0)
		var flip_start := delay + travel
		var reveal := flip_start + flip
		flight.tween_callback(reveal_card.bind(back)).set_delay(delay)
		if delay - last_draw_sound_at >= draw_sound_interval:
			last_draw_sound_at = delay
			flight.tween_callback(card_draw.play).set_delay(delay)
			flight.tween_callback(card_flip.play).set_delay(flip_start)
		flight.tween_property(back, "position", destination, travel).set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		flight.tween_property(back, "scale", target_scale, travel).set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		flight.tween_property(back, "scale:x", 0.02, flip).set_delay(flip_start)
		flight.tween_callback(back.queue_free).set_delay(reveal)
		var target_position := card.position
		card.pivot_offset = pivot
		card.position -= pivot * (Vector2.ONE - target_scale)
		card.scale.x = 0.02
		flight.tween_callback(reveal_card.bind(card)).set_delay(reveal)
		flight.tween_property(card, "scale:x", target_scale.x, flip).set_delay(reveal)
		flight.tween_callback(restore_dealt_card.bind(card, target_position)).set_delay(reveal + flip)
	await flight.finished

func restore_dealt_card(card: Control, target: Vector2) -> void:
	card.pivot_offset = Vector2.ZERO
	card.position = target

func recycle(flight: Tween, target: Rect2, delay: float) -> void:
	var back := make_back(target.size)
	back.position = centered_position(discard_top.get_global_rect(), target.size)
	back.modulate.a = 0.0
	flight.tween_callback(reveal_card.bind(back)).set_delay(delay)
	flight.tween_callback(deck_shuffle.play).set_delay(delay)
	var travel := flight.tween_property(back, "position", to_local_position(target.position), deal_seconds)
	travel.set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	flight.tween_callback(back.queue_free).set_delay(delay + deal_seconds)

func discard(cards: Array[Node]) -> Tween:
	if cards.is_empty():
		return null
	var flight := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var target := discard_top.get_global_rect()
	for i in cards.size():
		var card := cards[i] as Control
		var proxy := make_proxy(card)
		proxy.pivot_offset = card.size / 2.0
		proxy.position -= proxy.pivot_offset * (Vector2.ONE - proxy.scale)
		card.modulate.a = 0.0
		var delay := i * interval * 0.55
		flight.tween_property(proxy, "position", centered_position(target, card.size), discard_seconds).set_delay(delay)
		flight.tween_property(proxy, "scale", target.size / card.size, discard_seconds).set_delay(delay)
		flight.tween_property(proxy, "modulate:a", 0.0, discard_seconds / 3.0).set_delay(delay + discard_seconds * 2.0 / 3.0)
		flight.tween_callback(proxy.queue_free).set_delay(delay + discard_seconds)
	return flight

func make_proxy(card: Control) -> Control:
	var proxy := card.duplicate(0) as Control
	BattleText.copy_sources(card, proxy)
	add_child(proxy)
	proxy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	proxy.focus_mode = Control.FOCUS_NONE
	proxy.modulate = Color.WHITE
	proxy.size = card.size
	proxy.position = to_local_position(card.global_position)
	proxy.scale = card.scale
	return proxy

func return_to_hand(proxy: Control, target: Control) -> void:
	var returning := ReturnFlight.new()
	returning.index = target.get_index()
	returning.proxy = proxy
	returning.destination = proxy.position
	active_returns.append(returning)
	bind_return_slot(returning, target)
	var flight := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	flight.tween_method(advance_return.bind(returning), 0.0, 1.0, return_seconds)
	flight.tween_property(proxy, "scale", target.scale, return_seconds)
	await flight.finished
	proxy.queue_free()
	returning.target.modulate.a = 1.0
	returning.target.mouse_filter = returning.mouse_filter_before
	returning.target.focus_mode = returning.focus_before
	active_returns.erase(returning)
	if active_returns.is_empty():
		returns_finished.emit()

func is_returning(index: int) -> bool:
	for returning in active_returns:
		if returning.index == index:
			return true
	return false

func hand_card_removed(index: int) -> void:
	for returning in active_returns:
		if returning.index > index:
			returning.index -= 1

func bind_return_targets(hand: Control) -> void:
	for returning in active_returns:
		bind_return_slot(returning, hand.get_child(returning.index))

func bind_return_slot(returning: ReturnFlight, target: Control) -> void:
	returning.target = target
	returning.mouse_filter_before = target.mouse_filter
	returning.focus_before = target.focus_mode
	target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target.focus_mode = Control.FOCUS_NONE
	target.modulate.a = 0.0
	update_return_destination.call_deferred(returning, target)

func update_return_destination(returning: ReturnFlight, target: Control) -> void:
	if is_instance_valid(target) and returning.target == target:
		returning.destination = to_local_position(target.global_position)

func advance_return(progress: float, returning: ReturnFlight) -> void:
	# Перерахунок від поточної позиції зберігає плавність, якщо ціль змістилася.
	if returning.progress < 1.0:
		var step := (progress - returning.progress) / (1.0 - returning.progress)
		returning.proxy.position = returning.proxy.position.lerp(returning.destination, step)
		returning.progress = progress

func make_back(dimensions: Vector2) -> TextureRect:
	var back := TextureRect.new()
	back.texture = draw_top.texture
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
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
