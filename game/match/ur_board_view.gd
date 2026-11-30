class_name UrBoardView
extends Control
## Draws a UrMatch and reports mouse use. It never changes the match.
## Laid out for the project's 960x640 viewport.

## The mouse is over the square or tray belonging to choices[index].
signal move_pointed(index: int)
signal move_clicked(index: int)
## A click that is not on a choice, used to roll the dice.
signal confirm_clicked
signal menu_clicked

const CELL := 88.0
const BOARD_ORIGIN := Vector2(128, 168)
const PIECE_RADIUS := 28.0
const TRAY_RADIUS := 14.0
const TRAY_STEP := 34.0
## Tray centers: x of the first piece, and y for LIGHT and DARK.
const RESERVE_X := 148.0
const HOME_X := 608.0
const TRAY_Y: Array[float] = [466.0, 138.0]
const DICE_Y := 564.0

const STONE := Color(0.76, 0.66, 0.47)
const STONE_SHARED := Color(0.69, 0.58, 0.40)
const STONE_EDGE := Color(0.30, 0.22, 0.14)
const LAPIS := Color(0.13, 0.25, 0.55)
const CARNELIAN := Color(0.66, 0.22, 0.14)
const PIECE_FILL: Array[Color] = [
	Color(0.95, 0.92, 0.84), Color(0.12, 0.13, 0.17)
]
const PIECE_MARK: Array[Color] = [
	Color(0.12, 0.13, 0.17), Color(0.95, 0.92, 0.84)
]
const TEXT := Color(0.95, 0.92, 0.84)
const SELECT := Color(1.0, 0.9, 0.2)
const CHOICE := Color(0.3, 0.9, 0.9)

var game: UrMatch
var names: Array = ["Light", "Dark"]
var prompt := ""
## Moves that can be picked or are about to be played.
var choices: Array[UrMove] = []
var selected := -1

var _tween: Tween
var _moving_player := 0
var _moving_move: UrMove
## How many path steps the moving piece has covered.
var _moving_steps := 0.0


## Center of a path square (progress 1 to 14) for a player.
static func square_center(player: int, progress: int) -> Vector2:
	var own_row := 2 if player == UrState.Player.LIGHT else 0
	var cell: Vector2i
	if progress < UrState.FIRST_SHARED:
		cell = Vector2i(4 - progress, own_row)
	elif progress <= UrState.LAST_SHARED:
		cell = Vector2i(progress - UrState.FIRST_SHARED, 1)
	else:
		cell = Vector2i(7 - (progress - 13), own_row)
	return BOARD_ORIGIN + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


## Where a piece at any progress is drawn. `slot` picks the place in a tray.
static func spot(player: int, progress: int, slot := 0) -> Vector2:
	if progress == 0:
		return Vector2(RESERVE_X + slot * TRAY_STEP, TRAY_Y[player])
	if progress == UrState.HOME:
		return Vector2(HOME_X + slot * TRAY_STEP, TRAY_Y[player])
	return square_center(player, progress)


## Slides a piece along its path, then calls `done`.
func animate(
	player: int, move: UrMove, seconds_per_step: float, done: Callable
) -> void:
	stop_animation()
	_moving_player = player
	_moving_move = move
	_moving_steps = 0.0
	var steps := move.to - move.from
	_tween = create_tween()
	_tween.tween_method(_set_steps, 0.0, float(steps), seconds_per_step * steps)
	_tween.tween_callback(
		func() -> void:
			_moving_move = null
			done.call()
	)


func stop_animation() -> void:
	if _tween != null:
		_tween.kill()
	_moving_move = null


func set_paused(paused: bool) -> void:
	if _tween != null and _tween.is_valid():
		if paused:
			_tween.pause()
		else:
			_tween.play()


func _set_steps(steps: float) -> void:
	_moving_steps = steps
	queue_redraw()


