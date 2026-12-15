extends Node

const BoardScene := preload("res://game/board/Board3D.tscn")
const BoardView := preload("res://game/board/Board.gd")
const Rig := preload("res://tests/dice/DiceAudioRig.gd")
const Profile := preload("res://game/board/dice/DiceImpactProfile.gd")
const P := DungeonRun.Phase

var _board: BoardView
var _rig: Rig
var _token := 0
var _checks := 0
var _failures := 0
var _completed: Array[int] = []
var _contacts: Array[Dictionary] = []
var _plays: Array[Dictionary] = []

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	_board = BoardScene.instantiate()
	_board.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_board)
	_rig = Rig.new(_board)
	_board.landed.connect(func(token: int): _completed.append(token))
	_board.die.collect_metrics = true
	_board.dice_audio.collect_metrics = true
	_board.dice_audio.variation = false
	_board.die.contact_evaluated.connect(record_contact)
	_board.dice_audio.playback_checked.connect(record_play)
	if "--fps-check" in OS.get_cmdline_user_args():
		await verify_frame_rate_sample()
	else:
		await verify_contacts()
		await verify_stillness()
		await verify_lifecycle()
		await verify_seeded_parity()
		await verify_repeat()
		verify_voice_pool()
		verify_sample_fallback_and_peaks()
	_board.queue_free()
	# У пакетному запуску --fixed-fps прискорює сцену, а аудіопотік звільняється за реальним часом.
	var cleanup_deadline := Time.get_ticks_msec() + 160
	while Time.get_ticks_msec() < cleanup_deadline:
		await get_tree().process_frame
	print("Фізичний звук кубика · перевірок %d · помилок %d" % [_checks, _failures])
	get_tree().quit(int(_failures > 0))

func verify_contacts() -> void:
	start(Rig.Scenario.HIGH)
	await ticks(12)
	check(_contacts.is_empty() and _plays.is_empty(), "T01 · вільне падіння без події і звуку")
	await wait_for_result()
	var high := first_strength()
	var high_gain := first_gain()
	start(Rig.Scenario.LOW)
	await wait_for_result()
	check(first_strength() >= 0.0 and high >= first_strength() + 0.15 and high_gain > first_gain(),
		"T02 · висота посилює перший контакт і його гучність")

	start(Rig.Scenario.NORMAL)
	await wait_for_result()
	var accepted := _contacts.filter(func(row: Dictionary) -> bool: return row.strength >= 0.0)
	var contact_onsets := accepted.filter(func(row: Dictionary) -> bool: return row.reason == &"onset")
	var multi := accepted.any(func(row: Dictionary) -> bool: return row.points > 1)
	var unique: Dictionary = {}
	for row in accepted:
		unique[Vector2i(row.tick, row.collider)] = true
	check(contact_onsets.size() >= 2 and accepted.size() == _plays.size() and not _board.result.visible,
		"T03 · значущі відскоки мають контактні запити, кубик показує грань")
	check(multi and accepted.size() == unique.size(), "T06 · група точок утворює один кандидат пари на такт")
	check(play_matches_contact(), "Синхронізація · той самий фізичний такт і межа 33,4 мс")
	var max_latency := 0
	for playback in _plays:
		max_latency = maxi(max_latency, playback.latency)
	print("Запит відтворення · максимум %d мкс від зчитування контакту" % max_latency)

	start(Rig.Scenario.ROLLING)
	await wait_for_result()
	var weak := _plays.any(func(row: Dictionary) -> bool:
		return row.reason == &"played" and row.category == Profile.Category.WEAK)
	check(weak and _plays.size() <= 7, "T04 · перекочування дає слабкий стукіт без серії дублікатів")
	print("Контакти · високе падіння %.2f · початки контактів %d · контакти при перекочуванні %d" % [high, contact_onsets.size(), _plays.size()])

func verify_stillness() -> void:
	start(Rig.Scenario.STILL)
	_board.set_physics_process(false)
	await ticks(42)
	var before := _plays.size()
	await ticks(300)
	check(_plays.size() == before and _board.die.roll_token == _token, "T05 · п’ять секунд спокою без ударів")
	_board.cancel_roll()

