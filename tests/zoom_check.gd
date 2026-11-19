extends Node
## Celular: la barra de zoom de la derecha acerca (+), aleja (−) y la perilla se arrastra.
## Correr con ventana: godot --path . res://tests/zoom_check.tscn -- --touch

var fails := 0


func _ready() -> void:
	var g: Node = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child.call_deferred(g)
	await get_tree().create_timer(4.0).timeout
	var game: Game = g as Game
	var zb: Control = game.hud.zoom_bar
	_check("hay barra de zoom en modo táctil", zb != null and zb.is_visible_in_tree())
	if zb == null:
		_end()
		return
	var cam := game.camera
	var r := zb.get_global_rect()
	var d0 := cam.target_dist
	_tap(Vector2(r.get_center().x, r.position.y + 20))
	await get_tree().create_timer(0.3).timeout
	_check("+ acerca (%.1f -> %.1f)" % [d0, cam.target_dist], cam.target_dist < d0)
	var d1 := cam.target_dist
	_tap(Vector2(r.get_center().x, r.end.y - 20))
	await get_tree().create_timer(0.3).timeout
	_check("− aleja (%.1f -> %.1f)" % [d1, cam.target_dist], cam.target_dist > d1)
	_tap(Vector2(r.get_center().x, r.end.y - 70))
	await get_tree().create_timer(0.3).timeout
	_check("tocar abajo en la barra aleja mucho (%.1f)" % cam.target_dist, cam.target_dist > 40.0)
	_tap(Vector2(r.get_center().x, r.position.y + 70))
	await get_tree().create_timer(0.3).timeout
	_check("tocar arriba en la barra acerca mucho (%.1f)" % cam.target_dist, cam.target_dist < 13.0)
	_end()


func _tap(p: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = p
		ev.global_position = p
		Input.parse_input_event(ev)


func _check(t: String, ok: bool) -> void:
	print("OK   " if ok else "FALLA ", t)
	if not ok:
		fails += 1


func _end() -> void:
	print("RESULTADO: ", "BIEN (0 fallos)" if fails == 0 else "MAL (%d fallos)" % fails)
	get_tree().quit(1 if fails else 0)