## Index of the choice at a point, preferring the piece that would move over
## the square it would move to. Returns -1 if neither.
func choice_at(point: Vector2) -> int:
	if choices.is_empty():
		return -1
	var player := game.state.current
	for i in choices.size():
		if _spot_rect(player, choices[i].from).has_point(point):
			return i
	for i in choices.size():
		if _spot_rect(player, choices[i].to).has_point(point):
			return i
	return -1


func _spot_rect(player: int, progress: int) -> Rect2:
	if progress == 0 or progress == UrState.HOME:
		var start := spot(player, progress) - Vector2(18, 20)
		return Rect2(start, Vector2(TRAY_STEP * UrState.PIECES, 40))
	return Rect2(
		square_center(player, progress) - Vector2(CELL, CELL) * 0.5,
		Vector2(CELL, CELL)
	)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var index := choice_at(event.position)
		if index >= 0:
			move_pointed.emit(index)
	elif event is InputEventMouseButton and event.pressed:
		var viewport := get_viewport()
		if event.button_index == MOUSE_BUTTON_LEFT:
			var index := choice_at(event.position)
			if index >= 0:
				move_clicked.emit(index)
			elif choices.is_empty():
				confirm_clicked.emit()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			menu_clicked.emit()
		else:
			return
		viewport.set_input_as_handled()


# --- drawing -------------------------------------------------------------


func _draw() -> void:
	if game == null:
		return
	_draw_board()
	for player in 2:
		_draw_trays(player)
		_draw_pieces(player)
	_draw_choices()
	_draw_moving_piece()
	_draw_dice()
	_text(prompt, Vector2(size.x * 0.5, 40), UrTheme.SIZE, TEXT)
	_text("Esc / B: menu", Vector2(size.x - 64, 624), UrTheme.SMALL, STONE)


func _draw_board() -> void:
	# Both players' paths cover the whole board, and overlap in the middle.
	for player in 2:
		for progress in range(1, UrState.HOME):
			if player == 1 and UrState.is_shared(progress):
				continue
			var center := square_center(player, progress)
			var rect := (
				Rect2(center - Vector2(CELL, CELL) * 0.5, Vector2(CELL, CELL))
				. grow(-2)
			)
			var shared := UrState.is_shared(progress)
			draw_rect(rect, STONE_SHARED if shared else STONE)
			draw_rect(rect, STONE_EDGE, false, 4.0)
			if UrState.is_rosette(progress):
				_draw_rosette(center)
			else:
				_draw_inlay(center, progress)


func _draw_rosette(center: Vector2) -> void:
	for i in 8:
		var direction := Vector2.from_angle(TAU * i / 8.0)
		draw_circle(
			center + direction * 24.0, 11.0, LAPIS if i % 2 == 0 else CARNELIAN
		)
	draw_circle(center, 14.0, TEXT)
	draw_circle(center, 6.0, CARNELIAN)


## A plain decoration, varied by position.
func _draw_inlay(center: Vector2, progress: int) -> void:
	draw_rect(
		Rect2(center - Vector2(32, 32), Vector2(64, 64)), STONE_EDGE, false, 2.0
	)
	var dots := 1 + progress % 2 * 4
	var offsets: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(-18, -18),
		Vector2(18, -18),
		Vector2(-18, 18),
		Vector2(18, 18),
	]
	for i in dots:
		var dot := center + offsets[i]
		draw_circle(dot, 6.0, LAPIS)
		draw_circle(dot, 2.0, TEXT)


func _draw_trays(player: int) -> void:
	var y := TRAY_Y[player]
	var label_y := y + (34.0 if player == UrState.Player.LIGHT else -34.0)
	var turn := game.state.current == player
	var title: String = names[player]
	if turn:
		title = "> %s <" % title
	_text(title, Vector2(size.x * 0.5, label_y), UrTheme.SIZE, TEXT)
	_text("start", Vector2(88, y), UrTheme.SMALL, STONE)
	_text("home", Vector2(872, y), UrTheme.SMALL, STONE)
	for progress: int in [0, UrState.HOME]:
		for slot in UrState.PIECES:
			draw_arc(
				spot(player, progress, slot),
				TRAY_RADIUS,
				0,
				TAU,
				24,
				STONE_EDGE,
				2.0
			)


