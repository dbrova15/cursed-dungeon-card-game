extends Control
class_name CharacterSelection

signal back_requested
signal confirm_requested(character_id: String)

@export_range(0.0, 0.5, 0.01, "suffix:s") var transition_seconds := 0.2
@export var locked_portrait_material: ShaderMaterial

@onready var roster: HBoxContainer = %Roster
@onready var hero_art: TextureRect = %HeroArt
@onready var available_portrait_material: Material = hero_art.material
@onready var portrait_lock: PanelContainer = %PortraitLock
@onready var portrait_lock_text: Label = %PortraitLockText
@onready var profile_lock: Control = %ProfileLock
@onready var description_panel: PanelContainer = %DescriptionPanel
@onready var details_scroll: ScrollContainer = %DetailsScroll
@onready var back_button: Button = %Back
@onready var start_button: Button = %StartRun
@onready var select_sound: AudioStreamPlayer = $SelectSound
@onready var confirm_sound: AudioStreamPlayer = $ConfirmSound

var selected_id := ""
var selected_index := 0
var confirming := false
var start_error := false
var hero_cards: Array[HeroPortraitCard] = []
var full_art: Array[Texture2D] = []
var preview_transition: Tween
var screen_transition: Tween

func _ready() -> void:
	for child: HeroPortraitCard in roster.get_children():
		child.pressed.connect(select_character.bind(hero_cards.size()))
		hero_cards.append(child)
	if visible and GameRoot.ready_to_play:
		open()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and not selected_id.is_empty():
		localize()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		request_back()

func open() -> void:
	full_art.clear()
	for index in Registry.character_options.size():
		var entry := Registry.character_options[index]
		hero_cards[index].portrait.texture = load(entry.portrait_path) as Texture2D
		full_art.append(load(entry.full_art_path) as Texture2D)
		if entry.id == CharacterCatalog.DEFAULT_ID:
			selected_index = index
	selected_id = ""
	confirming = false
	start_error = false
	show()
	select_character(selected_index, false)
	hero_cards[selected_index].grab_focus()
	if screen_transition != null:
		screen_transition.kill()
	modulate.a = 1.0
	if transition_seconds > 0.0:
		modulate.a = 0.25
		screen_transition = create_tween()
		screen_transition.tween_property(self, "modulate:a", 1.0, transition_seconds)

func select_character(index: int, animated := true) -> void:
	if confirming or not visible or index < 0 or index >= Registry.character_options.size():
		return
	var next_id: String = Registry.character_options[index].id
	var changed := selected_id != next_id
	selected_index = index
	selected_id = next_id
	for position in hero_cards.size():
		hero_cards[position].set_pressed_no_signal(position == index)
	if not changed:
		return
	start_error = false
	hero_art.texture = full_art[index]
	details_scroll.scroll_vertical = 0
	localize()
	if animated:
		select_sound.play()
	present_preview(animated)

func present_preview(animated: bool) -> void:
	if preview_transition != null:
		preview_transition.kill()
	hero_art.modulate.a = 1.0
	description_panel.modulate.a = 1.0
	if not animated or transition_seconds <= 0.0:
		return
	hero_art.modulate.a = 0.70
	description_panel.modulate.a = 0.82
	preview_transition = create_tween().set_parallel()
	preview_transition.tween_property(hero_art, "modulate:a", 1.0, transition_seconds)
	preview_transition.tween_property(description_panel, "modulate:a", 1.0, transition_seconds)

func localize() -> void:
	%Title.text = Localization.text("selection.title")
	%Subtitle.text = Localization.text("selection.subtitle")
	%FooterNote.text = Localization.text("selection.footer")
	back_button.text = Localization.text("menu.back")
	for index in hero_cards.size():
		var data := Registry.character_options[index]
		var playable := Registry.is_character_available_in_demo(data.id)
		var availability := "selection.card_available" if playable else "selection.card_unavailable"
		hero_cards[index].update_card(Localization.text(data.display_name), Localization.text(availability), playable)
	var entry := Registry.character_options[selected_index]
	var available := Registry.is_character_available_in_demo(selected_id)
	hero_art.material = available_portrait_material if available else locked_portrait_material
	portrait_lock.visible = not available
	portrait_lock_text.text = Localization.text("selection.card_unavailable")
	profile_lock.visible = not available
	%HeroName.text = Localization.text(entry.display_name)
	%Summary.text = section_text("selection.role", entry.role) + "\n" + Localization.text(entry.description)
	%Biography.text = Localization.text(entry.biography)
	%PlayStyle.text = section_text("selection.style", entry.play_style)
	%Availability.text = Localization.text("selection.available" if available else "selection.unavailable")
	%Availability.modulate = Color(0.84, 0.89, 0.63) if available else Color(0.95, 0.69, 0.56)
	%DemoNote.text = Localization.text("selection.planned")
	%DemoNote.visible = not available
	%StartError.text = Localization.text("menu.start_unavailable")
	%StartError.visible = start_error
	back_button.disabled = confirming
	start_button.disabled = not available or confirming
	start_button.text = Localization.text("selection.start" if available else "selection.start_locked")
	for card: HeroPortraitCard in hero_cards:
		card.focus_neighbor_bottom = card.get_path_to(back_button if start_button.disabled else start_button)
	back_button.focus_neighbor_top = back_button.get_path_to(hero_cards[selected_index])
	start_button.focus_neighbor_top = start_button.get_path_to(hero_cards[selected_index])

func section_text(label_key: String, value_key: String) -> String:
	return "%s · %s" % [Localization.text(label_key), Localization.text(value_key)]

func request_back() -> void:
	if visible and not confirming:
		back_requested.emit()

func request_start() -> void:
	if not visible or confirming or not Registry.is_character_available_in_demo(selected_id):
		return
	confirming = true
	localize()
	confirm_sound.play()
	if transition_seconds > 0.0:
		if screen_transition != null:
			screen_transition.kill()
		screen_transition = create_tween()
		screen_transition.tween_property(self, "modulate:a", 0.6, transition_seconds)
		await screen_transition.finished
	confirm_requested.emit(selected_id)

func show_start_error() -> void:
	show()
	confirming = false
	start_error = true
	modulate.a = 1.0
	localize()
	if not start_button.disabled:
		start_button.grab_focus()
