class_name UrSettingsScreen
extends UrScreen
## Edits the shared UrSettings in place.

signal back_requested

enum Item { EASY, NORMAL, HARD, LIGHT, DARK, RANDOM, FAST, BACK }
enum Group { LEVEL, FIRST }

var _settings: UrSettings
var _menu: RetroMenu


func bind_dependencies(settings: UrSettings) -> void:
	_settings = settings


func build() -> void:
	super.build()
	add_heading("SETTINGS", 48, 32)
	_menu = add_menu(Vector2(316, 120))
	_menu.item_toggled.connect(_on_item_toggled)
	_menu.item_activated.connect(
		func(_item: RetroMenuItem) -> void: back_requested.emit()
	)
	_menu.closed.connect(func() -> void: back_requested.emit())


func setup() -> void:
	var items := RetroMenuItem.new("settings")
	var level := items.add_submenu("Computer level")
	for entry: Array in [
		["Easy", UrSettings.Level.EASY, Item.EASY],
		["Normal", UrSettings.Level.NORMAL, Item.NORMAL],
		["Hard", UrSettings.Level.HARD, Item.HARD],
	]:
		level.add_radio(
			entry[0], Group.LEVEL, _settings.level == entry[1], entry[2]
		)
	var first := items.add_submenu("First move")
	for entry: Array in [
		["Light", UrSettings.First.LIGHT, Item.LIGHT],
		["Dark", UrSettings.First.DARK, Item.DARK],
		["Random", UrSettings.First.RANDOM, Item.RANDOM],
	]:
		first.add_radio(
			entry[0], Group.FIRST, _settings.first == entry[1], entry[2]
		)
	items.add_checkbox("Fast play", _settings.fast, Item.FAST)
	items.add_item("Back", Item.BACK)
	_menu.open(items)


func _on_item_toggled(item: RetroMenuItem) -> void:
	match item.id:
		Item.EASY:
			_settings.level = UrSettings.Level.EASY
		Item.NORMAL:
			_settings.level = UrSettings.Level.NORMAL
		Item.HARD:
			_settings.level = UrSettings.Level.HARD
		Item.LIGHT:
			_settings.first = UrSettings.First.LIGHT
		Item.DARK:
			_settings.first = UrSettings.First.DARK
		Item.RANDOM:
			_settings.first = UrSettings.First.RANDOM
		Item.FAST:
			_settings.fast = item.checked