func _draw_pieces(player: int) -> void:
	for progress in UrState.HOME + 1:
		var count := game.state.count_at(player, progress)
		if _is_moving(player, progress):
			count -= 1
		for slot in count:
			var tray := progress == 0 or progress == UrState.HOME
			_draw_piece(
				player,
				spot(player, progress, slot),
				TRAY_RADIUS if tray else PIECE_RADIUS
			)


func _is_moving(player: int, progress: int) -> bool:
	return (
		_moving_move != null
		and player == _moving_player
		and progress == _moving_move.from
	)


func _draw_piece(player: int, center: Vector2, radius: float) -> void:
	draw_circle(center + Vector2(2, 3), radius, Color(0, 0, 0, 0.4))
	draw_circle(center, radius, PIECE_FILL[player])
	draw_arc(center, radius, 0, TAU, 32, STONE_EDGE, 2.0)
	var spread := radius * 0.45
	for offset: Vector2 in [
		Vector2.ZERO,
		Vector2(-spread, -spread),
		Vector2(spread, -spread),
		Vector2(-spread, spread),
		Vector2(spread, spread),
	]:
		draw_circle(center + offset, radius * 0.11, PIECE_MARK[player])


func _draw_choices() -> void:
	if choices.is_empty():
		return
	var player := game.state.current
	for i in choices.size():
		if i != selected:
			_outline(player, choices[i].from, CHOICE, 2.0)
	if selected < 0 or selected >= choices.size():
		return
	var move := choices[selected]
	_outline(player, move.from, SELECT, 5.0)
	_outline(player, move.to, SELECT, 5.0)
	if not move.bears_off():
		var ghost := square_center(player, move.to)
		draw_circle(ghost, PIECE_RADIUS, Color(PIECE_FILL[player], 0.55))
		draw_arc(ghost, PIECE_RADIUS, 0, TAU, 32, SELECT, 2.0)


func _outline(player: int, progress: int, color: Color, width: float) -> void:
	draw_rect(_spot_rect(player, progress).grow(-5), color, false, width)


func _draw_moving_piece() -> void:
	if _moving_move == null:
		return
	var step := mini(
		floori(_moving_steps), _moving_move.to - _moving_move.from - 1
	)
	var a := _moving_move.from + step
	var start := spot(_moving_player, a)
	var end := spot(_moving_player, a + 1)
	var weight := clampf(_moving_steps - step, 0.0, 1.0)
	var hop := Vector2(0, -sin(weight * PI) * 18.0)
	_draw_piece(_moving_player, start.lerp(end, weight) + hop, PIECE_RADIUS)


## Each die is a triangle (a tetrahedron seen from above), marked if it counts.
func _draw_dice() -> void:
	if game.dice.is_empty():
		return
	for i in game.dice.size():
		var center := Vector2(340 + i * 68, DICE_Y)
		var points := PackedVector2Array(
			[
				center + Vector2(0, -28),
				center + Vector2(28, 22),
				center + Vector2(-28, 22),
			]
		)
		draw_colored_polygon(points, LAPIS)
		points.append(points[0])
		draw_polyline(points, STONE, 3.0)
		if game.dice[i] == 1:
			draw_circle(center + Vector2(0, 6), 9.0, TEXT)
	_text("= %d" % game.roll_total(), Vector2(636, DICE_Y), 32, TEXT)


## Draws text centered on a point.
func _text(text: String, center: Vector2, font_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	var extent := font.get_string_size(
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size
	)
	var baseline := Vector2(
		center.x - extent.x * 0.5,
		center.y - extent.y * 0.5 + font.get_ascent(font_size)
	)
	draw_string(
		font,
		baseline.floor(),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		color
	)