func verify_lifecycle() -> void:
	_board.dice_audio.set_sound_muted(true)
	start(Rig.Scenario.HIGH)
	await wait_for_result()
	check(not _plays.is_empty() and _plays.all(func(row: Dictionary) -> bool: return row.reason == &"muted")
		and _board.dice_audio.voice_count() == 0 and _token in _completed, "T10 · м’ют лишає фізику і результат")
	_board.dice_audio.set_sound_muted(false)
	var bus := AudioServer.get_bus_index(&"SFX")
	var old_db := AudioServer.get_bus_volume_db(bus)
	AudioServer.set_bus_volume_db(bus, -80.0)
	start(Rig.Scenario.LOW)
	await wait_for_result()
	AudioServer.set_bus_volume_db(bus, old_db)
	check(not _plays.is_empty() and _plays[0].reason == &"muted" and _board.dice_audio.voice_count() == 0,
		"T10 · нульовий SFX глушить удари")

	start(Rig.Scenario.HIGH)
	await ticks(8)
	var position := _board.die.position
	var paused_token := _token
	_board.set_sound_paused(true)
	get_tree().paused = true
	await ticks(32)
	check(_board.die.position.is_equal_approx(position) and _plays.is_empty(), "T11 · пауза зупиняє падіння й звук")
	get_tree().paused = false
	_board.set_sound_paused(false)
	await wait_for_result()
	check(_completed.count(paused_token) == 1 and not _plays.is_empty(), "T11 · відновлення продовжує той самий кидок")
	start(Rig.Scenario.HIGH, 4)
	await ticks(8)
	_board.finish_external(_token)
	var finished_token := _token
	await ticks(125)
	check(_board.result.visible and _board.result.text == "4" and _plays.is_empty() and finished_token not in _completed,
		"T11 · зовнішнє завершення показує задане число без другого сигналу та звуку")
	start(Rig.Scenario.HIGH)
	await ticks(8)
	var removed: BoardView = BoardScene.instantiate()
	add_child(removed)
	removed.roll(2, 1)
	removed.queue_free()
	var restarted_token := _token
	start(Rig.Scenario.LOW)
	await wait_for_result()
	check(not is_instance_valid(removed) and restarted_token not in _completed and _token in _completed
		and _plays.all(func(row: Dictionary) -> bool: return row.token == _token), "T11 · вихід і новий кидок очищують старий стан")

func verify_seeded_parity() -> void:
	var audible := await seeded_trace(false)
	var muted := await seeded_trace(true)
	_board.dice_audio.set_sound_muted(false)
	check(audible.size() >= 3 and audible == muted, "T12 · фази, d6, наміри та стан RNG збігаються з м’ютом і без")

func seeded_trace(muted: bool) -> Array:
	var run := DungeonRun.new()
	if not run.start(140):
		return []
	_board.dice_audio.set_sound_muted(muted)
	var trace: Array = []
	for index in 4:
		if run.phase != P.ROLL_INTENT:
			break
		var seed_state := run.rng.state
		start(Rig.Scenario.NORMAL, run.face)
		await wait_for_result()
		if seed_state != run.rng.state:
			return []
		run.finish_roll(run.roll_id)
		trace.append([run.face, run.phase, run.battle.intent.duplicate(true), run.rng.state])
		if run.phase == P.MULLIGAN:
			run.command("keep", [], run.revision)
		run.command("end", null, run.revision)
	return trace

func verify_repeat() -> void:
	var failures := 0
	var fallbacks := 0
	var costs := PackedInt64Array()
	var nodes := _board.dice_audio.get_child_count()
	for index in 100:
		var face := index % 6 + 1
		start(Rig.Scenario.NORMAL, face)
		_board.roll(face, _token)
		await wait_for_result()
		if _board.result.visible:
			fallbacks += 1
			failures += int(_board.result.text != str(face))
		else:
			failures += int(_board.die.upwards_alignment(face) < 0.995)
		failures += int(_completed.count(_token) != 1 or _board.dice_audio.get_child_count() != nodes)
		for row in _contacts:
			costs.append(row.elapsed)
	var audio_deadline := Time.get_ticks_msec() + 500
	while _board.dice_audio.voice_count() > 0 and Time.get_ticks_msec() < audio_deadline:
		await get_tree().process_frame
	var remaining := _board.dice_audio.voice_count()
	check(failures == 0 and remaining == 0,
		"T08 · 100 кидків · невідповідностей %d · резервних показів %d · голосів після хвоста %d"
		% [failures, fallbacks, remaining])
	costs.sort()
	var p95 := costs[int((costs.size() - 1) * 0.95)] if not costs.is_empty() else -1
	check(p95 >= 0 and p95 < 1000, "Продуктивність · 95-й процентиль такту з контактом менше 1 мс")
	print("Серія · 100 кидків · резервних показів %d · вимірів %d · p95 %d мкс · максимум %d мкс" % [
		fallbacks, costs.size(), p95, costs[-1] if not costs.is_empty() else -1])

