## Barra de zoom para el celular (a la derecha): "+" acerca, "−" aleja y la perilla
## se arrastra o se toca en cualquier punto de la barra. Más fácil que pellizcar.
extends Control

var game: Game
var _drag := false
var _hold := 0          # -1 / +1 mientras se mantiene + o −
const BTN := 52.0


func setup(g: Game) -> void:
	game = g
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = ""


func _cam() -> RtsCamera:
	return game.camera


## 0 = lo más cerca (arriba), 1 = lo más lejos (abajo). Escala logarítmica: se siente pareja.
func _t_of(d: float) -> float:
	return clampf(log(d / RtsCamera.MIN_D) / log(RtsCamera.MAX_D / RtsCamera.MIN_D), 0.0, 1.0)


func _d_of(t: float) -> float:
	return RtsCamera.MIN_D * pow(RtsCamera.MAX_D / RtsCamera.MIN_D, clampf(t, 0.0, 1.0))


func _track() -> Rect2:
	return Rect2(Vector2(size.x * 0.5 - 4.0, BTN + 14.0), Vector2(8.0, maxf(10.0, size.y - BTN * 2.0 - 28.0)))


func _process(dt: float) -> void:
	if game == null or game.camera == null:
		return
	if _hold != 0:
		var c := _cam()
		c.target_dist = clampf(c.target_dist * pow(1.9, _hold * dt), RtsCamera.MIN_D, RtsCamera.MAX_D)
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if not ev.pressed:
			_drag = false
			_hold = 0
			return
		var y: float = ev.position.y
		if y < BTN:
			_hold = -1
			_cam().target_dist = maxf(RtsCamera.MIN_D, _cam().target_dist * 0.8)
		elif y > size.y - BTN:
			_hold = 1
			_cam().target_dist = minf(RtsCamera.MAX_D, _cam().target_dist * 1.25)
		else:
			_drag = true
			_set_from_y(y)
	elif ev is InputEventMouseMotion:
		accept_event()
		if _drag:
			_set_from_y(ev.position.y)


func _set_from_y(y: float) -> void:
	var tr := _track()
	_cam().target_dist = _d_of((y - tr.position.y) / tr.size.y)


func _draw() -> void:
	if game == null or game.camera == null:
		return
	var w := size.x
	# Fondo redondeado.
	draw_style_box(_box(Color(0.1, 0.08, 0.06, 0.72), 22), Rect2(Vector2.ZERO, size))
	# Botones + y −.
	for i in 2:
		var top := i == 0
		var r := Rect2(Vector2(4, 4) if top else Vector2(4, size.y - BTN + 0), Vector2(w - 8, BTN - 4))
		var on := _hold == (-1 if top else 1)
		draw_style_box(_box(Color(0.85, 0.62, 0.2) if on else Color(0.32, 0.25, 0.16), 18), r)
		var c := r.get_center()
		var col := Color(1, 0.95, 0.85)
		draw_line(c - Vector2(11, 0), c + Vector2(11, 0), col, 4.0, true)
		if top:
			draw_line(c - Vector2(0, 11), c + Vector2(0, 11), col, 4.0, true)
	# Barra y perilla.
	var tr := _track()
	draw_style_box(_box(Color(0, 0, 0, 0.55), 4), tr)
	var t := _t_of(_cam().target_dist)
	var fill := Rect2(tr.position, Vector2(tr.size.x, tr.size.y * t))
	draw_style_box(_box(Color(0.95, 0.7, 0.25, 0.8), 4), fill)
	var kp := Vector2(w * 0.5, tr.position.y + tr.size.y * t)
	draw_circle(kp, 15.0, Color(0, 0, 0, 0.5))
	draw_circle(kp, 13.0, Color(1, 0.85, 0.4) if _drag else Color(0.95, 0.78, 0.35))
	draw_arc(kp, 13.0, 0.0, TAU, 32, Color(1, 1, 1, 0.9), 2.0, true)
	# Lupa chica arriba de la perilla para que se entienda qué es.
	draw_arc(kp + Vector2(-1.5, -1.5), 5.0, 0.0, TAU, 20, Color(0.25, 0.18, 0.1), 2.0, true)
	draw_line(kp + Vector2(2, 2), kp + Vector2(6, 6), Color(0.25, 0.18, 0.1), 2.5, true)


func _box(c: Color, r: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(r)
	sb.anti_aliasing = true
	return sb