func verify_voice_pool() -> void:
	var audio := _board.dice_audio
	audio.stop_voices()
	_plays.clear()
	audio.play_impact(0, 0, 0, Vector3.ZERO, 0.08)
	audio.play_impact(0, 0, 0, Vector3.ZERO, 0.16)
	check(audio.voice_count() == 2 and _plays[0].sample != _plays[1].sample,
		"T07 · два незалежні голоси й різні суміжні семпли")
	for index in range(2, audio.voice_capacity):
		audio.play_impact(0, 0, 0, Vector3.ZERO, 0.16)
	audio.play_impact(0, 0, 0, Vector3.ZERO, 0.07)
	var dropped: bool = _plays[-1].reason == &"pool_full"
	audio.play_impact(0, 0, 0, Vector3.ZERO, 0.98)
	check(dropped and _plays[-1].reason == &"played" and audio.voice_count() == audio.voice_capacity,
		"T14 · слабший контакт відкинуто, сильний отримав голос у межах пулу")
	audio.stop_voices()

func verify_sample_fallback_and_peaks() -> void:
	var audio := _board.dice_audio
	var original := audio.profile
	var partial := Profile.new()
	partial.weak = [original.weak[0]]
	audio.profile = partial
	audio.play_impact(0, 0, 0, Vector3.ZERO, 1.0)
	check(_plays[-1].sample == original.weak[0].resource_path and _plays[-1].reason == &"played",
		"T13 · відсутній сильний семпл має доступний запасний")
	partial.weak.clear()
	audio.play_impact(0, 0, 0, Vector3.ZERO, 1.0)
	check(_plays[-1].reason == &"missing", "T13 · порожній профіль завершується беззвучно")
	audio.profile = original
	audio.stop_voices()
	var worst_gain := db_to_linear(original.loud_db + original.gain_variation_db
		+ AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"SFX")))
	var peak := 0.0
	var count := 0
	for category in Profile.Category.values():
		for stream in original.samples(category):
			var wav := stream as AudioStreamWAV
			check(wav != null and wav.format == AudioStreamWAV.FORMAT_16_BITS and not wav.stereo
				and wav.mix_rate == 44100 and wav.get_length() >= 0.05 and wav.get_length() <= 0.20,
				"Формат і тривалість одного семпла")
			if wav == null:
				continue
			var data := wav.data
			for index in range(0, data.size(), 2):
				peak = maxf(peak, absf(data.decode_s16(index)) / 32768.0)
			count += 1
	var bound := peak * worst_gain * audio.voice_capacity
	check(count == 15 and bound < 1.0, "Мікс · верхня межа піку одночасних голосів нижча за кліпінг")
	print("Мікс · консервативна межа піку кубика %.3f (%.2f dBFS)" % [bound, linear_to_db(bound)])

func verify_frame_rate_sample() -> void:
	start(Rig.Scenario.NORMAL, 3)
	await wait_for_result()
	var levels: Array[String] = []
	for row in _plays:
		levels.append("%.2f" % row.strength)
	check(levels.size() >= 3 and play_matches_contact(), "T09 · значущі удари відтворені під час фізичних тактів")
	print("FPS_SIGNATURE impacts=%d strengths=%s face=%s" % [levels.size(), ",".join(levels),
		_board.result.text if _board.result.visible else "3"])

func start(scenario: Rig.Scenario, face := 1) -> void:
	_token += 1
	_contacts.clear()
	_plays.clear()
	_board.dice_audio.stop_voices()
	_rig.configure(scenario)
	_board.roll(face, _token)

func wait_for_result() -> void:
	for frame in ceili(_board.max_roll_seconds * Engine.physics_ticks_per_second) + 5:
		if _board.active_token < 0:
			return
		await get_tree().physics_frame
	check(false, "Кидок завершився в межах дедлайну")
	_board.cancel_roll()

func ticks(count: int) -> void:
	for frame in count:
		await get_tree().physics_frame

func first_strength() -> float:
	return _plays[0].strength if not _plays.is_empty() else -1.0

func first_gain() -> float:
	return _plays[0].gain if not _plays.is_empty() else -100.0

func play_matches_contact() -> bool:
	if _plays.is_empty():
		return false
	for playback in _plays:
		if playback.latency < 0 or playback.latency > 33_400:
			return false
		if not _contacts.any(func(row: Dictionary) -> bool:
				return row.token == playback.token and row.tick == playback.tick and row.strength >= 0.0):
			return false
	return true

func record_contact(token: int, tick: int, points: int, collider: int, strength: float,
		reason: StringName, elapsed: int) -> void:
	_contacts.append({"token": token, "tick": tick, "points": points, "collider": collider,
		"strength": strength, "reason": reason, "elapsed": elapsed})

func record_play(token: int, tick: int, contact_usec: int, playback_usec: int,
		strength: float, category: int, path: String, gain_db: float, _voices: int, reason: StringName) -> void:
	_plays.append({"token": token, "tick": tick, "latency": playback_usec - contact_usec,
		"strength": strength, "category": category, "sample": path, "gain": gain_db, "reason": reason})

func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(message)
